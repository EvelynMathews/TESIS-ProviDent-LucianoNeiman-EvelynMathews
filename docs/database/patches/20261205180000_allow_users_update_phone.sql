-- 20261204120000_contact_phone agregó users.phone pero no le dio permiso de UPDATE a authenticated
-- (solo first_name, last_name e is_active). Nadie podía guardar su teléfono y no se podía pagar,
-- publicar ni activarse como vendedor. La RLS "Users can update own user" sigue limitando a la propia fila
-- y el CHECK users_phone_e164_check valida el formato.

GRANT UPDATE (phone) ON TABLE public.users TO authenticated;
