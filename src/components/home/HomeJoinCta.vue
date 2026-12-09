<script>
export default {
  name: 'HomeJoinCta'
}
</script>

<template>
  <section class="py-12 relative z-10 bg-accent-soft">
    <div class="max-w-7xl mx-auto px-4 text-center">
      <h2 class="font-heading text-3xl font-bold mb-4 text-primary">Unite a la comunidad ProviDent</h2>
      <p class="text-xl mb-8 text-gray-700">
        Accedé a productos, servicios y proveedores de confianza en un solo lugar
      </p>
      <div class="flex flex-wrap gap-3 justify-center">
        <RouterLink to="/register" class="button button-lg button-hero px-8">Crear cuenta</RouterLink>
        <RouterLink to="/login" class="button button-lg button-hero-outline px-8">Iniciar sesión</RouterLink>
      </div>
    </div>
  </section>
</template>
