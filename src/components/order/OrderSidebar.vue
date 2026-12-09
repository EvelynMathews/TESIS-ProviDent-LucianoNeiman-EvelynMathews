<script>
/** Columna lateral del detalle de una compra: resumen, pago y entrega. */
import { formatMoney, formatDate } from '../../services/format'
import { freeShippingLabel, deliveryNote } from '../../services/shipping'

const PAYMENT_TYPES = {
  account_money: 'Dinero en cuenta de Mercado Pago',
  credit_card: 'Tarjeta de crédito',
  debit_card: 'Tarjeta de débito',
  prepaid_card: 'Tarjeta prepaga',
  ticket: 'Efectivo',
  bank_transfer: 'Transferencia',
}

const PAYMENT_STATUS = {
  APPROVED: 'Aprobado',
  PENDING: 'Pendiente',
  REJECTED: 'Rechazado',
  REFUNDED: 'Devuelto',
  CHARGED_BACK: 'Contracargo',
}

export default {
  name: 'OrderSidebar',
  props: {
    order: { type: Object, required: true }
  },
  computed: {
    productsTotal() {
      return formatMoney(this.order.total - (this.order.shipping_total || 0))
    },
    shippingTotal() {
      return this.order.shipping_total ? formatMoney(this.order.shipping_total) : freeShippingLabel(this.order.shipping)
    },
    total() {
      return formatMoney(this.order.total)
    },
    payment() {
      return this.order.payment
    },
    paymentLabel() {
      const p = this.payment
      if (!p) return 'Mercado Pago'
      let label = PAYMENT_TYPES[p.type] || 'Mercado Pago'
      if (p.card_last_four) label += ` terminada en ${p.card_last_four}`
      if (Number(p.installments) > 1) label += ` · ${p.installments} cuotas`
      return label
    },
    paymentStatus() {
      const p = this.payment
      if (!p) return ''
      const status = PAYMENT_STATUS[p.status] || p.status
      return p.received_at ? `${status} el ${formatDate(p.received_at, true)}` : status
    },
    address() {
      return this.order.address
    },
    addressLine() {
      const a = this.address
      return [a.city, a.province, a.postal_code ? `CP ${a.postal_code}` : ''].filter(Boolean).join(' · ')
    },
    deliveryNote() {
      return deliveryNote(this.order)
    }
  }
}
</script>

<template>
  <aside class="space-y-6 lg:sticky lg:top-24">
    <section class="panel" aria-labelledby="summary-title">
      <h2 id="summary-title" class="panel-title mb-4">Resumen</h2>
      <dl class="space-y-3 text-gray-700">
        <div class="flex justify-between gap-3"><dt>Productos</dt><dd class="m-0 tabular-nums">{{ productsTotal }}</dd></div>
        <div class="flex justify-between gap-3"><dt>Envío</dt><dd class="m-0 tabular-nums text-right">{{ shippingTotal }}</dd></div>
        <div class="flex justify-between gap-3 pt-3 border-t border-gray-200">
          <dt class="font-heading font-bold text-gray-800">Total pagado</dt>
          <dd class="m-0 font-heading text-xl font-bold text-gray-900 tabular-nums">{{ total }}</dd>
        </div>
      </dl>
    </section>

    <section class="panel" aria-labelledby="payment-title">
      <h2 id="payment-title" class="panel-title">Pago</h2>
      <p class="m-0 text-gray-800">{{ paymentLabel }}</p>
      <p v-if="paymentStatus" class="m-0 text-sm text-gray-600">{{ paymentStatus }}</p>
      <p v-if="payment?.provider_pay_id" class="m-0 mt-1 text-xs text-gray-600 tabular-nums">Operación de Mercado Pago N.° {{ payment.provider_pay_id }}</p>
    </section>

    <section v-if="address" class="panel" aria-labelledby="address-title">
      <h2 id="address-title" class="panel-title">Entrega</h2>
      <p class="m-0 font-semibold text-gray-800 break-words">{{ address.street }}</p>
      <p class="m-0 text-sm text-gray-600">{{ addressLine }}</p>
      <p v-if="address.recipient_name" class="m-0 text-sm text-gray-600">Recibe: {{ address.recipient_name }}</p>
      <p class="mt-3 mb-0 text-sm text-gray-600">{{ deliveryNote }}</p>
    </section>

    <p class="text-sm text-gray-600 m-0">
      ¿Algún problema con tu compra? <RouterLink to="/soporte" class="link-underline">Escribinos</RouterLink>.
    </p>
  </aside>
</template>
