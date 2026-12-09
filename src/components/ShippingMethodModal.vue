<script>
/**
 * Modal que muestra el formulario de método de envío sin salir de la página
 * (se usa en Publicar y en Configurar ventas).
 */
import ShippingMethodForm from './ShippingMethodForm.vue'
import ShippingIcon from './ShippingIcon.vue'

export default {
    name: 'ShippingMethodModal',
    components: { ShippingMethodForm, ShippingIcon },
    props: {
        method: { type: Object, default: null }
    },
    emits: ['saved', 'close'],
    computed: {
        title() {
            return this.method ? 'Editar método de envío' : 'Nuevo método de envío'
        },
        submitText() {
            return this.method ? 'Guardar cambios' : 'Crear método'
        }
    },
    methods: {
        close() {
            this.$emit('close')
        },
        saved(result) {
            this.$emit('saved', result)
        }
    },
    mounted() {
        document.body.classList.add('overflow-hidden')
    },
    unmounted() {
        document.body.classList.remove('overflow-hidden')
    }
}
</script>

<template>
    <Teleport to="body">
        <div class="sheet-backdrop" @click.self="close">
            <div class="sheet-panel"
                role="dialog" aria-modal="true" aria-labelledby="shipping-modal-title">
                <div class="flex items-center gap-3 mb-5">
                    <span class="sheet-icon">
                        <ShippingIcon icon="truck" class="w-6 h-6" />
                    </span>
                    <div>
                        <h2 id="shipping-modal-title" class="font-heading text-xl font-bold text-gray-800 mb-0">{{ title }}</h2>
                        <p class="text-sm text-gray-600 m-0">Contanos cuánto cuesta, cuánto tarda y a dónde llega.</p>
                    </div>
                </div>
                <ShippingMethodForm :method="method" :submit-text="submitText" @saved="saved" @cancel="close" />
            </div>
        </div>
    </Teleport>
</template>
