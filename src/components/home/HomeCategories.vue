<script>
import CategoryIcon from '../CategoryIcon.vue'
import OrganicShapes from './OrganicShapes.vue'
import { catalogTypes } from '../../data/catalog'

export default {
  name: 'HomeCategories',
  components: { CategoryIcon, OrganicShapes },
  data() {
    return {
      categories: catalogTypes.map(c => ({ ...c, link: { path: '/productos', query: { tipo: c.slug } } }))
    }
  }
}
</script>

<template>
  <section class="py-12 relative overflow-hidden z-10 bg-secondary-wash">
    <OrganicShapes variant="category" :count="5" />

    <div class="max-w-7xl mx-auto px-4 relative z-10">
      <h2 class="font-heading text-2xl font-bold mb-6 text-primary">Categorías principales</h2>
      <div class="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-4 gap-4">
        <RouterLink v-for="category in categories" :key="category.id" :to="category.link" class="category-card">
          <div class="category-card-icon">
            <CategoryIcon :icon="category.icon" />
          </div>
          <h3 class="font-heading font-semibold text-gray-800 text-base sm:text-lg mb-1">{{ category.name }}</h3>
          <p class="text-xs sm:text-sm text-gray-600 m-0">{{ category.description }}</p>
        </RouterLink>
      </div>
    </div>
  </section>
</template>
