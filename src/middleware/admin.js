/**
 * Protege las rutas de /admin: sin sesión o sin rol de admin manda al login del panel.
 */
import { supabase } from '../services/supabase'
import { isAdmin } from '../services/admin'

export async function requireAdmin(to, from, next) {
  const { data } = await supabase.auth.getUser()

  if (!data?.user) {
    return next('/admin/login')
  }

  const admin = await isAdmin(data.user.id).catch(() => false)

  if (!admin) {
    // No es admin: se le niega el acceso sin cerrar su sesión de comprador/vendedor
    return next({ path: '/admin/login', query: { denied: '1' } })
  }

  next()
}
