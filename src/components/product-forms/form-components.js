// Componente de formulario para cada tipo de publicación (lo usan Publicar y Editar).
import SupplyForm from './SupplyForm.vue'
import ProsthesisForm from './ProsthesisForm.vue'
import PlasterForm from './PlasterForm.vue'
import RentalForm from './RentalForm.vue'

export const FORM_COMPONENTS = {
  supply: SupplyForm,
  prosthesis: ProsthesisForm,
  plaster: PlasterForm,
  rental: RentalForm
}
