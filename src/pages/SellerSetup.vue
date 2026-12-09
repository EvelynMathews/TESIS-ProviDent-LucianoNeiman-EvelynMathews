<script>
/**
 * Propósito: Flujo de configuración inicial para un usuario que se convierte en vendedor.
 * Función: Guía al usuario por tres pasos obligatorios: activar el rol de vendedor, cargar sus datos de cobro
 * y crear al menos un método de envío. Después puede publicar.
 * Cómo funciona: `refreshStatus` verifica el rol (`isSeller`), la cuenta de cobro (`hasPayment`) y los datos de
 * cobro (`payoutInfo`). Los datos de cobro se cargan con `PayoutInfoForm`. Los métodos de envío se crean y editan en un modal
 * (`ShippingMethodModal`), se pausan (con aviso si los usan publicaciones) y se eliminan con confirmación.
 */
import { listMyShippingMethods, setShippingMethodActive, deleteShippingMethod } from '../services/shipping'
import { isCurrentUserSeller, grantSellerSelf, hasPaymentAccount, getPayoutInfo, getMySellerPlan, setMySellerPlan } from '../services/sellers'
import { DEFAULT_PLAN, planById, isAvailablePlan } from '../config/plans'
import { subscribeToAuthStateChanges } from '../services/auth'
import ShippingMethodModal from '../components/ShippingMethodModal.vue'
import ShippingIcon from '../components/ShippingIcon.vue'
import SetupProgress from '../components/seller-setup/SetupProgress.vue'
import SetupStep from '../components/seller-setup/SetupStep.vue'
import ShippingMethodItem from '../components/seller-setup/ShippingMethodItem.vue'
import ConfirmModal from '../components/ConfirmModal.vue'
import PayoutInfoForm from '../components/PayoutInfoForm.vue'
import PhonePromptModal from '../components/PhonePromptModal.vue'
import PlanPicker from '../components/PlanPicker.vue'

export default {
  name: 'SellerSetup',
  components: { ShippingMethodModal, ShippingIcon, ConfirmModal, PayoutInfoForm, PhonePromptModal, PlanPicker, SetupProgress, SetupStep, ShippingMethodItem },
  data() {
    return {
      loading: false,
      checking: true,
      isSeller: false,
      hasPayment: false,
      payoutInfo: null,
      editingPayout: false,
      methods: [],
      message: '',
      messageType: 'success',
      busy: false,
      warnDisableId: null,
      warnDisableCount: 0,
      shippingModal: null,
      methodToDelete: null,
      deleting: false,
      userPhone: '',
      askPhone: false,
      selectedPlan: DEFAULT_PLAN,
      currentPlan: null,
    }
  },
  computed: {
    hasShipping() {
      return this.methods.some(m => m.active && m.configured)
    },
    steps() {
      return [
        { n: 1, title: 'Activar cuenta de vendedor', done: this.isSeller },
        { n: 2, title: 'Cargar tus datos de cobro', done: this.hasPayment && !!this.payoutInfo },
        { n: 3, title: 'Crear un método de envío', done: this.hasShipping },
      ]
    },
    currentStep() {
      const next = this.steps.find(s => !s.done)
      return next ? next.n : 4
    },
    ready() {
      return this.isSeller && this.hasPayment
    },
    currentPlanName() {
      return this.currentPlan ? planById(this.currentPlan).name : ''
    },
    showCurrentPlan() {
      return this.isSeller && Boolean(this.currentPlanName)
    },
    payoutDone() {
      return this.hasPayment && Boolean(this.payoutInfo)
    },
    showPayoutSummary() {
      return Boolean(this.payoutInfo) && !this.editingPayout
    },
    payoutAccount() {
      const { cbu_cvu, alias } = this.payoutInfo || {}
      return [cbu_cvu && `CBU/CVU ${this.maskCbu(cbu_cvu)}`, alias && `Alias ${alias}`].filter(Boolean).join(' · ')
    },
    messageClass() {
      return this.messageType === 'error' ? 'msg-error border-red-200' : 'msg-success border-secondary-200'
    },
    activateLabel() {
      return this.busy ? 'Activando…' : 'Activar cuenta de vendedor'
    },
    addMethodLabel() {
      return this.methods.length ? '+ Agregar otro método' : '+ Crear método de envío'
    },
    addMethodClass() {
      return this.methods.length ? 'button-outline' : 'button-primary'
    },
    deleteText() {
      return this.methodToDelete ? this.deleteMessage(this.methodToDelete) : ''
    }
  },
  methods: {
    notify(text, type = 'success') {
      this.message = text
      this.messageType = type
    },
    async refreshStatus() {
      this.checking = true
      try {
        this.isSeller = await isCurrentUserSeller()
        this.hasPayment = await hasPaymentAccount()
        this.payoutInfo = this.isSeller ? await getPayoutInfo() : null
        this.currentPlan = this.isSeller ? await getMySellerPlan() : null
      } finally { this.checking = false }
    },
    async load() {
      try {
        this.loading = true
        this.methods = await listMyShippingMethods()
      } catch {
        this.notify('No pudimos cargar tus métodos de envío.', 'error')
      } finally { this.loading = false }
    },
    async activateSeller() {
      if (!this.userPhone) {
        this.askPhone = true
        return
      }
      this.busy = true
      try {
        await grantSellerSelf()
        await setMySellerPlan(this.selectedPlan)
        await this.refreshStatus()
        window.dispatchEvent(new Event('seller:changed'))
        this.notify('Listo, tu cuenta de vendedor está activa. Ahora cargá tus datos de cobro.')
      } catch {
        this.notify('No pudimos activar tu cuenta de vendedor. Intentá de nuevo.', 'error')
      } finally { this.busy = false }
    },

    onPhoneSaved(phone) {
      this.userPhone = phone
      this.askPhone = false
      this.$nextTick(() => this.activateSeller())
    },
    async onPayoutSaved() {
      const wasReady = this.ready
      this.editingPayout = false
      await this.refreshStatus()
      if (!wasReady) await this.load()
      this.notify(this.hasShipping ? 'Datos de cobro guardados.' : 'Datos de cobro guardados. Último paso: creá un método de envío.')
    },
    isCurrent(step) {
      return this.currentStep === step
    },
    isWarning(m) {
      return this.warnDisableId === m.id
    },
    editPayout() {
      this.editingPayout = true
    },
    cancelPayoutEdit() {
      this.editingPayout = false
    },
    openNewMethod() {
      this.shippingModal = { method: null }
    },
    editMethod(m) {
      this.shippingModal = { method: m }
    },
    closeShippingModal() {
      this.shippingModal = null
    },
    askDelete(m) {
      this.methodToDelete = m
    },
    cancelDelete() {
      this.methodToDelete = null
    },
    cancelPhone() {
      this.askPhone = false
    },
    maskCbu(cbu) {
      return cbu ? '•••• ' + String(cbu).slice(-4) : ''
    },
    async onShippingSaved() {
      const isNew = !this.shippingModal?.method
      await this.load()
      this.shippingModal = null
      this.notify(isNew ? 'Método de envío creado.' : 'Método de envío actualizado.')
    },
    async toggleActive(m) {
      try {
        if (m.active && m.products_count > 0) {
          this.warnDisableId = m.id
          this.warnDisableCount = m.products_count
          return
        }
        await setShippingMethodActive(m.id, !m.active)
        await this.load()
      } catch { this.notify('No pudimos cambiar el estado del método.', 'error') }
    },
    async confirmDisable() {
      if (!this.warnDisableId) return
      try {
        await setShippingMethodActive(this.warnDisableId, false)
        await this.load()
      } catch { this.notify('No pudimos pausar el método.', 'error') }
      this.cancelDisable()
    },
    cancelDisable() {
      this.warnDisableId = null
      this.warnDisableCount = 0
    },
    deleteMessage(m) {
      const base = `¿Eliminar "${m.name}"? Esta acción no se puede deshacer.`
      if (!m.products_count) return base
      const pubs = m.products_count === 1 ? '1 publicación lo usa y va' : `${m.products_count} publicaciones lo usan y van`
      return `${base} ${pubs} a quedar sin este método de envío.`
    },
    async confirmDelete() {
      const m = this.methodToDelete
      this.deleting = true
      try {
        await deleteShippingMethod(m.id)
        this.notify(`"${m.name}" se eliminó.`)
        await this.load()
      } catch {
        this.notify('No pudimos eliminar el método. Intentá de nuevo.', 'error')
      } finally {
        this.deleting = false
        this.methodToDelete = null
      }
    },
  },
  async mounted() {
    const fromQuery = this.$route.query.plan
    if (isAvailablePlan(fromQuery)) this.selectedPlan = fromQuery
    this.unsubscribeAuth = subscribeToAuthStateChanges(user => { this.userPhone = user.phone || '' })
    await this.refreshStatus()
    if (this.isSeller && this.hasPayment) {
      await this.load()
    }
  },
  beforeUnmount() {
    this.unsubscribeAuth?.()
  }
}
</script>

<template>
  <section class="page-narrow">
    <div class="page-narrow-container">
      <h1 class="text-3xl font-bold text-gray-800 mb-1">Configurar ventas</h1>
      <p class="text-gray-600 mb-6">Tres pasos y ya podés publicar. Si no terminás ahora, lo que cargaste queda guardado y podés seguir cuando quieras.</p>

      <p v-if="message" class="msg border px-4 py-3 text-base mb-6" :class="messageClass" role="status">{{ message }}</p>

      <p v-if="checking" class="text-gray-600" role="status">Verificando tu cuenta…</p>

      <template v-else>
        <SetupProgress :steps="steps" :current="currentStep" />

        <SetupStep title="1. Elegí tu plan y activá tu cuenta" :done="isSeller" done-label="Activa" :current="isCurrent(1)">
          <template #description>
            <p class="setup-step-text">Habilita tus herramientas para publicar y gestionar ventas. ProviDent cobra una comisión del 5% por venta.</p>
            <p v-if="showCurrentPlan" class="text-sm text-gray-700 mt-2 mb-0">
              Plan <strong>{{ currentPlanName }}</strong> · <RouterLink to="/planes" class="link">Cambiar plan</RouterLink>
            </p>
          </template>
          <template v-if="!isSeller">
            <PlanPicker v-model="selectedPlan" class="mt-5" />
            <button type="button" class="button button-primary mt-4" :disabled="busy" @click="activateSeller">{{ activateLabel }}</button>
          </template>
        </SetupStep>

        <SetupStep title="2. Tus datos de cobro" :done="payoutDone" :current="isCurrent(2)" :locked="!isSeller">
          <template #description>
            <p class="setup-step-text">Los compradores pagan con Mercado Pago a ProviDent. Cuando el comprador confirma que recibió el producto, te transferimos tu parte (menos una comisión del 5%) a esta cuenta.</p>
          </template>
          <template v-if="isSeller">
            <div v-if="showPayoutSummary" class="payout-summary">
              <div class="text-sm text-gray-700">
                <p class="m-0 font-semibold text-gray-800">{{ payoutInfo.holder_name }}</p>
                <p class="m-0">{{ payoutAccount }}</p>
              </div>
              <button type="button" class="button button-sm button-outline" @click="editPayout">Modificar</button>
            </div>
            <div v-else class="mt-4">
              <PayoutInfoForm id-prefix="setup-payout" :initial="payoutInfo" @saved="onPayoutSaved" @cancel="cancelPayoutEdit" />
            </div>
          </template>
        </SetupStep>

        <SetupStep title="3. Métodos de envío" :done="hasShipping" :current="isCurrent(3)" :locked="!ready" class="mb-6">
          <template #description>
            <p class="setup-step-text mb-4">Definí cuánto cuesta, cuánto tarda y a qué provincias llega cada envío. El comprador lo paga al comprar y te lo transferimos entero.</p>
          </template>

          <p v-if="!ready" class="text-sm text-gray-600 m-0">Completá los pasos anteriores para configurar envíos.</p>

          <template v-else>
            <p v-if="loading" class="text-gray-600" role="status">Cargando métodos…</p>

            <ul v-else-if="methods.length" class="space-y-3 mb-5">
              <ShippingMethodItem v-for="m in methods" :key="m.id" :method="m" :warning="isWarning(m)"
                @edit="editMethod(m)" @toggle="toggleActive(m)" @delete="askDelete(m)"
                @confirm-disable="confirmDisable" @cancel-disable="cancelDisable" />
            </ul>
            <div v-else class="shipping-empty">
              <ShippingIcon icon="package" class="w-6 h-6 text-gray-400" />
              <p class="text-sm m-0">Todavía no creaste métodos de envío.</p>
            </div>

            <button type="button" class="button button-lg" :class="addMethodClass" @click="openNewMethod">{{ addMethodLabel }}</button>
          </template>
        </SetupStep>

        <div class="flex flex-wrap gap-3">
          <RouterLink v-if="ready" to="/publicar" class="button button-lg button-secondary">Publicar ahora</RouterLink>
          <RouterLink v-if="isSeller" to="/mis-productos" class="button button-lg button-neutral">Ver mis publicaciones</RouterLink>
        </div>
      </template>
    </div>

    <ShippingMethodModal v-if="shippingModal" :method="shippingModal.method"
      @saved="onShippingSaved" @close="closeShippingModal" />

    <ConfirmModal v-if="methodToDelete"
      title="Eliminar método de envío"
      :message="deleteText"
      confirm-text="Eliminar"
      :loading="deleting"
      @confirm="confirmDelete"
      @cancel="cancelDelete" />

    <PhonePromptModal v-if="askPhone"
      title="Cargá tu teléfono de contacto"
      message="Los compradores lo van a necesitar para coordinar la entrega cuando paguen. Solo lo ven ellos, y solo para esa compra."
      submit-text="Guardar y activar"
      :initial-phone="userPhone"
      @saved="onPhoneSaved"
      @cancel="cancelPhone" />
  </section>
</template>
