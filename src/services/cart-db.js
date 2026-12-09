/**
 * Consultas a Supabase del carrito de quien inició sesión.
 * `cart.js` decide qué hacer; acá solo se lee y se escribe en la base.
 */
import { supabase } from './supabase'
import { PRODUCT_FIELDS } from './cart-items'

const CART_ITEM_FIELDS = `
  id,
  cart_id,
  product_id,
  quantity,
  unit_price_snapshot,
  options_json,
  products (${PRODUCT_FIELDS}),
  rental_cart_items (start_date, end_date, start_time, end_time, total_days, calculated_price),
  plaster_service_cart_items (custom_description)
`

// Si varios componentes piden el carrito a la vez, comparten la misma consulta
// en lugar de crear un carrito cada uno.
const cartRequests = new Map()

export function initializeCart(userId) {
  if (!userId) return Promise.resolve(null)
  if (!cartRequests.has(userId)) {
    const request = findOrCreateCart(userId).then(cartId => {
      // Solo se recuerda si salió bien, así un error no queda guardado
      if (!cartId) cartRequests.delete(userId)
      return cartId
    })
    cartRequests.set(userId, request)
  }
  return cartRequests.get(userId)
}

// El carrito más antiguo del usuario (si quedaron duplicados de versiones anteriores, se usa siempre el mismo)
async function findCart(userId) {
  const { data, error } = await supabase
    .from('carts')
    .select('id')
    .eq('buyer_user_id', userId)
    .order('created_at', { ascending: true })
    .limit(1)
    .maybeSingle()
  if (error) throw error
  return data?.id || null
}

async function findOrCreateCart(userId) {
  try {
    const existingId = await findCart(userId)
    if (existingId) return existingId

    const { data, error } = await supabase
      .from('carts')
      .insert({ buyer_user_id: userId })
      .select('id')
      .single()
    if (error) {
      // 23505: otra pestaña lo creó al mismo tiempo (índice único por usuario)
      if (error.code === '23505') return await findCart(userId)
      throw error
    }
    return data.id
  } catch (error) {
    console.error('Error obteniendo el carrito:', error)
    return null
  }
}

/** Todos los ítems, con los precios ya actualizados por la base. */
export async function fetchCartRows(cartId) {
  await supabase.rpc('prepare_my_cart')
  const { data, error } = await supabase.from('cart_items').select(CART_ITEM_FIELDS).eq('cart_id', cartId)
  if (error) throw error
  return data
}

export async function findCartRow(cartId, productId) {
  const { data, error } = await supabase
    .from('cart_items')
    .select('id, quantity')
    .eq('cart_id', cartId)
    .eq('product_id', productId)
    .limit(1)
    .maybeSingle()
  if (error) throw error
  return data
}

/** Datos del producto para mostrarlo en el carrito; null si ya no está publicado. */
export async function fetchCartProduct(productId) {
  const { data, error } = await supabase.from('products').select(PRODUCT_FIELDS).eq('id', productId).maybeSingle()
  if (error) throw error
  return data
}

/** Guarda la cantidad y devuelve el precio que calculó la base. */
export async function saveCartQuantity(itemId, quantity) {
  const { data, error } = await supabase
    .from('cart_items')
    .update({ quantity })
    .eq('id', itemId)
    .select('unit_price_snapshot')
    .single()
  if (error) throw error
  return data.unit_price_snapshot
}

export async function deleteCartItem(itemId) {
  const { error } = await supabase.from('cart_items').delete().eq('id', itemId)
  if (error) throw error
}

export async function deleteAllCartItems(cartId) {
  const { error } = await supabase.from('cart_items').delete().eq('cart_id', cartId)
  if (error) throw error
}

/** Inserta el ítem (y los datos del alquiler o del trabajo) y devuelve { id, unit_price_snapshot }. */
export async function insertCartItem(cartId, item) {
  const { data: cartItem, error: itemError } = await supabase
    .from('cart_items')
    .insert({
      cart_id: cartId,
      product_id: item.product_id,
      quantity: item.quantity,
      unit_price_snapshot: item.price,
      options_json: item.options_json
    })
    .select('id, unit_price_snapshot')
    .single()
  if (itemError) throw itemError

  if (item.product_type === 'RENTAL' && item.rental) {
    const { start_date, end_date, start_time, end_time, total_days, calculated_price } = item.rental
    const { error: rentalError } = await supabase
      .from('rental_cart_items')
      .insert({ cart_item_id: cartItem.id, start_date, end_date, start_time, end_time, total_days, calculated_price })
    if (rentalError) {
      // Sin fechas el alquiler no sirve: no se deja a medias en el carrito
      await deleteCartItem(cartItem.id)
      throw rentalError
    }
  }

  if (item.product_type === 'PLASTER_SERVICE' && item.plaster) {
    const { error: plasterError } = await supabase
      .from('plaster_service_cart_items')
      .insert({ cart_item_id: cartItem.id, custom_description: item.plaster.custom_description })
    if (plasterError) throw plasterError
  }

  return cartItem
}
