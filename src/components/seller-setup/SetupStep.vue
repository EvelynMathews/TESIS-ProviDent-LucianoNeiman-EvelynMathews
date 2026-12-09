<script>
/** Tarjeta de un paso de "Configurar ventas": título, descripción, marca de listo y contenido. */
export default {
  name: 'SetupStep',
  props: {
    title: { type: String, required: true },
    done: { type: Boolean, default: false },
    doneLabel: { type: String, default: 'Listo' },
    current: { type: Boolean, default: false },
    locked: { type: Boolean, default: false }
  },
  computed: {
    stepClass() {
      return { 'setup-step-current': this.current, 'opacity-60': this.locked }
    }
  }
}
</script>

<template>
  <div class="setup-step" :class="stepClass">
    <div class="flex items-start justify-between gap-4">
      <div>
        <h2 class="setup-step-title">{{ title }}</h2>
        <slot name="description" />
      </div>
      <span v-if="done" class="done-badge">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2.5" d="M5 13l4 4L19 7" /></svg>
        {{ doneLabel }}
      </span>
    </div>
    <slot />
  </div>
</template>
