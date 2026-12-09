<script>
/** Un método de envío en "Configurar ventas": datos, estado y acciones (editar, pausar, eliminar). */
import ShippingIcon from '../ShippingIcon.vue'
import { shippingSummary } from '../../services/shipping'
import { countLabel } from '../../services/format'

export default {
  name: 'ShippingMethodItem',
  components: { ShippingIcon },
  props: {
    method: { type: Object, required: true },
    // Se está por pausar un método que usan publicaciones: se pide confirmar
    warning: { type: Boolean, default: false }
  },
  emits: ['edit', 'toggle', 'delete', 'confirm-disable', 'cancel-disable'],
  computed: {
    iconClass() {
      return this.method.active ? 'shipping-item-icon-on' : 'shipping-item-icon-off'
    },
    statusClass() {
      return this.method.active ? 'status-pill-on' : 'status-pill-off'
    },
    statusLabel() {
      return this.method.active ? 'Activo' : 'Pausado'
    },
    summary() {
      return shippingSummary(this.method)
    },
    summaryClass() {
      return this.method.configured ? 'text-gray-600' : 'text-amber-800 font-semibold'
    },
    usage() {
      const n = this.method.products_count
      return n === 1 ? 'Lo usa 1 publicación' : `Lo usan ${n} publicaciones`
    },
    editLabel() {
      return this.method.configured ? 'Editar' : 'Completar'
    },
    toggleLabel() {
      return this.method.active ? 'Pausar' : 'Activar'
    },
    warningText() {
      return `Lo usan ${countLabel(this.method.products_count, 'publicación', 'publicaciones')}. Si lo pausás, no se podrá elegir para publicar.`
    }
  },
  methods: {
    edit() {
      this.$emit('edit')
    },
    toggle() {
      this.$emit('toggle')
    },
    remove() {
      this.$emit('delete')
    },
    confirmDisable() {
      this.$emit('confirm-disable')
    },
    cancelDisable() {
      this.$emit('cancel-disable')
    }
  }
}
</script>

<template>
  <li class="shipping-item">
    <div class="flex flex-wrap items-start justify-between gap-3">
      <div class="flex items-start gap-3 min-w-0">
        <span class="shipping-item-icon" :class="iconClass">
          <ShippingIcon icon="truck" class="w-5 h-5" />
        </span>
        <div class="min-w-0">
          <div class="flex flex-wrap items-center gap-2 mb-1">
            <span class="font-semibold text-gray-800 break-words">{{ method.name }}</span>
            <span class="status-pill" :class="statusClass">{{ statusLabel }}</span>
          </div>
          <p class="text-sm m-0" :class="summaryClass">{{ summary }}</p>
          <p v-if="method.products_count" class="shipping-item-usage">
            <ShippingIcon icon="package" class="w-3.5 h-3.5" />
            {{ usage }}
          </p>
        </div>
      </div>
      <div class="flex flex-wrap items-center gap-1 text-sm font-semibold">
        <button type="button" class="text-btn text-primary-700 hover:bg-primary-50" @click="edit">{{ editLabel }}</button>
        <button type="button" class="text-btn text-gray-800 hover:bg-gray-100" @click="toggle">{{ toggleLabel }}</button>
        <button type="button" class="text-btn text-red-700 hover:bg-red-50" @click="remove">Eliminar</button>
      </div>
    </div>
    <div v-if="warning" class="shipping-item-warning" role="alert">
      <span>{{ warningText }}</span>
      <div class="flex gap-2">
        <button type="button" class="text-btn font-semibold bg-amber-700 text-white hover:bg-amber-800" @click="confirmDisable">Pausar igual</button>
        <button type="button" class="text-btn font-semibold border border-amber-300 hover:bg-amber-100" @click="cancelDisable">Cancelar</button>
      </div>
    </div>
  </li>
</template>
