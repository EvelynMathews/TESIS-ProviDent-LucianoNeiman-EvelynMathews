import { supabase } from './supabase'
import { invokeEdgeFunction } from './edge-functions'

const EMAIL_PATTERN = /^[^@\s]+@[^@\s]+\.[^@\s]+$/
const ALREADY_SUBSCRIBED = '23505'

export function normalizeEmail(email) {
  return String(email || '').trim().toLowerCase()
}

export function isValidEmail(email) {
  const value = normalizeEmail(email)
  return value.length <= 254 && EMAIL_PATTERN.test(value)
}

// Si el email ya estaba anotado se responde igual que si fuera nuevo, así nadie puede averiguar quién está suscripto
export async function subscribeToNewsletter(email) {
  const { error } = await supabase
    .from('newsletter_subscribers')
    .insert({ email: normalizeEmail(email) })

  if (error && error.code !== ALREADY_SUBSCRIBED) throw error
}

export async function listNewsletterSubscribers() {
  const { data, error } = await supabase
    .from('newsletter_subscribers')
    .select('id, email, created_at')
    .order('created_at', { ascending: false })

  if (error) throw error
  return data || []
}

export async function deleteNewsletterSubscriber(id) {
  const { error } = await supabase
    .from('newsletter_subscribers')
    .delete()
    .eq('id', id)

  if (error) throw error
}

export async function listNewsletterCampaigns() {
  const { data, error } = await supabase
    .from('newsletter_campaigns')
    .select('id, subject, sent_at, recipients_count, sent_count, failed_count, news(title)')
    .order('sent_at', { ascending: false })

  if (error) throw error
  return data || []
}

export async function sendNewsletter({ subject, message, newsId = null, test = false, testTo = '' }) {
  try {
    return await invokeEdgeFunction('send-newsletter', { subject, message, news_id: newsId, test, test_to: testTo })
  } catch (error) {
    throw new Error(error.message || 'No pudimos conectarnos con el servicio de envío. Intentá de nuevo.')
  }
}

export async function unsubscribeFromNewsletter(token) {
  const { data, error } = await supabase.rpc('newsletter_unsubscribe', { p_token: token })
  if (error) throw error
  return data === true
}
