<script>
/** Resumen de cobros del vendedor: para cobrar, retenido y ya transferido. */
import { formatMoney } from '../../services/format'

export default {
  name: 'SalesTotals',
  props: {
    totals: { type: Object, required: true },
    payoutInfo: { type: Object, default: null },
    showAccount: { type: Boolean, default: false }
  },
  emits: ['change-account'],
  computed: {
    toCollect() {
      return formatMoney(this.totals.toCollect)
    },
    held() {
      return formatMoney(this.totals.held)
    },
    paid() {
      return formatMoney(this.totals.paid)
    },
    account() {
      const info = this.payoutInfo
      return info.alias || `CBU •••• ${String(info.cbu_cvu || '').slice(-4)}`
    }
  },
  methods: {
    changeAccount() {
      this.$emit('change-account')
    }
  }
}
</script>

<template>
  <section class="grid grid-cols-1 sm:grid-cols-3 gap-4 mb-6" aria-label="Resumen de cobros">
    <div class="stat-tile">
      <h2 class="stat-tile-label">Para cobrar</h2>
      <p class="stat-tile-value">{{ toCollect }}</p>
      <p class="stat-tile-hint">Ventas entregadas que te vamos a transferir.</p>
    </div>
    <div class="stat-tile">
      <h2 class="stat-tile-label">Retenido hasta la entrega</h2>
      <p class="stat-tile-value">{{ held }}</p>
      <p class="stat-tile-hint">Se libera cuando el comprador confirma que lo recibió, o a los 7 días del envío.</p>
    </div>
    <div class="stat-tile">
      <h2 class="stat-tile-label">Ya transferido</h2>
      <p class="stat-tile-value">{{ paid }}</p>
      <p v-if="showAccount" class="stat-tile-hint">
        A {{ account }} ·
        <button type="button" class="link-underline" @click="changeAccount">Cambiar</button>
      </p>
    </div>
  </section>
</template>
