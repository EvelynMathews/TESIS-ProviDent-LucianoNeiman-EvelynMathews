<script>
/**
 * Voto del comprador (1 a 5 estrellas) para un producto que ya recibió.
 */
import StarIcon from './StarIcon.vue'
import { rateOrderItem } from '../services/ratings'
import { clearCatalogCache } from '../services/cache'
import { showToast } from '../services/toast'

export default {
  name: 'OrderItemRating',
  components: { StarIcon },
  props: {
    itemId: { type: String, required: true },
    stars: { type: Number, default: 0 }
  },
  data() {
    return {
      current: this.stars,
      saving: false
    }
  },
  computed: {
    title() {
      return this.current ? 'Tu calificación' : 'Calificá este producto'
    },
    options() {
      return [1, 2, 3, 4, 5].map(n => ({
        n,
        label: n === 1 ? '1 estrella' : `${n} estrellas`,
        pressed: n === this.current,
        color: n <= this.current ? 'text-amber-500' : 'text-gray-300'
      }))
    }
  },
  methods: {
    async rate(n) {
      const previous = this.current
      this.current = n
      this.saving = true
      try {
        await rateOrderItem(this.itemId, n)
        clearCatalogCache()
        showToast('¡Gracias por tu calificación!')
      } catch (error) {
        console.error('Error al calificar:', error)
        this.current = previous
        showToast('No pudimos guardar tu calificación. Intentá de nuevo.', 'error')
      } finally {
        this.saving = false
      }
    }
  }
}
</script>

<template>
  <div class="mt-3 flex flex-wrap items-center gap-2 text-sm text-gray-700" role="group" :aria-label="title">
    <span class="font-semibold">{{ title }}</span>
    <span class="inline-flex">
      <button v-for="option in options" :key="option.n" type="button" :disabled="saving"
        :aria-label="option.label" :aria-pressed="option.pressed" :class="option.color"
        class="w-9 h-9 inline-flex items-center justify-center rounded-lg hover:bg-gray-100" @click="rate(option.n)">
        <StarIcon />
      </button>
    </span>
  </div>
</template>
