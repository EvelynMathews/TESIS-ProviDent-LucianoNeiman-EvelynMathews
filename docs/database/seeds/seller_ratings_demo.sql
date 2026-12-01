-- Votos de DEMOSTRACIÓN: no los emitió ningún comprador.
-- 1) Uno por cada producto de las compras reales pagadas.
-- 2) Tres sin compra asociada para cada vendedor con publicaciones que no tenga votos.
-- Si el comprador vota de verdad, su voto reemplaza al de demo.
-- Para sacarlos: DELETE FROM public.seller_ratings WHERE is_demo;

INSERT INTO public.seller_ratings (order_item_id, seller_user_id, buyer_user_id, stars, is_demo)
SELECT oi.id, p.owner_user_id, o.buyer_user_id,
       (ARRAY[5, 4, 5, 4])[1 + (row_number() OVER (PARTITION BY p.owner_user_id ORDER BY oi.id) - 1) % 4],
       true
  FROM public.order_items oi
  JOIN public.orders o ON o.id = oi.order_id
  JOIN public.products p ON p.id = oi.product_id
 WHERE p.owner_user_id <> o.buyer_user_id
   AND EXISTS (SELECT 1 FROM public.payments py WHERE py.order_id = o.id AND py.status = 'APPROVED')
ON CONFLICT (order_item_id) DO NOTHING;

INSERT INTO public.seller_ratings (seller_user_id, stars, is_demo)
SELECT s.owner_user_id,
       (ARRAY[5, 4, 5, 4, 3])[1 + (s.n + v.k) % 5],
       true
  FROM (SELECT owner_user_id, (row_number() OVER (ORDER BY owner_user_id))::int AS n
          FROM (SELECT DISTINCT owner_user_id FROM public.products) p) s
 CROSS JOIN generate_series(1, 3) AS v(k)
 WHERE NOT EXISTS (SELECT 1 FROM public.seller_ratings r WHERE r.seller_user_id = s.owner_user_id);
