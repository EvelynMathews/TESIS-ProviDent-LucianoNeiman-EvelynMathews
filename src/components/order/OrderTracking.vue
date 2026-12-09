<script>
/** Seguimiento del envío de un artículo: Pagado → Enviado → Entregado. */
import { FULFILLMENT_LABELS } from '../../services/sales'
import { formatDate } from '../../services/format'

const STEPS = ['PENDING', 'SHIPPED', 'DELIVERED']

export default {
  name: 'OrderTracking',
  props: {
    item: { type: Object, required: true }
  },
  computed: {
    label() {
      const status = this.item.fulfillment_status
      return `Estado del envío: ${FULFILLMENT_LABELS[status] || status}`
    },
    shippedClass() {
      return this.stepClass('SHIPPED')
    },
    deliveredClass() {
      return this.stepClass('DELIVERED')
    },
    shippedDate() {
      return this.item.shipped_at ? ` · ${formatDate(this.item.shipped_at)}` : ''
    },
    deliveredDate() {
      return this.item.delivered_at ? ` · ${formatDate(this.item.delivered_at)}` : ''
    }
  },
  methods: {
    stepClass(step) {
      const reached = STEPS.indexOf(step) <= STEPS.indexOf(this.item.fulfillment_status)
      return reached ? 'track-done' : 'track-todo'
    }
  }
}
</script>

<template>
  <ol class="track" :aria-label="label">
    <li class="track-step track-done">Pagado</li>
    <li aria-hidden="true" class="track-sep"></li>
    <li class="track-step" :class="shippedClass">Enviado<span class="font-normal">{{ shippedDate }}</span></li>
    <li aria-hidden="true" class="track-sep"></li>
    <li class="track-step" :class="deliveredClass">Entregado<span class="font-normal">{{ deliveredDate }}</span></li>
  </ol>
</template>
