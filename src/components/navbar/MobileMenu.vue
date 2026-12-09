<script>
/** Menú desplegable del celular: buscador, enlaces según el tipo de cuenta y botones de sesión. */
import NavSearch from './NavSearch.vue'

export default {
  name: 'MobileMenu',
  components: { NavSearch },
  props: {
    open: { type: Boolean, default: false },
    loggedIn: { type: Boolean, default: false },
    isSeller: { type: Boolean, default: false },
    isAdmin: { type: Boolean, default: false },
    cartCount: { type: Number, default: 0 },
    search: { type: String, default: '' }
  },
  emits: ['update:search', 'submit-search', 'logout'],
  computed: {
    menuClass() {
      return { hidden: !this.open }
    },
    planLabel() {
      return this.loggedIn && this.isSeller ? 'Mi plan' : 'Planes para vendedores'
    },
    query: {
      get() {
        return this.search
      },
      set(value) {
        this.$emit('update:search', value)
      }
    }
  },
  methods: {
    submitSearch() {
      this.$emit('submit-search')
    },
    logout() {
      this.$emit('logout')
    }
  }
}
</script>

<template>
  <div id="mobile-menu" class="mobile-menu" :class="menuClass">
    <div class="px-4 py-4 space-y-4">
      <NavSearch v-model="query" input-id="mobile-search" large @search="submitSearch" />

      <ul class="font-medium space-y-1">
        <li><RouterLink to="/" class="mobile-link" exact-active-class="mobile-link-active">Inicio</RouterLink></li>
        <li><RouterLink to="/productos" class="mobile-link" active-class="mobile-link-active">Catálogo</RouterLink></li>
        <li><RouterLink to="/carrito" class="mobile-link" active-class="mobile-link-active">Carrito<span v-if="cartCount" class="ml-auto text-sm text-gray-600">{{ cartCount }}</span></RouterLink></li>
        <template v-if="loggedIn">
          <li v-if="isAdmin"><RouterLink to="/admin/dashboard" class="mobile-link font-semibold text-primary-700">Panel de administración</RouterLink></li>
          <li><RouterLink to="/mi-perfil" class="mobile-link" active-class="mobile-link-active">Mi perfil</RouterLink></li>
          <li><RouterLink to="/mis-compras" class="mobile-link" active-class="mobile-link-active">Mis compras</RouterLink></li>
          <template v-if="isSeller">
            <li><RouterLink to="/publicar" class="mobile-link" active-class="mobile-link-active">Publicar</RouterLink></li>
            <li><RouterLink to="/mis-ventas" class="mobile-link" active-class="mobile-link-active">Mis ventas</RouterLink></li>
            <li><RouterLink to="/mis-productos" class="mobile-link" active-class="mobile-link-active">Mis publicaciones</RouterLink></li>
            <li><RouterLink to="/seller-setup" class="mobile-link" active-class="mobile-link-active">Métodos de envío</RouterLink></li>
          </template>
          <li v-else><RouterLink to="/seller-setup" class="mobile-link" active-class="mobile-link-active">Empezar a vender</RouterLink></li>
        </template>
        <li><RouterLink to="/planes" class="mobile-link" active-class="mobile-link-active">{{ planLabel }}</RouterLink></li>
        <li><RouterLink to="/soporte" class="mobile-link" active-class="mobile-link-active">Soporte</RouterLink></li>
      </ul>

      <div v-if="!loggedIn" class="grid grid-cols-1 gap-3 pt-2">
        <RouterLink to="/login" class="button button-lg button-outline">Ingresar</RouterLink>
        <RouterLink to="/register" class="button button-lg button-primary">Crear cuenta</RouterLink>
      </div>
      <button v-else type="button" class="button button-lg button-block button-neutral text-red-700 hover:bg-red-50" @click="logout">Cerrar sesión</button>
    </div>
  </div>
</template>
