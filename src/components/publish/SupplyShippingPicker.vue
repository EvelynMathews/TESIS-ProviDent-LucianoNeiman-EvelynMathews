<script>
/**
 * Elegir el método de envío de un insumo al publicarlo, o crear uno nuevo sin salir de Publicar.
 * Emite `configured` con true/false según si el método elegido tiene precio y cobertura.
 */
import { listMyShippingMethods, shippingSummary } from '../../services/shipping'
import ShippingMethodModal from '../ShippingMethodModal.vue'
import ShippingIcon from '../ShippingIcon.vue'

export default {
  name: 'SupplyShippingPicker',
  components: { ShippingMethodModal, ShippingIcon },
  props: {
    form: { type: Object, required: true }
  },
  emits: ['configured'],
  data() {
    return {
      shippingMethods: [],
      shippingModal: null
    }
  },
  computed: {
    selectedMethod() {
      return this.shippingMethods.find(m => m.id === this.form.shippingMethodId) || null
    }
  },
  watch: {
    selectedMethod: {
      immediate: true,
      handler(method) {
        this.$emit('configured', !!method?.configured)
      }
    }
  },
  methods: {
    async loadShippingMethods(selectId = null) {
      try {
        this.shippingMethods = (await listMyShippingMethods()).filter(m => m.active)
        if (selectId) {
          this.form.shippingMethodId = selectId
        } else if (!this.shippingMethods.some(m => m.id === this.form.shippingMethodId)) {
          this.form.shippingMethodId = this.shippingMethods.find(m => m.configured)?.id || null
        }
      } catch {
        this.shippingMethods = []
      }
    },
    optionLabel(method) {
      return `${method.name} — ${shippingSummary(method)}`
    },
    async onShippingSaved(id) {
      await this.loadShippingMethods(id)
      this.shippingModal = null
    }
  },
  mounted() {
    this.loadShippingMethods()
  }
}
</script>

<template>
  <div class="mt-6">
    <label for="supply-shipping" class="flex items-center gap-1.5 text-sm font-semibold text-gray-700 mb-2">
      <ShippingIcon icon="truck" class="w-4 h-4 text-primary" />
      Método de envío para este producto *
    </label>
    <p class="field-hint mt-0 mb-2">El comprador lo paga al comprar, según la provincia de su domicilio. El monto va entero para vos.</p>
    <div class="flex flex-col sm:flex-row gap-3">
      <select v-if="shippingMethods.length" id="supply-shipping" v-model="form.shippingMethodId" class="field-input flex-1">
        <option :value="null" disabled>Elegí cómo lo vas a enviar</option>
        <option v-for="sm in shippingMethods" :key="sm.id" :value="sm.id">{{ optionLabel(sm) }}</option>
      </select>
      <p v-else class="flex-1 flex items-center gap-2 m-0 p-3 rounded-lg bg-amber-50 border border-amber-200 text-amber-900 text-sm">
        <ShippingIcon icon="package" class="w-5 h-5" />
        Todavía no tenés métodos de envío activos. Creá uno para poder publicar.
      </p>
      <button type="button" @click="shippingModal = { method: null }"
        class="h-12 px-5 whitespace-nowrap font-semibold rounded-lg border-2 border-primary text-primary hover:bg-primary-50 transition">
        + Nuevo método
      </button>
    </div>
    <div v-if="selectedMethod && !selectedMethod.configured"
      class="mt-3 p-3 rounded-lg bg-amber-50 border border-amber-200 text-amber-900 text-sm flex flex-wrap items-center justify-between gap-2" role="status">
      <span>Este método todavía no tiene precio ni provincias.</span>
      <button type="button" class="font-semibold underline" @click="shippingModal = { method: selectedMethod }">Completarlo ahora</button>
    </div>
    <p v-else-if="selectedMethod" class="field-hint">
      Podés editar o pausar tus métodos desde <RouterLink to="/seller-setup" class="font-semibold text-primary-700 hover:underline">Configurar ventas</RouterLink>.
    </p>

    <ShippingMethodModal v-if="shippingModal" :method="shippingModal.method"
      @saved="onShippingSaved" @close="shippingModal = null" />
  </div>
</template>
