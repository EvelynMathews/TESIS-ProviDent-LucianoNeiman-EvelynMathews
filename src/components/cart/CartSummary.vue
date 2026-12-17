<script>
/** Resumen del carrito: subtotal, aviso de productos no disponibles y botones para pagar o seguir comprando. */
import { formatPrice } from '../../services/format'

export default {
  name: 'CartSummary',
  props: {
    total: { type: Number, required: true },
    unavailableCount: { type: Number, default: 0 }
  },
  emits: ['checkout'],
  computed: {
    hasUnavailable() {
      return this.unavailableCount > 0
    },
    totalLabel() {
      return `$${formatPrice(this.total)}`
    },
    unavailableMessage() {
      if (!this.unavailableCount) return ''
      const what = this.unavailableCount === 1
        ? 'Un producto ya no está disponible'
        : `${this.unavailableCount} productos ya no están disponibles`
      return `${what}. Quitalos del carrito para poder pagar.`
    }
  },
  methods: {
    checkout() {
      this.$emit('checkout')
    }
  }
}
</script>

<template>
  <aside class="cart-summary" aria-labelledby="summary-title">
    <h2 id="summary-title" class="title-section">Resumen</h2>

    <dl class="cart-summary-lines">
      <div class="flex justify-between">
        <dt>Subtotal</dt>
        <dd class="tabular-nums m-0">{{ totalLabel }}</dd>
      </div>
      <div class="flex justify-between">
        <dt>Envío</dt>
        <dd class="text-sm text-gray-600 m-0 text-right">Se calcula al elegir el domicilio</dd>
      </div>
    </dl>

    <div class="cart-summary-total">
      <span class="font-heading text-lg font-bold text-gray-800">Total sin envío</span>
      <span class="font-heading text-2xl price text-gray-900">{{ totalLabel }}</span>
    </div>

    <p v-if="unavailableMessage" class="msg msg-warning mb-3" role="status">{{ unavailableMessage }}</p>
    <button type="button" class="button button-lg button-primary button-block mb-3" :disabled="hasUnavailable" @click="checkout">
      Ir al pago
    </button>
    <RouterLink to="/productos" class="button button-lg button-outline button-block">Seguir comprando</RouterLink>
  </aside>
</template>
