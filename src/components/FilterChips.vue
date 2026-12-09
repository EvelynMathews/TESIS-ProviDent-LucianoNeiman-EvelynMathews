<script>
/** Botones de filtro tipo "píldora" (Todas / Activas / Pausadas). Funciona con v-model. */
export default {
  name: 'FilterChips',
  props: {
    modelValue: { type: String, required: true },
    // [{ value, label, count? }]
    options: { type: Array, required: true },
    label: { type: String, default: 'Filtrar' },
    // En una sola fila que se desliza de costado (celular)
    scroll: { type: Boolean, default: false }
  },
  emits: ['update:modelValue'],
  computed: {
    rootClass() {
      return this.scroll ? 'chips chips-scroll' : 'chips flex-wrap'
    }
  },
  methods: {
    isActive(option) {
      return option.value === this.modelValue
    },
    chipClass(option) {
      return this.isActive(option) ? 'chip-active' : ''
    },
    select(option) {
      this.$emit('update:modelValue', option.value)
    }
  }
}
</script>

<template>
  <div :class="rootClass" role="group" :aria-label="label">
    <button v-for="option in options" :key="option.value" type="button" class="chip" :class="chipClass(option)"
      :aria-pressed="isActive(option)" @click="select(option)">
      {{ option.label }}<span v-if="option.count != null" class="chip-count">&nbsp;{{ option.count }}</span>
    </button>
  </div>
</template>
