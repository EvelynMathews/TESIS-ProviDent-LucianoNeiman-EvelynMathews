<script>
/** Un artículo de una compra: datos, detalle según el tipo, seguimiento, "Lo recibí" y calificación. */
import OrderTracking from './OrderTracking.vue'
import OrderItemRating from '../OrderItemRating.vue'
import { formatMoney, formatDate, countLabel } from '../../services/format'

const TYPE_LABELS = { SUPPLY: 'Insumo', PROSTHESIS: 'Prótesis', PLASTER_SERVICE: 'Modelado en yeso', RENTAL: 'Alquiler' }

export default {
  name: 'OrderItemRow',
  components: { OrderTracking, OrderItemRating },
  props: {
    item: { type: Object, required: true },
    thumb: { type: String, default: '' },
    canConfirm: { type: Boolean, default: false },
    canRate: { type: Boolean, default: false },
    stars: { type: Number, default: null }
  },
  emits: ['confirm'],
  computed: {
    image() {
      return this.thumb || '/placeholder-product.svg'
    },
    typeLabel() {
      return TYPE_LABELS[this.item.product_type] || ''
    },
    productPath() {
      return `/productos/${this.item.product_id}`
    },
    unitLine() {
      return `${this.item.quantity} × ${formatMoney(this.item.unit_price)}`
    },
    subtotal() {
      return formatMoney(this.item.subtotal)
    },
    rentalLine() {
      const r = this.item.rental
      if (!r) return ''
      return `Alquiler del ${formatDate(r.start_date)} al ${formatDate(r.end_date)} (${countLabel(r.total_days, 'día', 'días')})`
    },
    piecesLabel() {
      const opt = this.item.options
      const n = opt?.teeth?.length || opt?.combinations?.length || 0
      return n ? `${countLabel(n, 'pieza', 'piezas')} configuradas` : ''
    }
  },
  methods: {
    confirm() {
      this.$emit('confirm')
    }
  }
}
</script>

<template>
  <li class="flex gap-4">
    <img :src="image" alt="" class="order-item-image" />
    <div class="flex-1 min-w-0">
      <div class="flex flex-wrap items-start justify-between gap-2">
        <div class="min-w-0">
          <p v-if="typeLabel" class="text-xs font-semibold text-secondary-800 m-0">{{ typeLabel }}</p>
          <RouterLink :to="productPath" class="font-semibold text-gray-800 hover:underline break-words">{{ item.name }}</RouterLink>
          <p class="text-sm text-gray-600 m-0">{{ unitLine }}</p>
        </div>
        <p class="font-bold text-gray-900 tabular-nums m-0">{{ subtotal }}</p>
      </div>

      <p v-if="rentalLine" class="order-item-note">{{ rentalLine }}</p>
      <p v-if="item.plaster_description" class="order-item-note line-clamp-3">Tu pedido: {{ item.plaster_description }}</p>
      <p v-if="piecesLabel" class="order-item-note">{{ piecesLabel }}</p>

      <OrderTracking :item="item" class="mt-3" />

      <div v-if="canConfirm" class="mt-3">
        <button type="button" class="button button-sm button-secondary h-10" @click="confirm">Lo recibí</button>
        <p class="m-0 mt-1 text-xs text-gray-600">Si no confirmás, se da por entregado a los 7 días del envío. ¿No llegó? <RouterLink to="/soporte" class="font-semibold underline">Escribinos</RouterLink>.</p>
      </div>
      <OrderItemRating v-if="canRate" :item-id="item.id" :stars="stars" />
    </div>
  </li>
</template>
