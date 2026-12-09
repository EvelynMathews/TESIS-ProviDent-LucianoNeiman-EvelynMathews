<script>
/** Pantalla final de Publicar, cuando la publicación ya se creó. */
export default {
  name: 'PublishSuccess',
  props: {
    isProduct: { type: Boolean, default: true }
  },
  emits: ['restart'],
  computed: {
    message() {
      const what = this.isProduct ? 'producto' : 'servicio'
      return `Tu ${what} ya está visible en el catálogo de ProviDent.`
    }
  },
  methods: {
    restart() {
      this.$emit('restart')
    }
  }
}
</script>

<template>
  <div class="text-center py-12">
    <div class="publish-hero-icon w-24 h-24 mb-6 shadow-lg">
      <svg class="w-12 h-12 text-white" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
        <path fill-rule="evenodd"
          d="M16.707 5.293a1 1 0 010 1.414l-8 8a1 1 0 01-1.414 0l-4-4a1 1 0 011.414-1.414L8 12.586l7.293-7.293a1 1 0 011.414 0z"
          clip-rule="evenodd"></path>
      </svg>
    </div>

    <h1 class="font-heading text-3xl font-bold text-gray-800 mb-3">Publicación creada con éxito</h1>
    <p class="text-gray-600 mb-8 max-w-md mx-auto">{{ message }}</p>

    <div class="flex flex-col sm:flex-row gap-4 justify-center max-w-md mx-auto">
      <RouterLink to="/mis-productos" class="button button-lg button-outline">Ver mis publicaciones</RouterLink>
      <button type="button" class="button button-lg button-secondary" @click="restart">Crear otra publicación</button>
    </div>

    <p class="mt-8 text-sm text-gray-600">
      Tip: los compradores confían más en perfiles completos.
      <RouterLink to="/mi-perfil/editar" class="font-semibold text-primary-700 underline">Completá tu perfil</RouterLink>
    </p>
  </div>
</template>
