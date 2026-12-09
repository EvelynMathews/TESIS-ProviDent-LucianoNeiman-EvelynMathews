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
        submitLabel() {
            return this.saving ? 'Guardando…' : this.submitText
        },
        phoneError() {
            if (!this.touched) return ''
            if (!this.phone.trim()) return 'Cargá tu número para seguir.'
            return isValidPhone(this.normalized) ? '' : 'Usá formato internacional, por ejemplo +5491123456789.'
        }
    },
    methods: {
        cancel() {
            this.$emit('cancel')
        },
        backdropCancel() {
            if (!this.saving) this.cancel()
        },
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
    <div class="modal-backdrop" @click.self="backdropCancel">
        <form class="modal-panel" role="dialog" aria-modal="true"
            aria-labelledby="phone-modal-title" @submit.prevent="save" novalidate>
            <h3 id="phone-modal-title" class="modal-heading mb-2">{{ title }}</h3>
            <p class="text-gray-600 text-sm mb-5 m-0">{{ message }}</p>

            <label for="phone-modal-input" class="field-label">Teléfono</label>
            <input id="phone-modal-input" v-model="phone" type="tel" inputmode="tel" autocomplete="tel"
                placeholder="+5491123456789" class="field-input"
                :aria-invalid="Boolean(phoneError)" aria-describedby="phone-modal-hint phone-modal-error" />
            <p id="phone-modal-hint" class="field-hint">Con el signo + y el código de país. Solo lo ve la contraparte de una compra pagada.</p>
            <p v-if="phoneError" id="phone-modal-error" class="field-error" role="alert">{{ phoneError }}</p>
            <p v-if="error" class="field-error" role="alert">{{ error }}</p>

            <div class="modal-buttons mt-5">
                <button type="button" class="button button-muted" :disabled="saving" @click="cancel">Cancelar</button>
                <button type="submit" class="button button-primary" :disabled="saving">{{ submitLabel }}</button>
            </div>
        </form>
    </div>
</template>
