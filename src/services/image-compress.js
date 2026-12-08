/**
 * Achica y convierte a WebP las imágenes antes de subirlas, así nadie tiene
 * que preparar la foto: una foto de celular de 4 MB queda en ~100 KB.
 */

export const MAX_INPUT_MB = 5
const BUCKET_LIMIT = 5 * 1024 * 1024

export const IMAGE_HINT = `JPG, PNG o WebP, hasta ${MAX_INPUT_MB} MB.`

/** Mensaje de error si el archivo no sirve, o '' si está bien. */
export function imageFileError(file) {
  if (!file?.type?.startsWith('image/')) return 'El archivo tiene que ser una imagen (JPG, PNG o WebP).'
  if (file.size > MAX_INPUT_MB * 1024 * 1024) return `La imagen pesa más de ${MAX_INPUT_MB} MB. Probá con otra.`
  return ''
}

function toBlob(canvas, type, quality) {
  return new Promise(resolve => canvas.toBlob(resolve, type, quality))
}

async function encode(canvas, quality) {
  const webp = await toBlob(canvas, 'image/webp', quality)
  // Safari viejo no codifica WebP y devuelve PNG: en ese caso usamos JPG
  if (webp?.type === 'image/webp') return webp
  return toBlob(canvas, 'image/jpeg', quality)
}

/** Devuelve un File de como máximo `maxSide` px por lado, en WebP (o JPG). */
export async function compressImage(file, { maxSide = 1200, quality = 0.8 } = {}) {
  let bitmap
  try {
    bitmap = await createImageBitmap(file)
  } catch {
    if (file.size <= BUCKET_LIMIT) return file
    throw new Error('No pudimos leer esa imagen. Probá con una foto JPG o PNG.')
  }

  const scale = Math.min(1, maxSide / Math.max(bitmap.width, bitmap.height))
  const canvas = document.createElement('canvas')
  canvas.width = Math.round(bitmap.width * scale)
  canvas.height = Math.round(bitmap.height * scale)
  canvas.getContext('2d').drawImage(bitmap, 0, 0, canvas.width, canvas.height)
  bitmap.close?.()

  const blob = await encode(canvas, quality)
  if (!blob || (blob.size >= file.size && file.size <= BUCKET_LIMIT)) return file

  const ext = blob.type === 'image/webp' ? 'webp' : 'jpg'
  const base = (file.name || 'imagen').replace(/\.[^.]+$/, '')
  return new File([blob], `${base}.${ext}`, { type: blob.type })
}

export function fileExtension(file) {
  const type = (file.type || 'image/png').toLowerCase()
  return type.includes('jpeg') ? 'jpg' : type.split('/')[1] || 'png'
}
