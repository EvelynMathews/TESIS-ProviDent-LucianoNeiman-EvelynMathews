import { supabase } from './supabase'
import { getCached, setCached, CATALOG_TTL } from './cache'
import { resolveProductImage, productImageUrl } from './product-images'
import { fetchOwnerNames } from './product-owners'
import { fetchUnavailableProducts } from './unavailable-products'
import { fetchSellerStats, fetchProductRatings, EMPTY_STATS, EMPTY_RATING } from './ratings'

// Insumos y alquileres sin stock cargado no se muestran (con stock 0 sí, como "Sin stock")
function hasStockLoaded(product) {
  return !['SUPPLY', 'RENTAL'].includes(product.product_type) || product.stock !== null
}

// Precio de cada período de alquiler a partir de las filas de rental_pricing
function rentalPrices(pricing = []) {
  const byPeriod = (period) => pricing.find(pr => pr.period === period)?.price || null
  return { price_day: byPeriod('1 day'), price_week: byPeriod('7 days'), price_month: byPeriod('30 days') }
}

// El precio "desde" de una prótesis es el más barato de su matriz de precios
function lowestPrice(prices = []) {
  return prices.length ? Math.min(...prices.map(pr => Number(pr.unit_price))) : 0
}

// Lo que no viene en la consulta de productos se pide todo a la vez, no uno después de otro
async function fetchListingExtras(products) {
  const ownerIds = products.map(p => p.owner_user_id)
  const [owners, stats, ratings, images] = await Promise.all([
    fetchOwnerNames(ownerIds),
    fetchSellerStats(ownerIds),
    fetchProductRatings(products.map(p => p.id)),
    Promise.all(products.map(resolveProductImage))
  ])
  return { owners, stats, ratings, images }
}

function sellerOf(product, owners, stats) {
  const owner = owners[product.owner_user_id] || { name: 'Vendedor', avatar_url: null }
  return { id: product.owner_user_id, username: owner.name, ...(stats[product.owner_user_id] || EMPTY_STATS), avatar_url: owner.avatar_url }
}

export async function listActiveProducts() {
  const cacheKey = 'products:active'
  const cached = getCached(cacheKey)
  if (cached) return cached

  const { data, error } = await supabase
    .from('products')
    .select(`
      id, name, description, product_type, owner_user_id, created_at,
      supply_products(unit_price, unit_label, stock_qty),
      plaster_service_products(base_price),
      rental_products(stock_qty, rental_pricing(period, price)),
      product_images(path, is_primary, position)
    `)
    .eq('is_active', true)
    .order('created_at', { ascending: false })

  if (error) throw error

  const { owners, stats, ratings, images } = await fetchListingExtras(data)

  const results = data.map((p, index) => {
    const result = {
      id: p.id,
      name: p.name,
      description: p.description,
      product_type: p.product_type,
      created_at: p.created_at,
      image: images[index],
      rating: ratings[p.id] || EMPTY_RATING,
      seller: sellerOf(p, owners, stats),
    }

    if (p.product_type === 'SUPPLY') {
      const supply = p.supply_products || {}
      result.price = supply.unit_price || 0
      result.unit = supply.unit_label || 'unidad'
      result.stock = supply.stock_qty ?? null
    } else if (p.product_type === 'PLASTER_SERVICE') {
      result.price = p.plaster_service_products?.base_price || 0
    } else if (p.product_type === 'RENTAL') {
      Object.assign(result, rentalPrices(p.rental_products?.rental_pricing))
      result.stock = p.rental_products?.stock_qty ?? null
    }

    return result
  })

  const visible = results.filter(hasStockLoaded)
  setCached(cacheKey, visible, CATALOG_TTL)
  return visible
}

export async function listActiveServices() {
  const cacheKey = 'services:active'
  const cached = getCached(cacheKey)
  if (cached) return cached

  const { data, error } = await supabase
    .from('products')
    .select(`
      id, name, description, product_type, owner_user_id, created_at,
      prosthesis_products(material_id, manufacturing_days, product_prices(unit_price)),
      plaster_service_products(base_price, manufacturing_days),
      rental_products(stock_qty, rental_pricing(period, price)),
      product_images(path, is_primary, position)
    `)
    .eq('is_active', true)
    .in('product_type', ['PROSTHESIS', 'PLASTER_SERVICE', 'RENTAL'])
    .order('created_at', { ascending: false })

  if (error) throw error

  const { owners, stats, ratings, images } = await fetchListingExtras(data)

  const results = data.map((p, index) => {
    const base = {
      id: p.id,
      name: p.name,
      description: p.description,
      product_type: p.product_type,
      image: images[index],
      rating: ratings[p.id] || EMPTY_RATING,
      seller: sellerOf(p, owners, stats)
    }

    if (p.product_type === 'PROSTHESIS') {
      const prosthesis = p.prosthesis_products || {}
      base.delivery_time = prosthesis.manufacturing_days ? `${prosthesis.manufacturing_days} días` : null
      base.category = 'Prótesis por encargo'
      base.price = lowestPrice(prosthesis.product_prices)
    } else if (p.product_type === 'PLASTER_SERVICE') {
      const service = p.plaster_service_products || {}
      base.price = service.base_price || 0
      base.delivery_time = service.manufacturing_days ? `${service.manufacturing_days} días` : null
      base.category = 'Modelado y vaciado'
    } else if (p.product_type === 'RENTAL') {
      const rental = p.rental_products || {}
      const pricing = [...(rental.rental_pricing || [])].sort((a, b) => a.price - b.price)
      base.stock = rental.stock_qty ?? null
      base.category = 'Alquiler de equipos'
      base.rental_pricing = pricing
      Object.assign(base, rentalPrices(pricing))
    }

    return base
  })

  const visible = results.filter(hasStockLoaded)
  setCached(cacheKey, visible, CATALOG_TTL)
  return visible
}

export async function listMyProducts() {
  const { data: me, error: uerr } = await supabase.auth.getUser()
  if (uerr || !me?.user?.id) throw new Error('No auth user')
  const { data, error } = await supabase
    .from('products')
    .select(`
      id, name, description, product_type, owner_user_id, created_at, is_active,
      supply_products(unit_price, unit_label, stock_qty),
      plaster_service_products(base_price),
      rental_products(stock_qty, rental_pricing(period, price)),
      product_images(path, is_primary, position)
    `)
    .eq('owner_user_id', me.user.id)
    .order('created_at', { ascending: false })
  if (error) throw error
  const owners = await fetchOwnerNames([me.user.id])
  return Promise.all((data || []).map(async (p) => {
    const image = await resolveProductImage(p)
    const supply = p.supply_products || {}
    const plaster = p.plaster_service_products || {}
    const owner = owners[p.owner_user_id] || { name: 'Vos', avatar_url: null }

    const result = {
      id: p.id,
      name: p.name,
      description: p.description,
      product_type: p.product_type,
      is_active: p.is_active,
      image,
      seller: { id: p.owner_user_id, username: owner.name, avatar_url: owner.avatar_url }
    }

    if (p.product_type === 'SUPPLY') {
      result.price = supply.unit_price || 0
      result.unit = supply.unit_label || 'unidad'
      result.stock = supply.stock_qty ?? null
    } else if (p.product_type === 'PLASTER_SERVICE') {
      result.price = plaster.base_price || 0
    } else if (p.product_type === 'RENTAL') {
      Object.assign(result, rentalPrices(p.rental_products?.rental_pricing))
      result.stock = p.rental_products?.stock_qty ?? null
    }

    return result
  }))
}

/** Link viejo a una publicación pausada o eliminada: lo mínimo para mostrarla como no disponible. */
async function unavailableProductById(id) {
  const [p] = await fetchUnavailableProducts([id])
  if (!p) return null
  const [image, owners] = await Promise.all([productImageUrl(p.image_path), fetchOwnerNames([p.owner_user_id])])
  const owner = owners[p.owner_user_id] || { name: 'Vendedor', avatar_url: null }
  return {
    id: p.id,
    name: p.name,
    description: p.description,
    product_type: p.product_type,
    is_active: false,
    unavailable: p.reason,
    image,
    seller: { id: p.owner_user_id, username: owner.name, ...EMPTY_STATS, avatar_url: owner.avatar_url, location: '' },
  }
}

export async function getProductById(id) {
  const { data, error } = await supabase
    .from('products')
    .select(`
      id, name, description, product_type, owner_user_id, created_at, is_active,
      supply_products(unit_price, unit_label, stock_qty, sku),
      prosthesis_products(material_id, manufacturing_days),
      plaster_service_products(base_price, notes, manufacturing_days),
      rental_products(stock_qty, refundable_deposit_amount),
      product_images(path, is_primary, position)
    `)
    .eq('id', id)
    .limit(1)
  if (error) throw error
  if (!Array.isArray(data) || data.length === 0) return unavailableProductById(id)

  const p = data[0]
  const image = await resolveProductImage(p)

  const [owners, stats, ratings] = await Promise.all([fetchOwnerNames([p.owner_user_id]), fetchSellerStats([p.owner_user_id]), fetchProductRatings([p.id])])
  const owner = owners[p.owner_user_id] || { name: 'Vendedor', avatar_url: null }

  const result = {
    id: p.id,
    name: p.name,
    description: p.description,
    product_type: p.product_type,
    is_active: p.is_active,
    image,
    rating: ratings[p.id] || EMPTY_RATING,
    seller: {
      id: p.owner_user_id,
      username: owner.name,
      ...(stats[p.owner_user_id] || EMPTY_STATS),
      avatar_url: owner.avatar_url,
      location: ''
    },
  }

  if (p.product_type === 'SUPPLY') {
    const supply = p.supply_products || {}
    result.price = supply.unit_price || 0
    result.unit = supply.unit_label || 'unidad'
    result.stock = supply.stock_qty ?? null
    result.sku = supply.sku || null
  } else if (p.product_type === 'PROSTHESIS') {
    const prosthesis = p.prosthesis_products || {}
    result.material_id = prosthesis.material_id
    result.manufacturing_days = prosthesis.manufacturing_days

    const { data: prices } = await supabase
      .from('product_prices')
      .select('work_type_id, tooth_group_id, unit_price')
      .eq('product_id', id)

    result.pricing_matrix = prices || []
  } else if (p.product_type === 'PLASTER_SERVICE') {
    const service = p.plaster_service_products || {}
    result.base_price = service.base_price || 0
    result.notes = service.notes
    result.manufacturing_days = service.manufacturing_days
  } else if (p.product_type === 'RENTAL') {
    const rental = p.rental_products || {}
    result.stock_qty = rental.stock_qty ?? null
    result.refundable_deposit_amount = rental.refundable_deposit_amount || 0

    const { data: pricing } = await supabase
      .from('rental_pricing')
      .select('period, price')
      .eq('product_id', id)
      .order('price', { ascending: true })

    result.rental_pricing = pricing || []

    const byPeriod = (period) => result.rental_pricing.find(pr => pr.period === period)?.price || null
    result.price_day = byPeriod('1 day')
    result.price_week = byPeriod('7 days')
    result.price_month = byPeriod('30 days')
  }

  return result
}

export async function listProvinces() {
  const { data, error } = await supabase
    .from('provinces')
    .select('id, name, code')
    .order('name', { ascending: true })
  if (error) return []
  return data || []
}
