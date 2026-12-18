-- 09_funciones_y_triggers.sql
-- Funciones (public: API, private: lógica protegida), vista pública y triggers
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

SET check_function_bodies = false;

CREATE OR REPLACE FUNCTION private.admin_get_settlements() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'forbidden';
  END IF;

  RETURN (
    SELECT COALESCE(jsonb_agg(seller ORDER BY seller->>'name'), '[]'::jsonb)
    FROM (
      SELECT jsonb_build_object(
        'seller_id', u.id,
        'name', trim(u.first_name || ' ' || u.last_name),
        'email', u.email,
        'payout_info', (SELECT pa.config_json FROM public.payment_accounts pa
                        WHERE pa.user_id = u.id AND pa.config_json ? 'account'
                        ORDER BY pa.is_primary DESC NULLS LAST, pa.updated_at DESC NULLS LAST LIMIT 1),
        'held_total', COALESCE(sum(s.net_amount) FILTER (WHERE s.escrow_status = 'HELD'), 0),
        'pending_total', COALESCE(sum(s.net_amount) FILTER (WHERE s.escrow_status = 'RELEASED' AND po.id IS NULL), 0),
        'paid_total', COALESCE(sum(s.net_amount) FILTER (WHERE po.id IS NOT NULL), 0),
        'pending_items', COALESCE(jsonb_agg(jsonb_build_object(
            'split_id', s.id,
            'order_id', o.id,
            'product_name', COALESCE(oi.snapshot_json->>'name', p.name),
            'quantity', oi.quantity,
            'gross', s.gross_amount,
            'fee', s.app_fee_amount,
            'net', s.net_amount,
            'delivered_at', oi.delivered_at
          ) ORDER BY oi.delivered_at) FILTER (WHERE s.escrow_status = 'RELEASED' AND po.id IS NULL), '[]'::jsonb)
      ) AS seller
      FROM public.payment_splits s
      JOIN public.order_items oi ON oi.id = s.order_item_id
      JOIN public.orders o ON o.id = oi.order_id
      JOIN public.products p ON p.id = oi.product_id
      JOIN public.users u ON u.id = p.owner_user_id
      LEFT JOIN public.payouts po ON po.split_id = s.id AND po.status = 'PAID'
      WHERE o.status IN ('PAID', 'FULFILLING', 'SHIPPED', 'DELIVERED', 'COMPLETED')
      GROUP BY u.id, u.first_name, u.last_name, u.email
    ) sellers
  );
END $$;

CREATE OR REPLACE FUNCTION private.admin_mark_payouts(p_split_ids uuid[], p_reference text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_count int;
  v_total numeric;
BEGIN
  IF NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'forbidden';
  END IF;

  WITH eligible AS (
    SELECT s.id, s.net_amount
      FROM public.payment_splits s
     WHERE s.id = ANY(p_split_ids)
       AND s.escrow_status = 'RELEASED'
       AND NOT EXISTS (SELECT 1 FROM public.payouts po WHERE po.split_id = s.id AND po.status = 'PAID')
  ), inserted AS (
    INSERT INTO public.payouts (split_id, status, amount, paid_at, raw_payload)
    SELECT e.id, 'PAID', e.net_amount, now(),
           jsonb_build_object('reference', NULLIF(trim(p_reference), ''), 'admin_id', auth.uid())
      FROM eligible e
    RETURNING amount
  )
  SELECT count(*), COALESCE(sum(amount), 0) INTO v_count, v_total FROM inserted;

  RETURN jsonb_build_object('count', v_count, 'total', v_total);
END $$;

CREATE OR REPLACE FUNCTION private.buyer_confirm_received(p_order_item_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.cart_shipping(p_buyer uuid, p_address_id uuid) RETURNS TABLE(seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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
       JOIN public.products p ON p.id = ci.product_id AND p.is_active AND p.deleted_at IS NULL
      WHERE c.buyer_user_id = p_buyer), v_province);
END $$;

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

  -- Si está en pedidos o en carritos se archiva: el comprador la sigue viendo como "no disponible"
  IF EXISTS (SELECT 1 FROM public.order_items WHERE product_id = p_product_id)
     OR EXISTS (SELECT 1 FROM public.cart_items WHERE product_id = p_product_id) THEN
    UPDATE public.products SET is_active = false, deleted_at = now() WHERE id = p_product_id;
    RETURN 'archived';
  END IF;

  DELETE FROM public.products WHERE id = p_product_id;
  RETURN 'deleted';
END $$;

CREATE OR REPLACE FUNCTION private.delete_own_account() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  uid uuid := auth.uid();
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  IF EXISTS (SELECT 1 FROM public.orders WHERE buyer_user_id = uid)
     OR EXISTS (
       SELECT 1 FROM public.order_items oi
       JOIN public.products p ON p.id = oi.product_id
       WHERE p.owner_user_id = uid
     ) THEN
    RAISE EXCEPTION 'has_orders';
  END IF;

  DELETE FROM auth.users WHERE id = uid;
END $$;

CREATE OR REPLACE FUNCTION private.deliver_overdue_items() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.grant_seller_self() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  INSERT INTO public.user_roles(user_id, role) VALUES (auth.uid(), 'SELLER') ON CONFLICT DO NOTHING;
  INSERT INTO public.user_sellers(user_id) VALUES (auth.uid()) ON CONFLICT DO NOTHING;
  UPDATE public.user_sellers SET enabled = true
   WHERE user_id = auth.uid()
     AND EXISTS (SELECT 1 FROM public.payment_accounts pa WHERE pa.user_id = auth.uid());
END $$;

CREATE OR REPLACE FUNCTION private.is_admin(_uid uuid) RETURNS boolean
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT EXISTS(
    SELECT 1 FROM public.user_roles ur
    WHERE ur.user_id = _uid AND ur.role = 'ADMIN'
  );
$$;

CREATE OR REPLACE FUNCTION private.is_order_buyer(_order_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT EXISTS (SELECT 1 FROM public.orders o WHERE o.id = _order_id AND o.buyer_user_id = auth.uid());
$$;

CREATE OR REPLACE FUNCTION private.is_order_seller(_order_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.order_items oi
    JOIN public.products p ON p.id = oi.product_id
    WHERE oi.order_id = _order_id AND p.owner_user_id = auth.uid()
  );
$$;

CREATE OR REPLACE FUNCTION private.is_user_active(_uid uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT COALESCE((SELECT is_active FROM public.users WHERE id = _uid), false);
$$;

CREATE OR REPLACE FUNCTION private.method_rate(p_method_id uuid, p_province_id uuid) RETURNS TABLE(price numeric, eta_days integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT r.price, r.eta_days
    FROM public.shipping_rates r
    JOIN public.shipping_zones z ON z.id = r.zone_id
    JOIN public.shipping_methods m ON m.id = r.method_id AND m.active
   WHERE r.method_id = p_method_id AND z.province_id = p_province_id AND COALESCE(r.active, true)
   ORDER BY r.price, r.eta_days NULLS LAST
   LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION private.order_shipping_quote(p_order_id uuid) RETURNS TABLE(seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT * FROM private.shipping_groups(
    (SELECT COALESCE(jsonb_agg(DISTINCT oi.product_id), '[]'::jsonb) FROM public.order_items oi WHERE oi.order_id = p_order_id),
    (SELECT a.province_id FROM public.orders o JOIN public.addresses a ON a.id = o.shipping_address_id WHERE o.id = p_order_id));
$$;

CREATE OR REPLACE FUNCTION private.product_ratings(p_product_ids uuid[]) RETURNS TABLE(product_id uuid, rating_avg numeric, rating_count bigint)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT oi.product_id, round(avg(r.stars), 1), count(*)
    FROM public.seller_ratings r
    JOIN public.order_items oi ON oi.id = r.order_item_id
   WHERE oi.product_id = ANY (p_product_ids[1:500])
   GROUP BY oi.product_id;
$$;

CREATE OR REPLACE FUNCTION private.product_shipping(p_product_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.public_user_profiles() RETURNS TABLE(id uuid, first_name text, last_name text, avatar_url text, bio text, location text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
    select u.id,
           u.first_name::text,
           u.last_name::text,
           p.avatar::text,
           p.bio::text,
           p.location::text
    from public.users u
    left join public.user_profiles p on p.user_id = u.id
    where coalesce(p.is_public, true) = true
$$;

CREATE OR REPLACE FUNCTION private.revoke_seller_self() RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.seller_update_fulfillment(p_order_item_id uuid, p_status text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.set_item_fulfillment(p_order_item_id uuid, p_status text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.newsletter_unsubscribe(p_token uuid) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF p_token IS NULL THEN
    RETURN false;
  END IF;

  DELETE FROM public.newsletter_subscribers WHERE unsubscribe_token = p_token;
  RETURN FOUND;
END $$;

CREATE OR REPLACE FUNCTION private.set_my_seller_plan(p_plan text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;
  IF p_plan IS NULL OR p_plan NOT IN ('BASIC', 'PRO', 'PREMIUM') THEN
    RAISE EXCEPTION 'invalid_plan';
  END IF;

  UPDATE public.user_sellers SET plan = p_plan WHERE user_id = auth.uid();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'not_seller';
  END IF;
  RETURN p_plan;
END $$;

CREATE OR REPLACE FUNCTION private.shipping_groups(p_items jsonb, p_province_id uuid) RETURNS TABLE(seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  WITH items AS (
    -- Un método pausado o sin tarifas cargadas cuenta como "Retiro / a coordinar"
    SELECT DISTINCT p.id AS product_id, p.owner_user_id AS seller_id,
           (SELECT psm.method_id FROM public.product_shipping_methods psm
              JOIN public.shipping_methods sm ON sm.id = psm.method_id AND sm.active
             WHERE psm.product_id = p.id
               AND EXISTS (SELECT 1 FROM public.shipping_rates r WHERE r.method_id = sm.id AND COALESCE(r.active, true))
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

CREATE OR REPLACE FUNCTION private.unavailable_products(p_ids uuid[]) RETURNS TABLE(id uuid, name text, description text, product_type text, owner_user_id uuid, image_path text, reason text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT p.id, p.name::text, p.description, p.product_type::text, p.owner_user_id,
         (SELECT i.path FROM public.product_images i WHERE i.product_id = p.id
           ORDER BY i.is_primary DESC NULLS LAST, i.position NULLS LAST LIMIT 1),
         CASE WHEN p.deleted_at IS NOT NULL THEN 'deleted'
              WHEN NOT p.is_active THEN 'paused'
              ELSE 'seller_inactive' END
    FROM public.products p
   WHERE p.id = ANY (p_ids[1:100])
     AND (p.deleted_at IS NOT NULL OR NOT p.is_active OR NOT private.is_user_active(p.owner_user_id));
$$;

CREATE OR REPLACE FUNCTION public.admin_get_settlements() RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
  PERFORM private.deliver_overdue_items();
  RETURN private.admin_get_settlements();
END $$;

CREATE OR REPLACE FUNCTION public.admin_mark_payouts(p_split_ids uuid[], p_reference text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_mark_payouts(p_split_ids, p_reference) $$;

CREATE OR REPLACE FUNCTION public.buyer_confirm_received(p_order_item_id uuid) RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.buyer_confirm_received(p_order_item_id) $$;

CREATE OR REPLACE FUNCTION public.cart_shipping_for(p_buyer uuid, p_address_id uuid) RETURNS TABLE(seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  SELECT * FROM private.cart_shipping(p_buyer, p_address_id);
$$;

CREATE OR REPLACE FUNCTION private.check_order_before_payment() RETURNS trigger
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

CREATE OR REPLACE FUNCTION private.check_order_payment() RETURNS trigger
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

CREATE OR REPLACE FUNCTION private.check_product_activation() RETURNS trigger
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

CREATE OR REPLACE FUNCTION private.check_rental_cart_item() RETURNS trigger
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
    LANGUAGE plpgsql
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

CREATE OR REPLACE FUNCTION public.delete_my_product(p_product_id uuid) RETURNS text
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.delete_my_product(p_product_id) $$;

CREATE OR REPLACE FUNCTION public.delete_own_account() RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.delete_own_account() $$;

CREATE OR REPLACE FUNCTION public.get_my_order(p_order_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select private.get_my_order(p_order_id) $$;

CREATE OR REPLACE FUNCTION public.get_product_ratings(p_product_ids uuid[]) RETURNS TABLE(product_id uuid, rating_avg numeric, rating_count bigint)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select * from private.product_ratings(p_product_ids) $$;

CREATE OR REPLACE FUNCTION public.get_product_shipping(p_product_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  SELECT private.product_shipping(p_product_id);
$$;

CREATE OR REPLACE FUNCTION public.get_seller_sales() RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
BEGIN
  PERFORM private.deliver_overdue_items();
  RETURN private.get_seller_sales();
END $$;

CREATE OR REPLACE FUNCTION private.get_seller_stats(p_seller_ids uuid[]) RETURNS TABLE(seller_id uuid, sales_count bigint, rating_avg numeric, rating_count bigint)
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

CREATE OR REPLACE FUNCTION public.get_unavailable_products(p_ids uuid[]) RETURNS TABLE(id uuid, name text, description text, product_type text, owner_user_id uuid, image_path text, reason text)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select * from private.unavailable_products(p_ids) $$;

CREATE OR REPLACE FUNCTION public.grant_seller(p_user uuid) RETURNS void
    LANGUAGE sql
    SET search_path TO 'public'
    AS $$
  insert into public.user_roles(user_id, role) values (p_user, 'SELLER') on conflict do nothing;
  insert into public.user_sellers(user_id) values (p_user) on conflict do nothing;
$$;

CREATE OR REPLACE FUNCTION public.grant_seller_self() RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.grant_seller_self() $$;

CREATE OR REPLACE FUNCTION private.handle_auth_user_deleted() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  PERFORM public.cleanup_user(OLD.id);
  DELETE FROM public.users WHERE id = OLD.id;
  RETURN OLD;
END $$;

CREATE OR REPLACE FUNCTION public.handle_new_product() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  CASE NEW.product_type
    WHEN 'PROSTHESIS' THEN
      INSERT INTO public.prosthesis_products(product_id) VALUES (NEW.id) ON CONFLICT DO NOTHING;
    WHEN 'SUPPLY' THEN
      INSERT INTO public.supply_products(product_id, unit_price, unit_label) VALUES (NEW.id, 0, 'unit') ON CONFLICT DO NOTHING;
    WHEN 'PLASTER_SERVICE' THEN
      INSERT INTO public.plaster_service_products(product_id, base_price) VALUES (NEW.id, 0) ON CONFLICT DO NOTHING;
    WHEN 'RENTAL' THEN
      INSERT INTO public.rental_products(product_id) VALUES (NEW.id) ON CONFLICT DO NOTHING;
  END CASE;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION private.handle_new_user() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  meta jsonb := COALESCE(NEW.raw_user_meta_data, '{}'::jsonb);
  fn text := NULLIF(trim(BOTH FROM (meta->>'first_name')), '');
  ln text := NULLIF(trim(BOTH FROM (meta->>'last_name')), '');
BEGIN
  IF fn IS NULL OR ln IS NULL THEN
    RAISE EXCEPTION 'first_name and last_name required in user metadata';
  END IF;
  INSERT INTO public.users (id, email, first_name, last_name)
  VALUES (NEW.id, NEW.email, fn, ln)
  ON CONFLICT DO NOTHING;
  INSERT INTO public.user_profiles (user_id) VALUES (NEW.id) ON CONFLICT DO NOTHING;
  INSERT INTO public.user_roles (user_id, role) VALUES (NEW.id, 'BUYER') ON CONFLICT DO NOTHING;
  INSERT INTO public.user_buyers (user_id) VALUES (NEW.id) ON CONFLICT DO NOTHING;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION private.handle_product_deleted() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  DELETE FROM public.product_prices WHERE product_id = OLD.id;
  DELETE FROM public.product_shipping_methods WHERE product_id = OLD.id;
  DELETE FROM public.product_images WHERE product_id = OLD.id;
  DELETE FROM public.prosthesis_products WHERE product_id = OLD.id;
  DELETE FROM public.supply_products WHERE product_id = OLD.id;
  DELETE FROM public.plaster_service_products WHERE product_id = OLD.id;
  DELETE FROM public.rental_pricing WHERE product_id = OLD.id;
  DELETE FROM public.rental_products WHERE product_id = OLD.id;
  RETURN OLD;
END $$;

CREATE OR REPLACE FUNCTION public.handle_product_type_change() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  IF NEW.product_type IS DISTINCT FROM OLD.product_type THEN
    DELETE FROM public.prosthesis_products WHERE product_id = NEW.id;
    DELETE FROM public.supply_products WHERE product_id = NEW.id;
    DELETE FROM public.plaster_service_products WHERE product_id = NEW.id;
    DELETE FROM public.rental_products WHERE product_id = NEW.id;

    CASE NEW.product_type
      WHEN 'PROSTHESIS' THEN
        INSERT INTO public.prosthesis_products(product_id) VALUES (NEW.id) ON CONFLICT DO NOTHING;
      WHEN 'SUPPLY' THEN
        INSERT INTO public.supply_products(product_id, unit_price, unit_label) VALUES (NEW.id, 0, 'unit') ON CONFLICT DO NOTHING;
      WHEN 'PLASTER_SERVICE' THEN
        INSERT INTO public.plaster_service_products(product_id, base_price) VALUES (NEW.id, 0) ON CONFLICT DO NOTHING;
      WHEN 'RENTAL' THEN
        INSERT INTO public.rental_products(product_id) VALUES (NEW.id) ON CONFLICT DO NOTHING;
    END CASE;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION private.handle_user_deleted() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  PERFORM public.cleanup_user(OLD.id);
  RETURN OLD;
END $$;

CREATE OR REPLACE FUNCTION public.is_admin(_uid uuid) RETURNS boolean
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.is_admin(_uid) $$;

CREATE OR REPLACE FUNCTION public.is_order_buyer(_order_id uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select private.is_order_buyer(_order_id) $$;

CREATE OR REPLACE FUNCTION public.is_order_seller(_order_id uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select private.is_order_seller(_order_id) $$;

CREATE OR REPLACE FUNCTION private.is_own_address(_address_id uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT EXISTS (SELECT 1 FROM public.addresses a WHERE a.id = _address_id AND a.user_id = auth.uid());
$$;

CREATE OR REPLACE FUNCTION public.is_user_active(_uid uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select private.is_user_active(_uid) $$;

CREATE OR REPLACE FUNCTION public.item_price(p_product_id uuid, p_options jsonb, p_start date, p_end date) RETURNS numeric
    LANGUAGE plpgsql STABLE
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION public.keep_approved_payment() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
BEGIN
  IF OLD.status::text = 'APPROVED' AND NEW.status::text IN ('PENDING', 'REJECTED') THEN
    RETURN OLD;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION private.prepare_my_cart() RETURNS TABLE(product_id uuid, name text, reason text)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION private.protect_user_update() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RETURN NEW;
  END IF;

  IF NEW.is_active IS DISTINCT FROM OLD.is_active AND NOT public.is_admin(auth.uid()) THEN
    RAISE EXCEPTION 'only admins can change is_active';
  END IF;

  IF public.is_admin(OLD.id) AND NEW.is_active = false THEN
    RAISE EXCEPTION 'admin accounts cannot be deactivated from the app';
  END IF;

  IF OLD.id <> auth.uid() AND public.is_admin(OLD.id) THEN
    RAISE EXCEPTION 'admin accounts can only be changed from the database';
  END IF;

  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.quote_my_shipping(p_address_id uuid) RETURNS TABLE(seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  SELECT * FROM private.cart_shipping(auth.uid(), p_address_id);
$$;

CREATE OR REPLACE FUNCTION private.quote_rental(p_product_id uuid, p_start date, p_end date) RETURNS TABLE(total_days integer, total numeric, available integer)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
  SELECT p_end - p_start + 1,
         public.rental_price(p_product_id, p_end - p_start + 1),
         greatest(public.rental_available(p_product_id, p_start, p_end), 0);
$$;

CREATE OR REPLACE FUNCTION private.rate_order_item(p_order_item_id uuid, p_stars integer) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_seller uuid;
BEGIN
  IF p_stars IS NULL OR p_stars NOT BETWEEN 1 AND 5 THEN
    RAISE EXCEPTION 'invalid_stars';
  END IF;

  SELECT p.owner_user_id INTO v_seller
    FROM public.order_items oi
    JOIN public.orders o ON o.id = oi.order_id
    JOIN public.products p ON p.id = oi.product_id
   WHERE oi.id = p_order_item_id
     AND o.buyer_user_id = auth.uid()
     AND p.owner_user_id <> auth.uid()
     AND oi.fulfillment_status = 'DELIVERED'
     AND EXISTS (SELECT 1 FROM public.payments py WHERE py.order_id = o.id AND py.status = 'APPROVED');

  IF v_seller IS NULL THEN
    RAISE EXCEPTION 'cannot_rate';
  END IF;

  INSERT INTO public.seller_ratings (order_item_id, seller_user_id, buyer_user_id, stars)
  VALUES (p_order_item_id, v_seller, auth.uid(), p_stars)
  ON CONFLICT (order_item_id) DO UPDATE SET stars = EXCLUDED.stars, is_demo = false, updated_at = now();
END $$;

CREATE OR REPLACE FUNCTION private.reactivate_paid_order() RETURNS trigger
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

CREATE OR REPLACE FUNCTION private.refresh_rental_cart_price() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  UPDATE public.cart_items SET quantity = quantity WHERE id = COALESCE(NEW.cart_item_id, OLD.cart_item_id);
  RETURN NULL;
END $$;

CREATE OR REPLACE FUNCTION public.rental_available(p_product_id uuid, p_start date, p_end date, p_skip_order uuid DEFAULT NULL::uuid) RETURNS integer
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION public.rental_price(p_product_id uuid, p_days integer) RETURNS numeric
    LANGUAGE sql STABLE
    SET search_path TO 'public'
    AS $$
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

CREATE OR REPLACE FUNCTION public.revoke_seller(p_user uuid) RETURNS void
    LANGUAGE sql
    SET search_path TO 'public'
    AS $$
  delete from public.user_sellers where user_id = p_user;
  delete from public.user_roles where user_id = p_user and role = 'SELLER';
$$;

CREATE OR REPLACE FUNCTION public.revoke_seller_self() RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.revoke_seller_self() $$;

CREATE OR REPLACE FUNCTION public.seller_update_fulfillment(p_order_item_id uuid, p_status text) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.seller_update_fulfillment(p_order_item_id, p_status) $$;

CREATE OR REPLACE FUNCTION private.set_cart_item_price() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
DECLARE
  v_start date;
  v_end date;
BEGIN
  SELECT start_date, end_date INTO v_start, v_end FROM public.rental_cart_items WHERE cart_item_id = NEW.id;
  NEW.unit_price_snapshot := COALESCE(public.item_price(NEW.product_id, NEW.options_json, v_start, v_end), 0);
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION public.newsletter_unsubscribe(p_token uuid) RETURNS boolean
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.newsletter_unsubscribe(p_token) $$;

CREATE OR REPLACE FUNCTION public.set_my_seller_plan(p_plan text) RETURNS text
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.set_my_seller_plan(p_plan) $$;

CREATE OR REPLACE FUNCTION private.set_seller_enabled_on_payment_account() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  UPDATE public.user_sellers SET enabled = true WHERE user_id = NEW.user_id;
  RETURN NEW;
END
$$;

CREATE OR REPLACE FUNCTION public.touch_user_profile() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'public'
    AS $$
begin
  new.updated_at := now();
  return new;
end $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

CREATE OR REPLACE VIEW public.public_user_profiles WITH (security_invoker='on') AS
 SELECT id,
    first_name,
    last_name,
    avatar_url,
    bio,
    location
   FROM private.public_user_profiles() public_user_profiles(id, first_name, last_name, avatar_url, bio, location);

CREATE OR REPLACE FUNCTION public.get_seller_stats(p_seller_ids uuid[]) RETURNS TABLE(seller_id uuid, sales_count bigint, rating_avg numeric, rating_count bigint)
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select * from private.get_seller_stats(p_seller_ids) $$;

CREATE OR REPLACE FUNCTION public.is_own_address(_address_id uuid) RETURNS boolean
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.is_own_address(_address_id) $$;

CREATE OR REPLACE FUNCTION public.prepare_my_cart() RETURNS TABLE(product_id uuid, name text, reason text)
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select * from private.prepare_my_cart() $$;

CREATE OR REPLACE FUNCTION public.quote_rental(p_product_id uuid, p_start date, p_end date) RETURNS TABLE(total_days integer, total numeric, available integer)
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select * from private.quote_rental(p_product_id, p_start, p_end) $$;

CREATE OR REPLACE FUNCTION public.rate_order_item(p_order_item_id uuid, p_stars integer) RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.rate_order_item(p_order_item_id, p_stars) $$;

CREATE OR REPLACE TRIGGER on_cart_item_price BEFORE INSERT OR UPDATE ON public.cart_items FOR EACH ROW EXECUTE FUNCTION private.set_cart_item_price();

CREATE OR REPLACE TRIGGER on_order_status_check_payment BEFORE INSERT OR UPDATE OF status ON public.orders FOR EACH ROW EXECUTE FUNCTION private.check_order_payment();

CREATE OR REPLACE TRIGGER on_payment_account_insert AFTER INSERT ON public.payment_accounts FOR EACH ROW EXECUTE FUNCTION private.set_seller_enabled_on_payment_account();

CREATE OR REPLACE TRIGGER on_payment_check_order BEFORE INSERT ON public.payments FOR EACH ROW EXECUTE FUNCTION private.check_order_before_payment();

CREATE OR REPLACE TRIGGER on_payment_keep_approved BEFORE UPDATE ON public.payments FOR EACH ROW EXECUTE FUNCTION public.keep_approved_payment();

CREATE OR REPLACE TRIGGER on_payment_reactivate_order AFTER UPDATE OF status ON public.payments FOR EACH ROW WHEN (((new.status = 'APPROVED'::public.payment_status) AND (old.status IS DISTINCT FROM 'APPROVED'::public.payment_status))) EXECUTE FUNCTION private.reactivate_paid_order();

CREATE OR REPLACE TRIGGER on_product_activation BEFORE UPDATE OF is_active ON public.products FOR EACH ROW EXECUTE FUNCTION private.check_product_activation();

CREATE OR REPLACE TRIGGER on_product_created AFTER INSERT ON public.products FOR EACH ROW EXECUTE FUNCTION public.handle_new_product();

CREATE OR REPLACE TRIGGER on_product_deleted BEFORE DELETE ON public.products FOR EACH ROW EXECUTE FUNCTION private.handle_product_deleted();

CREATE OR REPLACE TRIGGER on_product_type_changed AFTER UPDATE OF product_type ON public.products FOR EACH ROW EXECUTE FUNCTION public.handle_product_type_change();

CREATE OR REPLACE TRIGGER on_rental_cart_item_check BEFORE INSERT OR UPDATE ON public.rental_cart_items FOR EACH ROW EXECUTE FUNCTION private.check_rental_cart_item();

CREATE OR REPLACE TRIGGER on_rental_cart_item_price AFTER INSERT OR DELETE OR UPDATE ON public.rental_cart_items FOR EACH ROW EXECUTE FUNCTION private.refresh_rental_cart_price();

CREATE OR REPLACE TRIGGER on_user_deleted BEFORE DELETE ON public.users FOR EACH ROW EXECUTE FUNCTION private.handle_user_deleted();

CREATE OR REPLACE TRIGGER on_user_update_protect BEFORE UPDATE ON public.users FOR EACH ROW EXECUTE FUNCTION private.protect_user_update();

CREATE OR REPLACE TRIGGER trg_touch_user_profile BEFORE UPDATE ON public.user_profiles FOR EACH ROW EXECUTE FUNCTION public.touch_user_profile();

CREATE OR REPLACE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION private.handle_new_user();

CREATE OR REPLACE TRIGGER on_auth_user_deleted BEFORE DELETE ON auth.users FOR EACH ROW EXECUTE FUNCTION private.handle_auth_user_deleted();
