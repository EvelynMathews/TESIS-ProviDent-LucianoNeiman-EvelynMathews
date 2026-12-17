// send-newsletter: envía el newsletter que escribe el admin desde el panel.
//
// Flujo:
//  1. Verifica que quien llama sea admin (por su JWT y la tabla user_roles).
//  2. Arma el email (asunto, mensaje y, si eligió una, el link a una noticia publicada).
//  3. En modo prueba lo manda a un solo email (el que elija el admin, o el suyo).
//     Si no, a todos los suscriptores, cada uno con su propio link de baja.
//  4. Envía por Resend en tandas de 100 y guarda el envío en newsletter_campaigns.
// La clave de Resend (RESEND_API_KEY) solo existe acá, nunca llega al navegador.
import { corsHeaders, json, fail } from '../_shared/cors.ts'
import { adminClient, userFromRequest } from '../_shared/orders.ts'
import { newsletterHtml, newsletterText } from '../_shared/newsletter-email.ts'
import { sendEmailBatch, RESEND_BATCH_SIZE, type OutgoingEmail } from '../_shared/resend.ts'
import { isAdmin } from '../_shared/admins.ts'

const DEFAULT_FROM = 'ProviDent <onboarding@resend.dev>'
const EMAIL_PATTERN = /^[^@\s]+@[^@\s]+\.[^@\s]+$/

interface Recipient {
  email: string
  unsubscribe_token: string | null
}

function buildEmail(from: string, recipient: Recipient, base: { subject: string; message: string; newsTitle?: string; newsUrl?: string; siteUrl: string }): OutgoingEmail {
  const unsubscribeUrl = recipient.unsubscribe_token
    ? `${base.siteUrl}/newsletter/baja?token=${recipient.unsubscribe_token}`
    : `${base.siteUrl}/newsletter/baja`
  const content = { ...base, unsubscribeUrl }
  return {
    from,
    to: [recipient.email],
    subject: base.subject,
    html: newsletterHtml(content),
    text: newsletterText(content),
    headers: { 'List-Unsubscribe': `<${unsubscribeUrl}>` },
  }
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders })
  if (req.method !== 'POST') return fail('METHOD_NOT_ALLOWED', 'Método no permitido', 405)

  const admin = adminClient()
  const user = await userFromRequest(admin, req)
  if (!user) return fail('UNAUTHORIZED', 'Tu sesión expiró. Volvé a iniciar sesión.', 401)

  if (!(await isAdmin(admin, user.id))) return fail('FORBIDDEN', 'Solo un administrador puede enviar el newsletter.', 403)

  let body: { subject?: string; message?: string; news_id?: string | null; test?: boolean; test_to?: string } = {}
  try { body = await req.json() } catch { /* cuerpo vacío */ }
  const subject = String(body.subject || '').trim()
  const message = String(body.message || '').trim()
  const test = body.test === true
  if (subject.length < 3 || subject.length > 150) return fail('INVALID_SUBJECT', 'El asunto tiene que tener entre 3 y 150 caracteres.')
  if (message.length < 10 || message.length > 10000) return fail('INVALID_MESSAGE', 'El mensaje tiene que tener entre 10 y 10.000 caracteres.')

  const apiKey = Deno.env.get('RESEND_API_KEY')
  if (!apiKey) return fail('EMAIL_NOT_CONFIGURED', 'Falta configurar el servicio de envío de emails (RESEND_API_KEY).', 503)
  const from = Deno.env.get('NEWSLETTER_FROM') || DEFAULT_FROM
  const siteUrl = (Deno.env.get('SITE_URL') || '').replace(/\/+$/, '')
  if (!siteUrl) return fail('SITE_URL_MISSING', 'Falta configurar SITE_URL.', 503)

  try {
    let newsTitle: string | undefined
    let newsUrl: string | undefined
    let newsId: string | null = null
    if (body.news_id) {
      const { data: news } = await admin
        .from('news')
        .select('id, title, slug, is_published')
        .eq('id', body.news_id)
        .maybeSingle()
      if (!news || !news.is_published) return fail('NEWS_NOT_FOUND', 'La noticia elegida no existe o no está publicada.')
      newsId = news.id
      newsTitle = news.title
      newsUrl = `${siteUrl}/noticias/${news.slug}`
    }

    let recipients: Recipient[]
    if (test) {
      const testTo = String(body.test_to || user.email || '').trim().toLowerCase()
      if (!EMAIL_PATTERN.test(testTo) || testTo.length > 254) return fail('INVALID_TEST_EMAIL', 'Escribí un email válido para recibir la prueba.')
      recipients = [{ email: testTo, unsubscribe_token: null }]
    } else {
      const { data, error } = await admin.from('newsletter_subscribers').select('email, unsubscribe_token')
      if (error) throw error
      recipients = data || []
    }
    if (recipients.length === 0) return fail('NO_SUBSCRIBERS', 'Todavía no hay suscriptores.')

    const base = { subject, message, newsTitle, newsUrl, siteUrl }
    const emails = recipients.map(r => buildEmail(from, r, base))

    let sent = 0
    let firstError: string | null = null
    for (let i = 0; i < emails.length; i += RESEND_BATCH_SIZE) {
      const result = await sendEmailBatch(apiKey, emails.slice(i, i + RESEND_BATCH_SIZE))
      sent += result.sent
      firstError = firstError || result.error
    }
    const failed = emails.length - sent

    if (!test) {
      await admin.from('newsletter_campaigns').insert({
        subject, body: message, news_id: newsId, sent_by: user.id,
        recipients_count: emails.length, sent_count: sent, failed_count: failed,
      })
    }

    if (sent === 0) return fail('SEND_FAILED', `No se pudo enviar: ${firstError}`, 502, { failed })
    return json({ test, recipients: emails.length, sent, failed, error: firstError })
  } catch (error) {
    console.error('send-newsletter', error)
    return fail('UNEXPECTED', 'No se pudo enviar el newsletter. Intentá de nuevo.', 500)
  }
})
