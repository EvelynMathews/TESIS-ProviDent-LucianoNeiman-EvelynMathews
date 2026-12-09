<script>
/** Un artículo en el mini carrito del navbar. */
import QuantityStepper from '../QuantityStepper.vue'
import UnavailableBadge from '../UnavailableBadge.vue'
import { stockWarning } from '../../services/cart-stock'
import { formatPrice } from '../../services/format'

export default {
  name: 'MiniCartItem',
  components: { QuantityStepper, UnavailableBadge },
  props: {
    item: { type: Object, required: true },
    busy: { type: Boolean, default: false }
  },
  emits: ['change', 'remove'],
  computed: {
    rowClass() {
      return { 'mini-cart-item-off': this.item.unavailable }
    },
    unavailableTitle() {
      return this.item.unavailable ? `No disponible: ${this.item.unavailable}` : null
    },
    image() {
      return this.item.image || '/placeholder-product.svg'
    },
    rentalRange() {
      const r = this.item.product_type === 'RENTAL' ? this.item.rental_details : null
      return r ? `${r.start_date} al ${r.end_date}` : ''
    },
    warning() {
      return stockWarning(this.item)
    },
    canChangeQuantity() {
      return this.item.product_type === 'SUPPLY' && !this.item.unavailable
    },
    showQuantity() {
      return !this.canChangeQuantity && !this.item.unavailable
    },
    quantityLabel() {
      return `Cantidad de ${this.item.name}`
    },
    removeLabel() {
      return `Quitar ${this.item.name} del carrito`
    },
    total() {
      return `$${formatPrice(this.item.price * this.item.quantity)}`
    }
  },
  methods: {
    change(delta) {
      this.$emit('change', delta)
    },
    remove() {
      this.$emit('remove')
    }
  }
}
</script>

<template>
  <li class="mini-cart-item" :class="rowClass" :title="unavailableTitle">
    <img :src="image" alt="" class="mini-cart-image" />
    <div class="flex-1 min-w-0">
      <p class="font-semibold text-sm text-gray-800 truncate">{{ item.name }}</p>
      <p class="text-xs text-gray-600 truncate">{{ item.seller?.username }}</p>
      <UnavailableBadge v-if="item.unavailable" :reason="item.unavailable" />
      <p v-if="rentalRange" class="text-xs text-primary-700 mt-0.5">{{ rentalRange }}</p>
      <p v-if="warning" class="text-xs font-semibold text-amber-800 mt-1 mb-0">{{ warning }}</p>
      <div class="mini-cart-item-row">
        <QuantityStepper v-if="canChangeQuantity" size="sm" removable :busy="item.pending"
          :quantity="item.quantity" :max="item.stock" :label="quantityLabel"
          @change="change" @remove="remove" />
        <span v-else-if="showQuantity" class="text-xs text-gray-600">Cant.: {{ item.quantity }}</span>
        <span v-else></span>
        <span class="mini-cart-total">{{ total }}</span>
      </div>
    </div>
    <button type="button" class="icon-btn icon-btn-sm icon-btn-danger self-start -mr-1" :disabled="busy" :aria-label="removeLabel" @click="remove">
      <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12"></path>
      </svg>
    </button>
  </li>
</template>
