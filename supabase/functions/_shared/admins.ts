// Quién es admin se decide en un solo lugar: la tabla user_roles (rol ADMIN), igual que en la base.
import type { SupabaseClient } from 'npm:@supabase/supabase-js@2'

export async function isAdmin(admin: SupabaseClient, userId: string) {
  const { data } = await admin
    .from('user_roles')
    .select('user_id')
    .eq('user_id', userId)
    .eq('role', 'ADMIN')
    .maybeSingle()
  return Boolean(data)
}
