<script>
/** Etiqueta "No disponible" de un producto pausado o eliminado. El motivo queda también como ayuda al pasar el mouse. */
export default {
    name: 'UnavailableBadge',
    props: {
        reason: { type: String, default: '' },
        compact: { type: Boolean, default: false }
    }
}
</script>

<template>
    <p class="inline-block mt-1 mb-0 px-2 py-0.5 rounded-md bg-gray-200 text-gray-800 text-xs font-semibold" :title="reason || null">
        No disponible<template v-if="reason && !compact"> · {{ reason }}</template>
    </p>
</template>
