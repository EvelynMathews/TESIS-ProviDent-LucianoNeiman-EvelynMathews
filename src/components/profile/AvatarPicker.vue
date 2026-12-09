<script>
/** Foto de perfil con botón para elegir una nueva. Emite `select` con el archivo elegido o `error` si no sirve. */
import { imageFileError, IMAGE_HINT } from '../../services/image-compress'

export default {
  name: 'AvatarPicker',
  props: {
    preview: { type: String, default: '' },
    initials: { type: String, default: '?' }
  },
  emits: ['select'],
  data() {
    return { imageHint: IMAGE_HINT, error: '', failed: false }
  },
  computed: {
    showImage() {
      return Boolean(this.preview) && !this.failed
    }
  },
  watch: {
    preview() {
      this.failed = false
    }
  },
  methods: {
    onImageError() {
      this.failed = true
    },
    choose(event) {
      const file = event.target.files[0]
      this.error = ''
      if (!file) return
      this.error = imageFileError(file)
      if (this.error) {
        event.target.value = ''
        return
      }
      this.$emit('select', file)
    }
  }
}
</script>

<template>
  <div class="flex flex-col sm:flex-row items-center gap-5">
    <div class="avatar-preview">
      <img v-if="showImage" :src="preview" alt="Vista previa de tu foto" class="object-cover w-full h-full" @error="onImageError" />
      <span v-else class="profile-avatar-initials" aria-hidden="true">{{ initials }}</span>
    </div>
    <div class="text-center sm:text-left">
      <label for="avatar-input" class="button button-outline px-4 cursor-pointer avatar-input-label">
        Cambiar foto
        <input id="avatar-input" type="file" accept="image/*" class="sr-only" aria-describedby="avatar-hint avatar-error" @change="choose" />
      </label>
      <p id="avatar-hint" class="field-hint">{{ imageHint }}</p>
      <p v-if="error" id="avatar-error" class="field-error" role="alert">{{ error }}</p>
    </div>
  </div>
</template>
