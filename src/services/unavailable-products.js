/**
 * Publicaciones que el comprador ya no puede ver (pausadas, eliminadas o de un vendedor que dejó de vender).
 * La base devuelve lo mínimo para mostrarlas en gris en el carrito, en un link viejo o para explicar
 * por qué se canceló un pago.
 */
import { supabase } from './supabase'

const REASON_LABELS = {
  paused: 'El vendedor pausó esta publicación',
  deleted: 'Esta publicación ya no existe',
  seller_inactive: 'El vendedor no está vendiendo por ahora',
  out_of_stock: 'Se agotó el stock'
}

export function unavailableLabel(reason) {
  return REASON_LABELS[reason] || 'No disponible'
}

/** [{ id, name, description, product_type, owner_user_id, image_path, reason }] de los ids que no están disponibles. */
export async function fetchUnavailableProducts(ids) {
  if (!ids?.length) return []
  const { data, error } = await supabase.rpc('get_unavailable_products', { p_ids: ids })
  if (error) {
    console.error('Error loading unavailable products:', error)
    return []
  }
  return data || []
}

/** true si el pedido tiene algún producto que el vendedor pausó o eliminó. */
export async function orderHasUnavailableProducts(orderId) {
  const { data: items } = await supabase.from('order_items').select('product_id').eq('order_id', orderId)
  const ids = [...new Set((items || []).map(i => i.product_id))]
  return (await fetchUnavailableProducts(ids)).length > 0
}
