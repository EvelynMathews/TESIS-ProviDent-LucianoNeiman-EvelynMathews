<script>
/** Carrito del navbar: en escritorio abre el mini carrito; en celular lleva a /carrito. */
import MiniCart from '../MiniCart.vue'
import { countLabel } from '../../services/format'

export default {
  name: 'CartButton',
  components: { MiniCart },
  props: {
    count: { type: Number, default: 0 },
    open: { type: Boolean, default: false },
    loggedIn: { type: Boolean, default: false }
  },
  emits: ['toggle', 'close'],
  computed: {
    badge() {
      return this.count > 99 ? '99+' : this.count
    },
    countText() {
      return `Carrito: ${countLabel(this.count, 'artículo', 'artículos')}`
    },
    buttonLabel() {
      return this.count ? this.countText : 'Carrito vacío'
    },
    linkLabel() {
      return this.count ? this.countText : 'Carrito'
    }
  },
  methods: {
    toggle() {
      this.$emit('toggle')
    },
    close() {
      this.$emit('close')
    }
  }
}
</script>

<template>
  <div class="relative">
    <button type="button" class="icon-button hidden md:inline-flex" :aria-expanded="open" aria-haspopup="true" aria-controls="mini-cart"
      :aria-label="buttonLabel" @click="toggle">
      <svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 3h2l.4 2M7 13h10l4-8H5.4M7 13L5.4 5M7 13l-2.293 2.293c-.63.63-.184 1.707.707 1.707H17m0 0a2 2 0 100 4 2 2 0 000-4zm-8 2a2 2 0 11-4 0 2 2 0 014 0z"></path>
      </svg>
      <span v-if="count" aria-hidden="true" class="cart-badge">{{ badge }}</span>
    </button>
    <RouterLink to="/carrito" class="icon-button inline-flex md:hidden" :aria-label="linkLabel">
      <svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 3h2l.4 2M7 13h10l4-8H5.4M7 13L5.4 5M7 13l-2.293 2.293c-.63.63-.184 1.707.707 1.707H17m0 0a2 2 0 100 4 2 2 0 000-4zm-8 2a2 2 0 11-4 0 2 2 0 014 0z"></path>
      </svg>
      <span v-if="count" aria-hidden="true" class="cart-badge">{{ badge }}</span>
    </RouterLink>
    <MiniCart v-if="open" id="mini-cart" :logged-in="loggedIn" @close="close" />
  </div>
</template>
