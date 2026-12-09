/**
 * Ayudas compartidas por las tablas del panel de administración (productos, usuarios, anuncios, noticias).
 * Así el HTML solo llama a un método y no tiene condiciones adentro.
 */
export default {
    methods: {
        // Un guion cuando falta el dato
        orDash(value) {
            return value ?? '-'
        },
        statusClass(isOn) {
            return isOn ? 'active' : 'inactive'
        },
        // Clase en minúsculas a partir de un código (SUPPLY, ADMIN…)
        codeClass(code) {
            return String(code || '').toLowerCase()
        },
        isBusy(row) {
            return Boolean(row) && this.busyId === row.id
        }
    }
}
