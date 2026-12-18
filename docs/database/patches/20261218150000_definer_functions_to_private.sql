-- SECURITY DEFINER functions out of the public schema, as the project rule says
-- (public = thin SECURITY INVOKER layer, private = SECURITY DEFINER logic).
-- Nothing changes for the app: it keeps calling the same names through PostgREST.
--
-- 1) Trigger functions move to private. Triggers point to the function itself (by oid), not by name,
--    so they keep working.
-- 2) The five functions the app calls move to private (keeping their grants; the RLS policy that uses
--    is_own_address keeps pointing to it) and public gets a thin SECURITY INVOKER wrapper with the same name.
-- 3) Internal helpers stay in public, because other functions call them by name (public.rental_price(...)),
--    but become SECURITY INVOKER: they are only called from SECURITY DEFINER functions or by service_role,
--    so they keep running with the same privileges. The app roles cannot execute them.

DO $do$
DECLARE
  fn text;
BEGIN
  FOREACH fn IN ARRAY ARRAY[
    'handle_auth_user_deleted', 'set_seller_enabled_on_payment_account', 'handle_user_deleted',
    'handle_product_deleted', 'handle_new_user', 'protect_user_update', 'reactivate_paid_order',
    'check_order_payment', 'check_product_activation', 'refresh_rental_cart_price',
    'set_cart_item_price', 'check_rental_cart_item', 'check_order_before_payment'
  ] LOOP
    IF to_regprocedure('public.' || fn || '()') IS NOT NULL THEN
      EXECUTE format('ALTER FUNCTION public.%I() SET SCHEMA private', fn);
    END IF;
  END LOOP;

  IF to_regprocedure('public.is_own_address(uuid)') IS NOT NULL
     AND to_regprocedure('private.is_own_address(uuid)') IS NULL THEN
    ALTER FUNCTION public.is_own_address(uuid) SET SCHEMA private;
  END IF;
  IF to_regprocedure('public.get_seller_stats(uuid[])') IS NOT NULL
     AND to_regprocedure('private.get_seller_stats(uuid[])') IS NULL THEN
    ALTER FUNCTION public.get_seller_stats(uuid[]) SET SCHEMA private;
  END IF;
  IF to_regprocedure('public.quote_rental(uuid, date, date)') IS NOT NULL
     AND to_regprocedure('private.quote_rental(uuid, date, date)') IS NULL THEN
    ALTER FUNCTION public.quote_rental(uuid, date, date) SET SCHEMA private;
  END IF;
  IF to_regprocedure('public.prepare_my_cart()') IS NOT NULL
     AND to_regprocedure('private.prepare_my_cart()') IS NULL THEN
    ALTER FUNCTION public.prepare_my_cart() SET SCHEMA private;
  END IF;
  IF to_regprocedure('public.rate_order_item(uuid, integer)') IS NOT NULL
     AND to_regprocedure('private.rate_order_item(uuid, integer)') IS NULL THEN
    ALTER FUNCTION public.rate_order_item(uuid, integer) SET SCHEMA private;
  END IF;
END $do$;

CREATE OR REPLACE FUNCTION public.is_own_address(_address_id uuid) RETURNS boolean
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select private.is_own_address(_address_id) $$;

CREATE OR REPLACE FUNCTION public.get_seller_stats(p_seller_ids uuid[]) RETURNS TABLE(seller_id uuid, sales_count bigint, rating_avg numeric, rating_count bigint)
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select * from private.get_seller_stats(p_seller_ids) $$;

CREATE OR REPLACE FUNCTION public.quote_rental(p_product_id uuid, p_start date, p_end date) RETURNS TABLE(total_days integer, total numeric, available integer)
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select * from private.quote_rental(p_product_id, p_start, p_end) $$;

CREATE OR REPLACE FUNCTION public.prepare_my_cart() RETURNS TABLE(product_id uuid, name text, reason text)
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select * from private.prepare_my_cart() $$;

CREATE OR REPLACE FUNCTION public.rate_order_item(p_order_item_id uuid, p_stars integer) RETURNS void
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select private.rate_order_item(p_order_item_id, p_stars) $$;

REVOKE ALL ON FUNCTION public.is_own_address(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_own_address(uuid) TO anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.get_seller_stats(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_seller_stats(uuid[]) TO anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.quote_rental(uuid, date, date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.quote_rental(uuid, date, date) TO anon, authenticated, service_role;
REVOKE ALL ON FUNCTION public.prepare_my_cart() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.prepare_my_cart() TO authenticated, service_role;
REVOKE ALL ON FUNCTION public.rate_order_item(uuid, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.rate_order_item(uuid, integer) TO authenticated, service_role;

ALTER FUNCTION public.item_price(uuid, jsonb, date, date) SECURITY INVOKER;
ALTER FUNCTION public.rental_price(uuid, integer) SECURITY INVOKER;
ALTER FUNCTION public.rental_available(uuid, date, date, uuid) SECURITY INVOKER;
ALTER FUNCTION public.cleanup_user(uuid) SECURITY INVOKER;
ALTER FUNCTION public.grant_seller(uuid) SECURITY INVOKER;
ALTER FUNCTION public.revoke_seller(uuid) SECURITY INVOKER;
