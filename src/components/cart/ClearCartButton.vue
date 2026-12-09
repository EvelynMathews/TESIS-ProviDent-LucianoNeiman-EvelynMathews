<script>
/** Botón "Vaciar carrito" con confirmación. Lo usan /carrito y el mini carrito del navbar. */
import { clearCart } from '../../services/cart'
import { showToast } from '../../services/toast'
import ConfirmModal from '../ConfirmModal.vue'

export default {
  name: 'ClearCartButton',
  components: { ConfirmModal },
  data() {
    return { asking: false }
  },
  methods: {
    ask() {
      this.asking = true
    },
    cancel() {
      this.asking = false
    },
    async confirm() {
      this.asking = false
      try {
        await clearCart()
        showToast('Vaciaste el carrito')
      } catch {
        showToast('No pudimos vaciar el carrito. Intentá de nuevo.', 'error')
      }
    }
  }
}
</script>

<template>
  <button type="button" class="clear-cart-btn" @click="ask">
    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
    </svg>
    Vaciar carrito
  </button>
  <ConfirmModal v-if="asking"
    title="Vaciar carrito"
    message="¿Querés quitar todos los productos del carrito?"
    confirm-text="Vaciar"
    @confirm="confirm"
    @cancel="cancel" />
</template>
