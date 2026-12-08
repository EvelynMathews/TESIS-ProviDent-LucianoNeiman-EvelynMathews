<script>
/**
 * Sección Cuenta de Mi perfil: dejar de vender, cerrar sesión y pedir la baja.
 * "Dejar de vender" quita el rol y pausa las publicaciones (la base lo impide si hay ventas en curso).
 * La baja de la cuenta se pide por email: se hace a mano desde el panel de administración.
 */
import { logout } from '../../services/auth'
import { SUPPORT } from '../../config/support'
import { revokeSellerSelf } from '../../services/sellers'
import { clearCatalogCache } from '../../services/cache'
import { expireProductCheckouts } from '../../services/checkout'
import ConfirmModal from '../ConfirmModal.vue'

export default {
  name: 'ProfileAccount',
  components: { ConfirmModal },
  props: {
    isSeller: { type: Boolean, default: false }
  },
  emits: ['seller-changed'],
  data() {
    return {
      confirmQuit: false,
      quitting: false,
      showDeleteAccount: false,
      notice: '',
      noticeError: false,
      deleteMessage: `Para dar de baja tu cuenta escribinos a ${SUPPORT.email} y la damos de baja a mano desde el panel de administración. Es más seguro para vos.`
    }
  },
  methods: {
    async handleLogout() {
      await logout()
      this.$router.push('/')
    },
    async quitSelling() {
      this.quitting = true
      try {
        await revokeSellerSelf()
        expireProductCheckouts()
        clearCatalogCache()
        window.dispatchEvent(new Event('seller:changed'))
        this.notice = 'Ya no sos vendedor. Tus publicaciones quedaron pausadas y podés volver cuando quieras.'
        this.noticeError = false
        this.$emit('seller-changed')
      } catch (error) {
        this.notice = error.message
        this.noticeError = true
      } finally {
        this.quitting = false
        this.confirmQuit = false
      }
    },
    openDeleteSupport() {
      window.location.href = `mailto:${SUPPORT.email}?subject=${encodeURIComponent('Baja de mi cuenta en ProviDent')}&body=${encodeURIComponent('Hola, quiero dar de baja mi cuenta. Mi email es: ')}`
      this.showDeleteAccount = false
    }
  }
}
</script>

<template>
  <div class="bg-white rounded-2xl border border-gray-200 p-6">
    <h2 class="font-heading text-xl font-bold text-gray-800 mb-4">Cuenta</h2>
    <p v-if="notice" class="mb-4 px-4 py-3 rounded-lg border text-sm" role="status"
      :class="noticeError ? 'border-red-200 bg-red-50 text-red-800' : 'border-secondary-200 bg-secondary-50 text-secondary-800'">
      {{ notice }}
    </p>
    <div v-if="isSeller" class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 pb-5 mb-5 border-b border-gray-100">
      <div>
        <p class="m-0 font-semibold text-gray-800">Dejar de vender</p>
        <p class="m-0 text-sm text-gray-600">Tu cuenta sigue activa para comprar. Tus publicaciones se pausan y conservás tu historial de ventas.</p>
      </div>
      <button type="button" @click="confirmQuit = true"
        class="h-11 px-5 shrink-0 border border-red-300 text-red-700 font-semibold rounded-lg hover:bg-red-50 transition">
        Dejar de vender
      </button>
    </div>
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
      <button type="button" @click="handleLogout"
        class="h-11 px-5 border-2 border-gray-300 text-gray-800 font-semibold rounded-lg hover:bg-gray-50 transition">
        Cerrar sesión
      </button>
      <button type="button" @click="showDeleteAccount = true" class="text-sm font-semibold text-red-700 hover:underline self-start sm:self-auto">
        Quiero eliminar mi cuenta
      </button>
    </div>

    <ConfirmModal v-if="confirmQuit"
      title="¿Dejar de vender?"
      message="Se pausan todas tus publicaciones y ya no vas a poder publicar. Podés volver a activar tu cuenta de vendedor cuando quieras."
      confirm-text="Dejar de vender"
      :loading="quitting"
      @confirm="quitSelling"
      @cancel="confirmQuit = false" />

    <ConfirmModal v-if="showDeleteAccount"
      title="Eliminar cuenta"
      :message="deleteMessage"
      confirm-text="Escribir a soporte"
      :danger="false"
      @confirm="openDeleteSupport"
      @cancel="showDeleteAccount = false" />
  </div>
</template>
