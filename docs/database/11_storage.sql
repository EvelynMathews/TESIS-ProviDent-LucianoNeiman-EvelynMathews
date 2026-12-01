-- 11_storage.sql
-- Buckets y políticas de Storage
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('avatars', 'avatars', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif', 'image/avif'])
ON CONFLICT (id) DO UPDATE SET public = EXCLUDED.public, file_size_limit = EXCLUDED.file_size_limit, allowed_mime_types = EXCLUDED.allowed_mime_types;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('news-images', 'news-images', false, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif', 'image/avif'])
ON CONFLICT (id) DO UPDATE SET public = EXCLUDED.public, file_size_limit = EXCLUDED.file_size_limit, allowed_mime_types = EXCLUDED.allowed_mime_types;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('product-images', 'product-images', true, 5242880, ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif', 'image/avif'])
ON CONFLICT (id) DO UPDATE SET public = EXCLUDED.public, file_size_limit = EXCLUDED.file_size_limit, allowed_mime_types = EXCLUDED.allowed_mime_types;

DROP POLICY IF EXISTS "Admins can delete product images" ON storage.objects;
CREATE POLICY "Admins can delete product images" ON storage.objects AS PERMISSIVE FOR DELETE TO public
USING (((bucket_id = 'product-images'::text) AND private.is_admin(auth.uid())));

DROP POLICY IF EXISTS "Admins can manage news images (storage)" ON storage.objects;
CREATE POLICY "Admins can manage news images (storage)" ON storage.objects AS PERMISSIVE FOR ALL TO public
USING (((bucket_id = 'news-images'::text) AND (EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code))))))
WITH CHECK (((bucket_id = 'news-images'::text) AND (EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code))))));

DROP POLICY IF EXISTS "Admins can update product images" ON storage.objects;
CREATE POLICY "Admins can update product images" ON storage.objects AS PERMISSIVE FOR UPDATE TO public
USING (((bucket_id = 'product-images'::text) AND private.is_admin(auth.uid())));

DROP POLICY IF EXISTS "Admins can upload product images" ON storage.objects;
CREATE POLICY "Admins can upload product images" ON storage.objects AS PERMISSIVE FOR INSERT TO public
WITH CHECK (((bucket_id = 'product-images'::text) AND private.is_admin(auth.uid())));

DROP POLICY IF EXISTS "Public Access to avatars" ON storage.objects;
CREATE POLICY "Public Access to avatars" ON storage.objects AS PERMISSIVE FOR SELECT TO public
USING ((bucket_id = 'avatars'::text));

DROP POLICY IF EXISTS "Public Access to product images" ON storage.objects;
CREATE POLICY "Public Access to product images" ON storage.objects AS PERMISSIVE FOR SELECT TO public
USING ((bucket_id = 'product-images'::text));

DROP POLICY IF EXISTS "Public can read avatars" ON storage.objects;
CREATE POLICY "Public can read avatars" ON storage.objects AS PERMISSIVE FOR SELECT TO public
USING (((bucket_id = 'avatars'::text) AND true));

DROP POLICY IF EXISTS "Public can read news images" ON storage.objects;
CREATE POLICY "Public can read news images" ON storage.objects AS PERMISSIVE FOR SELECT TO public
USING (((bucket_id = 'news-images'::text) AND true));

DROP POLICY IF EXISTS "Public can read product images" ON storage.objects;
CREATE POLICY "Public can read product images" ON storage.objects AS PERMISSIVE FOR SELECT TO public
USING (((bucket_id = 'product-images'::text) AND true));

DROP POLICY IF EXISTS "Sellers can delete product images" ON storage.objects;
CREATE POLICY "Sellers can delete product images" ON storage.objects AS PERMISSIVE FOR DELETE TO public
USING (((bucket_id = 'product-images'::text) AND (EXISTS ( SELECT 1
   FROM public.user_sellers s
  WHERE (s.user_id = auth.uid()))) AND (POSITION((((auth.uid())::text || '/'::text)) IN (name)) = 1)));

DROP POLICY IF EXISTS "Sellers can update product images" ON storage.objects;
CREATE POLICY "Sellers can update product images" ON storage.objects AS PERMISSIVE FOR UPDATE TO public
USING (((bucket_id = 'product-images'::text) AND (EXISTS ( SELECT 1
   FROM public.user_sellers s
  WHERE (s.user_id = auth.uid()))) AND (POSITION((((auth.uid())::text || '/'::text)) IN (name)) = 1)));

DROP POLICY IF EXISTS "Sellers can upload product images" ON storage.objects;
CREATE POLICY "Sellers can upload product images" ON storage.objects AS PERMISSIVE FOR INSERT TO public
WITH CHECK (((bucket_id = 'product-images'::text) AND (EXISTS ( SELECT 1
   FROM public.user_sellers s
  WHERE (s.user_id = auth.uid()))) AND (POSITION((((auth.uid())::text || '/'::text)) IN (name)) = 1)));

DROP POLICY IF EXISTS "Users can delete own avatar" ON storage.objects;
CREATE POLICY "Users can delete own avatar" ON storage.objects AS PERMISSIVE FOR DELETE TO public
USING (((bucket_id = 'avatars'::text) AND (POSITION((((auth.uid())::text || '/'::text)) IN (name)) = 1)));

DROP POLICY IF EXISTS "Users can update own avatar" ON storage.objects;
CREATE POLICY "Users can update own avatar" ON storage.objects AS PERMISSIVE FOR UPDATE TO public
USING (((bucket_id = 'avatars'::text) AND (POSITION((((auth.uid())::text || '/'::text)) IN (name)) = 1)));

DROP POLICY IF EXISTS "Users can upload own avatar" ON storage.objects;
CREATE POLICY "Users can upload own avatar" ON storage.objects AS PERMISSIVE FOR INSERT TO public
WITH CHECK (((bucket_id = 'avatars'::text) AND (POSITION((((auth.uid())::text || '/'::text)) IN (name)) = 1)));
