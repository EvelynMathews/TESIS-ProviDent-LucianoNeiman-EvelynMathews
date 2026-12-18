/**
 * Búsqueda, filtro por tipo y orden del catálogo. Son funciones puras: reciben la lista y devuelven otra.
 */
import { rentalPrice } from './format'
import { catalogTypes, SERVICE_TYPES } from '../data/catalog'

export const SORT_OPTIONS = [
  { value: 'recent', label: 'Más recientes' },
  { value: 'price-asc', label: 'Menor precio' },
  { value: 'price-desc', label: 'Mayor precio' },
  { value: 'name', label: 'Nombre (A-Z)' },
]

// Sin mayúsculas ni tildes: "protesis" encuentra "Prótesis"
function normalize(text) {
  return String(text || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '')
}

export function validSort(value) {
  return SORT_OPTIONS.some(o => o.value === value) ? value : 'recent'
}

/** Tipos de producto de un filtro de la URL (`?tipo=`). null = todos. */
export function typesForSlug(slug) {
  if (slug === 'servicios') return SERVICE_TYPES
  const match = catalogTypes.find(t => t.slug === slug)
  return match ? [match.id] : null
}

/** Cuántas publicaciones muestra cada sección destacada de la portada. */
export const FEATURED_COUNT = 3

/** Los más nuevos que no son servicios; los servicios tienen su propia sección en la portada. */
export function featuredProducts(products, count = FEATURED_COUNT) {
  return products.filter(p => !SERVICE_TYPES.includes(p.product_type)).slice(0, count)
}

export function catalogTitle(slug) {
  if (slug === 'servicios') return 'Servicios'
  const match = catalogTypes.find(t => t.slug === slug)
  return match ? match.name : 'Catálogo'
}

/** Busca en el nombre, la descripción y el vendedor. */
export function filterProducts(products, { types = null, query = '' } = {}) {
  const q = normalize(query.trim())
  return products.filter(p => {
    if (types && !types.includes(p.product_type)) return false
    if (!q) return true
    return normalize(p.name).includes(q) || normalize(p.description).includes(q) || normalize(p.seller?.username).includes(q)
  })
}

function priceOf(product) {
  return Number(product.product_type === 'RENTAL' ? rentalPrice(product).amount : product.price ?? 0)
}

const SORTERS = {
  'price-asc': (a, b) => priceOf(a) - priceOf(b),
  'price-desc': (a, b) => priceOf(b) - priceOf(a),
  name: (a, b) => a.name.localeCompare(b.name, 'es'),
  recent: (a, b) => new Date(b.created_at || 0) - new Date(a.created_at || 0)
}

export function sortProducts(products, sortBy) {
  return [...products].sort(SORTERS[sortBy] || SORTERS.recent)
}
