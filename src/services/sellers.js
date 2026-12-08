/**
 * Servicio de gestión de roles y cuentas de pago para vendedores.
 * Propósito: Proporcionar funciones para verificar si el usuario actual
 * tiene el rol de vendedor y para facilitar la activación de dicho rol
 * y para leer y guardar sus datos de cobro.
 * Funcionamiento: `isCurrentUserSeller` consulta la tabla `user_roles`.
 * `grantSellerSelf` invoca una función RPC de la base de datos para
 * autootorgar el rol de vendedor. `getPayoutInfo` y `savePayoutInfo`
 * leen y guardan los datos bancarios en `payment_accounts`.
 */

import { supabase } from './supabase'

export async function isCurrentUserSeller() {
  const { data: me, error: uerr } = await supabase.auth.getUser()
  if (uerr || !me?.user?.id) return false
  const { data, error } = await supabase
    .from('user_roles')
    .select('role')
    .eq('user_id', me.user.id)
    .eq('role', 'SELLER')
    .limit(1)
  if (error) return false
  return Array.isArray(data) && data.length === 1
}

export async function grantSellerSelf() {
  const { error } = await supabase.rpc('grant_seller_self')
  if (error) throw error
  return true
}

const REVOKE_ERRORS = {
  pending_sales: 'Tenés ventas sin entregar o pagos en curso. Cuando las completes vas a poder dejar de vender.',
  pending_payouts: 'Todavía te debemos una liquidación. Cuando te la transfiramos vas a poder dejar de vender.'
}

export async function revokeSellerSelf() {
  const { error } = await supabase.rpc('revoke_seller_self')
  if (!error) return
  const key = Object.keys(REVOKE_ERRORS).find(k => error.message?.includes(k))
  throw new Error(REVOKE_ERRORS[key] || 'No pudimos desactivar tu cuenta de vendedor. Intentá de nuevo.')
}

export async function hasPaymentAccount() {
  const { data: me } = await supabase.auth.getUser()
  const uid = me?.user?.id
  if (!uid) return false
  const { data, error } = await supabase
    .from('payment_accounts')
    .select('id')
    .eq('user_id', uid)
    .limit(1)
  if (error) return false
  return Array.isArray(data) && data.length === 1
}

/**
 * Datos bancarios del vendedor para recibir sus cobros (CBU/CVU o alias).
 * Se guardan en payment_accounts.config_json.account. El admin los usa para transferirle.
 */
export async function getPayoutInfo() {
  const { data: session } = await supabase.auth.getSession()
  const uid = session?.session?.user?.id
  if (!uid) return null
  const { data, error } = await supabase
    .from('payment_accounts')
    .select('config_json')
    .eq('user_id', uid)
  if (error) return null
  return (data || []).map(r => r.config_json?.account).find(Boolean) || null
}

export async function savePayoutInfo(account) {
  const { data: session } = await supabase.auth.getSession()
  const uid = session?.session?.user?.id
  if (!uid) throw new Error('Tu sesión expiró. Volvé a iniciar sesión.')

  const clean = {
    holder_name: (account.holder_name || '').trim(),
    cuit: (account.cuit || '').replace(/\D/g, '') || null,
    cbu_cvu: (account.cbu_cvu || '').replace(/\D/g, '') || null,
    alias: (account.alias || '').trim().toUpperCase() || null,
    updated_at: new Date().toISOString(),
  }

  const { data: rows } = await supabase.from('payment_accounts').select('id').eq('user_id', uid)
  if (rows && rows.length) {
    const { error } = await supabase
      .from('payment_accounts')
      .update({ config_json: { account: clean }, updated_at: clean.updated_at })
      .eq('user_id', uid)
    if (error) throw error
  } else {
    const { error } = await supabase
      .from('payment_accounts')
      .insert({ user_id: uid, provider: 'MERCADOPAGO', config_json: { account: clean }, is_primary: true })
    if (error) throw error
  }
  return clean
}

/** Plan del vendedor logueado ('BASIC', 'PRO' o 'PREMIUM'), o null si no es vendedor. */
export async function getMySellerPlan() {
  const { data: me } = await supabase.auth.getUser()
  if (!me?.user?.id) return null
  const { data, error } = await supabase.from('user_sellers').select('plan').eq('user_id', me.user.id).maybeSingle()
  if (error) return null
  return data?.plan || null
}

export async function setMySellerPlan(plan) {
  const { error } = await supabase.rpc('set_my_seller_plan', { p_plan: plan })
  if (error) throw new Error(error.message?.includes('not_seller')
    ? 'Primero activá tu cuenta de vendedor.'
    : 'No pudimos cambiar tu plan. Intentá de nuevo.')
}
