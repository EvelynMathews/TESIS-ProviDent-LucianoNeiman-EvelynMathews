<script>
/** Etiqueta "No disponible" de un producto pausado o eliminado. El motivo queda también como ayuda al pasar el mouse. */
export default {
    name: 'UnavailableBadge',
    props: {
        reason: { type: String, default: '' },
        compact: { type: Boolean, default: false }
    },
    computed: {
        title() {
            return this.reason || null
        },
        showReason() {
            return Boolean(this.reason) && !this.compact
        }
    }
}
</script>

<template>
    <p class="unavailable-badge" :title="title">
        No disponible<template v-if="showReason"> · {{ reason }}</template>
    </p>
</template>
