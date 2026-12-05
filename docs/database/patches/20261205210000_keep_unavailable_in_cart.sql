-- Corrige 20261205200000: pausar o eliminar ya no saca la publicación de los carritos (desaparecía
-- sin explicación). Queda en el carrito en gris como "no disponible", no suma al total ni al envío
-- y no se puede pagar hasta quitarla. El detalle del producto también la muestra como no disponible.

DROP TRIGGER IF EXISTS on_product_paused ON public.products;
DROP FUNCTION IF EXISTS private.remove_paused_from_carts();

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

-- Datos mínimos de publicaciones que el comprador ya no puede ver (pausadas, eliminadas o de un
-- vendedor desactivado), para mostrarlas en gris en el carrito o en un link viejo.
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

CREATE OR REPLACE FUNCTION public.get_unavailable_products(p_ids uuid[]) RETURNS TABLE(id uuid, name text, description text, product_type text, owner_user_id uuid, image_path text, reason text)
    LANGUAGE sql STABLE
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select * from private.unavailable_products(p_ids) $$;

REVOKE ALL ON FUNCTION private.unavailable_products(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.unavailable_products(uuid[]) TO anon, authenticated;
REVOKE ALL ON FUNCTION public.get_unavailable_products(uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_unavailable_products(uuid[]) TO anon, authenticated;
