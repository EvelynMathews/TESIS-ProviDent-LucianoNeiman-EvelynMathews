<script>
/**
 * Domicilios del usuario en Mi perfil: lista, alta/edición en un modal,
 * elegir el principal y eliminar.
 */
import { listMyAddresses, deleteAddress, setPrimaryAddress } from '../../services/addresses'
import AddressForm from '../AddressForm.vue'
import ConfirmModal from '../ConfirmModal.vue'

const EMPTY_ADDRESS = { id: null, recipient_name: '', street: '', city: '', province_id: '', postal_code: '', is_primary: false }

export default {
  name: 'ProfileAddresses',
  components: { AddressForm, ConfirmModal },
  props: {
    provinces: { type: Array, default: () => [] },
    defaultRecipient: { type: String, default: '' }
  },
  data() {
    return {
      addresses: [],
      addressesError: '',
      addressToDelete: null,
      showAddressEdit: false,
      editingAddress: { ...EMPTY_ADDRESS },
      addressNotice: ''
    }
  },
  methods: {
    async loadAddresses() {
      this.addressesError = ''
      try {
        this.addresses = await listMyAddresses()
      } catch {
        this.addresses = []
        this.addressesError = 'No pudimos cargar tus domicilios.'
      }
    },
    openAddressForm(address = null) {
      this.editingAddress = address
        ? { ...EMPTY_ADDRESS, ...address }
        : { ...EMPTY_ADDRESS, is_primary: this.addresses.length === 0, recipient_name: this.defaultRecipient }
      this.showAddressEdit = true
      this._lastFocus = document.activeElement
    },
    closeAddressForm() {
      this.showAddressEdit = false
      this.$nextTick(() => this._lastFocus?.focus?.())
    },
    async onAddressSaved() {
      const isEdit = !!this.editingAddress.id
      await this.loadAddresses()
      this.addressNotice = isEdit ? 'Domicilio actualizado.' : 'Domicilio agregado.'
      this.closeAddressForm()
    },
    async removeAddress() {
      const address = this.addressToDelete
      this.addressToDelete = null
      try {
        await deleteAddress(address.id)
        await this.loadAddresses()
        this.addressNotice = 'Domicilio eliminado.'
      } catch {
        // Un domicilio usado en un pedido no se puede borrar (restricción de la base)
        this.addressNotice = 'No se puede eliminar un domicilio que ya se usó en un pedido.'
      }
    },
    async makePrimary(address) {
      try {
        await setPrimaryAddress(address.id)
        await this.loadAddresses()
        this.addressNotice = 'Domicilio principal actualizado.'
      } catch {
        this.addressNotice = 'No pudimos cambiar el domicilio principal.'
      }
    },
    addressLine(a) {
      return [a.city, a.province_name].filter(Boolean).join(', ') + (a.postal_code ? ` · CP ${a.postal_code}` : '')
    },
    onKeydown(e) {
      if (e.key === 'Escape' && this.showAddressEdit) this.closeAddressForm()
    }
  },
  mounted() {
    document.addEventListener('keydown', this.onKeydown)
    this.loadAddresses()
  },
  beforeUnmount() {
    document.removeEventListener('keydown', this.onKeydown)
  }
}
</script>

<template>
  <div class="bg-white rounded-2xl border border-gray-200 p-6">
    <div class="flex items-center justify-between gap-3 mb-4">
      <h2 class="font-heading text-xl font-bold text-gray-800 m-0">Domicilios</h2>
      <button v-if="addresses.length" type="button" @click="openAddressForm()"
        class="h-10 px-4 text-sm font-semibold border-2 border-primary text-primary rounded-lg hover:bg-primary-50 transition">
        Agregar
      </button>
    </div>

    <p v-if="addressNotice" class="mb-3 text-sm text-secondary-800 bg-secondary-50 rounded-lg px-3 py-2" role="status">{{ addressNotice }}</p>
    <p v-if="addressesError" class="mb-3 text-sm text-red-800 bg-red-50 rounded-lg px-3 py-2" role="alert">{{ addressesError }}</p>

    <ul v-if="addresses.length" class="space-y-3">
      <li v-for="a in addresses" :key="a.id" class="p-4 rounded-xl border" :class="a.is_primary ? 'border-primary-200 bg-primary-50/50' : 'border-gray-200'">
        <div class="min-w-0">
          <p v-if="a.is_primary" class="text-xs font-semibold text-primary-800 mb-1">Principal</p>
          <p class="font-semibold text-gray-800 m-0 break-words">{{ a.street }}</p>
          <p class="text-sm text-gray-600 m-0">{{ addressLine(a) }}</p>
          <p v-if="a.recipient_name" class="text-sm text-gray-600 m-0">Recibe: {{ a.recipient_name }}</p>
        </div>
        <div class="flex flex-wrap gap-x-4 gap-y-1 mt-3 text-sm font-semibold">
          <button type="button" @click="openAddressForm(a)" class="text-primary-700 hover:underline">Editar</button>
          <button v-if="!a.is_primary" type="button" @click="makePrimary(a)" class="text-primary-700 hover:underline">Usar como principal</button>
          <button type="button" @click="addressToDelete = a" class="text-red-700 hover:underline">Eliminar</button>
        </div>
      </li>
    </ul>

    <div v-else-if="!addressesError" class="text-center py-6">
      <p class="text-gray-600 mb-4">Todavía no cargaste ningún domicilio. Lo vas a necesitar para recibir tus pedidos.</p>
      <button type="button" @click="openAddressForm()"
        class="h-11 px-5 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600 transition">
        Agregar domicilio
      </button>
    </div>

    <div v-if="showAddressEdit" class="fixed inset-0 bg-gray-900/50 flex items-end sm:items-center justify-center z-50 sm:p-4" @click.self="closeAddressForm">
      <div role="dialog" aria-modal="true" aria-labelledby="address-dialog-title"
        class="bg-white rounded-t-2xl sm:rounded-2xl shadow-2xl w-full sm:max-w-lg p-6 max-h-[90dvh] overflow-y-auto">
        <h2 id="address-dialog-title" class="text-xl font-bold text-gray-800 mb-4">{{ editingAddress.id ? 'Editar domicilio' : 'Nuevo domicilio' }}</h2>
        <AddressForm :address="editingAddress" :provinces="provinces" id-prefix="addr" show-primary
          @saved="onAddressSaved" @cancel="closeAddressForm" />
      </div>
    </div>

    <ConfirmModal v-if="addressToDelete"
      title="Eliminar domicilio"
      message="¿Querés eliminar este domicilio? Esta acción no se puede deshacer."
      confirm-text="Eliminar"
      @confirm="removeAddress"
      @cancel="addressToDelete = null" />
  </div>
</template>
