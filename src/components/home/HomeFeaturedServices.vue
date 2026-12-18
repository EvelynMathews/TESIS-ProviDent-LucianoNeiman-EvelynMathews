<script>
import ServiceCard from '../ServiceCard.vue'
import { onTabReturn } from '../../services/tab-refresh'
import { clearCatalogCache } from '../../services/cache'
import LoadingSpinner from '../LoadingSpinner.vue'
import { listActiveServices } from '../../services/products'
import { FEATURED_COUNT } from '../../services/catalog-filters'

export default {
  name: 'HomeFeaturedServices',
  components: { ServiceCard, LoadingSpinner },
  data() {
    return {
      services: [],
      loading: false
    }
  },
  computed: {
    noServices() {
      return this.services.length === 0
    },
    servicesLink() {
      return { path: '/productos', query: { tipo: 'servicios' } }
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
        const allServices = await listActiveServices()
        this.services = allServices.slice(0, FEATURED_COUNT)
      } catch (error) {
        console.error('Error cargando servicios:', error)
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
  <section class="py-12 bg-white relative z-10">
    <div class="max-w-7xl mx-auto px-4">
      <div class="flex flex-wrap items-end justify-between gap-4 mb-6">
        <div>
          <h2 class="font-heading text-2xl font-bold mb-1 text-secondary-700">Servicios profesionales</h2>
          <p class="text-gray-600">Prótesis, modelado en yeso y alquiler de equipos</p>
        </div>
        <RouterLink :to="servicesLink" class="shrink-0 font-semibold text-secondary-700 hover:underline underline-offset-4">Ver todos</RouterLink>
      </div>

      <LoadingSpinner v-if="loading" message="Cargando servicios..." />

      <p v-else-if="noServices" class="text-gray-600 bg-gray-50 rounded-xl p-6 text-center">
        Todavía no hay servicios publicados.
      </p>

      <div v-else class="featured-grid rise-row-3">
        <div v-for="service in services" :key="service.id" class="scroll-rise">
          <ServiceCard :service="service" />
        </div>
      </div>
    </div>
  </section>
</template>
