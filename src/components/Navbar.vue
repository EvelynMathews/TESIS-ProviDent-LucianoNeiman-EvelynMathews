<script>
/**
 * Componente de la barra de navegación superior.
 * Propósito: Proporcionar navegación principal, búsqueda, un indicador del carrito de compras y
 * acceso a la cuenta (login/registro vs. menú de usuario) según el estado de autenticación.
 * Funcionamiento: Se suscribe a los cambios de estado de autenticación (`subscribeToAuthStateChanges`)
 * para actualizar dinámicamente los enlaces. Muestra el conteo del carrito (`cartCount`)
 * y enlaces específicos para vendedores (`isSeller`) y para administradores (`isAdmin`, acceso al panel). Los menús desplegables se cierran al
 * navegar, al hacer clic afuera o con la tecla Escape.
 */
import { logout, subscribeToAuthStateChanges } from '../services/auth';
import { isCurrentUserSeller } from '../services/sellers';
import { isAdmin } from '../services/admin';
import { getCartCount, syncCartWithSupabase } from '../services/cart';
import { avatarPublicUrl } from '../services/user-profiles';
import { supabase } from '../services/supabase';
import BrandLogo from './BrandLogo.vue';
import NavSearch from './navbar/NavSearch.vue';
import AccountMenu from './navbar/AccountMenu.vue';
import CartButton from './navbar/CartButton.vue';
import MobileMenu from './navbar/MobileMenu.vue';

export default {
    name: 'Navbar',
    components: {
        BrandLogo,
        NavSearch,
        AccountMenu,
        CartButton,
        MobileMenu
    },
    data() {
        return {
            user: {
                id: null,
                email: null,
                username: null,
                avatar_url: null,
            },
            avatarUrl: null,
            mobileMenuOpen: false,
            accountMenuOpen: false,
            isSeller: false,
            isAdmin: false,
            showMiniCart: false,
            searchQuery: '',
            lastUserId: undefined,
        };
    },
    computed: {
        cartCount() {
            return getCartCount();
        },
        loggedIn() {
            return Boolean(this.user.id)
        },
        showPublish() {
            return this.loggedIn && this.isSeller
        },
        menuButtonLabel() {
            return this.mobileMenuOpen ? 'Cerrar menú' : 'Abrir menú'
        }
    },
    watch: {
        '$route.fullPath'() {
            this.closeAll()
        },
        '$route.query.search': {
            immediate: true,
            handler(value) {
                this.searchQuery = value || ''
            }
        }
    },
    methods: {
        async handleLogout() {
            this.closeAll()
            await logout();
            this.$router.push('/');
        },
        async refreshSeller() {
            this.isSeller = this.user?.id ? await isCurrentUserSeller() : false;
        },
        async refreshAdmin() {
            this.isAdmin = this.user?.id ? await isAdmin(this.user.id).catch(() => false) : false;
        },
        toggleMobileMenu() {
            this.mobileMenuOpen = !this.mobileMenuOpen;
            this.showMiniCart = false
            this.accountMenuOpen = false
        },
        toggleMiniCart() {
            this.showMiniCart = !this.showMiniCart;
            this.accountMenuOpen = false
        },
        toggleAccountMenu() {
            this.accountMenuOpen = !this.accountMenuOpen
            this.showMiniCart = false
        },
        closeMiniCart() {
            this.showMiniCart = false
        },
        closeAll() {
            this.mobileMenuOpen = false
            this.showMiniCart = false
            this.accountMenuOpen = false
        },
        handleClickOutside(event) {
            // composedPath guarda el recorrido del clic aunque el botón tocado ya se haya
            // reemplazado (por ejemplo el − que pasa a ser tacho), así no se cierra solo
            const path = event.composedPath()
            const cartEl = this.$refs.cart?.$el
            if (cartEl && !path.includes(cartEl)) this.showMiniCart = false
            const accountEl = this.$refs.account?.$el
            if (accountEl && !path.includes(accountEl)) this.accountMenuOpen = false
        },
        handleKeydown(event) {
            if (event.key === 'Escape' && (this.showMiniCart || this.accountMenuOpen || this.mobileMenuOpen)) {
                this.closeAll()
            }
        },
        async loadAvatar() {
            const uid = this.user?.id
            if (!uid) {
                this.avatarUrl = null
                return
            }
            try {
                const { data } = await supabase.from('public_user_profiles').select('avatar_url').eq('id', uid).maybeSingle()
                this.avatarUrl = avatarPublicUrl(data?.avatar_url) || null
            } catch {
                this.avatarUrl = null
            }
        },
        handleSearch() {
            const q = this.searchQuery.trim()
            this.closeAll()
            this.$router.push(q ? { path: '/productos', query: { search: q } } : '/productos')
        },
    },
    async mounted() {
        this.unsubscribe = subscribeToAuthStateChanges(async (newUserState) => {
            this.user = newUserState;
            // Evita recargar todo cada vez que cambia un dato menor del perfil
            if (this.lastUserId === newUserState.id) return
            this.lastUserId = newUserState.id
            await Promise.all([this.refreshSeller(), this.refreshAdmin(), this.loadAvatar(), syncCartWithSupabase()])
        });
        window.addEventListener('seller:changed', this.refreshSeller);
        document.addEventListener('click', this.handleClickOutside);
        document.addEventListener('keydown', this.handleKeydown);
    },
    beforeUnmount() {
        if (this.unsubscribe) this.unsubscribe()
        window.removeEventListener('seller:changed', this.refreshSeller);
        document.removeEventListener('click', this.handleClickOutside);
        document.removeEventListener('keydown', this.handleKeydown);
    }
};
</script>

<template>
    <nav class="navbar" aria-label="Navegación principal">
        <div class="navbar-inner">
            <RouterLink to="/" class="flex items-center gap-2 shrink-0 rounded-lg" aria-label="ProviDent, ir al inicio">
                <BrandLogo class="w-10 h-10 text-primary" />
                <span class="navbar-brand">ProviDent</span>
            </RouterLink>

            <NavSearch v-model="searchQuery" input-id="navbar-search" class="hidden md:block flex-1 max-w-xl" @search="handleSearch" />

            <div class="ml-auto flex items-center gap-1 md:gap-2">
                <div class="hidden lg:flex items-center gap-1">
                    <RouterLink to="/productos" class="nav-link inline-flex" active-class="nav-link-active">Catálogo</RouterLink>
                    <RouterLink v-if="showPublish" to="/publicar" class="nav-link inline-flex" active-class="nav-link-active">Publicar</RouterLink>
                    <RouterLink to="/soporte" class="nav-link inline-flex" active-class="nav-link-active">Soporte</RouterLink>
                </div>

                <template v-if="!loggedIn">
                    <RouterLink to="/login" class="nav-link hidden md:inline-flex">Ingresar</RouterLink>
                    <RouterLink to="/register" class="button button-sm button-primary h-10 hidden md:inline-flex">Crear cuenta</RouterLink>
                </template>

                <AccountMenu v-else ref="account" :user="user" :avatar-url="avatarUrl" :is-seller="isSeller" :is-admin="isAdmin"
                    :open="accountMenuOpen" @toggle="toggleAccountMenu" @logout="handleLogout" />

                <button type="button" class="icon-button inline-flex md:hidden" :aria-expanded="mobileMenuOpen" aria-controls="mobile-menu"
                    :aria-label="menuButtonLabel" @click="toggleMobileMenu">
                    <svg v-if="!mobileMenuOpen" class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                        <path stroke-linecap="round" stroke-width="2" d="M4 6h16M4 12h16M4 18h16"/>
                    </svg>
                    <svg v-else class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                        <path stroke-linecap="round" stroke-width="2" d="M6 6l12 12M18 6L6 18"/>
                    </svg>
                </button>

                <!-- Carrito, siempre a la derecha -->
                <CartButton ref="cart" :count="cartCount" :open="showMiniCart" :logged-in="loggedIn"
                    @toggle="toggleMiniCart" @close="closeMiniCart" />
            </div>
        </div>

        <MobileMenu v-model:search="searchQuery" :open="mobileMenuOpen" :logged-in="loggedIn" :is-seller="isSeller" :is-admin="isAdmin"
            :cart-count="cartCount" @submit-search="handleSearch" @logout="handleLogout" />
    </nav>
</template>
