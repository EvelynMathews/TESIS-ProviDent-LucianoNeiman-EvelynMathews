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
import ProfileBanner from '../components/profile/ProfileBanner.vue'
import ProfilePersonal from '../components/profile/ProfilePersonal.vue'
import SellInvite from '../components/profile/SellInvite.vue'

export default {
    name: 'MyProfile',
    components: {
        OrganicShapes,
        LoadingSpinner,
        ProfileAddresses,
        ProfileOrders,
        ProfileSellerCard,
        ProfileAccount,
        ProfileBanner,
        ProfilePersonal,
        SellInvite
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
        reload() {
            this.loadProfile()
        },
        reloadSilently() {
            this.loadProfile({ silent: true })
        },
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
    <section class="page-decorated">
        <OrganicShapes variant="profile" :count="6" />
        <div class="organic-shape-footer organic-shape-footer-1"></div>
        <div class="organic-shape-footer organic-shape-footer-2"></div>

        <div class="page-wide-container max-w-6xl">
            <LoadingSpinner v-if="loading" message="Cargando tu perfil..." />

            <div v-else-if="loadError" class="state-error" role="alert">
                <p class="text-red-800 font-semibold mb-4">{{ loadError }}</p>
                <button type="button" class="button button-primary" @click="reload">Reintentar</button>
            </div>

            <div v-else-if="userProfile" class="space-y-6">
                <ProfileBanner :avatar="userProfile.avatar_url" avatar-alt="Tu foto de perfil" :initials="initials">
                    <h1 class="profile-name">{{ fullName }}</h1>
                    <p class="text-gray-600 m-0 break-all">{{ userProfile.email }}</p>
                    <div class="profile-roles">
                        <span class="role-pill bg-primary-50 text-primary-800">Comprador</span>
                        <span v-if="isSeller" class="role-pill bg-secondary-50 text-secondary-800">Vendedor</span>
                    </div>
                    <template #actions>
                        <RouterLink to="/mi-perfil/editar" class="button button-outline sm:mt-16">
                            <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15.232 5.232l3.536 3.536M9 13l6.232-6.232a2.5 2.5 0 113.536 3.536L12.536 16.536 9 17l.464-3.536z" /></svg>
                            Editar perfil
                        </RouterLink>
                    </template>
                </ProfileBanner>

                <SellInvite v-if="!isSeller" />

                <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
                    <ProfilePersonal :profile="userProfile" />
                    <ProfileAddresses :provinces="provinces" :default-recipient="fullName" />
                </div>

                <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
                    <ProfileOrders :orders="orders" />
                    <ProfileSellerCard v-if="isSeller" :products="myProducts" :has-payment="hasPayment" :plan="plan" />
                </div>

                <ProfileAccount :is-seller="isSeller" @seller-changed="reloadSilently" />
            </div>
        </div>
    </section>
</template>
