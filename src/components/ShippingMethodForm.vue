<script>
/**
 * Formulario corto para crear o editar un método de envío.
 * Pide solo lo que usa la app: nombre, precio, demora y a qué provincias se envía.
 * Guarda con `saveShippingMethod` y emite `saved` con el id del método.
 */
import { listProvinces, saveShippingMethod } from '../services/shipping'
import ShippingIcon from './ShippingIcon.vue'

const COVERAGE_OPTIONS = [
    { value: 'all', icon: 'country', title: 'Todo el país', hint: 'Las 24 provincias' },
    { value: 'some', icon: 'map', title: 'Algunas provincias', hint: 'Elegís cuáles' }
]

export default {
    name: 'ShippingMethodForm',
    components: { ShippingIcon },
    props: {
        method: { type: Object, default: null },
        submitText: { type: String, default: 'Guardar método' }
    },
    emits: ['saved', 'cancel'],
    data() {
        const m = this.method
        return {
            provinces: [],
            loadingProvinces: true,
            form: {
                name: m?.name || '',
                price: m?.configured ? m.price : '',
                eta_days: m?.configured ? m.eta_days : '',
                coverage: m?.configured && !m.all_country ? 'some' : 'all',
                province_ids: m?.province_ids ? [...m.province_ids] : [],
                active: m ? m.active : true
            },
            saving: false,
            error: ''
        }
    },
    computed: {
        coverageOptions() {
            return COVERAGE_OPTIONS
        },
        pickProvinces() {
            return this.form.coverage === 'some'
        },
        pickedLabel() {
            return `${this.form.province_ids.length} de ${this.provinces.length} elegidas`
        },
        submitLabel() {
            if (this.saving) return 'Guardando…'
            return this.loadingProvinces ? 'Cargando…' : this.submitText
        },
        submitDisabled() {
            return this.saving || this.loadingProvinces
        },
        selectedCount() {
            return this.form.coverage === 'all' ? this.provinces.length : this.form.province_ids.length
        }
    },
    methods: {
        isCoverage(value) {
            return this.form.coverage === value
        },
        coverageClass(value) {
            return { 'choice-card-active': this.isCoverage(value) }
        },
        cancel() {
            this.$emit('cancel')
        },
        selectAll() {
            this.form.province_ids = this.provinces.map(p => p.id)
        },
        selectNone() {
            this.form.province_ids = []
        },
        async submit() {
            this.error = ''
            const f = this.form
            if (!f.name.trim()) return (this.error = 'Poné un nombre, por ejemplo "Envío por moto".')
            if (f.price === '' || Number(f.price) < 0) return (this.error = 'Indicá el precio del envío (0 si es gratis).')
            if (!f.eta_days || Number(f.eta_days) < 1) return (this.error = 'Indicá en cuántos días llega (1 o más).')
            const provinceIds = f.coverage === 'all' ? this.provinces.map(p => p.id) : f.province_ids
            if (!provinceIds.length) return (this.error = 'Elegí al menos una provincia.')

            this.saving = true
            try {
                const id = await saveShippingMethod({
                    id: this.method?.id || null,
                    name: f.name,
                    active: f.active,
                    price: f.price,
                    eta_days: f.eta_days,
                    province_ids: provinceIds
                })
                this.$emit('saved', id)
            } catch (e) {
                console.error('Error al guardar el método de envío:', e)
                this.error = e.message || 'No pudimos guardar el método. Intentá de nuevo.'
            } finally {
                this.saving = false
            }
        }
    },
    async mounted() {
        try {
            this.provinces = await listProvinces()
        } catch {
            this.error = 'No pudimos cargar las provincias. Recargá la página.'
        } finally {
            this.loadingProvinces = false
        }
    }
}
</script>

<template>
    <form class="flex flex-col gap-5" novalidate @submit.prevent="submit">
        <div>
            <label for="sm-name" class="field-label flex items-center gap-1.5"><ShippingIcon icon="truck" class="w-4 h-4 text-primary" /> Nombre del método</label>
            <input id="sm-name" v-model="form.name" type="text" maxlength="60" class="field-input"
                placeholder="Ej: Envío por moto, Correo, Retiro en el local" />
        </div>

        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
                <label for="sm-price" class="field-label flex items-center gap-1.5"><ShippingIcon icon="price" class="w-4 h-4 text-primary" /> Precio del envío ($)</label>
                <input id="sm-price" v-model="form.price" type="number" min="0" step="1" inputmode="numeric"
                    class="field-input" placeholder="Ej: 3500" aria-describedby="sm-price-hint" />
                <p id="sm-price-hint" class="field-hint">Poné 0 si el envío es gratis.</p>
            </div>
            <div>
                <label for="sm-eta" class="field-label flex items-center gap-1.5"><ShippingIcon icon="clock" class="w-4 h-4 text-primary" /> Demora (días)</label>
                <input id="sm-eta" v-model="form.eta_days" type="number" min="1" step="1" inputmode="numeric"
                    class="field-input" placeholder="Ej: 3" />
            </div>
        </div>

        <fieldset>
            <legend class="field-label flex items-center gap-1.5"><ShippingIcon icon="pin" class="w-4 h-4 text-primary" /> ¿A dónde enviás?</legend>
            <div class="grid grid-cols-1 sm:grid-cols-2 gap-2">
                <label v-for="option in coverageOptions" :key="option.value" class="choice-card" :class="coverageClass(option.value)">
                    <input v-model="form.coverage" type="radio" :value="option.value" class="sr-only" />
                    <span class="choice-card-icon">
                        <ShippingIcon :icon="option.icon" class="w-5 h-5" />
                    </span>
                    <span>
                        <span class="block font-semibold text-gray-800">{{ option.title }}</span>
                        <span class="block text-xs text-gray-600">{{ option.hint }}</span>
                    </span>
                </label>
            </div>

            <div v-if="pickProvinces" class="mt-3 border border-gray-200 rounded-lg">
                <div class="province-picker-header">
                    <span class="text-sm text-gray-700">{{ pickedLabel }}</span>
                    <div class="flex gap-3 text-sm font-semibold">
                        <button type="button" class="text-primary-700 hover:underline" @click="selectAll">Todas</button>
                        <button type="button" class="text-primary-700 hover:underline" @click="selectNone">Ninguna</button>
                    </div>
                </div>
                <p v-if="loadingProvinces" class="p-3 text-sm text-gray-600 m-0">Cargando provincias…</p>
                <div v-else class="province-picker-list">
                    <label v-for="p in provinces" :key="p.id" class="flex items-center gap-2 py-1 text-sm text-gray-800 cursor-pointer">
                        <input v-model="form.province_ids" type="checkbox" :value="p.id" class="w-4 h-4 accent-primary" />
                        {{ p.name }}
                    </label>
                </div>
            </div>
            <p v-else class="field-hint">Se envía a las {{ selectedCount }} provincias con el mismo precio y demora.</p>
        </fieldset>

        <label v-if="method" class="field-check-label">
            <input v-model="form.active" type="checkbox" class="w-4 h-4 accent-secondary" />
            Método activo (se puede elegir al publicar)
        </label>

        <p v-if="error" class="msg msg-error msg-strong" role="alert">{{ error }}</p>

        <div class="modal-buttons">
            <button type="button" class="button button-neutral" @click="cancel">Cancelar</button>
            <button type="submit" class="button button-primary" :disabled="submitDisabled">{{ submitLabel }}</button>
        </div>
    </form>
</template>
