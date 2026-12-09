<script>
/** Catálogo sin resultados: sin publicaciones o sin coincidencias con la búsqueda y los filtros. */
import CategoryIcon from '../CategoryIcon.vue'

export default {
  name: 'CatalogEmpty',
  components: { CategoryIcon },
  props: {
    // true: hay publicaciones pero ninguna coincide
    filtered: { type: Boolean, default: false },
    canClear: { type: Boolean, default: false }
  },
  emits: ['clear'],
  computed: {
    title() {
      return this.filtered ? 'No encontramos resultados' : 'Todavía no hay publicaciones'
    },
    text() {
      return this.filtered ? 'Probá con otras palabras o quitá los filtros.' : 'Volvé pronto: los vendedores están cargando sus productos.'
    }
  },
  methods: {
    clear() {
      this.$emit('clear')
    }
  }
}
</script>

<template>
  <div class="state-empty bg-white/80 py-14 px-6">
    <div class="catalog-empty-icon">
      <CategoryIcon icon="all" />
    </div>
    <h2 class="text-xl font-semibold text-gray-800 mb-2">{{ title }}</h2>
    <p class="text-gray-600 mb-6">{{ text }}</p>
    <button v-if="canClear" type="button" class="button button-primary px-6" @click="clear">Quitar filtros</button>
  </div>
</template>
