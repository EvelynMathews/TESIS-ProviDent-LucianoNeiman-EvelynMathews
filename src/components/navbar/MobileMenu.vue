<script>
/**
 * Menú desplegable del celular, agrupado por lo que la persona quiere hacer: explorar, su cuenta o vender.
 * "Vender" es un <details> nativo: se abre y cierra sin JavaScript y arranca abierto si estás en una de sus páginas.
 */
import NavSearch from './NavSearch.vue'
import { EXPLORE_LINKS, accountLinksFor, sellLinksFor, isInside } from './menu-links'

export default {
  name: 'MobileMenu',
  components: { NavSearch },
  props: {
    open: { type: Boolean, default: false },
    loggedIn: { type: Boolean, default: false },
    isSeller: { type: Boolean, default: false },
    isAdmin: { type: Boolean, default: false },
    search: { type: String, default: '' }
  },
  emits: ['update:search', 'submit-search', 'logout'],
  data() {
    return {
      exploreLinks: EXPLORE_LINKS
    }
  },
  computed: {
    menuClass() {
      return { hidden: !this.open }
    },
    accountLinks() {
      return accountLinksFor(this.isAdmin)
    },
    sellLinks() {
      return sellLinksFor({ loggedIn: this.loggedIn, isSeller: this.isSeller })
    },
    sellOpen() {
      return this.sellLinks.some(link => isInside(this.$route.path, link.to))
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
    linkClass(link) {
      return { 'mobile-link-highlight': link.highlight }
    },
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
    <div class="mobile-menu-inner">
      <NavSearch v-model="query" input-id="mobile-search" large @search="submitSearch" />

      <nav aria-label="Menú">
        <p id="mobile-explore" class="mobile-section-title">Explorar</p>
        <ul class="mobile-list" aria-labelledby="mobile-explore">
          <li v-for="link in exploreLinks" :key="link.to">
            <RouterLink :to="link.to" class="mobile-link" active-class="mobile-link-active">{{ link.label }}</RouterLink>
          </li>
        </ul>

        <template v-if="loggedIn">
          <p id="mobile-account" class="mobile-section-title">Mi cuenta</p>
          <ul class="mobile-list" aria-labelledby="mobile-account">
            <li v-for="link in accountLinks" :key="link.to">
              <RouterLink :to="link.to" class="mobile-link" :class="linkClass(link)" active-class="mobile-link-active">{{ link.label }}</RouterLink>
            </li>
          </ul>
        </template>

        <details class="mobile-group" :open="sellOpen">
          <summary class="mobile-group-toggle">
            Vender
            <svg class="mobile-group-icon" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24" aria-hidden="true">
              <path stroke-linecap="round" stroke-linejoin="round" d="M19 9l-7 7-7-7" />
            </svg>
          </summary>
          <ul class="mobile-list mobile-group-list">
            <li v-for="link in sellLinks" :key="link.label">
              <RouterLink :to="link.to" class="mobile-link" active-class="mobile-link-active">{{ link.label }}</RouterLink>
            </li>
          </ul>
        </details>

        <ul class="mobile-list mobile-list-last">
          <li><RouterLink to="/soporte" class="mobile-link" active-class="mobile-link-active">Soporte</RouterLink></li>
        </ul>
      </nav>

      <div v-if="!loggedIn" class="mobile-auth-buttons">
        <RouterLink to="/login" class="button button-lg button-outline">Ingresar</RouterLink>
        <RouterLink to="/register" class="button button-lg button-primary">Crear cuenta</RouterLink>
      </div>
      <button v-else type="button" class="button button-lg button-block button-neutral mobile-logout" @click="logout">Cerrar sesión</button>
    </div>
  </div>
</template>
