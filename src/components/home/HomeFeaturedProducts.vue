<script>
import ProductCard from '../ProductCard.vue'
import { onTabReturn } from '../../services/tab-refresh'
import { clearCatalogCache } from '../../services/cache'
import LoadingSpinner from '../LoadingSpinner.vue'
import OrganicShapes from './OrganicShapes.vue'
import { listActiveProducts } from '../../services/products'
import { featuredProducts } from '../../services/catalog-filters'

export default {
  name: 'HomeFeaturedProducts',
  components: { ProductCard, LoadingSpinner, OrganicShapes },
  props: {
    loggedIn: { type: Boolean, default: false }
  },
  data() {
    return {
      products: [],
      loading: false
    }
  },
  computed: {
    noProducts() {
      return this.products.length === 0
    },
    publishLink() {
      return this.loggedIn ? '/seller-setup' : '/register'
    }
  },
  methods: {
    refresh() {
      clearCatalogCache()
      this.load(true)
    },
    async load(silent = false) {
      try {
        this.loading = !silent
        this.products = featuredProducts(await listActiveProducts())
      } catch (error) {
        console.error('Error cargando productos:', error)
      } finally {
        this.loading = false
      }
    }
  },
  mounted() {
    this.load()
    this.stopRefresh = onTabReturn(this.refresh)
  },
  beforeUnmount() {
    this.stopRefresh()
  }
}
</script>

<template>
  <section class="py-12 relative overflow-clip z-10 bg-accent-wash">
    <OrganicShapes variant="products" :count="5" />

    <div class="max-w-7xl mx-auto px-4 relative z-10">
      <div class="flex flex-wrap items-end justify-between gap-4 mb-6">
        <h2 class="font-heading text-2xl font-bold m-0 text-primary">Productos destacados</h2>
        <RouterLink to="/productos" class="link shrink-0 underline-offset-4">Ver todos</RouterLink>
      </div>

      <LoadingSpinner v-if="loading" message="Cargando productos..." />

      <p v-else-if="noProducts" class="text-gray-600 bg-white/70 rounded-xl p-6 text-center">
        Todavía no hay productos publicados. <RouterLink :to="publishLink" class="text-primary-700 font-semibold underline">Publicá el primero</RouterLink>.
      </p>

      <div v-else class="featured-grid rise-row-3">
        <div v-for="product in products" :key="product.id" class="scroll-rise">
          <ProductCard :product="product" :heading-level="3" />
        </div>
      </div>
    </div>
  </section>
</template>
