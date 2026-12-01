/**
 * Cotización de alquileres. El precio y las unidades libres los calcula la base
 * (`quote_rental`), que ve las reservas de todos los compradores.
 */
import { supabase } from './supabase'

export async function quoteRental(productId, startDate, endDate) {
  const { data, error } = await supabase.rpc('quote_rental', {
    p_product_id: productId,
    p_start: startDate,
    p_end: endDate
  })
  if (error) throw error
  const quote = data?.[0]
  return {
    days: quote?.total_days || 0,
    total: Number(quote?.total) || 0,
    available: quote?.available || 0
  }
}
