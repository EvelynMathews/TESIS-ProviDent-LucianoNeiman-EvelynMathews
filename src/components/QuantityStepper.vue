<script>
/**
 * Botones − / + para la cantidad de un insumo en el carrito.
 * No deja pasar el stock; emite `change` con +1 o -1.
 * Con `removable`, en 1 el − se vuelve un tacho que emite `remove` (en el carrito);
 * sin `removable` no baja de 1 (al elegir cuánto comprar).
 * No se bloquea mientras se guarda: el carrito cambia al instante y se guarda por detrás.
 * `busy` solo se usa mientras se crea el ítem recién agregado (todavía no se puede cambiar).
 */
export default {
  name: 'QuantityStepper',
  props: {
    quantity: { type: Number, required: true },
    max: { type: Number, default: null },
    label: { type: String, default: 'Cantidad' },
    removable: { type: Boolean, default: false },
    block: { type: Boolean, default: false },
    size: { type: String, default: 'md' },
    busy: { type: Boolean, default: false }
  },
  emits: ['change', 'remove'],
  methods: {
    emitChange(delta) {
      if (!this.busy) this.$emit('change', delta)
    },
    emitRemove() {
      if (!this.busy) this.$emit('remove')
    }
  },
  computed: {
    showRemove() {
      return this.removable && this.quantity <= 1
    },
    atMax() {
      return this.max != null && this.quantity >= this.max
    },
    plusLabel() {
      return this.atMax ? `No hay más stock (máximo ${this.max})` : 'Sumar uno'
    },
    atMin() {
      return this.quantity <= 1
    },
    buttonClass() {
      return this.size === 'sm' ? 'w-8 h-8 text-base' : 'w-10 h-10 text-lg'
    },
    valueClass() {
      if (this.block) return 'flex-1'
      return this.size === 'sm' ? 'w-7 text-sm' : 'w-10'
    },
    rootClass() {
      return this.block ? 'flex w-full justify-between' : 'inline-flex'
    }
  }
}
</script>

<template>
  <div class="items-center border border-gray-300 rounded-lg bg-white" :class="rootClass" role="group" :aria-label="label">
    <button v-if="showRemove" type="button" class="stepper-remove" :class="buttonClass" :aria-busy="busy"
      aria-label="Quitar del carrito" title="Quitar del carrito" @click="emitRemove">
      <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16" />
      </svg>
    </button>
    <button v-else type="button" class="stepper-button rounded-l-lg" :class="buttonClass" :aria-busy="busy"
      aria-label="Restar uno" :disabled="atMin" @click="emitChange(-1)">
      −
    </button>
    <output class="text-center font-semibold tabular-nums" :class="valueClass" aria-live="polite">{{ quantity }}</output>
    <button type="button" class="stepper-button rounded-r-lg" :class="buttonClass" :aria-busy="busy"
      :aria-label="plusLabel" :disabled="atMax" @click="emitChange(1)">
      +
    </button>
  </div>
</template>
