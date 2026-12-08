<script>
/** Estrellas promedio de un producto, según lo que votaron quienes lo compraron. */
import StarIcon from './StarIcon.vue'
import { MIN_RATINGS } from '../services/ratings'

export default {
  name: 'ProductRating',
  components: { StarIcon },
  props: {
    rating: { type: Object, default: null }
  },
  computed: {
    enough() {
      return (this.rating?.rating_count || 0) >= MIN_RATINGS
    },
    stars() {
      const filled = this.enough ? Math.round(this.rating.rating_avg) : 0
      return [1, 2, 3, 4, 5].map(n => ({ n, color: n <= filled ? 'text-amber-500' : 'text-gray-300' }))
    },
    label() {
      if (!this.enough) return 'Sin calificaciones aún'
      const count = this.rating.rating_count
      return `${this.rating.rating_avg.toLocaleString('es-AR')} (${count} ${count === 1 ? 'opinión' : 'opiniones'})`
    },
    srLabel() {
      return this.enough ? `Calificación ${this.rating.rating_avg} de 5` : 'Producto sin calificaciones aún'
    }
  }
}
</script>

<template>
  <div class="flex flex-wrap items-center gap-x-2 gap-y-0.5 text-xs text-gray-600">
    <span class="inline-flex" role="img" :aria-label="srLabel">
      <StarIcon v-for="star in stars" :key="star.n" :class="star.color" />
    </span>
    <span aria-hidden="true">{{ label }}</span>
  </div>
</template>
