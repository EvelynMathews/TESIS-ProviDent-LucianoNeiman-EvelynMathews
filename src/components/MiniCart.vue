<script>
/**
 * Vista previa del carrito que se despliega desde la barra de navegación (escritorio).
 * Muestra los artículos, permite cambiar la cantidad de los insumos, quitarlos o vaciar el carrito.
 * Usa el mismo carrito reactivo que el resto de la app: el contador del navbar y /carrito se actualizan solos.
 */
import { getCartItems, getCartTotal, removeFromCart, updateQuantity } from '../services/cart'
import { formatPrice, countLabel } from '../services/format'
import { showToast } from '../services/toast'
import MiniCartItem from './cart/MiniCartItem.vue'
import ClearCartButton from './cart/ClearCartButton.vue'

export default {
  name: 'MiniCart',
  components: { MiniCartItem, ClearCartButton },
  props: {
    loggedIn: { type: Boolean, default: false }
  },
  emits: ['close'],
  data() {
    return { busyId: null }
  },
  computed: {
    cartItems() {
      return getCartItems().value
    },
    isEmpty() {
      return this.cartItems.length === 0
    },
    countLabel() {
      return countLabel(this.cartItems.length, 'artículo', 'artículos')
    },
    subtotal() {
      return `$${formatPrice(getCartTotal())}`
    },
    emptyHint() {
      return this.loggedIn
        ? 'Explorá el catálogo y agregá lo que necesites.'
        : 'Iniciá sesión para guardar productos en tu carrito.'
    },
    loginLink() {
      return { path: '/login', query: { redirect: this.$route.fullPath } }
    }
  },
  methods: {
    isBusy(item) {
      return this.busyId === item.id
    },
    close() {
      this.$emit('close')
    },
    async changeQuantity(item, delta) {
      try {
        await updateQuantity(item.id, item.quantity + delta)
      } catch (error) {
        showToast(error.friendly ? error.message : 'No pudimos cambiar la cantidad. Intentá de nuevo.', 'error')
      }
    },
    async removeItem(item) {
      this.busyId = item.id
      try {
        await removeFromCart(item.id)
        showToast(`${item.name} se quitó del carrito`)
      } catch {
        showToast('No pudimos quitarlo del carrito. Intentá de nuevo.', 'error')
      } finally {
        this.busyId = null
      }
    }
  }
}
</script>

<template>
  <div class="mini-cart" role="dialog" aria-label="Vista previa del carrito">
    <div v-if="isEmpty" class="p-6 text-center">
      <svg class="w-12 h-12 mx-auto text-primary-200 mb-3" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" d="M3 3h2l.4 2M7 13h10l4-8H5.4M7 13L5.4 5M7 13l-2.293 2.293c-.63.63-.184 1.707.707 1.707H17m0 0a2 2 0 100 4 2 2 0 000-4zm-8 2a2 2 0 11-4 0 2 2 0 014 0z"></path>
      </svg>
      <p class="font-semibold text-gray-800 mb-1">Tu carrito está vacío</p>
      <p class="text-sm text-gray-600 mb-4">{{ emptyHint }}</p>
      <RouterLink v-if="loggedIn" to="/productos" class="button button-sm button-primary">Ver catálogo</RouterLink>
      <RouterLink v-else :to="loginLink" class="button button-sm button-primary">Iniciar sesión</RouterLink>
    </div>

    <div v-else>
      <div class="mini-cart-header">
        <h2 class="font-heading font-bold text-base text-gray-800 m-0">Tu carrito</h2>
        <span class="text-xs text-gray-600">{{ countLabel }}</span>
      </div>

      <ul class="mini-cart-list">
        <MiniCartItem v-for="item in cartItems" :key="item.id" :item="item" :busy="isBusy(item)"
          @change="changeQuantity(item, $event)" @remove="removeItem(item)" />
      </ul>

      <div class="mini-cart-footer">
        <div class="flex justify-between items-center mb-3">
          <span class="font-semibold text-gray-700">Subtotal</span>
          <span class="font-bold text-lg text-gray-900 tabular-nums">{{ subtotal }}</span>
        </div>
        <div class="mini-cart-actions">
          <RouterLink to="/productos" class="button button-sm button-outline" @click="close">Seguir comprando</RouterLink>
          <RouterLink to="/carrito" class="button button-sm button-primary" @click="close">Ver carrito</RouterLink>
        </div>
        <div class="mt-3 text-center">
          <ClearCartButton />
        </div>
      </div>
    </div>
  </div>
</template>
