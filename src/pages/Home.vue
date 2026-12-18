<script>
/**
 * Portada del marketplace. Cada sección es un componente de `components/home/`
 * y las que muestran datos (productos y servicios) los cargan solas.
 * La página solo sigue la sesión para decidir qué llamadas a la acción mostrar.
 */
import { subscribeToAuthStateChanges } from '../services/auth'
import { isCurrentUserSeller } from '../services/sellers'
import OrganicShapes from '../components/home/OrganicShapes.vue'
import HomeHero from '../components/home/HomeHero.vue'
import HomeCategories from '../components/home/HomeCategories.vue'
import HomeAbout from '../components/home/HomeAbout.vue'
import HomeFeaturedProducts from '../components/home/HomeFeaturedProducts.vue'
import HomeFeaturedServices from '../components/home/HomeFeaturedServices.vue'
import HomeSellCta from '../components/home/HomeSellCta.vue'
import HomePlans from '../components/home/HomePlans.vue'
import HomeBanners from '../components/home/HomeBanners.vue'
import HomeJoinCta from '../components/home/HomeJoinCta.vue'
import HomeNetwork from '../components/home/HomeNetwork.vue'

export default {
  name: 'Home',
  components: {
    OrganicShapes,
    HomeHero,
    HomeCategories,
    HomeAbout,
    HomeFeaturedProducts,
    HomeFeaturedServices,
    HomeSellCta,
    HomePlans,
    HomeBanners,
    HomeJoinCta,
    HomeNetwork
  },
  data() {
    return {
      user: {
        id: null,
        email: null,
        username: null,
        avatar_url: null,
      },
      isSeller: false
    }
  },
  computed: {
    loggedIn() {
      return !!this.user.id
    },
    showSellCta() {
      return this.loggedIn && !this.isSeller
    }
  },
  mounted() {
    this.unsubscribe = subscribeToAuthStateChanges(async newUserState => {
      const changed = newUserState.id !== this.user.id
      this.user = newUserState
      if (changed) this.isSeller = newUserState.id ? await isCurrentUserSeller() : false
    })
  },
  beforeUnmount() {
    this.unsubscribe()
  }
}
</script>

<template>
  <div class="min-h-screen relative overflow-clip bg-surface">
    <OrganicShapes :count="6" />
    <div class="organic-shape-footer organic-shape-footer-1"></div>
    <div class="organic-shape-footer organic-shape-footer-2"></div>

    <HomeHero :logged-in="loggedIn" />
    <HomeCategories />
    <HomeAbout :logged-in="loggedIn" />
    <HomeFeaturedProducts :logged-in="loggedIn" />
    <HomeFeaturedServices />
    <HomeSellCta v-if="showSellCta" />
    <HomePlans :logged-in="loggedIn" />
    <HomeBanners />
    <HomeJoinCta v-if="!loggedIn" />
    <HomeNetwork />
  </div>
</template>
