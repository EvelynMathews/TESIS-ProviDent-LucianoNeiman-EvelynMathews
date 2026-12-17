<script>
import { SUPPORT } from '../../config/support'

export default {
  name: 'ClassifiedsPublishCta',
  data() {
    return {
      supportEmail: SUPPORT.email
    }
  },
  computed: {
    mailto() {
      return `mailto:${SUPPORT.email}?subject=${encodeURIComponent('Clasificados ProviDent')}`
    }
  }
}
</script>

<template>
  <section class="classifieds-cta" aria-labelledby="classifieds-cta-title">
    <div class="classifieds-cta-icon">
      <svg class="w-7 h-7" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24" aria-hidden="true">
        <path stroke-linecap="round" stroke-linejoin="round" d="M11 5.882V19.24a1.76 1.76 0 01-3.417.592l-2.147-6.15M18 13a3 3 0 100-6M5.436 13.683A4.001 4.001 0 017 6h1.832c4.1 0 7.625-1.234 9.168-3v14c-1.543-1.766-5.067-3-9.168-3H7a3.988 3.988 0 01-1.564-.317z" />
      </svg>
    </div>
    <div class="flex-1">
      <h2 id="classifieds-cta-title" class="font-heading text-xl font-bold mb-1">¿Querés publicar tu aviso en Clasificados?</h2>
      <p class="text-white/90 text-sm m-0">
        Escribinos a <strong class="break-all">{{ supportEmail }}</strong> con el asunto
        <strong>“Clasificados ProviDent”</strong> y contanos el puesto que estás buscando cubrir.
      </p>
    </div>
    <a :href="mailto" class="button button-lg button-white w-full md:w-auto flex-shrink-0">Enviar email</a>
  </section>
</template>
