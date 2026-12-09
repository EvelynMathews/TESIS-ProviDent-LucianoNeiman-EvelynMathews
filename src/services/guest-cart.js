/**
 * Carrito de quien no inició sesión: se guarda en localStorage y al loguearse
 * se pasa a Supabase (mergeGuestCart en cart.js).
 */
import { supabase } from './supabase'
import { PRODUCT_FIELDS, unavailableProducts } from './cart-items'

const GUEST_CART_KEY = 'provident-guest-cart'

export function readGuestCart() {
  try {
    return JSON.parse(localStorage.getItem(GUEST_CART_KEY)) || []
  } catch {
    return []
  }
}

export function writeGuestCart(items) {
  if (items.length === 0) localStorage.removeItem(GUEST_CART_KEY)
  else localStorage.setItem(GUEST_CART_KEY, JSON.stringify(items))
}

export function findGuestItem(productId) {
  return readGuestCart().find(i => i.product_id === productId) || null
}

/** Guarda un ítem nuevo y devuelve su id. */
export function addGuestItem(item) {
  const id = crypto.randomUUID()
  writeGuestCart([...readGuestCart(), { id, ...item }])
  return id
}

export function setGuestQuantity(itemId, quantity) {
  writeGuestCart(readGuestCart().map(i => (i.id === itemId ? { ...i, quantity } : i)))
}

export function removeGuestItem(itemId) {
  writeGuestCart(readGuestCart().filter(i => i.id !== itemId))
}

/** Filas del carrito de invitado con los datos actuales de cada producto, en el formato de Supabase. */
export async function guestCartRows() {
  const guest = readGuestCart()
  if (guest.length === 0) return []

  const { data, error } = await supabase
    .from('products')
    .select(PRODUCT_FIELDS)
    .in('id', [...new Set(guest.map(g => g.product_id))])
  if (error) throw error

  const missing = [...new Set(guest.map(g => g.product_id))].filter(id => !data.some(p => p.id === id))
  const productsById = Object.fromEntries([...data, ...await unavailableProducts(missing)].map(p => [p.id, p]))
  return guest
    .filter(g => productsById[g.product_id])
    .map(g => ({
      id: g.id,
      product_id: g.product_id,
      quantity: g.quantity,
      unit_price_snapshot: g.price,
      options_json: g.options_json,
      rental_cart_items: g.rental,
      plaster_service_cart_items: g.plaster,
      products: productsById[g.product_id]
    }))
}
