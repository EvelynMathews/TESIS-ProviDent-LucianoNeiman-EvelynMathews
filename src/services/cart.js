/**
 * Servicio de gestión del carrito de compras integrado con Supabase.
 * Propósito: Almacenar de forma reactiva los ítems que el usuario agrega
 * a su carrito antes de finalizar la compra.
 * Funcionamiento: Mantiene un array `cartItems` reactivo (Vue ref) que se
 * sincroniza con Supabase. Si el usuario no inició sesión, el carrito se guarda
 * en localStorage y al iniciar sesión se pasa a Supabase (`mergeGuestCart`).
 * Proporciona funciones CRUD para que los componentes accedan y modifiquen el carrito.
 */

import { ref } from 'vue'
import { supabase } from './supabase'
import { pickPrimaryImage, signedImageUrl } from './product-images'
import { fetchOwnerNames } from './product-owners'

const cartItems = ref([])
let currentUserId = null
let syncing = null

const GUEST_CART_KEY = 'provident-guest-cart'

const PRODUCT_FIELDS = `
  id,
  name,
  description,
  product_type,
  owner_user_id,
  supply_products (unit_label, stock_qty),
  product_images (path, is_primary, position)
`

function readGuestCart() {
  try {
    return JSON.parse(localStorage.getItem(GUEST_CART_KEY)) || []
  } catch {
    return []
  }
}

function writeGuestCart(items) {
  if (items.length === 0) localStorage.removeItem(GUEST_CART_KEY)
  else localStorage.setItem(GUEST_CART_KEY, JSON.stringify(items))
}

/**
 * Inicializa el carrito para un usuario específico
 * Crea un carrito si no existe, o retorna el existente
 */
// Promesas en curso por usuario: si varios componentes piden el carrito a la vez,
// comparten la misma consulta en lugar de crear un carrito cada uno.
const cartRequests = new Map()

function initializeCart(userId) {
  if (!userId) return Promise.resolve(null)

  currentUserId = userId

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

    const { data: newCart, error: createError } = await supabase
      .from('carts')
      .insert({ buyer_user_id: userId })
      .select('id')
      .single()

    if (createError) {
      // 23505: otra pestaña lo creó al mismo tiempo (índice único por usuario)
      if (createError.code === '23505') return await findCart(userId)
      throw createError
    }
    return newCart.id
  } catch (error) {
    console.error('Error obteniendo el carrito:', error)
    return null
  }
}

/**
 * Carga todos los items del carrito desde Supabase
 * Incluye joins con rental_cart_items y plaster_service_cart_items
 */
export async function fetchCartItems(userId) {
  if (!userId) {
    cartItems.value = []
    return
  }

  try {
    const cartId = await initializeCart(userId)
    if (!cartId) return

    // Actualiza los precios del carrito con los vigentes
    await supabase.rpc('prepare_my_cart')

    const { data, error } = await supabase
      .from('cart_items')
      .select(`
        id,
        cart_id,
        product_id,
        quantity,
        unit_price_snapshot,
        options_json,
        products (${PRODUCT_FIELDS}),
        rental_cart_items (
          start_date,
          end_date,
          start_time,
          end_time,
          total_days,
          calculated_price
        ),
        plaster_service_cart_items (
          custom_description
        )
      `)
      .eq('cart_id', cartId)

    if (error) {
      console.error('Error fetching cart items:', error)
      return
    }

    cartItems.value = await toCartItems(await withUnavailable(data))
  } catch (error) {
    console.error('Error in fetchCartItems:', error)
  }
}

const UNAVAILABLE_LABELS = {
  paused: 'El vendedor pausó esta publicación',
  deleted: 'Esta publicación ya no existe',
  seller_inactive: 'El vendedor no está vendiendo por ahora'
}

/** Publicaciones que el comprador ya no puede leer: se devuelven con lo mínimo para mostrarlas en gris. */
async function unavailableProducts(ids) {
  if (!ids.length) return []
  const { data, error } = await supabase.rpc('get_unavailable_products', { p_ids: ids })
  if (error) {
    console.error('Error loading unavailable products:', error)
    return []
  }
  return (data || []).map(p => ({
    ...p,
    product_images: p.image_path ? [{ path: p.image_path, is_primary: true }] : [],
    unavailable: UNAVAILABLE_LABELS[p.reason] || 'No disponible'
  }))
}

async function withUnavailable(rows) {
  const missing = rows.filter(r => !r.products)
  if (!missing.length) return rows
  const byId = Object.fromEntries((await unavailableProducts([...new Set(missing.map(r => r.product_id))])).map(p => [p.id, p]))
  return rows.map(r => r.products ? r : { ...r, products: byId[r.product_id] }).filter(r => r.products)
}

async function toCartItems(rows) {
  const ownerIds = rows.map(item => item.products.owner_user_id).filter(Boolean)
  const owners = await fetchOwnerNames(ownerIds)

  return Promise.all(rows.map(async (item) => {
    const product = item.products
    const owner = owners[product.owner_user_id] || { name: 'Vendedor', avatar_url: null }

    let imgPath = pickPrimaryImage(product.product_images || [])
    const image = await signedImageUrl(imgPath)

    const baseItem = {
      unavailable: product.unavailable || null,
      id: item.id,
      product_id: item.product_id,
      name: product.name,
      description: product.description,
      product_type: product.product_type,
      image,
      price: item.unit_price_snapshot,
      quantity: item.quantity,
      seller: {
        id: product.owner_user_id,
        username: owner.name,
        avatar_url: owner.avatar_url
      }
    }

    if (product.product_type === 'SUPPLY' && product.supply_products) {
      baseItem.unit = product.supply_products.unit_label
      baseItem.stock = product.supply_products.stock_qty
    }

    if (product.product_type === 'RENTAL' && item.rental_cart_items) {
      baseItem.rental_details = item.rental_cart_items
    }

    if (product.product_type === 'PLASTER_SERVICE' && item.plaster_service_cart_items) {
      baseItem.custom_description = item.plaster_service_cart_items.custom_description
    }

    if (product.product_type === 'PROSTHESIS' && item.options_json) {
      baseItem.config = item.options_json
    }

    return baseItem
  }))
}

async function loadGuestItems() {
  const guest = readGuestCart()
  if (guest.length === 0) {
    cartItems.value = []
    return
  }

  const { data, error } = await supabase
    .from('products')
    .select(PRODUCT_FIELDS)
    .in('id', [...new Set(guest.map(g => g.product_id))])
  if (error) {
    console.error('Error loading guest cart:', error)
    return
  }

  const missing = [...new Set(guest.map(g => g.product_id))].filter(id => !data.some(p => p.id === id))
  const productsById = Object.fromEntries([...data, ...await unavailableProducts(missing)].map(p => [p.id, p]))
  const rows = guest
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
  cartItems.value = await toCartItems(rows)
}

export function getCartItems() {
  return cartItems
}

export function getCartCount() {
  return cartItems.value.reduce((total, item) => total + item.quantity, 0)
}

/**
 * Agrega un producto al carrito
 * @param {Object} productData - Datos del producto
 * @param {string} productData.id - ID del producto
 * @param {string} productData.product_type - SUPPLY | PROSTHESIS | RENTAL | PLASTER_SERVICE
 * @param {number} productData.price - Precio unitario
 * @param {number} productData.quantity - Cantidad
 * @param {Object} typeSpecificData - Datos específicos del tipo de producto
 */
export async function addToCart(productData, typeSpecificData = {}) {
  try {
    const item = {
      product_id: productData.id,
      product_type: productData.product_type,
      quantity: productData.quantity || 1,
      price: productData.price,
      options_json: typeSpecificData.options_json || null,
      rental: typeSpecificData.rental || null,
      plaster: typeSpecificData.plaster || null
    }

    if (item.product_type === 'SUPPLY' && !(await hasStockFor(item))) {
      return { success: false, message: 'No hay más unidades disponibles de este producto.' }
    }

    const { data: { user } } = await supabase.auth.getUser()
    if (!user) return addToGuestCart(item)

    const cartId = await initializeCart(user.id)
    if (!cartId) throw new Error('No se pudo inicializar el carrito')

    const { data: existingItem, error: existingError } = await supabase
      .from('cart_items')
      .select('id, quantity')
      .eq('cart_id', cartId)
      .eq('product_id', item.product_id)
      .limit(1)
      .maybeSingle()
    if (existingError) throw existingError

    if (existingItem && item.product_type === 'SUPPLY') {
      const { error } = await supabase
        .from('cart_items')
        .update({ quantity: existingItem.quantity + item.quantity })
        .eq('id', existingItem.id)
      if (error) throw error
      await fetchCartItems(user.id)
      return { success: true, message: 'Cantidad actualizada' }
    }

    await insertCartItem(cartId, item)
    await fetchCartItems(user.id)

    return { success: true, message: 'Agregado al carrito' }
  } catch (error) {
    console.error('Error adding to cart:', error)
    if (error.message?.includes('rental_not_available')) {
      return { success: false, message: 'No hay disponibilidad para este período.' }
    }
    return { success: false, message: 'No pudimos agregarlo al carrito. Intentá de nuevo.' }
  }
}

async function hasStockFor(item) {
  const { data, error } = await supabase
    .from('supply_products')
    .select('stock_qty')
    .eq('product_id', item.product_id)
    .maybeSingle()
  if (error) throw error
  const inCart = cartItems.value.find(i => i.product_id === item.product_id)?.quantity || 0
  return inCart + item.quantity <= Number(data?.stock_qty ?? 0)
}

async function addToGuestCart(item) {
  const items = readGuestCart()
  const existing = items.find(i => i.product_id === item.product_id)
  let message = 'Producto agregado al carrito'

  if (existing && item.product_type === 'SUPPLY') {
    existing.quantity += item.quantity
    message = 'Cantidad actualizada'
  } else {
    items.push({ id: crypto.randomUUID(), ...item })
  }

  writeGuestCart(items)
  await loadGuestItems()
  return { success: true, message }
}

async function insertCartItem(cartId, item) {
  const { data: cartItem, error: itemError } = await supabase
    .from('cart_items')
    .insert({
      cart_id: cartId,
      product_id: item.product_id,
      quantity: item.quantity,
      unit_price_snapshot: item.price,
      options_json: item.options_json
    })
    .select('id')
    .single()

  if (itemError) throw itemError

  if (item.product_type === 'RENTAL' && item.rental) {
    const { error: rentalError } = await supabase
      .from('rental_cart_items')
      .insert({
        cart_item_id: cartItem.id,
        start_date: item.rental.start_date,
        end_date: item.rental.end_date,
        start_time: item.rental.start_time,
        end_time: item.rental.end_time,
        total_days: item.rental.total_days,
        calculated_price: item.rental.calculated_price
      })

    if (rentalError) {
      // Sin fechas el alquiler no sirve: no se deja a medias en el carrito
      await supabase.from('cart_items').delete().eq('id', cartItem.id)
      throw rentalError
    }
  }

  if (item.product_type === 'PLASTER_SERVICE' && item.plaster) {
    const { error: plasterError } = await supabase
      .from('plaster_service_cart_items')
      .insert({
        cart_item_id: cartItem.id,
        custom_description: item.plaster.custom_description
      })

    if (plasterError) throw plasterError
  }
}

async function mergeGuestCart(userId) {
  const guest = readGuestCart()
  if (guest.length === 0) return

  writeGuestCart([])
  const cartId = await initializeCart(userId)
  if (!cartId) return

  await fetchCartItems(userId)
  for (const item of guest) {
    const existing = cartItems.value.find(i => i.product_id === item.product_id)
    try {
      if (existing && item.product_type === 'SUPPLY') {
        await supabase.from('cart_items').update({ quantity: existing.quantity + item.quantity }).eq('id', existing.id)
      } else {
        await insertCartItem(cartId, item)
      }
    } catch (error) {
      console.error('Error moving guest item to cart:', error)
    }
  }
}

export async function removeFromCart(itemId) {
  try {
    const { data: { user } } = await supabase.auth.getUser()
    if (!user) {
      writeGuestCart(readGuestCart().filter(i => i.id !== itemId))
      await loadGuestItems()
      return
    }

    const { error } = await supabase
      .from('cart_items')
      .delete()
      .eq('id', itemId)

    if (error) throw error

    await fetchCartItems(user.id)
  } catch (error) {
    console.error('Error removing from cart:', error)
  }
}

export async function updateQuantity(itemId, quantity) {
  try {
    if (quantity <= 0) {
      await removeFromCart(itemId)
      return
    }

    const { data: { user } } = await supabase.auth.getUser()
    if (!user) {
      writeGuestCart(readGuestCart().map(i => (i.id === itemId ? { ...i, quantity } : i)))
      await loadGuestItems()
      return
    }

    const { error } = await supabase
      .from('cart_items')
      .update({ quantity })
      .eq('id', itemId)

    if (error) throw error

    await fetchCartItems(user.id)
  } catch (error) {
    console.error('Error updating quantity:', error)
  }
}

/** Solo suma lo que se puede comprar: lo pausado o eliminado queda en el carrito pero no cuenta. */
export function getCartTotal() {
  return cartItems.value.filter(item => !item.unavailable).reduce((total, item) => total + (item.price * item.quantity), 0)
}

/**
 * Sincroniza el carrito al cargar la aplicación
 */
export async function syncCartWithSupabase() {
  if (syncing) return syncing
  syncing = (async () => {
    try {
      const { data: { user } } = await supabase.auth.getUser()
      if (user) {
        await mergeGuestCart(user.id)
        await fetchCartItems(user.id)
      } else {
        await loadGuestItems()
      }
    } catch (error) {
      console.error('Error syncing cart:', error)
    } finally {
      syncing = null
    }
  })()
  return syncing
}
