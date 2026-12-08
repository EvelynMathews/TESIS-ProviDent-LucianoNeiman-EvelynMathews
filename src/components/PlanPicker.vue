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
      <label v-for="plan in plans" :key="plan.id" class="plan-option" :class="{ 'is-soon': plan.comingSoon }">
        <input type="radio" name="seller-plan" :value="plan.id" v-model="selected" :disabled="plan.comingSoon" class="sr-only peer" />
        <span class="plan-card" :class="plan.cardClass">
          <span class="flex items-start justify-between gap-2">
            <span>
              <span class="block text-xs font-semibold uppercase tracking-wide" :class="plan.nameClass">{{ plan.name }}</span>
              <span class="block text-xl font-bold text-gray-800 tabular-nums">{{ plan.price }}<span class="text-sm font-normal text-gray-600">/mes</span></span>
            </span>
            <span class="radio-dot" aria-hidden="true"></span>
          </span>
          <span v-if="plan.comingSoon" class="mt-2 inline-block self-start px-2 py-0.5 text-[0.7rem] font-semibold rounded-full bg-white/80 text-gray-800 border border-white">Próximamente</span>
          <span class="mt-2 block text-sm text-gray-700">{{ summary(plan) }}</span>
        </span>
      </label>
    </div>
  </fieldset>
</template>

<style scoped>
.plan-option {
  display: block;
  cursor: pointer;
  transition: opacity 0.15s;
}

.plan-card {
  display: flex;
  flex-direction: column;
  height: 100%;
  padding: 1rem;
  border: 2px solid #E5E7EB;
  border-radius: 0.75rem;
  transition: border-color 0.15s, box-shadow 0.15s;
}

.plan-option:hover .plan-card {
  border-color: #8FBBE3;
}

.plan-option.is-soon {
  cursor: default;
  opacity: 0.85;
}

.plan-option.is-soon:hover .plan-card {
  border-color: #E5E7EB;
}

.plan-option.is-soon .radio-dot {
  visibility: hidden;
}

.peer:checked + .plan-card {
  border-color: #2A6FAF;
  box-shadow: 0 0 0 3px rgba(42, 111, 175, 0.25);
}

.peer:focus-visible + .plan-card {
  outline: 2px solid #2A6FAF;
  outline-offset: 2px;
}

.radio-dot {
  flex-shrink: 0;
  width: 1.25rem;
  height: 1.25rem;
  border-radius: 9999px;
  border: 2px solid #9CA3AF;
  background: #fff;
}

.peer:checked + .plan-card .radio-dot {
  border: 6px solid #2A6FAF;
}
</style>
