<script>
import { unsubscribeFromNewsletter } from '../services/newsletter'

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i

export default {
  name: 'NewsletterUnsubscribe',
  data() {
    return {
      status: 'ask',
      busy: false
    }
  },
  computed: {
    token() {
      return String(this.$route.query.token || '')
    },
    validLink() {
      return UUID_PATTERN.test(this.token)
    },
    asking() {
      return this.validLink && this.status === 'ask'
    },
    title() {
      if (!this.validLink) return 'Este link no es válido'
      if (this.status === 'done') return 'Listo, te dimos de baja'
      if (this.status === 'missing') return 'Ya no estabas en la lista'
      if (this.status === 'error') return 'No pudimos darte de baja'
      return '¿Querés dejar de recibir el newsletter?'
    },
    text() {
      if (!this.validLink) return 'Usá el link "Darme de baja" que está al final de cualquier email del newsletter, o escribinos por Soporte.'
      if (this.status === 'done') return 'No vas a recibir más emails del newsletter de ProviDent. Si cambiás de idea, podés volver a anotarte en Noticias.'
      if (this.status === 'missing') return 'Este email ya se había dado de baja antes. No vas a recibir más emails del newsletter.'
      if (this.status === 'error') return 'Intentá de nuevo en unos minutos o escribinos por Soporte.'
      return 'Vas a dejar de recibir los avisos de eventos y novedades de ProviDent.'
    },
    buttonLabel() {
      return this.busy ? 'Dando de baja...' : 'Sí, darme de baja'
    }
  },
  methods: {
    async confirm() {
      this.busy = true
      try {
        this.status = await unsubscribeFromNewsletter(this.token) ? 'done' : 'missing'
      } catch (error) {
        console.error('Error al dar de baja del newsletter:', error)
        this.status = 'error'
      } finally {
        this.busy = false
      }
    }
  }
}
</script>

<template>
  <section class="page-narrow">
    <div class="page-narrow-container">
      <div class="unsubscribe-card">
        <h1 class="unsubscribe-title">{{ title }}</h1>
        <p class="unsubscribe-text">{{ text }}</p>
        <div class="unsubscribe-actions">
          <button v-if="asking" type="button" class="button button-primary" :disabled="busy" :aria-busy="busy" @click="confirm">{{ buttonLabel }}</button>
          <RouterLink to="/noticias" class="button button-outline">Ir a Noticias</RouterLink>
        </div>
      </div>
    </div>
  </section>
</template>
