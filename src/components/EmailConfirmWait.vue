<script>
/**
 * Pantalla de "Revisá tu email" después de crear la cuenta.
 * Si la persona confirma desde otro dispositivo (por ejemplo el celular), esta pantalla
 * lo detecta sola: cada tanto intenta iniciar sesión con los datos recién cargados
 * (solo quedan en memoria) y, cuando Supabase la deja entrar, sigue a `redirect`.
 */
import { login, resendConfirmation, translateAuthError } from '../services/auth'
import { showToast } from '../services/toast'

// Supabase limita los intentos de login por IP: 20 s deja margen de sobra
const CHECK_EVERY_MS = 20000
const GIVE_UP_AFTER_MS = 30 * 60 * 1000

export default {
  name: 'EmailConfirmWait',
  props: {
    email: { type: String, required: true },
    password: { type: String, required: true },
    redirect: { type: String, default: '/mi-perfil' },
    loginQuery: { type: Object, default: () => ({}) }
  },
  data() {
    return {
      checking: false,
      resending: false,
      resent: false,
      notice: '',
      waiting: true
    }
  },
  methods: {
    async check() {
      if (this.checking || !this.waiting || document.hidden) return
      this.checking = true
      try {
        await login(this.email, this.password)
        this.stop()
        showToast('¡Listo! Tu cuenta quedó activada.')
        this.$router.replace(this.redirect)
      } catch (error) {
        if (!/not confirmed/i.test(error?.message || '')) this.notice = translateAuthError(error?.message)
      } finally {
        this.checking = false
      }
    },
    async resend() {
      this.resending = true
      this.notice = ''
      try {
        await resendConfirmation(this.email)
        this.resent = true
      } catch (error) {
        this.notice = translateAuthError(error?.message)
      } finally {
        this.resending = false
      }
    },
    onVisible() {
      if (!document.hidden) this.check()
    },
    stop() {
      this.waiting = false
      clearInterval(this.timer)
      clearTimeout(this.giveUp)
      document.removeEventListener('visibilitychange', this.onVisible)
      window.removeEventListener('focus', this.onVisible)
    }
  },
  mounted() {
    this.timer = setInterval(this.check, CHECK_EVERY_MS)
    this.giveUp = setTimeout(() => this.stop(), GIVE_UP_AFTER_MS)
    document.addEventListener('visibilitychange', this.onVisible)
    window.addEventListener('focus', this.onVisible)
  },
  beforeUnmount() {
    this.stop()
  }
}
</script>

<template>
  <div class="bg-white rounded-2xl border border-gray-200 shadow-[0_12px_32px_-16px_rgba(18,45,70,0.25)] p-6 sm:p-8 text-center" role="status">
    <div class="w-16 h-16 mx-auto mb-5 rounded-full flex items-center justify-center bg-primary-50 text-primary" aria-hidden="true">
      <svg class="w-8 h-8" fill="none" stroke="currentColor" viewBox="0 0 24 24">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 8l7.89 5.26a2 2 0 002.22 0L21 8M5 19h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z" />
      </svg>
    </div>
    <h1 class="font-heading text-2xl sm:text-3xl font-bold text-gray-800 mb-2">Revisá tu email</h1>
    <p class="text-gray-600 mb-1">Te mandamos un link para activar tu cuenta a</p>
    <p class="text-lg font-semibold text-primary-700 mb-5 break-all">{{ email }}</p>
    <p class="text-sm text-gray-700 mb-5 max-w-sm mx-auto">
      Podés abrirlo desde el celular o desde esta computadora. Cuando lo confirmes, esta pantalla entra sola a tu cuenta.
    </p>

    <p v-if="waiting" class="inline-flex items-center gap-2 text-sm text-gray-600 mb-6">
      <svg class="w-4 h-4 animate-spin text-primary" fill="none" viewBox="0 0 24 24" aria-hidden="true">
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v4a4 4 0 00-4 4H4z"></path>
      </svg>
      Esperando la confirmación…
    </p>

    <p v-if="notice" class="text-sm text-red-800 bg-red-50 rounded-lg px-3 py-2 mb-4" role="alert">{{ notice }}</p>
    <p v-if="resent" class="text-sm text-secondary-800 bg-secondary-50 rounded-lg px-3 py-2 mb-4">Te lo volvimos a mandar. Revisá también la carpeta de spam.</p>

    <div class="flex flex-col sm:flex-row gap-3 justify-center">
      <button type="button" @click="check" :disabled="checking"
        class="h-12 px-6 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600 transition disabled:opacity-60">
        {{ checking ? 'Revisando…' : 'Ya lo confirmé' }}
      </button>
      <button type="button" @click="resend" :disabled="resending || resent"
        class="h-12 px-6 border-2 border-primary text-primary font-semibold rounded-lg hover:bg-primary-50 transition disabled:opacity-60">
        {{ resending ? 'Enviando…' : 'Reenviar email' }}
      </button>
    </div>
    <p class="mt-5 text-sm text-gray-600 m-0">
      ¿Ya activaste tu cuenta en otro dispositivo?
      <RouterLink :to="{ path: '/login', query: loginQuery }" class="font-semibold text-primary-700 hover:underline">Iniciá sesión</RouterLink>
    </p>
  </div>
</template>
