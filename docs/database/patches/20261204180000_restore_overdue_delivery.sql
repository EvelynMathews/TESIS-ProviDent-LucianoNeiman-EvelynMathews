-- get_seller_sales y get_my_order vuelven al esquema de capa pública fina + lógica en private.
-- 20261204120000_contact_phone las reescribió en public y get_seller_sales dejó de procesar
-- las entregas vencidas (7 días sin confirmar). Se conserva el teléfono que agregó ese patch.

CREATE OR REPLACE FUNCTION private.get_seller_sales()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION private.get_my_order(p_order_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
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
$function$;

CREATE OR REPLACE FUNCTION public.get_seller_sales()
RETURNS jsonb LANGUAGE plpgsql VOLATILE SECURITY INVOKER SET search_path = '' AS $$
BEGIN
  PERFORM private.deliver_overdue_items();
  RETURN private.get_seller_sales();
END $$;

CREATE OR REPLACE FUNCTION public.get_my_order(p_order_id uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY INVOKER SET search_path = '' AS $$ select private.get_my_order(p_order_id) $$;

REVOKE ALL ON FUNCTION private.get_seller_sales(), private.get_my_order(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.get_seller_sales(), private.get_my_order(uuid) TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_seller_sales(), public.get_my_order(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_seller_sales(), public.get_my_order(uuid) TO authenticated, service_role;
