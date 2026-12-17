// Plantilla del email del newsletter. Los programas de email (Gmail, Outlook) ignoran las hojas de estilo,
// por eso acá los estilos van escritos en cada etiqueta: es la única forma de que el email se vea bien.

export interface NewsletterContent {
  subject: string
  message: string
  newsTitle?: string
  newsUrl?: string
  unsubscribeUrl: string
  siteUrl: string
}

function escapeHtml(text: string) {
  return text
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;')
}

// Cada párrafo separado por una línea vacía es un <p>; los saltos simples quedan como <br>
function paragraphs(message: string) {
  return message
    .trim()
    .split(/\n\s*\n/)
    .map(block => `<p style="margin:0 0 16px;font-size:16px;line-height:1.6;color:#374151;">${escapeHtml(block).replace(/\n/g, '<br>')}</p>`)
    .join('')
}

export function newsletterHtml(content: NewsletterContent) {
  const newsButton = content.newsUrl
    ? `<p style="margin:8px 0 24px;"><a href="${escapeHtml(content.newsUrl)}" style="display:inline-block;background:#2A6FAF;color:#ffffff;text-decoration:none;font-weight:600;padding:12px 22px;border-radius:8px;">Leer: ${escapeHtml(content.newsTitle || 'la noticia completa')}</a></p>`
    : ''

  return `<!DOCTYPE html>
<html lang="es">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>${escapeHtml(content.subject)}</title></head>
<body style="margin:0;padding:0;background:#F5FEFF;font-family:Arial,Helvetica,sans-serif;">
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#F5FEFF;padding:24px 12px;">
    <tr><td align="center">
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:600px;background:#ffffff;border-radius:16px;overflow:hidden;border:1px solid #E3EEF8;">
        <tr><td style="background:#2A6FAF;padding:20px 28px;">
          <a href="${escapeHtml(content.siteUrl)}" style="color:#ffffff;text-decoration:none;font-size:22px;font-weight:700;">ProviDent</a>
          <p style="margin:4px 0 0;color:#E3EEF8;font-size:13px;">Newsletter del marketplace odontológico</p>
        </td></tr>
        <tr><td style="padding:28px;">
          <h1 style="margin:0 0 20px;font-size:24px;line-height:1.3;color:#122D46;">${escapeHtml(content.subject)}</h1>
          ${paragraphs(content.message)}
          ${newsButton}
        </td></tr>
        <tr><td style="padding:18px 28px;background:#F9FAFB;border-top:1px solid #E5E7EB;">
          <p style="margin:0;font-size:12px;line-height:1.5;color:#6B7280;">Recibís este email porque te anotaste al newsletter de ProviDent.
          <a href="${escapeHtml(content.unsubscribeUrl)}" style="color:#1A4369;">Darme de baja</a>.</p>
        </td></tr>
      </table>
    </td></tr>
  </table>
</body>
</html>`
}

export function newsletterText(content: NewsletterContent) {
  const news = content.newsUrl ? `\n\nLeer la noticia: ${content.newsUrl}` : ''
  return `${content.subject}\n\n${content.message.trim()}${news}\n\n--\nRecibís este email porque te anotaste al newsletter de ProviDent.\nDarme de baja: ${content.unsubscribeUrl}`
}
