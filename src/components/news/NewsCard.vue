<script>
import { formatLongDate } from '../../services/format'

const PLACEHOLDER = '/placeholder-news.svg'

export default {
  name: 'NewsCard',
  props: {
    news: { type: Object, required: true }
  },
  data() {
    return {
      failed: false
    }
  },
  computed: {
    path() {
      return `/noticias/${this.news.slug}`
    },
    image() {
      return this.failed || !this.news.image ? PLACEHOLDER : this.news.image
    },
    date() {
      return formatLongDate(this.news.published_at)
    }
  },
  methods: {
    onImageError() {
      this.failed = true
    }
  }
}
</script>

<template>
  <article class="news-card">
    <RouterLink :to="path" class="news-card-link">
      <img :src="image" :alt="news.imageAlt" loading="lazy" class="news-card-image" @error="onImageError" />
      <div class="p-4">
        <h2 class="news-card-title">{{ news.title }}</h2>
        <p class="text-sm text-gray-600 mb-3 line-clamp-2">{{ news.preview }}</p>
        <p class="text-xs text-gray-600 m-0"><time :datetime="news.published_at">{{ date }}</time></p>
      </div>
    </RouterLink>
  </article>
</template>
