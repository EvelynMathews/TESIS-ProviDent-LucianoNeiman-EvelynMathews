<script>
import { formatPrice } from '../../services/format'
import QuantityStepper from '../QuantityStepper.vue'
import { getProductShipping, etaLabel } from '../../services/shipping'

export default {
  name: 'SupplyPurchase',
  components: { QuantityStepper },
  props: {
    product: { type: Object, required: true },
    adding: { type: Boolean, default: false }
  },
  emits: ['add-to-cart'],
  data() {
    return {
      quantity: 1,
      shipping: null
    }
  },
  computed: {
    inStock() {
      return this.product.stock > 0
    },
    stockLabel() {
      return `Stock disponible: ${this.product.stock} unidades`
    },
    totalPrice() {
      return `$${formatPrice(this.product.price * this.quantity)}`
    },
    shippingTitle() {
      return `Envío: ${this.shipping.method} · ${this.shippingPrice}`
    },
    shippingDetail() {
      const eta = this.shipping.max_eta ? ` · ${etaLabel(this.shipping.max_eta)}` : ''
      return `Llega ${this.shippingCoverage}${eta}. El costo exacto se calcula en el checkout según tu domicilio.`
    },
    addLabel() {
      return this.adding ? 'Agregando…' : 'Agregar al carrito'
    },
    shippingPrice() {
      const s = this.shipping
      if (!s) return ''
      if (Number(s.min_price) === Number(s.max_price)) return Number(s.min_price) ? `$${formatPrice(s.min_price)}` : 'Sin costo'
      return `Desde $${formatPrice(s.min_price)}`
    },
    shippingCoverage() {
      const s = this.shipping
      if (!s) return ''
      return s.all_country ? 'a todo el país' : `a ${s.provinces} ${s.provinces === 1 ? 'provincia' : 'provincias'}`
    }
  },
  async mounted() {
    this.shipping = await getProductShipping(this.product.id)
  },
  methods: {
    add() {
      this.$emit('add-to-cart')
    },
    changeQuantity(delta) {
      this.quantity = Math.min(Math.max(this.quantity + delta, 1), this.product.stock)
    },
    cartItem() {
      return { price: this.product.price, quantity: this.quantity, typeSpecificData: {} }
    }
  }
}
</script>

<template>
  <div v-if="inStock" class="mb-6">
    <p class="text-sm text-secondary-800 font-medium mb-3">
      <svg class="w-4 h-4 inline mr-1" fill="currentColor" viewBox="0 0 20 20">
        <path fill-rule="evenodd" d="M10 18a8 8 0 100-16 8 8 0 000 16zm3.707-9.293a1 1 0 00-1.414-1.414L9 10.586 7.707 9.293a1 1 0 00-1.414 1.414l2 2a1 1 0 001.414 0l4-4z" clip-rule="evenodd"></path>
      </svg>
      {{ stockLabel }}
    </p>

    <div class="flex items-center gap-4 mb-6">
      <span id="qty-label" class="font-semibold text-gray-700">Cantidad</span>
      <QuantityStepper :quantity="quantity" :max="product.stock" label="Cantidad" @change="changeQuantity" />
    </div>

    <div class="mb-6">
      <p class="text-lg text-gray-700">
        Total: <span class="font-bold text-2xl text-gray-900 tabular-nums">{{ totalPrice }}</span>
      </p>
    </div>

    <div class="mb-6 p-3 rounded-lg bg-gray-50 text-sm text-gray-700">
      <template v-if="shipping">
        <p class="m-0 font-semibold text-gray-800">{{ shippingTitle }}</p>
        <p class="m-0">{{ shippingDetail }}</p>
      </template>
      <p v-else class="m-0">Retiro o entrega a coordinar con el vendedor, sin costo de envío.</p>
    </div>

    <button type="button" class="button button-lg button-block button-primary disabled:opacity-70" :disabled="adding" :aria-busy="adding" @click="add">{{ addLabel }}</button>
  </div>

  <div v-else class="mb-6">
    <p class="out-of-stock-tag">Sin stock por ahora</p>
    <p class="text-sm text-gray-600 mt-2">Consultá al vendedor o mirá productos similares más abajo.</p>
  </div>

  <slot />
</template>
