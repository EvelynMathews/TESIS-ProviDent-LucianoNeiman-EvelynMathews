<script>
import { subscribeToNewsletter, isValidEmail } from '../../services/newsletter'

export default {
  name: 'NewsletterSignup',
  data() {
    return {
      email: '',
      sending: false,
      subscribed: false,
      error: ''
    }
  },
  computed: {
    hasError() {
      return Boolean(this.error)
    },
    describedBy() {
      return this.hasError ? 'newsletter-error newsletter-privacy' : 'newsletter-privacy'
    },
    buttonLabel() {
      return this.sending ? 'Suscribiendo...' : 'Suscribirme'
    }
  },
  methods: {
    async submit() {
      if (this.sending) return
      if (!isValidEmail(this.email)) {
        this.error = 'Escribí un email válido, por ejemplo nombre@mail.com.'
        return
      }

      this.sending = true
      this.error = ''
      try {
        await subscribeToNewsletter(this.email)
        this.subscribed = true
      } catch (error) {
        console.error('Error al suscribir al newsletter:', error)
        this.error = 'No pudimos anotarte. Intentá de nuevo en unos minutos.'
      } finally {
        this.sending = false
      }
    },
    clearError() {
      this.error = ''
    }
  }
}
</script>

<template>
  <section class="newsletter-banner" aria-labelledby="newsletter-title">
    <div class="newsletter-icon" aria-hidden="true">
      <svg class="w-8 h-8" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" viewBox="0 0 24 24">
        <rect x="3" y="5" width="18" height="16" rx="2" />
        <path d="M8 3v4M16 3v4M3 10h18" />
        <path d="M12 13.5l1.1 2.2 2.4.35-1.75 1.7.4 2.4L12 19l-2.15 1.15.4-2.4-1.75-1.7 2.4-.35z" />
      </svg>
    </div>

    <div class="newsletter-text">
      <p class="newsletter-eyebrow">Newsletter</p>
      <h2 id="newsletter-title" class="newsletter-title">Enterate antes que nadie del próximo evento</h2>
      <p class="newsletter-copy">
        Congresos, jornadas de actualización, lanzamientos de materiales y novedades de ProviDent, directo en tu email.
      </p>
    </div>

    <div class="newsletter-form-area" aria-live="polite">
      <p v-if="subscribed" class="newsletter-done">
        <svg class="w-6 h-6 flex-shrink-0" fill="none" stroke="currentColor" stroke-width="2.5" viewBox="0 0 24 24" aria-hidden="true">
          <path stroke-linecap="round" stroke-linejoin="round" d="M5 13l4 4L19 7" />
        </svg>
        ¡Listo! Te vamos a avisar del próximo evento.
      </p>

      <form v-else class="newsletter-form" novalidate @submit.prevent="submit">
        <label for="newsletter-email" class="newsletter-label">Tu email</label>
        <div class="newsletter-row">
          <input id="newsletter-email" v-model="email" type="email" class="field-input" required
            autocomplete="email" inputmode="email" placeholder="nombre@mail.com"
            :aria-invalid="hasError" :aria-describedby="describedBy" @input="clearError" />
          <button type="submit" class="button button-lg newsletter-button" :disabled="sending" :aria-busy="sending">{{ buttonLabel }}</button>
        </div>
        <p v-if="hasError" id="newsletter-error" class="newsletter-error">{{ error }}</p>
        <p id="newsletter-privacy" class="newsletter-privacy">Solo usamos tu email para el newsletter. Podés darte de baja cuando quieras escribiendo a Soporte.</p>
      </form>
    </div>
  </section>
</template>
