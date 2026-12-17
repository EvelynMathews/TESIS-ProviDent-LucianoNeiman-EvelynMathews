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
    noAddresses() {
      return this.addresses.length === 0
    },
    selected: {
      get() { return this.modelValue },
      set(id) { this.$emit('update:modelValue', id) }
    },
    showList() {
      return this.addresses.length > 0 && !this.showForm
    },
    canCancel() {
      return this.addresses.length > 0
    },
    newAddressDefaults() {
      return { is_primary: this.addresses.length === 0 }
    }
  },
  methods: {
    openForm() {
      this.$emit('update:showForm', true)
    },
    closeForm() {
      this.$emit('update:showForm', false)
    },
    saved(id) {
      this.$emit('saved', id)
    },
    addressLine(a) {
      return [a.city, a.province_name, a.postal_code ? `CP ${a.postal_code}` : ''].filter(Boolean).join(' · ')
    }
  }
}
</script>

<template>
  <section class="panel" aria-labelledby="delivery-title">
    <div class="checkout-step-heading">
      <h2 id="delivery-title" class="font-heading text-xl font-bold text-gray-800 m-0">
        <span class="step-badge" aria-hidden="true">1</span>¿Dónde lo recibís?
      </h2>
      <button v-if="showList" type="button" class="button button-sm button-outline h-10 whitespace-nowrap" @click="openForm">Agregar domicilio</button>
    </div>

    <fieldset v-if="showList">
      <legend class="sr-only">Domicilio de entrega</legend>
      <div class="grid gap-3 sm:grid-cols-2">
        <label v-for="a in addresses" :key="a.id" class="address-option">
          <input type="radio" name="shipping-address" :value="a.id" v-model="selected" class="sr-only peer" />
          <span class="address-choice">
            <span class="flex items-start justify-between gap-2">
              <span class="font-semibold text-gray-800 break-words">{{ a.street }}</span>
              <span class="radio-dot" aria-hidden="true"></span>
            </span>
            <span class="block text-sm text-gray-600">{{ addressLine(a) }}</span>
            <span v-if="a.recipient_name" class="block text-sm text-gray-600">Recibe: {{ a.recipient_name }}</span>
            <span v-if="a.is_primary" class="primary-tag">Principal</span>
          </span>
        </label>
      </div>
    </fieldset>

    <div v-if="showForm">
      <p v-if="noAddresses" class="text-gray-600 mb-4">Cargá el domicilio donde querés recibir tu pedido. Queda guardado en tu perfil.</p>
      <AddressForm :address="newAddressDefaults" :provinces="provinces" id-prefix="co"
        submit-text="Usar este domicilio" :can-cancel="canCancel"
        @saved="saved" @cancel="closeForm" />
    </div>

    <p class="checkout-note">
      <svg class="w-5 h-5 flex-shrink-0 text-secondary-700" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.75" d="M13 16V6a1 1 0 00-1-1H4a1 1 0 00-1 1v10h10zm0 0h5l3-4V9a1 1 0 00-1-1h-4v8M6.5 19a1.5 1.5 0 100-3 1.5 1.5 0 000 3zm11 0a1.5 1.5 0 100-3 1.5 1.5 0 000 3z" />
      </svg>
      <span v-if="chargesShipping">El envío de los insumos se calcula según la provincia del domicilio y se paga junto con la compra.</span>
      <span v-else>Estos productos no tienen envío cargado: la entrega se coordina con cada vendedor después del pago.</span>
    </p>
  </section>
</template>
