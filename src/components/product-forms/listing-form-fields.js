/**
 * Lo que comparten los cuatro formularios de publicación (insumo, prótesis, yeso y alquiler):
 * las props, la imagen y los textos que cambian entre publicar y editar.
 */
import { setImage, clearImage } from './listing-form'

export default {
  props: {
    form: { type: Object, required: true },
    isNew: { type: Boolean, default: false }
  },
  emits: ['invalid'],
  computed: {
    imageLabel() {
      return this.isNew ? 'Imagen *' : 'Imagen'
    },
    // Al publicar hace falta al menos 1; al editar se acepta 0 (queda "Sin stock")
    stockMin() {
      return this.isNew ? 1 : 0
    }
  },
  methods: {
    onImage(file) {
      setImage(this.form, file)
    },
    onRemoveImage() {
      clearImage(this.form)
    },
    onInvalidImage(message) {
      this.$emit('invalid', message)
    }
  }
}
