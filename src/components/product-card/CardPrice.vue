<script>
/** Precio de la tarjeta del catálogo según el tipo de publicación. */
import { formatPrice, rentalPrice } from '../../services/format'

export default {
  name: 'CardPrice',
  props: {
    product: { type: Object, required: true }
  },
  computed: {
    isRental() {
      return this.product.product_type === 'RENTAL'
    },
    isProsthesis() {
      return this.product.product_type === 'PROSTHESIS'
    },
    rental() {
      return rentalPrice(this.product)
    },
    rentalAmount() {
      return `$${formatPrice(this.rental.amount)}`
    },
    rentalOptions() {
      const { price_day, price_week, price_month } = this.product
      if (!price_day || !(price_week || price_month)) return ''
      return [
        price_week && `$${formatPrice(price_week)}/sem`,
        price_month && `$${formatPrice(price_month)}/mes`
      ].filter(Boolean).join(' · ')
    },
    price() {
      return `$${formatPrice(this.product.price)}`
    },
    unitLabel() {
      return this.product.product_type === 'PLASTER_SERVICE' ? 'Precio base' : `por ${this.product.unit || 'unidad'}`
    },
    fewLeft() {
      const { product_type, stock } = this.product
      return product_type === 'SUPPLY' && stock > 0 && stock <= 5
    }
  }
}
</script>

<template>
  <div>
    <template v-if="isRental">
      <p class="listing-price">{{ rentalAmount }}<span class="listing-price-unit"> /{{ rental.unit }}</span></p>
      <p v-if="rentalOptions" class="listing-price-note">{{ rentalOptions }}</p>
    </template>
    <template v-else-if="isProsthesis">
      <p class="listing-price text-sm sm:text-lg">Precio según trabajo</p>
      <p class="listing-price-note">Elegí tipo de trabajo y piezas</p>
    </template>
    <template v-else>
      <p class="listing-price">{{ price }}</p>
      <p class="listing-price-note">
        {{ unitLabel }}
        <template v-if="fewLeft">
          · <span class="text-amber-800 font-medium">Quedan {{ product.stock }}</span>
        </template>
      </p>
    </template>
  </div>
</template>
