<script>
/**
 * Planes para vendedores (/planes). Un vendedor puede cambiar su plan desde acá;
 * quien todavía no vende elige uno y sigue a Configurar ventas.
 * Profesional y Premium todavía no se cobran.
 */
import { PLANS, COMMISSION_PERCENT, planById } from '../config/plans'
import { isCurrentUserSeller, getMySellerPlan, setMySellerPlan } from '../services/sellers'
import { subscribeToAuthStateChanges } from '../services/auth'
import { showToast } from '../services/toast'
import PlanCard from '../components/home/PlanCard.vue'
import LoadingSpinner from '../components/LoadingSpinner.vue'

export default {
  name: 'Plans',
  components: { PlanCard, LoadingSpinner },
  data() {
    return {
      loading: true,
      userId: null,
      isSeller: false,
      currentPlan: null,
      saving: null,
      commission: COMMISSION_PERCENT
    }
  },
  computed: {
    cards() {
      return PLANS.map(({ id, ...plan }) => {
        const card = { ...plan, key: id }
        if (this.isSeller) {
          card.selectable = true
          card.current = this.currentPlan === id
          card.busy = this.saving === id
        } else if (this.userId) {
          card.actionTo = { path: '/seller-setup', query: { plan: id } }
          card.actionLabel = 'Vender con este plan'
        } else {
          card.actionTo = { path: '/register', query: { redirect: `/seller-setup?plan=${id}` } }
          card.actionLabel = 'Crear cuenta y vender'
        }
        return card
      })
    },
    currentName() {
      return this.currentPlan ? planById(this.currentPlan).name : ''
    }
  },
  methods: {
    async load() {
      this.loading = true
      try {
        this.isSeller = this.userId ? await isCurrentUserSeller() : false
        this.currentPlan = this.isSeller ? await getMySellerPlan() : null
      } finally {
        this.loading = false
      }
    },
    async choose(id) {
      this.saving = id
      try {
        await setMySellerPlan(id)
        this.currentPlan = id
        showToast(`Listo, ahora tenés el plan ${planById(id).name}.`)
      } catch (error) {
        showToast(error.message, 'error')
      } finally {
        this.saving = null
      }
    }
  },
  mounted() {
    this.unsubscribe = subscribeToAuthStateChanges(user => {
      if (user.id === this.userId && !this.loading) return
      this.userId = user.id
      this.load()
    })
  },
  beforeUnmount() {
    this.unsubscribe?.()
  }
}
</script>

<template>
  <section class="min-h-screen bg-surface pt-8 pb-16">
    <div class="max-w-6xl mx-auto px-4">
      <div class="text-center mb-10">
        <h1 class="font-heading text-3xl sm:text-4xl font-bold text-gray-800 mb-3">Planes para vendedores</h1>
        <p class="text-lg text-gray-600 m-0">En todos los casos ProviDent cobra una comisión del {{ commission }}% por venta. El envío va entero para vos.</p>
        <p class="text-sm text-gray-600 mt-1 mb-0">Profesional y Premium llegan pronto: mientras tanto podés elegirlos sin costo.</p>
        <p v-if="isSeller && currentName" class="inline-block mt-4 mb-0 px-4 py-2 rounded-full bg-primary-50 text-primary-800 text-sm font-semibold">
          Tu plan actual: {{ currentName }}
        </p>
      </div>

      <LoadingSpinner v-if="loading" message="Cargando planes..." />

      <div v-else class="grid grid-cols-1 md:grid-cols-3 gap-6 md:gap-6 pt-2">
        <PlanCard v-for="plan in cards" :key="plan.key" v-bind="plan" @select="choose(plan.key)" />
      </div>
    </div>
  </section>
</template>
