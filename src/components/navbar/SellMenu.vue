<script>
/** Botón "Vender" de la barra (escritorio) con su menú: los mismos links que el grupo Vender del celular. */
import { isInside } from './menu-links'

export default {
  name: 'SellMenu',
  props: {
    links: { type: Array, required: true },
    open: { type: Boolean, default: false }
  },
  emits: ['toggle'],
  computed: {
    buttonClass() {
      return { 'nav-link-active': this.links.some(link => isInside(this.$route.path, link.to)) }
    },
    arrowClass() {
      return { 'rotate-180': this.open }
    }
  },
  methods: {
    toggle() {
      this.$emit('toggle')
    }
  }
}
</script>

<template>
  <div class="relative">
    <button type="button" class="nav-link nav-dropdown-button" :class="buttonClass" :aria-expanded="open" aria-haspopup="menu"
      aria-controls="sell-menu" @click="toggle">
      Vender
      <svg class="nav-dropdown-arrow" :class="arrowClass" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" d="M19 9l-7 7-7-7" />
      </svg>
    </button>
    <div v-if="open" id="sell-menu" role="menu" class="account-menu">
      <RouterLink v-for="link in links" :key="link.label" role="menuitem" :to="link.to" class="account-menu-item">{{ link.label }}</RouterLink>
    </div>
  </div>
</template>
