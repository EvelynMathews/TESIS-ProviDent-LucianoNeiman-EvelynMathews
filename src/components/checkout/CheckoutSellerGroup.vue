<script>
/** Productos de un vendedor en el checkout, con sus líneas de envío y los problemas de cada uno. */
import ShippingIcon from '../ShippingIcon.vue'
import { formatPrice, formatDate } from '../../services/format'
import { etaLabel } from '../../services/shipping'

const TYPE_LABELS = {
  SUPPLY: 'Insumo',
  PROSTHESIS: 'Prótesis',
  PLASTER_SERVICE: 'Modelado en yeso',
  RENTAL: 'Alquiler',
}

export default {
  name: 'CheckoutSellerGroup',
  components: { ShippingIcon },
  props: {
    group: { type: Object, required: true },
    shipping: { type: Array, default: () => [] },
    problems: { type: Object, default: () => ({}) }
  },
  computed: {
    hasServices() {
      return this.group.items.some(i => i.product_type !== 'SUPPLY')
    }
  },
  methods: {
    formatPrice,
    formatDate,
    etaLabel,
    typeLabel(type) {
      return TYPE_LABELS[type] || ''
    },
    itemClass(item) {
      if (item.unavailable) return 'bg-gray-100 text-gray-500'
      return { 'bg-red-50/60': this.problems[item.product_id] }
    },
    shipLabel(ship) {
      return ship.method_id ? `Envío: ${ship.method_name}` : 'Retiro / a coordinar con el vendedor'
    },
    shipPrice(ship) {
      if (ship.price) return `$${formatPrice(ship.price)}`
      return ship.method_id ? 'Sin costo' : 'A coordinar'
    }
  }
}
</script>

<template>
  <div>
    <p class="text-sm text-gray-600 mb-2">Vendido por <span class="font-semibold text-gray-800">{{ group.sellerName }}</span></p>
    <ul class="divide-y divide-gray-100 border border-gray-200 rounded-xl">
      <li v-for="item in group.items" :key="item.id" class="p-3 sm:p-4 flex gap-3"
        :class="itemClass(item)"
        :title="item.unavailable ? `No disponible: ${item.unavailable}` : null">
        <img :src="item.image || '/placeholder-product.svg'" alt="" loading="lazy" class="w-14 h-14 sm:w-16 sm:h-16 rounded-lg object-cover bg-gray-100 flex-shrink-0"
          :class="{ 'grayscale opacity-60': item.unavailable }" />
        <div class="flex-1 min-w-0">
          <p v-if="typeLabel(item.product_type)" class="text-xs font-semibold text-secondary-800 m-0">{{ typeLabel(item.product_type) }}</p>
          <p class="font-semibold text-gray-800 m-0 leading-snug break-words">{{ item.name }}</p>
          <p v-if="item.product_type === 'RENTAL' && item.rental_details" class="text-xs text-gray-600 m-0">
            Del {{ formatDate(item.rental_details.start_date) }} al {{ formatDate(item.rental_details.end_date) }}
          </p>
          <p class="text-xs text-gray-600 m-0">Cantidad: {{ item.quantity }}</p>
          <p v-if="problems[item.product_id]" class="mt-1 text-sm font-semibold m-0" :class="item.unavailable ? 'text-gray-700' : 'text-red-800'">
            {{ problems[item.product_id] }}
          </p>
        </div>
        <p class="font-bold tabular-nums m-0 whitespace-nowrap" :class="item.unavailable ? 'text-gray-500 line-through' : 'text-gray-900'">${{ formatPrice(item.price * item.quantity) }}</p>
      </li>
    </ul>
    <ul class="mt-2 space-y-1 text-sm">
      <li v-for="ship in shipping" :key="ship.method_id || 'retiro'"
        class="flex flex-wrap items-baseline justify-between gap-x-3 px-1"
        :class="ship.covered ? 'text-gray-700' : 'text-red-800 font-semibold'">
        <span>
          <ShippingIcon icon="truck" class="inline w-4 h-4 mr-1 text-primary align-[-2px]" />
          {{ shipLabel(ship) }}
          <span v-if="ship.covered && ship.eta_days" class="text-gray-600"> · {{ etaLabel(ship.eta_days) }}</span>
          <span v-if="!ship.covered"> · no llega a la provincia de este domicilio</span>
        </span>
        <span v-if="ship.covered" class="tabular-nums font-semibold">{{ shipPrice(ship) }}</span>
        <span v-if="!ship.method_id" class="basis-full mt-1.5 flex items-start gap-2 rounded-lg bg-primary-50 px-3 py-2 text-primary-900 font-normal">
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
