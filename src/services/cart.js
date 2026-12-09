/**
 * Carrito de compras.
 * Mantiene la lista `cartItems` (ref de Vue) que leen el navbar, el mini carrito, el catálogo y el checkout.
 * Con sesión se guarda en Supabase (`cart-db.js`); sin sesión, en localStorage (`guest-cart.js`),
 * y al iniciar sesión se pasa a Supabase (`mergeGuestCart`).
 * Los cambios se ven al instante en la lista y se guardan por detrás, sin volver a leer todo el carrito.
 */

import { ref } from 'vue'
import { supabase } from './supabase'
import { withUnavailable, toCartItems, buildCartItem } from './cart-items'
import { fetchOwnerNames } from './product-owners'
import { stockMessage, friendlyError } from './cart-stock'
import {
  initializeCart, fetchCartRows, findCartRow, fetchCartProduct,
  insertCartItem, saveCartQuantity, deleteCartItem, deleteAllCartItems
} from './cart-db'
import {
  readGuestCart, writeGuestCart, guestCartRows,
  findGuestItem, addGuestItem, setGuestQuantity, removeGuestItem
} from './guest-cart'

const cartItems = ref([])
let syncing = null

// La sesión se lee del navegador (sin ir al servidor); la base igual valida al usuario en cada consulta.
async function sessionUser() {
  const { data: { session } } = await supabase.auth.getSession()
  return session?.user || null
}

async function requireCart(userId) {
  const cartId = await initializeCart(userId)
  if (!cartId) throw new Error('No se pudo inicializar el carrito')
  return cartId
}

export async function fetchCartItems(userId) {
  if (!userId) {
    cartItems.value = []
    return
  }
  try {
    const cartId = await initializeCart(userId)
    if (!cartId) return
    cartItems.value = await toCartItems(await withUnavailable(await fetchCartRows(cartId)))
  } catch (error) {
    console.error('Error fetching cart items:', error)
  }
}

async function loadGuestItems() {
  try {
    cartItems.value = await toCartItems(await guestCartRows())
  } catch (error) {
    console.error('Error loading guest cart:', error)
  }
}

async function reloadCart() {
  const user = await sessionUser()
  if (user) await fetchCartItems(user.id)
  else await loadGuestItems()
}

export function getCartItems() {
  return cartItems
}

export function getCartCount() {
  return cartItems.value.reduce((total, item) => total + item.quantity, 0)
}

/** Solo suma lo que se puede comprar: lo pausado o eliminado queda en el carrito pero no cuenta. */
export function getCartTotal() {
  return cartItems.value.filter(item => !item.unavailable).reduce((total, item) => total + (item.price * item.quantity), 0)
}

/**
 * Agrega un producto al carrito.
 * @param {Object} productData - { id, product_type, price, quantity }
 *   Un insumo puede traer `preview` ({ name, image, unit, stock, seller }) para mostrarlo en el carrito
 *   antes de que responda la base; si falla, se saca.
 * @param {Object} typeSpecificData - { options_json, rental, plaster } según el tipo
 */
export async function addToCart(productData, typeSpecificData = {}) {
  const item = {
    product_id: productData.id,
    product_type: productData.product_type,
    quantity: productData.quantity || 1,
    price: productData.price,
    options_json: typeSpecificData.options_json || null,
    rental: typeSpecificData.rental || null,
    plaster: typeSpecificData.plaster || null
  }

  try {
    if (syncing) await syncing
    const user = await sessionUser()
    if (item.product_type === 'SUPPLY') return await addSupply(item, user, productData.preview)

    // Alquiler, prótesis y yeso: la base calcula el precio con fechas u opciones, así que se vuelve a leer
    if (user) {
      await insertCartItem(await requireCart(user.id), item)
      await fetchCartItems(user.id)
    } else {
      addGuestItem(item)
      await loadGuestItems()
    }
    return { success: true, message: 'Agregado al carrito' }
  } catch (error) {
    console.error('Error adding to cart:', error)
    if (error.friendly) return { success: false, message: error.message }
    if (error.message?.includes('rental_not_available')) {
      return { success: false, message: 'No hay disponibilidad para este período.' }
    }
    return { success: false, message: 'No pudimos agregarlo al carrito. Intentá de nuevo.' }
  }
}

// Insumos: se consulta el producto (stock y datos para mostrarlo) a la vez que se busca si ya estaba,
// y se suma solo el ítem nuevo a la lista en lugar de releer todo el carrito.
async function addSupply(item, user, preview) {
  const placeholder = preview && !cartItems.value.some(i => i.product_id === item.product_id)
    ? showPlaceholder(item, preview)
    : null
  try {
    return await saveSupply(item, user)
  } finally {
    if (placeholder) cartItems.value = cartItems.value.filter(i => i !== placeholder)
  }
}

// Ítem provisorio para que el carrito y el contador cambien en el momento; `pending` evita que se edite.
function showPlaceholder(item, preview) {
  const placeholder = {
    ...preview,
    id: `pending-${item.product_id}`,
    pending: true,
    unavailable: null,
    product_id: item.product_id,
    product_type: 'SUPPLY',
    price: item.price,
    quantity: item.quantity
  }
  cartItems.value = [...cartItems.value, placeholder]
  return cartItems.value[cartItems.value.length - 1]
}

async function saveSupply(item, user) {
  const cartId = user ? await requireCart(user.id) : null
  const [product, existing] = await Promise.all([
    fetchCartProduct(item.product_id),
    cartId ? findCartRow(cartId, item.product_id) : findGuestItem(item.product_id)
  ])

  const stock = Number(product?.supply_products?.stock_qty ?? 0)
  const quantity = (existing?.quantity || 0) + item.quantity
  if (quantity > stock) {
    throw friendlyError('No hay más unidades disponibles de este producto.')
  }

  if (existing) {
    const price = user ? await saveCartQuantity(existing.id, quantity) : setGuestQuantity(existing.id, quantity)
    const local = cartItems.value.find(i => i.id === existing.id)
    if (!local) {
      await reloadCart()
    } else {
      local.quantity = quantity
      local.stock = stock
      if (price != null) local.price = price
    }
    return { success: true, message: 'Cantidad actualizada' }
  }

  const [saved, owners] = await Promise.all([
    user ? insertCartItem(cartId, item) : { id: addGuestItem(item), unit_price_snapshot: item.price },
    fetchOwnerNames([product.owner_user_id])
  ])
  const row = { ...saved, product_id: item.product_id, quantity: item.quantity, options_json: null, products: product }
  cartItems.value = [...cartItems.value.filter(i => !i.pending || i.product_id !== item.product_id), buildCartItem(row, owners)]
  return { success: true, message: 'Agregado al carrito' }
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
        await saveCartQuantity(existing.id, existing.quantity + item.quantity)
      } else {
        await insertCartItem(cartId, item)
      }
    } catch (error) {
      console.error('Error moving guest item to cart:', error)
    }
  }
}

export async function removeFromCart(itemId) {
  if (isPending(itemId)) return
  try {
    const user = await sessionUser()
    if (user) await deleteCartItem(itemId)
    else removeGuestItem(itemId)
    cartItems.value = cartItems.value.filter(i => i.id !== itemId)
  } catch (error) {
    console.error('Error removing from cart:', error)
    throw error
  }
}

function isPending(itemId) {
  return cartItems.value.some(i => i.id === itemId && i.pending)
}

// Cambios de cantidad en espera por ítem: la pantalla se actualiza al instante y,
// si se tocan varios + seguidos, se guarda una sola vez con el valor final.
const pendingQuantities = new Map()
const SAVE_DELAY_MS = 400

export function updateQuantity(itemId, quantity) {
  const current = cartItems.value.find(i => i.id === itemId)
  if (current?.pending) return Promise.resolve()
  // Bajar siempre se puede; solo se frena al subir por encima del stock
  const growing = !current || quantity > current.quantity
  if (growing && current?.stock != null && quantity > current.stock) {
    return Promise.reject(friendlyError(stockMessage(current.stock)))
  }
  if (quantity <= 0) return removeFromCart(itemId)
  if (current) current.quantity = quantity

  return new Promise((resolve, reject) => {
    const pending = pendingQuantities.get(itemId) || { waiting: [] }
    clearTimeout(pending.timer)
    pending.waiting.push({ resolve, reject })
    pending.timer = setTimeout(() => saveQuantity(itemId, quantity), SAVE_DELAY_MS)
    pendingQuantities.set(itemId, pending)
  })
}

async function saveQuantity(itemId, quantity) {
  const { waiting } = pendingQuantities.get(itemId)
  pendingQuantities.delete(itemId)
  try {
    const user = await sessionUser()
    if (!user) {
      setGuestQuantity(itemId, quantity)
    } else {
      // La base recalcula el precio al guardar: se usa ese para que el total quede igual al del servidor
      const price = await saveCartQuantity(itemId, quantity)
      const item = cartItems.value.find(i => i.id === itemId)
      if (item) item.price = price
    }
    waiting.forEach(w => w.resolve())
  } catch (error) {
    console.error('Error updating quantity:', error)
    await reloadCart()
    waiting.forEach(w => w.reject(error))
  }
}

/** Vacía el carrito. La lista se vacía al instante; si la base falla, se vuelve a leer. */
export async function clearCart() {
  // Los cambios de cantidad que esperaban guardarse ya no hacen falta
  pendingQuantities.forEach(pending => {
    clearTimeout(pending.timer)
    pending.waiting.forEach(w => w.resolve())
  })
  pendingQuantities.clear()
  const previous = cartItems.value
  cartItems.value = []
  try {
    const user = await sessionUser()
    if (user) await deleteAllCartItems(await requireCart(user.id))
    else writeGuestCart([])
  } catch (error) {
    console.error('Error clearing cart:', error)
    cartItems.value = previous
    await reloadCart()
    throw error
  }
}

/** Sincroniza el carrito al cargar la aplicación. */
export async function syncCartWithSupabase() {
  if (syncing) return syncing
  syncing = (async () => {
    try {
      const user = await sessionUser()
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
