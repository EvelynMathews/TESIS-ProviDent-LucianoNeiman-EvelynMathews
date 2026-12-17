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
  computed: {
    hasAddresses() {
      return this.addresses.length > 0
    },
    dialogTitle() {
      return this.editingAddress.id ? 'Editar domicilio' : 'Nuevo domicilio'
    }
  },
  methods: {
    addNew() {
      this.openAddressForm()
    },
    addressClass(a) {
      return { 'address-card-primary': a.is_primary }
    },
    askDelete(a) {
      this.addressToDelete = a
    },
    cancelDelete() {
      this.addressToDelete = null
    },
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
  <div class="panel p-6">
    <div class="panel-heading">
      <h2 class="title-section m-0">Domicilios</h2>
      <button v-if="hasAddresses" type="button" class="button button-sm button-outline h-10" @click="addNew">Agregar</button>
    </div>

    <p v-if="addressNotice" class="msg msg-success mb-3" role="status">{{ addressNotice }}</p>
    <p v-if="addressesError" class="msg msg-error mb-3" role="alert">{{ addressesError }}</p>

    <ul v-if="hasAddresses" class="space-y-3">
      <li v-for="a in addresses" :key="a.id" class="address-card" :class="addressClass(a)">
        <div class="min-w-0">
          <p v-if="a.is_primary" class="text-xs font-semibold text-primary-800 mb-1">Principal</p>
          <p class="font-semibold text-gray-800 m-0 break-words">{{ a.street }}</p>
          <p class="text-sm text-gray-600 m-0">{{ addressLine(a) }}</p>
          <p v-if="a.recipient_name" class="text-sm text-gray-600 m-0">Recibe: {{ a.recipient_name }}</p>
        </div>
        <div class="flex flex-wrap gap-x-4 gap-y-1 mt-3 text-sm font-semibold">
          <button type="button" class="text-primary-700 hover:underline" @click="openAddressForm(a)">Editar</button>
          <button v-if="!a.is_primary" type="button" class="text-primary-700 hover:underline" @click="makePrimary(a)">Usar como principal</button>
          <button type="button" class="text-red-700 hover:underline" @click="askDelete(a)">Eliminar</button>
        </div>
      </li>
    </ul>

    <div v-else-if="!addressesError" class="text-center py-6">
      <p class="text-gray-600 mb-4">Todavía no cargaste ningún domicilio. Lo vas a necesitar para recibir tus pedidos.</p>
      <button type="button" class="button button-primary" @click="addNew">Agregar domicilio</button>
    </div>

    <div v-if="showAddressEdit" class="sheet-backdrop z-50 bg-gray-900/50" @click.self="closeAddressForm">
      <div role="dialog" aria-modal="true" aria-labelledby="address-dialog-title" class="sheet-panel sm:max-w-lg max-h-[90dvh] shadow-2xl">
        <h2 id="address-dialog-title" class="text-xl font-bold text-gray-800 mb-4">{{ dialogTitle }}</h2>
        <AddressForm :address="editingAddress" :provinces="provinces" id-prefix="addr" show-primary
          @saved="onAddressSaved" @cancel="closeAddressForm" />
      </div>
    </div>

    <ConfirmModal v-if="addressToDelete"
      title="Eliminar domicilio"
      message="¿Querés eliminar este domicilio? Esta acción no se puede deshacer."
      confirm-text="Eliminar"
      @confirm="removeAddress"
      @cancel="cancelDelete" />
  </div>
</template>
