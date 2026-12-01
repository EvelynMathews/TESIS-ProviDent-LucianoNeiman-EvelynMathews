-- El estado de un pedido sale de Mercado Pago, nunca del navegador.
-- Antes, "Buyers can update own orders" dejaba cambiar cualquier columna (por ejemplo status = 'PAID').
-- Las Edge Functions usan service_role y las funciones SECURITY DEFINER no cambian.

-- 1) Permisos: el navegador no crea pedidos ni escribe pagos; solo cambia domicilios
REVOKE INSERT, UPDATE, DELETE ON public.orders FROM anon, authenticated;
REVOKE INSERT, UPDATE, DELETE ON public.order_items, public.payments, public.payment_splits, public.payouts FROM anon, authenticated;
GRANT UPDATE (shipping_address_id, billing_address_id) ON public.orders TO authenticated;

DROP POLICY IF EXISTS "Buyers can create own orders" ON public.orders;

-- 2) El comprador edita el domicilio (propio) hasta que el pedido se envía
-- La función evita la recursión entre las políticas de orders y addresses
CREATE OR REPLACE FUNCTION public.is_own_address(_address_id uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.addresses a WHERE a.id = _address_id AND a.user_id = auth.uid());
$$;

DROP POLICY IF EXISTS "Buyers can update own orders" ON public.orders;
DROP POLICY IF EXISTS "Buyers can update address of own orders" ON public.orders;
CREATE POLICY "Buyers can update address of own orders" ON public.orders FOR UPDATE TO authenticated
USING (buyer_user_id = auth.uid() AND status::text IN ('CREATED', 'PAID'))
WITH CHECK (
  buyer_user_id = auth.uid()
  AND public.is_own_address(shipping_address_id)
  AND public.is_own_address(billing_address_id)
);

-- 3) Segunda barrera: ningún pedido pasa a pagado (o posterior) sin un pago APPROVED
CREATE OR REPLACE FUNCTION public.check_order_payment()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NEW.status::text IN ('PAID', 'FULFILLED', 'FULFILLING', 'SHIPPED', 'DELIVERED', 'COMPLETED')
     AND (TG_OP = 'INSERT' OR NEW.status IS DISTINCT FROM OLD.status)
     AND NOT EXISTS (SELECT 1 FROM public.payments p WHERE p.order_id = NEW.id AND p.status::text = 'APPROVED') THEN
    RAISE EXCEPTION 'order_without_approved_payment';
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS on_order_status_check_payment ON public.orders;
CREATE TRIGGER on_order_status_check_payment BEFORE INSERT OR UPDATE OF status ON public.orders
FOR EACH ROW EXECUTE FUNCTION public.check_order_payment();
