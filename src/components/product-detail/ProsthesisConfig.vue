<script>
import ProsthesisMatrixTable from './ProsthesisMatrixTable.vue'
import { formatPrice } from '../../services/format'

export default {
  name: 'ProsthesisConfig',
  components: { ProsthesisMatrixTable },
  props: {
    product: { type: Object, required: true },
    workTypes: { type: Array, default: () => [] },
    toothGroups: { type: Array, default: () => [] },
    teeth: { type: Array, default: () => [] },
    validCombinations: { type: Array, default: () => [] },
    mode: { type: String, default: 'default' },
    adding: { type: Boolean, default: false }
  },
  emits: ['add-to-cart'],
  data() {
    return {
      selectedWorkType: null,
      selectedTeethIds: [],
      selectedCombinations: [] // [{ toothId, workTypeId, price }]
    }
  },
  computed: {
    noTeethOptions() {
      return this.teethOptions.length === 0
    },
    hasPriceRows() {
      return this.priceRows.length > 0
    },
    // Solo los trabajos que el vendedor ofrece (con precio)
    offeredWorkTypes() {
      const ids = new Set((this.product.pricing_matrix || []).filter(p => p.unit_price > 0).map(p => p.work_type_id))
      return this.workTypes.filter(wt => ids.has(wt.id))
    },
    isDefault() {
      return this.mode === 'default'
    },
    isMatrix() {
      return this.mode === 'matrix'
    },
    isQuadrants() {
      return this.mode === 'matrix4'
    },
    totalLabel() {
      return `$${formatPrice(this.totalPrice)}`
    },
    teethCountLabel() {
      const n = this.selectedTeethIds.length
      return n === 1 ? '1 pieza seleccionada' : `${n} piezas seleccionadas`
    },
    combinationsLabel() {
      return `${this.selectedCombinations.length} combinación(es) seleccionada(s)`
    },
    priceRows() {
      return this.priceSummaryForWorkType.map(item => ({ ...item, priceLabel: `$${formatPrice(item.price)}` }))
    },
    teethOptions() {
      return this.availableTeethForWorkType.map(item => ({
        id: item.tooth.id,
        inputId: `tooth-${item.tooth.id}`,
        name: `Diente ${item.tooth.fdi_code}`,
        group: `(${item.group_name})`,
        priceLabel: `$${formatPrice(item.price)}`
      }))
    },
    addDisabled() {
      return this.adding || this.selectionCount === 0
    },
    addLabel() {
      return this.adding ? 'Agregando…' : 'Agregar pedido al carrito'
    },
    isMatrixMode() {
      return this.mode === 'matrix' || this.mode === 'matrix4'
    },
    selectionCount() {
      return this.isMatrixMode ? this.selectedCombinations.length : this.selectedTeethIds.length
    },
    totalPrice() {
      if (this.isMatrixMode) {
        return this.selectedCombinations.reduce((total, combo) => total + (combo.price || 0), 0)
      }
      return this.selectedTeethIds.reduce((total, toothId) => {
        const tooth = this.availableTeethForWorkType.find(t => t.tooth.id === toothId)
        return total + (tooth?.price || 0)
      }, 0)
    },
    availableTeethForWorkType() {
      if (!this.selectedWorkType) return []
      if (!this.teeth || this.teeth.length === 0) return []

      const groupPrices = {}
      this.product.pricing_matrix.forEach(p => {
        if (p.work_type_id === this.selectedWorkType && p.unit_price > 0) {
          groupPrices[p.tooth_group_id] = p.unit_price
        }
      })

      return this.teeth
        .filter(tooth => groupPrices[tooth.tooth_group_id])
        .map(tooth => {
          const group = this.toothGroups.find(g => g.id === tooth.tooth_group_id)
          return {
            tooth: tooth,
            group_name: group?.name || '',
            price: groupPrices[tooth.tooth_group_id]
          }
        })
    },
    priceSummaryForWorkType() {
      if (!this.selectedWorkType) return []
      if (!this.product.pricing_matrix) return []

      const uniqueGroups = {}
      this.product.pricing_matrix.forEach(p => {
        if (p.work_type_id === this.selectedWorkType) {
          const group = this.toothGroups.find(g => g.id === p.tooth_group_id)
          if (group && !uniqueGroups[p.tooth_group_id]) {
            uniqueGroups[p.tooth_group_id] = {
              groupName: group.name,
              price: p.unit_price
            }
          }
        }
      })
      return Object.values(uniqueGroups)
    },
    teethByQuadrant() {
      if (!this.teeth || this.teeth.length === 0) return {}
      const quadrant = (from, to) => this.teeth
        .filter(t => t.fdi_code >= from && t.fdi_code <= to)
        .sort((a, b) => a.fdi_code - b.fdi_code)
      return {
        1: quadrant(11, 18),
        2: quadrant(21, 28),
        3: quadrant(31, 38),
        4: quadrant(41, 48)
      }
    }
  },
  watch: {
    selectedWorkType() {
      if (!this.isMatrixMode) {
        this.selectedTeethIds = []
      }
    }
  },
  created() {
    if (!this.isMatrixMode && this.offeredWorkTypes.length > 0) {
      this.selectedWorkType = this.offeredWorkTypes[0].id
    }
  },
  methods: {
    add() {
      this.$emit('add-to-cart')
    },
    formatPrice,
    toggleCombination(tooth, workTypeId, price) {
      const index = this.selectedCombinations.findIndex(
        c => c.toothId === tooth.id && c.workTypeId === workTypeId
      )
      if (index >= 0) {
        this.selectedCombinations.splice(index, 1)
      } else {
        this.selectedCombinations.push({ toothId: tooth.id, workTypeId, price })
      }
    },
    cartItem() {
      return {
        price: this.totalPrice,
        quantity: 1,
        typeSpecificData: {
          options_json: {
            workType: this.selectedWorkType,
            teeth: this.selectedTeethIds,
            combinations: this.selectedCombinations,
            mode: this.mode
          }
        }
      }
    }
  }
}
</script>

<template>
  <div v-if="isDefault" class="config-box">
    <h2 class="config-title">Configurá tu pedido</h2>

    <div class="mb-4">
      <label for="work-type" class="field-label">1. Tipo de trabajo</label>
      <select id="work-type" v-model="selectedWorkType" class="field-input">
        <option v-for="wt in offeredWorkTypes" :key="wt.id" :value="wt.id">{{ wt.name }}</option>
      </select>
    </div>

    <div v-if="hasPriceRows" class="mb-4">
      <h4 class="text-sm font-semibold text-gray-700 mb-2">Precios por grupo de diente:</h4>
      <div class="overflow-x-auto">
        <table class="w-full border-collapse border border-gray-300 rounded-lg">
          <thead>
            <tr class="bg-gray-100">
              <th class="price-cell text-left font-semibold">Grupo de Diente</th>
              <th class="price-cell text-right font-semibold">Precio por Pieza</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="item in priceRows" :key="item.groupName">
              <td class="price-cell">{{ item.groupName }}</td>
              <td class="price-cell text-right font-semibold">{{ item.priceLabel }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>

    <div class="mb-4">
      <p id="teeth-label" class="field-label">2. Piezas dentales</p>
      <div v-if="!selectedWorkType" class="config-empty">Primero seleccioná un tipo de trabajo</div>
      <div v-else-if="noTeethOptions" class="config-empty">No hay piezas disponibles para este tipo de trabajo</div>
      <div v-else role="group" aria-labelledby="teeth-label" class="teeth-list">
        <div v-for="item in teethOptions" :key="item.id" class="tooth-option">
          <input :id="item.inputId" v-model="selectedTeethIds" type="checkbox" :value="item.id" class="tooth-check" />
          <label :for="item.inputId" class="tooth-label">
            <span class="text-sm font-medium text-gray-700">{{ item.name }} <span class="text-gray-500">{{ item.group }}</span></span>
            <span class="text-sm font-semibold text-secondary">{{ item.priceLabel }}</span>
          </label>
        </div>
      </div>
    </div>

    <div class="config-total">
      <p class="text-lg text-gray-700 mb-2">Total: <span class="config-total-value">{{ totalLabel }}</span></p>
      <p class="text-sm text-gray-600">{{ teethCountLabel }}</p>
    </div>
  </div>

  <div v-if="isMatrix" class="config-box">
    <h2 class="config-title">Configurá tu pedido</h2>

    <ProsthesisMatrixTable :teeth="teeth" :work-types="workTypes" :pricing-matrix="product.pricing_matrix"
      :valid-combinations="validCombinations" :selected="selectedCombinations" sticky-first-column
      @toggle="toggleCombination" />

    <div class="config-total mt-4">
      <p class="text-lg text-gray-700 mb-2">Total: <span class="config-total-value">{{ totalLabel }}</span></p>
      <p class="text-xs text-gray-500">{{ combinationsLabel }}</p>
    </div>
  </div>

  <div v-if="isQuadrants" class="config-box">
    <h2 class="config-title">Configurá tu pedido por cuadrante</h2>

    <div v-for="(quadrantTeeth, quadrant) in teethByQuadrant" :key="quadrant" class="mb-6">
      <h4 class="font-semibold text-gray-700 mb-2">Cuadrante {{ quadrant }}</h4>
      <ProsthesisMatrixTable :teeth="quadrantTeeth" :work-types="workTypes" :pricing-matrix="product.pricing_matrix"
        :valid-combinations="validCombinations" :selected="selectedCombinations"
        @toggle="toggleCombination" />
    </div>

    <div class="config-total">
      <p class="text-lg text-gray-700 mb-2">Total: <span class="config-total-value">{{ totalLabel }}</span></p>
      <p class="text-xs text-gray-500">{{ combinationsLabel }}</p>
    </div>
  </div>

  <slot />

  <button type="button" class="button button-lg button-block button-primary mb-2" :disabled="addDisabled" :aria-busy="adding" @click="add">{{ addLabel }}</button>
  <p v-if="!selectionCount" class="text-sm text-gray-600 mb-6">Elegí al menos una pieza para continuar.</p>
</template>
