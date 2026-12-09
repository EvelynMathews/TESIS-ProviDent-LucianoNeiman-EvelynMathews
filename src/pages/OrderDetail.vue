<script>
/**
 * Propósito: Detalle de una compra para el comprador.
 * Muestra el estado del pedido, cada producto agrupado por vendedor con su estado de envío,
 * cómo se pagó, a dónde se entrega y cómo contactar a cada vendedor para coordinar la entrega.
 * Cómo funciona: `getMyOrder` (RPC `get_my_order`) devuelve el pedido solo si es del usuario logueado.
 */
import { getMyOrder, confirmReceived, ORDER_STATUS_LABELS, shortOrderId } from '../services/sales'
import { getProductThumbnails } from '../services/products'
import { getMyRatings } from '../services/ratings'
import { showToast } from '../services/toast'
import { formatDate, countLabel } from '../services/format'
import { orderStatusClass } from '../services/order-status'
import ConfirmModal from '../components/ConfirmModal.vue'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import OrderSellerGroup from '../components/order/OrderSellerGroup.vue'
import OrderSidebar from '../components/order/OrderSidebar.vue'

export default {
  name: 'OrderDetail',
  components: { LoadingSpinner, ConfirmModal, OrderSellerGroup, OrderSidebar },
  data() {
    return {
      order: null,
      thumbs: {},
      ratings: {},
      itemToConfirm: null,
      confirming: false,
      loading: true,
      loadError: '',
    }
  },
  computed: {
    orderLabel() {
      return shortOrderId(this.order?.id)
    },
    groups() {
      const map = {}
      for (const item of this.order?.items || []) {
        const key = item.seller?.id || 'x'
        if (!map[key]) map[key] = { seller: item.seller, items: [] }
        map[key].items.push(item)
      }
      return Object.values(map)
    },
    subtitle() {
      const count = this.order.items.reduce((n, i) => n + (i.quantity || 0), 0)
      return `Realizado el ${formatDate(this.order.created_at, true)} · ${countLabel(count, 'artículo', 'artículos')}`
    },
    statusLabel() {
      return ORDER_STATUS_LABELS[this.order.status] || this.order.status
    },
    statusClass() {
      return orderStatusClass(this.order.status)
    },
    awaitingPayment() {
      return this.order.status === 'CREATED'
    },
    paymentLink() {
      return { path: '/pago/resultado', query: { orden: this.order.id } }
    },
    confirmMessage() {
      return `Al confirmar que recibiste “${this.itemToConfirm?.name}” se libera el pago al vendedor. No se puede deshacer.`
    }
  },
  methods: {
    askConfirm(item) {
      this.itemToConfirm = item
    },
    cancelConfirm() {
      this.itemToConfirm = null
    },
    async confirmItem() {
      this.confirming = true
      try {
        await confirmReceived(this.itemToConfirm.id)
        showToast('¡Gracias por confirmar! Ya podés calificar al vendedor.')
        await this.load(true)
      } catch (e) {
        showToast(e.message, 'error', 5000)
      } finally {
        this.confirming = false
        this.itemToConfirm = null
      }
    },
    async load(silent = false) {
      this.loading = !silent
      this.loadError = ''
      try {
        const id = this.$route.params.id
        this.order = /^[0-9a-f-]{36}$/i.test(id) ? await getMyOrder(id) : null
        if (this.order) {
          document.title = `Compra ${this.orderLabel} · ProviDent`
          this.ratings = await getMyRatings(this.order.items.map(i => i.id))
          this.thumbs = await getProductThumbnails(this.order.items.map(i => i.product_id))
        }
      } catch (e) {
        this.loadError = e.message
      } finally {
        this.loading = false
      }
    },
    reload() {
      this.load()
    }
  },
  watch: {
    '$route.params.id'() { this.load() }
  },
  mounted() {
    this.load()
  }
}
</script>

<template>
  <div class="page pt-6">
    <div class="page-container">
      <nav aria-label="Ruta de navegación" class="mb-4 text-sm">
        <ol class="flex flex-wrap items-center gap-1 text-gray-600">
          <li><RouterLink to="/mis-compras" class="text-primary-700 font-medium hover:underline">Mis compras</RouterLink></li>
          <template v-if="order">
            <li aria-hidden="true">/</li>
            <li class="text-gray-700" aria-current="page">Pedido {{ orderLabel }}</li>
          </template>
        </ol>
      </nav>

      <LoadingSpinner v-if="loading" message="Cargando tu compra..." />

      <div v-else-if="loadError" class="state-error" role="alert">
        <p class="text-red-800 font-semibold mb-4">{{ loadError }}</p>
        <button type="button" class="button button-primary" @click="reload">Reintentar</button>
      </div>

      <div v-else-if="!order" class="state-empty">
        <h1 class="font-heading text-2xl font-bold text-gray-800 mb-2">No encontramos esta compra</h1>
        <p class="text-gray-600 mb-6">Puede que el enlace sea incorrecto o que la compra sea de otra cuenta.</p>
        <RouterLink to="/mis-compras" class="button button-primary">Ver mis compras</RouterLink>
      </div>

      <template v-else>
        <header class="flex flex-wrap items-start justify-between gap-3 mb-6">
          <div>
            <h1 class="font-heading text-3xl font-bold text-gray-800 mb-1">Pedido {{ orderLabel }}</h1>
            <p class="text-gray-600 m-0">{{ subtitle }}</p>
          </div>
          <span class="order-status" :class="statusClass">{{ statusLabel }}</span>
        </header>

        <div v-if="awaitingPayment" class="order-awaiting" role="status">
          <p class="m-0 text-sm text-amber-900 flex-1">Este pedido todavía no tiene un pago aprobado.</p>
          <RouterLink :to="paymentLink" class="text-sm font-semibold text-amber-900 underline underline-offset-4">Ver estado del pago</RouterLink>
        </div>

        <div class="cart-layout">
          <div class="lg:col-span-2 space-y-6">
            <OrderSellerGroup v-for="group in groups" :key="group.seller?.id" :group="group" :order="order"
              :order-label="orderLabel" :thumbs="thumbs" :ratings="ratings" @confirm="askConfirm" />
          </div>

          <OrderSidebar :order="order" />
        </div>
      </template>
    </div>

    <ConfirmModal v-if="itemToConfirm"
      title="¿Recibiste el producto?"
      :message="confirmMessage"
      confirm-text="Sí, lo recibí"
      :danger="false"
      :loading="confirming"
      @confirm="confirmItem"
      @cancel="cancelConfirm" />
  </div>
</template>
