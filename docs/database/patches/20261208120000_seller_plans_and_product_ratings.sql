-- Seller plans and per-product ratings.
-- 1) user_sellers.plan: the plan the seller picked (BASIC, PRO, PREMIUM).
--    Paid plans are not charged yet and the BASIC 3-product limit is not enforced.
-- 2) get_product_ratings: average stars per product, from the buyers' ratings
--    (seller_ratings already stores one rating per order item).

ALTER TABLE public.user_sellers ADD COLUMN IF NOT EXISTS plan text NOT NULL DEFAULT 'BASIC';

DO $do$ BEGIN
ALTER TABLE public.user_sellers
    ADD CONSTRAINT user_sellers_plan_check CHECK (plan IN ('BASIC', 'PRO', 'PREMIUM'));
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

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

CREATE OR REPLACE FUNCTION public.set_my_seller_plan(p_plan text) RETURNS text
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select private.set_my_seller_plan(p_plan) $$;

REVOKE ALL ON FUNCTION private.set_my_seller_plan(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION private.set_my_seller_plan(text) TO authenticated;
REVOKE ALL ON FUNCTION public.set_my_seller_plan(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_my_seller_plan(text) TO authenticated;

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

CREATE OR REPLACE FUNCTION public.get_product_ratings(p_product_ids uuid[]) RETURNS TABLE(product_id uuid, rating_avg numeric, rating_count bigint)
    LANGUAGE sql STABLE
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select * from private.product_ratings(p_product_ids) $$;

REVOKE ALL ON FUNCTION private.product_ratings(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.product_ratings(uuid[]) TO anon, authenticated;
REVOKE ALL ON FUNCTION public.get_product_ratings(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_product_ratings(uuid[]) TO anon, authenticated;
