<script>
/**
 * Propósito: Vista del perfil público de otro usuario (vendedor).
 * Función: Mostrar la información pública de un usuario (nombre, bio, ubicación, avatar) y sus publicaciones activas.
 * Cómo funciona: Carga el perfil por ID de ruta con `getUserProfileById` y filtra el catálogo activo
 * (`listActiveProducts`) por vendedor, reutilizando `ProductCard` para que precios y tipos se vean igual
 * que en el catálogo. Es pública: no hace falta iniciar sesión para ver a un vendedor.
 */
import { getUserProfileById } from '../services/user-profiles'
import { listActiveProducts } from '../services/products'
import { fetchSellerStats, EMPTY_STATS } from '../services/ratings'
import { onTabReturn } from '../services/tab-refresh'
import { clearCatalogCache } from '../services/cache'
import SellerRating from '../components/SellerRating.vue'
import ProductCard from '../components/ProductCard.vue'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import OrganicShapes from '../components/home/OrganicShapes.vue'

export default {
    name: 'UserProfile',
    components: { OrganicShapes, SellerRating, ProductCard, LoadingSpinner },
    data() {
        return {
            user: null,
            stats: EMPTY_STATS,
            products: [],
            loading: true,
            loadError: false,
        }
    },
    computed: {
        initials() {
            const parts = String(this.user?.username || '').trim().split(/\s+/)
            return ((parts[0]?.[0] || '') + (parts[1]?.[0] || '')).toUpperCase() || '?'
        }
    },
    watch: {
        '$route.params.id'(id) {
            if (id) this.load()
        }
    },
    methods: {
        refresh() {
            clearCatalogCache()
            this.load(true)
        },
        async load(silent = false) {
            this.loading = !silent
            if (!silent) this.loadError = false
            try {
                const userId = this.$route.params.id
                const [profile, all, stats] = await Promise.all([
                    /^[0-9a-f-]{36}$/i.test(userId) ? getUserProfileById(userId) : Promise.resolve(null),
                    listActiveProducts(),
                    /^[0-9a-f-]{36}$/i.test(userId) ? fetchSellerStats([userId]) : {},
                ])
                this.stats = stats[userId] || EMPTY_STATS
                this.user = profile
                this.products = profile ? all.filter(p => p.seller?.id === userId) : []
                if (profile) document.title = `${profile.username} · ProviDent`
            } catch (error) {
                console.error('Error loading user profile:', error)
                if (!silent) this.loadError = true
            } finally {
                this.loading = false
            }
        },
        goBack() {
            if (window.history.length > 1) this.$router.back()
            else this.$router.push('/productos')
        }
    },
    mounted() {
        this.load()
        this.stopRefresh = onTabReturn(this.refresh)
    },
    beforeUnmount() {
        this.stopRefresh()
    },
}
</script>

<template>
    <section class="min-h-screen pb-16 relative overflow-hidden bg-surface">
        <OrganicShapes variant="profile" :count="6" />
        <div class="organic-shape-footer organic-shape-footer-1"></div>
        <div class="organic-shape-footer organic-shape-footer-2"></div>

        <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pt-6 relative z-10">
            <button type="button" @click="goBack"
                class="inline-flex items-center gap-1 mb-6 text-sm font-semibold text-primary-700 hover:underline">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"></path>
                </svg>
                Volver
            </button>

            <LoadingSpinner v-if="loading" message="Cargando perfil..." />

            <div v-else-if="loadError || !user" class="bg-white rounded-xl border border-gray-200 p-10 text-center" :role="loadError ? 'alert' : null">
                <h1 class="font-heading text-2xl font-bold text-gray-800 mb-2">{{ loadError ? 'No pudimos cargar este perfil' : 'No encontramos este vendedor' }}</h1>
                <p class="text-gray-600 mb-6">{{ loadError ? 'Revisá tu conexión e intentá de nuevo.' : 'Puede que la cuenta ya no exista o que el enlace sea incorrecto.' }}</p>
                <div class="flex flex-wrap gap-3 justify-center">
                    <button v-if="loadError" type="button" @click="load" class="px-5 py-2.5 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600">Reintentar</button>
                    <RouterLink to="/productos" class="px-5 py-2.5 border-2 border-primary text-primary font-semibold rounded-lg hover:bg-primary-50">Ver catálogo</RouterLink>
                </div>
            </div>

            <template v-else>
                <div class="bg-white rounded-2xl border border-gray-200 overflow-hidden mb-8">
                    <div class="h-24 sm:h-28 bg-linear-135 from-primary-100 via-secondary-soft to-accent-100"></div>
                    <div class="px-6 pb-6">
                        <div class="flex flex-col sm:flex-row items-center sm:items-start gap-4 sm:gap-6 -mt-12">
                            <div class="w-24 h-24 sm:w-28 sm:h-28 rounded-full overflow-hidden flex-shrink-0 border-4 border-white bg-primary-50 shadow-sm">
                                <img v-if="user.avatar_url" :src="user.avatar_url" :alt="`Foto de ${user.username}`" class="w-full h-full object-cover" @error="user.avatar_url = ''" />
                                <div v-else class="w-full h-full flex items-center justify-center text-3xl font-bold text-primary" aria-hidden="true">{{ initials }}</div>
                            </div>
                            <div class="flex-1 text-center sm:text-left min-w-0 sm:pt-14">
                                <h1 class="font-heading text-2xl sm:text-3xl font-bold text-gray-800 mb-1 break-words">{{ user.username }}</h1>
                                <p v-if="user.location" class="text-sm text-gray-600 m-0">{{ user.location }}</p>
                                <SellerRating :seller="stats" class="mt-1 justify-center sm:justify-start" />
                            </div>
                        </div>
                        <p v-if="user.bio" class="mt-5 text-gray-700 max-w-prose whitespace-pre-line">{{ user.bio }}</p>
                    </div>
                </div>

                <div class="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1 mb-6">
                    <h2 class="font-heading text-2xl font-bold text-gray-800 m-0">Publicaciones</h2>
                    <p class="text-sm text-gray-600 m-0">{{ products.length }} {{ products.length === 1 ? 'publicación activa' : 'publicaciones activas' }}</p>
                </div>

                <div v-if="products.length" class="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-3 sm:gap-6">
                    <ProductCard v-for="product in products" :key="product.id" :product="product" :heading-level="3" />
                </div>

                <div v-else class="bg-white rounded-xl border border-gray-200 text-center py-12 px-6">
                    <p class="text-lg font-semibold text-gray-800 mb-1">Sin publicaciones por ahora</p>
                    <p class="text-gray-600 m-0">{{ user.username }} todavía no tiene productos activos.</p>
                </div>
            </template>
        </div>
    </section>
</template>
