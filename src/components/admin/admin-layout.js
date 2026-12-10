/**
 * Barra superior del panel de administración: datos del admin, menú de usuario, menú en celular y cerrar sesión.
 */

import { subscribeToAuthStateChanges, logout } from '../../services/auth'
import Sidebar from './Sidebar.vue'

export default {
  name: 'AdminLayout',
  components: {
    Sidebar
  },
  data() {
    return {
      user: {
        id: null,
        email: null,
        username: null,
        avatar_url: null,
      },
      showUserMenu: false,
      showMobileMenu: false
    }
  },
  watch: {
    '$route.path'() {
      this.showMobileMenu = false
    }
  },
  computed: {
    displayName() {
      return this.user.username || 'Admin'
    },
    menuLabel() {
      return `Menú de ${this.displayName}`
    }
  },
  methods: {
    toggleMobileMenu() {
      this.showMobileMenu = !this.showMobileMenu
    },
    closeMobileMenu() {
      this.showMobileMenu = false
    },
    toggleUserMenu() {
      this.showUserMenu = !this.showUserMenu
    },
    closeUserMenu() {
      this.showUserMenu = false
    },
    handleClickOutside(event) {
      if (!event.target.closest('.user-menu-container')) this.closeUserMenu()
    },
    async handleLogout() {
      await logout()
      this.$router.push('/admin/login')
    }
  },
  mounted() {
    this.unsubscribe = subscribeToAuthStateChanges(newUserState => {
      this.user = newUserState
    })
    document.addEventListener('click', this.handleClickOutside)
  },
  beforeUnmount() {
    this.unsubscribe()
    document.removeEventListener('click', this.handleClickOutside)
  }
}
