<script>
/** Últimas compras del usuario en Mi perfil. */
import { formatPrice, formatDate } from '../../services/format'

// Estados reales del enum order_status de la base
const ORDER_STATUS = {
  CREATED: { label: 'Pendiente de pago', cls: 'bg-amber-100 text-amber-900' },
  PAID: { label: 'Pagado', cls: 'bg-primary-50 text-primary-800' },
  FULFILLING: { label: 'En preparación', cls: 'bg-primary-50 text-primary-800' },
  SHIPPED: { label: 'Enviado', cls: 'bg-primary-50 text-primary-800' },
  DELIVERED: { label: 'Entregado', cls: 'bg-secondary-50 text-secondary-800' },
  COMPLETED: { label: 'Completado', cls: 'bg-secondary-50 text-secondary-800' },
  CANCELED: { label: 'Cancelado', cls: 'bg-gray-100 text-gray-700' },
}

export default {
  name: 'ProfileOrders',
  props: {
    orders: { type: Array, default: () => [] }
  },
  methods: {
    formatPrice,
    formatDate,
    orderStatus(status) {
      return ORDER_STATUS[status] || { label: status, cls: 'bg-gray-100 text-gray-700' }
    },
    itemsLabel(order) {
      return `${order.items_count} ${order.items_count === 1 ? 'artículo' : 'artículos'}`
    }
  }
}
</script>

<template>
  <div class="bg-white rounded-2xl border border-gray-200 p-6">
    <div class="flex items-center justify-between gap-3 mb-4">
      <h2 class="font-heading text-xl font-bold text-gray-800 m-0">Mis compras</h2>
      <RouterLink v-if="orders.length" to="/mis-compras" class="text-sm font-semibold text-primary-700 hover:underline">Ver todas</RouterLink>
    </div>
    <ul v-if="orders.length" class="space-y-3">
      <li v-for="order in orders" :key="order.id" class="p-4 border border-gray-200 rounded-xl flex items-start justify-between gap-3">
        <div>
          <RouterLink v-if="order.status !== 'CREATED'" :to="`/mis-compras/${order.id}`" class="font-semibold text-gray-800 hover:underline">Pedido del {{ formatDate(order.created_at) }}</RouterLink>
          <p v-else class="font-semibold text-gray-800 m-0">Pedido del {{ formatDate(order.created_at) }}</p>
          <p class="text-sm text-gray-600 m-0">{{ itemsLabel(order) }} · <span class="tabular-nums">${{ formatPrice(order.total_amount) }}</span></p>
        </div>
        <div class="flex flex-col items-end gap-2">
          <span class="px-2 py-1 text-xs font-semibold rounded-full whitespace-nowrap" :class="orderStatus(order.status).cls">
            {{ orderStatus(order.status).label }}
          </span>
          <RouterLink v-if="order.status === 'CREATED'" :to="{ path: '/pago/resultado', query: { orden: order.id } }"
            class="text-sm font-semibold text-primary-700 hover:underline whitespace-nowrap">
            Ver estado del pago
          </RouterLink>
        </div>
      </li>
    </ul>
    <div v-else class="text-center py-6">
      <p class="text-gray-600 mb-4">Todavía no hiciste compras. Cuando pagues un pedido lo vas a ver acá.</p>
      <RouterLink to="/productos" class="inline-flex h-11 items-center px-5 border-2 border-primary text-primary font-semibold rounded-lg hover:bg-primary-50 transition">
        Ver catálogo
      </RouterLink>
    </div>
  </div>
</template>
