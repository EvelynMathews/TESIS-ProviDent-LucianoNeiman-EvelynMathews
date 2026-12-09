/** Textos y controles de stock de los insumos del carrito. */

/** Aviso cuando la cantidad pedida supera lo que queda; '' si alcanza. */
export function stockWarning(item) {
  if (item?.unavailable || item?.stock == null || item.stock <= 0 || item.quantity <= item.stock) return ''
  return item.stock === 1
    ? 'Queda 1 disponible: bajá la cantidad para poder comprarlo.'
    : `Quedan ${item.stock} disponibles: bajá la cantidad para poder comprarlo.`
}

export function stockMessage(stock) {
  if (stock <= 0) return 'Este producto se agotó.'
  return stock === 1 ? 'Queda 1 disponible.' : `Quedan ${stock} disponibles.`
}

/** Error con texto para mostrarle al usuario tal cual. */
export function friendlyError(message) {
  return Object.assign(new Error(message), { friendly: true })
}
