<script>
/** Un artículo en el checkout, con el problema que impide pagarlo (si hay uno). */
import { formatPrice, formatDate } from '../../services/format'

const TYPE_LABELS = {
  SUPPLY: 'Insumo',
  PROSTHESIS: 'Prótesis',
  PLASTER_SERVICE: 'Modelado en yeso',
  RENTAL: 'Alquiler',
}

export default {
  name: 'CheckoutItem',
  props: {
    item: { type: Object, required: true },
    problem: { type: String, default: '' }
  },
  computed: {
    rowClass() {
      if (this.item.unavailable) return 'checkout-item-off'
      return { 'bg-red-50/60': this.problem }
    },
    unavailableTitle() {
      return this.item.unavailable ? `No disponible: ${this.item.unavailable}` : null
    },
    image() {
      return this.item.image || '/placeholder-product.svg'
    },
    typeLabel() {
      return TYPE_LABELS[this.item.product_type] || ''
    },
    rentalLine() {
      const r = this.item.product_type === 'RENTAL' ? this.item.rental_details : null
      return r ? `Del ${formatDate(r.start_date)} al ${formatDate(r.end_date)}` : ''
    },
    problemClass() {
      return this.item.unavailable ? 'text-gray-700' : 'text-red-800'
    },
    total() {
      return `$${formatPrice(this.item.price * this.item.quantity)}`
    }
  }
}
</script>

<template>
  <li class="checkout-item" :class="rowClass" :title="unavailableTitle">
    <img :src="image" alt="" loading="lazy" class="checkout-item-image" />
    <div class="flex-1 min-w-0">
      <p v-if="typeLabel" class="text-xs font-semibold text-secondary-800 m-0">{{ typeLabel }}</p>
      <p class="font-semibold text-gray-800 m-0 leading-snug break-words">{{ item.name }}</p>
      <p v-if="rentalLine" class="text-xs text-gray-600 m-0">{{ rentalLine }}</p>
      <p class="text-xs text-gray-600 m-0">Cantidad: {{ item.quantity }}</p>
      <p v-if="problem" class="mt-1 text-sm font-semibold m-0" :class="problemClass">{{ problem }}</p>
    </div>
    <p class="checkout-item-total">{{ total }}</p>
  </li>
</template>
