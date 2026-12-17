/**
 * Suscriptores del newsletter: buscar, copiar los emails, dar de baja y ver los envíos anteriores.
 */

import { listNewsletterSubscribers, deleteNewsletterSubscriber, listNewsletterCampaigns } from '../../services/newsletter'
import { showToast } from '../../services/toast'
import AdminLayout from '../../components/admin/AdminLayout.vue'
import { formatDate } from '../../services/format'
import adminTable from './admin-table'

const RECENT_DAYS = 30
const DAY_MS = 24 * 60 * 60 * 1000

export default {
  name: 'AdminNewsletter',
  mixins: [adminTable],
  components: {
    AdminLayout
  },
  data() {
    return {
      subscribers: [],
      campaigns: [],
      searchQuery: '',
      loading: true,
      loadError: '',
      busyId: null,
      subscriberToDelete: null
    }
  },
  computed: {
    showCampaigns() {
      return !this.loading && !this.loadError
    },
    noResults() {
      return this.filteredSubscribers.length === 0
    },
    deleteLabel() {
      return this.isBusy(this.subscriberToDelete) ? 'Eliminando...' : 'Dar de baja'
    },
    stats() {
      const since = Date.now() - RECENT_DAYS * DAY_MS
      return {
        total: this.subscribers.length,
        recent: this.subscribers.filter(s => new Date(s.created_at).getTime() >= since).length
      }
    },
    filteredSubscribers() {
      const query = this.searchQuery.trim().toLowerCase()
      return this.subscribers.filter(s => !query || s.email.includes(query))
    },
    copyDisabled() {
      return this.noResults
    },
    hasCampaigns() {
      return this.campaigns.length > 0
    }
  },
  methods: {
    formatDate,
    sentAt(campaign) {
      return formatDate(campaign.sent_at, true)
    },
    deliveredLabel(campaign) {
      return `${campaign.sent_count} de ${campaign.recipients_count}`
    },
    newsTitle(campaign) {
      return this.orDash(campaign.news?.title)
    },
    async loadSubscribers() {
      this.loadError = ''
      try {
        const [subscribers, campaigns] = await Promise.all([listNewsletterSubscribers(), listNewsletterCampaigns()])
        this.subscribers = subscribers
        this.campaigns = campaigns
      } catch (error) {
        console.error('Error al cargar suscriptores:', error)
        this.loadError = 'No se pudieron cargar los suscriptores. Intentá de nuevo más tarde.'
      } finally {
        this.loading = false
      }
    },
    async copyEmails() {
      const emails = this.filteredSubscribers.map(s => s.email).join(', ')
      try {
        await navigator.clipboard.writeText(emails)
        showToast(`Se copiaron ${this.filteredSubscribers.length} emails`)
      } catch (error) {
        showToast('No se pudieron copiar los emails', 'error')
      }
    },
    askDelete(subscriber) {
      this.subscriberToDelete = subscriber
    },
    cancelDelete() {
      this.subscriberToDelete = null
    },
    async deleteSubscriber() {
      const subscriber = this.subscriberToDelete
      this.busyId = subscriber.id
      try {
        await deleteNewsletterSubscriber(subscriber.id)
        this.subscribers = this.subscribers.filter(s => s.id !== subscriber.id)
        showToast(`${subscriber.email} se dio de baja`)
      } catch (error) {
        showToast(`No se pudo dar de baja: ${error.message}`, 'error')
      } finally {
        this.busyId = null
        this.subscriberToDelete = null
      }
    }
  },
  mounted() {
    this.loadSubscribers()
  }
}
