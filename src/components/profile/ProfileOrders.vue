<script>
/** Últimas compras del usuario en Mi perfil. */
import { formatPrice, formatDate, countLabel } from '../../services/format'

// Estados reales del enum order_status de la base
const ORDER_STATUS = {
  CREATED: { label: 'Pendiente de pago', cls: 'order-status-waiting' },
  PAID: { label: 'Pagado', cls: 'order-status-active' },
  FULFILLING: { label: 'En preparación', cls: 'order-status-active' },
  SHIPPED: { label: 'Enviado', cls: 'order-status-active' },
  DELIVERED: { label: 'Entregado', cls: 'order-status-done' },
  COMPLETED: { label: 'Completado', cls: 'order-status-done' },
  CANCELED: { label: 'Cancelado', cls: 'order-status-other' },
}

export default {
  name: 'ProfileOrders',
  props: {
    orders: { type: Array, default: () => [] }
  },
  computed: {
    hasOrders() {
      return this.orders.length > 0
    },
    // Cada compra lista para mostrar: título, detalle, estado y a dónde lleva
    rows() {
      return this.orders.map(order => {
        const pending = order.status === 'CREATED'
        return {
          id: order.id,
          title: `Pedido del ${formatDate(order.created_at)}`,
          detail: `${countLabel(order.items_count, 'artículo', 'artículos')} · $${formatPrice(order.total_amount)}`,
          status: ORDER_STATUS[order.status] || { label: order.status, cls: 'order-status-other' },
          detailPath: pending ? null : `/mis-compras/${order.id}`,
          paymentLink: pending ? { path: '/pago/resultado', query: { orden: order.id } } : null
        }
      })
    }
  }
}
</script>

<template>
  <div class="panel p-6">
    <div class="panel-heading">
      <h2 class="title-section m-0">Mis compras</h2>
      <RouterLink v-if="hasOrders" to="/mis-compras" class="link text-sm">Ver todas</RouterLink>
    </div>
    <ul v-if="hasOrders" class="space-y-3">
      <li v-for="order in rows" :key="order.id" class="profile-order">
        <div>
          <RouterLink v-if="order.detailPath" :to="order.detailPath" class="font-semibold text-gray-800 hover:underline">{{ order.title }}</RouterLink>
          <p v-else class="font-semibold text-gray-800 m-0">{{ order.title }}</p>
          <p class="text-sm text-gray-600 m-0 tabular-nums">{{ order.detail }}</p>
        </div>
        <div class="flex flex-col items-end gap-2">
          <span class="profile-order-status" :class="order.status.cls">{{ order.status.label }}</span>
          <RouterLink v-if="order.paymentLink" :to="order.paymentLink" class="link text-sm whitespace-nowrap">Ver estado del pago</RouterLink>
        </div>
      </li>
    </ul>
    <div v-else class="text-center py-6">
      <p class="text-gray-600 mb-4">Todavía no hiciste compras. Cuando pagues un pedido lo vas a ver acá.</p>
      <RouterLink to="/productos" class="button button-outline">Ver catálogo</RouterLink>
    </div>
  </div>
</template>
