<script>
/** Productos de un vendedor en el checkout, con sus líneas de envío y los problemas de cada uno. */
import ShippingIcon from '../ShippingIcon.vue'
import CheckoutItem from './CheckoutItem.vue'
import { formatPrice } from '../../services/format'
import { etaLabel } from '../../services/shipping'

export default {
  name: 'CheckoutSellerGroup',
  components: { ShippingIcon, CheckoutItem },
  props: {
    group: { type: Object, required: true },
    shipping: { type: Array, default: () => [] },
    problems: { type: Object, default: () => ({}) }
  },
  computed: {
    hasServices() {
      return this.group.items.some(i => i.product_type !== 'SUPPLY')
    },
    // Cada línea de envío lista para mostrar
    shippingLines() {
      return this.shipping.map(ship => ({
        key: ship.method_id || 'retiro',
        label: ship.method_id ? `Envío: ${ship.method_name}` : 'Retiro / a coordinar con el vendedor',
        eta: ship.covered && ship.eta_days ? ` · ${etaLabel(ship.eta_days)}` : '',
        covered: ship.covered,
        lineClass: ship.covered ? 'text-gray-700' : 'text-red-800 font-semibold',
        price: ship.covered ? this.shipPrice(ship) : '',
        coordinate: !ship.method_id
      }))
    }
  },
  methods: {
    shipPrice(ship) {
      if (ship.price) return `$${formatPrice(ship.price)}`
      return ship.method_id ? 'Sin costo' : 'A coordinar'
    },
    problemFor(item) {
      return this.problems[item.product_id] || ''
    }
  }
}
</script>

<template>
  <div>
    <p class="text-sm text-gray-600 mb-2">Vendido por <span class="font-semibold text-gray-800">{{ group.sellerName }}</span></p>
    <ul class="checkout-items">
      <CheckoutItem v-for="item in group.items" :key="item.id" :item="item" :problem="problemFor(item)" />
    </ul>
    <ul class="mt-2 space-y-1 text-sm">
      <li v-for="ship in shippingLines" :key="ship.key" class="checkout-ship" :class="ship.lineClass">
        <span>
          <ShippingIcon icon="truck" class="checkout-ship-icon" />
          {{ ship.label }}
          <span v-if="ship.eta" class="text-gray-600">{{ ship.eta }}</span>
          <span v-if="!ship.covered"> · no llega a la provincia de este domicilio</span>
        </span>
        <span v-if="ship.price" class="tabular-nums font-semibold">{{ ship.price }}</span>
        <span v-if="ship.coordinate" class="checkout-coordinate">
          <svg class="w-4 h-4 mt-0.5 shrink-0" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M13 16h-1v-4h-1m1-4h.01M12 20.5a8.5 8.5 0 110-17 8.5 8.5 0 010 17z" /></svg>
          <span>Cuando se acredite el pago, en <strong>Mis compras</strong> vas a ver el teléfono y el email del vendedor para coordinar el envío o el retiro. No se cobra envío ahora.</span>
        </span>
      </li>
      <li v-if="hasServices" class="px-1 text-gray-600">
        Prótesis, yeso y alquileres: la entrega se coordina con el vendedor después del pago.
      </li>
    </ul>
  </div>
</template>
