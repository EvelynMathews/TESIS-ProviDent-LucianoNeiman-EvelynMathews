-- Corrige 20261205120000: un insumo cuyo método está pausado o no tiene tarifas cargadas
-- quedaba "sin cobertura" en todas las provincias y no se podía comprar.
-- Ahora cuenta como "Retiro / a coordinar", igual que un insumo sin método.

CREATE OR REPLACE FUNCTION private.shipping_groups(p_items jsonb, p_province_id uuid)
RETURNS TABLE (seller_id uuid, method_id uuid, method_name text, price numeric, eta_days integer, covered boolean, product_ids uuid[])
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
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

REVOKE ALL ON FUNCTION private.shipping_groups(jsonb, uuid) FROM PUBLIC, anon, authenticated;
