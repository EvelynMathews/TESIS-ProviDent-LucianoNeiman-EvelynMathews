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
import ProfileBanner from '../components/profile/ProfileBanner.vue'
import { countLabel } from '../services/format'

export default {
    name: 'UserProfile',
    components: { OrganicShapes, SellerRating, ProductCard, LoadingSpinner,
        ProfileBanner
    },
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
        notFound() {
            return Boolean(this.loadError) || !this.user
        },
        errorTitle() {
            return this.loadError ? 'No pudimos cargar este perfil' : 'No encontramos este vendedor'
        },
        errorText() {
            return this.loadError ? 'Revisá tu conexión e intentá de nuevo.' : 'Puede que la cuenta ya no exista o que el enlace sea incorrecto.'
        },
        errorRole() {
            return this.loadError ? 'alert' : null
        },
        avatarAlt() {
            return `Foto de ${this.user?.username}`
        },
        productsLabel() {
            return countLabel(this.products.length, 'publicación activa', 'publicaciones activas')
        },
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
    <section class="page-decorated">
        <OrganicShapes variant="profile" :count="6" />
        <div class="organic-shape-footer organic-shape-footer-1"></div>
        <div class="organic-shape-footer organic-shape-footer-2"></div>

        <div class="page-wide-container pt-6">
            <button type="button" class="link-back" @click="goBack">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7"></path>
                </svg>
                Volver
            </button>

            <LoadingSpinner v-if="loading" message="Cargando perfil..." />

            <div v-else-if="notFound" class="state-empty" :role="errorRole">
                <h1 class="font-heading text-2xl font-bold text-gray-800 mb-2">{{ errorTitle }}</h1>
                <p class="text-gray-600 mb-6">{{ errorText }}</p>
                <div class="flex flex-wrap gap-3 justify-center">
                    <button v-if="loadError" type="button" class="button button-primary" @click="load">Reintentar</button>
                    <RouterLink to="/productos" class="button button-outline">Ver catálogo</RouterLink>
                </div>
            </div>

            <template v-else>
                <ProfileBanner :avatar="user.avatar_url" :avatar-alt="avatarAlt" :initials="initials" class="mb-8">
                    <h1 class="profile-name">{{ user.username }}</h1>
                    <p v-if="user.location" class="text-sm text-gray-600 m-0">{{ user.location }}</p>
                    <SellerRating :seller="stats" class="mt-1 justify-center sm:justify-start" />
                    <template #footer>
                        <p v-if="user.bio" class="mt-5 text-gray-700 max-w-prose whitespace-pre-line">{{ user.bio }}</p>
                    </template>
                </ProfileBanner>

                <div class="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1 mb-6">
                    <h2 class="font-heading text-2xl font-bold text-gray-800 m-0">Publicaciones</h2>
                    <p class="text-sm text-gray-600 m-0">{{ productsLabel }}</p>
                </div>

                <div v-if="products.length" class="product-grid">
                    <ProductCard v-for="product in products" :key="product.id" :product="product" :heading-level="3" />
                </div>

                <div v-else class="state-empty py-12 px-6">
                    <p class="text-lg font-semibold text-gray-800 mb-1">Sin publicaciones por ahora</p>
                    <p class="text-gray-600 m-0">{{ user.username }} todavía no tiene productos activos.</p>
                </div>
            </template>
        </div>
    </section>
</template>
