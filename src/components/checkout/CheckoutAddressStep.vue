<script>
/**
 * Paso 1 del checkout: elegir dónde se recibe el pedido o cargar un domicilio nuevo.
 * `v-model` es el domicilio elegido y `v-model:show-form` si el formulario está abierto.
 */
import AddressForm from '../AddressForm.vue'

export default {
  name: 'CheckoutAddressStep',
  components: { AddressForm },
  props: {
    modelValue: { type: String, default: null },
    showForm: { type: Boolean, default: false },
    addresses: { type: Array, default: () => [] },
    provinces: { type: Array, default: () => [] },
    chargesShipping: { type: Boolean, default: true }
  },
  emits: ['update:modelValue', 'update:showForm', 'saved'],
  computed: {
    selected: {
      get() { return this.modelValue },
      set(id) { this.$emit('update:modelValue', id) }
    },
    newAddressDefaults() {
      return { is_primary: this.addresses.length === 0 }
    }
  },
  methods: {
    addressLine(a) {
      return [a.city, a.province_name, a.postal_code ? `CP ${a.postal_code}` : ''].filter(Boolean).join(' · ')
    }
  }
}
</script>

<template>
  <section class="bg-white rounded-2xl border border-gray-200 p-5 sm:p-6" aria-labelledby="delivery-title">
    <div class="flex flex-wrap items-center justify-between gap-x-3 gap-y-2 mb-4">
      <h2 id="delivery-title" class="font-heading text-xl font-bold text-gray-800 m-0">
        <span class="step-badge" aria-hidden="true">1</span>¿Dónde lo recibís?
      </h2>
      <button v-if="addresses.length && !showForm" type="button" @click="$emit('update:showForm', true)"
        class="h-10 px-4 text-sm font-semibold border-2 border-primary text-primary rounded-lg hover:bg-primary-50 transition whitespace-nowrap">
        Agregar domicilio
      </button>
    </div>

    <fieldset v-if="addresses.length && !showForm">
      <legend class="sr-only">Domicilio de entrega</legend>
      <div class="grid gap-3 sm:grid-cols-2">
        <label v-for="a in addresses" :key="a.id" class="address-option">
          <input type="radio" name="shipping-address" :value="a.id" v-model="selected" class="sr-only peer" />
          <span class="address-card">
            <span class="flex items-start justify-between gap-2">
              <span class="font-semibold text-gray-800 break-words">{{ a.street }}</span>
              <span class="radio-dot" aria-hidden="true"></span>
            </span>
            <span class="block text-sm text-gray-600">{{ addressLine(a) }}</span>
            <span v-if="a.recipient_name" class="block text-sm text-gray-600">Recibe: {{ a.recipient_name }}</span>
            <span v-if="a.is_primary" class="mt-2 inline-block text-xs font-semibold text-primary-800 bg-primary-50 rounded px-2 py-0.5">Principal</span>
          </span>
        </label>
      </div>
    </fieldset>

    <div v-if="showForm">
      <p v-if="!addresses.length" class="text-gray-600 mb-4">Cargá el domicilio donde querés recibir tu pedido. Queda guardado en tu perfil.</p>
      <AddressForm :address="newAddressDefaults" :provinces="provinces" id-prefix="co"
        submit-text="Usar este domicilio" :can-cancel="addresses.length > 0"
        @saved="$emit('saved', $event)" @cancel="$emit('update:showForm', false)" />
    </div>

    <p class="mt-4 mb-0 flex items-start gap-2 text-sm text-gray-700 bg-secondary-50 rounded-lg px-3 py-2.5">
      <svg class="w-5 h-5 flex-shrink-0 text-secondary-700" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.75" d="M13 16V6a1 1 0 00-1-1H4a1 1 0 00-1 1v10h10zm0 0h5l3-4V9a1 1 0 00-1-1h-4v8M6.5 19a1.5 1.5 0 100-3 1.5 1.5 0 000 3zm11 0a1.5 1.5 0 100-3 1.5 1.5 0 000 3z" />
      </svg>
      <span v-if="chargesShipping">El envío de los insumos se calcula según la provincia del domicilio y se paga junto con la compra.</span>
      <span v-else>Estos productos no tienen envío cargado: la entrega se coordina con cada vendedor después del pago.</span>
    </p>
  </section>
</template>

<style scoped>
.address-option {
  display: block;
  cursor: pointer;
}

.address-card {
  display: block;
  height: 100%;
  padding: 1rem;
  border: 2px solid #E5E7EB;
  border-radius: 0.75rem;
  transition: border-color 0.15s, background-color 0.15s;
}

.address-option:hover .address-card {
  border-color: #8FBBE3;
}

.peer:checked + .address-card {
  border-color: #2A6FAF;
  background-color: #F4F8FC;
}

.peer:focus-visible + .address-card {
  outline: 2px solid #2A6FAF;
  outline-offset: 2px;
}

.radio-dot {
  flex-shrink: 0;
  width: 1.25rem;
  height: 1.25rem;
  border-radius: 9999px;
  border: 2px solid #9CA3AF;
  background: #fff;
}

.peer:checked + .address-card .radio-dot {
  border: 6px solid #2A6FAF;
}
</style>
