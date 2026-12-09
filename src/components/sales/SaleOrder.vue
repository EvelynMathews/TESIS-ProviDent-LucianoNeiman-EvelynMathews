<script>
/** Un pedido en "Mis ventas": comprador, entrega, envío cobrado y los productos vendidos. */
import ContactBlock from '../ContactBlock.vue'
import SaleItem from './SaleItem.vue'
import { shortOrderId } from '../../services/sales'
import { formatMoney, formatDate, countLabel } from '../../services/format'

export default {
  name: 'SaleOrder',
  components: { ContactBlock, SaleItem },
  props: {
    order: { type: Object, required: true },
    thumbs: { type: Object, default: () => ({}) }
  },
  emits: ['ship'],
  computed: {
    orderLabel() {
      return shortOrderId(this.order.id)
    },
    heading() {
      return `Pedido ${this.orderLabel} · ${formatDate(this.order.created_at, true)}`
    },
    addressLine() {
      const a = this.order.address
      if (!a) return ''
      const place = [a.city, a.province, a.postal_code ? `CP ${a.postal_code}` : ''].filter(Boolean).join(' · ')
      const recipient = a.recipient_name ? ` · Recibe ${a.recipient_name}` : ''
      return `${a.street} · ${place}${recipient}`
    },
    shippingLines() {
      return Object.values(this.order.shipping).map(ship => ({
        key: ship.method,
        title: ship.price ? `Envío cobrado: ${ship.method}` : ship.method,
        detail: [
          ship.price ? ` · ${formatMoney(ship.price)}, va entero para vos` : '',
          ship.eta_days ? ` · prometido en ${countLabel(ship.eta_days, 'día hábil', 'días hábiles')}` : ''
        ].join('')
      }))
    }
  },
  methods: {
    ship(item) {
      this.$emit('ship', item)
    }
  }
}
</script>

<template>
  <li class="sale-order">
    <div class="sale-order-header">
      <div class="min-w-0">
        <p class="m-0 text-sm text-gray-600">{{ heading }}</p>
        <p class="m-0 font-semibold text-gray-900">{{ order.buyer?.name }}</p>
        <p v-if="addressLine" class="m-0 text-sm text-gray-700 break-words">{{ addressLine }}</p>
      </div>
      <p v-for="ship in shippingLines" :key="ship.key" class="m-0 text-sm text-gray-700">
        <span class="font-semibold">{{ ship.title }}</span>{{ ship.detail }}
      </p>
      <ContactBlock :name="order.buyer?.name" :phone="order.buyer?.phone" :email="order.buyer?.email"
        role="comprador" :order-label="orderLabel" />
    </div>

    <ul class="divide-y divide-gray-100">
      <SaleItem v-for="item in order.items" :key="item.order_item_id" :item="item" :thumb="thumbs[item.product_id]" @ship="ship(item)" />
    </ul>
  </li>
</template>
