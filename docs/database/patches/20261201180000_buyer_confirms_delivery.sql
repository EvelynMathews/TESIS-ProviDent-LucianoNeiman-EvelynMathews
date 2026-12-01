-- El comprador confirma "Lo recibí" y recién ahí se libera la parte del vendedor.
-- Antes el vendedor marcaba "Entregado" y liberaba su propio cobro.
-- Si el comprador no responde en 7 días desde el envío, se da por entregado.

-- Cambia el estado de un producto del pedido. Interna: la usan las funciones de abajo.
CREATE OR REPLACE FUNCTION private.set_item_fulfillment(p_order_item_id uuid, p_status text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_order uuid;
BEGIN
  UPDATE public.order_items
     SET fulfillment_status = p_status,
         shipped_at = COALESCE(shipped_at, now()),
         delivered_at = CASE WHEN p_status = 'DELIVERED' THEN now() ELSE delivered_at END
   WHERE id = p_order_item_id
  RETURNING order_id INTO v_order;

  IF p_status = 'DELIVERED' THEN
    UPDATE public.payment_splits SET escrow_status = 'RELEASED', updated_at = now()
     WHERE order_item_id = p_order_item_id AND escrow_status = 'HELD';
  END IF;

  UPDATE public.orders o
     SET status = (CASE WHEN t.delivered = t.total THEN 'DELIVERED' WHEN t.moved > 0 THEN 'SHIPPED' ELSE 'PAID' END)::order_status,
         updated_at = now()
    FROM (SELECT count(*) AS total,
                 count(*) FILTER (WHERE fulfillment_status = 'DELIVERED') AS delivered,
                 count(*) FILTER (WHERE fulfillment_status <> 'PENDING') AS moved
            FROM public.order_items WHERE order_id = v_order) t
   WHERE o.id = v_order;
END $$;

-- Vencidos: se revisa al abrir Mis ventas, Liquidaciones o al dejar de vender (no hace falta un cron)
CREATE OR REPLACE FUNCTION private.deliver_overdue_items()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_id uuid;
BEGIN
  FOR v_id IN
    SELECT oi.id FROM public.order_items oi
      JOIN public.orders o ON o.id = oi.order_id
     WHERE oi.fulfillment_status = 'SHIPPED' AND oi.shipped_at < now() - interval '7 days'
       AND o.status::text IN ('PAID', 'FULFILLING', 'SHIPPED')
     ORDER BY oi.id FOR UPDATE OF oi
  LOOP
    PERFORM private.set_item_fulfillment(v_id, 'DELIVERED');
  END LOOP;
END $$;

-- Vendedor: solo marca "Enviado"
CREATE OR REPLACE FUNCTION private.seller_update_fulfillment(p_order_item_id uuid, p_status text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_item record;
BEGIN
  IF p_status = 'DELIVERED' THEN
    RAISE EXCEPTION 'only_buyer_confirms';
  END IF;
  IF p_status IS DISTINCT FROM 'SHIPPED' THEN
    RAISE EXCEPTION 'invalid_status';
  END IF;

  SELECT oi.fulfillment_status, p.owner_user_id, o.status::text AS order_status INTO v_item
    FROM public.order_items oi
    JOIN public.products p ON p.id = oi.product_id
    JOIN public.orders o ON o.id = oi.order_id
   WHERE oi.id = p_order_item_id FOR UPDATE OF oi, o;

  IF NOT FOUND OR v_item.owner_user_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'not_found';
  END IF;
  IF v_item.order_status NOT IN ('PAID', 'FULFILLING', 'SHIPPED') THEN
    RAISE EXCEPTION 'order_not_paid';
  END IF;
  IF v_item.fulfillment_status <> 'PENDING' THEN
    RAISE EXCEPTION 'invalid_transition';
  END IF;

  PERFORM private.set_item_fulfillment(p_order_item_id, 'SHIPPED');
  RETURN jsonb_build_object('order_item_id', p_order_item_id, 'fulfillment_status', 'SHIPPED');
END $$;

-- Comprador: confirma que recibió un producto enviado
CREATE OR REPLACE FUNCTION private.buyer_confirm_received(p_order_item_id uuid)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_item record;
BEGIN
  SELECT oi.fulfillment_status, o.buyer_user_id, o.status::text AS order_status INTO v_item
    FROM public.order_items oi
    JOIN public.orders o ON o.id = oi.order_id
   WHERE oi.id = p_order_item_id FOR UPDATE OF oi, o;

  IF NOT FOUND OR v_item.buyer_user_id IS DISTINCT FROM auth.uid() THEN
    RAISE EXCEPTION 'not_found';
  END IF;
  IF v_item.fulfillment_status <> 'SHIPPED' OR v_item.order_status NOT IN ('PAID', 'FULFILLING', 'SHIPPED') THEN
    RAISE EXCEPTION 'invalid_transition';
  END IF;

  PERFORM private.set_item_fulfillment(p_order_item_id, 'DELIVERED');
END $$;

CREATE OR REPLACE FUNCTION public.buyer_confirm_received(p_order_item_id uuid)
RETURNS void LANGUAGE sql SET search_path = '' AS $$ select private.buyer_confirm_received(p_order_item_id) $$;

-- Las consultas del vendedor y del admin primero procesan los vencidos
CREATE OR REPLACE FUNCTION public.get_seller_sales()
RETURNS jsonb LANGUAGE plpgsql VOLATILE SET search_path = '' AS $$
BEGIN
  PERFORM private.deliver_overdue_items();
  RETURN private.get_seller_sales();
END $$;

CREATE OR REPLACE FUNCTION public.admin_get_settlements()
RETURNS jsonb LANGUAGE plpgsql VOLATILE SET search_path = '' AS $$
BEGIN
  PERFORM private.deliver_overdue_items();
  RETURN private.admin_get_settlements();
END $$;

-- grant_seller_self y revoke_seller_self siguen el mismo esquema: capa pública fina + lógica en private
CREATE OR REPLACE FUNCTION private.grant_seller_self()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.user_roles(user_id, role) VALUES (auth.uid(), 'SELLER') ON CONFLICT DO NOTHING;
  INSERT INTO public.user_sellers(user_id) VALUES (auth.uid()) ON CONFLICT DO NOTHING;
  UPDATE public.user_sellers SET enabled = true
   WHERE user_id = auth.uid()
     AND EXISTS (SELECT 1 FROM public.payment_accounts pa WHERE pa.user_id = auth.uid());
END $$;

CREATE OR REPLACE FUNCTION public.grant_seller_self()
RETURNS void LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$ select private.grant_seller_self() $$;

CREATE OR REPLACE FUNCTION private.revoke_seller_self()
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid uuid := auth.uid();
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  PERFORM private.deliver_overdue_items();

  -- Ventas sin entregar, o pagos que todavía se pueden completar (la preferencia dura 24 h)
  IF EXISTS (
    SELECT 1 FROM public.order_items oi
      JOIN public.products p ON p.id = oi.product_id
      JOIN public.orders o ON o.id = oi.order_id
     WHERE p.owner_user_id = uid
       AND oi.fulfillment_status <> 'DELIVERED'
       AND (o.status::text IN ('PAID', 'FULFILLING', 'SHIPPED')
            OR (o.status::text = 'CREATED' AND o.created_at > now() - interval '25 hours'))
  ) THEN
    RAISE EXCEPTION 'pending_sales';
  END IF;

  -- Dinero entregado por liquidar
  IF EXISTS (
    SELECT 1 FROM public.payment_splits s
      JOIN public.order_items oi ON oi.id = s.order_item_id
      JOIN public.products p ON p.id = oi.product_id
     WHERE p.owner_user_id = uid
       AND s.escrow_status::text = 'RELEASED'
       AND NOT EXISTS (SELECT 1 FROM public.payouts po WHERE po.split_id = s.id AND po.status::text = 'PAID')
  ) THEN
    RAISE EXCEPTION 'pending_payouts';
  END IF;

  UPDATE public.products SET is_active = false WHERE owner_user_id = uid AND is_active;
  UPDATE public.user_sellers SET enabled = false WHERE user_id = uid;
  DELETE FROM public.user_roles WHERE user_id = uid AND role = 'SELLER';
END $$;

CREATE OR REPLACE FUNCTION public.revoke_seller_self()
RETURNS void LANGUAGE sql SECURITY INVOKER SET search_path = '' AS $$ select private.revoke_seller_self() $$;

REVOKE ALL ON FUNCTION private.revoke_seller_self() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.revoke_seller_self() TO authenticated, service_role;
REVOKE ALL ON FUNCTION private.set_item_fulfillment(uuid, text) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.deliver_overdue_items() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.buyer_confirm_received(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.buyer_confirm_received(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.deliver_overdue_items() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION private.buyer_confirm_received(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.buyer_confirm_received(uuid) TO authenticated, service_role;

-- Las funciones de trigger no se llaman desde la API
REVOKE ALL ON FUNCTION public.check_order_before_payment(), public.check_order_payment(), public.check_product_activation(),
  public.check_rental_cart_item(), public.keep_approved_payment(), public.reactivate_paid_order(),
  public.refresh_rental_cart_price(), public.set_cart_item_price() FROM PUBLIC, anon, authenticated;
