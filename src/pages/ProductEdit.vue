<script>
/**
 * Propósito: Vista para que un vendedor edite una publicación existente.
 * Función: Muestra el formulario del tipo de producto (`SUPPLY`, `PROSTHESIS`, `PLASTER_SERVICE`, `RENTAL`)
 * precargado con los datos actuales. Los formularios son los mismos componentes que usa Publicar.
 * Cómo funciona: `loadProduct` trae la publicación y `formFromProduct` (edit-form.js) la pasa al formato
 * del formulario. `saveChanges` guarda con `saveListing`, que usa la función `update...Product` del tipo.
 */
import { getProductById } from '../services/products'
import { getSessionUserId } from '../services/auth'
import { listMyShippingMethods, getProductShippingMethodId, setProductShippingMethod, shippingSummary } from '../services/shipping'
import { missingFields } from '../components/product-forms/listing-form'
import { FORM_TYPES, formFromProduct, saveListing } from '../components/product-forms/edit-form'
import { FORM_COMPONENTS } from '../components/product-forms/form-components'
import LoadingSpinner from '../components/LoadingSpinner.vue'

const TITLES = {
    supply: 'Editar producto',
    prosthesis: 'Editar prótesis',
    plaster: 'Editar modelado en yeso',
    rental: 'Editar alquiler'
}

export default {
    name: 'ProductEdit',
    components: { LoadingSpinner },
    data() {
        return {
            product: null,
            formType: null,
            form: null,
            loading: true,
            saving: false,
            errorMessage: null,
            successMessage: null,
            shippingMethods: [],
            shippingMethodId: null,
            originalMethodId: null
        }
    },
    computed: {
        isSupply() {
            return this.formType === 'supply'
        },
        formComponent() {
            return FORM_COMPONENTS[this.formType]
        },
        saveDisabled() {
            return !this.canSave || this.saving
        },
        saveLabel() {
            return this.saving ? 'Guardando...' : 'Guardar cambios'
        },
        missingText() {
            return this.missing.join(', ')
        },
        title() {
            return TITLES[this.formType]
        },
        missing() {
            return this.form ? missingFields(this.formType, this.form) : []
        },
        canSave() {
            return this.missing.length === 0
        }
    },
    methods: {
        async loadProduct() {
            try {
                this.loading = true
                const [product, userId] = await Promise.all([getProductById(this.$route.params.id), getSessionUserId()])
                // Solo el dueño edita (la base también lo impide)
                if (!product || product.seller.id !== userId) {
                    this.errorMessage = 'No encontramos esta publicación. Puede que se haya eliminado.'
                    return
                }
                this.product = product
                this.formType = FORM_TYPES[product.product_type]
                const [form] = await Promise.all([
                    formFromProduct(this.formType, product),
                    this.isSupply && this.loadShipping(product.id)
                ])
                this.form = form
            } catch (e) {
                console.error('Error loading product:', e)
                this.errorMessage = 'Error al cargar el producto'
            } finally {
                this.loading = false
            }
        },

        async loadShipping(productId) {
            const [methods, methodId] = await Promise.all([listMyShippingMethods(), getProductShippingMethodId(productId)])
            this.shippingMethods = methods.filter(m => m.active && m.configured)
            this.shippingMethodId = this.originalMethodId = methodId
        },

        async saveChanges() {
            if (!this.canSave) {
                this.errorMessage = `Completá: ${this.missing.join(', ')}.`
                return
            }
            try {
                this.saving = true
                this.errorMessage = null
                await saveListing(this.product.id, this.formType, this.form)
                if (this.isSupply && this.shippingMethodId !== this.originalMethodId) {
                    await setProductShippingMethod(this.product.id, this.shippingMethodId)
                }
                this.successMessage = 'Cambios guardados. Volviendo a tus publicaciones…'
                setTimeout(() => {
                    this.$router.push('/mis-productos')
                }, 1500)
            } catch (e) {
                console.error('Error saving:', e)
                this.errorMessage = 'No pudimos guardar los cambios. Revisá los datos e intentá de nuevo.'
            } finally {
                this.saving = false
            }
        },

        shippingOptionLabel(method) {
            return `${method.name} — ${shippingSummary(method)}`
        },
        showError(message) {
            this.errorMessage = message
        },

        cancel() {
            this.$router.push('/mis-productos')
        }
    },
    mounted() {
        this.loadProduct()
    }
}
</script>

<template>
    <div class="page">
        <div class="page-container max-w-4xl">
            <div class="mb-6">
                <button type="button" @click="cancel" class="text-primary hover:text-primary-700 font-medium">
                    ← Mis publicaciones
                </button>
            </div>

            <LoadingSpinner v-if="loading" message="Cargando producto..." />

            <div v-else-if="!form" class="error-box">
                <p class="text-red-800">{{ errorMessage }}</p>
            </div>

            <div v-else class="publish-box p-5 sm:p-8">
                <h1 class="font-heading text-3xl font-bold text-gray-800 mb-6">{{ title }}</h1>

                <div v-if="errorMessage" class="error-box" role="alert">
                    <p class="text-red-800">{{ errorMessage }}</p>
                </div>

                <div v-if="successMessage" class="success-box" role="status">
                    <p class="text-green-800">{{ successMessage }}</p>
                </div>

                <component :is="formComponent" :form="form" @invalid="showError" />
                <div v-if="isSupply" class="mt-6">
                    <label for="edit-shipping" class="field-label">Método de envío</label>
                    <select id="edit-shipping" v-model="shippingMethodId" class="field-input">
                        <option :value="null">Sin envío: retiro o entrega a coordinar</option>
                        <option v-for="m in shippingMethods" :key="m.id" :value="m.id">{{ shippingOptionLabel(m) }}</option>
                    </select>
                    <p class="field-hint">El comprador paga este envío al comprar, según la provincia de su domicilio. <RouterLink to="/seller-setup" class="link">Configurar métodos</RouterLink></p>
                </div>

                <div class="flex items-center gap-3 mt-6">
                    <input id="edit-is-active" v-model="form.is_active" type="checkbox" class="field-checkbox w-4 h-4" />
                    <label for="edit-is-active" class="text-sm font-medium text-gray-700">
                        Producto activo (visible para compradores)
                    </label>
                </div>

                <p v-if="missing.length" class="missing-fields mt-6 mb-0" role="status">
                    Para guardar completá: <strong>{{ missingText }}</strong>.
                </p>

                <div class="flex flex-col gap-3 pt-6 sm:flex-row">
                    <button type="button" class="button button-lg button-primary" :disabled="saveDisabled" @click="saveChanges">{{ saveLabel }}</button>
                    <button type="button" class="button button-lg button-neutral" :disabled="saving" @click="cancel">Cancelar</button>
                </div>
            </div>
        </div>
    </div>
</template>
