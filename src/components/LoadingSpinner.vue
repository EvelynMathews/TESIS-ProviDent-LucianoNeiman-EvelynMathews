<template>
    <div class="flex flex-col items-center justify-center py-16">
        <div class="spinner"></div>
        <p class="mt-4 text-lg font-semibold text-primary">
            {{ message }}
        </p>
    </div>
</template>

<script>
export default {
    name: 'LoadingSpinner',
    props: {
        message: {
            type: String,
            default: 'Cargando datos...'
        }
    }
}
</script>
