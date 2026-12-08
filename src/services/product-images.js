import { supabase } from './supabase'
import { compressImage, fileExtension } from './image-compress'

const BUCKET = 'product-images'

export function pickPrimaryImage(images = []) {
  if (!Array.isArray(images) || images.length === 0) return null
  const primary = images.find(i => i.is_primary) || images.sort((a, b) => (a.position || 999) - (b.position || 999))[0]
  return primary?.path || null
}

// El bucket es público: la URL se arma sin pedirla a Supabase y el navegador la guarda en caché
export function productImageUrl(path) {
  if (!path) return null
  return supabase.storage.from(BUCKET).getPublicUrl(path).data.publicUrl
}

export async function guessImagePath(ownerId, productId) {
  try {
    const { data, error } = await supabase.storage.from(BUCKET).list(`${ownerId}`, { limit: 100 })
    if (error || !Array.isArray(data)) return null
    const found = data.find(obj => obj.name?.includes(productId))
    return found ? `${ownerId}/${found.name}` : null
  } catch { return null }
}

export async function resolveProductImage(product) {
  let imgPath = pickPrimaryImage(product.product_images || [])
  if (!imgPath) imgPath = await guessImagePath(product.owner_user_id, product.id)
  return productImageUrl(imgPath)
}

// Nombre nuevo en cada subida: así la URL cambia y nadie ve la foto vieja en caché
async function uploadCompressed(ownerId, productId, imageFile) {
  const file = await compressImage(imageFile)
  const storagePath = `${ownerId}/${productId}-${Date.now()}.${fileExtension(file)}`
  const { error } = await supabase.storage
    .from(BUCKET)
    .upload(storagePath, file, { contentType: file.type, cacheControl: '31536000' })
  if (error) throw error
  return storagePath
}

export async function uploadNewProductImage(ownerId, productId, imageFile, altText) {
  const storagePath = await uploadCompressed(ownerId, productId, imageFile)
  const { error: piErr } = await supabase
    .from('product_images')
    .insert({ product_id: productId, path: storagePath, alt_text: altText, position: 1, is_primary: true })
  if (piErr) throw piErr
}

export async function savePrimaryImage(productId, imageFile, altText) {
  const { data: product, error: ownerErr } = await supabase
    .from('products')
    .select('owner_user_id')
    .eq('id', productId)
    .single()
  if (ownerErr) throw ownerErr

  const storagePath = await uploadCompressed(product.owner_user_id, productId, imageFile)

  const { data: existing } = await supabase
    .from('product_images')
    .select('id, path')
    .eq('product_id', productId)
    .eq('is_primary', true)
    .maybeSingle()

  const { error: piErr } = existing
    ? await supabase.from('product_images').update({ path: storagePath, alt_text: altText }).eq('id', existing.id)
    : await supabase.from('product_images').insert({ product_id: productId, path: storagePath, alt_text: altText, position: 1, is_primary: true })
  if (piErr) throw piErr
  if (existing?.path && existing.path !== storagePath) {
    await supabase.storage.from(BUCKET).remove([existing.path])
  }
}

/**
 * Miniaturas firmadas para varios productos a la vez: { [productId]: url }.
 * Se usa en el detalle de compra y en Mis ventas.
 */
export async function getProductThumbnails(productIds = []) {
  const ids = [...new Set(productIds.filter(Boolean))]
  if (!ids.length) return {}
  const { data, error } = await supabase
    .from('product_images')
    .select('product_id, path, is_primary, position')
    .in('product_id', ids)
  if (error) return {}
  const byProduct = {}
  for (const img of data || []) {
    (byProduct[img.product_id] = byProduct[img.product_id] || []).push(img)
  }
  const entries = ids.map(id => [id, productImageUrl(pickPrimaryImage(byProduct[id] || []))])
  return Object.fromEntries(entries.filter(([, url]) => url))
}
