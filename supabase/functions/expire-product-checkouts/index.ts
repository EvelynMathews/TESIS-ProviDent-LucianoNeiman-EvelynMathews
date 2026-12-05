// expire-product-checkouts: vence los links de pago abiertos de pedidos que incluyen publicaciones
// pausadas o eliminadas, para que el comprador ya no pueda pagarlas en Mercado Pago, y cancela esos
// pedidos: al volver a ProviDent el comprador ve que se cancelaron y por qué.
// Si igual llega un pago (por ejemplo, ya estaba pagando), la base cancela el pedido y queda para devolver.
//
// Recibe { product_ids?: string[] }. Sin ids toma todas las publicaciones pausadas del usuario
// (se usa al dejar de vender). Solo actúa sobre publicaciones que no están activas y que son del
// usuario (o de cualquiera si es admin).
import { corsHeaders, json, fail } from '../_shared/cors.ts'
import { adminClient, userFromRequest } from '../_shared/orders.ts'
import { expirePreference } from '../_shared/mercadopago.ts'

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
  if (req.method !== 'POST') return fail('METHOD_NOT_ALLOWED', 'Método no permitido', 405)

  const admin = adminClient()
  const user = await userFromRequest(admin, req)
  if (!user) return fail('UNAUTHORIZED', 'Tu sesión expiró. Volvé a iniciar sesión.', 401)

  let body: { product_ids?: unknown } = {}
  try { body = await req.json() } catch { /* cuerpo vacío */ }
  const ids = Array.isArray(body.product_ids)
    ? body.product_ids.filter((id): id is string => typeof id === 'string' && UUID_RE.test(id)).slice(0, 100)
    : []

  try {
    const { data: isAdmin } = await admin.rpc('is_admin', { _uid: user.id })

    let query = admin.from('products').select('id').eq('is_active', false)
    if (ids.length) query = query.in('id', ids)
    if (!isAdmin) query = query.eq('owner_user_id', user.id)
    const { data: products, error: productsError } = await query
    if (productsError) throw productsError
    const productIds = (products || []).map((p: { id: string }) => p.id)
    if (!productIds.length) return json({ expired: 0 })

    const { data: items, error: itemsError } = await admin
      .from('order_items')
      .select('order_id, orders!inner(status, payments(status, provider_pref_id))')
      .in('product_id', productIds)
      .eq('orders.status', 'CREATED')
    if (itemsError) throw itemsError

    const prefs = new Set<string>()
    const orderIds = new Set<string>()
    for (const item of items || []) {
      const payments = (item as any).orders?.payments || []
      if (payments.some((p: any) => p.status === 'APPROVED')) continue
      orderIds.add((item as any).order_id)
      for (const p of payments) {
        if (p.provider_pref_id && p.status === 'PENDING') prefs.add(p.provider_pref_id)
      }
    }

    const results = await Promise.allSettled([...prefs].map(id => expirePreference(id)))
    results.forEach((r, i) => {
      if (r.status === 'rejected') console.error('No se pudo vencer la preferencia', [...prefs][i], r.reason)
    })
    // Si igual llega un pago, reactivate_paid_order no lo confirma porque la publicación no está activa
    if (orderIds.size) {
      await admin.from('orders').update({ status: 'CANCELED', updated_at: new Date().toISOString() })
        .in('id', [...orderIds]).eq('status', 'CREATED')
    }
    return json({ expired: results.filter(r => r.status === 'fulfilled').length, canceled: orderIds.size })
  } catch (e) {
    console.error('expire-product-checkouts', e)
    return fail('INTERNAL', 'No pudimos vencer los links de pago.', 500)
  }
})
