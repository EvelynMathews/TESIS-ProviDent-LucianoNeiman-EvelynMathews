/**
 * Pasa una publicación guardada al formato de los formularios (para editarla)
 * y arma lo que espera cada función `update...Product` al guardar.
 */
import {
  updateSupplyProduct,
  updateProsthesisProduct,
  updatePlasterServiceProduct,
  updateRentalProduct,
  loadWorkTypes,
  loadToothGroups
} from '../../services/products'
import { emptyForms, supplyUnitLabel, SUPPLY_UNITS } from './listing-form'

export const FORM_TYPES = { SUPPLY: 'supply', PROSTHESIS: 'prosthesis', PLASTER_SERVICE: 'plaster', RENTAL: 'rental' }

// La base guarda los períodos como '1 day' / '7 days' / '30 days'
const RENTAL_PERIODS = {
  '1 day': 'priceDay', DAY: 'priceDay',
  '7 days': 'priceWeek', WEEK: 'priceWeek',
  '30 days': 'priceMonth', MONTH: 'priceMonth'
}

function keyByName(rows, rules) {
  const map = {}
  rows.forEach(row => {
    const name = row.name.toLowerCase()
    const rule = rules.find(([text]) => name.includes(text))
    if (rule) map[row.id] = rule[1]
  })
  return map
}

async function fillPricingMatrix(matrix, prices) {
  if (!prices.length) return
  const [workTypes, toothGroups] = await Promise.all([loadWorkTypes(), loadToothGroups()])
  const workTypeKey = keyByName(workTypes, [['corona', 'corona_total'], ['carilla', 'carilla'], ['incrusta', 'incrustacion'], ['puente', 'puente']])
  const groupKey = keyByName(toothGroups, [['anterior', 'anterior'], ['premolar', 'premolar'], ['molar', 'molar']])

  prices.forEach(price => {
    const row = matrix[workTypeKey[price.work_type_id]]
    const group = groupKey[price.tooth_group_id]
    if (row && group) row[group] = price.unit_price
  })
}

const FILLERS = {
  supply(form, product) {
    form.price = product.price
    form.stock = product.stock
    form.sku = product.sku || ''
    if (SUPPLY_UNITS.some(u => u.value === product.unit)) {
      form.unit = product.unit
    } else {
      form.unit = 'otro'
      form.unitCustom = product.unit || ''
    }
  },
  prosthesis(form, product) {
    form.material = product.material_id || ''
    form.deliveryTime = product.manufacturing_days || ''
    return fillPricingMatrix(form.pricingMatrix, product.pricing_matrix || [])
  },
  plaster(form, product) {
    form.basePrice = product.price || product.base_price
    form.deliveryTime = product.manufacturing_days || ''
  },
  rental(form, product) {
    form.stock = product.stock_qty ?? product.stock ?? ''
    for (const rp of product.rental_pricing || []) {
      const field = RENTAL_PERIODS[rp.period]
      if (field) form[field] = rp.price
    }
  }
}

/** Formulario precargado con los datos actuales de la publicación. */
export async function formFromProduct(type, product) {
  const form = emptyForms[type]()
  form.name = product.name || ''
  form.description = product.description || ''
  form.imagePreview = product.image || null
  form.is_active = product.is_active !== false
  await FILLERS[type](form, product)
  return form
}

const SAVERS = {
  supply: (id, f) => updateSupplyProduct(id, {
    name: f.name,
    description: f.description,
    unit_price: parseFloat(f.price),
    unit_label: supplyUnitLabel(f),
    stock_qty: parseInt(f.stock, 10),
    sku: f.sku || null,
    imageFile: f.imageFile,
    is_active: f.is_active
  }),
  prosthesis: (id, f) => updateProsthesisProduct(id, {
    name: f.name,
    description: f.description,
    materialId: f.material || null,
    pricingMatrix: f.pricingMatrix,
    deliveryTime: f.deliveryTime,
    imageFile: f.imageFile,
    is_active: f.is_active
  }),
  plaster: (id, f) => updatePlasterServiceProduct(id, {
    name: f.name,
    description: f.description,
    base_price: parseFloat(f.basePrice),
    deliveryTime: f.deliveryTime,
    imageFile: f.imageFile,
    is_active: f.is_active
  }),
  rental: (id, f) => updateRentalProduct(id, {
    name: f.name,
    description: f.description,
    stock_qty: parseInt(f.stock, 10),
    priceDay: f.priceDay || null,
    priceWeek: f.priceWeek || null,
    priceMonth: f.priceMonth || null,
    imageFile: f.imageFile,
    is_active: f.is_active
  })
}

/** Guarda los cambios con la función que corresponde al tipo. */
export function saveListing(id, type, form) {
  return SAVERS[type](id, form)
}
