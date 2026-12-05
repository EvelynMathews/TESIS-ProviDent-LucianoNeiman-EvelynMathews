<!--
 * Componente raíz de la aplicación Vue.
 * Propósito: Determinar el layout principal de la aplicación:
 * un layout estándar (con Navbar y Footer) para las rutas públicas/de usuario,
 * y un layout simple (solo RouterView) para las rutas de administración,
 * permitiendo que el AdminLayout controle su propia navegación.
 * Funcionamiento: Utiliza la propiedad computada `isAdminRoute` para verificar
 * si la ruta actual comienza con '/admin' y renderiza condicionalmente la estructura.
 /-->

<script>
import Footer from './components/Footer.vue';
import Navbar from './components/Navbar.vue';
import ToastContainer from './components/ToastContainer.vue';
import WhatsAppButton from './components/WhatsAppButton.vue';
import PendingOrderNotice from './components/PendingOrderNotice.vue';

export default {
  name: 'App',
  components: { Navbar, Footer, ToastContainer, WhatsAppButton, PendingOrderNotice },
  computed: {
    isAdminRoute() {
      return this.$route.path.startsWith('/admin')
    }
  }
}
</script>

<template>
  <div v-if="isAdminRoute" class="min-h-screen min-w-0">
    <RouterView />
  </div>
  <div v-else class="min-h-screen min-w-0 bg-gray-50 flex flex-col">
    <a href="#main-content" class="skip-link">Saltar al contenido</a>
    <header>
      <Navbar />
    </header>
    <main id="main-content" tabindex="-1" class="flex-1 pt-16 outline-none">
      <PendingOrderNotice />
      <RouterView />
    </main>
    <Footer />
    <WhatsAppButton />
  </div>
  <ToastContainer />
</template>
