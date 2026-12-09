<script>
/**
 * Propósito: Flujo de formulario multi-paso para que un vendedor cree una nueva publicación (producto o servicio).
 * Función: Guiar al usuario a través de la selección de tipo de publicación, la carga de datos y la publicación final.
 * Cómo funciona: Gestiona los pasos (`currentStep`, `nextStep`, `prevStep`). Los campos de cada tipo están en
 * componentes de `components/product-forms` (los mismos que usa Editar producto) y `missingFields` dice qué falta.
 * `publishListing` llama a la función `create...Product` que corresponde al tipo elegido.
 */
import { createListing } from '../services/products'
import { isCurrentUserSeller, hasPaymentAccount } from '../services/sellers'
import { subscribeToAuthStateChanges } from '../services/auth'
import { emptyForms, missingFields } from '../components/product-forms/listing-form'
import SupplyForm from '../components/product-forms/SupplyForm.vue'
import ProsthesisForm from '../components/product-forms/ProsthesisForm.vue'
import PlasterForm from '../components/product-forms/PlasterForm.vue'
import RentalForm from '../components/product-forms/RentalForm.vue'
import ListingPreview from '../components/product-forms/ListingPreview.vue'
import PhonePromptModal from '../components/PhonePromptModal.vue'
import PublishTypeStep from '../components/publish/PublishTypeStep.vue'
import PublishServiceStep from '../components/publish/PublishServiceStep.vue'
import SupplyShippingPicker from '../components/publish/SupplyShippingPicker.vue'
import PublishSuccess from '../components/publish/PublishSuccess.vue'

const FORM_HEADERS = {
    supply: { title: 'Datos del Producto', subtitle: 'Completá la información de tu producto', box: 'bg-primary-50', text: 'text-primary' },
    prosthesis: { title: 'Servicio de Prótesis', subtitle: 'Configurá tu servicio y matriz de precios', box: 'bg-primary-50', text: 'text-primary' },
    plaster: { title: 'Modelado en Yeso', subtitle: 'Configurá tu servicio de vaciado y modelado', box: 'bg-secondary-soft', text: 'text-secondary' },
    rental: { title: 'Alquiler de Equipos', subtitle: 'Configurá tu servicio de alquiler', box: 'bg-accent-soft', text: 'text-accent' }
}

const PROGRESS_WIDTHS = {
    3: ['w-1/3', 'w-2/3', 'w-full'],
    4: ['w-1/4', 'w-2/4', 'w-3/4', 'w-full']
}

function newForms() {
    return {
        supply: emptyForms.supply(),
        prosthesis: emptyForms.prosthesis(),
        plaster: emptyForms.plaster(),
        rental: emptyForms.rental()
    }
}

export default {
    name: 'Publish',
    components: { SupplyForm, ProsthesisForm, PlasterForm, RentalForm, ListingPreview, PhonePromptModal, PublishTypeStep, PublishServiceStep, SupplyShippingPicker, PublishSuccess },
    data() {
        return {
            currentStep: 1,
            publicationType: null,
            serviceType: null,
            forms: newForms(),
            shippingConfigured: false,
            previewMode: false,
            published: false,
            errorMessage: null,
            userPhone: '',
            askPhone: false,
        }
    },
    computed: {
        stepLabel() {
            return `Paso ${this.displayStep} de ${this.totalSteps}`
        },
        showType() {
            return this.currentStep === 1 && !this.previewMode
        },
        showService() {
            return this.currentStep === 2 && this.publicationType === 'service' && !this.previewMode
        },
        showForm() {
            return this.currentStep === 3 && !this.previewMode
        },
        showPreview() {
            return this.previewMode && !this.published
        },
        isProduct() {
            return this.publicationType === 'product'
        },
        missingText() {
            return this.missingFields.join(', ')
        },
        formType() {
            return this.publicationType === 'product' ? 'supply' : this.serviceType
        },
        currentForm() {
            return this.forms[this.formType]
        },
        formHeader() {
            return FORM_HEADERS[this.formType]
        },
        // Producto: tipo, datos, vista previa. Servicio suma la elección del servicio.
        totalSteps() {
            return this.publicationType === 'service' ? 4 : 3
        },
        displayStep() {
            if (this.previewMode) return this.totalSteps
            if (this.currentStep === 3) return this.totalSteps - 1
            return this.currentStep
        },
        progressWidth() {
            return PROGRESS_WIDTHS[this.totalSteps][this.displayStep - 1]
        },
        missingFields() {
            if (this.currentStep !== 3 || !this.formType) return []
            const missing = missingFields(this.formType, this.currentForm, { requireImage: true })
            if (this.formType === 'supply' && !this.shippingConfigured) {
                missing.push('método de envío con precio y cobertura')
            }
            return missing
        },
        canProceed() {
            if (this.currentStep === 1) {
                return this.publicationType !== null
            }
            if (this.currentStep === 2 && this.publicationType === 'service') {
                return this.serviceType !== null
            }
            if (this.currentStep === 3) {
                return this.missingFields.length === 0
            }
            return true
        }
    },
    methods: {
        setShippingConfigured(value) {
            this.shippingConfigured = value
        },
        cancelPhone() {
            this.askPhone = false
        },
        showError(message) {
            this.errorMessage = message
            setTimeout(() => { this.errorMessage = null }, 5000)
        },

        selectPublicationType(type) {
            this.publicationType = type
            if (type === 'product') {
                this.currentStep = 3
            } else {
                this.currentStep = 2
            }
        },

        selectServiceType(type) {
            this.serviceType = type
            this.currentStep = 3
        },

        nextStep() {
            if (this.canProceed) {
                if (this.currentStep === 3) {
                    this.previewMode = true
                } else {
                    this.currentStep++
                }
            }
        },

        prevStep() {
            if (this.currentStep > 1) {
                if (this.previewMode) {
                    this.previewMode = false
                } else {
                    this.currentStep--
                    if (this.currentStep === 2 && this.publicationType === 'product') {
                        this.currentStep = 1
                        this.publicationType = null
                    }
                }
            }
        },

        goBackToStart() {
            this.currentStep = 1
            this.publicationType = null
            this.serviceType = null
            this.previewMode = false
            this.published = false
            this.forms = newForms()
        },

        async publishListing() {
            if (this.missingFields.length) {
                this.showError(`Para publicar completá: ${this.missingFields.join(', ')}.`)
                return
            }
            if (!this.userPhone) {
                this.askPhone = true
                return
            }
            try {
                await createListing(this.formType, this.currentForm)
                this.published = true
                this.currentStep = 4
            } catch (e) {
                this.showError('No se pudo publicar. Revisá los datos e intentá nuevamente.')
                console.error(e)
            }
        },

        onPhoneSaved(phone) {
            this.userPhone = phone
            this.askPhone = false
            this.$nextTick(() => this.publishListing())
        }
    },
    async mounted() {
        const [isSeller, hasPayment] = await Promise.all([isCurrentUserSeller(), hasPaymentAccount()])
        if (!isSeller || !hasPayment) {
            this.$router.push('/seller-setup')
            return
        }
        this.unsubscribeAuth = subscribeToAuthStateChanges(user => { this.userPhone = user.phone || '' })
    },
    beforeUnmount() {
        this.unsubscribeAuth?.()
    }
}
</script>

<template>
    <section class="page-narrow">
        <div class="page-narrow-container max-w-4xl py-8">
            <div v-if="!published" class="mb-8">
                <h1 class="font-heading text-3xl font-bold text-gray-800 mb-2">Publicar en ProviDent</h1>
                <p class="text-gray-600">Seguí los pasos para crear tu publicación</p>
            </div>

            <div v-if="errorMessage" class="error-box mb-6" role="alert">
                <div class="flex items-start">
                    <svg class="w-5 h-5 text-red-500 mt-0.5 mr-3 flex-shrink-0" fill="currentColor" viewBox="0 0 20 20">
                        <path fill-rule="evenodd"
                            d="M10 18a8 8 0 100-16 8 8 0 000 16zM8.707 7.293a1 1 0 00-1.414 1.414L8.586 10l-1.293 1.293a1 1 0 101.414 1.414L10 11.414l1.293 1.293a1 1 0 001.414-1.414L11.414 10l1.293-1.293a1 1 0 00-1.414-1.414L10 8.586 8.707 7.293z"
                            clip-rule="evenodd"></path>
                    </svg>
                    <p class="text-sm text-red-800 font-medium">{{ errorMessage }}</p>
                </div>
            </div>

            <div v-if="!published" class="mb-8">
                <p class="mb-2 text-sm font-semibold text-primary">{{ stepLabel }}</p>
                <div class="publish-progress">
                    <div class="publish-progress-bar" :class="progressWidth"></div>
                </div>
            </div>

            <PublishTypeStep v-if="showType" :selected="publicationType" @select="selectPublicationType" />

            <PublishServiceStep v-if="showService"
                :selected="serviceType" @select="selectServiceType" @back="prevStep" />

            <div v-if="showForm && formType" class="publish-box p-5 sm:p-8">
                <div class="p-4 rounded-lg mb-6" :class="formHeader.box">
                    <h2 class="font-heading text-xl font-bold mb-2" :class="formHeader.text">{{ formHeader.title }}</h2>
                    <p class="text-sm text-gray-600">{{ formHeader.subtitle }}</p>
                </div>

                <SupplyForm v-if="formType === 'supply'" :form="forms.supply" is-new @invalid="showError" />
                <ProsthesisForm v-else-if="formType === 'prosthesis'" :form="forms.prosthesis" is-new @invalid="showError" />
                <PlasterForm v-else-if="formType === 'plaster'" :form="forms.plaster" is-new @invalid="showError" />
                <RentalForm v-else-if="formType === 'rental'" :form="forms.rental" is-new @invalid="showError" />

                <SupplyShippingPicker v-if="formType === 'supply'" :form="forms.supply" @configured="setShippingConfigured" />
            </div>

            <div v-if="showForm" class="mt-6">
                <p v-if="missingFields.length" class="missing-fields" role="status">
                    Para continuar completá: <strong>{{ missingText }}</strong>.
                </p>
                <div class="flex gap-4">
                    <button type="button" class="button button-lg button-outline flex-1" @click="prevStep">Anterior</button>
                    <button type="button" class="button button-lg button-primary flex-1" :disabled="!canProceed" @click="nextStep">Revisar y publicar</button>
                </div>
            </div>

            <div v-if="showPreview" class="publish-box overflow-hidden">
                <div class="p-4 bg-linear-135 from-primary to-secondary">
                    <h2 class="font-heading text-xl font-bold text-white mb-1">Preview de tu publicación</h2>
                    <p class="text-sm text-white opacity-90">Revisá que todo esté correcto antes de publicar</p>
                </div>

                <div class="p-8">
                    <ListingPreview :type="formType" :form="currentForm" />
                </div>

                <div class="p-6 border-t border-gray-200 flex gap-4">
                    <button type="button" class="button button-lg button-outline flex-1" @click="prevStep">Editar</button>
                    <button type="button" class="button button-lg flex-1 bg-secondary text-white shadow-md hover:opacity-90" @click="publishListing">Confirmar y publicar</button>
                </div>
            </div>

            <PublishSuccess v-if="published" :is-product="isProduct" @restart="goBackToStart" />

            <PhonePromptModal v-if="askPhone"
                title="Cargá tu teléfono para publicar"
                message="Lo necesitan los compradores de esta publicación para coordinar la entrega cuando paguen. Solo lo ven ellos, y solo para esa compra."
                submit-text="Guardar y publicar"
                :initial-phone="userPhone"
                @saved="onPhoneSaved"
                @cancel="cancelPhone" />
        </div>
    </section>
</template>
