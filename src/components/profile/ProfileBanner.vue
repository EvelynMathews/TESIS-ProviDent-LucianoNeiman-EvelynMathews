<script>
/** Encabezado de perfil con franja de color, foto (o iniciales) y datos. Lo usan Mi perfil y el perfil público. */
export default {
  name: 'ProfileBanner',
  props: {
    avatar: { type: String, default: '' },
    avatarAlt: { type: String, default: '' },
    initials: { type: String, default: '?' }
  },
  data() {
    return { failed: false }
  },
  computed: {
    showImage() {
      return Boolean(this.avatar) && !this.failed
    }
  },
  watch: {
    avatar() {
      this.failed = false
    }
  },
  methods: {
    onError() {
      this.failed = true
    }
  }
}
</script>

<template>
  <div class="profile-banner">
    <div class="profile-banner-stripe"></div>
    <div class="px-6 pb-6">
      <div class="profile-banner-row">
        <div class="profile-avatar">
          <img v-if="showImage" :src="avatar" :alt="avatarAlt" class="w-full h-full object-cover" @error="onError" />
          <div v-else class="profile-avatar-initials" aria-hidden="true">{{ initials }}</div>
        </div>
        <div class="profile-banner-info">
          <slot />
        </div>
        <slot name="actions" />
      </div>
      <slot name="footer" />
    </div>
  </div>
</template>
