/**
 * Inicio del panel: totales de productos y usuarios y los últimos productos publicados.
 */

import { getDashboardData } from '../../services/admin'
import AdminLayout from '../../components/admin/AdminLayout.vue'
import { formatDate } from '../../services/format'
import adminTable from './admin-table'

export default {
  name: 'AdminDashboard',
  mixins: [adminTable],
  components: {
    AdminLayout
  },
  data() {
    return {
      stats: {
        totalProducts: 0,
        totalUsers: 0,
        activeProducts: 0,
        newsletterSubscribers: 0
      },
      recentProducts: [],
      loading: true,
      errorMessage: ''
    }
  },
  computed: {
    noRecentProducts() {
      return this.recentProducts.length === 0
    }
  },
  methods: {
    stockOf(product) {
      return this.orDash(product.supply_products?.stock_qty)
    },
    activeLabel(product) {
      return product.is_active ? 'Activo' : 'Inactivo'
    },
    formatDateTime(value) {
      return formatDate(value, true)
    },
    async loadDashboardData() {
      try {
        this.loading = true

        this.errorMessage = ''

        const { stats, recentProducts } = await getDashboardData()
        Object.assign(this.stats, stats)
        this.recentProducts = recentProducts

      } catch (error) {
        console.error('Error al cargar datos del dashboard:', error)
        this.errorMessage = 'No se pudieron cargar los datos del panel. Intentá de nuevo más tarde.'
      } finally {
        this.loading = false
      }
    },
    getProductTypeName(type) {
      const types = {
        'SUPPLY': 'Insumo',
        'PROSTHESIS': 'Prótesis',
        'PLASTER_SERVICE': 'Servicio de Yeso',
        'RENTAL': 'Alquiler'
      }
      return types[type] || type
    }
  },
  mounted() {
    this.loadDashboardData()
  }
}
