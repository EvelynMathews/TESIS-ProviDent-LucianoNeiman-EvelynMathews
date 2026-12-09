<script>
/**
 * Modal de recuperación de contraseña.
 * La recuperación es manual: el usuario escribe a soporte y un administrador
 * le asigna una contraseña nueva desde Supabase (no se usa envío de emails).
 */
import { SUPPORT } from '../config/support'

export default {
    name: 'ForgotPasswordModal',
    props: {
        message: {
            type: String,
            required: true
        }
    },
    emits: ['close'],
    data() {
        return {
            supportEmail: SUPPORT.email
        }
    },
    methods: {
        close() {
            this.$emit('close')
        }
    }
}
</script>

<template>
    <div class="modal-backdrop" @click.self="close">
        <div class="modal-panel" role="dialog" aria-modal="true" aria-labelledby="forgot-password-title">
            <div class="modal-icon">
                <svg class="w-7 h-7 text-primary" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" d="M15 7a2 2 0 012 2m4 0a6 6 0 01-7.743 5.743L11 17H9v2H7v2H4a1 1 0 01-1-1v-2.586a1 1 0 01.293-.707l5.964-5.964A6 6 0 1121 9z" />
                </svg>
            </div>

            <h3 id="forgot-password-title" class="modal-heading text-center">
                ¿Olvidaste tu contraseña?
            </h3>
            <p class="text-gray-600 text-sm text-center mb-4">{{ message }}</p>

            <div class="p-4 rounded-lg bg-primary-50 border border-primary-100 text-center mb-6">
                <p class="text-xs text-gray-600 mb-1">Escribinos a</p>
                <p class="font-semibold text-primary break-all">{{ supportEmail }}</p>
            </div>

            <button type="button" class="button button-lg button-block button-primary shadow-md" @click="close">Entendido</button>
        </div>
    </div>
</template>
