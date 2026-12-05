-- Un vendedor puede pausar o eliminar una publicación aunque esté en carritos ajenos o en un pago en curso.
-- 1. Pausar o eliminar la saca de los carritos de todos (antes quedaba oculta pero trababa el pago).
-- 2. Si el comprador ya estaba en Mercado Pago y paga igual, el pedido se cancela y el pago queda
--    para devolver (pantalla "ya no hay disponibilidad" y "Pagos para devolver" del admin).
-- 3. Eliminar una publicación con pedidos no borra la fila (el historial la necesita): queda marcada
--    con deleted_at, pausada y oculta también para el dueño. Sin pedidos se borra de verdad.

ALTER TABLE public.products ADD COLUMN IF NOT EXISTS deleted_at timestamp with time zone;

DROP POLICY IF EXISTS "Public can read active or owner sees own products" ON public.products;
CREATE POLICY "Public can read active or owner sees own products" ON public.products FOR SELECT
  USING (deleted_at IS NULL AND ((is_active AND private.is_user_active(owner_user_id)) OR (owner_user_id = auth.uid())));

CREATE OR REPLACE FUNCTION public.check_product_activation() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NEW.is_active AND NEW.deleted_at IS NOT NULL THEN
    RAISE EXCEPTION 'product_deleted';
  END IF;
  IF auth.uid() IS NOT NULL AND NEW.is_active AND NOT COALESCE(OLD.is_active, false)
     AND NOT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = NEW.owner_user_id AND r.role = 'SELLER') THEN
    RAISE EXCEPTION 'owner_is_not_seller';
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.reactivate_paid_order() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_order record;
  v_ok boolean;
BEGIN
  SELECT id, buyer_user_id, status::text AS status INTO v_order FROM public.orders WHERE id = NEW.order_id FOR UPDATE;
  IF v_order.status IS NULL OR v_order.status NOT IN ('CREATED', 'CANCELED') THEN
    RETURN NULL;
  END IF;

  PERFORM 1 FROM public.supply_products s
    WHERE s.product_id IN (SELECT oi.product_id FROM public.order_items oi WHERE oi.order_id = NEW.order_id)
    ORDER BY s.product_id FOR UPDATE;
  PERFORM 1 FROM public.rental_products r
    WHERE r.product_id IN (SELECT oi.product_id FROM public.order_items oi WHERE oi.order_id = NEW.order_id)
    ORDER BY r.product_id FOR UPDATE;

  -- Una publicación pausada o eliminada mientras el comprador pagaba cancela el pedido (el pago se devuelve)
  SELECT COALESCE(bool_and(
           p.is_active AND p.deleted_at IS NULL AND
           CASE p.product_type::text
             WHEN 'SUPPLY' THEN s.stock_qty IS NULL OR s.stock_qty >= oi.quantity
             WHEN 'RENTAL' THEN r.order_item_id IS NOT NULL
                                AND public.rental_available(oi.product_id, r.start_date, r.end_date, oi.order_id) >= oi.quantity
             ELSE true END), false)
    INTO v_ok
    FROM public.order_items oi
    JOIN public.products p ON p.id = oi.product_id
    LEFT JOIN public.supply_products s ON s.product_id = oi.product_id
    LEFT JOIN public.rental_order_items r ON r.order_item_id = oi.id
   WHERE oi.order_id = NEW.order_id;

  IF NOT v_ok THEN
    UPDATE public.orders SET status = 'CANCELED', updated_at = now() WHERE id = NEW.order_id AND status = 'CREATED';
    RETURN NULL;
  END IF;

  UPDATE public.orders o
     SET status = 'PAID',
         updated_at = now(),
         buyer_phone_snapshot = COALESCE(o.buyer_phone_snapshot, (SELECT u.phone FROM public.users u WHERE u.id = o.buyer_user_id))
   WHERE o.id = NEW.order_id;

  UPDATE public.order_items oi
     SET seller_phone_snapshot = COALESCE(oi.seller_phone_snapshot, u.phone)
    FROM public.products p, public.users u
   WHERE oi.order_id = NEW.order_id
     AND p.id = oi.product_id
     AND u.id = p.owner_user_id;

  UPDATE public.supply_products s SET stock_qty = s.stock_qty - oi.quantity
    FROM public.order_items oi
   WHERE oi.order_id = NEW.order_id AND oi.product_id = s.product_id AND s.stock_qty IS NOT NULL;
  DELETE FROM public.cart_items ci
   USING public.carts c, public.order_items oi
   WHERE c.id = ci.cart_id AND c.buyer_user_id = v_order.buyer_user_id
     AND oi.order_id = NEW.order_id AND oi.product_id = ci.product_id;
  RETURN NULL;
END $$;

CREATE OR REPLACE FUNCTION private.remove_paused_from_carts() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  DELETE FROM public.cart_items WHERE product_id = NEW.id;
  RETURN NULL;
END $$;

REVOKE ALL ON FUNCTION private.remove_paused_from_carts() FROM PUBLIC, anon, authenticated;

DROP TRIGGER IF EXISTS on_product_paused ON public.products;
CREATE TRIGGER on_product_paused AFTER UPDATE OF is_active ON public.products
  FOR EACH ROW WHEN (old.is_active IS DISTINCT FROM false AND new.is_active = false)
  EXECUTE FUNCTION private.remove_paused_from_carts();

CREATE OR REPLACE FUNCTION private.delete_my_product(p_product_id uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_owner uuid;
BEGIN
  SELECT owner_user_id INTO v_owner FROM public.products
   WHERE id = p_product_id AND deleted_at IS NULL FOR UPDATE;
  IF v_owner IS NULL OR (v_owner IS DISTINCT FROM auth.uid() AND NOT private.is_admin(auth.uid())) THEN
    RAISE EXCEPTION 'product_not_found';
  END IF;

  DELETE FROM public.cart_items WHERE product_id = p_product_id;

  IF EXISTS (SELECT 1 FROM public.order_items WHERE product_id = p_product_id) THEN
    UPDATE public.products SET is_active = false, deleted_at = now() WHERE id = p_product_id;
    RETURN 'archived';
  END IF;

  DELETE FROM public.products WHERE id = p_product_id;
  RETURN 'deleted';
END $$;

CREATE OR REPLACE FUNCTION public.delete_my_product(p_product_id uuid) RETURNS text
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select private.delete_my_product(p_product_id) $$;

REVOKE ALL ON FUNCTION private.delete_my_product(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.delete_my_product(uuid) TO authenticated;
REVOKE ALL ON FUNCTION public.delete_my_product(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.delete_my_product(uuid) TO authenticated;

-- Limpieza: publicaciones ya pausadas que seguían en carritos
DELETE FROM public.cart_items ci USING public.products p WHERE p.id = ci.product_id AND NOT p.is_active;
