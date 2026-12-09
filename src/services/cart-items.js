/**
 * Arma los ítems del carrito tal como los muestran las páginas (nombre, imagen, vendedor,
 * datos del alquiler o del trabajo) a partir de las filas de Supabase o del carrito de invitado.
 */
import { fetchUnavailableProducts, unavailableLabel } from './unavailable-products'
import { pickPrimaryImage, productImageUrl } from './product-images'
import { fetchOwnerNames } from './product-owners'

export const PRODUCT_FIELDS = `
  id,
  name,
  description,
  product_type,
  owner_user_id,
  supply_products (unit_label, stock_qty),
  product_images (path, is_primary, position)
`

/** Lo pausado o eliminado vuelve con lo mínimo para mostrarlo en gris (no se puede comprar). */
export async function unavailableProducts(ids) {
  return (await fetchUnavailableProducts(ids)).map(p => ({
    ...p,
    product_images: p.image_path ? [{ path: p.image_path, is_primary: true }] : [],
    unavailable: unavailableLabel(p.reason)
  }))
}

export async function withUnavailable(rows) {
  const missing = rows.filter(r => !r.products)
  if (!missing.length) return rows
  const byId = Object.fromEntries((await unavailableProducts([...new Set(missing.map(r => r.product_id))])).map(p => [p.id, p]))
  return rows.map(r => r.products ? r : { ...r, products: byId[r.product_id] }).filter(r => r.products)
}

export async function toCartItems(rows) {
  const owners = await fetchOwnerNames(rows.map(item => item.products.owner_user_id).filter(Boolean))
  return rows.map(item => buildCartItem(item, owners))
}

/** Un ítem del carrito a partir de su fila y los nombres de los vendedores ({ [id]: { name, avatar_url } }). */
export function buildCartItem(item, owners = {}) {
  const product = item.products
  const owner = owners[product.owner_user_id] || { name: 'Vendedor', avatar_url: null }

  const image = productImageUrl(pickPrimaryImage(product.product_images || []))

  const baseItem = {
    // Un insumo agotado se muestra como no disponible: no suma al total ni se puede pagar
    unavailable: product.unavailable
      || (product.product_type === 'SUPPLY' && product.supply_products && Number(product.supply_products.stock_qty) <= 0 ? unavailableLabel('out_of_stock') : null),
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
}
