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
    hasProducts() {
      return this.products.length > 0
    },
    planName() {
      return this.plan ? planById(this.plan).name : ''
    },
    paymentClass() {
      return this.hasPayment ? 'msg-success' : 'msg-warning'
    },
    // Cada publicación lista para mostrar
    rows() {
      return this.products.map(p => ({
        id: p.id,
        name: p.name,
        image: p.image || '/placeholder-product.svg',
        price: this.productPrice(p),
        status: p.is_active ? 'Activa' : 'Pausada',
        statusClass: p.is_active ? 'text-secondary-800' : 'text-gray-600',
        viewPath: `/productos/${p.id}`,
        editPath: `/productos/${p.id}/editar`
      }))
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
  <div class="panel p-6">
    <div class="panel-heading">
      <h2 class="title-section m-0">Mis publicaciones</h2>
      <RouterLink to="/mis-productos" class="link text-sm">Ver todas</RouterLink>
    </div>

    <div v-if="planName" class="msg msg-info mb-3 flex flex-wrap items-center justify-between gap-2">
      <span>Plan <strong>{{ planName }}</strong> · comisión del 5% por venta</span>
      <RouterLink to="/planes" class="link">Ver planes</RouterLink>
    </div>

    <p class="msg mb-4" :class="paymentClass">
      <template v-if="hasPayment">Cuenta de cobro conectada.</template>
      <template v-else>Falta conectar tu cuenta de cobro. <RouterLink to="/seller-setup" class="font-semibold underline">Conectala ahora</RouterLink></template>
    </p>

    <ul v-if="hasProducts" class="divide-y divide-gray-100">
      <li v-for="p in rows" :key="p.id" class="py-3 flex items-center gap-3">
        <img :src="p.image" alt="" loading="lazy" class="w-12 h-12 rounded-lg object-cover bg-gray-100 flex-shrink-0" />
        <div class="flex-1 min-w-0">
          <RouterLink :to="p.viewPath" class="font-semibold text-gray-800 truncate block hover:underline">{{ p.name }}</RouterLink>
          <p class="text-xs text-gray-600 m-0">{{ p.price }} · <span :class="p.statusClass">{{ p.status }}</span></p>
        </div>
        <RouterLink :to="p.editPath" class="link text-sm">Editar</RouterLink>
      </li>
    </ul>
    <div v-else class="text-center py-4">
      <p class="text-gray-600 mb-4">Todavía no publicaste nada.</p>
      <RouterLink to="/publicar" class="button button-primary">Crear publicación</RouterLink>
    </div>
  </div>
</template>
