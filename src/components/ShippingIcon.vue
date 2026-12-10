<!--
 * Iconos de envíos, con el mismo estilo que CategoryIcon (trazo de 1.75px, 24x24).
 * Recibe `icon`: 'truck' | 'price' | 'clock' | 'pin' | 'country' | 'map' | 'package'.
 * El tamaño y el color se pasan con clases desde afuera (ej: class="w-5 h-5 text-primary").
 -->

<template>
    <svg class="shrink-0" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round"
        stroke-linejoin="round" viewBox="0 0 24 24" aria-hidden="true">
        <component :is="shape.tag" v-for="(shape, index) in shapes" :key="index" v-bind="shape.attrs" />
    </svg>
</template>

<script>
import { SHIPPING_ICONS } from './icons/shipping-icons.js'

export default {
    name: 'ShippingIcon',
    props: {
        icon: {
            type: String,
            default: 'package'
        }
    },
    computed: {
        shapes() {
            return SHIPPING_ICONS[this.icon] || SHIPPING_ICONS.package
        }
    }
}
</script>
