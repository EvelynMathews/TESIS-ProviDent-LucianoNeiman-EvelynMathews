<script>
/** Cambiar la contraseña desde "Editar perfil": pide la actual y la nueva dos veces. */
import { changePassword } from '../../services/auth'
import { PASSWORD_HINT } from '../../services/password'

const EMPTY = { currentPassword: '', newPassword: '', confirmPassword: '' }

export default {
  name: 'PasswordChangeForm',
  data() {
    return {
      passwordHint: PASSWORD_HINT,
      form: { ...EMPTY },
      loading: false,
      success: false,
      error: ''
    }
  },
  computed: {
    submitLabel() {
      return this.loading ? 'Cambiando…' : 'Cambiar contraseña'
    }
  },
  methods: {
    async submit() {
      this.success = false
      this.error = ''
      this.loading = true
      try {
        const { currentPassword, newPassword, confirmPassword } = this.form
        await changePassword(currentPassword, newPassword, confirmPassword)
        this.success = true
        this.form = { ...EMPTY }
      } catch (error) {
        this.error = error.message
      } finally {
        this.loading = false
      }
    }
  }
}
</script>

<template>
  <form id="cambiar-contrasena" class="panel-form mt-6" novalidate @submit.prevent="submit">
    <h2 class="font-heading text-lg font-bold text-gray-800 m-0">Cambiar contraseña</h2>

    <p v-if="success" class="msg msg-success msg-big" role="status">Contraseña cambiada correctamente</p>
    <p v-if="error" class="msg msg-error msg-big" role="alert">{{ error }}</p>

    <div>
      <label for="current-password" class="field-label">Contraseña actual</label>
      <input id="current-password" v-model="form.currentPassword" type="password" required autocomplete="current-password" class="field-input" />
    </div>
    <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
      <div>
        <label for="new-password" class="field-label">Nueva contraseña</label>
        <input id="new-password" v-model="form.newPassword" type="password" required autocomplete="new-password" class="field-input" aria-describedby="new-password-hint" />
        <p id="new-password-hint" class="field-hint">{{ passwordHint }}</p>
      </div>
      <div>
        <label for="confirm-password" class="field-label">Repetí la nueva contraseña</label>
        <input id="confirm-password" v-model="form.confirmPassword" type="password" required autocomplete="new-password" class="field-input" />
      </div>
    </div>

    <div class="flex sm:justify-end">
      <button type="submit" class="button button-lg button-primary w-full sm:w-auto disabled:opacity-60" :disabled="loading">{{ submitLabel }}</button>
    </div>
  </form>
</template>
