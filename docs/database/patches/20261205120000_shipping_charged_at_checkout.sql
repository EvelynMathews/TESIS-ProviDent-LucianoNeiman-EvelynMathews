-- Envío cobrado en el checkout.
-- El vendedor ya configuraba métodos (precio, demora, provincias) y elegía uno por insumo, pero no se usaban.
-- Ahora: un envío por vendedor y método, calculado por la base según la provincia del domicilio,
-- sumado al total del pedido y entero para el vendedor (sin comisión).
-- Prótesis, yeso y alquiler no tienen método: su entrega se coordina con el vendedor.
-- Un insumo sin método queda como "Retiro / a coordinar", sin costo.

CREATE TABLE IF NOT EXISTS public.order_shipping (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  seller_user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  method_id uuid REFERENCES public.shipping_methods(id) ON DELETE SET NULL,
  method_name text NOT NULL,
  price numeric(12,2) NOT NULL DEFAULT 0 CHECK (price >= 0),
  eta_days integer,
  product_ids uuid[] NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS order_shipping_order_idx ON public.order_shipping (order_id);

ALTER TABLE public.order_shipping ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Buyers can read shipping of own orders" ON public.order_shipping;
CREATE POLICY "Buyers can read shipping of own orders" ON public.order_shipping FOR SELECT USING (private.is_order_buyer(order_id));
DROP POLICY IF EXISTS "Sellers can read own shipping" ON public.order_shipping;
CREATE POLICY "Sellers can read own shipping" ON public.order_shipping FOR SELECT USING (seller_user_id = auth.uid());
DROP POLICY IF EXISTS "Admins can read all order shipping" ON public.order_shipping;
CREATE POLICY "Admins can read all order shipping" ON public.order_shipping FOR SELECT USING (private.is_admin(auth.uid()));

REVOKE INSERT, UPDATE, DELETE ON public.order_shipping FROM anon, authenticated;

ALTER TABLE public.orders ADD COLUMN IF NOT EXISTS shipping_total numeric(12,2) NOT NULL DEFAULT 0;
ALTER TABLE public.payment_splits ADD COLUMN IF NOT EXISTS shipping_amount numeric(12,2) NOT NULL DEFAULT 0;

-- Tarifa de un método para una provincia (la más barata si hay varias)
CREATE OR REPLACE FUNCTION private.method_rate(p_method_id uuid, p_province_id uuid)
RETURNS TABLE (price numeric, eta_days integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT r.price, r.eta_days
    FROM public.shipping_rates r
    JOIN public.shipping_zones z ON z.id = r.zone_id
    JOIN public.shipping_methods m ON m.id = r.method_id AND m.active
   WHERE r.method_id = p_method_id AND z.province_id = p_province_id AND COALESCE(r.active, true)
   ORDER BY r.price, r.eta_days NULLS LAST
   LIMIT 1;
$$;

-- Agrupa insumos (product_id, vendedor) por vendedor y método, y calcula el envío para una provincia
CREATE OR REPLACE FUNCTION private.shipping_groups(p_items jsonb, p_province_id uuid)
RETURNS TABLE (seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  WITH items AS (
    SELECT DISTINCT p.id AS product_id, p.owner_user_id AS seller_id,
           (SELECT psm.method_id FROM public.product_shipping_methods psm WHERE psm.product_id = p.id
             ORDER BY psm.method_id LIMIT 1) AS method_id
      FROM jsonb_array_elements_text(p_items) x
      JOIN public.products p ON p.id = x::uuid AND p.product_type::text = 'SUPPLY'
  ), groups AS (
    SELECT i.seller_id, i.method_id, array_agg(i.product_id ORDER BY i.product_id) AS product_ids
      FROM items i GROUP BY i.seller_id, i.method_id
  )
  SELECT g.seller_id, g.method_id,
         COALESCE(m.name, 'Retiro / a coordinar'),
         COALESCE(r.price, 0),
         r.eta_days,
         g.method_id IS NULL OR r.price IS NOT NULL,
         g.product_ids
    FROM groups g
    LEFT JOIN public.shipping_methods m ON m.id = g.method_id
    LEFT JOIN LATERAL private.method_rate(g.method_id, p_province_id) r ON true
   ORDER BY g.seller_id, g.method_id;
$$;

-- Envío del carrito de un comprador hacia uno de sus domicilios
CREATE OR REPLACE FUNCTION private.cart_shipping(p_buyer uuid, p_address_id uuid)
RETURNS TABLE (seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_province uuid;
BEGIN
  SELECT a.province_id INTO v_province FROM public.addresses a WHERE a.id = p_address_id AND a.user_id = p_buyer;
  IF v_province IS NULL THEN
    RAISE EXCEPTION 'address_invalid';
  END IF;
  RETURN QUERY SELECT * FROM private.shipping_groups(
    (SELECT COALESCE(jsonb_agg(DISTINCT ci.product_id), '[]'::jsonb)
       FROM public.cart_items ci JOIN public.carts c ON c.id = ci.cart_id
      WHERE c.buyer_user_id = p_buyer), v_province);
END $$;

-- Envío que corresponde a un pedido ya creado (para validarlo antes del pago)
CREATE OR REPLACE FUNCTION private.order_shipping_quote(p_order_id uuid)
RETURNS TABLE (seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT * FROM private.shipping_groups(
    (SELECT COALESCE(jsonb_agg(DISTINCT oi.product_id), '[]'::jsonb) FROM public.order_items oi WHERE oi.order_id = p_order_id),
    (SELECT a.province_id FROM public.orders o JOIN public.addresses a ON a.id = o.shipping_address_id WHERE o.id = p_order_id));
$$;

-- Comprador: cuánto sale el envío de su carrito a un domicilio propio
CREATE OR REPLACE FUNCTION public.quote_my_shipping(p_address_id uuid)
RETURNS TABLE (seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT * FROM private.cart_shipping(auth.uid(), p_address_id);
$$;

-- Edge Function create-checkout (service_role): el mismo cálculo para el comprador del pedido
CREATE OR REPLACE FUNCTION public.cart_shipping_for(p_buyer uuid, p_address_id uuid)
RETURNS TABLE (seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT * FROM private.cart_shipping(p_buyer, p_address_id);
$$;

-- Público: resumen del envío de un insumo para mostrar en su detalle
CREATE OR REPLACE FUNCTION private.product_shipping(p_product_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT jsonb_build_object(
           'method', m.name,
           'min_price', min(r.price),
           'max_price', max(r.price),
           'min_eta', min(r.eta_days),
           'max_eta', max(r.eta_days),
           'provinces', count(DISTINCT z.province_id),
           'all_country', count(DISTINCT z.province_id) >= (SELECT count(*) FROM public.provinces))
    FROM public.products p
    JOIN public.product_shipping_methods psm ON psm.product_id = p.id
    JOIN public.shipping_methods m ON m.id = psm.method_id AND m.active
    JOIN public.shipping_rates r ON r.method_id = m.id AND COALESCE(r.active, true)
    JOIN public.shipping_zones z ON z.id = r.zone_id
   WHERE p.id = p_product_id AND p.is_active AND p.product_type::text = 'SUPPLY'
   GROUP BY m.id, m.name
   ORDER BY m.id
   LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.get_product_shipping(p_product_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$
  SELECT private.product_shipping(p_product_id);
$$;

CREATE OR REPLACE FUNCTION public.check_order_before_payment() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

  -- Envío: un renglón por vendedor y método con el precio vigente para la provincia del domicilio,
  -- y el total del pedido = productos + envíos
  IF EXISTS (
       SELECT 1 FROM private.order_shipping_quote(NEW.order_id) q
        WHERE NOT q.covered
           OR NOT EXISTS (SELECT 1 FROM public.order_shipping os
                           WHERE os.order_id = NEW.order_id AND os.seller_user_id = q.seller_id
                             AND os.method_id IS NOT DISTINCT FROM q.method_id AND os.price = q.price))
     OR (SELECT count(*) FROM public.order_shipping WHERE order_id = NEW.order_id)
        <> (SELECT count(*) FROM private.order_shipping_quote(NEW.order_id))
     OR (SELECT o.total_amount FROM public.orders o WHERE o.id = NEW.order_id)
        <> (SELECT COALESCE(sum(subtotal), 0) FROM public.order_items WHERE order_id = NEW.order_id)
         + (SELECT COALESCE(sum(price), 0) FROM public.order_shipping WHERE order_id = NEW.order_id) THEN
    RAISE EXCEPTION 'order_shipping_mismatch';
  END IF;

  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.check_order_payment() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NEW.status::text IN ('PAID', 'FULFILLED', 'FULFILLING', 'SHIPPED', 'DELIVERED', 'COMPLETED')
     AND (TG_OP = 'INSERT' OR NEW.status IS DISTINCT FROM OLD.status)
     AND NOT EXISTS (SELECT 1 FROM public.payments p WHERE p.order_id = NEW.id AND p.status::text = 'APPROVED') THEN
    RAISE EXCEPTION 'order_without_approved_payment';
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.check_product_activation() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NEW.is_active AND NOT COALESCE(OLD.is_active, false)
     AND NOT EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = NEW.owner_user_id AND r.role = 'SELLER') THEN
    RAISE EXCEPTION 'owner_is_not_seller';
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.check_rental_cart_item() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION public.cleanup_user(p_user uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  -- Other buyers' cart items with this seller's products (they would block the delete)
  DELETE FROM public.cart_items WHERE product_id IN (SELECT id FROM public.products WHERE owner_user_id = p_user);

  -- Products owned by seller (cascades product children via product trigger)
  DELETE FROM public.products WHERE owner_user_id = p_user;

  -- Shipping methods (zones and rates cascade)
  DELETE FROM public.shipping_methods     WHERE seller_user_id = p_user;

  -- Payment accounts
  DELETE FROM public.payment_accounts     WHERE user_id = p_user;

  -- Buyer related artifacts
  DELETE FROM public.cart_items           WHERE cart_id IN (SELECT id FROM public.carts WHERE buyer_user_id = p_user);
  DELETE FROM public.carts                WHERE buyer_user_id = p_user;
  DELETE FROM public.addresses            WHERE user_id = p_user;

  -- Admin authored content
  DELETE FROM public.news_images          WHERE news_id IN (SELECT id FROM public.news WHERE admin_user_id = p_user);
  DELETE FROM public.news                 WHERE admin_user_id = p_user;

  -- Subtypes and roles
  DELETE FROM public.user_admins          WHERE user_id = p_user;
  DELETE FROM public.user_sellers         WHERE user_id = p_user;
  DELETE FROM public.user_buyers          WHERE user_id = p_user;
  DELETE FROM public.user_roles           WHERE user_id = p_user;
  DELETE FROM public.user_profiles        WHERE user_id = p_user;
END $$;

CREATE OR REPLACE FUNCTION public.delete_own_account() RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.delete_own_account() $$;

CREATE OR REPLACE FUNCTION public.get_my_order(p_order_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select private.get_my_order(p_order_id) $$;

CREATE OR REPLACE FUNCTION public.get_seller_sales() RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
  PERFORM private.deliver_overdue_items();
  RETURN private.get_seller_sales();
END $$;

CREATE OR REPLACE FUNCTION public.get_seller_stats(p_seller_ids uuid[]) RETURNS TABLE(seller_id uuid, sales_count bigint, rating_avg numeric, rating_count bigint)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.get_seller_sales() RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT COALESCE(jsonb_agg(t.row ORDER BY t.created_at DESC), '[]'::jsonb)
  FROM (
    SELECT o.created_at,
      jsonb_build_object(
        'order_item_id', oi.id,
        'order_id', o.id,
        'created_at', o.created_at,
        'order_status', o.status,
        'product_id', oi.product_id,
        'product_name', COALESCE(oi.snapshot_json->>'name', p.name),
        'product_type', p.product_type,
        'quantity', oi.quantity,
        'unit_price', oi.unit_price,
        'subtotal', oi.subtotal,
        'fulfillment_status', oi.fulfillment_status,
        'shipped_at', oi.shipped_at,
        'delivered_at', oi.delivered_at,
        'options', oi.snapshot_json->'options',
        'rental', (SELECT jsonb_build_object('start_date', r.start_date, 'end_date', r.end_date,
                     'start_time', r.start_time, 'end_time', r.end_time, 'total_days', r.total_days)
                   FROM public.rental_order_items r WHERE r.order_item_id = oi.id),
        'plaster_description', (SELECT ps.custom_description FROM public.plaster_service_order_items ps
                                WHERE ps.order_item_id = oi.id),
        'buyer', jsonb_build_object(
                   'name', trim(u.first_name || ' ' || u.last_name),
                   'email', u.email,
                   'phone', COALESCE(u.phone, o.buyer_phone_snapshot)),
        'address', (SELECT jsonb_build_object('street', a.street, 'city', a.city, 'postal_code', a.postal_code,
                      'province', pr.name, 'recipient_name', a.recipient_name)
                    FROM public.addresses a LEFT JOIN public.provinces pr ON pr.id = a.province_id
                    WHERE a.id = o.shipping_address_id),
        'shipping', (SELECT jsonb_build_object('method', os.method_name, 'price', os.price, 'eta_days', os.eta_days)
                     FROM public.order_shipping os
                     WHERE os.order_id = o.id AND os.seller_user_id = p.owner_user_id AND oi.product_id = ANY(os.product_ids)),
        'shipping_amount', COALESCE(s.shipping_amount, 0),
        'gross', s.gross_amount,
        'fee', s.app_fee_amount,
        'net', s.net_amount,
        'escrow_status', s.escrow_status,
        'paid_out_at', (SELECT max(po.paid_at) FROM public.payouts po WHERE po.split_id = s.id AND po.status = 'PAID')
      ) AS row
    FROM public.order_items oi
    JOIN public.products p ON p.id = oi.product_id
    JOIN public.orders o ON o.id = oi.order_id
    JOIN public.users u ON u.id = o.buyer_user_id
    LEFT JOIN public.payment_splits s ON s.order_item_id = oi.id
    WHERE p.owner_user_id = auth.uid()
      AND o.status IN ('PAID', 'FULFILLING', 'SHIPPED', 'DELIVERED', 'COMPLETED')
  ) t;
$$;

CREATE OR REPLACE FUNCTION private.get_my_order(p_order_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT jsonb_build_object(
    'id', o.id,
    'status', o.status,
    'total', o.total_amount,
    'shipping_total', o.shipping_total,
    'shipping', (SELECT COALESCE(jsonb_agg(jsonb_build_object('seller_id', os.seller_user_id, 'method', os.method_name,
                   'price', os.price, 'eta_days', os.eta_days, 'product_ids', os.product_ids) ORDER BY os.created_at), '[]'::jsonb)
                 FROM public.order_shipping os WHERE os.order_id = o.id),
    'created_at', o.created_at,
    'address', (SELECT jsonb_build_object('street', a.street, 'city', a.city, 'postal_code', a.postal_code,
                  'province', pr.name, 'recipient_name', a.recipient_name)
                FROM public.addresses a LEFT JOIN public.provinces pr ON pr.id = a.province_id
                WHERE a.id = o.shipping_address_id),
    'payment', (SELECT jsonb_build_object(
                  'status', py.status,
                  'received_at', py.received_at,
                  'provider_pay_id', py.provider_pay_id,
                  'method', py.raw_payload->>'payment_method_id',
                  'type', py.raw_payload->>'payment_type_id',
                  'installments', py.raw_payload->>'installments',
                  'card_last_four', py.raw_payload->'card'->>'last_four_digits')
                FROM public.payments py WHERE py.order_id = o.id
                ORDER BY py.updated_at DESC NULLS LAST LIMIT 1),
    'items', (SELECT COALESCE(jsonb_agg(jsonb_build_object(
                  'id', oi.id,
                  'product_id', oi.product_id,
                  'name', COALESCE(oi.snapshot_json->>'name', p.name),
                  'product_type', p.product_type,
                  'quantity', oi.quantity,
                  'unit_price', oi.unit_price,
                  'subtotal', oi.subtotal,
                  'fulfillment_status', oi.fulfillment_status,
                  'shipped_at', oi.shipped_at,
                  'delivered_at', oi.delivered_at,
                  'options', oi.snapshot_json->'options',
                  'rental', (SELECT jsonb_build_object('start_date', r.start_date, 'end_date', r.end_date,
                               'start_time', r.start_time, 'end_time', r.end_time, 'total_days', r.total_days)
                             FROM public.rental_order_items r WHERE r.order_item_id = oi.id),
                  'plaster_description', (SELECT ps.custom_description FROM public.plaster_service_order_items ps
                                          WHERE ps.order_item_id = oi.id),
                  'seller', jsonb_build_object(
                              'id', p.owner_user_id,
                              'name', trim(su.first_name || ' ' || su.last_name),
                              'email', su.email,
                              'phone', CASE
                                WHEN o.status::text IN ('PAID','FULFILLING','SHIPPED','DELIVERED','COMPLETED')
                                  THEN COALESCE(su.phone, oi.seller_phone_snapshot)
                                ELSE NULL
                              END)
                ) ORDER BY su.first_name, oi.id), '[]'::jsonb)
              FROM public.order_items oi
              JOIN public.products p ON p.id = oi.product_id
              JOIN public.users su ON su.id = p.owner_user_id
              WHERE oi.order_id = o.id)
  )
  FROM public.orders o
  WHERE o.id = p_order_id AND o.buyer_user_id = auth.uid();
$$;

REVOKE ALL ON FUNCTION private.method_rate(uuid, uuid), private.shipping_groups(jsonb, uuid),
  private.order_shipping_quote(uuid) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.cart_shipping(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.cart_shipping(uuid, uuid) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.quote_my_shipping(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.quote_my_shipping(uuid) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.cart_shipping_for(uuid, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.cart_shipping_for(uuid, uuid) TO service_role;
REVOKE ALL ON FUNCTION private.product_shipping(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.product_shipping(uuid) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_product_shipping(uuid) TO anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.check_order_before_payment() FROM PUBLIC, anon, authenticated;

-- La función de cálculo vieja apuntaba a una tabla que ya no existe
DROP FUNCTION IF EXISTS public.resolve_shipping_rate(uuid, uuid, text, numeric);
