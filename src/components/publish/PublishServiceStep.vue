<script>
/** Paso 2 de Publicar (solo servicios): prótesis, yeso o alquiler. */
const OPTIONS = [
  {
    value: 'prosthesis', title: 'Prótesis', text: 'Piezas terminadas por encargo',
    border: 'border-primary', selectedBg: 'bg-blue-50', iconBg: 'bg-primary-50', iconText: 'text-primary',
    path: 'M10 2a8 8 0 100 16 8 8 0 000-16zM8 9a1 1 0 100-2 1 1 0 000 2zm4 0a1 1 0 100-2 1 1 0 000 2zm-5 4a1 1 0 011-1h4a1 1 0 110 2H8a1 1 0 01-1-1z'
  },
  {
    value: 'plaster', title: 'Modelado en yeso', text: 'Vaciado y modelado',
    border: 'border-secondary', selectedBg: 'bg-teal-50', iconBg: 'bg-secondary-soft', iconText: 'text-secondary',
    path: 'M4 3a2 2 0 00-2 2v10a2 2 0 002 2h12a2 2 0 002-2V5a2 2 0 00-2-2H4zm12 12H4l4-8 3 6 2-4 3 6z'
  },
  {
    value: 'rental', title: 'Alquiler', text: 'Equipos odontológicos',
    border: 'border-accent', selectedBg: 'bg-accent-50', iconBg: 'bg-accent-soft', iconText: 'text-accent',
    path: 'M10.894 2.553a1 1 0 00-1.788 0l-7 14a1 1 0 001.169 1.409l5-1.429A1 1 0 009 15.571V11a1 1 0 112 0v4.571a1 1 0 00.725.962l5 1.428a1 1 0 001.17-1.408l-7-14z'
  }
]

export default {
  name: 'PublishServiceStep',
  props: {
    selected: { type: String, default: null }
  },
  emits: ['select', 'back'],
  data() {
    return { options: OPTIONS }
  },
  methods: {
    select(o) {
      this.$emit('select', o.value)
    },
    back() {
      this.$emit('back')
    },
    cardClass(o) {
      return [o.border, { [o.selectedBg]: this.selected === o.value }]
    }
  }
}
</script>

<template>
  <div class="publish-box p-8">
    <div class="text-center mb-8">
      <h2 class="font-heading text-2xl font-bold text-gray-800 mb-2">¿Qué tipo de servicio ofrecés?</h2>
      <p class="text-gray-600">Elegí la categoría que mejor describa tu servicio</p>
    </div>

    <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
      <div v-for="o in options" :key="o.value" role="button" tabindex="0" class="publish-option p-6" :class="cardClass(o)"
        @click="select(o)" @keydown.enter.prevent="select(o)" @keydown.space.prevent="select(o)">
        <div class="publish-option-icon w-12 h-12 mb-3" :class="o.iconBg">
          <svg class="w-6 h-6" :class="o.iconText" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
            <path :d="o.path" fill-rule="evenodd" clip-rule="evenodd" />
          </svg>
        </div>
        <h3 class="font-semibold text-gray-800 mb-1">{{ o.title }}</h3>
        <p class="text-xs text-gray-600">{{ o.text }}</p>
      </div>
    </div>

    <div class="mt-6 flex justify-center">
      <button type="button" class="button button-outline px-6 h-10" @click="back">Volver</button>
    </div>
  </div>
</template>
