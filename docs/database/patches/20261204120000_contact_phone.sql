-- Teléfono de contacto comprador <-> vendedor.
--
-- 1. users.phone en formato E.164 (opcional, se valida con CHECK).
-- 2. Snapshots por orden:
--    - orders.buyer_phone_snapshot: teléfono del comprador al momento de pagar.
--    - order_items.seller_phone_snapshot: teléfono del vendedor al momento de pagar.
--    Se copian en el trigger de pago aprobado (reactivate_paid_order), para que si
--    el usuario después cambia o borra su teléfono, el contacto de la orden no se pierda.
-- 3. get_my_order y get_seller_sales devuelven el teléfono de la contraparte SOLO si la orden
--    está en un estado en el que el contacto vale la pena (pagada / en curso / entregada / completada).
--    Antes de PAID o si está CANCELED, el teléfono viene null.
--    Se devuelve el actual del perfil con fallback al snapshot (regla recomendada por la spec).
-- 4. RLS de users.phone: nadie lee users ajeno (policy existente "Users can read own user"
--    ya limita a id = auth.uid()). El teléfono de la contraparte solo sale por estas RPC.

-- ---------------------------------------------------------------------------
-- 1) Columna teléfono en users
-- ---------------------------------------------------------------------------
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS phone text;

DO $$ BEGIN
  ALTER TABLE public.users
    ADD CONSTRAINT users_phone_e164_check
    CHECK (phone IS NULL OR phone ~ '^\+[1-9]\d{6,14}$');
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

-- ---------------------------------------------------------------------------
-- 2) Snapshots en orden y orden_items
-- ---------------------------------------------------------------------------
ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS buyer_phone_snapshot text;

ALTER TABLE public.order_items
  ADD COLUMN IF NOT EXISTS seller_phone_snapshot text;

-- ---------------------------------------------------------------------------
-- 3) Trigger: al aprobarse el pago, se copian los teléfonos del momento
-- ---------------------------------------------------------------------------
-- Se reescribe reactivate_paid_order para agregar el snapshot de teléfonos cuando pasa a PAID.
-- El resto de la función queda idéntico al patch 20261201170000_atomic_payment_confirmation.sql.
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

  -- Snapshot del teléfono del comprador al momento de pagar
  UPDATE public.orders o
     SET status = 'PAID',
         updated_at = now(),
         buyer_phone_snapshot = COALESCE(o.buyer_phone_snapshot, (SELECT u.phone FROM public.users u WHERE u.id = o.buyer_user_id))
   WHERE o.id = NEW.order_id;

  -- Snapshot del teléfono de cada vendedor al momento de pagar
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

-- ---------------------------------------------------------------------------
-- 4) get_my_order: ahora devuelve seller.phone (si corresponde) y oculta la orden si no es del buyer
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_my_order(p_order_id uuid)
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT jsonb_build_object(
    'id', o.id,
    'status', o.status,
    'total', o.total_amount,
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

-- ---------------------------------------------------------------------------
-- 5) get_seller_sales: ahora devuelve buyer.phone (ya filtra por estados pagados)
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_seller_sales()
RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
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

REVOKE ALL ON FUNCTION public.get_my_order(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_seller_sales() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_order(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_seller_sales() TO authenticated;
