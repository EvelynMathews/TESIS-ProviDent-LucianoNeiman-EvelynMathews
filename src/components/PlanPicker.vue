<script>
/** Elección compacta de plan (radio) para Configurar ventas. `v-model` es el id del plan.
 * Los planes "próximamente" se muestran deshabilitados. */
import { PLANS } from '../config/plans'

export default {
  name: 'PlanPicker',
  props: {
    modelValue: { type: String, required: true }
  },
  emits: ['update:modelValue'],
  data() {
    return { plans: PLANS }
  },
  computed: {
    selected: {
      get() { return this.modelValue },
      set(id) { this.$emit('update:modelValue', id) }
    }
  },
  methods: {
    optionClass(plan) {
      return { 'is-soon': plan.comingSoon }
    },
    summary(plan) {
      return plan.features.slice(0, 2).map(f => `${f.text || ''}${f.strong || ''}${f.after || ''}`).join(' ')
    }
  }
}
</script>

<template>
  <fieldset>
    <legend class="text-sm font-semibold text-gray-800 mb-2">Elegí tu plan</legend>
    <div class="grid grid-cols-1 sm:grid-cols-3 gap-3">
      <label v-for="plan in plans" :key="plan.id" class="plan-option" :class="optionClass(plan)">
        <input type="radio" name="seller-plan" :value="plan.id" v-model="selected" :disabled="plan.comingSoon" class="sr-only peer" />
        <span class="plan-card" :class="plan.cardClass">
          <span class="flex items-start justify-between gap-2">
            <span>
              <span class="block text-xs font-semibold uppercase tracking-wide" :class="plan.nameClass">{{ plan.name }}</span>
              <span class="block text-xl font-bold text-gray-800 tabular-nums">{{ plan.price }}<span class="text-sm font-normal text-gray-600">/mes</span></span>
            </span>
            <span class="radio-dot" aria-hidden="true"></span>
          </span>
          <span v-if="plan.comingSoon" class="plan-soon-tag">Próximamente</span>
          <span class="mt-2 block text-sm text-gray-700">{{ summary(plan) }}</span>
        </span>
      </label>
    </div>
  </fieldset>
</template>
