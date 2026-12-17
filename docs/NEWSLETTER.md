# Newsletter

Cómo funciona el newsletter de ProviDent y cómo dejarlo andando.

## Cómo funciona

```
/noticias ──► se anota el email ──► tabla newsletter_subscribers
                                            │
/admin/newsletter/enviar ──► Edge Function send-newsletter ──► Resend ──► email a cada suscriptor
                                            │
                                            └─► tabla newsletter_campaigns (historial)

Email ──► "Darme de baja" ──► /newsletter/baja?token=… ──► función newsletter_unsubscribe
```

- **Anotarse:** cualquiera, con o sin cuenta, desde el recuadro al final de Noticias.
- **Escribir y enviar:** solo el admin, desde **Newsletter → Escribir newsletter**. Escribe un asunto y un mensaje, y si quiere suma el link a una noticia publicada. Primero puede mandar **una prueba** a un solo email: viene cargado el del admin, pero se puede cambiar.
- **Darse de baja:** cada email tiene un link con un código propio del suscriptor, así nadie puede dar de baja a otra persona. La página pide confirmar con un botón, porque algunos programas de email abren los links solos para revisarlos.
- **Historial:** en **Newsletter** se ven los envíos anteriores, con cuántos se entregaron.

La clave de Resend vive solo en la Edge Function, nunca en el navegador ni en el repo.

## Puesta en marcha

### 1. Cuenta de Resend

1. Crear una cuenta gratis en https://resend.com (3.000 emails por mes y 100 por día).
2. En **API Keys → Create API Key**, crear una clave con permiso **Sending access**.

### 2. Cargar la clave en Supabase

Desde la carpeta del proyecto (pide iniciar sesión en Supabase la primera vez):

```bash
npx supabase login
npx supabase link --project-ref ptnyqciqjzpuekwslbcv
npx supabase secrets set RESEND_API_KEY=LA_CLAVE_DE_RESEND
```

`SITE_URL` ya está cargado por Mercado Pago. Lo usa el link de baja y el link a la noticia.

### 3. Publicar la función

```bash
npx supabase functions deploy send-newsletter
```

### 4. Probar

En el panel: **Newsletter → Escribir newsletter**. En **Enviar la prueba a** escribir el email con el que se creó la cuenta de Resend y apretar **Enviar prueba**.

## Dominio propio (para enviar a todos)

Sin dominio verificado, Resend envía desde `onboarding@resend.dev` y **solo a la dirección con la que se creó la cuenta de Resend**. Alcanza para la demo, pero no para los suscriptores reales.

Para enviar a cualquier persona:

1. En Resend: **Domains → Add Domain** (por ejemplo `provident.com.ar`) y cargar en el proveedor del dominio los registros DNS que indica.
2. Cuando aparezca como verificado, elegir el remitente:

```bash
npx supabase secrets set NEWSLETTER_FROM="ProviDent <novedades@provident.com.ar>"
```

No hace falta volver a publicar la función.

## Archivos

- `supabase/functions/send-newsletter/index.ts`: verifica que sea admin, arma y envía los emails en tandas de 100, y guarda el historial.
- `supabase/functions/_shared/newsletter-email.ts`: el diseño del email (HTML y versión en texto).
- `supabase/functions/_shared/resend.ts`: el envío a Resend. `_shared/admins.ts`: verifica que quien llama sea admin.
- `src/services/newsletter.js`: anotarse, listar, enviar y darse de baja desde la app.
- `src/components/news/NewsletterSignup.vue`: el recuadro de Noticias.
- `src/pages/admin/Newsletter.vue` y `NewsletterSend.vue`: el panel.
- `src/pages/NewsletterUnsubscribe.vue`: la página de baja.
- Base de datos: `docs/database/patches/20261217150000_newsletter_subscribers.sql` y `20261217170000_newsletter_sending.sql`.
