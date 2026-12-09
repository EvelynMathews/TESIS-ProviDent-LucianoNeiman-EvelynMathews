<script>
/**
 * Propósito: Vista para que un usuario con rol de vendedor administre sus publicaciones.
 * Función: Listar todos los productos y servicios propios, y permitir verlos, editarlos, pausarlos/activarlos o eliminarlos.
 * Cómo funciona: `load` usa `listMyProducts`. `toggleActive` cambia `is_active` y `remove` elimina la publicación
 * tras confirmar. Las dos vencen los links de pago abiertos; si está en pedidos o carritos, la base la archiva en vez de borrarla. Cada acción muestra un aviso con el resultado y el estado de carga se ve en la tarjeta afectada.
 */
import { listMyProducts, updateProduct, deleteProductById } from '../services/products'
import { expireProductCheckouts } from '../services/checkout'
import { clearCache } from '../services/cache'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import ConfirmModal from '../components/ConfirmModal.vue'
import OrganicShapes from '../components/home/OrganicShapes.vue'
import FilterChips from '../components/FilterChips.vue'
import MyProductCard from '../components/my-products/MyProductCard.vue'

const FILTERS = [
  { value: 'all', label: 'Todas' },
  { value: 'active', label: 'Activas' },
  { value: 'paused', label: 'Pausadas' }
]

export default {
  name: 'MyProducts',
  components: {
    OrganicShapes,
    LoadingSpinner,
    ConfirmModal,
    FilterChips,
    MyProductCard
  },
  data() {
    return { items: [], loading: true, error: '', notice: '', busyId: null, filter: 'all', filters: FILTERS, productToDelete: null }
  },
  computed: {
    activeCount() {
      return this.items.filter(p => p.is_active).length
    },
    isEmpty() {
      return this.items.length === 0
    },
    countLabel() {
      return this.loading || this.isEmpty ? '' : `${this.activeCount} activas de ${this.items.length}`
    },
    deleteMessage() {
      return `¿Querés eliminar “${this.productToDelete?.name}”? Nadie más la puede comprar; si alguien la tiene en el carrito, la va a ver como no disponible. Las ventas ya pagadas siguen en Mis ventas: si no podés entregarlas, escribinos para devolverle el dinero al comprador. No se puede deshacer.`
    },
    visibleItems() {
      if (this.filter === 'active') return this.items.filter(p => p.is_active)
      if (this.filter === 'paused') return this.items.filter(p => !p.is_active)
      return this.items
    }
  },
  methods: {
    isBusy(item) {
      return this.busyId === item.id
    },
    askDelete(p) {
      this.productToDelete = p
    },
    cancelDelete() {
      this.productToDelete = null
    },
    async load() {
      this.error = ''
      try {
        this.loading = true
        this.items = await listMyProducts()
      } catch (e) {
        this.error = 'No pudimos cargar tus publicaciones. Revisá tu conexión e intentá de nuevo.'
      } finally {
        this.loading = false
      }
    },
    async toggleActive(p) {
      this.notice = ''
      try {
        this.busyId = p.id
        await updateProduct(p.id, { is_active: !p.is_active })
        p.is_active = !p.is_active
        clearCache('products:active')
        clearCache('services:active')
        this.notice = p.is_active ? `“${p.name}” está visible otra vez en el catálogo.` : `“${p.name}” quedó pausada: no aparece en el catálogo y nadie la puede comprar.`
        if (!p.is_active) this.noticeCanceled(p, await expireProductCheckouts([p.id]))
      } catch (e) {
        this.notice = 'No pudimos cambiar el estado. Intentá de nuevo.'
      } finally { this.busyId = null }
    },
    // Si alguien estaba por pagarla, se le avisa al vendedor que ese pago se canceló sin cobrar
    noticeCanceled(p, result) {
      const n = result?.canceled || 0
      if (!n) return
      this.notice += n === 1
        ? ' Había 1 compra en curso: la cancelamos y al comprador no se le cobró nada.'
        : ` Había ${n} compras en curso: las cancelamos y a los compradores no se les cobró nada.`
    },
    async remove() {
      const p = this.productToDelete
      this.productToDelete = null
      this.notice = ''
      try {
        this.busyId = p.id
        await deleteProductById(p.id)
        this.items = this.items.filter(i => i.id !== p.id)
        clearCache('products:active')
        clearCache('services:active')
        this.notice = `“${p.name}” se eliminó.`
        this.noticeCanceled(p, await expireProductCheckouts([p.id]))
      } catch (e) {
        this.notice = 'No pudimos eliminarla. Intentá de nuevo.'
      } finally { this.busyId = null }
    },
  },
  mounted() { this.load() }
}
</script>

<template>
  <section class="page-decorated">
    <OrganicShapes variant="profile" :count="6" />
    <div class="organic-shape-footer organic-shape-footer-1"></div>
    <div class="organic-shape-footer organic-shape-footer-2"></div>

    <div class="page-wide-container">
      <div class="page-heading">
        <div>
          <h1 class="text-3xl font-bold text-gray-800 mb-1">Mis publicaciones</h1>
          <p v-if="countLabel" class="text-gray-600 m-0">{{ countLabel }}</p>
        </div>
        <RouterLink to="/publicar" class="button button-primary px-4">
          <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-width="2.5" d="M12 5v14M5 12h14" /></svg>
          Nueva publicación
        </RouterLink>
      </div>

      <p v-if="notice" class="notice" role="status">{{ notice }}</p>

      <LoadingSpinner v-if="loading" message="Cargando tus publicaciones..." />

      <div v-else-if="error" class="state-error" role="alert">
        <p class="text-red-800 font-semibold mb-4">{{ error }}</p>
        <button type="button" class="button button-primary" @click="load">Reintentar</button>
      </div>

      <div v-else-if="isEmpty" class="state-empty">
        <h2 class="text-xl font-semibold text-gray-800 mb-2">Todavía no publicaste nada</h2>
        <p class="text-gray-600 mb-6">Publicá tu primer insumo o servicio: te lleva unos minutos.</p>
        <RouterLink to="/publicar" class="button button-primary">Crear publicación</RouterLink>
      </div>

      <template v-else>
        <FilterChips v-model="filter" :options="filters" label="Filtrar publicaciones" class="mb-5" />

        <p v-if="!visibleItems.length" class="state-empty p-6 text-gray-600">No hay publicaciones en este filtro.</p>

        <ul v-else class="my-products-grid">
          <MyProductCard v-for="p in visibleItems" :key="p.id" :product="p" :busy="isBusy(p)"
            @toggle="toggleActive(p)" @delete="askDelete(p)" />
        </ul>
      </template>
    </div>

    <ConfirmModal v-if="productToDelete"
      title="Confirmar eliminación"
      :message="deleteMessage"
      confirm-text="Eliminar"
      @confirm="remove"
      @cancel="cancelDelete" />
  </section>
</template>
