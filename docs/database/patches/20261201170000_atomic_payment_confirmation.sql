-- Confirmación atómica del pago: estado, stock y carrito en una sola operación con bloqueo.
-- Antes la hacía la Edge Function en varios pasos y dos pagos por la última unidad vendían de más.

CREATE OR REPLACE FUNCTION public.reactivate_paid_order()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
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

  -- Sin disponibilidad: queda cancelado con el pago aprobado, para devolverlo
  IF NOT v_ok THEN
    UPDATE public.orders SET status = 'CANCELED', updated_at = now() WHERE id = NEW.order_id AND status = 'CREATED';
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

-- Las ventas canceladas no cuentan
-- Pública: devuelve solo totales, sin datos de compradores ni pedidos
CREATE OR REPLACE FUNCTION public.get_seller_stats(p_seller_ids uuid[])
RETURNS TABLE (seller_id uuid, sales_count bigint, rating_avg numeric, rating_count bigint)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT s.id,
    (SELECT count(DISTINCT oi.order_id)
       FROM public.order_items oi
       JOIN public.products p ON p.id = oi.product_id
      WHERE p.owner_user_id = s.id
        AND EXISTS (SELECT 1 FROM public.orders o WHERE o.id = oi.order_id AND o.status::text IN ('PAID', 'FULFILLING', 'SHIPPED', 'DELIVERED', 'COMPLETED'))
        AND EXISTS (SELECT 1 FROM public.payments py WHERE py.order_id = oi.order_id AND py.status = 'APPROVED')),
    (SELECT round(avg(r.stars), 1) FROM public.seller_ratings r WHERE r.seller_user_id = s.id),
    (SELECT count(*) FROM public.seller_ratings r WHERE r.seller_user_id = s.id)
  FROM (SELECT DISTINCT unnest(p_seller_ids) AS id) s;
$$;
