<script>
/** Pantalla final de Publicar, cuando la publicación ya se creó. */
export default {
  name: 'PublishSuccess',
  props: {
    isProduct: { type: Boolean, default: true }
  },
  emits: ['restart']
}
</script>

<template>
  <div class="text-center py-12">
    <div class="w-24 h-24 mx-auto mb-6 rounded-full flex items-center justify-center shadow-lg bg-linear-135 from-primary to-secondary">
      <svg class="w-12 h-12 text-white" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
        <path fill-rule="evenodd"
          d="M16.707 5.293a1 1 0 010 1.414l-8 8a1 1 0 01-1.414 0l-4-4a1 1 0 011.414-1.414L8 12.586l7.293-7.293a1 1 0 011.414 0z"
          clip-rule="evenodd"></path>
      </svg>
    </div>

    <h1 class="font-heading text-3xl font-bold text-gray-800 mb-3">Publicación creada con éxito</h1>
    <p class="text-gray-600 mb-8 max-w-md mx-auto">
      Tu {{ isProduct ? 'producto' : 'servicio' }} ya está visible en el catálogo de ProviDent.
    </p>

    <div class="flex flex-col sm:flex-row gap-4 justify-center max-w-md mx-auto">
      <RouterLink to="/mis-productos"
        class="px-6 py-3 border-2 font-semibold rounded-lg transition hover:bg-gray-50 text-center text-primary border-primary">
        Ver mis publicaciones
      </RouterLink>
      <button @click="$emit('restart')" type="button"
        class="px-6 py-3 text-white font-semibold rounded-lg transition bg-secondary-700 hover:bg-secondary-800">
        Crear otra publicación
      </button>
    </div>

    <p class="mt-8 text-sm text-gray-600">
      Tip: los compradores confían más en perfiles completos.
      <RouterLink to="/mi-perfil/editar" class="font-semibold text-primary-700 underline">Completá tu perfil</RouterLink>
    </p>
  </div>
</template>
