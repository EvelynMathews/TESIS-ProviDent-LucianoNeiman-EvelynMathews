<script>
/**
 * Modal de confirmación reutilizable (reemplaza al confirm() del navegador).
 * Emite `confirm` o `cancel`; la acción la resuelve la vista que lo usa.
 */
export default {
    name: 'ConfirmModal',
    props: {
        title: { type: String, required: true },
        message: { type: String, required: true },
        confirmText: { type: String, default: 'Confirmar' },
        loading: { type: Boolean, default: false },
        // false = acción normal (botón azul); true = acción destructiva (botón rojo)
        danger: { type: Boolean, default: true }
    },
    emits: ['confirm', 'cancel'],
    computed: {
        confirmLabel() {
            return this.loading ? 'Procesando...' : this.confirmText
        },
        confirmClass() {
            return this.danger ? 'button-danger' : 'button-primary'
        }
    },
    methods: {
        confirm() {
            this.$emit('confirm')
        },
        cancel() {
            this.$emit('cancel')
        },
        // Clic en el fondo oscuro: cierra, salvo mientras se procesa
        backdropCancel() {
            if (!this.loading) this.cancel()
        }
    }
}
</script>

<template>
    <div class="modal-backdrop" @click.self="backdropCancel">
        <div class="modal-panel" role="dialog" aria-modal="true" aria-labelledby="confirm-modal-title">
            <h3 id="confirm-modal-title" class="modal-heading">{{ title }}</h3>
            <p class="text-gray-600 text-sm mb-6">{{ message }}</p>
            <div class="modal-buttons">
                <button type="button" class="button button-muted" :disabled="loading" @click="cancel">Cancelar</button>
                <button type="button" class="button" :class="confirmClass" :disabled="loading" @click="confirm">{{ confirmLabel }}</button>
            </div>
        </div>
    </div>
</template>
