<script>
/**
 * Página 404: se muestra cuando la URL no coincide con ninguna ruta.
 * Ofrece caminos claros para seguir navegando en lugar de una pantalla vacía.
 */
export default {
    name: 'NotFound',
}
</script>

<template>
    <section class="not-found">
        <div class="max-w-lg text-center">
            <p class="font-heading text-7xl font-extrabold text-primary-200 mb-2" aria-hidden="true">404</p>
            <h1 class="font-heading text-3xl font-bold text-gray-800">No encontramos esta página</h1>
            <p class="text-gray-600 mb-8">
                Puede que el enlace esté roto o que la página se haya movido. Probá buscar en el catálogo o volvé al inicio.
            </p>
            <div class="flex flex-col sm:flex-row gap-3 justify-center">
                <RouterLink to="/productos" class="button button-lg button-primary shadow-sm">Ver catálogo</RouterLink>
                <RouterLink to="/" class="button button-lg button-outline">Ir al inicio</RouterLink>
            </div>
        </div>
    </section>
</template>
