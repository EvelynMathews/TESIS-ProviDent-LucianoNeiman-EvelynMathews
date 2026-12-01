-- Votos de compradores (1 a 5 estrellas, sin reseña) y ventas reales por vendedor.
-- Se vota una vez por producto comprado y entregado; el voto se puede cambiar.
-- Las ventas se cuentan con pagos APPROVED, que solo escriben las Edge Functions.

CREATE TABLE IF NOT EXISTS public.seller_ratings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_item_id uuid UNIQUE REFERENCES public.order_items(id) ON DELETE CASCADE,
  seller_user_id uuid NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  buyer_user_id uuid REFERENCES public.users(id) ON DELETE CASCADE,
  stars smallint NOT NULL CHECK (stars BETWEEN 1 AND 5),
  is_demo boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  -- Solo los votos de demostración pueden no tener compra
  CHECK (is_demo OR (order_item_id IS NOT NULL AND buyer_user_id IS NOT NULL))
);

CREATE INDEX IF NOT EXISTS seller_ratings_seller_idx ON public.seller_ratings (seller_user_id);

ALTER TABLE public.seller_ratings ENABLE ROW LEVEL SECURITY;

-- Sin políticas de escritura: solo se vota con rate_order_item
DROP POLICY IF EXISTS "Buyers can read own ratings" ON public.seller_ratings;
CREATE POLICY "Buyers can read own ratings" ON public.seller_ratings FOR SELECT USING (buyer_user_id = auth.uid() AND NOT is_demo);

CREATE OR REPLACE FUNCTION public.rate_order_item(p_order_item_id uuid, p_stars int)
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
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

-- Pública: devuelve solo totales, sin datos de compradores ni pedidos
CREATE OR REPLACE FUNCTION public.get_seller_stats(p_seller_ids uuid[])
RETURNS TABLE (seller_id uuid, sales_count bigint, rating_avg numeric, rating_count bigint)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT s.id,
    (SELECT count(DISTINCT oi.order_id)
       FROM public.order_items oi
       JOIN public.products p ON p.id = oi.product_id
      WHERE p.owner_user_id = s.id
        AND EXISTS (SELECT 1 FROM public.payments py WHERE py.order_id = oi.order_id AND py.status = 'APPROVED')),
    (SELECT round(avg(r.stars), 1) FROM public.seller_ratings r WHERE r.seller_user_id = s.id),
    (SELECT count(*) FROM public.seller_ratings r WHERE r.seller_user_id = s.id)
  FROM (SELECT DISTINCT unnest(p_seller_ids) AS id) s;
$$;

REVOKE ALL ON FUNCTION public.rate_order_item(uuid, int) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rate_order_item(uuid, int) TO authenticated;
REVOKE ALL ON FUNCTION public.get_seller_stats(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_seller_stats(uuid[]) TO anon, authenticated;
