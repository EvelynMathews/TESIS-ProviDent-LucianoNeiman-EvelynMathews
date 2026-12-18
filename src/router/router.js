/**
 * Rutas de la app. Las páginas se cargan bajo demanda; las privadas piden sesión y las de /admin usan `requireAdmin`.
 */

import { nextTick } from "vue"
import { createRouter, createWebHistory } from "vue-router"
import { supabase } from "../services/supabase"
import { requireAdmin } from "../middleware/admin"
import Home from "../pages/Home.vue"

const routes = [
  { path: '/',                        name: 'Home',                       component: Home,                                            meta: { title: 'Marketplace odontológico' } },
  { path: '/login',                   name: 'Login',                      component: () => import('../pages/Login.vue'),              meta: { title: 'Iniciar sesión' } },
  { path: '/register',                name: 'Register',                   component: () => import('../pages/Register.vue'),           meta: { title: 'Crear cuenta' } },
  { path: '/auth/callback',           name: 'AuthCallback',               component: () => import('../pages/AuthCallback.vue'),       meta: { title: 'Confirmando cuenta' } },
  { path: '/mi-perfil',               name: 'MyProfile',                  component: () => import('../pages/MyProfile.vue'),          meta: { requiresAuth: true, title: 'Mi perfil' } },
  { path: '/mi-perfil/editar',        name: 'MyProfileEdit',              component: () => import('../pages/MyProfileEdit.vue'),      meta: { requiresAuth: true, title: 'Editar perfil' } },
  { path: '/usuario/:id',             name: 'UserProfile',                component: () => import('../pages/UserProfile.vue'),        meta: { title: 'Perfil del vendedor' } },
  { path: '/planes',                  name: 'Plans',                      component: () => import('../pages/Plans.vue'),              meta: { title: 'Planes para vendedores' } },
  { path: '/nosotros',                name: 'About',                      component: () => import('../pages/About.vue'),              meta: { title: 'Nosotros' } },
  { path: '/soporte',                 name: 'Support',                    component: () => import('../pages/Support.vue'),            meta: { title: 'Soporte' } },
  { path: '/chat',                    redirect: '/soporte' },
  { path: '/productos',               name: 'Products',                   component: () => import('../pages/Products.vue'),           meta: { title: 'Catálogo' } },
  { path: '/productos/:id',           name: 'ProductDetail',              component: () => import('../pages/ProductDetail.vue'),      meta: { title: 'Detalle del producto' } },
  { path: '/productos/:id/editar',    name: 'ProductEdit',                component: () => import('../pages/ProductEdit.vue'),        meta: { requiresAuth: true, title: 'Editar publicación' } },
  { path: '/servicios',               redirect: { path: '/productos', query: { tipo: 'servicios' } } },
  { path: '/servicios/:id',           redirect: to => `/productos/${to.params.id}` },
  { path: '/clasificados',            name: 'Classifieds',                component: () => import('../pages/Classifieds.vue'),        meta: { title: 'Clasificados de empleo' } },
  { path: '/noticias',                name: 'News',                       component: () => import('../pages/News.vue'),               meta: { title: 'Noticias y novedades' } },
  { path: '/newsletter/baja',         name: 'NewsletterUnsubscribe',      component: () => import('../pages/NewsletterUnsubscribe.vue'), meta: { title: 'Darme de baja del newsletter' } },
  { path: '/noticias/:slug',          name: 'NewsDetail',                 component: () => import('../pages/NewsDetail.vue'),         meta: { title: 'Noticias' } },
  { path: '/carrito',                 name: 'Cart',                       component: () => import('../pages/Cart.vue'),               meta: { title: 'Mi carrito' } },
  { path: '/checkout',                name: 'Checkout',                   component: () => import('../pages/Checkout.vue'),           meta: { requiresAuth: true, title: 'Finalizar compra' } },
  { path: '/pago/resultado',          name: 'PaymentResult',              component: () => import('../pages/PaymentResult.vue'),      meta: { requiresAuth: true, title: 'Resultado del pago' } },
  { path: '/mis-compras',             name: 'MyOrders',                   component: () => import('../pages/MyOrders.vue'),           meta: { requiresAuth: true, title: 'Mis compras' } },
  { path: '/mis-compras/:id',         name: 'OrderDetail',                component: () => import('../pages/OrderDetail.vue'),        meta: { requiresAuth: true, title: 'Detalle de compra' } },
  { path: '/mis-ventas',              name: 'MySales',                    component: () => import('../pages/MySales.vue'),            meta: { requiresAuth: true, title: 'Mis ventas' } },
  { path: '/publicar',                name: 'Publish',                    component: () => import('../pages/Publish.vue'),            meta: { requiresAuth: true, title: 'Publicar' } },
  { path: '/mis-productos',           name: 'MyProducts',                 component: () => import('../pages/MyProducts.vue'),         meta: { requiresAuth: true, title: 'Mis publicaciones' } },
  { path: '/seller-setup',            name: 'SellerSetup',                component: () => import('../pages/SellerSetup.vue'),        meta: { requiresAuth: true, title: 'Configurar ventas' } },
  { path: '/metodos-envio/:id',       name: 'ShippingMethodEdit',         component: () => import('../pages/ShippingMethodEdit.vue'), meta: { requiresAuth: true, title: 'Método de envío' } },
  { path: '/terminos',                name: 'Terms',                      component: () => import('../pages/Terms.vue'),              meta: { title: 'Términos y condiciones' } },
  { path: '/privacidad',              name: 'Privacy',                    component: () => import('../pages/Privacy.vue'),            meta: { title: 'Política de privacidad' } },
  { path: '/admin/login',             name: 'AdminLogin',                 component: () => import('../pages/admin/Login.vue'),        meta: { title: 'Administración' } },
  { path: '/admin',                   redirect: '/admin/dashboard' },
  { path: '/admin/dashboard',         name: 'AdminDashboard',             component: () => import('../pages/admin/Dashboard.vue'),    beforeEnter: requireAdmin, meta: { title: 'Panel de administración' } },
  { path: '/admin/products',          name: 'AdminProducts',              component: () => import('../pages/admin/Products.vue'),     beforeEnter: requireAdmin, meta: { title: 'Productos · Admin' } },
  { path: '/admin/products/:id/edit', name: 'AdminProductEdit',           component: () => import('../pages/admin/ProductEdit.vue'),  beforeEnter: requireAdmin, meta: { title: 'Editar producto · Admin' } },
  { path: '/admin/users',             name: 'AdminUsers',                 component: () => import('../pages/admin/Users.vue'),        beforeEnter: requireAdmin, meta: { title: 'Usuarios · Admin' } },
  { path: '/admin/users/:id/edit',    name: 'AdminUserEdit',              component: () => import('../pages/admin/UserEdit.vue'),     beforeEnter: requireAdmin, meta: { title: 'Editar usuario · Admin' } },
  { path: '/admin/classifieds',       name: 'AdminClassifieds',           component: () => import('../pages/admin/Classifieds.vue'),  beforeEnter: requireAdmin, meta: { title: 'Anuncios de empleo · Admin' } },
  { path: '/admin/classifieds/new',   name: 'AdminClassifiedNew',         component: () => import('../pages/admin/ClassifiedEdit.vue'), beforeEnter: requireAdmin, meta: { title: 'Nuevo anuncio · Admin' } },
  { path: '/admin/classifieds/:id/edit', name: 'AdminClassifiedEdit',     component: () => import('../pages/admin/ClassifiedEdit.vue'), beforeEnter: requireAdmin, meta: { title: 'Editar anuncio · Admin' } },
  { path: '/admin/news',              name: 'AdminNews',                  component: () => import('../pages/admin/News.vue'),         beforeEnter: requireAdmin, meta: { title: 'Noticias · Admin' } },
  { path: '/admin/news/new',          name: 'AdminNewsNew',               component: () => import('../pages/admin/NewsEdit.vue'),     beforeEnter: requireAdmin, meta: { title: 'Nueva noticia · Admin' } },
  { path: '/admin/news/:id/edit',     name: 'AdminNewsEdit',              component: () => import('../pages/admin/NewsEdit.vue'),     beforeEnter: requireAdmin, meta: { title: 'Editar noticia · Admin' } },
  { path: '/admin/newsletter',        name: 'AdminNewsletter',            component: () => import('../pages/admin/Newsletter.vue'),   beforeEnter: requireAdmin, meta: { title: 'Newsletter · Admin' } },
  { path: '/admin/newsletter/enviar', name: 'AdminNewsletterSend',        component: () => import('../pages/admin/NewsletterSend.vue'), beforeEnter: requireAdmin, meta: { title: 'Escribir newsletter · Admin' } },
  { path: '/admin/liquidaciones',     name: 'AdminSettlements',           component: () => import('../pages/admin/Settlements.vue'),  beforeEnter: requireAdmin, meta: { title: 'Liquidaciones · Admin' } },
  { path: '/admin/profile',           name: 'AdminProfile',               component: () => import('../pages/admin/Profile.vue'),      beforeEnter: requireAdmin, meta: { title: 'Perfil · Admin' } },
  { path: '/:pathMatch(.*)*',         name: 'NotFound',                   component: () => import('../pages/NotFound.vue'),           meta: { title: 'Página no encontrada' } },
]


const router = createRouter({
  history: createWebHistory(),
  routes,
  // Al navegar a otra página se arranca desde arriba; "Atrás" recupera la posición previa.
  scrollBehavior(to, from, savedPosition) {
    if (to.hash) return { el: to.hash, top: 96, behavior: 'smooth' }
    if (savedPosition) return savedPosition
    if (to.path === from.path) return false
    if (to.name === from.name) return { top: 0, behavior: 'smooth' }
    return { top: 0 }
  },
})

router.beforeEach(async (to) => {
  if (to.meta.requiresAuth) {
    // Sesión local: rápida y sin pedido de red. Los datos igual están protegidos por RLS en Supabase.
    const { data } = await supabase.auth.getSession()
    if (!data?.session?.user) {
      return { path: '/login', query: { redirect: to.fullPath } }
    }
  }
})

router.afterEach((to, from) => {
  const title = to.meta?.title
  document.title = title ? `${title} · ProviDent` : 'ProviDent · Marketplace odontológico'

  // Al pasar a otra página el foco va al contenido, así el lector de pantalla anuncia la página nueva.
  // No pasa al cambiar solo los filtros (?tipo=), para no sacar al usuario de lo que estaba usando.
  if (from.matched.length && to.path !== from.path) {
    nextTick(() => document.getElementById('main-content')?.focus({ preventScroll: true }))
  }
})

export default router
