<script>
/** Un artículo en la página del carrito: datos, detalle según el tipo, cantidad y precio. */
import QuantityStepper from '../QuantityStepper.vue'
import UnavailableBadge from '../UnavailableBadge.vue'
import { stockWarning } from '../../services/cart-stock'
import { formatPrice, formatDate, countLabel } from '../../services/format'

const TYPE_LABELS = {
  SUPPLY: 'Insumo',
  PROSTHESIS: 'Prótesis',
  PLASTER_SERVICE: 'Modelado en yeso',
  RENTAL: 'Alquiler',
}

export default {
  name: 'CartItem',
  components: { QuantityStepper, UnavailableBadge },
  props: {
    item: { type: Object, required: true },
    busy: { type: Boolean, default: false }
  },
  emits: ['change', 'remove'],
  computed: {
    detailPath() {
      return `/productos/${this.item.product_id}`
    },
    rowClass() {
      return { 'cart-item-off': this.item.unavailable, 'opacity-60': this.busy }
    },
    unavailableTitle() {
      return this.item.unavailable ? `No disponible: ${this.item.unavailable}` : null
    },
    typeLabel() {
      return TYPE_LABELS[this.item.product_type] || ''
    },
    image() {
      return this.item.image || '/placeholder-product.svg'
    },
    rental() {
      return this.item.product_type === 'RENTAL' ? this.item.rental_details : null
    },
    rentalStart() {
      return `${formatDate(this.rental.start_date)} (${this.rental.start_time})`
    },
    rentalEnd() {
      return `${formatDate(this.rental.end_date)} (${this.rental.end_time})`
    },
    rentalDays() {
      return countLabel(this.rental.total_days, 'día', 'días')
    },
    plasterNote() {
      return this.item.product_type === 'PLASTER_SERVICE' ? this.item.custom_description : ''
    },
    piecesLabel() {
      const config = this.item.product_type === 'PROSTHESIS' ? this.item.config : null
      if (!config) return ''
      const pieces = config.teeth?.length || config.combinations?.length || 0
      return `${countLabel(pieces, 'pieza', 'piezas')} configuradas`
    },
    warning() {
      return stockWarning(this.item)
    },
    canChangeQuantity() {
      return this.item.product_type === 'SUPPLY' && !this.item.unavailable
    },
    quantityLabel() {
      return `Cantidad de ${this.item.name}`
    },
    removeLabel() {
      return `Quitar ${this.item.name} del carrito`
    },
    unitPrice() {
      return this.item.quantity > 1 ? `$${formatPrice(this.item.price)} c/u` : ''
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
  <li class="cart-item" :class="rowClass" :title="unavailableTitle">
    <RouterLink :to="detailPath" class="cart-item-media" tabindex="-1" aria-hidden="true">
      <img :src="image" alt="" class="cart-item-image" />
    </RouterLink>

    <div class="cart-item-info">
      <div class="min-w-0">
        <p v-if="typeLabel" class="cart-item-type">{{ typeLabel }}</p>
        <h2 class="cart-item-name">
          <RouterLink :to="detailPath" class="hover:underline">{{ item.name }}</RouterLink>
        </h2>
        <p class="cart-item-seller">Vendido por {{ item.seller?.username }}</p>
        <UnavailableBadge v-if="item.unavailable" :reason="item.unavailable" />
      </div>
      <button type="button" class="icon-btn icon-btn-danger -mr-2 -mt-1" :disabled="busy" :aria-label="removeLabel" @click="remove">
        <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16"></path>
        </svg>
      </button>
    </div>

    <div class="cart-item-details">
      <div v-if="rental" class="cart-note cart-note-rental">
        <p class="m-0"><span class="font-medium">Del</span> {{ rentalStart }} <span class="font-medium">al</span> {{ rentalEnd }}</p>
        <p class="m-0 text-gray-600">{{ rentalDays }}</p>
      </div>

      <div v-if="plasterNote" class="cart-note cart-note-plaster">
        <p class="text-xs font-semibold mb-0.5">Tu pedido</p>
        <p class="m-0 line-clamp-3">{{ plasterNote }}</p>
      </div>

      <p v-if="piecesLabel" class="cart-note cart-note-prosthesis">{{ piecesLabel }}</p>

      <p v-if="warning" class="cart-item-warning">{{ warning }}</p>

      <div class="cart-item-bottom">
        <QuantityStepper v-if="canChangeQuantity" removable :busy="item.pending"
          :quantity="item.quantity" :max="item.stock" :label="quantityLabel"
          @change="change" @remove="remove" />
        <span v-else></span>

        <div class="cart-item-price">
          <p v-if="unitPrice" class="text-xs text-gray-600 m-0 tabular-nums">{{ unitPrice }}</p>
          <p class="cart-item-total">{{ total }}</p>
        </div>
      </div>
    </div>
  </li>
</template>
