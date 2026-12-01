<script>
/**
 * Estrellas y ventas de un vendedor. Si todavía no tiene votos
 * muestra las estrellas vacías con una aclaración.
 */
import StarIcon from './StarIcon.vue'
import { MIN_RATINGS } from '../services/ratings'

export default {
  name: 'SellerRating',
  components: { StarIcon },
  props: {
    seller: { type: Object, default: null }
  },
  computed: {
    enough() {
      return (this.seller?.rating_count || 0) >= MIN_RATINGS
    },
    stars() {
      const filled = this.enough ? Math.round(this.seller.rating_avg) : 0
      return [1, 2, 3, 4, 5].map(n => ({ n, color: n <= filled ? 'text-amber-500' : 'text-gray-300' }))
    },
    ratingLabel() {
      if (!this.enough) return 'Sin calificaciones aún'
      return `${this.seller.rating_avg.toLocaleString('es-AR')} (${this.seller.rating_count})`
    },
    salesLabel() {
      const n = this.seller?.sales_count ?? null
      if (n === null) return ''
      if (n === 0) return 'Sin ventas aún'
      return n === 1 ? '1 venta' : `${n} ventas`
    }
  }
}
</script>

<template>
  <div class="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-xs text-gray-600">
    <span class="inline-flex" aria-hidden="true">
      <StarIcon v-for="star in stars" :key="star.n" :class="star.color" />
    </span>
    <span>{{ ratingLabel }}</span>
    <span v-if="salesLabel">{{ salesLabel }}</span>
  </div>
</template>
