<script>
/**
 * Propósito: Último paso antes de pagar. El comprador elige dónde recibe el pedido, revisa lo que
 * compra (agrupado por vendedor) y paga con Mercado Pago.
 * Cómo funciona: Carga el carrito, los domicilios y las provincias. Al confirmar llama a
 * `startCheckout` (Edge Function `create-checkout`), que valida todo de nuevo en el servidor,
 * crea el pedido y devuelve la URL de Mercado Pago; después redirige a esa URL.
 * Si el servidor detecta problemas (sin stock, producto pausado, vendedor sin cuenta de cobro)
 * se marcan en cada producto con la acción para resolverlos.
 */
import { getCartItems, getCartTotal, syncCartWithSupabase } from '../services/cart'
import { listMyAddresses } from '../services/addresses'
import { listProvinces } from '../services/products'
import { startCheckout } from '../services/checkout'
import { subscribeToAuthStateChanges } from '../services/auth'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import PhonePromptModal from '../components/PhonePromptModal.vue'
import CheckoutAddressStep from '../components/checkout/CheckoutAddressStep.vue'
import CheckoutSellerGroup from '../components/checkout/CheckoutSellerGroup.vue'
import CheckoutSummary from '../components/checkout/CheckoutSummary.vue'
import { quoteMyShipping, isCoordinated } from '../services/shipping'

export default {
    name: 'Checkout',
    components: { LoadingSpinner, PhonePromptModal, CheckoutAddressStep, CheckoutSellerGroup, CheckoutSummary },
    data() {
        return {
            loading: true,
            loadError: '',
            addresses: [],
            provinces: [],
            selectedAddressId: null,
            shipping: [],
            shippingLoading: false,
            shippingError: '',
            showAddressForm: false,
            paying: false,
            payError: '',
            problems: [],
            userId: null,
            userPhone: '',
            askPhone: false,
        }
    },
    computed: {
        cartItems() {
            return getCartItems().value
        },
        total() {
            return getCartTotal()
        },
        shippingReady() {
            return !this.shippingLoading && !this.shippingError && !!this.selectedAddressId
        },
        chargesShipping() {
            return !this.shipping.length || this.shipping.some(g => !isCoordinated(g))
        },
        uncovered() {
            return this.shipping.filter(g => !g.covered)
        },
        itemCount() {
            return this.cartItems.reduce((n, i) => n + (i.quantity || 0), 0)
        },
        groups() {
            const bySeller = {}
            for (const item of this.cartItems) {
                const key = item.seller?.id || 'sin-vendedor'
                if (!bySeller[key]) bySeller[key] = { sellerId: key, sellerName: item.seller?.username || 'Vendedor', items: [], subtotal: 0 }
                bySeller[key].items.push(item)
                if (!item.unavailable) bySeller[key].subtotal += (item.price || 0) * (item.quantity || 0)
            }
            return Object.values(bySeller)
        },
        /** Publicaciones propias en el carrito: no se pueden comprar (el servidor también lo valida). */
        ownItems() {
            return this.userId ? this.cartItems.filter(i => i.seller?.id === this.userId) : []
        },
        problemsByProduct() {
            const own = this.ownItems.map(i => [i.product_id, 'Es una publicación tuya: quitala del carrito para pagar'])
            const gone = this.cartItems.filter(i => i.unavailable).map(i => [i.product_id, `No disponible: ${i.unavailable.toLowerCase()}. Quitala del carrito para pagar.`])
            const noShipping = this.uncovered.flatMap(g => g.product_ids.map(id => [id, 'El vendedor no hace envíos a la provincia de este domicilio']))
            return Object.fromEntries([...own, ...gone, ...noShipping, ...this.problems.map(p => [p.product_id, p.reason])])
        },
        canPay() {
            return !this.paying && this.cartItems.length > 0 && !!this.selectedAddressId && !this.showAddressForm && !this.ownItems.length
                && !this.cartItems.some(i => i.unavailable)
                && this.shippingReady && !this.uncovered.length
        },
        payHint() {
            if (this.ownItems.length) return 'Tu carrito tiene publicaciones tuyas. Quitalas para poder pagar.'
            if (this.cartItems.some(i => i.unavailable)) return 'Hay productos que ya no están disponibles. Quitalos del carrito para poder pagar.'
            if (!this.selectedAddressId) return 'Elegí o agregá un domicilio de entrega para continuar.'
            if (this.showAddressForm) return 'Guardá el domicilio para continuar.'
            if (this.shippingLoading) return 'Calculando el envío…'
            if (this.shippingError) return this.shippingError
            if (this.uncovered.length) return 'Algunos productos no se envían a este domicilio. Elegí otro o quitalos del carrito.'
            return ''
        }
    },
    watch: {
        selectedAddressId: 'loadShipping',
        cartItems: 'loadShipping'
    },
    methods: {
        shippingFor(sellerId) {
            return this.shipping.filter(g => g.seller_id === sellerId)
        },
        async loadShipping() {
            this.shipping = []
            this.shippingError = ''
            if (!this.selectedAddressId) return
            const addressId = this.selectedAddressId
            this.shippingLoading = true
            try {
                const result = await quoteMyShipping(addressId)
                if (addressId === this.selectedAddressId) this.shipping = result
            } catch (e) {
                console.error('Error calculando el envío', e)
                if (addressId === this.selectedAddressId) this.shippingError = 'No pudimos calcular el envío. Probá de nuevo.'
            } finally {
                if (addressId === this.selectedAddressId) this.shippingLoading = false
            }
        },
        async load() {
            this.loading = true
            this.loadError = ''
            try {
                const [, addresses, provinces] = await Promise.all([
                    syncCartWithSupabase(),
                    listMyAddresses(),
                    listProvinces(),
                ])
                this.addresses = addresses
                this.provinces = provinces
                const primary = addresses.find(a => a.is_primary) || addresses[0]
                this.selectedAddressId = primary?.id || null
                this.showAddressForm = addresses.length === 0
            } catch (e) {
                console.error('Error cargando checkout', e)
                this.loadError = 'No pudimos cargar tus datos. Revisá tu conexión e intentá de nuevo.'
            } finally {
                this.loading = false
            }
        },
        async onAddressSaved(id) {
            this.addresses = await listMyAddresses()
            this.selectedAddressId = id
            this.showAddressForm = false
        },
        async pay() {
            if (!this.canPay) return
            if (!this.userPhone) {
                this.askPhone = true
                return
            }
            this.paying = true
            this.payError = ''
            this.problems = []
            try {
                const { checkout_url } = await startCheckout(this.selectedAddressId)
                window.location.assign(checkout_url)
            } catch (e) {
                this.paying = false
                this.payError = e.message
                this.problems = e.problems || []
                if (e.code === 'UNAUTHORIZED') {
                    this.$router.push({ path: '/login', query: { redirect: '/checkout' } })
                    return
                }
                if (e.code === 'EMPTY_CART') await syncCartWithSupabase()
                this.$refs.summary?.focusError()
            }
        },
        onPageShow(event) {
            // Al volver con "Atrás" desde Mercado Pago la página puede restaurarse congelada en "cargando"
            if (event.persisted) this.paying = false
        },
        onPhoneSaved(phone) {
            this.userPhone = phone
            this.askPhone = false
            this.$nextTick(() => this.pay())
        }
    },
    mounted() {
        this.unsubscribeAuth = subscribeToAuthStateChanges(user => {
            this.userId = user.id
            this.userPhone = user.phone || ''
        })
        window.addEventListener('pageshow', this.onPageShow)
        this.load()
    },
    beforeUnmount() {
        this.unsubscribeAuth?.()
        window.removeEventListener('pageshow', this.onPageShow)
    }
}
</script>

<template>
    <div class="min-h-screen bg-gray-50 pt-6 pb-16">
        <div class="max-w-6xl mx-auto px-4">
            <nav aria-label="Ruta de navegación" class="mb-4 text-sm">
                <ol class="flex flex-wrap items-center gap-1 text-gray-600">
                    <li><RouterLink to="/carrito" class="text-primary-700 font-medium hover:underline">Carrito</RouterLink></li>
                    <li aria-hidden="true">/</li>
                    <li class="text-gray-700" aria-current="page">Finalizar compra</li>
                </ol>
            </nav>

            <h1 class="font-heading text-3xl font-bold text-gray-800 mb-6">Finalizar compra</h1>

            <LoadingSpinner v-if="loading" message="Preparando tu compra..." />

            <div v-else-if="loadError" class="bg-white rounded-xl border border-red-200 p-8 text-center" role="alert">
                <p class="text-red-800 font-semibold mb-4">{{ loadError }}</p>
                <button type="button" @click="load()" class="px-5 py-2.5 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600">Reintentar</button>
            </div>

            <div v-else-if="!cartItems.length" class="bg-white rounded-xl border border-gray-200 p-10 text-center">
                <h2 class="font-heading text-2xl font-bold text-gray-800 mb-2">Tu carrito está vacío</h2>
                <p class="text-gray-600 mb-6">Agregá productos antes de finalizar la compra.</p>
                <RouterLink to="/productos" class="inline-block px-6 py-3 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600 transition">
                    Ver catálogo
                </RouterLink>
            </div>

            <div v-else class="grid grid-cols-1 lg:grid-cols-3 gap-6 lg:gap-8 items-start">
                <div class="lg:col-span-2 space-y-6">
                    <CheckoutAddressStep v-model="selectedAddressId" v-model:show-form="showAddressForm"
                        :addresses="addresses" :provinces="provinces" :charges-shipping="chargesShipping"
                        @saved="onAddressSaved" />

                    <section class="bg-white rounded-2xl border border-gray-200 p-5 sm:p-6" aria-labelledby="order-title">
                        <div class="flex flex-wrap items-center justify-between gap-x-3 gap-y-2 mb-4">
                            <h2 id="order-title" class="font-heading text-xl font-bold text-gray-800 m-0">
                                <span class="step-badge" aria-hidden="true">2</span>Revisá tu pedido
                            </h2>
                            <RouterLink to="/carrito" class="text-sm font-semibold text-primary-700 hover:underline whitespace-nowrap">Editar carrito</RouterLink>
                        </div>

                        <div class="space-y-5">
                            <CheckoutSellerGroup v-for="group in groups" :key="group.sellerId"
                                :group="group" :shipping="shippingFor(group.sellerId)" :problems="problemsByProduct" />
                        </div>
                    </section>
                </div>

                <CheckoutSummary ref="summary" :item-count="itemCount" :total="total" :shipping="shipping"
                    :shipping-loading="shippingLoading" :has-address="!!selectedAddressId"
                    :pay-error="payError" :has-problems="problems.length > 0"
                    :can-pay="canPay" :paying="paying" :pay-hint="payHint" @pay="pay" />
            </div>
        </div>

        <PhonePromptModal v-if="askPhone"
            title="Cargá tu teléfono para pagar"
            message="Cuando se confirme el pago, los vendedores necesitan tu número para coordinar la entrega. Solo lo ven ellos, y solo para esta compra."
            submit-text="Guardar y continuar"
            :initial-phone="userPhone"
            @saved="onPhoneSaved"
            @cancel="askPhone = false" />
    </div>
</template>
