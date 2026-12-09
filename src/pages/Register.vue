<script>
/**
 * Propósito: Vista de registro de nuevos usuarios.
 * Función: Recoger los datos mínimos (nombre, apellido, email y contraseña) y crear la cuenta.
 * Cómo funciona: Un único formulario corto con validación en línea. Llama a `register` de `auth.js`.
 * Si Supabase requiere confirmar el email, muestra EmailConfirmWait (entra sola al confirmarse); si no, entra directo.
 * Los errores se traducen a mensajes en español (`translateAuthError`).
 */
import { register, translateAuthError } from '../services/auth'
import { passwordError, PASSWORD_HINT } from '../services/password'
import PasswordToggle from '../components/auth/PasswordToggle.vue'
import EmailConfirmWait from '../components/EmailConfirmWait.vue'

export default {
    name: 'Register',
    components: { EmailConfirmWait, PasswordToggle },
    data() {
        return {
            user: {
                name: '',
                lastName: '',
                email: '',
                password: '',
                confirmPassword: '',
            },
            touched: {},
            showPassword: false,
            loading: false,
            errorMessage: '',
            registrationSuccess: false,
            passwordHint: PASSWORD_HINT,
        }
    },
    computed: {
        errors() {
            const e = {}
            if (!this.user.name.trim()) e.name = 'Ingresá tu nombre.'
            if (!this.user.lastName.trim()) e.lastName = 'Ingresá tu apellido.'
            if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(this.user.email.trim())) e.email = 'Ingresá un email válido, por ejemplo nombre@consultorio.com.'
            const weak = passwordError(this.user.password)
            if (weak) e.password = weak
            if (this.user.confirmPassword !== this.user.password) e.confirmPassword = 'Las contraseñas no coinciden.'
            return e
        },
        isValid() {
            return Object.keys(this.errors).length === 0
        },
        passwordType() {
            return this.showPassword ? 'text' : 'password'
        },
        // Qué campos marcar como inválidos (solo después de tocarlos)
        invalid() {
            const fields = ['name', 'lastName', 'email', 'password', 'confirmPassword']
            return Object.fromEntries(fields.map(f => [f, Boolean(this.showError(f))]))
        },
        submitLabel() {
            return this.loading ? 'Creando cuenta…' : 'Crear cuenta'
        },
        loginLink() {
            return { path: '/login', query: this.redirectQuery }
        },
        trimmedEmail() {
            return this.user.email.trim()
        },
        redirectQuery() {
            return this.$route.query.redirect ? { redirect: this.$route.query.redirect } : {}
        },
        afterLogin() {
            const r = this.$route.query.redirect
            return typeof r === 'string' && r.startsWith('/') && !r.startsWith('//') ? r : '/mi-perfil'
        }
    },
    methods: {
        togglePassword() {
            this.showPassword = !this.showPassword
        },
        showError(field) {
            return this.touched[field] && this.errors[field]
        },
        touch(field) {
            this.touched = { ...this.touched, [field]: true }
        },
        async handleSubmit() {
            this.touched = { name: true, lastName: true, email: true, password: true, confirmPassword: true }
            if (!this.isValid) {
                const first = ['name', 'lastName', 'email', 'password', 'confirmPassword'].find(f => this.errors[f])
                document.getElementById(first)?.focus()
                return
            }

            this.loading = true
            this.errorMessage = ''

            try {
                const result = await register(this.user.email.trim(), this.user.password, {
                    name: this.user.name.trim(),
                    lastName: this.user.lastName.trim()
                })

                if (result.requiresEmailConfirmation) {
                    this.registrationSuccess = true
                    window.scrollTo({ top: 0 })
                } else {
                    this.$router.replace(this.afterLogin)
                }
            } catch (error) {
                this.errorMessage = translateAuthError(error?.message)
            } finally {
                this.loading = false
            }
        }
    },
}
</script>

<template>
    <section class="auth-page">
        <div class="max-w-lg w-full">
            <EmailConfirmWait v-if="registrationSuccess" :email="trimmedEmail" :password="user.password"
                :redirect="afterLogin" :login-query="redirectQuery" />

            <template v-else>
                <div class="text-center mb-8">
                    <h1 class="font-heading text-3xl font-bold text-gray-800 mb-2">Creá tu cuenta</h1>
                    <p class="text-gray-600 m-0">Es gratis y te lleva menos de un minuto.</p>
                </div>

                <div class="auth-card">
                    <form class="space-y-5" novalidate @submit.prevent="handleSubmit">
                        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                            <div>
                                <label for="name" class="field-label">Nombre</label>
                                <input type="text" id="name" v-model="user.name" @blur="touch('name')" autocomplete="given-name"
                                    class="field-input" :aria-invalid="invalid.name" aria-describedby="name-error" />
                                <p v-if="showError('name')" id="name-error" class="field-error">{{ errors.name }}</p>
                            </div>
                            <div>
                                <label for="lastName" class="field-label">Apellido</label>
                                <input type="text" id="lastName" v-model="user.lastName" @blur="touch('lastName')" autocomplete="family-name"
                                    class="field-input" :aria-invalid="invalid.lastName" aria-describedby="lastName-error" />
                                <p v-if="showError('lastName')" id="lastName-error" class="field-error">{{ errors.lastName }}</p>
                            </div>
                        </div>

                        <div>
                            <label for="email" class="field-label">Email</label>
                            <input type="email" id="email" v-model="user.email" @blur="touch('email')" autocomplete="email" inputmode="email"
                                class="field-input" placeholder="tu@email.com" :aria-invalid="invalid.email" aria-describedby="email-error" />
                            <p v-if="showError('email')" id="email-error" class="field-error">{{ errors.email }}</p>
                        </div>

                        <div>
                            <label for="password" class="field-label">Contraseña</label>
                            <div class="relative">
                                <input id="password" v-model="user.password" :type="passwordType" @blur="touch('password')"
                                    autocomplete="new-password" class="field-input pr-12"
                                    :aria-invalid="invalid.password" aria-describedby="password-hint password-error" />
                                <PasswordToggle :visible="showPassword" what="contraseñas" @toggle="togglePassword" />
                            </div>
                            <p v-if="showError('password')" id="password-error" class="field-error">{{ errors.password }}</p>
                            <p v-else id="password-hint" class="field-hint">{{ passwordHint }}</p>
                        </div>

                        <div>
                            <label for="confirmPassword" class="field-label">Repetí la contraseña</label>
                            <input id="confirmPassword" v-model="user.confirmPassword" :type="passwordType" @blur="touch('confirmPassword')"
                                autocomplete="new-password" class="field-input"
                                :aria-invalid="invalid.confirmPassword" aria-describedby="confirmPassword-error" />
                            <p v-if="showError('confirmPassword')" id="confirmPassword-error" class="field-error">{{ errors.confirmPassword }}</p>
                        </div>

                        <div v-if="errorMessage" class="error-box mb-0" role="alert">
                            <p class="text-red-800 text-sm font-semibold m-0">{{ errorMessage }}</p>
                        </div>

                        <button type="submit" class="button button-lg button-block button-primary" :disabled="loading">{{ submitLabel }}</button>

                        <p class="text-xs text-gray-600 text-center m-0">
                            Al crear tu cuenta aceptás los
                            <RouterLink to="/terminos" class="link-underline">Términos y condiciones</RouterLink>
                            y la
                            <RouterLink to="/privacidad" class="link-underline">Política de privacidad</RouterLink>.
                        </p>
                    </form>
                </div>

                <p class="mt-6 text-center text-gray-600">
                    ¿Ya tenés cuenta?
                    <RouterLink :to="loginLink" class="link underline-offset-4">Iniciá sesión</RouterLink>
                </p>
            </template>
        </div>
    </section>
</template>
