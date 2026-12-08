<script>
/** Resumen de vendedor en Mi perfil: cuenta de cobro y últimas publicaciones. */
import { formatPrice, rentalPrice } from '../../services/format'
import { planById } from '../../config/plans'

export default {
  name: 'ProfileSellerCard',
  props: {
    products: { type: Array, default: () => [] },
    hasPayment: { type: Boolean, default: false },
    plan: { type: String, default: null }
  },
  computed: {
    planName() {
      return this.plan ? planById(this.plan).name : ''
    }
  },
  methods: {
    productPrice(p) {
      if (p.product_type === 'PROSTHESIS') return 'Precio según trabajo'
      if (p.product_type === 'RENTAL') {
        const { amount, unit } = rentalPrice(p)
        return `$${formatPrice(amount)}/${unit}`
      }
      return `$${formatPrice(p.price)}`
    }
  }
}
</script>

<template>
  <div class="bg-white rounded-2xl border border-gray-200 p-6">
    <div class="flex items-center justify-between gap-3 mb-4">
      <h2 class="font-heading text-xl font-bold text-gray-800 m-0">Mis publicaciones</h2>
      <RouterLink to="/mis-productos" class="text-sm font-semibold text-primary-700 hover:underline">Ver todas</RouterLink>
    </div>

    <div v-if="planName" class="mb-3 flex flex-wrap items-center justify-between gap-2 px-3 py-2 rounded-lg bg-primary-50 text-sm">
      <span class="text-primary-900">Plan <strong>{{ planName }}</strong> · comisión del 5% por venta</span>
      <RouterLink to="/planes" class="font-semibold text-primary-700 hover:underline">Ver planes</RouterLink>
    </div>

    <p class="text-sm mb-4 px-3 py-2 rounded-lg" :class="hasPayment ? 'bg-secondary-50 text-secondary-800' : 'bg-amber-50 text-amber-900'">
      <template v-if="hasPayment">Cuenta de cobro conectada.</template>
      <template v-else>Falta conectar tu cuenta de cobro. <RouterLink to="/seller-setup" class="font-semibold underline">Conectala ahora</RouterLink></template>
    </p>

    <ul v-if="products.length" class="divide-y divide-gray-100">
      <li v-for="p in products" :key="p.id" class="py-3 flex items-center gap-3">
        <img :src="p.image || '/placeholder-product.svg'" alt="" loading="lazy" class="w-12 h-12 rounded-lg object-cover bg-gray-100 flex-shrink-0" />
        <div class="flex-1 min-w-0">
          <RouterLink :to="`/productos/${p.id}`" class="font-semibold text-gray-800 truncate block hover:underline">{{ p.name }}</RouterLink>
          <p class="text-xs text-gray-600 m-0">{{ productPrice(p) }} · <span :class="p.is_active ? 'text-secondary-800' : 'text-gray-600'">{{ p.is_active ? 'Activa' : 'Pausada' }}</span></p>
        </div>
        <RouterLink :to="`/productos/${p.id}/editar`" class="text-sm font-semibold text-primary-700 hover:underline">Editar</RouterLink>
      </li>
    </ul>
    <div v-else class="text-center py-4">
      <p class="text-gray-600 mb-4">Todavía no publicaste nada.</p>
      <RouterLink to="/publicar" class="inline-flex h-11 items-center px-5 bg-primary text-white font-semibold rounded-lg hover:bg-primary-600 transition">
        Crear publicación
      </RouterLink>
    </div>
  </div>
</template>
