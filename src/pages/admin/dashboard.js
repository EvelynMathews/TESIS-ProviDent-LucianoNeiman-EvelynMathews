/**
 * Lógica de la vista principal del Panel de Administración (Dashboard).
 * Propósito: Obtener y mostrar un resumen de las métricas clave de la plataforma
 * y una lista de los productos más recientes.
 * Funcionamiento: El método `loadDashboardData` realiza varias consultas asíncronas
 * a la base de datos (Supabase) en paralelo (`Promise.all`) para obtener:
 * 1. Conteo total de productos.
 * 2. Conteo total de usuarios.
 * 3. Conteo de productos activos.
 * 4. Los 5 productos más recientes.
 * Las funciones `formatDate` y `getProductTypeName` ayudan a presentar los datos de forma legible.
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
                activeProducts: 0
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
