<script>
/**
 * Propósito: Vista del perfil personal del usuario logueado.
 * Función: Centro de control del usuario: datos personales, domicilios, compras,
 * estado de vendedor (cobros y publicaciones) y acciones de cuenta.
 * Cómo funciona: `loadProfile` carga en paralelo el perfil, el rol de vendedor, la cuenta de cobro,
 * los pedidos y las provincias. Cada sección vive en components/profile/.
 */
import { isCurrentUserSeller, hasPaymentAccount, getMySellerPlan } from '../services/sellers'
import { supabase } from '../services/supabase'
import { listMyProducts, listProvinces } from '../services/products'
import { getUserProfileById } from '../services/user-profiles'
import { listMyOrders } from '../services/addresses'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import OrganicShapes from '../components/home/OrganicShapes.vue'
import ProfileAddresses from '../components/profile/ProfileAddresses.vue'
import ProfileOrders from '../components/profile/ProfileOrders.vue'
import ProfileSellerCard from '../components/profile/ProfileSellerCard.vue'
import ProfileAccount from '../components/profile/ProfileAccount.vue'

export default {
    name: 'MyProfile',
    components: {
        OrganicShapes,
        LoadingSpinner,
        ProfileAddresses,
        ProfileOrders,
        ProfileSellerCard,
        ProfileAccount
    },
    data() {
        return {
            userProfile: null,
            isSeller: false,
            hasPayment: false,
            plan: null,
            myProducts: [],
            provinces: [],
            orders: [],
            loading: true,
            loadError: '',
        }
    },
    computed: {
        initials() {
            const p = this.userProfile
            return ((p?.name?.[0] || '') + (p?.lastName?.[0] || '')).toUpperCase() || '?'
        },
        fullName() {
            return `${this.userProfile?.name || ''} ${this.userProfile?.lastName || ''}`.trim()
        }
    },
    methods: {
        // silent: recarga sin spinner, para no perder los avisos de las secciones
        async loadProfile({ silent = false } = {}) {
            if (!silent) this.loading = true
            this.loadError = ''
            try {
                const { data: me } = await supabase.auth.getUser()
                const uid = me?.user?.id
                if (!uid) {
                    this.$router.replace({ path: '/login', query: { redirect: '/mi-perfil' } })
                    return
                }

                const [data, isSeller, hasPayment, orders, provinces] = await Promise.all([
                    getUserProfileById(uid),
                    isCurrentUserSeller(),
                    hasPaymentAccount(),
                    listMyOrders(5),
                    listProvinces(),
                ])

                this.userProfile = {
                    name: data?.first_name || '',
                    lastName: data?.last_name || '',
                    email: me.user.email || '',
                    location: data?.location || '',
                    bio: data?.bio || '',
                    avatar_url: data?.avatar_url || '',
                }
                this.isSeller = isSeller
                this.hasPayment = hasPayment
                this.orders = orders
                this.provinces = provinces

                if (this.isSeller) {
                    try { this.myProducts = (await listMyProducts()).slice(0, 4) } catch { this.myProducts = [] }
                    this.plan = await getMySellerPlan()
                } else {
                    this.myProducts = []
                    this.plan = null
                }
            } catch (error) {
                console.error('Error loading profile:', error)
                this.loadError = 'No pudimos cargar tu perfil. Revisá tu conexión e intentá de nuevo.'
            } finally {
                this.loading = false
            }
        }
    },
    mounted() {
        this.loadProfile()
    }
}
</script>

<template>
    <section class="min-h-screen pb-16 relative overflow-hidden bg-surface">
        <OrganicShapes variant="profile" :count="6" />
        <div class="organic-shape-footer organic-shape-footer-1"></div>
        <div class="organic-shape-footer organic-shape-footer-2"></div>

        <div class="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 pt-8 relative z-10">
            <LoadingSpinner v-if="loading" message="Cargando tu perfil..." />

            <div v-else-if="loadError" class="bg-white rounded-xl border border-red-200 p-8 text-center" role="alert">
                <p class="text-red-800 font-semibold mb-4">{{ loadError }}</p>
                <button type="button" @click="loadProfile()" class="px-5 py-2.5 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600">Reintentar</button>
            </div>

            <div v-else-if="userProfile" class="space-y-6">
                <!-- Encabezado -->
                <div class="bg-white rounded-2xl border border-gray-200 overflow-hidden">
                    <div class="h-24 sm:h-28 bg-linear-135 from-primary-100 via-secondary-soft to-accent-100"></div>
                    <div class="px-6 pb-6">
                        <div class="flex flex-col sm:flex-row items-center sm:items-start gap-4 sm:gap-6 -mt-12">
                            <div class="w-24 h-24 sm:w-28 sm:h-28 rounded-full overflow-hidden flex-shrink-0 border-4 border-white bg-primary-50 shadow-sm">
                                <img v-if="userProfile.avatar_url" :src="userProfile.avatar_url" alt="Tu foto de perfil" class="w-full h-full object-cover" @error="userProfile.avatar_url = ''" />
                                <div v-else class="w-full h-full flex items-center justify-center text-3xl font-bold text-primary" aria-hidden="true">
                                    {{ initials }}
                                </div>
                            </div>

                            <div class="flex-1 text-center sm:text-left min-w-0 sm:pt-14">
                                <h1 class="font-heading text-2xl sm:text-3xl font-bold text-gray-800 mb-1 break-words">
                                    {{ userProfile.name }} {{ userProfile.lastName }}
                                </h1>
                                <p class="text-gray-600 m-0 break-all">{{ userProfile.email }}</p>
                                <div class="flex flex-wrap gap-2 justify-center sm:justify-start mt-2">
                                    <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-primary-50 text-primary-800">Comprador</span>
                                    <span v-if="isSeller" class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-secondary-50 text-secondary-800">Vendedor</span>
                                </div>
                            </div>

                            <RouterLink to="/mi-perfil/editar"
                                class="inline-flex items-center gap-2 h-11 px-5 border-2 border-primary text-primary font-semibold rounded-lg hover:bg-primary-50 transition sm:mt-16">
                                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15.232 5.232l3.536 3.536M9 13l6.232-6.232a2.5 2.5 0 113.536 3.536L12.536 16.536 9 17l.464-3.536z" /></svg>
                                Editar perfil
                            </RouterLink>
                        </div>
                    </div>
                </div>

                <!-- Invitación a vender -->
                <div v-if="!isSeller" class="rounded-2xl p-6 sm:p-8 border border-accent-200 flex flex-col sm:flex-row items-center gap-5 text-center sm:text-left bg-accent-50">
                    <div class="flex-1">
                        <h2 class="font-heading text-xl font-bold text-gray-800 mb-1">¿Querés vender en ProviDent?</h2>
                        <p class="text-gray-700 m-0">Activá tu cuenta de vendedor y publicá insumos, prótesis o alquileres. Empezás con el plan Básico (5% de comisión por venta).</p>
                        <RouterLink to="/planes" class="inline-block mt-1 text-sm font-semibold text-accent-800 hover:underline">Ver los planes</RouterLink>
                    </div>
                    <RouterLink to="/seller-setup"
                        class="inline-flex items-center h-12 px-6 bg-accent-700 text-white font-semibold rounded-lg hover:bg-accent-800 transition whitespace-nowrap">
                        Empezar a vender
                    </RouterLink>
                </div>

                <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
                    <!-- Datos personales -->
                    <div class="bg-white rounded-2xl border border-gray-200 p-6">
                        <h2 class="font-heading text-xl font-bold text-gray-800 mb-4">Datos personales</h2>
                        <dl class="space-y-4">
                            <div>
                                <dt class="text-sm text-gray-600">Nombre completo</dt>
                                <dd class="font-semibold text-gray-800 m-0">{{ userProfile.name }} {{ userProfile.lastName }}</dd>
                            </div>
                            <div>
                                <dt class="text-sm text-gray-600">Email</dt>
                                <dd class="font-semibold text-gray-800 m-0 break-all">{{ userProfile.email }}</dd>
                            </div>
                            <div>
                                <dt class="text-sm text-gray-600">Ubicación</dt>
                                <dd class="m-0" :class="userProfile.location ? 'font-semibold text-gray-800' : 'text-gray-600'">
                                    {{ userProfile.location || 'Sin completar' }}
                                    <RouterLink v-if="!userProfile.location" to="/mi-perfil/editar" class="ml-1 text-sm font-semibold text-primary-700 hover:underline">Agregar</RouterLink>
                                </dd>
                            </div>
                            <div>
                                <dt class="text-sm text-gray-600">Sobre vos</dt>
                                <dd class="m-0 whitespace-pre-line" :class="userProfile.bio ? 'text-gray-800' : 'text-gray-600'">{{ userProfile.bio || 'Sin completar' }}<RouterLink v-if="!userProfile.bio" to="/mi-perfil/editar" class="ml-2 text-sm font-semibold text-primary-700 hover:underline">Agregar</RouterLink></dd>
                            </div>
                        </dl>

                        <div class="mt-6 pt-5 border-t border-gray-100">
                            <h3 class="text-base font-semibold text-gray-800 mb-3">Contraseña</h3>
                            <RouterLink to="/mi-perfil/editar#cambiar-contrasena"
                                class="inline-flex items-center h-10 px-4 text-sm font-semibold border-2 border-primary text-primary rounded-lg hover:bg-primary-50 transition">
                                Cambiar contraseña
                            </RouterLink>
                        </div>
                    </div>

                    <ProfileAddresses :provinces="provinces" :default-recipient="fullName" />
                </div>

                <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
                    <ProfileOrders :orders="orders" />
                    <ProfileSellerCard v-if="isSeller" :products="myProducts" :has-payment="hasPayment" :plan="plan" />
                </div>

                <ProfileAccount :is-seller="isSeller" @seller-changed="loadProfile({ silent: true })" />
            </div>
        </div>
    </section>
</template>
