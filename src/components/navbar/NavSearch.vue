<script>
/** Buscador del catálogo en el navbar (escritorio) y en el menú del celular. Funciona con v-model. */
export default {
  name: 'NavSearch',
  props: {
    modelValue: { type: String, default: '' },
    inputId: { type: String, required: true },
    large: { type: Boolean, default: false }
  },
  emits: ['update:modelValue', 'search'],
  computed: {
    inputClass() {
      return this.large ? 'nav-search-input-lg' : ''
    }
  },
  methods: {
    update(event) {
      this.$emit('update:modelValue', event.target.value)
    },
    search() {
      this.$emit('search')
    }
  }
}
</script>

<template>
  <form role="search" @submit.prevent="search">
    <label :for="inputId" class="sr-only">Buscar en el catálogo</label>
    <div class="relative">
      <svg class="nav-search-icon" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M21 21l-6-6m2-5a7 7 0 11-14 0 7 7 0 0114 0z"></path>
      </svg>
      <input :id="inputId" :value="modelValue" type="search" enterkeyhint="search" placeholder="Buscar productos y servicios"
        class="nav-search-input" :class="inputClass" @input="update">
    </div>
  </form>
</template>
