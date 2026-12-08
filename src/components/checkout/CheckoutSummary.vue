<script>
/** Resumen del checkout: totales, errores del pago y el botón para ir a Mercado Pago. */
import { formatPrice } from '../../services/format'
import { freeShippingLabel } from '../../services/shipping'

export default {
  name: 'CheckoutSummary',
  props: {
    itemCount: { type: Number, default: 0 },
    total: { type: Number, default: 0 },
    shipping: { type: Array, default: () => [] },
    shippingLoading: { type: Boolean, default: false },
    hasAddress: { type: Boolean, default: false },
    payError: { type: String, default: '' },
    hasProblems: { type: Boolean, default: false },
    canPay: { type: Boolean, default: false },
    paying: { type: Boolean, default: false },
    payHint: { type: String, default: '' }
  },
  emits: ['pay'],
  computed: {
    shippingTotal() {
      return this.shipping.reduce((sum, g) => sum + g.price, 0)
    },
    shippingText() {
      if (this.shippingLoading) return 'Calculando…'
      if (!this.hasAddress) return 'Elegí un domicilio'
      return this.shippingTotal ? `$${formatPrice(this.shippingTotal)}` : freeShippingLabel(this.shipping)
    },
    grandTotal() {
      return this.total + this.shippingTotal
    }
  },
  methods: {
    formatPrice,
    focusError() {
      this.$nextTick(() => this.$refs.payErrorBox?.focus())
    }
  }
}
</script>

<template>
  <aside class="bg-white rounded-2xl border border-gray-200 p-6 lg:sticky lg:top-24" aria-labelledby="pay-title">
    <h2 id="pay-title" class="font-heading text-xl font-bold text-gray-800 mb-4">
      <span class="step-badge" aria-hidden="true">3</span>Pagá
    </h2>

    <dl class="space-y-3 mb-5 pb-5 border-b border-gray-200 text-gray-700">
      <div class="flex justify-between gap-3">
        <dt>Productos ({{ itemCount }})</dt>
        <dd class="tabular-nums m-0">${{ formatPrice(total) }}</dd>
      </div>
      <div class="flex justify-between gap-3">
        <dt>Envío</dt>
        <dd class="m-0 text-right" :class="shippingLoading || !hasAddress ? 'text-sm text-gray-600' : 'tabular-nums'">{{ shippingText }}</dd>
      </div>
    </dl>

    <div class="flex justify-between items-baseline mb-6">
      <span class="font-heading text-lg font-bold text-gray-800">Total a pagar</span>
      <span class="font-heading text-2xl font-bold text-gray-900 tabular-nums">${{ formatPrice(grandTotal) }}</span>
    </div>

    <div v-if="payError" ref="payErrorBox" tabindex="-1" class="mb-4 p-4 rounded-lg bg-red-50 border border-red-200 outline-none" role="alert">
      <p class="text-sm font-semibold text-red-800 m-0">{{ payError }}</p>
      <p v-if="hasProblems" class="text-sm text-red-800 mt-1 mb-0">
        Revisá los productos marcados y <RouterLink to="/carrito" class="font-semibold underline">ajustá tu carrito</RouterLink>.
      </p>
    </div>

    <button type="button" @click="$emit('pay')" :disabled="!canPay" :aria-busy="paying"
      class="w-full h-12 inline-flex items-center justify-center gap-2 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600 transition disabled:opacity-50 disabled:cursor-not-allowed">
      <svg v-if="paying" class="w-5 h-5 animate-spin" fill="none" viewBox="0 0 24 24" aria-hidden="true">
        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8v4a4 4 0 00-4 4H4z"></path>
      </svg>
      <svg v-else class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 15v2m-6 4h12a2 2 0 002-2v-6a2 2 0 00-2-2H6a2 2 0 00-2 2v6a2 2 0 002 2zm10-10V7a4 4 0 00-8 0v4h8z" />
      </svg>
      {{ paying ? 'Te llevamos a Mercado Pago…' : 'Pagar con Mercado Pago' }}
    </button>
    <p v-if="payHint" class="text-sm text-gray-600 mt-2 mb-0" aria-live="polite">{{ payHint }}</p>

    <ul class="mt-5 space-y-2 text-sm text-gray-600">
      <li class="flex gap-2">
        <svg class="w-4 h-4 mt-0.5 flex-shrink-0 text-secondary-700" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 12l2 2 4-4m5.6-4.4A11.9 11.9 0 0112 2.9 11.9 11.9 0 013.4 5.6 12 12 0 003 9c0 5.6 3.8 10.3 9 11.6 5.2-1.3 9-6 9-11.6 0-1.2-.1-2.3-.4-3.4z" /></svg>
        Pagás en el sitio seguro de Mercado Pago: ProviDent nunca ve los datos de tu tarjeta.
      </li>
      <li class="flex gap-2">
        <svg class="w-4 h-4 mt-0.5 flex-shrink-0 text-secondary-700" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 10h18M7 15h1m4 0h1m-7 4h12a3 3 0 003-3V8a3 3 0 00-3-3H6a3 3 0 00-3 3v8a3 3 0 003 3z" /></svg>
        Tarjeta de crédito, débito, dinero en cuenta y otros medios.
      </li>
    </ul>

    <p class="text-xs text-gray-600 mt-5 mb-0">
      Al pagar aceptás los
      <RouterLink to="/terminos" class="font-semibold text-primary-700 underline underline-offset-2">Términos y condiciones</RouterLink>.
    </p>
  </aside>
</template>
