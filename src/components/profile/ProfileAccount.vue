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
  computed: {
    noticeClass() {
      return this.noticeError ? 'msg-error border-red-200' : 'msg-success border-secondary-200'
    }
  },
  methods: {
    askQuit() {
      this.confirmQuit = true
    },
    cancelQuit() {
      this.confirmQuit = false
    },
    askDelete() {
      this.showDeleteAccount = true
    },
    cancelDelete() {
      this.showDeleteAccount = false
    },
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
  <div class="panel p-6">
    <h2 class="title-section">Cuenta</h2>
    <p v-if="notice" class="msg border px-4 py-3 mb-4" :class="noticeClass" role="status">{{ notice }}</p>
    <div v-if="isSeller" class="account-row pb-5 mb-5 border-b border-gray-100">
      <div>
        <p class="m-0 font-semibold text-gray-800">Dejar de vender</p>
        <p class="m-0 text-sm text-gray-600">Tu cuenta sigue activa para comprar. Tus publicaciones se pausan y conservás tu historial de ventas.</p>
      </div>
      <button type="button" class="button button-danger-outline shrink-0" @click="askQuit">Dejar de vender</button>
    </div>
    <div class="account-row gap-4">
      <button type="button" class="button border-2 border-gray-300 text-gray-800 hover:bg-gray-50" @click="handleLogout">Cerrar sesión</button>
      <button type="button" class="text-sm font-semibold text-red-700 hover:underline self-start sm:self-auto" @click="askDelete">
        Quiero eliminar mi cuenta
      </button>
    </div>

    <ConfirmModal v-if="confirmQuit"
      title="¿Dejar de vender?"
      message="Se pausan todas tus publicaciones y ya no vas a poder publicar. Podés volver a activar tu cuenta de vendedor cuando quieras."
      confirm-text="Dejar de vender"
      :loading="quitting"
      @confirm="quitSelling"
      @cancel="cancelQuit" />

    <ConfirmModal v-if="showDeleteAccount"
      title="Eliminar cuenta"
      :message="deleteMessage"
      confirm-text="Escribir a soporte"
      :danger="false"
      @confirm="openDeleteSupport"
      @cancel="cancelDelete" />
  </div>
</template>
