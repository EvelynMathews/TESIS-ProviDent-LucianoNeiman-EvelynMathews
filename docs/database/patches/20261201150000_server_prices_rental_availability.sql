-- Precios y disponibilidad calculados en la base (el navegador podía escribir el precio del carrito).
-- 1) Los triggers del carrito pisan el precio con el real.
-- 2) Al crear el pago se vuelve a validar precio, fechas y disponibilidad: si algo no coincide, no hay pago.

-- Combinación más barata de meses (30 días), semanas y días que cubre el período
CREATE OR REPLACE FUNCTION public.rental_price(p_product_id uuid, p_days int)
RETURNS numeric LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  WITH p AS (
    SELECT max(price) FILTER (WHERE period = interval '1 day' AND price > 0) AS d,
           max(price) FILTER (WHERE period = interval '7 days' AND price > 0) AS w,
           max(price) FILTER (WHERE period = interval '30 days' AND price > 0) AS m
      FROM public.rental_pricing WHERE product_id = p_product_id
  )
  SELECT min(mm * COALESCE(p.m, 0) + ww * COALESCE(p.w, 0) + r.dd * COALESCE(p.d, 0))
    FROM p
   CROSS JOIN LATERAL generate_series(0, CASE WHEN p.m IS NULL THEN 0 ELSE ceil(p_days / 30.0)::int END) AS mm
   CROSS JOIN LATERAL generate_series(0, CASE WHEN p.w IS NULL THEN 0 ELSE ceil(greatest(p_days - 30 * mm, 0) / 7.0)::int END) AS ww
   CROSS JOIN LATERAL (SELECT greatest(p_days - 30 * mm - 7 * ww, 0) AS dd) r
   WHERE p_days BETWEEN 1 AND 366 AND (r.dd = 0 OR p.d IS NOT NULL);
$$;

-- Unidades libres: descuenta pedidos pagados y pagos en curso (la preferencia dura 24 h)
CREATE OR REPLACE FUNCTION public.rental_available(p_product_id uuid, p_start date, p_end date, p_skip_order uuid DEFAULT NULL)
RETURNS int LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT COALESCE((SELECT rp.stock_qty FROM public.rental_products rp WHERE rp.product_id = p_product_id), 0)::int
    - COALESCE((
        SELECT sum(oi.quantity) FROM public.order_items oi
          JOIN public.rental_order_items r ON r.order_item_id = oi.id
          JOIN public.orders o ON o.id = oi.order_id
         WHERE oi.product_id = p_product_id
           AND r.start_date <= p_end AND r.end_date >= p_start
           AND o.id IS DISTINCT FROM p_skip_order
           AND (o.status::text IN ('PAID', 'FULFILLING', 'SHIPPED', 'DELIVERED', 'COMPLETED')
                OR (o.status::text = 'CREATED' AND EXISTS (
                      SELECT 1 FROM public.payments py WHERE py.order_id = o.id
                       AND (o.created_at > now() - interval '25 hours'
                            OR (py.status::text = 'PENDING' AND py.provider_pay_id IS NOT NULL)))))
      ), 0)::int;
$$;

CREATE OR REPLACE FUNCTION public.quote_rental(p_product_id uuid, p_start date, p_end date)
RETURNS TABLE (total_days int, total numeric, available int)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT p_end - p_start + 1,
         public.rental_price(p_product_id, p_end - p_start + 1),
         greatest(public.rental_available(p_product_id, p_start, p_end), 0);
$$;

-- Precio real de lo que se compra, según su tipo (NULL si no se puede calcular)
CREATE OR REPLACE FUNCTION public.item_price(p_product_id uuid, p_options jsonb, p_start date, p_end date)
RETURNS numeric LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_type text;
  v_price numeric;
  v_missing boolean;
BEGIN
  SELECT product_type::text INTO v_type FROM public.products WHERE id = p_product_id;

  IF v_type = 'SUPPLY' THEN
    SELECT unit_price INTO v_price FROM public.supply_products WHERE product_id = p_product_id;
  ELSIF v_type = 'PLASTER_SERVICE' THEN
    SELECT base_price INTO v_price FROM public.plaster_service_products WHERE product_id = p_product_id;
  ELSIF v_type = 'RENTAL' THEN
    v_price := public.rental_price(p_product_id, p_end - p_start + 1);
  ELSIF v_type = 'PROSTHESIS' THEN
    -- Cada pieza elegida tiene que tener precio para su tipo de trabajo
    WITH picks AS (
      SELECT c->>'toothId' AS tooth, c->>'workTypeId' AS work
        FROM jsonb_array_elements(CASE WHEN p_options->>'mode' LIKE 'matrix%' AND jsonb_typeof(p_options->'combinations') = 'array'
                                       THEN p_options->'combinations' ELSE '[]'::jsonb END) c
      UNION ALL
      SELECT x, p_options->>'workType'
        FROM jsonb_array_elements_text(CASE WHEN COALESCE(p_options->>'mode', '') NOT LIKE 'matrix%' AND jsonb_typeof(p_options->'teeth') = 'array'
                                            THEN p_options->'teeth' ELSE '[]'::jsonb END) x
    ), priced AS (
      SELECT (SELECT max(pp.unit_price) FROM public.teeth t
                JOIN public.product_prices pp ON pp.tooth_group_id = t.tooth_group_id
               WHERE t.id::text = k.tooth AND pp.work_type_id::text = k.work
                 AND pp.product_id = p_product_id AND pp.unit_price > 0) AS price
        FROM picks k
    )
    SELECT sum(price), bool_or(price IS NULL) INTO v_price, v_missing FROM priced;
    IF v_missing THEN v_price := NULL; END IF;
  END IF;

  RETURN v_price;
END $$;

-- Carrito: el precio siempre lo pone la base
CREATE OR REPLACE FUNCTION public.set_cart_item_price()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_start date;
  v_end date;
BEGIN
  SELECT start_date, end_date INTO v_start, v_end FROM public.rental_cart_items WHERE cart_item_id = NEW.id;
  NEW.unit_price_snapshot := COALESCE(public.item_price(NEW.product_id, NEW.options_json, v_start, v_end), 0);
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS on_cart_item_price ON public.cart_items;
CREATE TRIGGER on_cart_item_price BEFORE INSERT OR UPDATE ON public.cart_items
FOR EACH ROW EXECUTE FUNCTION public.set_cart_item_price();

CREATE OR REPLACE FUNCTION public.check_rental_cart_item()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_product uuid;
BEGIN
  SELECT product_id INTO v_product FROM public.cart_items WHERE id = NEW.cart_item_id;
  IF NEW.start_date < (now() AT TIME ZONE 'America/Argentina/Buenos_Aires')::date THEN
    RAISE EXCEPTION 'rental_past_date';
  END IF;
  IF public.rental_available(v_product, NEW.start_date, NEW.end_date) < 1 THEN
    RAISE EXCEPTION 'rental_not_available';
  END IF;
  NEW.total_days := NEW.end_date - NEW.start_date + 1;
  NEW.calculated_price := COALESCE(public.rental_price(v_product, NEW.total_days), 0);
  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS on_rental_cart_item_check ON public.rental_cart_items;
CREATE TRIGGER on_rental_cart_item_check BEFORE INSERT OR UPDATE ON public.rental_cart_items
FOR EACH ROW EXECUTE FUNCTION public.check_rental_cart_item();

CREATE OR REPLACE FUNCTION public.refresh_rental_cart_price()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE public.cart_items SET quantity = quantity WHERE id = COALESCE(NEW.cart_item_id, OLD.cart_item_id);
  RETURN NULL;
END $$;

DROP TRIGGER IF EXISTS on_rental_cart_item_price ON public.rental_cart_items;
CREATE TRIGGER on_rental_cart_item_price AFTER INSERT OR UPDATE OR DELETE ON public.rental_cart_items
FOR EACH ROW EXECUTE FUNCTION public.refresh_rental_cart_price();

-- Actualiza los precios del carrito propio y devuelve lo que no se puede comprar
CREATE OR REPLACE FUNCTION public.prepare_my_cart()
RETURNS TABLE (product_id uuid, name text, reason text)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE public.cart_items ci SET quantity = ci.quantity
    FROM public.carts c WHERE c.id = ci.cart_id AND c.buyer_user_id = auth.uid();

  RETURN QUERY
  SELECT p.id, p.name::text,
         CASE WHEN r.cart_item_id IS NOT NULL AND r.start_date < (now() AT TIME ZONE 'America/Argentina/Buenos_Aires')::date
                THEN 'Las fechas elegidas ya pasaron'
              WHEN r.cart_item_id IS NOT NULL AND public.rental_available(p.id, r.start_date, r.end_date) < ci.quantity
                THEN 'No hay unidades disponibles en esas fechas'
              ELSE 'No tiene un precio válido' END
    FROM public.cart_items ci
    JOIN public.carts c ON c.id = ci.cart_id AND c.buyer_user_id = auth.uid()
    JOIN public.products p ON p.id = ci.product_id
    LEFT JOIN public.rental_cart_items r ON r.cart_item_id = ci.id
   WHERE ci.unit_price_snapshot <= 0
      OR (r.cart_item_id IS NOT NULL
          AND (r.start_date < (now() AT TIME ZONE 'America/Argentina/Buenos_Aires')::date
               OR public.rental_available(p.id, r.start_date, r.end_date) < ci.quantity));
END $$;

-- Última barrera: create-checkout crea el pago después del pedido y antes de ir a Mercado Pago
CREATE OR REPLACE FUNCTION public.check_order_before_payment()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_item record;
BEGIN
  -- El bloqueo hace que dos compras de la última unidad se validen de a una
  PERFORM 1 FROM public.rental_products rp
    WHERE rp.product_id IN (SELECT oi.product_id FROM public.order_items oi WHERE oi.order_id = NEW.order_id)
    ORDER BY rp.product_id FOR UPDATE;

  FOR v_item IN
    SELECT oi.*, p.product_type::text AS type, r.order_item_id AS rental_id, r.start_date, r.end_date
      FROM public.order_items oi
      JOIN public.products p ON p.id = oi.product_id
      LEFT JOIN public.rental_order_items r ON r.order_item_id = oi.id
     WHERE oi.order_id = NEW.order_id
  LOOP
    IF v_item.unit_price IS DISTINCT FROM round(public.item_price(v_item.product_id, v_item.snapshot_json->'options', v_item.start_date, v_item.end_date), 2)
       OR v_item.subtotal IS DISTINCT FROM round(v_item.unit_price * v_item.quantity, 2) THEN
      RAISE EXCEPTION 'order_price_mismatch';
    END IF;

    IF v_item.type = 'RENTAL' THEN
      IF v_item.rental_id IS NULL OR v_item.start_date < (now() AT TIME ZONE 'America/Argentina/Buenos_Aires')::date THEN
        RAISE EXCEPTION 'rental_past_date';
      END IF;
      IF public.rental_available(v_item.product_id, v_item.start_date, v_item.end_date, NEW.order_id) < (
           SELECT sum(o2.quantity) FROM public.order_items o2
             JOIN public.rental_order_items r2 ON r2.order_item_id = o2.id
            WHERE o2.order_id = NEW.order_id AND o2.product_id = v_item.product_id
              AND r2.start_date <= v_item.end_date AND r2.end_date >= v_item.start_date) THEN
        RAISE EXCEPTION 'rental_not_available';
      END IF;
    END IF;
  END LOOP;

  RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS on_payment_check_order ON public.payments;
CREATE TRIGGER on_payment_check_order BEFORE INSERT ON public.payments
FOR EACH ROW EXECUTE FUNCTION public.check_order_before_payment();

REVOKE ALL ON FUNCTION public.rental_price(uuid, int) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.rental_available(uuid, date, date, uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.item_price(uuid, jsonb, date, date) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.prepare_my_cart() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.prepare_my_cart() TO authenticated;
GRANT EXECUTE ON FUNCTION public.quote_rental(uuid, date, date) TO anon, authenticated;
