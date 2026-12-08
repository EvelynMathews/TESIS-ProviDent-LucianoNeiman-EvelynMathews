<script>
/** Paso 1 de Publicar: elegir entre producto o servicio. */
const CART_ICON = 'M3 1a1 1 0 000 2h1.22l.305 1.222a.997.997 0 00.01.042l1.358 5.43-.893.892C3.74 11.846 4.632 14 6.414 14H15a1 1 0 000-2H6.414l1-1H14a1 1 0 00.894-.553l3-6A1 1 0 0017 3H6.28l-.31-1.243A1 1 0 005 1H3zM16 16.5a1.5 1.5 0 11-3 0 1.5 1.5 0 013 0zM6.5 18a1.5 1.5 0 100-3 1.5 1.5 0 000 3z'

const OPTIONS = [
  {
    value: 'product',
    title: 'Producto',
    text: 'Artículos físicos: resinas, instrumental, equipamiento, indumentaria',
    border: 'border-primary', selectedBg: 'bg-blue-50',
    iconBg: 'bg-primary-50', iconBgSelected: 'bg-primary', iconText: 'text-primary',
    paths: [CART_ICON]
  },
  {
    value: 'service',
    title: 'Servicio',
    text: 'Prótesis, modelado en yeso, alquiler de equipos',
    border: 'border-secondary', selectedBg: 'bg-teal-50',
    iconBg: 'bg-secondary-soft', iconBgSelected: 'bg-secondary', iconText: 'text-secondary',
    paths: [
      'M6 6V5a3 3 0 013-3h2a3 3 0 013 3v1h2a2 2 0 012 2v3.57A22.952 22.952 0 0110 13a22.95 22.95 0 01-8-1.43V8a2 2 0 012-2h2zm2-1a1 1 0 011-1h2a1 1 0 011 1v1H8V5zm1 5a1 1 0 011-1h.01a1 1 0 110 2H10a1 1 0 01-1-1z',
      'M2 13.692V16a2 2 0 002 2h12a2 2 0 002-2v-2.308A24.974 24.974 0 0110 15c-2.796 0-5.487-.46-8-1.308z'
    ]
  }
]

export default {
  name: 'PublishTypeStep',
  props: {
    selected: { type: String, default: null }
  },
  emits: ['select'],
  data() {
    return { options: OPTIONS, cartIcon: CART_ICON }
  },
  methods: {
    cardClass(o) {
      return [o.border, { [o.selectedBg]: this.selected === o.value }]
    },
    iconBoxClass(o) {
      return this.selected === o.value ? o.iconBgSelected : o.iconBg
    },
    iconClass(o) {
      return this.selected === o.value ? 'text-white' : o.iconText
    }
  }
}
</script>

<template>
  <div class="bg-white rounded-lg shadow-md p-8">
    <div class="text-center mb-8">
      <div class="w-20 h-20 mx-auto mb-4 rounded-full flex items-center justify-center bg-linear-135 from-primary to-secondary">
        <svg class="w-10 h-10 text-white" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
          <path :d="cartIcon" />
        </svg>
      </div>
      <h2 class="font-heading text-2xl font-bold text-gray-800 mb-2">¿Qué querés publicar?</h2>
      <p class="text-gray-600">Seleccioná el tipo de publicación que querés crear</p>
    </div>

    <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
      <div v-for="o in options" :key="o.value"
        @click="$emit('select', o.value)" @keydown.enter.prevent="$emit('select', o.value)" @keydown.space.prevent="$emit('select', o.value)"
        role="button" tabindex="0"
        class="p-8 border-2 rounded-lg transition-all hover:shadow-lg group cursor-pointer"
        :class="cardClass(o)">
        <div class="w-16 h-16 mx-auto mb-4 rounded-full flex items-center justify-center transition-all" :class="iconBoxClass(o)">
          <svg class="w-8 h-8 transition-colors" :class="iconClass(o)" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
            <path v-for="d in o.paths" :key="d" :d="d" fill-rule="evenodd" clip-rule="evenodd" />
          </svg>
        </div>
        <h3 class="font-heading text-xl font-bold text-gray-800 mb-2">{{ o.title }}</h3>
        <p class="text-sm text-gray-600">{{ o.text }}</p>
      </div>
    </div>
  </div>
</template>
