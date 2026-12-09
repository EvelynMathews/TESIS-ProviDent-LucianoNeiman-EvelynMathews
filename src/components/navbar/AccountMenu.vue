<script>
/** Botón con el avatar del usuario y su menú desplegable (escritorio). */
export default {
  name: 'AccountMenu',
  props: {
    user: { type: Object, required: true },
    avatarUrl: { type: String, default: null },
    isSeller: { type: Boolean, default: false },
    isAdmin: { type: Boolean, default: false },
    open: { type: Boolean, default: false }
  },
  emits: ['toggle', 'logout'],
  data() {
    return { avatarFailed: false }
  },
  computed: {
    avatar() {
      return this.avatarFailed ? null : this.avatarUrl
    },
    initials() {
      const name = this.user?.username || this.user?.email || ''
      const parts = String(name).trim().split(/\s+/)
      return ((parts[0]?.[0] || '') + (parts[1]?.[0] || '')).toUpperCase() || '?'
    },
    firstName() {
      return (this.user?.first_name || this.user?.username || '').split(' ')[0] || 'Mi cuenta'
    },
    arrowClass() {
      return { 'rotate-180': this.open }
    },
    planLabel() {
      return this.isSeller ? 'Mi plan' : 'Planes para vendedores'
    }
  },
  watch: {
    avatarUrl() {
      this.avatarFailed = false
    }
  },
  methods: {
    toggle() {
      this.$emit('toggle')
    },
    logout() {
      this.$emit('logout')
    },
    onAvatarError() {
      this.avatarFailed = true
    }
  }
}
</script>

<template>
  <div class="relative hidden md:block">
    <button type="button" class="account-button" :aria-expanded="open" aria-haspopup="menu" aria-controls="account-menu" @click="toggle">
      <span class="account-avatar">
        <img v-if="avatar" :src="avatar" alt="" class="w-full h-full object-cover" @error="onAvatarError" />
        <span v-else aria-hidden="true">{{ initials }}</span>
      </span>
      <span class="text-sm font-medium text-gray-800 max-w-[8rem] truncate">{{ firstName }}</span>
      <svg class="w-4 h-4 text-gray-500 transition-transform" :class="arrowClass" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7" />
      </svg>
    </button>
    <div v-if="open" id="account-menu" role="menu" class="account-menu">
      <p v-if="user.email" class="account-menu-email">{{ user.email }}</p>
      <RouterLink v-if="isAdmin" role="menuitem" to="/admin/dashboard" class="account-menu-item account-menu-admin">
        <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
          <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 5h6v6H4zM14 5h6v4h-6zM14 13h6v6h-6zM4 15h6v4H4z" />
        </svg>
        Panel de administración
      </RouterLink>
      <RouterLink role="menuitem" to="/mi-perfil" class="account-menu-item">Mi perfil</RouterLink>
      <RouterLink role="menuitem" to="/mis-compras" class="account-menu-item">Mis compras</RouterLink>
      <RouterLink role="menuitem" to="/carrito" class="account-menu-item">Mi carrito</RouterLink>
      <template v-if="isSeller">
        <RouterLink role="menuitem" to="/mis-ventas" class="account-menu-item">Mis ventas</RouterLink>
        <RouterLink role="menuitem" to="/mis-productos" class="account-menu-item">Mis publicaciones</RouterLink>
        <RouterLink role="menuitem" to="/seller-setup" class="account-menu-item">Métodos de envío</RouterLink>
      </template>
      <RouterLink v-else role="menuitem" to="/seller-setup" class="account-menu-item">Empezar a vender</RouterLink>
      <RouterLink role="menuitem" to="/planes" class="account-menu-item">{{ planLabel }}</RouterLink>
      <RouterLink role="menuitem" to="/soporte" class="account-menu-item lg:hidden">Soporte</RouterLink>
      <button role="menuitem" type="button" class="account-menu-item account-menu-logout" @click="logout">Cerrar sesión</button>
    </div>
  </div>
</template>
