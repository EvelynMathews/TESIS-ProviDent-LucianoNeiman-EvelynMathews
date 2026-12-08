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
  methods: {
    stepClass(n) {
      if (n === this.current) return 'bg-primary text-white'
      return n < this.current ? 'bg-primary-100 text-primary-800' : 'bg-gray-200 text-gray-600'
    }
  }
}
</script>

<template>
  <nav class="lg:hidden mb-5" aria-label="Pasos de la compra">
    <p class="text-sm font-semibold text-primary-800 mb-2">Paso {{ current }} de {{ steps.length }}</p>
    <ol class="grid grid-cols-3 gap-2">
      <li v-for="(label, i) in steps" :key="label">
        <button type="button" :disabled="i + 1 > current" @click="$emit('go', i + 1)"
          class="w-full flex flex-col items-center gap-1 text-xs font-semibold disabled:cursor-default"
          :aria-current="i + 1 === current ? 'step' : null">
          <span class="w-full h-1.5 rounded-full" :class="i + 1 <= current ? 'bg-primary' : 'bg-gray-200'"></span>
          <span class="inline-flex items-center gap-1.5">
            <span class="w-5 h-5 rounded-full inline-flex items-center justify-center text-[0.7rem]" :class="stepClass(i + 1)">{{ i + 1 }}</span>
            <span :class="i + 1 === current ? 'text-gray-900' : 'text-gray-600'">{{ label }}</span>
          </span>
        </button>
      </li>
    </ol>
  </nav>
</template>
