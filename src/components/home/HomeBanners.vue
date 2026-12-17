<script>
import HomeBanner from './HomeBanner.vue'
import { HOME_BANNERS } from '../../data/home-banners'

export default {
  name: 'HomeBanners',
  components: { HomeBanner },
  data() {
    return {
      banners: HOME_BANNERS
    }
  },
  methods: {
    isReversed(index) {
      return index % 2 === 1
    }
  }
}
</script>

<template>
  <div class="promo-banners">
    <HomeBanner v-for="(banner, index) in banners" :key="banner.id" v-bind="banner" :reversed="isReversed(index)" />
  </div>
</template>
