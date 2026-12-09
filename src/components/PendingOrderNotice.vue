<script>
/**
 * Aviso al volver a ProviDent cuando el último pago iniciado se canceló (por ejemplo, el vendedor pausó
 * un producto y venció el link de Mercado Pago). La página de error de Mercado Pago no tiene botón para
 * volver, así que el aviso aparece en cualquier página al regresar.
 */
import { getPendingOrder, getOrderStatus, clearPendingOrder } from '../services/checkout'
import { orderHasUnavailableProducts } from '../services/unavailable-products'

export default {
    name: 'PendingOrderNotice',
    data() {
        return { orderId: null, unavailable: false }
    },
    computed: {
        visible() {
            return Boolean(this.orderId) && this.$route.path !== '/pago/resultado'
        },
        shortOrder() {
            return this.orderId ? this.orderId.slice(0, 8).toUpperCase() : ''
        }
    },
    methods: {
        async check() {
            const pending = getPendingOrder()
            if (!pending) {
                this.orderId = null
                return
            }
            try {
                if (await getOrderStatus(pending.orderId) !== 'CANCELED') return
                this.unavailable = await orderHasUnavailableProducts(pending.orderId)
                this.orderId = pending.orderId
            } catch { /* sin conexión: se vuelve a revisar al volver a la pestaña */ }
        },
        dismiss() {
            clearPendingOrder()
            this.orderId = null
        },
        onVisible() {
            if (document.visibilityState === 'visible') this.check()
        }
    },
    watch: {
        '$route.path'(path) {
            if (path === '/pago/resultado') this.orderId = null
        }
    },
    mounted() {
        this.check()
        window.addEventListener('pageshow', this.check)
        document.addEventListener('visibilitychange', this.onVisible)
    },
    beforeUnmount() {
        window.removeEventListener('pageshow', this.check)
        document.removeEventListener('visibilitychange', this.onVisible)
    }
}
</script>

<template>
    <div v-if="visible" class="bg-amber-50 border-b border-amber-200" role="alert">
        <div class="pending-notice">
            <p class="m-0 flex-1 text-sm text-amber-900">
                <span class="font-semibold">Tu pago del pedido #{{ shortOrder }} no se completó.</span>
                <template v-if="unavailable"> Un producto dejó de estar disponible (el vendedor lo pausó o lo eliminó) y cancelamos el pago antes de cobrarte. No se te cobró nada.</template>
                <template v-else> El pedido se canceló. Si llegaste a pagar, el dinero se devuelve al mismo medio de pago.</template>
            </p>
            <div class="flex gap-2 shrink-0">
                <RouterLink to="/carrito" class="text-btn warning-action" @click="dismiss">Ver carrito</RouterLink>
                <button type="button" class="text-btn warning-dismiss" @click="dismiss">Entendido</button>
            </div>
        </div>
    </div>
</template>
