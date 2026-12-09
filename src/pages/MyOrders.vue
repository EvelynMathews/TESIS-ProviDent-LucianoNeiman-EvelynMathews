<script>
/**
 * Propósito: Listado de todas las compras del usuario, con acceso al detalle de cada una.
 * Cómo funciona: `listMyPurchases` trae los pedidos del comprador (oculta checkouts abandonados).
 * Los productos que ya recibió se pueden calificar con estrellas desde acá (`OrderItemRating`).
 */
import { listMyPurchases, ORDER_STATUS_LABELS, shortOrderId } from '../services/sales'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import OrderItemRating from '../components/OrderItemRating.vue'
import { getMyRatings } from '../services/ratings'
import { formatMoney, formatDate } from '../services/format'

import { orderStatusClass } from '../services/order-status'
import { countLabel } from '../services/format'

export default {
    name: 'MyOrders',
    components: { LoadingSpinner, OrderItemRating },
    data() {
        return { orders: [], ratings: {}, loading: true, loadError: '' }
    },
    computed: {
        isEmpty() {
            return this.orders.length === 0
        },
        // Cada compra lista para mostrar
        rows() {
            return this.orders.map(order => ({
                ...order,
                link: order.status === 'CREATED' ? { path: '/pago/resultado', query: { orden: order.id } } : `/mis-compras/${order.id}`,
                title: `Pedido ${shortOrderId(order.id)}`,
                date: `· ${formatDate(order.created_at)}`,
                summary: this.summary(order),
                statusLabel: ORDER_STATUS_LABELS[order.status] || order.status,
                statusClass: orderStatusClass(order.status),
                total: formatMoney(order.total_amount)
            }))
        }
    },
    methods: {
        summary(order) {
            const names = order.names || []
            if (!names.length) return countLabel(order.items_count, 'artículo', 'artículos')
            return names.length > 2 ? `${names.slice(0, 2).join(', ')} y ${names.length - 2} más` : names.join(', ')
        },
        starsFor(item) {
            return this.ratings[item.id] || 0
        },
        async load() {
            this.loading = true
            this.loadError = ''
            try {
                this.orders = await listMyPurchases()
                this.ratings = await getMyRatings(this.orders.flatMap(o => o.rateable.map(i => i.id)))
            } catch (e) {
                this.loadError = e.message
            } finally {
                this.loading = false
            }
        }
    },
    mounted() {
        this.load()
    }
}
</script>

<template>
    <div class="page">
        <div class="page-container max-w-4xl">
            <h1 class="font-heading text-3xl font-bold text-gray-800 mb-6">Mis compras</h1>

            <LoadingSpinner v-if="loading" message="Cargando tus compras..." />

            <div v-else-if="loadError" class="state-error" role="alert">
                <p class="text-red-800 font-semibold mb-4">{{ loadError }}</p>
                <button type="button" class="button button-primary" @click="load">Reintentar</button>
            </div>

            <div v-else-if="isEmpty" class="state-empty">
                <h2 class="font-heading text-2xl font-bold text-gray-800 mb-2">Todavía no hiciste compras</h2>
                <p class="text-gray-600 mb-6">Cuando pagues un pedido lo vas a ver acá, con el seguimiento de cada envío.</p>
                <RouterLink to="/productos" class="button button-lg button-primary">Ver catálogo</RouterLink>
            </div>

            <ul v-else class="space-y-3">
                <li v-for="order in rows" :key="order.id" class="card overflow-hidden">
                    <RouterLink :to="order.link" class="purchase-row">
                        <div class="flex-1 min-w-0">
                            <p class="m-0 font-semibold text-gray-800">
                                {{ order.title }}
                                <span class="font-normal text-gray-600">{{ order.date }}</span>
                            </p>
                            <p class="m-0 text-sm text-gray-600 truncate">{{ order.summary }}</p>
                        </div>
                        <span class="profile-order-status px-2.5" :class="order.statusClass">{{ order.statusLabel }}</span>
                        <span class="font-bold text-gray-900 tabular-nums whitespace-nowrap">{{ order.total }}</span>
                        <svg class="purchase-row-arrow" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5l7 7-7 7" />
                        </svg>
                    </RouterLink>
                    <div v-if="order.rateable.length" class="purchase-rating">
                        <div v-for="item in order.rateable" :key="item.id" class="flex flex-wrap items-center justify-between gap-x-4">
                            <p class="m-0 text-sm font-semibold text-gray-800 truncate max-w-full">{{ item.name }}</p>
                            <OrderItemRating :item-id="item.id" :stars="starsFor(item)" class="mt-0!" />
                        </div>
                    </div>
                    <p v-else-if="order.awaiting" class="purchase-awaiting">
                        Cuando confirmes que lo recibiste vas a poder calificarlo con estrellas.
                    </p>
                </li>
            </ul>
        </div>
    </div>
</template>
