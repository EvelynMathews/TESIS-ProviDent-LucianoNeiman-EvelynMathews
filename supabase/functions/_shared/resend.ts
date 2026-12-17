// Cliente mínimo de Resend (servicio de envío de emails). La clave solo existe en las Edge Functions.
const RESEND_BATCH_URL = 'https://api.resend.com/emails/batch'

/** Resend acepta hasta 100 emails por pedido. */
export const RESEND_BATCH_SIZE = 100

export interface OutgoingEmail {
  from: string
  to: string[]
  subject: string
  html: string
  text: string
  headers?: Record<string, string>
}

/** Envía una tanda. Si Resend la rechaza devuelve el motivo en lugar de cortar el envío completo. */
export async function sendEmailBatch(apiKey: string, emails: OutgoingEmail[]) {
  const response = await fetch(RESEND_BATCH_URL, {
    method: 'POST',
    headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(emails),
  })
  if (response.ok) return { sent: emails.length, error: null }
  const detail = await response.json().catch(() => ({}))
  return { sent: 0, error: String(detail?.message || `Resend respondió ${response.status}`) }
}
