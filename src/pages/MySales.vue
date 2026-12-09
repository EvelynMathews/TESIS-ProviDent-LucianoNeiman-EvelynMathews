<script>
/**
 * Propósito: "Mis ventas" del vendedor. Lista lo vendido y pagado, con los datos del comprador
 * para coordinar la entrega, el envío cobrado, el avance de cada envío y cuánto le corresponde cobrar.
 * Cómo funciona:
 *  - `getSellerSales` (RPC) trae una fila por producto vendido; acá se agrupan por pedido.
 *  - El vendedor avanza el envío: Pendiente -> Enviado (`updateFulfillment`). La entrega la confirma el comprador.
 *    Con esa confirmación (o a los 7 días del envío), su parte (neto, ya descontado el 5% de comisión) queda lista para que
 *    ProviDent se la transfiera a la cuenta cargada en sus datos de cobro.
 */
import { getSellerSales, updateFulfillment } from '../services/sales'
import { getPayoutInfo } from '../services/sellers'
import { getProductThumbnails } from '../services/products'
import { showToast } from '../services/toast'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import ConfirmModal from '../components/ConfirmModal.vue'
import PayoutInfoForm from '../components/PayoutInfoForm.vue'
import FilterChips from '../components/FilterChips.vue'
import SalesTotals from '../components/sales/SalesTotals.vue'
import SaleOrder from '../components/sales/SaleOrder.vue'

const FILTERS = [
    { value: 'PENDING', label: 'Para enviar' },
    { value: 'SHIPPED', label: 'Enviadas' },
    { value: 'DELIVERED', label: 'Entregadas' },
    { value: 'ALL', label: 'Todas' },
]

export default {
    name: 'MySales',
    components: { LoadingSpinner, ConfirmModal, PayoutInfoForm, FilterChips, SalesTotals, SaleOrder },
    data() {
        return {
            sales: [],
            thumbs: {},
            payoutInfo: null,
            showPayoutForm: false,
            loading: true,
            loadError: '',
            filter: 'PENDING',
            pendingAction: null, // { item }
            saving: false,
        }
    },
    computed: {
        counts() {
            const c = { PENDING: 0, SHIPPED: 0, DELIVERED: 0, ALL: this.sales.length }
            for (const s of this.sales) c[s.fulfillment_status] = (c[s.fulfillment_status] || 0) + 1
            return c
        },
        filterOptions() {
            return FILTERS.map(f => ({ ...f, count: this.counts[f.value] || 0 }))
        },
        showPayoutSection() {
            return !this.payoutInfo || this.showPayoutForm
        },
        payoutTitle() {
            return this.payoutInfo ? 'Modificar datos de cobro' : 'Cargá tus datos de cobro'
        },
        showAccount() {
            return Boolean(this.payoutInfo) && !this.showPayoutForm
        },
        totals() {
            const t = { toCollect: 0, held: 0, paid: 0 }
            for (const s of this.sales) {
                const net = Number(s.net) || 0
                if (s.paid_out_at) t.paid += net
                else if (s.escrow_status === 'RELEASED') t.toCollect += net
                else if (s.escrow_status === 'HELD') t.held += net
            }
            return t
        },
        orders() {
            const list = this.filter === 'ALL' ? this.sales : this.sales.filter(s => s.fulfillment_status === this.filter)
            const map = {}
            for (const s of list) {
                if (!map[s.order_id]) map[s.order_id] = { id: s.order_id, created_at: s.created_at, buyer: s.buyer, address: s.address, items: [], shipping: {} }
                map[s.order_id].items.push(s)
                if (s.shipping) map[s.order_id].shipping[s.shipping.method] = s.shipping
            }
            return Object.values(map).sort((a, b) => new Date(b.created_at) - new Date(a.created_at))
        },
        emptyMessage() {
            if (!this.sales.length) return 'Todavía no vendiste nada. Cuando un comprador pague una de tus publicaciones, la vas a ver acá.'
            return {
                PENDING: 'No tenés ventas pendientes de envío.',
                SHIPPED: 'No tenés ventas en camino.',
                DELIVERED: 'Todavía no tenés ventas entregadas.',
            }[this.filter] || 'No hay ventas para mostrar.'
        },
        confirmCopy() {
            if (!this.pendingAction) return {}
            const name = this.pendingAction.item.product_name
            return {
                title: 'Marcar como enviado',
                message: `¿Ya despachaste “${name}”? El comprador va a ver que está en camino y va a poder confirmar cuando lo reciba.`,
                confirm: 'Sí, lo envié'
            }
        }
    },
    methods: {
        openPayoutForm() {
            this.showPayoutForm = true
        },
        closePayoutForm() {
            this.showPayoutForm = false
        },
        cancelAction() {
            this.pendingAction = null
        },
        askShipped(item) {
            this.pendingAction = { item }
        },
        async confirmUpdate() {
            const { item } = this.pendingAction
            this.saving = true
            try {
                await updateFulfillment(item.order_item_id, 'SHIPPED')
                const fresh = this.sales.find(s => s.order_item_id === item.order_item_id)
                if (fresh) {
                    fresh.fulfillment_status = 'SHIPPED'
                    fresh.shipped_at = new Date().toISOString()
                }
                showToast('Venta marcada como enviada')
                this.pendingAction = null
            } catch (e) {
                showToast(e.message, 'error', 5000)
            } finally {
                this.saving = false
            }
        },
        onPayoutSaved(info) {
            this.payoutInfo = info
            this.showPayoutForm = false
            showToast('Datos de cobro guardados')
        },
        async load() {
            this.loading = true
            this.loadError = ''
            try {
                const [sales, payoutInfo] = await Promise.all([getSellerSales(), getPayoutInfo()])
                this.sales = sales
                this.payoutInfo = payoutInfo
                if (!sales.some(s => s.fulfillment_status === 'PENDING') && sales.length) this.filter = 'ALL'
                this.thumbs = await getProductThumbnails(sales.map(s => s.product_id))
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
        <div class="page-container">
            <div class="page-heading items-end gap-3">
                <div>
                    <h1 class="font-heading text-3xl font-bold text-gray-800 mb-1">Mis ventas</h1>
                    <p class="text-gray-600 m-0">Despachá tus ventas y seguí lo que te corresponde cobrar.</p>
                </div>
                <RouterLink to="/mis-productos" class="link text-sm">Ver mis publicaciones</RouterLink>
            </div>

            <LoadingSpinner v-if="loading" message="Cargando tus ventas..." />

            <div v-else-if="loadError" class="state-error" role="alert">
                <p class="text-red-800 font-semibold mb-4">{{ loadError }}</p>
                <button type="button" class="button button-primary" @click="load">Reintentar</button>
            </div>

            <template v-else>
                <section v-if="showPayoutSection" class="payout-callout" aria-labelledby="payout-title">
                    <h2 id="payout-title" class="panel-title mb-1">{{ payoutTitle }}</h2>
                    <p class="text-sm text-gray-700 mb-4">Sin un CBU, CVU o alias no podemos transferirte el dinero de tus ventas.</p>
                    <div class="bg-white rounded-xl p-4 sm:p-5">
                        <PayoutInfoForm id-prefix="sales-payout" :initial="payoutInfo" @saved="onPayoutSaved" @cancel="closePayoutForm" />
                    </div>
                </section>

                <SalesTotals :totals="totals" :payout-info="payoutInfo" :show-account="showAccount" @change-account="openPayoutForm" />

                <FilterChips v-model="filter" :options="filterOptions" label="Filtrar ventas por estado de envío" scroll />

                <p v-if="!orders.length" class="state-empty p-8 text-gray-600">{{ emptyMessage }}</p>

                <ul v-else class="space-y-5">
                    <SaleOrder v-for="order in orders" :key="order.id" :order="order" :thumbs="thumbs" @ship="askShipped" />
                </ul>
            </template>
        </div>

        <ConfirmModal v-if="pendingAction"
            :title="confirmCopy.title"
            :message="confirmCopy.message"
            :confirm-text="confirmCopy.confirm"
            :danger="false"
            :loading="saving"
            @confirm="confirmUpdate"
            @cancel="cancelAction" />
    </div>
</template>
