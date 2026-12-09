<script>
export default {
  name: 'CartFeedback',
  props: {
    message: { type: String, default: '' },
    type: { type: String, default: '' },
    needsLogin: { type: Boolean, default: false }
  },
  computed: {
    boxClass() {
      return { success: 'feedback-success', error: 'feedback-error' }[this.type] || ''
    },
    showCartLink() {
      return !this.needsLogin && this.type === 'success'
    },
    loginLink() {
      return { path: '/login', query: { redirect: this.$route.fullPath } }
    }
  }
}
</script>

<template>
  <div v-if="message" class="feedback" role="status" aria-live="polite" :class="boxClass">
    <p class="font-semibold m-0">{{ message }}</p>
    <RouterLink v-if="needsLogin" :to="loginLink" class="button button-sm button-primary">Iniciar sesión</RouterLink>
    <RouterLink v-else-if="showCartLink" to="/carrito" class="button button-sm button-soft-green">Ver carrito</RouterLink>
  </div>
</template>
