<script>
import { onTabReturn } from '../services/tab-refresh'
import { clearCache } from '../services/cache'
import { listActiveClassifieds } from '../services/classifieds'
import OrganicShapes from '../components/home/OrganicShapes.vue'
import LoadingSpinner from '../components/LoadingSpinner.vue'
import ClassifiedModal from '../components/ClassifiedModal.vue'
import ClassifiedCard from '../components/classifieds/ClassifiedCard.vue'
import ClassifiedsPublishCta from '../components/classifieds/ClassifiedsPublishCta.vue'
import { lookFor } from '../components/classifieds/classified-looks'

export default {
  name: 'Classifieds',
  components: { OrganicShapes, LoadingSpinner, ClassifiedModal, ClassifiedCard, ClassifiedsPublishCta },
  data() {
    return {
      classifieds: [],
      loading: false,
      error: '',
      selectedAd: null
    }
  },
  computed: {
    isEmpty() {
      return this.classifieds.length === 0
    },
    modalAccent() {
      return this.selectedAd ? lookFor(this.selectedAd.index).modal : ''
    }
  },
  methods: {
    lookFor,
    refresh() {
      clearCache('classifieds:active')
      this.load(true)
    },
    async load(silent = false) {
      try {
        this.loading = !silent
        this.error = ''
        this.classifieds = await listActiveClassifieds()
      } catch (error) {
        console.error('Error cargando clasificados:', error)
        if (!silent) this.error = 'No se pudieron cargar los avisos. Intentá de nuevo más tarde.'
      } finally {
        this.loading = false
      }
    },
    open(ad, index) {
      this.selectedAd = { ad, index }
    },
    close() {
      this.selectedAd = null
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
        <p class="community-eyebrow">Empleo odontológico</p>
        <h1 class="community-title">Clasificados</h1>
        <p class="community-lead">Oportunidades laborales en consultorios, clínicas y laboratorios dentales.</p>
      </header>

      <section class="classifieds-board" aria-labelledby="classifieds-list-title">
        <h2 id="classifieds-list-title" class="community-section-title">Avisos publicados</h2>
        <LoadingSpinner v-if="loading" message="Cargando avisos..." />
        <p v-else-if="error" class="text-center text-red-600">{{ error }}</p>
        <p v-else-if="isEmpty" class="text-center text-gray-600">Por ahora no hay avisos publicados.</p>
        <div v-else class="community-grid rise-row-3">
          <ClassifiedCard v-for="(ad, index) in classifieds" :key="ad.id" :ad="ad" :look="lookFor(index)" class="scroll-rise" @open="open(ad, index)" />
        </div>
      </section>

      <ClassifiedsPublishCta />
    </div>

    <ClassifiedModal v-if="selectedAd" :ad="selectedAd.ad" :accent-class="modalAccent" @close="close" />
  </section>
</template>
