<script>
/**
 * Tarjeta de producto/servicio del catálogo.
 * Toda la tarjeta lleva al detalle (enlace extendido sobre el título). Los insumos se pueden
 * agregar al carrito directamente; prótesis, yeso y alquiler necesitan configurarse en el detalle.
 */
import ProductRating from './ProductRating.vue'
import CardPrice from './product-card/CardPrice.vue'
import CardCartButton from './product-card/CardCartButton.vue'

const TYPE_LABELS = {
    RENTAL: 'Alquiler',
    PROSTHESIS: 'Prótesis',
    PLASTER_SERVICE: 'Modelado en yeso',
}

const TYPE_BADGE_CLASSES = {
    RENTAL: 'bg-primary-700 text-white',
    PROSTHESIS: 'bg-accent-700 text-white',
    PLASTER_SERVICE: 'bg-secondary-700 text-white',
}

export default {
    name: 'ProductCard',
    components: { ProductRating, CardPrice, CardCartButton },
    props: {
        product: {
            type: Object,
            required: true
        },
        headingLevel: {
            type: Number,
            default: 2,
            validator: (value) => [2, 3, 4].includes(value)
        }
    },
    data() {
        return {
            imageFailed: false,
        }
    },
    computed: {
        headingTag() {
            return `h${this.headingLevel}`
        },
        isSupply() {
            return this.product.product_type === 'SUPPLY'
        },
        sellerPath() {
            return `/usuario/${this.product.seller?.id}`
        },
        sellerInitials() {
            return this.initials(this.product.seller?.username)
        },
        badgeClass() {
            return [this.typeBadgeClass, { 'max-[359px]:top-10': this.isOutOfStock }]
        },
        imageSrc() {
            return (!this.imageFailed && this.product.image) || '/placeholder-product.svg'
        },
        isOutOfStock() {
            return ['SUPPLY', 'RENTAL'].includes(this.product.product_type) && this.product.stock !== null && this.product.stock <= 0
        },
        typeLabel() {
            return TYPE_LABELS[this.product.product_type] || ''
        },
        typeBadgeClass() {
            return TYPE_BADGE_CLASSES[this.product.product_type] || ''
        },
        actionLabel() {
            if (this.isOutOfStock) return 'Ver detalle'
            return this.product.product_type === 'RENTAL' ? 'Elegir fechas' : 'Configurar'
        },
        detailPath() {
            return this.product.product_type === 'SUPPLY' || !this.product.product_type
                ? `/productos/${this.product.id}`
                : `/servicios/${this.product.id}`
        }
    },
    methods: {
        onImageError() {
            this.imageFailed = true
        },
        initials(name) {
            if (!name) return '?'
            const parts = String(name).trim().split(/\s+/)
            return ((parts[0]?.[0] || '') + (parts[1]?.[0] || '')).toUpperCase() || '?'
        }
    }
}
</script>

<template>
    <article class="listing-card">
        <div class="listing-card-media">
            <img :src="imageSrc" :alt="product.name" loading="lazy" decoding="async" class="listing-card-image" @error="onImageError" />
            <span v-if="isOutOfStock" class="listing-badge listing-badge-stock">Sin stock</span>
            <span v-if="typeLabel" class="listing-badge top-2 right-2" :class="badgeClass">{{ typeLabel }}</span>
        </div>

        <div class="listing-card-body">
            <component :is="headingTag" class="listing-card-title">
                <RouterLink :to="detailPath" class="card-link">{{ product.name }}</RouterLink>
            </component>

            <ProductRating :rating="product.rating" class="mb-2" />

            <CardPrice :product="product" class="mt-1 mb-3" />

            <div class="mt-auto space-y-3">
                <CardCartButton v-if="isSupply" :product="product" :out-of-stock="isOutOfStock" />
                <RouterLink v-else :to="detailPath" tabindex="-1" aria-hidden="true" class="listing-cta listing-cta-outline">{{ actionLabel }}</RouterLink>

                <div class="flex items-center gap-2 min-w-0">
                    <img v-if="product.seller?.avatar_url" :src="product.seller.avatar_url" alt="" class="listing-seller-avatar" />
                    <span v-else aria-hidden="true" class="listing-seller-initials">{{ sellerInitials }}</span>
                    <RouterLink v-if="product.seller?.id" :to="sellerPath" class="listing-seller-link">
                        {{ product.seller?.username }}
                    </RouterLink>
                </div>
            </div>
        </div>
    </article>
</template>
