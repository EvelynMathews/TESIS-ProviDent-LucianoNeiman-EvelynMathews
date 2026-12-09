<script>
/** Indicador de pasos del checkout en celular (en escritorio se ven los tres juntos). */
const STEPS = ['Entrega', 'Pedido', 'Pago']

export default {
  name: 'CheckoutMobileSteps',
  props: {
    current: { type: Number, required: true }
  },
  emits: ['go'],
  data() {
    return { steps: STEPS }
  },
  computed: {
    title() {
      return `Paso ${this.current} de ${this.steps.length}`
    },
    // Cada paso con su número y su estado (hecho, actual o pendiente)
    items() {
      return this.steps.map((label, i) => {
        const n = i + 1
        const state = n === this.current ? 'current' : n < this.current ? 'done' : 'todo'
        return { n, label, stateClass: `mobile-step-${state}`, locked: n > this.current, ariaCurrent: n === this.current ? 'step' : null }
      })
    }
  },
  methods: {
    go(step) {
      this.$emit('go', step.n)
    }
  }
}
</script>

<template>
  <nav class="lg:hidden mb-5" aria-label="Pasos de la compra">
    <p class="text-sm font-semibold text-primary-800 mb-2">{{ title }}</p>
    <ol class="grid grid-cols-3 gap-2">
      <li v-for="step in items" :key="step.n">
        <button type="button" class="mobile-step" :class="step.stateClass" :disabled="step.locked" :aria-current="step.ariaCurrent" @click="go(step)">
          <span class="mobile-step-bar"></span>
          <span class="inline-flex items-center gap-1.5">
            <span class="mobile-step-number">{{ step.n }}</span>
            <span class="mobile-step-label">{{ step.label }}</span>
          </span>
        </button>
      </li>
    </ol>
  </nav>
</template>
