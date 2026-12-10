/**
 * Servicio de métodos de envío del vendedor.
 * Propósito: Ofrecer una forma simple de configurar envíos (nombre, precio, demora y
 * provincias) sobre las tablas que ya existen en la base.
 * Funcionamiento: Un método (`shipping_methods`) tiene una zona por provincia que cubre
 * (`shipping_zones`) y cada zona tiene su tarifa (`shipping_rates`) con el mismo precio y demora.
 * Guardar reemplaza las zonas y tarifas del método por las nuevas. Los rangos de peso,
 * volumen y código postal no se usan en la app, por eso no se piden: cada zona cubre
 * la provincia completa (código postal 0000 a 9999).
 */
import { supabase } from './supabase'
import { formatMoney } from './format'

const WHOLE_PROVINCE = { postal_code_min: '0000', postal_code_max: '9999' }

const METHOD_FIELDS = `
  id, name, active,
  shipping_zones(id, province_id, zone_name),
  shipping_rates(price, eta_days),
  product_shipping_methods(count)
`

let provincesCache = null

export async function listProvinces() {
  if (provincesCache) return provincesCache
  const { data, error } = await supabase
    .from('provinces')
    .select('id, name')
    .order('name', { ascending: true })
  if (error) throw error
  provincesCache = data || []
  return provincesCache
}

async function currentUserId() {
  const { data } = await supabase.auth.getUser()
  const uid = data?.user?.id
  if (!uid) throw new Error('Tu sesión expiró. Volvé a iniciar sesión.')
  return uid
}

function toMethod(row, totalProvinces) {
  const zones = row.shipping_zones || []
  const rates = row.shipping_rates || []
  const prices = rates.map(r => Number(r.price))
  const etas = rates.map(r => r.eta_days).filter(n => n !== null && n !== undefined)
  const provinceIds = [...new Set(zones.map(z => z.province_id))]
  return {
    id: row.id,
    name: row.name,
    active: row.active !== false,
    price: prices.length ? Math.min(...prices) : null,
    eta_days: etas.length ? Math.max(...etas) : null,
    province_ids: provinceIds,
    province_names: zones.map(z => z.zone_name).sort((a, b) => a.localeCompare(b)),
    all_country: totalProvinces > 0 && provinceIds.length >= totalProvinces,
    configured: zones.length > 0 && rates.length > 0,
    products_count: row.product_shipping_methods?.[0]?.count || 0
  }
}

export async function listMyShippingMethods() {
  const uid = await currentUserId()
  const [{ data, error }, provinces] = await Promise.all([
    supabase.from('shipping_methods').select(METHOD_FIELDS).eq('seller_user_id', uid).order('name', { ascending: true }),
    listProvinces()
  ])
  if (error) throw error
  return (data || []).map(row => toMethod(row, provinces.length))
}

export async function getShippingMethod(id) {
  const [{ data, error }, provinces] = await Promise.all([
    supabase.from('shipping_methods').select(METHOD_FIELDS).eq('id', id).maybeSingle(),
    listProvinces()
  ])
  if (error) throw error
  return data ? toMethod(data, provinces.length) : null
}

async function nameIsTaken(uid, name, exceptId) {
  const { data, error } = await supabase
    .from('shipping_methods')
    .select('id, name')
    .eq('seller_user_id', uid)
  if (error) throw error
  const normalized = name.trim().toLowerCase()
  return (data || []).some(m => m.id !== exceptId && m.name.trim().toLowerCase() === normalized)
}

/**
 * Crea o actualiza un método con su precio, demora y provincias.
 * Devuelve el id del método.
 */
export async function saveShippingMethod({ id = null, name, active = true, price, eta_days, province_ids }) {
  const uid = await currentUserId()
  if (await nameIsTaken(uid, name, id)) {
    throw new Error('Ya tenés un método de envío con ese nombre.')
  }

  let methodId = id
  if (id) {
    const { data, error } = await supabase
      .from('shipping_methods')
      .update({ name: name.trim(), active })
      .eq('id', id)
      .select('id')
    if (error) throw error
    if (!data?.length) throw new Error('No tenés permiso para modificar este método.')
  } else {
    const { data, error } = await supabase
      .from('shipping_methods')
      .insert({ seller_user_id: uid, name: name.trim(), active })
      .select('id')
      .single()
    if (error) throw error
    methodId = data.id
  }

  const { error: delRatesError } = await supabase.from('shipping_rates').delete().eq('method_id', methodId)
  if (delRatesError) throw delRatesError
  const { error: delZonesError } = await supabase.from('shipping_zones').delete().eq('method_id', methodId)
  if (delZonesError) throw delZonesError

  const provinces = await listProvinces()
  const namesById = Object.fromEntries(provinces.map(p => [p.id, p.name]))
  const { data: zones, error: zonesError } = await supabase
    .from('shipping_zones')
    .insert(province_ids.map(pid => ({ method_id: methodId, province_id: pid, zone_name: namesById[pid] || 'Provincia', ...WHOLE_PROVINCE })))
    .select('id')
  if (zonesError) throw zonesError

  const { error: ratesError } = await supabase
    .from('shipping_rates')
    .insert(zones.map(z => ({ method_id: methodId, zone_id: z.id, price: Number(price), eta_days: Number(eta_days), active: true })))
  if (ratesError) throw ratesError

  return methodId
}

export async function setShippingMethodActive(id, active) {
  const { data, error } = await supabase
    .from('shipping_methods')
    .update({ active })
    .eq('id', id)
    .select('id')
  if (error) throw error
  if (!data?.length) throw new Error('No tenés permiso para modificar este método.')
}

export async function deleteShippingMethod(id) {
  const { data, error } = await supabase
    .from('shipping_methods')
    .delete()
    .eq('id', id)
    .select('id')
  if (error) throw error
  if (!data?.length) throw new Error('No tenés permiso para eliminar este método.')
}

/** Envío del carrito al domicilio elegido: uno por vendedor y método. Lo calcula la base. */
export async function quoteMyShipping(addressId) {
  const { data, error } = await supabase.rpc('quote_my_shipping', { p_address_id: addressId })
  if (error) throw error
  return (data || []).map(g => ({ ...g, price: Number(g.price) }))
}

/** Resumen del envío de un insumo para su detalle (null si no tiene método). */
export async function getProductShipping(productId) {
  const { data, error } = await supabase.rpc('get_product_shipping', { p_product_id: productId })
  if (error) return null
  return data
}

/** Id del método de envío de un insumo (null si no tiene). */
export async function getProductShippingMethodId(productId) {
  const { data, error } = await supabase.from('product_shipping_methods').select('method_id').eq('product_id', productId).maybeSingle()
  if (error) throw error
  return data?.method_id || null
}

/** Cambia el método de envío de un insumo propio. */
export async function setProductShippingMethod(productId, methodId) {
  const { error: delError } = await supabase.from('product_shipping_methods').delete().eq('product_id', productId)
  if (delError) throw delError
  if (!methodId) return
  const { error } = await supabase.from('product_shipping_methods').insert({ product_id: productId, method_id: methodId })
  if (error) throw error
}

/** Renglón sin método de envío: no se cobró nada, la entrega se coordina con el vendedor. */
export function isCoordinated(line) {
  return !line.method_id && !line.eta_days && !Number(line.price)
}

/** Texto del envío cuando no se cobró nada: gratis de verdad o a coordinar. */
export function freeShippingLabel(lines = []) {
  return lines.some(l => !isCoordinated(l)) ? 'Sin costo' : 'A coordinar con el vendedor'
}

/** Texto de entrega de un pedido: envío ya pago, a coordinar o una mezcla. */
export function deliveryNote(order) {
  const lines = order?.shipping || []
  const paid = lines.some(s => !isCoordinated(s))
  const coordinated = lines.some(isCoordinated) || (order?.items || []).some(i => i.product_type !== 'SUPPLY')
  if (paid && coordinated) return 'El envío cobrado ya está pago y cada vendedor te avisa cuando lo despacha. Lo demás se coordina con cada vendedor.'
  if (paid) return 'El envío ya está pago. Cada vendedor te avisa cuando lo despacha.'
  return 'La entrega se coordina con cada vendedor: te van a contactar por teléfono o email.'
}

export function etaLabel(days) {
  if (!days) return ''
  return days === 1 ? 'llega en 1 día hábil' : `llega en ${days} días hábiles`
}

export function formatShippingPrice(price) {
  if (price === null || price === undefined) return 'Sin precio'
  if (Number(price) === 0) return 'Gratis'
  return formatMoney(price)
}

export function shippingSummary(method) {
  if (!method.configured) return 'Falta completar precio y cobertura'
  const days = method.eta_days === 1 ? '1 día' : `${method.eta_days} días`
  const coverage = method.all_country ? 'Todo el país' : `${method.province_ids.length} ${method.province_ids.length === 1 ? 'provincia' : 'provincias'}`
  return `${formatShippingPrice(method.price)} · ${days} · ${coverage}`
}
