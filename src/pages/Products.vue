<script>
/**
 * Propósito: Vista principal del catálogo de productos y servicios del marketplace (público).
 * Función: Mostrar todas las publicaciones activas con búsqueda, filtro por tipo y ordenamiento.
 * Cómo funciona: `loadProducts` obtiene la lista activa una sola vez. Búsqueda, tipo y orden se
 * guardan en la URL (`?search=`, `?tipo=`, `?orden=`), así los filtros se pueden compartir, sobreviven
 * a recargar la página y funcionan con el botón "Atrás". `visibleProducts` calcula el resultado.
 */
import { subscribeToAuthStateChanges } from '../services/auth'
import ProductCard from '../components/ProductCard.vue'
import CatalogBackground from '../components/catalog/CatalogBackground.vue'
import CatalogToolbar from '../components/catalog/CatalogToolbar.vue'
import CatalogTypeFilters from '../components/catalog/CatalogTypeFilters.vue'
import CatalogEmpty from '../components/catalog/CatalogEmpty.vue'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import { listActiveProducts } from '../services/products'
import { isCurrentUserSeller } from '../services/sellers'
import { onTabReturn } from '../services/tab-refresh'
import { clearCatalogCache } from '../services/cache'
import { rentalPrice, countLabel } from '../services/format'
import { catalogTypes, SERVICE_TYPES } from '../data/catalog'

const SORT_OPTIONS = [
    { value: 'recent', label: 'Más recientes' },
    { value: 'price-asc', label: 'Menor precio' },
    { value: 'price-desc', label: 'Mayor precio' },
    { value: 'name', label: 'Nombre (A-Z)' },
]

function normalize(text) {
    return String(text || '').toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '')
}

export default {
    name: 'Products',
    components: {
        ProductCard,
        LoadingSpinner,
        CatalogBackground,
        CatalogToolbar,
        CatalogTypeFilters,
        CatalogEmpty
    },
    data() {
        return {
            user: { id: null },
            isSeller: false,
            products: [],
            filters: [
                { slug: '', name: 'Todo', icon: 'all' },
                ...catalogTypes.map(t => ({ slug: t.slug, name: t.name, icon: t.icon, type: t.id })),
            ],
            sortOptions: SORT_OPTIONS,
            searchInput: '',
            loading: false,
            loadError: '',
        }
    },
    computed: {
        hasProducts() {
            return this.products.length > 0
        },
        selectedSlug() {
            return this.$route.query.tipo || ''
        },
        searchQuery() {
            return this.$route.query.search || ''
        },
        sortBy() {
            return SORT_OPTIONS.some(o => o.value === this.$route.query.orden) ? this.$route.query.orden : 'recent'
        },
        selectedTypes() {
            if (this.selectedSlug === 'servicios') return SERVICE_TYPES
            const match = catalogTypes.find(t => t.slug === this.selectedSlug)
            return match ? [match.id] : null
        },
        visibleProducts() {
            const q = normalize(this.searchQuery.trim())
            let list = this.products.filter(p => {
                if (this.selectedTypes && !this.selectedTypes.includes(p.product_type)) return false
                if (!q) return true
                return normalize(p.name).includes(q) || normalize(p.description).includes(q) || normalize(p.seller?.username).includes(q)
            })
            const price = p => Number(p.product_type === 'RENTAL' ? rentalPrice(p).amount : p.price ?? 0)
            switch (this.sortBy) {
                case 'price-asc': list = [...list].sort((a, b) => price(a) - price(b)); break
                case 'price-desc': list = [...list].sort((a, b) => price(b) - price(a)); break
                case 'name': list = [...list].sort((a, b) => a.name.localeCompare(b.name, 'es')); break
                default: list = [...list].sort((a, b) => new Date(b.created_at || 0) - new Date(a.created_at || 0))
            }
            return list
        },
        hasActiveFilters() {
            return !!(this.searchQuery || this.selectedSlug)
        },
        pageTitle() {
            if (this.selectedSlug === 'servicios') return 'Servicios'
            const match = catalogTypes.find(t => t.slug === this.selectedSlug)
            return match ? match.name : 'Catálogo'
        },
        resultLabel() {
            const label = countLabel(this.visibleProducts.length, 'resultado', 'resultados')
            return this.searchQuery ? `${label} para “${this.searchQuery}”` : label
        },
        showPublish() {
            return Boolean(this.user.id) && this.isSeller
        },
        loggedIn() {
            return Boolean(this.user.id)
        },
        filterOptions() {
            return this.filters.map(f => ({ ...f, active: this.isActive(f) }))
        },
        sort: {
            get() {
                return this.sortBy
            },
            set(value) {
                this.updateQuery({ orden: value === 'recent' ? '' : value })
            }
        },
        search: {
            get() {
                return this.searchInput
            },
            set(value) {
                this.searchInput = value
                this.onSearchInput()
            }
        }
    },
    watch: {
        searchQuery: {
            immediate: true,
            handler(value) { this.searchInput = value }
        }
    },
    methods: {
        updateQuery(patch) {
            const query = { ...this.$route.query, ...patch }
            Object.keys(query).forEach(k => { if (query[k] === '' || query[k] == null) delete query[k] })
            this.$router.replace({ query })
        },
        selectType(slug) {
            this.updateQuery({ tipo: slug === this.selectedSlug ? '' : slug })
        },
        submitSearch() {
            this.updateQuery({ search: this.searchInput.trim() })
        },
        reload() {
            this.loadProducts()
        },
        onSearchInput() {
            clearTimeout(this._searchTimer)
            this._searchTimer = setTimeout(() => this.updateQuery({ search: this.searchInput.trim() }), 250)
        },
        clearSearch() {
            this.searchInput = ''
            this.updateQuery({ search: '' })
        },
        clearFilters() {
            this.searchInput = ''
            this.$router.replace({ query: {} })
        },
        isActive(filter) {
            if (!filter.slug) return !this.selectedSlug
            if (this.selectedSlug === 'servicios') return SERVICE_TYPES.includes(filter.type)
            return this.selectedSlug === filter.slug
        },
        refresh() {
            clearCatalogCache()
            this.loadProducts(true)
        },
        async loadProducts(silent = false) {
            this.loading = !silent
            if (!silent) this.loadError = ''
            try {
                this.products = await listActiveProducts()
                this.loadError = ''
            } catch (e) {
                console.error('Failed loading products:', e?.message || e)
                if (!silent) this.loadError = 'No pudimos cargar el catálogo. Revisá tu conexión e intentá de nuevo.'
            } finally {
                this.loading = false
            }
        },
    },
    async mounted() {
        this.unsubscribe = subscribeToAuthStateChanges(async newUserState => {
            const changed = newUserState.id !== this.user.id
            this.user = newUserState
            if (changed) this.isSeller = newUserState.id ? await isCurrentUserSeller() : false
        })
        this.stopRefresh = onTabReturn(this.refresh)
        await this.loadProducts()
    },
    beforeUnmount() {
        clearTimeout(this._searchTimer)
        this.stopRefresh?.()
        if (this.unsubscribe) this.unsubscribe()
    }
}
</script>

<template>
    <section class="page-decorated">
        <CatalogBackground />

        <div class="page-wide-container">
            <div class="page-heading">
                <div>
                    <h1 class="text-3xl font-bold text-gray-800 mb-1">{{ pageTitle }}</h1>
                    <p class="text-gray-600 m-0">Insumos, prótesis, modelado en yeso y alquiler de equipos.</p>
                </div>
                <RouterLink v-if="showPublish" to="/publicar" class="button button-primary px-4">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-width="2.5" d="M12 5v14M5 12h14" /></svg>
                    Publicar
                </RouterLink>
                <RouterLink v-else-if="loggedIn" to="/seller-setup" class="button button-outline px-4">Quiero vender</RouterLink>
            </div>

            <CatalogToolbar v-model:search="search" v-model:sort="sort" :sort-options="sortOptions" @submit="submitSearch" @clear="clearSearch" />

            <CatalogTypeFilters :filters="filterOptions" @select="selectType" />

            <LoadingSpinner v-if="loading" message="Cargando catálogo..." />

            <div v-else-if="loadError" class="state-error" role="alert">
                <p class="text-red-800 font-semibold mb-4">{{ loadError }}</p>
                <button type="button" class="button button-primary" @click="reload">Reintentar</button>
            </div>

            <template v-else>
                <p class="text-sm text-gray-800 mb-4" role="status" aria-live="polite">{{ resultLabel }}</p>

                <div v-if="visibleProducts.length" class="product-grid">
                    <ProductCard v-for="product in visibleProducts" :key="product.id" :product="product" />
                </div>

                <CatalogEmpty v-else :filtered="hasProducts" :can-clear="hasActiveFilters" @clear="clearFilters" />
            </template>
        </div>
    </section>
</template>
