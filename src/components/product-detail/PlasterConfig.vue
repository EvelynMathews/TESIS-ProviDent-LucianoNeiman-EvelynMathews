<script>
export default {
  name: 'PlasterConfig',
  props: {
    product: { type: Object, required: true },
    adding: { type: Boolean, default: false }
  },
  emits: ['add-to-cart'],
  data() {
    return {
      description: '',
      error: ''
    }
  },
  computed: {
    descriptionLength() {
      return this.description.trim().length
    },
    countLabel() {
      return `${this.descriptionLength} / mínimo 10 caracteres`
    },
    addLabel() {
      return this.adding ? 'Agregando…' : 'Agregar pedido al carrito'
    }
  },
  methods: {
    add() {
      this.$emit('add-to-cart')
    },
    validate() {
      this.error = ''

      if (!this.description || this.descriptionLength === 0) {
        this.error = 'Debes describir lo que necesitas'
        return false
      }

      if (this.descriptionLength < 10) {
        this.error = 'La descripción debe tener al menos 10 caracteres'
        return false
      }

      return true
    },
    cartItem() {
      if (!this.validate()) return null
      return {
        price: this.product.base_price,
        quantity: 1,
        typeSpecificData: {
          plaster: { custom_description: this.description.trim() }
        }
      }
    },
    reset() {
      this.description = ''
    }
  }
}
</script>

<template>
  <div class="config-box">
    <label for="plaster-description" class="block font-heading font-semibold text-gray-800 mb-1">¿Qué necesitás?</label>
    <p id="plaster-description-hint" class="text-sm text-gray-600 mb-3">Contale al laboratorio el tipo de modelo, cantidad y cualquier detalle importante.</p>
    <textarea id="plaster-description" v-model="description" rows="4" class="field-input resize-y"
      placeholder="Ej: 2 modelos de trabajo en yeso tipo IV, arcada superior completa"
      aria-describedby="plaster-description-hint plaster-description-count" :aria-invalid="Boolean(error)"></textarea>
    <p v-if="error" class="field-error" role="alert">{{ error }}</p>
    <p id="plaster-description-count" class="field-hint">{{ countLabel }}</p>
  </div>

  <slot />

  <button type="button" class="button button-lg button-block button-primary mb-6 disabled:opacity-70" :disabled="adding" @click="add">{{ addLabel }}</button>
</template>
