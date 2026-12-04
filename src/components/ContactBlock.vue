<script>
/**
 * Bloque de contacto directo para una orden pagada.
 * Muestra el nombre, el teléfono y el email de la contraparte (comprador o vendedor), con acciones rápidas:
 * WhatsApp, llamar, enviar email y copiar. El backend solo devuelve el teléfono cuando la orden está en un
 * estado permitido y quien pide es el comprador o el vendedor; acá solo rendereamos lo que recibimos.
 */
import { showToast } from '../services/toast'

export default {
    name: 'ContactBlock',
    props: {
        name: { type: String, default: '' },
        phone: { type: String, default: '' },
        email: { type: String, default: '' },
        role: { type: String, default: 'contraparte' }, // 'vendedor' | 'comprador'
        orderLabel: { type: String, default: '' },
    },
    computed: {
        hasPhone() {
            return !!this.phone
        },
        waUrl() {
            if (!this.hasPhone) return ''
            const digits = String(this.phone).replace(/[^\d]/g, '')
            const msg = this.orderLabel
                ? `Hola, te escribo por el pedido ${this.orderLabel} de ProviDent.`
                : 'Hola, te escribo por un pedido de ProviDent.'
            return `https://wa.me/${digits}?text=${encodeURIComponent(msg)}`
        },
        telUrl() {
            return this.hasPhone ? `tel:${this.phone}` : ''
        },
        phoneDisplay() {
            return this.phone || ''
        },
        mailUrl() {
            if (!this.email) return ''
            const subject = this.orderLabel ? `Pedido ${this.orderLabel} de ProviDent` : 'Pedido de ProviDent'
            return `mailto:${this.email}?subject=${encodeURIComponent(subject)}`
        },
        missingMessage() {
            const who = this.role === 'vendedor' ? 'El vendedor' : (this.role === 'comprador' ? 'El comprador' : 'Esta persona')
            return this.email
                ? `${who} todavía no cargó su teléfono. Mientras tanto podés escribirle por email.`
                : `${who} todavía no cargó su teléfono.`
        }
    },
    methods: {
        async copy(text, label) {
            try {
                await navigator.clipboard.writeText(text)
                showToast(`${label} copiado`)
            } catch {
                showToast('No pudimos copiar. Copialo a mano.', 'error')
            }
        }
    }
}
</script>

<template>
    <div class="rounded-xl border border-gray-200 bg-gray-50/60 p-4">
        <p class="m-0 text-sm text-gray-600">{{ role === 'vendedor' ? 'Vendedor' : (role === 'comprador' ? 'Comprador' : 'Contacto') }}</p>
        <p v-if="name" class="m-0 font-semibold text-gray-900">{{ name }}</p>

        <template v-if="hasPhone">
            <p class="m-0 mt-1 text-gray-800 tabular-nums tracking-wide" :aria-label="`Teléfono: ${phoneDisplay}`">{{ phoneDisplay }}</p>

            <div class="mt-3 flex flex-wrap gap-2">
                <a :href="waUrl" target="_blank" rel="noopener noreferrer"
                    class="inline-flex items-center gap-2 h-10 px-4 text-sm font-semibold rounded-lg bg-[#25D366] text-white hover:brightness-95 transition">
                    <svg class="w-4 h-4" fill="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                        <path d="M17.472 14.382c-.297-.149-1.758-.867-2.03-.967-.273-.099-.471-.148-.67.15-.197.297-.767.966-.94 1.164-.173.199-.347.223-.644.075-.297-.15-1.255-.463-2.39-1.475-.883-.788-1.48-1.761-1.653-2.059-.173-.297-.018-.458.13-.606.134-.133.298-.347.446-.52.149-.174.198-.298.298-.497.099-.198.05-.371-.025-.52-.075-.149-.669-1.612-.916-2.207-.242-.579-.487-.5-.669-.51-.173-.008-.371-.01-.57-.01-.198 0-.52.074-.792.372-.272.297-1.04 1.016-1.04 2.479 0 1.462 1.065 2.875 1.213 3.074.149.198 2.096 3.2 5.077 4.487.709.306 1.262.489 1.694.625.712.227 1.36.195 1.871.118.571-.085 1.758-.719 2.006-1.413.248-.694.248-1.289.173-1.413-.074-.124-.272-.198-.57-.347m-5.421 7.403h-.004a9.87 9.87 0 01-5.031-1.378l-.361-.214-3.741.982.998-3.648-.235-.374a9.86 9.86 0 01-1.51-5.26c.001-5.45 4.436-9.884 9.888-9.884 2.64 0 5.122 1.03 6.988 2.898a9.825 9.825 0 012.893 6.994c-.003 5.45-4.437 9.884-9.885 9.884m8.413-18.297A11.815 11.815 0 0012.05 0C5.495 0 .16 5.335.157 11.892c0 2.096.547 4.142 1.588 5.945L.057 24l6.305-1.654a11.882 11.882 0 005.683 1.448h.005c6.554 0 11.89-5.335 11.893-11.893a11.821 11.821 0 00-3.48-8.413z"/>
                    </svg>
                    WhatsApp
                </a>
                <a :href="telUrl"
                    class="inline-flex items-center gap-2 h-10 px-4 text-sm font-semibold rounded-lg border-2 border-primary text-primary hover:bg-primary-50 transition">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 5a2 2 0 012-2h2.28a1 1 0 01.95.68l1.5 4.5a1 1 0 01-.5 1.2l-1.8.9a11 11 0 005.3 5.3l.9-1.8a1 1 0 011.2-.5l4.5 1.5a1 1 0 01.68.95V19a2 2 0 01-2 2A16 16 0 013 5z" />
                    </svg>
                    Llamar
                </a>
                <button type="button" @click="copy(phone, 'Teléfono')"
                    class="inline-flex items-center gap-2 h-10 px-4 text-sm font-semibold rounded-lg border border-gray-300 text-gray-700 hover:bg-white transition">
                    <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                        <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 16H6a2 2 0 01-2-2V6a2 2 0 012-2h8a2 2 0 012 2v2m-6 12h8a2 2 0 002-2v-8a2 2 0 00-2-2h-8a2 2 0 00-2 2v8a2 2 0 002 2z" />
                    </svg>
                    Copiar
                </button>
            </div>

        </template>

        <p v-else class="m-0 mt-2 text-sm text-gray-600">{{ missingMessage }}</p>

        <div v-if="email" class="mt-3 flex flex-wrap items-center gap-2">
            <a :href="mailUrl"
                class="inline-flex items-center gap-2 h-10 px-4 text-sm font-semibold rounded-lg border-2 border-primary text-primary hover:bg-primary-50 transition">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 8l7.89 5.26a2 2 0 002.22 0L21 8M5 19h14a2 2 0 002-2V7a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z" />
                </svg>
                Enviar email
            </a>
            <button type="button" @click="copy(email, 'Email')"
                class="inline-flex items-center gap-2 h-10 px-4 text-sm font-semibold rounded-lg border border-gray-300 text-gray-700 hover:bg-white transition max-w-full">
                <span class="truncate">{{ email }}</span>
                <span class="sr-only">(copiar)</span>
            </button>
        </div>

        <p v-if="hasPhone || email" class="m-0 mt-3 text-xs text-gray-600">Usá este contacto solo para coordinar esta compra.</p>
    </div>
</template>
