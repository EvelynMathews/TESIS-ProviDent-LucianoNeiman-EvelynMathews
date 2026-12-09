<script>
/** Un producto vendido: datos, estado del envío, cuánto le queda al vendedor y la acción "Marcar como enviado". */
import { FULFILLMENT_LABELS } from '../../services/sales'
import { formatMoney, formatDate, countLabel } from '../../services/format'

const TYPE_LABELS = { SUPPLY: 'Insumo', PROSTHESIS: 'Prótesis', PLASTER_SERVICE: 'Modelado en yeso', RENTAL: 'Alquiler' }

export default {
  name: 'SaleItem',
  props: {
    item: { type: Object, required: true },
    thumb: { type: String, default: '' }
  },
  emits: ['ship'],
  computed: {
    image() {
      return this.thumb || '/placeholder-product.svg'
    },
    typeLabel() {
      return TYPE_LABELS[this.item.product_type] || ''
    },
    unitLine() {
      return `${this.item.quantity} × ${formatMoney(this.item.unit_price)}`
    },
    rentalLine() {
      const r = this.item.rental
      return r ? `Del ${formatDate(r.start_date)} al ${formatDate(r.end_date)}` : ''
    },
    piecesLabel() {
      const n = this.item.options?.teeth?.length || this.item.options?.combinations?.length || 0
      return n ? `${countLabel(n, 'pieza', 'piezas')} configuradas` : ''
    },
    status() {
      return this.item.fulfillment_status
    },
    statusLabel() {
      return FULFILLMENT_LABELS[this.status] || this.status
    },
    statusClass() {
      if (this.status === 'DELIVERED') return 'order-status-done'
      if (this.status === 'SHIPPED') return 'order-status-active'
      return 'order-status-waiting'
    },
    statusDate() {
      const date = this.item.delivered_at || this.item.shipped_at
      return date ? `el ${formatDate(date)}` : ''
    },
    gross() {
      return formatMoney(this.item.gross ?? this.item.subtotal)
    },
    fee() {
      return `− ${formatMoney(this.item.fee)}`
    },
    hasShipping() {
      return Number(this.item.shipping_amount) > 0
    },
    shipping() {
      return `+ ${formatMoney(this.item.shipping_amount)}`
    },
    net() {
      return formatMoney(this.item.net)
    },
    payout() {
      const item = this.item
      if (item.paid_out_at) return { label: `Transferido el ${formatDate(item.paid_out_at)}`, cls: 'text-secondary-800' }
      if (item.escrow_status === 'RELEASED') return { label: 'Listo para transferir', cls: 'text-primary-800' }
      if (item.escrow_status === 'REFUNDED') return { label: 'Devuelto al comprador', cls: 'text-gray-600' }
      return { label: 'Se libera cuando el comprador confirma que lo recibió', cls: 'text-gray-600' }
    },
    canShip() {
      return this.status === 'PENDING'
    },
    waitingBuyer() {
      return this.status === 'SHIPPED'
    }
  },
  methods: {
    ship() {
      this.$emit('ship')
    }
  }
}
</script>

<template>
  <li class="sale-item">
    <div class="flex gap-4 min-w-0">
      <img :src="image" alt="" class="sale-item-image" />
      <div class="min-w-0">
        <p v-if="typeLabel" class="text-xs font-semibold text-secondary-800 m-0">{{ typeLabel }}</p>
        <p class="m-0 font-semibold text-gray-800 break-words">{{ item.product_name }}</p>
        <p class="m-0 text-sm text-gray-600">{{ unitLine }}</p>
        <p v-if="rentalLine" class="m-0 text-sm text-gray-700">{{ rentalLine }}</p>
        <p v-if="item.plaster_description" class="m-0 text-sm text-gray-700 line-clamp-3">Pedido: {{ item.plaster_description }}</p>
        <p v-if="piecesLabel" class="m-0 text-sm text-gray-700">{{ piecesLabel }}</p>
        <p class="mt-2 mb-0 flex flex-wrap items-center gap-2">
          <span class="sale-status" :class="statusClass">{{ statusLabel }}</span>
          <span v-if="statusDate" class="text-xs text-gray-600">{{ statusDate }}</span>
        </p>
      </div>
    </div>

    <div class="sale-item-money">
      <dl class="text-sm space-y-1">
        <div class="sale-line"><dt class="text-gray-600">Venta</dt><dd>{{ gross }}</dd></div>
        <div class="sale-line"><dt class="text-gray-600">Comisión 5%</dt><dd>{{ fee }}</dd></div>
        <div v-if="hasShipping" class="sale-line"><dt class="text-gray-600">Envío</dt><dd>{{ shipping }}</dd></div>
        <div class="sale-line sale-line-total"><dt>Te queda</dt><dd>{{ net }}</dd></div>
      </dl>
      <p class="m-0 text-xs font-medium" :class="payout.cls">{{ payout.label }}</p>
      <button v-if="canShip" type="button" class="button button-sm button-primary h-10" @click="ship">Marcar como enviado</button>
      <p v-else-if="waitingBuyer" class="m-0 text-xs text-gray-600">
        Esperando que el comprador confirme. Si no responde, se da por entregado a los 7 días del envío.
      </p>
    </div>
  </li>
</template>
