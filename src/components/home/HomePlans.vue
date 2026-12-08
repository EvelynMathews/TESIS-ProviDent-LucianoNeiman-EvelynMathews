<script>
import OrganicShapes from './OrganicShapes.vue'
import PlanCard from './PlanCard.vue'
import { PLANS, COMMISSION_PERCENT } from '../../config/plans'

export default {
  name: 'HomePlans',
  components: { OrganicShapes, PlanCard },
  props: {
    loggedIn: { type: Boolean, default: false }
  },
  data() {
    return { commission: COMMISSION_PERCENT }
  },
  computed: {
    plans() {
      return PLANS.map(({ id, ...plan }) => ({
        ...plan,
        key: id,
        actionTo: this.loggedIn
          ? '/planes'
          : { path: '/register', query: { redirect: `/seller-setup?plan=${id}` } },
        actionLabel: plan.comingSoon ? 'Elegir este plan' : 'Empezar gratis'
      }))
    }
  }
}
</script>

<template>
  <section id="planes" class="py-16 relative overflow-hidden bg-surface">
    <OrganicShapes :count="4" />

    <div class="max-w-6xl mx-auto px-4 relative z-10">
      <div class="text-center mb-12">
        <h2 class="font-heading text-3xl font-bold text-gray-800 mb-3">Planes para vendedores</h2>
        <p class="text-lg text-gray-600 m-0">Empezá con el plan Básico: ProviDent cobra solo una comisión del {{ commission }}% por venta.</p>
        <p class="text-sm text-gray-600 mt-1 mb-0">Profesional y Premium llegan pronto. Mientras tanto podés elegirlos sin costo.</p>
      </div>

      <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
        <PlanCard v-for="plan in plans" :key="plan.key" v-bind="plan" />
      </div>
    </div>
  </section>
</template>
