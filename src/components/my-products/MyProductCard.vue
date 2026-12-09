<script>
/** Tarjeta de una publicación propia en "Mis publicaciones", con sus acciones. */
import { formatPrice, rentalPrice } from '../../services/format'

const TYPE_LABELS = {
  SUPPLY: 'Insumo',
  PROSTHESIS: 'Prótesis',
  PLASTER_SERVICE: 'Modelado en yeso',
  RENTAL: 'Alquiler',
}

export default {
  name: 'MyProductCard',
  props: {
    product: { type: Object, required: true },
    busy: { type: Boolean, default: false }
  },
  emits: ['toggle', 'delete'],
  computed: {
    image() {
      return this.product.image || '/placeholder-product.svg'
    },
    paused() {
      return !this.product.is_active
    },
    statusLabel() {
      return this.product.is_active ? 'Activa' : 'Pausada'
    },
    toggleLabel() {
      return this.product.is_active ? 'Pausar' : 'Activar'
    },
    typeLabel() {
      return TYPE_LABELS[this.product.product_type] || ''
    },
    price() {
      const p = this.product
      if (p.product_type === 'PROSTHESIS') return 'Precio según trabajo'
      if (p.product_type === 'RENTAL') {
        const { amount, unit } = rentalPrice(p)
        return `$${formatPrice(amount)} /${unit}`
      }
      if (p.product_type === 'PLASTER_SERVICE') return `$${formatPrice(p.price)} precio base`
      return `$${formatPrice(p.price)} por ${p.unit || 'unidad'}`
    },
    hasStock() {
      return ['SUPPLY', 'RENTAL'].includes(this.product.product_type)
    },
    stockLabel() {
      const { stock } = this.product
      if (stock === null) return 'Stock sin cargar: no se ve en el catálogo'
      return stock > 0 ? `Stock: ${stock}` : 'Sin stock'
    },
    stockClass() {
      return this.product.stock > 0 ? 'text-gray-600' : 'text-red-700 font-semibold'
    },
    editPath() {
      return `/productos/${this.product.id}/editar`
    },
    viewPath() {
      return `/productos/${this.product.id}`
    },
    deleteLabel() {
      return `Eliminar ${this.product.name}`
    }
  },
  methods: {
    toggle() {
      this.$emit('toggle')
    },
    remove() {
      this.$emit('delete')
    }
  }
}
</script>

<template>
  <li class="my-product" :class="{ 'opacity-60': busy, 'my-product-paused': paused }">
    <div class="my-product-media">
      <img :src="image" alt="" class="w-full h-full object-cover" />
      <span class="my-product-status">{{ statusLabel }}</span>
    </div>
    <div class="p-4 flex flex-col flex-1">
      <p class="text-xs font-semibold text-secondary-800 mb-0.5">{{ typeLabel }}</p>
      <h2 class="my-product-name">{{ product.name }}</h2>
      <p class="text-sm text-gray-700 font-medium mb-1 tabular-nums">{{ price }}</p>
      <p v-if="hasStock" class="text-xs m-0" :class="stockClass">{{ stockLabel }}</p>

      <div class="my-product-actions">
        <RouterLink :to="editPath" class="button button-sm button-primary">Editar</RouterLink>
        <RouterLink :to="viewPath" class="text-btn text-link-btn">Ver</RouterLink>
        <button type="button" class="text-btn text-sm font-semibold text-gray-800 hover:bg-gray-100" :disabled="busy" @click="toggle">{{ toggleLabel }}</button>
        <button type="button" class="icon-btn icon-btn-danger ml-auto w-9 h-9 rounded-lg" :disabled="busy" :aria-label="deleteLabel" @click="remove">
          <svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
            <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 7l-.867 12.142A2 2 0 0116.138 21H7.862a2 2 0 01-1.995-1.858L5 7m5 4v6m4-6v6m1-10V4a1 1 0 00-1-1h-4a1 1 0 00-1 1v3M4 7h16"></path>
          </svg>
        </button>
      </div>
    </div>
  </li>
</template>
