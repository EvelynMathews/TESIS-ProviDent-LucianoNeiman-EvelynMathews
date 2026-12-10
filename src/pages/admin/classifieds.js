/**
 * Anuncios de empleo del panel: buscar, activar o pausar, ver y eliminar.
 */

import { listAllClassifieds, saveClassified, deleteClassified } from '../../services/classifieds'
import { showToast } from '../../services/toast'
import AdminLayout from '../../components/admin/AdminLayout.vue'
import ClassifiedModal from '../../components/ClassifiedModal.vue'
import { formatDate } from '../../services/format'
import adminTable from './admin-table'

export default {
  name: 'AdminClassifieds',
  mixins: [adminTable],
  components: {
    AdminLayout,
    ClassifiedModal
  },
  data() {
    return {
      ads: [],
      searchQuery: '',
      filterStatus: 'all',
      loading: true,
      loadError: '',
      busyId: null,
      adToView: null,
      adToDelete: null
    }
  },
  computed: {
    noResults() {
      return this.filteredAds.length === 0
    },
    deleteLabel() {
      return this.isBusy(this.adToDelete) ? 'Eliminando...' : 'Eliminar'
    },
    stats() {
      return {
        total: this.ads.length,
        active: this.ads.filter(a => a.is_active).length,
        inactive: this.ads.filter(a => !a.is_active).length
      }
    },
    filteredAds() {
      const query = this.searchQuery.trim().toLowerCase()
      return this.ads.filter(ad => {
        const matchesText = !query ||
          ad.title.toLowerCase().includes(query) ||
          ad.company.toLowerCase().includes(query) ||
          ad.location?.toLowerCase().includes(query)
        const matchesStatus = this.filterStatus === 'all' ||
          (this.filterStatus === 'active') === ad.is_active
        return matchesText && matchesStatus
      })
    }
  },
  methods: {
    editPath(ad) {
      return `/admin/classifieds/${ad.id}/edit`
    },
    visibilityLabel(ad) {
      return ad.is_active ? 'Publicado' : 'Oculto'
    },
    toggleLabel(ad) {
      return ad.is_active ? 'Ocultar' : 'Publicar'
    },
    view(ad) {
      this.adToView = ad
    },
    closeView() {
      this.adToView = null
    },
    askDelete(ad) {
      this.adToDelete = ad
    },
    cancelDelete() {
      this.adToDelete = null
    },
    formatDate,
    async loadAds() {
      this.loadError = ''
      try {
        this.ads = await listAllClassifieds()
      } catch (error) {
        console.error('Error al cargar anuncios:', error)
        this.loadError = 'No se pudieron cargar los anuncios. Intentá de nuevo más tarde.'
      } finally {
        this.loading = false
      }
    },
    async toggleActive(ad) {
      this.busyId = ad.id
      try {
        await saveClassified(ad.id, { is_active: !ad.is_active })
        ad.is_active = !ad.is_active
        showToast(`"${ad.title}" ${ad.is_active ? 'ahora se muestra en Clasificados' : 'ya no se muestra en Clasificados'}`)
      } catch (error) {
        showToast(`No se pudo cambiar el estado: ${error.message}`, 'error')
      } finally {
        this.busyId = null
      }
    },
    async deleteAd() {
      const ad = this.adToDelete
      this.busyId = ad.id
      try {
        await deleteClassified(ad.id)
        this.ads = this.ads.filter(a => a.id !== ad.id)
        showToast(`"${ad.title}" se eliminó correctamente`)
      } catch (error) {
        showToast(`No se pudo eliminar: ${error.message}`, 'error')
      } finally {
        this.busyId = null
        this.adToDelete = null
      }
    },
  },
  mounted() {
    this.loadAds()
  }
}
