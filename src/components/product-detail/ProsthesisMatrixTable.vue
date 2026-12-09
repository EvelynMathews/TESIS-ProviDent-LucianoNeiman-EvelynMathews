<script>
import { formatPrice } from '../../services/format'

export default {
  name: 'ProsthesisMatrixTable',
  props: {
    teeth: { type: Array, required: true },
    workTypes: { type: Array, required: true },
    pricingMatrix: { type: Array, default: () => [] },
    validCombinations: { type: Array, default: () => [] },
    selected: { type: Array, required: true },
    stickyFirstColumn: { type: Boolean, default: false }
  },
  emits: ['toggle'],
  computed: {
    // Cada fila (diente) con sus celdas ya resueltas: si se puede elegir, precio y si está marcada
    rows() {
      return this.teeth.map(tooth => ({
        tooth,
        cells: this.workTypes.map(wt => {
          const price = this.priceFor(tooth, wt.id)
          return {
            workTypeId: wt.id,
            valid: this.isValid(tooth, wt.id),
            label: `Diente ${tooth.fdi_code}, ${wt.name}`,
            checked: this.isSelected(tooth.id, wt.id),
            price,
            priceLabel: `$${formatPrice(price)}`
          }
        })
      }))
    },
    firstHeaderClass() {
      return this.stickyFirstColumn ? 'sticky left-0 bg-gray-200' : ''
    },
    firstCellClass() {
      return this.stickyFirstColumn ? 'sticky left-0 bg-white' : ''
    }
  },
  methods: {
    toggle(row, cell) {
      this.$emit('toggle', row.tooth, cell.workTypeId, cell.price)
    },
    isValid(tooth, workTypeId) {
      if (!this.validCombinations || this.validCombinations.length === 0) return true
      return this.validCombinations.some(
        c => c.work_type_id === workTypeId && c.tooth_group_id === tooth.tooth_group_id
      )
    },
    priceFor(tooth, workTypeId) {
      const price = this.pricingMatrix.find(
        p => p.work_type_id === workTypeId && p.tooth_group_id === tooth.tooth_group_id
      )
      return price?.unit_price || 0
    },
    isSelected(toothId, workTypeId) {
      return this.selected.some(c => c.toothId === toothId && c.workTypeId === workTypeId)
    }
  }
}
</script>

<template>
  <div class="overflow-x-auto">
    <table class="w-full border-collapse border border-gray-300 text-sm">
      <thead>
        <tr class="bg-gray-200">
          <th class="matrix-cell text-left font-semibold" :class="firstHeaderClass">Diente</th>
          <th v-for="wt in workTypes" :key="wt.id" class="matrix-cell text-center font-semibold">{{ wt.name }}</th>
        </tr>
      </thead>
      <tbody>
        <tr v-for="row in rows" :key="row.tooth.id" class="hover:bg-gray-100">
          <td class="matrix-cell font-medium" :class="firstCellClass">{{ row.tooth.fdi_code }}</td>
          <td v-for="cell in row.cells" :key="cell.workTypeId" class="matrix-cell text-center">
            <div v-if="cell.valid">
              <input type="checkbox" class="matrix-check" :aria-label="cell.label" :checked="cell.checked" @change="toggle(row, cell)" />
              <div class="text-xs text-gray-600 mt-1">{{ cell.priceLabel }}</div>
            </div>
            <span v-else class="text-gray-300 text-xs">-</span>
          </td>
        </tr>
      </tbody>
    </table>
  </div>
</template>
