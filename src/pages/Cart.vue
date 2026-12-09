<script>
/**
 * Vista del carrito de compras del usuario.
 * Muestra lo que se agregó, permite cambiar cantidades (solo insumos), quitar artículos o vaciar el carrito.
 * Sin sesión el carrito se guarda en el navegador; para pagar se pide iniciar sesión.
 * "Ir al pago" lleva al checkout. Si quedó un pago sin terminar, se muestra un aviso para retomarlo.
 */
import { getCartItems, updateQuantity, removeFromCart, getCartTotal, syncCartWithSupabase } from '../services/cart'
import { subscribeToAuthStateChanges } from '../services/auth'
import { showToast } from '../services/toast'
import { getPendingOrder, getOrderStatus } from '../services/checkout'
import { countLabel } from '../services/format'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import ConfirmModal from '../components/ConfirmModal.vue'
import CartItem from '../components/cart/CartItem.vue'
import CartSummary from '../components/cart/CartSummary.vue'
import CartEmpty from '../components/cart/CartEmpty.vue'
import ClearCartButton from '../components/cart/ClearCartButton.vue'

export default {
  name: 'Cart',
  components: { LoadingSpinner, ConfirmModal, CartItem, CartSummary, CartEmpty, ClearCartButton },
  data() {
    return {
      loading: true,
      busyId: null,
      pendingOrderId: null,
      itemToRemove: null,
      userId: null,
    }
  },
  computed: {
    cartItems() {
      return getCartItems().value
    },
    cartTotal() {
      return getCartTotal()
    },
    isEmpty() {
      return this.cartItems.length === 0
    },
    showCount() {
      return !this.loading && !this.isEmpty
    },
    unavailableCount() {
      return this.cartItems.filter(i => i.unavailable).length
    },
    itemCountLabel() {
      const count = this.cartItems.reduce((n, i) => n + (i.quantity || 0), 0)
      return countLabel(count, 'artículo', 'artículos')
    },
    showPendingPayment() {
      return Boolean(this.pendingOrderId && this.userId)
    },
    pendingPaymentLink() {
      return { path: '/pago/resultado', query: { orden: this.pendingOrderId } }
    },
    removeMessage() {
      return `¿Querés quitar “${this.itemToRemove?.name}” del carrito?`
    }
  },
  methods: {
    isBusy(item) {
      return this.busyId === item.id
    },
    async changeQuantity(item, delta) {
      try {
        await updateQuantity(item.id, item.quantity + delta)
      } catch (error) {
        showToast(error.friendly ? error.message : 'No pudimos cambiar la cantidad. Intentá de nuevo.', 'error')
      }
    },
    askRemove(item) {
      this.itemToRemove = item
    },
    cancelRemove() {
      this.itemToRemove = null
    },
    async confirmRemoveItem() {
      const item = this.itemToRemove
      this.itemToRemove = null
      this.busyId = item.id
      try {
        await removeFromCart(item.id)
        showToast(`${item.name} se quitó del carrito`)
      } catch {
        showToast('No se pudo quitar el artículo del carrito', 'error')
      } finally {
        this.busyId = null
      }
    },
    openCheckout() {
      if (!this.userId) {
        showToast('Iniciá sesión para finalizar tu compra. Tu carrito queda guardado.', 'info', 5000)
        this.$router.push({ path: '/login', query: { redirect: '/checkout' } })
        return
      }
      this.$router.push('/checkout')
    },
    async checkPendingPayment() {
      const pending = getPendingOrder()?.orderId
      if (pending && await getOrderStatus(pending) === 'CREATED') this.pendingOrderId = pending
    }
  },
  async mounted() {
    this.unsubscribeAuth = subscribeToAuthStateChanges(user => { this.userId = user.id })
    this.checkPendingPayment()
    try {
      await syncCartWithSupabase()
    } finally {
      this.loading = false
    }
  },
  beforeUnmount() {
    this.unsubscribeAuth?.()
  }
}
</script>

<template>
  <div class="page">
    <div class="page-container">
      <div class="cart-header">
        <h1 class="title-page">Mi carrito</h1>
        <div v-if="showCount" class="cart-header-actions">
          <p class="text-gray-600 m-0">{{ itemCountLabel }}</p>
          <ClearCartButton />
        </div>
      </div>

      <div v-if="showPendingPayment" class="cart-pending" role="status">
        <p class="m-0 text-sm text-primary-900 flex-1">Tenés un pago iniciado que todavía no se confirmó.</p>
        <RouterLink :to="pendingPaymentLink" class="text-sm font-semibold text-primary-800 underline underline-offset-4">Ver estado del pago</RouterLink>
      </div>

      <LoadingSpinner v-if="loading" message="Cargando carrito..." />

      <CartEmpty v-else-if="isEmpty" />

      <div v-else class="cart-layout">
        <ul class="lg:col-span-2 space-y-4" aria-label="Artículos en el carrito">
          <CartItem v-for="item in cartItems" :key="item.id" :item="item" :busy="isBusy(item)"
            @change="changeQuantity(item, $event)" @remove="askRemove(item)" />
        </ul>

        <CartSummary :total="cartTotal" :unavailable-count="unavailableCount" @checkout="openCheckout" />
      </div>
    </div>

    <ConfirmModal v-if="itemToRemove"
      title="Quitar del carrito"
      :message="removeMessage"
      confirm-text="Quitar"
      @confirm="confirmRemoveItem"
      @cancel="cancelRemove" />
  </div>
</template>
