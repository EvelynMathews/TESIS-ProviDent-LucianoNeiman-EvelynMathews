<script>
/**
 * Botón "Agregar al carrito" de la tarjeta de un insumo.
 * Si ya está en el carrito pasa a − cantidad + (cambia al instante, sin recargar la tarjeta).
 * Al agregar, el − 1 + aparece en el momento y se habilita cuando la base confirma.
 */
import { addToCart, getCartItems, updateQuantity, removeFromCart } from '../../services/cart'
import { showToast } from '../../services/toast'
import QuantityStepper from '../QuantityStepper.vue'

export default {
  name: 'CardCartButton',
  components: { QuantityStepper },
  props: {
    product: { type: Object, required: true },
    outOfStock: { type: Boolean, default: false }
  },
  data() {
    return { adding: false }
  },
  computed: {
    disabled() {
      return this.outOfStock || this.adding
    },
    inCart() {
      return getCartItems().value.find(i => i.product_id === this.product.id && !i.unavailable) || null
    },
    buttonClass() {
      return this.outOfStock ? 'listing-cta-off' : 'listing-cta-primary'
    },
    quantityLabel() {
      return `Cantidad de ${this.product.name} en tu carrito`
    }
  },
  methods: {
    async add() {
      if (this.outOfStock || this.adding) return
      this.adding = true
      try {
        const { id, name, price, image, unit, stock, seller } = this.product
        const preview = { name, image, unit, stock, seller }
        const result = await addToCart({ id, name, price, preview, product_type: 'SUPPLY', quantity: 1 })
        if (result.success) {
          showToast(`${name} se agregó al carrito`, 'success', 4000, { label: 'Ver carrito', to: '/carrito' })
        } else {
          showToast(result.message, 'error')
        }
      } finally {
        this.adding = false
      }
    },
    async changeQuantity(delta) {
      const item = this.inCart
      if (!item) return
      try {
        await updateQuantity(item.id, item.quantity + delta)
      } catch (error) {
        showToast(error.friendly ? error.message : 'No pudimos cambiar la cantidad. Intentá de nuevo.', 'error')
      }
    },
    async remove() {
      const item = this.inCart
      if (!item) return
      try {
        await removeFromCart(item.id)
        showToast(`${this.product.name} se quitó del carrito`)
      } catch {
        showToast('No pudimos quitarlo del carrito. Intentá de nuevo.', 'error')
      }
    }
  }
}
</script>

<template>
  <div v-if="inCart" class="relative z-10">
    <p class="text-xs font-semibold text-secondary-800 mb-1 m-0">En tu carrito</p>
    <QuantityStepper block removable :busy="inCart.pending" :quantity="inCart.quantity" :max="inCart.stock"
      :label="quantityLabel"
      @change="changeQuantity" @remove="remove" />
  </div>
  <button v-else type="button" class="listing-cta" :class="buttonClass" :disabled="disabled" :aria-busy="adding" @click="add">
    <svg v-if="!outOfStock" class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
      <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 5v14M5 12h14" />
    </svg>
    <template v-if="outOfStock">Sin stock</template>
    <template v-else-if="adding">Agregando…</template>
    <template v-else><span class="sm:hidden">Agregar</span><span class="hidden sm:inline">Agregar al carrito</span></template>
  </button>
</template>
