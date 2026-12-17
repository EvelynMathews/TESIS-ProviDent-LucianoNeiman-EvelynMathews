<script>
import { onTabReturn } from '../services/tab-refresh'
import { listPublishedNewsWithImages, clearPublishedNewsCache } from '../services/news'
import OrganicShapes from '../components/home/OrganicShapes.vue'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import NewsCard from '../components/news/NewsCard.vue'
import NewsletterSignup from '../components/news/NewsletterSignup.vue'

export default {
  name: 'News',
  components: { OrganicShapes, LoadingSpinner, NewsCard, NewsletterSignup },
  data() {
    return {
      news: [],
      loading: false,
      error: ''
    }
  },
  computed: {
    isEmpty() {
      return this.news.length === 0
    }
  },
  methods: {
    refresh() {
      clearPublishedNewsCache()
      this.load(true)
    },
    async load(silent = false) {
      try {
        this.loading = !silent
        this.error = ''
        this.news = await listPublishedNewsWithImages()
      } catch (error) {
        console.error('Error cargando noticias:', error)
        if (!silent) this.error = 'No se pudieron cargar las noticias. Intentá de nuevo más tarde.'
      } finally {
        this.loading = false
      }
    }
  },
  mounted() {
    this.load()
    this.stopRefresh = onTabReturn(this.refresh)
  },
  beforeUnmount() {
    this.stopRefresh()
  }
}
</script>

<template>
  <section class="page-decorated">
    <OrganicShapes variant="profile" :count="6" />

    <div class="page-wide-container">
      <header class="community-header">
        <p class="community-eyebrow">Mundo odontológico</p>
        <h1 class="community-title">Noticias y novedades</h1>
        <p class="community-lead">Materiales, eventos, capacitaciones y novedades de ProviDent para que estés siempre al día.</p>
      </header>

      <LoadingSpinner v-if="loading" message="Cargando noticias..." />
      <p v-else-if="error" class="text-center text-red-600">{{ error }}</p>
      <p v-else-if="isEmpty" class="text-center text-gray-600">Por ahora no hay noticias publicadas.</p>
      <div v-else class="news-grid rise-row-3">
        <NewsCard v-for="item in news" :key="item.id" :news="item" class="scroll-rise" />
      </div>

      <NewsletterSignup />
    </div>
  </section>
</template>
