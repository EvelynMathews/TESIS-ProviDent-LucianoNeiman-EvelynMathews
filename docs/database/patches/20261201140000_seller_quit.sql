-- Dejar de vender: quita el rol SELLER y pausa las publicaciones.
-- user_sellers, payment_accounts y los envíos se conservan: el historial de ventas y cobros depende de ellos.

CREATE OR REPLACE FUNCTION public.revoke_seller_self()
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  uid uuid := auth.uid();
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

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

REVOKE ALL ON FUNCTION public.revoke_seller_self() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.revoke_seller_self() TO authenticated;

-- Volver a vender: recupera el rol y, si ya tenía cuenta de cobro, queda habilitado
CREATE OR REPLACE FUNCTION public.grant_seller_self()
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO public.user_roles(user_id, role) VALUES (auth.uid(), 'SELLER') ON CONFLICT DO NOTHING;
  INSERT INTO public.user_sellers(user_id) VALUES (auth.uid()) ON CONFLICT DO NOTHING;
  UPDATE public.user_sellers SET enabled = true
   WHERE user_id = auth.uid()
     AND EXISTS (SELECT 1 FROM public.payment_accounts pa WHERE pa.user_id = auth.uid());
END $$;

-- Sin el rol SELLER no se publica ni se reactiva
DROP POLICY IF EXISTS "Only sellers can create products" ON public.products;
CREATE POLICY "Only sellers can create products" ON public.products AS RESTRICTIVE FOR INSERT
WITH CHECK (EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = auth.uid() AND r.role = 'SELLER'));

CREATE OR REPLACE FUNCTION public.check_product_activation()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NEW.is_active AND NOT COALESCE(OLD.is_active, false)
     AND NOT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = NEW.owner_user_id AND r.role = 'SELLER') THEN
    RAISE EXCEPTION 'owner_is_not_seller';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS on_product_activation ON public.products;
CREATE TRIGGER on_product_activation BEFORE UPDATE OF is_active ON public.products
FOR EACH ROW EXECUTE FUNCTION public.check_product_activation();

-- Reciben cualquier usuario y no validan quién llama: no se exponen a la API
REVOKE ALL ON FUNCTION public.grant_seller(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.revoke_seller(uuid) FROM PUBLIC, anon, authenticated;
