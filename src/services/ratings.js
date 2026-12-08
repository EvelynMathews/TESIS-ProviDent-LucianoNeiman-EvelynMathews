/**
 * Ventas y calificaciones de los vendedores. Los totales salen de la función
 * `get_seller_stats` y el comprador vota con `rate_order_item`.
 */
import { supabase } from './supabase'

// Votos necesarios para mostrar el promedio (conviene subirlo cuando haya más ventas)
export const MIN_RATINGS = 1

// null: no se pudo consultar (distinto de "0 ventas")
export const EMPTY_STATS = { sales_count: null, rating_avg: null, rating_count: 0 }

export async function fetchSellerStats(sellerIds) {
  const ids = [...new Set(sellerIds.filter(Boolean))]
  if (!ids.length) return {}
  const { data, error } = await supabase.rpc('get_seller_stats', { p_seller_ids: ids })
  if (error) return {}
  return Object.fromEntries((data || []).map(row => [row.seller_id, {
    sales_count: Number(row.sales_count),
    rating_avg: row.rating_avg === null ? null : Number(row.rating_avg),
    rating_count: Number(row.rating_count)
  }]))
}

export const EMPTY_RATING = { rating_avg: null, rating_count: 0 }

/** Promedio de estrellas por producto: { [productId]: { rating_avg, rating_count } }. */
export async function fetchProductRatings(productIds) {
  const ids = [...new Set(productIds.filter(Boolean))]
  if (!ids.length) return {}
  const { data, error } = await supabase.rpc('get_product_ratings', { p_product_ids: ids })
  if (error) return {}
  return Object.fromEntries((data || []).map(row => [row.product_id, {
    rating_avg: Number(row.rating_avg),
    rating_count: Number(row.rating_count)
  }]))
}

export async function getMyRatings(orderItemIds) {
  if (!orderItemIds.length) return {}
  const { data, error } = await supabase
    .from('seller_ratings')
    .select('order_item_id, stars')
    .in('order_item_id', orderItemIds)
  if (error) return {}
  return Object.fromEntries((data || []).map(row => [row.order_item_id, row.stars]))
}

export async function rateOrderItem(orderItemId, stars) {
  const { error } = await supabase.rpc('rate_order_item', { p_order_item_id: orderItemId, p_stars: stars })
  if (error) throw error
}
