/**
 * Planes para vendedores. Los usan la home, Configurar ventas, Mi perfil y /planes.
 * El id coincide con user_sellers.plan en la base.
 * Profesional y Premium todavía no se cobran: se pueden elegir, pero son "próximamente".
 */
export const COMMISSION_PERCENT = 5

export const PLANS = [
  {
    id: 'BASIC',
    name: 'Básico',
    price: '$0',
    icon: 'cart',
    comingSoon: false,
    cardClass: 'bg-white border-2 border-gray-200',
    iconWrapClass: 'bg-primary-soft/20',
    iconClass: 'text-primary-soft',
    nameClass: 'text-primary-700',
    features: [
      { text: 'Publicar hasta ', strong: '3 productos', after: '.' },
      { text: 'ProviDent cobra una ', strong: `comisión del ${COMMISSION_PERCENT}%`, after: ' por venta.' },
      { text: 'Perfil básico ', strong: 'sin prioridad', after: ' en búsquedas.' },
      { text: 'Ideal para ', strong: 'probar', after: ' la plataforma.' }
    ]
  },
  {
    id: 'PRO',
    name: 'Profesional',
    price: '$15.000',
    icon: 'cart',
    comingSoon: true,
    highlighted: true,
    cardClass: 'bg-linear-135 from-pastel-green-100 to-pastel-green-200',
    nameClass: 'text-secondary-800',
    features: [
      { text: 'Publicaciones ', strong: 'ilimitadas', after: '.' },
      { strong: 'Perfil destacado', after: ' con prioridad de búsquedas.' },
      { text: 'Acceso a ', strong: 'métricas básicas', after: '.' }
    ]
  },
  {
    id: 'PREMIUM',
    name: 'Premium',
    price: '$30.000',
    icon: 'clipboard',
    comingSoon: true,
    cardClass: 'bg-linear-135 from-pastel-blue-100 to-pastel-blue-200',
    nameClass: 'text-primary-700',
    features: [
      { text: 'Todo lo anterior +' },
      { strong: 'Reputación avanzada', after: ' con reseñas destacadas.' },
      { strong: 'Promociones destacadas', after: ' y cupones.' },
      { text: 'Soporte ', strong: 'prioritario', after: '.' }
    ]
  }
]

export const DEFAULT_PLAN = 'BASIC'

export function planById(id) {
  return PLANS.find(p => p.id === id) || PLANS[0]
}
