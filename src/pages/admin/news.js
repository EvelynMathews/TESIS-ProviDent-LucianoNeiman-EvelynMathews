/**
 * Listado de noticias del Panel de Administración.
 * Permite buscar, publicar o pasar a borrador y eliminar las notas del Home.
 */

import { listAllNews, updateNews, deleteNews } from '../../services/news'
import { showToast } from '../../services/toast'
import { formatDate } from '../../services/format'
import AdminLayout from '../../components/admin/AdminLayout.vue'
import adminTable from './admin-table'

export default {
    name: 'AdminNews',
    mixins: [adminTable],
    components: {
        AdminLayout
    },
    data() {
        return {
            news: [],
            searchQuery: '',
            filterStatus: 'all',
            loading: true,
            loadError: '',
            busyId: null,
            newsToDelete: null
        }
    },
    computed: {
        noResults() {
            return this.filteredNews.length === 0
        },
        deleteLabel() {
            return this.isBusy(this.newsToDelete) ? 'Eliminando...' : 'Eliminar'
        },
        stats() {
            const active = this.news.filter(n => n.is_published).length
            return { total: this.news.length, active, inactive: this.news.length - active }
        },
        filteredNews() {
            const query = this.searchQuery.trim().toLowerCase()
            return this.news.filter(item => {
                const matchesText = !query ||
                    item.title.toLowerCase().includes(query) ||
                    item.preview?.toLowerCase().includes(query)
                const matchesStatus = this.filterStatus === 'all' ||
                    (this.filterStatus === 'active') === !!item.is_published
                return matchesText && matchesStatus
            })
        }
    },
    methods: {
        thumbnail(item) {
            return item.image || '/placeholder-news.svg'
        },
        publicPath(item) {
            return `/noticias/${item.slug}`
        },
        editPath(item) {
            return `/admin/news/${item.id}/edit`
        },
        publishedLabel(item) {
            return item.is_published ? 'Publicada' : 'Borrador'
        },
        toggleLabel(item) {
            return item.is_published ? 'Ocultar' : 'Publicar'
        },
        askDelete(item) {
            this.newsToDelete = item
        },
        cancelDelete() {
            this.newsToDelete = null
        },
        formatDate,
        async loadNews() {
            this.loadError = ''
            try {
                this.news = await listAllNews()
            } catch (error) {
                console.error('Error al cargar noticias:', error)
                this.loadError = 'No se pudieron cargar las noticias. Intentá de nuevo más tarde.'
            } finally {
                this.loading = false
            }
        },
        async togglePublished(item) {
            this.busyId = item.id
            try {
                const isPublished = !item.is_published
                const publishedAt = item.published_at || new Date().toISOString()
                await updateNews(item.id, { is_published: isPublished, published_at: publishedAt })
                item.is_published = isPublished
                item.published_at = publishedAt
                showToast(`"${item.title}" ${isPublished ? 'se publicó' : 'pasó a borrador'}`)
            } catch (error) {
                showToast(`No se pudo cambiar el estado: ${error.message}`, 'error')
            } finally {
                this.busyId = null
            }
        },
        async removeNews() {
            const item = this.newsToDelete
            this.busyId = item.id
            try {
                await deleteNews(item)
                this.news = this.news.filter(n => n.id !== item.id)
                showToast(`"${item.title}" se eliminó correctamente`)
            } catch (error) {
                showToast(`No se pudo eliminar: ${error.message}`, 'error')
            } finally {
                this.busyId = null
                this.newsToDelete = null
            }
        }
    },
    mounted() {
        this.loadNews()
    }
}
