-- news-images becomes a public bucket, like product-images and avatars.
-- The policy "Public can read news images" already let anyone read every file, so who can see what does not change.
-- What changes is speed: photos are served with a fixed URL through Supabase's CDN and the browser cache,
-- instead of asking for a signed URL for each photo on every visit.

UPDATE storage.buckets SET public = true WHERE id = 'news-images';
