<script>
/** Barra de progreso de los tres pasos para empezar a vender. */
export default {
  name: 'SetupProgress',
  props: {
    steps: { type: Array, required: true },
    current: { type: Number, required: true }
  },
  methods: {
    state(step) {
      if (step.done) return 'done'
      return step.n === this.current ? 'current' : 'pending'
    },
    stateText(step) {
      return { done: 'Completado: ', current: 'Paso actual: ', pending: 'Pendiente: ' }[this.state(step)]
    },
    stepClass(step) {
      return `setup-progress-${this.state(step)}`
    }
  }
}
</script>

<template>
  <ol class="setup-progress" aria-label="Pasos para empezar a vender">
    <li v-for="s in steps" :key="s.n" class="setup-progress-step" :class="stepClass(s)">
      <span class="setup-progress-bar"></span>
      <span class="setup-progress-label">
        <span class="sr-only">{{ stateText(s) }}</span>
        {{ s.n }}. {{ s.title }}
      </span>
    </li>
  </ol>
</template>
