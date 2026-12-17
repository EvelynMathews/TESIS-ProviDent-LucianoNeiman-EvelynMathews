import { supabase } from './supabase'
import { compressImage, fileExtension } from './image-compress'
import { getCached, setCached, clearCache } from './cache'

const BUCKET = 'news-images'

export function clearPublishedNewsCache() {
  clearCache('news:published')
}

export async function listPublishedNews() {
  const cacheKey = 'news:published'
  const cached = getCached(cacheKey)
  if (cached) return cached

  const { data, error } = await supabase
    .from('news')
    .select('id, title, slug, preview, published_at, news_images(path, alt_text, is_primary, position)')
    .eq('is_published', true)
    .order('published_at', { ascending: false })

  if (error) throw error
  const results = data || []
  setCached(cacheKey, results)
  return results
}

export async function getNewsBySlug(slug) {
  const cacheKey = `news:slug:${slug}`
  const cached = getCached(cacheKey)
  if (cached) return cached

  const { data, error } = await supabase
    .from('news')
    .select('id, title, slug, preview, content, published_at, news_images(path, alt_text, is_primary, position)')
    .eq('slug', slug)
    .eq('is_published', true)
    .maybeSingle()

  if (error) throw error
  if (!data) return null
  setCached(cacheKey, data)
  return data
}

// El bucket es público, como el de productos: la URL se arma sin pedirla a Supabase y es siempre la misma,
// así el navegador y el CDN de Supabase guardan la foto en caché
export function newsImageUrl(path) {
  if (!path) return null
  return supabase.storage.from(BUCKET).getPublicUrl(path).data.publicUrl
}
const ADMIN_FIELDS = 'id, title, slug, preview, content, is_published, published_at, news_images(id, path, alt_text, is_primary, position)'

function primaryImage(images = []) {
  return images.find(img => img.is_primary) || images[0] || null
}

function withImageUrl(news) {
  const image = primaryImage(news.news_images)
  return { ...news, image: newsImageUrl(image?.path), imageAlt: image?.alt_text || '' }
}

export async function listPublishedNewsWithImages() {
  const news = await listPublishedNews()
  return news.map(withImageUrl)
}

export async function listAllNews() {
  const { data, error } = await supabase
    .from('news')
    .select(ADMIN_FIELDS)
    .order('published_at', { ascending: false, nullsFirst: true })
  if (error) throw error
  return (data || []).map(withImageUrl)
}

export async function getNewsById(id) {
  const { data, error } = await supabase.from('news').select(ADMIN_FIELDS).eq('id', id).maybeSingle()
  if (error) throw error
  return data ? withImageUrl(data) : null
}

function slugify(title) {
  const slug = title.toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '')
    .replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '').slice(0, 80)
  return slug || 'noticia'
}

function clearNewsCache(slug) {
  clearPublishedNewsCache()
  clearCache(`news:slug:${slug}`)
}

async function uploadNewsImage(newsId, original) {
  const file = await compressImage(original, { maxSide: 1600 })
  const path = `${newsId}/${Date.now()}.${fileExtension(file)}`
  const { error } = await supabase.storage.from(BUCKET).upload(path, file, { contentType: file.type, cacheControl: '31536000' })
  if (error) throw error
  return path
}

export async function updateNews(id, fields) {
  const { data, error } = await supabase
    .from('news')
    .update({ ...fields, updated_at: new Date().toISOString() })
    .eq('id', id)
    .select('slug')
  if (error) throw error
  if (!data?.length) throw new Error('No tenés permiso para guardar esta noticia')
  clearNewsCache(data[0].slug)
}

async function insertNews(id, fields) {
  const slug = slugify(fields.title)
  let { error } = await supabase.from('news').insert({ ...fields, id, slug })
  // 23505: ya existe una noticia con ese slug
  if (error?.code === '23505') {
    ({ error } = await supabase.from('news').insert({ ...fields, id, slug: `${slug}-${id.slice(0, 8)}` }))
  }
  if (error) throw error
  clearNewsCache(slug)
}

async function replacePrimaryImage(newsId, path, altText) {
  const { data, error } = await supabase
    .from('news_images')
    .select('id, path, is_primary, position')
    .eq('news_id', newsId)
    .order('position')
  if (error) throw error

  const current = primaryImage(data)
  const { error: saveError } = current
    ? await supabase.from('news_images').update({ path, alt_text: altText, is_primary: true }).eq('id', current.id)
    : await supabase.from('news_images').insert({ news_id: newsId, path, alt_text: altText, position: 1, is_primary: true })
  if (saveError) throw saveError
  if (current) await supabase.storage.from(BUCKET).remove([current.path])
}

/**
 * Crea (sin id) o actualiza una noticia. La imagen se sube primero: si algo falla,
 * se borra lo que se llegó a crear para no dejar noticias a medias.
 */
export async function saveNews(id, fields, imageFile = null) {
  const newsId = id || crypto.randomUUID()
  const path = imageFile ? await uploadNewsImage(newsId, imageFile) : null
  let created = false

  try {
    if (id) {
      await updateNews(id, fields)
    } else {
      await insertNews(newsId, fields)
      created = true
    }
    if (path) await replacePrimaryImage(newsId, path, fields.title)
  } catch (error) {
    if (created) await supabase.from('news').delete().eq('id', newsId)
    if (path) await supabase.storage.from(BUCKET).remove([path])
    throw error
  } finally {
    clearPublishedNewsCache()
  }
}

export async function deleteNews(news) {
  const paths = (news.news_images || []).map(img => img.path)
  const { error: imagesError } = await supabase.from('news_images').delete().eq('news_id', news.id)
  if (imagesError) throw imagesError

  const { data, error } = await supabase.from('news').delete().eq('id', news.id).select('id')
  if (error) throw error
  if (!data?.length) throw new Error('No tenés permiso para eliminar esta noticia')

  if (paths.length) await supabase.storage.from(BUCKET).remove(paths)
  clearNewsCache(news.slug)
}
