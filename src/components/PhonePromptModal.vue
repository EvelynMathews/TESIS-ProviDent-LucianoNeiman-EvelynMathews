<script>
/**
 * Modal reutilizable para pedir el teléfono de contacto cuando el usuario todavía no lo cargó.
 * Se usa antes de pagar, antes de publicar y antes de activarse como vendedor.
 * Guarda directo en users vía updateAuthUser; emite `saved` con el número normalizado.
 */
import { updateAuthUser } from '../services/auth'
import { normalizePhone, isValidPhone } from '../services/user-profiles'

export default {
    name: 'PhonePromptModal',
    props: {
        title: { type: String, default: 'Cargá tu teléfono de contacto' },
        message: {
            type: String,
            default: 'Lo usamos para que el comprador y el vendedor puedan coordinar cada envío por WhatsApp o teléfono una vez que la compra está pagada.'
        },
        submitText: { type: String, default: 'Guardar y seguir' },
        initialPhone: { type: String, default: '' }
    },
    emits: ['saved', 'cancel'],
    data() {
        return {
            phone: this.initialPhone || '',
            touched: false,
            saving: false,
            error: '',
        }
    },
    computed: {
        normalized() {
            return normalizePhone(this.phone)
        },
        phoneError() {
            if (!this.touched) return ''
            if (!this.phone.trim()) return 'Cargá tu número para seguir.'
            return isValidPhone(this.normalized) ? '' : 'Usá formato internacional, por ejemplo +5491123456789.'
        }
    },
    methods: {
        async save() {
            this.touched = true
            if (this.phoneError) return
            this.saving = true
            this.error = ''
            try {
                await updateAuthUser({ phone: this.normalized })
                this.$emit('saved', this.normalized)
            } catch (e) {
                this.error = e.message || 'No pudimos guardar tu teléfono. Intentá de nuevo.'
            } finally {
                this.saving = false
            }
        }
    }
}
</script>

<template>
    <div class="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4" @click.self="!saving && $emit('cancel')">
        <form class="bg-white rounded-lg shadow-xl max-w-md w-full p-6" role="dialog" aria-modal="true"
            aria-labelledby="phone-modal-title" @submit.prevent="save" novalidate>
            <h3 id="phone-modal-title" class="font-heading text-xl font-bold text-gray-800 mb-2">{{ title }}</h3>
            <p class="text-gray-600 text-sm mb-5 m-0">{{ message }}</p>

            <label for="phone-modal-input" class="field-label">Teléfono</label>
            <input id="phone-modal-input" v-model="phone" type="tel" inputmode="tel" autocomplete="tel"
                placeholder="+5491123456789" class="field-input"
                :aria-invalid="!!phoneError" aria-describedby="phone-modal-hint phone-modal-error" />
            <p id="phone-modal-hint" class="field-hint">Con el signo + y el código de país. Solo lo ve la contraparte de una compra pagada.</p>
            <p v-if="phoneError" id="phone-modal-error" class="field-error" role="alert">{{ phoneError }}</p>
            <p v-if="error" class="field-error" role="alert">{{ error }}</p>

            <div class="flex flex-col-reverse sm:flex-row sm:justify-end gap-3 mt-5">
                <button type="button" :disabled="saving" @click="$emit('cancel')"
                    class="px-5 py-2.5 rounded-lg font-semibold text-gray-700 bg-gray-100 hover:bg-gray-200 transition disabled:opacity-50">
                    Cancelar
                </button>
                <button type="submit" :disabled="saving"
                    class="px-5 py-2.5 rounded-lg font-semibold text-white bg-primary hover:bg-primary-600 transition disabled:opacity-50">
                    {{ saving ? 'Guardando…' : submitText }}
                </button>
            </div>
        </form>
    </div>
</template>
