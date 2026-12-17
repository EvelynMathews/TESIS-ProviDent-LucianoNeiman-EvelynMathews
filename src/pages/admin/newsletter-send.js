/**
 * Escribir y enviar el newsletter. Primero se puede mandar una prueba al email del admin;
 * el envío real lo hace la Edge Function `send-newsletter`.
 */

import { listNewsletterSubscribers, sendNewsletter, isValidEmail, normalizeEmail } from '../../services/newsletter'
import { getAuthUser } from '../../services/auth'
import { listPublishedNews } from '../../services/news'
import { showToast } from '../../services/toast'
import AdminLayout from '../../components/admin/AdminLayout.vue'
import ConfirmModal from '../../components/ConfirmModal.vue'

const MAX_SUBJECT = 150
const MAX_MESSAGE = 10000

export default {
  name: 'AdminNewsletterSend',
  components: { AdminLayout, ConfirmModal },
  data() {
    return {
      form: { subject: '', message: '', newsId: '', testTo: '' },
      news: [],
      subscriberCount: 0,
      loading: true,
      loadError: '',
      sending: false,
      confirmOpen: false,
      result: null,
      sendError: '',
      maxSubject: MAX_SUBJECT,
      maxMessage: MAX_MESSAGE
    }
  },
  computed: {
    selectedNews() {
      return this.news.find(n => n.id === this.form.newsId) || null
    },
    canSend() {
      return this.form.subject.trim().length >= 3 && this.form.message.trim().length >= 10 && !this.sending
    },
    canSendTest() {
      return this.canSend && isValidEmail(this.form.testTo)
    },
    canSendAll() {
      return this.canSend && this.subscriberCount > 0
    },
    sendAllLabel() {
      return `Enviar a ${this.subscriberCount} ${this.subscriberCount === 1 ? 'suscriptor' : 'suscriptores'}`
    },
    previewSubject() {
      return this.form.subject.trim() || 'Asunto del newsletter'
    },
    previewParagraphs() {
      const text = this.form.message.trim() || 'Acá va a aparecer tu mensaje.'
      return text.split(/\n\s*\n/)
    },
    confirmMessage() {
      return `Se va a enviar "${this.form.subject.trim()}" a ${this.subscriberCount} personas. Una vez enviado no se puede deshacer.`
    },
    resultText() {
      if (!this.result) return ''
      if (this.result.test) return `Enviamos la prueba a ${this.result.to}. Revisá la bandeja de entrada (y la de spam).`
      const failed = this.result.failed ? ` No se pudo enviar a ${this.result.failed}.` : ''
      return `Newsletter enviado a ${this.result.sent} de ${this.result.recipients} suscriptores.${failed}`
    }
  },
  methods: {
    async loadData() {
      try {
        const [subscribers, news, me] = await Promise.all([listNewsletterSubscribers(), listPublishedNews(), getAuthUser()])
        this.subscriberCount = subscribers.length
        this.news = news
        this.form.testTo = me?.email || ''
      } catch (error) {
        console.error('Error al preparar el newsletter:', error)
        this.loadError = 'No se pudieron cargar los datos. Intentá de nuevo más tarde.'
      } finally {
        this.loading = false
      }
    },
    useNewsTitle() {
      if (this.selectedNews && !this.form.subject.trim()) this.form.subject = this.selectedNews.title
    },
    askSendAll() {
      this.confirmOpen = true
    },
    cancelSend() {
      this.confirmOpen = false
    },
    sendTest() {
      return this.send(true)
    },
    async sendAll() {
      await this.send(false)
      this.confirmOpen = false
    },
    async send(test) {
      this.sending = true
      this.sendError = ''
      this.result = null
      const testTo = normalizeEmail(this.form.testTo)
      try {
        const result = await sendNewsletter({
          subject: this.form.subject.trim(),
          message: this.form.message.trim(),
          newsId: this.form.newsId || null,
          test,
          testTo
        })
        this.result = { ...result, to: testTo }
        showToast(test ? 'Prueba enviada' : 'Newsletter enviado')
      } catch (error) {
        this.sendError = error.message
      } finally {
        this.sending = false
      }
    }
  },
  mounted() {
    this.loadData()
  }
}
