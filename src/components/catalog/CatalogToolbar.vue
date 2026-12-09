<script>
/** Buscador y orden del catálogo. La búsqueda se escribe con v-model:search y el orden con v-model:sort. */
export default {
  name: 'CatalogToolbar',
  props: {
    search: { type: String, default: '' },
    sort: { type: String, required: true },
    // [{ value, label }]
    sortOptions: { type: Array, required: true }
  },
  emits: ['update:search', 'update:sort', 'submit', 'clear'],
  computed: {
    query: {
      get() {
        return this.search
      },
      set(value) {
        this.$emit('update:search', value)
      }
    }
  },
  methods: {
    submit() {
      this.$emit('submit')
    },
    clear() {
      this.$emit('clear')
    },
    changeSort(event) {
      this.$emit('update:sort', event.target.value)
    }
  }
}
</script>

<template>
  <div class="catalog-toolbar">
    <form class="flex-1" role="search" @submit.prevent="submit">
      <label for="catalog-search" class="sr-only">Buscar en el catálogo</label>
      <div class="relative">
        <svg class="catalog-search-icon" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"></path>
        </svg>
        <input id="catalog-search" v-model="query" type="search" enterkeyhint="search" placeholder="Buscar en el catálogo" class="catalog-search-input">
        <button v-if="search" type="button" class="catalog-search-clear" aria-label="Borrar búsqueda" @click="clear">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-width="2" d="M6 6l12 12M18 6L6 18" /></svg>
        </button>
      </div>
    </form>

    <div class="catalog-sort">
      <label for="catalog-sort" class="text-sm font-medium text-gray-800 whitespace-nowrap">Ordenar por</label>
      <select id="catalog-sort" :value="sort" class="catalog-sort-select" @change="changeSort">
        <option v-for="o in sortOptions" :key="o.value" :value="o.value">{{ o.label }}</option>
      </select>
    </div>
  </div>
</template>
