<script>
/**
 * Propósito: Vista para que los usuarios inicien sesión en la aplicación.
 * Función: Autenticar al usuario enviando sus credenciales (email y contraseña) al servicio de autenticación.
 * Cómo funciona: Captura el `email` y `password` del formulario y llama a la función `login` de `auth.js`.
 * Si el proceso es exitoso, vuelve a la página que el usuario quería visitar (`?redirect=`) o a su perfil
 * (los administradores van al panel de administración).
 * Los errores de Supabase se traducen a mensajes claros (`translateAuthError`).
 * "¿La olvidaste?" abre un modal que indica cómo pedir una contraseña nueva a soporte.
 */
import { login, translateAuthError } from '../services/auth'
import { isAdmin } from '../services/admin'
import PasswordToggle from '../components/auth/PasswordToggle.vue'
import ForgotPasswordModal from '../components/ForgotPasswordModal.vue'

export default {
    name: 'Login',
    components: { ForgotPasswordModal, PasswordToggle },
    data() {
        return {
            user: {
                email: '',
                password: '',
            },
            showPassword: false,
            loading: false,
            errorMessage: '',
            showForgotPassword: false,
        }
    },
    computed: {
        redirectTo() {
            const r = this.$route.query.redirect
            // Solo rutas internas, para evitar redirecciones a sitios externos
            return typeof r === 'string' && r.startsWith('/') && !r.startsWith('//') ? r : '/mi-perfil'
        },
        cameFromProtectedPage() {
            return Boolean(this.$route.query.redirect)
        },
        subtitle() {
            return this.cameFromProtectedPage ? 'Necesitás una cuenta para continuar.' : 'Bienvenido de nuevo a ProviDent.'
        },
        passwordType() {
            return this.showPassword ? 'text' : 'password'
        },
        hasError() {
            return Boolean(this.errorMessage)
        },
        submitDisabled() {
            return this.loading || !this.user.email || !this.user.password
        },
        submitLabel() {
            return this.loading ? 'Ingresando…' : 'Ingresar'
        },
        registerLink() {
            const redirect = this.$route.query.redirect
            return { path: '/register', query: redirect ? { redirect } : {} }
        }
    },
    methods: {
        togglePassword() {
            this.showPassword = !this.showPassword
        },
        openForgot() {
            this.showForgotPassword = true
        },
        closeForgot() {
            this.showForgotPassword = false
        },
        async handleSubmit() {
            this.loading = true
            this.errorMessage = ''

            try {
                const user = await login(this.user.email.trim(), this.user.password)
                if (!this.cameFromProtectedPage && await isAdmin(user.id).catch(() => false)) {
                    this.$router.replace('/admin/dashboard')
                    return
                }
                this.$router.replace(this.redirectTo)
            } catch (error) {
                this.errorMessage = translateAuthError(error?.message)
                this.$nextTick(() => this.$refs.errorBox?.focus())
            } finally {
                this.loading = false
            }
        },

    },
}
</script>

<template>
    <section class="auth-page">
        <div class="max-w-md w-full">
            <div class="text-center mb-8">
                <h1 class="font-heading text-3xl font-bold text-gray-800 mb-2">Iniciá sesión</h1>
                <p class="text-gray-600 m-0">{{ subtitle }}</p>
            </div>

            <div class="auth-card">
                <form class="space-y-5" novalidate @submit.prevent="handleSubmit">
                    <div>
                        <label for="email" class="field-label">Email</label>
                        <input type="email" id="email" v-model="user.email" required autocomplete="email" inputmode="email"
                            class="field-input" placeholder="tu@email.com"
                            :aria-invalid="hasError" aria-describedby="login-error" />
                    </div>

                    <div>
                        <div class="flex items-center justify-between mb-2">
                            <label for="password" class="block text-sm font-semibold text-gray-700">Contraseña</label>
                            <button type="button" class="link text-sm underline-offset-4" @click="openForgot">¿La olvidaste?</button>
                        </div>
                        <div class="relative">
                            <input id="password" v-model="user.password" :type="passwordType" required
                                autocomplete="current-password" class="field-input pr-12"
                                :aria-invalid="hasError" aria-describedby="login-error" />
                            <PasswordToggle :visible="showPassword" @toggle="togglePassword" />
                        </div>
                    </div>

                    <div v-if="errorMessage" id="login-error" ref="errorBox" tabindex="-1" role="alert" class="error-box mb-0">
                        <p class="text-red-800 text-sm font-semibold m-0">{{ errorMessage }}</p>
                    </div>

                    <button type="submit" class="button button-lg button-block button-primary" :disabled="submitDisabled">{{ submitLabel }}</button>
                </form>

            </div>

            <p class="mt-6 text-center text-gray-600">
                ¿No tenés cuenta?
                <RouterLink :to="registerLink" class="font-semibold text-secondary-700 hover:underline underline-offset-4">Creala gratis</RouterLink>
            </p>
        </div>

        <ForgotPasswordModal v-if="showForgotPassword"
            message="Por seguridad no guardamos tu contraseña. Escribinos desde el email con el que te registraste y te asignamos una nueva."
            @close="closeForgot" />
    </section>
</template>
