<script>
/**
 * Modal con el detalle de un aviso de empleo (sección Clasificados del Home).
 */
import { formatLongDate } from '../services/format'
export default {
    name: 'ClassifiedModal',
    props: {
        ad: { type: Object, required: true },
        accentClass: { type: String, default: 'bg-linear-135 from-[#D4E9F4] to-[#C3DEF0]' }
    },
    emits: ['close'],
    methods: {
        close() {
            this.$emit('close')
        }
    },
    computed: {
        mailtoLink() {
            const subject = encodeURIComponent(`Postulación: ${this.ad.title}`)
            return `mailto:${this.ad.contact_email}?subject=${subject}`
        },
        publishedDate() {
            return formatLongDate(this.ad.published_at)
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
    <div class="modal-backdrop z-[200]" @click.self="close">
        <div class="classified-dialog"
            role="dialog" aria-modal="true" aria-labelledby="classified-title">
            <div class="p-6 rounded-t-2xl relative" :class="accentClass">
                <button type="button" class="dialog-close" aria-label="Cerrar" @click="close">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M6 18L18 6M6 6l12 12" />
                    </svg>
                </button>
                <span v-if="ad.job_type" class="job-type-tag mb-3 inline-block border-0">{{ ad.job_type }}</span>
                <h3 id="classified-title" class="font-heading text-2xl font-bold text-gray-800 pr-8 mb-1">{{ ad.title }}</h3>
                <p class="text-gray-700 font-semibold">{{ ad.company }}</p>
                <p v-if="ad.location" class="text-sm text-gray-600 flex items-center gap-1 mt-1">
                    <svg class="w-4 h-4" fill="currentColor" viewBox="0 0 20 20" aria-hidden="true">
                        <path fill-rule="evenodd" d="M5.05 4.05a7 7 0 119.9 9.9L10 18.9l-4.95-4.95a7 7 0 010-9.9zM10 11a2 2 0 100-4 2 2 0 000 4z" clip-rule="evenodd"></path>
                    </svg>
                    {{ ad.location }}
                </p>
            </div>

            <div class="p-6 space-y-5">
                <div v-if="ad.description">
                    <h4 class="font-heading font-bold text-gray-800 mb-2">Descripción del puesto</h4>
                    <p class="text-gray-600 text-sm leading-relaxed">{{ ad.description }}</p>
                </div>
                <div v-if="ad.requirements">
                    <h4 class="font-heading font-bold text-gray-800 mb-2">Requisitos</h4>
                    <p class="text-gray-600 text-sm leading-relaxed">{{ ad.requirements }}</p>
                </div>
                <p class="text-xs text-gray-500">Publicado el {{ publishedDate }}</p>

                <div v-if="ad.contact_email" class="pt-4 border-t border-gray-200">
                    <p class="text-sm text-gray-600 mb-1">Para postularte, enviá tu CV a</p>
                    <p class="font-semibold text-primary break-all mb-4">{{ ad.contact_email }}</p>
                    <a :href="mailtoLink" class="button button-lg button-block button-hero">Postularme por email</a>
                </div>
            </div>
        </div>
    </div>
    </Teleport>
</template>
