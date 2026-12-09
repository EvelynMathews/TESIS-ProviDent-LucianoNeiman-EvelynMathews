<script>
/** Productos de un mismo vendedor dentro de una compra, con el contacto y el envío. */
import ContactBlock from '../ContactBlock.vue'
import OrderItemRow from './OrderItemRow.vue'
import { formatMoney } from '../../services/format'
import { etaLabel } from '../../services/shipping'

export default {
  name: 'OrderSellerGroup',
  components: { ContactBlock, OrderItemRow },
  props: {
    group: { type: Object, required: true },
    order: { type: Object, required: true },
    orderLabel: { type: String, required: true },
    thumbs: { type: Object, default: () => ({}) },
    ratings: { type: Object, default: () => ({}) }
  },
  emits: ['confirm'],
  computed: {
    seller() {
      return this.group.seller
    },
    sellerPath() {
      return `/usuario/${this.seller.id}`
    },
    ariaLabel() {
      return `Productos de ${this.seller?.name}`
    },
    showContact() {
      return ['PAID', 'FULFILLING', 'SHIPPED', 'DELIVERED', 'COMPLETED'].includes(this.order.status)
    },
    shipping() {
      return (this.order.shipping || []).filter(s => s.seller_id === this.seller.id).map(ship => ({
        key: ship.method + ship.price,
        line: this.shippingLine(ship),
        price: this.shippingPrice(ship)
      }))
    },
    hasServices() {
      return this.group.items.some(i => i.product_type !== 'SUPPLY')
    },
    showShipping() {
      return this.shipping.length > 0 || this.hasServices
    }
  },
  methods: {
    shippingLine(ship) {
      const name = ship.price || ship.eta_days ? `Envío: ${ship.method}` : ship.method
      return ship.eta_days ? `${name} · ${etaLabel(ship.eta_days)}` : name
    },
    shippingPrice(ship) {
      if (ship.price) return formatMoney(ship.price)
      return ship.eta_days ? 'Sin costo' : 'A coordinar'
    },
    canConfirm(item) {
      return item.fulfillment_status === 'SHIPPED' && this.order.status !== 'CANCELED'
    },
    canRate(item) {
      return item.fulfillment_status === 'DELIVERED' && this.order.payment?.status === 'APPROVED'
    },
    confirm(item) {
      this.$emit('confirm', item)
    }
  }
}
</script>

<template>
  <section class="panel" :aria-label="ariaLabel">
    <p class="mb-4 text-gray-700">
      Vendido por
      <RouterLink :to="sellerPath" class="font-semibold text-gray-900 hover:underline">{{ seller.name }}</RouterLink>
    </p>

    <ContactBlock v-if="showContact" class="mb-4"
      :name="seller.name"
      :phone="seller.phone"
      :email="seller.email"
      role="vendedor"
      :order-label="orderLabel" />

    <ul v-if="showShipping" class="mb-4 space-y-1 text-sm text-gray-700">
      <li v-for="ship in shipping" :key="ship.key" class="flex flex-wrap justify-between gap-x-3">
        <span>{{ ship.line }}</span>
        <span class="tabular-nums font-semibold">{{ ship.price }}</span>
      </li>
      <li v-if="hasServices" class="text-gray-600">Prótesis, yeso y alquileres: la entrega se coordina con el vendedor.</li>
    </ul>

    <ul class="space-y-5">
      <OrderItemRow v-for="item in group.items" :key="item.id" :item="item"
        :thumb="thumbs[item.product_id]" :stars="ratings[item.id]"
        :can-confirm="canConfirm(item)" :can-rate="canRate(item)"
        @confirm="confirm(item)" />
    </ul>
  </section>
</template>
