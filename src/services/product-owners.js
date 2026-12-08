import { supabase } from './supabase'
import { avatarPublicUrl } from './user-profiles'

export async function fetchOwnerNames(ids) {
  if (!ids || ids.length === 0) return {}
  const { data, error } = await supabase
    .from('public_user_profiles')
    .select('id, first_name, last_name, avatar_url')
    .in('id', Array.from(new Set(ids)))
  if (error) return {}
  const map = {}
  for (const r of data || []) {
    const name = `${r.first_name} ${r.last_name}`.trim()
    map[r.id] = { name, avatar_url: avatarPublicUrl(r.avatar_url) || null }
  }
  return map
}
