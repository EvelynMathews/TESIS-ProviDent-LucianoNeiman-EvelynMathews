<script>
/** Botones para filtrar el catálogo por tipo de publicación. */
import CategoryIcon from '../CategoryIcon.vue'

export default {
  name: 'CatalogTypeFilters',
  components: { CategoryIcon },
  props: {
    // [{ slug, name, icon, active }]
    filters: { type: Array, required: true }
  },
  emits: ['select'],
  methods: {
    filterClass(filter) {
      return { 'type-filter-active': filter.active }
    },
    select(filter) {
      this.$emit('select', filter.slug)
    }
  }
}
</script>

<template>
  <div class="relative mb-6" role="group" aria-label="Filtrar por tipo">
    <div class="organic-shape-footer filter-shape filter-shape-1" aria-hidden="true"></div>
    <div class="organic-shape-footer filter-shape filter-shape-2" aria-hidden="true"></div>
    <div class="organic-shape-footer filter-shape filter-shape-3" aria-hidden="true"></div>
    <div class="type-filters">
      <button v-for="filter in filters" :key="filter.name" type="button" class="type-filter" :class="filterClass(filter)"
        :aria-pressed="filter.active" @click="select(filter)">
        <span class="type-filter-icon"><CategoryIcon :icon="filter.icon" /></span>
        {{ filter.name }}
      </button>
    </div>
  </div>
</template>
