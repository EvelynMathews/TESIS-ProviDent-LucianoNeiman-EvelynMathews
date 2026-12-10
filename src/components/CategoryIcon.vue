<!--
 * Iconos de categoría del catálogo, todos con el mismo estilo (trazo de 1.75px, 24x24).
 * Recibe `icon`: 'supply' | 'prosthesis' | 'plaster' | 'rental'. Cualquier otro valor muestra una grilla.
 -->

<template>
    <svg class="w-full h-full" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round"
        stroke-linejoin="round" viewBox="0 0 24 24" aria-hidden="true">
        <component :is="shape.tag" v-for="(shape, index) in shapes" :key="index" v-bind="shape.attrs" />
    </svg>
</template>

<script>
import { CATEGORY_ICONS } from './icons/category-icons.js'

export default {
    name: 'CategoryIcon',
    props: {
        icon: {
            type: String,
            default: 'all'
        }
    },
    computed: {
        shapes() {
            return CATEGORY_ICONS[this.icon] || CATEGORY_ICONS.all
        }
    }
}
</script>
