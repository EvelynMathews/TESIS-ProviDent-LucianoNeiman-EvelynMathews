<script>
export default {
  name: 'HomeBanner',
  props: {
    id: { type: String, required: true },
    tone: { type: String, default: 'primary' },
    eyebrow: { type: String, default: '' },
    title: { type: String, required: true },
    text: { type: String, default: '' },
    cta: { type: String, required: true },
    to: { type: String, required: true },
    image: { type: String, required: true },
    reversed: { type: Boolean, default: false }
  },
  computed: {
    titleId() {
      return `banner-${this.id}`
    },
    bannerClass() {
      return [`promo-banner-${this.tone}`, { 'promo-banner-reversed': this.reversed }]
    }
  }
}
</script>

<template>
  <section class="promo-banner" :class="bannerClass" :aria-labelledby="titleId">
    <div class="promo-banner-content">
      <p v-if="eyebrow" class="promo-banner-eyebrow">{{ eyebrow }}</p>
      <h2 :id="titleId" class="promo-banner-title">{{ title }}</h2>
      <p v-if="text" class="promo-banner-text">{{ text }}</p>
      <RouterLink :to="to" class="button button-lg promo-banner-button">
        {{ cta }}
        <svg class="w-5 h-5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24" aria-hidden="true">
          <path stroke-linecap="round" stroke-linejoin="round" d="M13 7l5 5-5 5M6 12h12" />
        </svg>
      </RouterLink>
    </div>
    <div class="promo-banner-media">
      <img :src="image" alt="" class="promo-banner-image scroll-rise-slow" width="560" height="420" loading="lazy" />
    </div>
  </section>
</template>
