<script>
/**
 * Tarjeta de servicio (prótesis, modelado en yeso, alquiler) para la home.
 * Toda la tarjeta lleva al detalle, donde se configura el pedido.
 */
import { formatPrice, rentalPrice } from '../services/format'
import ProductRating from './ProductRating.vue'

export default {
  name: 'ServiceCard',
  components: { ProductRating },
  props: {
    service: { type: Object, required: true }
  },
  data() {
    return { imageFailed: false }
  },
  computed: {
    detailPath() {
      return `/productos/${this.service.id}`
    },
    sellerPath() {
      return `/usuario/${this.service.seller?.id}`
    },
    rental() {
      return rentalPrice(this.service)
    },
    imageSrc() {
      return (!this.imageFailed && this.service.image) || '/placeholder-product.svg'
    },
    isRental() {
      return this.service.product_type === 'RENTAL' || this.service.service_type === 'equipment_rental'
    },
    isOutOfStock() {
      return this.isRental && this.service.stock !== null && this.service.stock <= 0
    },
    isProsthesis() {
      return this.service.product_type === 'PROSTHESIS' || this.service.service_type === 'prosthesis'
    },
    minPrice() {
      if (!this.service.pricing_matrix) return this.service.price || 0
      let min = Infinity
      Object.values(this.service.pricing_matrix).forEach(workType => {
        Object.values(workType || {}).forEach(price => {
          if (price !== null && price > 0 && price < min) min = price
        })
      })
      return min === Infinity ? 0 : min
    },
    rentalAmount() {
      return `$${formatPrice(this.rental.amount)}`
    },
    rentalOptions() {
      const { price_day, price_week, price_month } = this.service
      if (!price_day || !(price_week || price_month)) return ''
      return [
        price_week && `$${formatPrice(price_week)}/sem`,
        price_month && `$${formatPrice(price_month)}/mes`
      ].filter(Boolean).join(' · ')
    },
    fromPrice() {
      return `$${formatPrice(this.minPrice)}`
    },
    price() {
      return `$${formatPrice(this.service.price)}`
    },
    unitLabel() {
      return this.service.unit || 'Precio base'
    },
    actionLabel() {
      if (this.isOutOfStock) return 'Ver detalle'
      return this.isRental ? 'Elegir fechas' : 'Configurar'
    },
    badgeColor() {
      const category = (this.service.category || '').toLowerCase()
      if (category.includes('prótesis') || category.includes('protesis')) return 'bg-accent-700'
      if (category.includes('modelado') || category.includes('vaciado')) return 'bg-secondary-700'
      if (category.includes('alquiler')) return 'bg-primary-700'
      return 'bg-primary-600'
    },
    badgeClass() {
      return [this.badgeColor, this.isOutOfStock ? 'top-10' : 'top-2']
    }
  },
  methods: {
    onImageError() {
      this.imageFailed = true
    }
  }
}
</script>

<template>
  <article class="listing-card">
    <div class="listing-card-media">
      <img :src="imageSrc" :alt="service.name" loading="lazy" decoding="async" class="listing-card-image" @error="onImageError" />
      <span v-if="isOutOfStock" class="listing-badge listing-badge-stock">Sin stock</span>
      <span v-if="service.category" class="listing-badge right-2 text-white" :class="badgeClass">{{ service.category }}</span>
    </div>

    <div class="listing-card-body">
      <h3 class="listing-card-title">
        <RouterLink :to="detailPath" class="card-link">{{ service.name }}</RouterLink>
      </h3>

      <ProductRating :rating="service.rating" class="mb-2" />

      <p v-if="service.material" class="text-xs text-gray-600 mb-1">
        <span class="font-semibold">Material:</span> {{ service.material }}
      </p>

      <p v-if="service.delivery_time" class="flex items-center gap-1 text-xs text-secondary-800 font-medium mb-2">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 8v4l3 3m6-3a9 9 0 11-18 0 9 9 0 0118 0z"></path>
        </svg>
        Entrega en {{ service.delivery_time }}
      </p>

      <div class="mt-1 mb-3">
        <template v-if="isRental">
          <p class="listing-price">{{ rentalAmount }}<span class="listing-price-unit"> /{{ rental.unit }}</span></p>
          <p v-if="rentalOptions" class="listing-price-note">{{ rentalOptions }}</p>
        </template>
        <template v-else-if="isProsthesis">
          <p class="listing-price"><span class="listing-price-unit">Desde </span>{{ fromPrice }}</p>
          <p class="listing-price-note">Según trabajo y pieza</p>
        </template>
        <template v-else-if="service.price">
          <p class="listing-price">{{ price }}</p>
          <p class="listing-price-note">{{ unitLabel }}</p>
        </template>
      </div>

      <div class="mt-auto space-y-3">
        <RouterLink :to="detailPath" tabindex="-1" aria-hidden="true" class="listing-cta listing-cta-outline">{{ actionLabel }}</RouterLink>
        <p class="text-xs text-gray-600 truncate">
          Por
          <RouterLink v-if="service.seller?.id" :to="sellerPath" class="relative z-10 hover:text-primary-700 hover:underline">{{ service.seller.username }}</RouterLink>
          <span v-else>{{ service.seller?.username }}</span>
        </p>
      </div>
    </div>
  </article>
</template>
