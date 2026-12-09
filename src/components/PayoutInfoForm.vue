<script>
/**
 * Formulario de datos para cobrar (vendedor).
 * Pide titular, CUIT/CUIL (opcional) y CBU/CVU o alias. Valida el formato antes de guardar.
 * Lo usan "Configurar ventas" y "Mis ventas". Emite `saved` con los datos guardados.
 */
import { savePayoutInfo } from '../services/sellers'

export default {
    name: 'PayoutInfoForm',
    props: {
        initial: { type: Object, default: null },
        idPrefix: { type: String, default: 'payout' },
        submitText: { type: String, default: 'Guardar datos de cobro' },
    },
    emits: ['saved', 'cancel'],
    data() {
        return {
            form: {
                holder_name: this.initial?.holder_name || '',
                cuit: this.initial?.cuit || '',
                cbu_cvu: this.initial?.cbu_cvu || '',
                alias: this.initial?.alias || '',
            },
            touched: false,
            saving: false,
            error: '',
        }
    },
    computed: {
        errors() {
            const e = {}
            const cbu = this.form.cbu_cvu.replace(/\D/g, '')
            const alias = this.form.alias.trim()
            const cuit = this.form.cuit.replace(/\D/g, '')
            if (!this.form.holder_name.trim()) e.holder_name = 'Ingresá el nombre del titular de la cuenta.'
            if (!cbu && !alias) e.account = 'Ingresá un CBU/CVU o un alias.'
            if (cbu && cbu.length !== 22) e.cbu_cvu = 'El CBU o CVU tiene 22 números.'
            if (alias && !/^[a-zA-Z0-9.-]{6,20}$/.test(alias)) e.alias = 'El alias tiene entre 6 y 20 caracteres: letras, números, puntos o guiones.'
            if (cuit && cuit.length !== 11) e.cuit = 'El CUIT/CUIL tiene 11 números.'
            return e
        },
        isValid() {
            return Object.keys(this.errors).length === 0
        },
        // id del campo, id del mensaje de error y si está marcado como inválido
        fields() {
            const field = (key, ...errorKeys) => ({
                id: `${this.idPrefix}-${key}`,
                errorId: `${this.idPrefix}-${key}-error`,
                invalid: errorKeys.some(k => Boolean(this.show(k)))
            })
            return {
                holder: field('holder', 'holder_name'),
                cbu: field('cbu', 'cbu_cvu', 'account'),
                alias: field('alias', 'alias', 'account'),
                cuit: field('cuit', 'cuit')
            }
        },
        submitLabel() {
            return this.saving ? 'Guardando…' : this.submitText
        }
    },
    methods: {
        cancel() {
            this.$emit('cancel')
        },
        show(field) {
            return this.touched && this.errors[field]
        },
        async submit() {
            this.touched = true
            this.error = ''
            if (!this.isValid) return
            this.saving = true
            try {
                const saved = await savePayoutInfo(this.form)
                this.$emit('saved', saved)
            } catch (e) {
                console.error('Error guardando datos de cobro', e)
                this.error = 'No pudimos guardar tus datos. Intentá de nuevo.'
            } finally {
                this.saving = false
            }
        }
    }
}
</script>

<template>
    <form class="flex flex-col gap-4" novalidate @submit.prevent="submit">
        <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div class="sm:col-span-2">
                <label :for="fields.holder.id" class="field-label">Titular de la cuenta</label>
                <input :id="fields.holder.id" v-model="form.holder_name" type="text" autocomplete="name" class="field-input"
                    :aria-invalid="fields.holder.invalid" :aria-describedby="fields.holder.errorId" />
                <p v-if="show('holder_name')" :id="fields.holder.errorId" class="field-error">{{ errors.holder_name }}</p>
            </div>
            <div>
                <label :for="fields.cbu.id" class="field-label">CBU o CVU</label>
                <input :id="fields.cbu.id" v-model="form.cbu_cvu" type="text" inputmode="numeric" maxlength="26" class="field-input tabular-nums"
                    placeholder="22 números" :aria-invalid="fields.cbu.invalid" :aria-describedby="fields.cbu.errorId" />
                <p v-if="show('cbu_cvu')" :id="fields.cbu.errorId" class="field-error">{{ errors.cbu_cvu }}</p>
            </div>
            <div>
                <label :for="fields.alias.id" class="field-label">Alias</label>
                <input :id="fields.alias.id" v-model="form.alias" type="text" autocapitalize="characters" class="field-input"
                    placeholder="Ej: consultorio.sur" :aria-invalid="fields.alias.invalid" :aria-describedby="fields.alias.errorId" />
                <p v-if="show('alias')" :id="fields.alias.errorId" class="field-error">{{ errors.alias }}</p>
            </div>
            <p v-if="show('account')" class="field-error sm:col-span-2 m-0" role="alert">{{ errors.account }}</p>
            <div>
                <label :for="fields.cuit.id" class="field-label">CUIT/CUIL <span class="font-normal text-gray-600">(opcional)</span></label>
                <input :id="fields.cuit.id" v-model="form.cuit" type="text" inputmode="numeric" maxlength="13" class="field-input tabular-nums"
                    placeholder="11 números" :aria-invalid="fields.cuit.invalid" :aria-describedby="fields.cuit.errorId" />
                <p v-if="show('cuit')" :id="fields.cuit.errorId" class="field-error">{{ errors.cuit }}</p>
            </div>
        </div>

        <p class="field-hint m-0">Usamos estos datos solo para transferirte el dinero de tus ventas. Podés cargar CBU, CVU (Mercado Pago, Ualá, etc.) o alias.</p>
        <p v-if="error" class="msg msg-error" role="alert">{{ error }}</p>

        <div class="form-buttons">
            <button v-if="initial" type="button" class="button button-neutral" @click="cancel">Cancelar</button>
            <button type="submit" class="button button-primary" :disabled="saving">{{ submitLabel }}</button>
        </div>
    </form>
</template>
