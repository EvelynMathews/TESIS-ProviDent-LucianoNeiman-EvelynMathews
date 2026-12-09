<script>
/**
 * Formulario para cargar o editar un domicilio de entrega.
 * Se usa en Mi perfil (ventana) y en el Checkout. Valida, guarda con `saveAddress`
 * y emite `saved` con el id del domicilio.
 */
import { saveAddress } from '../services/addresses'

export default {
  name: 'AddressForm',
  props: {
    address: { type: Object, default: null },
    provinces: { type: Array, default: () => [] },
    idPrefix: { type: String, default: 'address' },
    submitText: { type: String, default: 'Guardar domicilio' },
    showPrimary: { type: Boolean, default: false },
    canCancel: { type: Boolean, default: true }
  },
  emits: ['saved', 'cancel'],
  data() {
    const a = this.address || {}
    return {
      form: {
        id: a.id || null,
        recipient_name: a.recipient_name || '',
        street: a.street || '',
        city: a.city || '',
        province_id: a.province_id || '',
        postal_code: a.postal_code || '',
        is_primary: !!a.is_primary
      },
      saving: false,
      error: ''
    }
  },
  computed: {
    ids() {
      const id = key => `${this.idPrefix}-${key}`
      return { street: id('street'), city: id('city'), province: id('province'), zip: id('zip'), recipient: id('recipient') }
    },
    submitLabel() {
      return this.saving ? 'Guardando…' : this.submitText
    }
  },
  methods: {
    cancel() {
      this.$emit('cancel')
    },
    async submit() {
      const f = this.form
      if (!f.street.trim() || !f.city.trim() || !f.province_id) {
        this.error = 'Completá calle y número, ciudad y provincia.'
        return
      }
      this.saving = true
      this.error = ''
      try {
        const id = await saveAddress(f)
        this.$emit('saved', id)
      } catch (e) {
        console.error('Error saving address:', e)
        this.error = 'No pudimos guardar el domicilio. Intentá de nuevo.'
      } finally {
        this.saving = false
      }
    }
  },
  mounted() {
    this.$refs.firstField?.focus()
  }
}
</script>

<template>
  <form class="flex flex-col gap-4" novalidate @submit.prevent="submit">
    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
      <div class="sm:col-span-2">
        <label :for="ids.street" class="field-label">Calle y número</label>
        <input :id="ids.street" ref="firstField" v-model="form.street" type="text" autocomplete="street-address"
          class="field-input" placeholder="Ej: Av. Santa Fe 1234, piso 3" />
      </div>
      <div>
        <label :for="ids.city" class="field-label">Ciudad</label>
        <input :id="ids.city" v-model="form.city" type="text" autocomplete="address-level2" class="field-input" />
      </div>
      <div>
        <label :for="ids.province" class="field-label">Provincia</label>
        <select :id="ids.province" v-model="form.province_id" class="field-input">
          <option value="" disabled>Elegí una provincia</option>
          <option v-for="p in provinces" :key="p.id" :value="p.id">{{ p.name }}</option>
        </select>
      </div>
      <div>
        <label :for="ids.zip" class="field-label">Código postal</label>
        <input :id="ids.zip" v-model="form.postal_code" type="text" inputmode="numeric" autocomplete="postal-code" class="field-input" />
      </div>
      <div>
        <label :for="ids.recipient" class="field-label">Quién recibe <span class="font-normal text-gray-600">(opcional)</span></label>
        <input :id="ids.recipient" v-model="form.recipient_name" type="text" autocomplete="name" class="field-input" />
      </div>
    </div>

    <label v-if="showPrimary" class="flex items-center gap-3 text-sm text-gray-800">
      <input v-model="form.is_primary" type="checkbox" class="field-checkbox" />
      Usar como domicilio principal
    </label>

    <p v-if="error" class="msg msg-error" role="alert">{{ error }}</p>

    <div class="modal-buttons">
      <button v-if="canCancel" type="button" class="button button-neutral" @click="cancel">Cancelar</button>
      <button type="submit" class="button button-primary" :disabled="saving">{{ submitLabel }}</button>
    </div>
  </form>
</template>
