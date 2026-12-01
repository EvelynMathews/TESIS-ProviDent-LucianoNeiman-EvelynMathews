-- 1) Pagos que llegan a un pedido cancelado (el comprador abrió dos checkouts y pagó el primero).
--    Si todavía hay stock y fechas, el pedido se reactiva. Si no, queda CANCELED con el pago APPROVED
--    y el admin lo ve en Liquidaciones para devolverlo.
CREATE OR REPLACE FUNCTION public.reactivate_paid_order()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_order record;
  v_ok boolean;
BEGIN
  SELECT id, buyer_user_id, status::text AS status INTO v_order FROM public.orders WHERE id = NEW.order_id FOR UPDATE;
  IF v_order.status IS DISTINCT FROM 'CANCELED' THEN
    RETURN NULL;
  END IF;

  PERFORM 1 FROM public.supply_products s
    WHERE s.product_id IN (SELECT oi.product_id FROM public.order_items oi WHERE oi.order_id = NEW.order_id)
    ORDER BY s.product_id FOR UPDATE;
  PERFORM 1 FROM public.rental_products r
    WHERE r.product_id IN (SELECT oi.product_id FROM public.order_items oi WHERE oi.order_id = NEW.order_id)
    ORDER BY r.product_id FOR UPDATE;

  SELECT COALESCE(bool_and(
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
    RETURN NULL;
  END IF;

  UPDATE public.orders SET status = 'PAID', updated_at = now() WHERE id = NEW.order_id;
  UPDATE public.supply_products s SET stock_qty = s.stock_qty - oi.quantity
    FROM public.order_items oi
   WHERE oi.order_id = NEW.order_id AND oi.product_id = s.product_id AND s.stock_qty IS NOT NULL;
  DELETE FROM public.cart_items ci
   USING public.carts c, public.order_items oi
   WHERE c.id = ci.cart_id AND c.buyer_user_id = v_order.buyer_user_id
     AND oi.order_id = NEW.order_id AND oi.product_id = ci.product_id;
  RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS on_payment_reactivate_order ON public.payments;
CREATE TRIGGER on_payment_reactivate_order AFTER UPDATE OF status ON public.payments
FOR EACH ROW WHEN (NEW.status = 'APPROVED' AND OLD.status IS DISTINCT FROM 'APPROVED')
EXECUTE FUNCTION public.reactivate_paid_order();

-- Un aviso atrasado de un intento rechazado o pendiente no pisa un pago ya aprobado
CREATE OR REPLACE FUNCTION public.keep_approved_payment()
RETURNS trigger LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF OLD.status::text = 'APPROVED' AND NEW.status::text IN ('PENDING', 'REJECTED') THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS on_payment_keep_approved ON public.payments;
CREATE TRIGGER on_payment_keep_approved BEFORE UPDATE ON public.payments
FOR EACH ROW EXECUTE FUNCTION public.keep_approved_payment();

-- 2) Los visitantes necesitan los catálogos para configurar una prótesis
DROP POLICY IF EXISTS "Public can read materials catalog" ON public.materials;
CREATE POLICY "Public can read materials catalog" ON public.materials FOR SELECT USING (true);
DROP POLICY IF EXISTS "Public can read work types catalog" ON public.work_types;
CREATE POLICY "Public can read work types catalog" ON public.work_types FOR SELECT USING (true);
DROP POLICY IF EXISTS "Public can read tooth groups catalog" ON public.tooth_groups;
CREATE POLICY "Public can read tooth groups catalog" ON public.tooth_groups FOR SELECT USING (true);
DROP POLICY IF EXISTS "Public can read teeth catalog" ON public.teeth;
CREATE POLICY "Public can read teeth catalog" ON public.teeth FOR SELECT USING (true);

-- 3) El usuario no cambia su email (lo ve el vendedor como contacto) ni su fecha de alta
REVOKE UPDATE ON public.users FROM anon, authenticated;
GRANT UPDATE (first_name, last_name, is_active) ON public.users TO authenticated;

-- 4) Los buckets solo aceptan imágenes de hasta 5 MB
UPDATE storage.buckets
   SET file_size_limit = 5242880, allowed_mime_types = ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif', 'image/avif']
 WHERE id IN ('product-images', 'avatars', 'news-images');
