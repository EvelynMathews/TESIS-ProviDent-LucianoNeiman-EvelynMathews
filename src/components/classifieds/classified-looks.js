// Las tarjetas de avisos alternan entre estos tres estilos; el modal usa el fondo de la tarjeta que se abrió.
export const CLASSIFIED_LOOKS = [
  { card: 'bg-white border-2 border-gray-200', icon: 'bg-primary-soft/20 text-primary', button: 'bg-primary text-white', modal: 'bg-linear-135 from-primary-50 to-secondary-soft' },
  { card: 'bg-linear-135 from-pastel-green-100 to-pastel-green-200', icon: 'bg-white/40 text-gray-700', button: 'bg-gray-700 text-white hover:bg-gray-800', modal: 'bg-linear-135 from-pastel-green-100 to-pastel-green-200' },
  { card: 'bg-linear-135 from-pastel-blue-100 to-pastel-blue-200', icon: 'bg-white/40 text-gray-700', button: 'bg-white text-gray-700 hover:bg-gray-50', modal: 'bg-linear-135 from-pastel-blue-100 to-pastel-blue-200' }
]

export function lookFor(index) {
  return CLASSIFIED_LOOKS[index % CLASSIFIED_LOOKS.length]
}
