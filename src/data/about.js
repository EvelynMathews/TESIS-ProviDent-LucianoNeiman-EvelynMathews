// Contenido de la página Nosotros. Los íconos son formas SVG como datos (24x24, trazo), igual que los de categorías.
export const MISSION = 'Ordenar y transparentar la compra y venta de insumos, prótesis y servicios odontológicos en la Argentina, para que cualquier profesional consiga lo que necesita sin depender de contactos.'

export const VALUES = [
  {
    title: 'Transparencia',
    text: 'Precios claros y calculados por el sistema, con el envío a la vista antes de pagar.',
    icon: [
      { tag: 'circle', attrs: { cx: '12', cy: '12', r: '3' } },
      { tag: 'path', attrs: { d: 'M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7S2 12 2 12z' } }
    ]
  },
  {
    title: 'Pago seguro',
    text: 'Se paga con Mercado Pago y el vendedor cobra cuando el comprador confirma que recibió el pedido.',
    icon: [
      { tag: 'rect', attrs: { x: '4', y: '11', width: '16', height: '10', rx: '2' } },
      { tag: 'path', attrs: { d: 'M8 11V7a4 4 0 0 1 8 0v4' } }
    ]
  },
  {
    title: 'Economía local',
    text: 'Proveedores, laboratorios y profesionales argentinos, conectados de punta a punta del país.',
    icon: [
      { tag: 'path', attrs: { d: 'M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z' } },
      { tag: 'circle', attrs: { cx: '12', cy: '9.5', r: '2.5' } }
    ]
  },
  {
    title: 'Para todas las personas',
    text: 'Una plataforma accesible, que se usa desde cualquier dispositivo y sigue las pautas de accesibilidad web.',
    icon: [
      { tag: 'circle', attrs: { cx: '12', cy: '4.5', r: '2' } },
      { tag: 'path', attrs: { d: 'M5 8.5l7 1.5 7-1.5M12 10v5l-3 6M12 15l3 6' } }
    ]
  }
]

export const TEAM = [
  { name: 'Luciano Neiman', initials: 'LN', role: 'Equipo fundador · Diseño y desarrollo', tone: 'primary' },
  { name: 'Evelyn Mathews', initials: 'EM', role: 'Equipo fundador · Diseño y desarrollo', tone: 'secondary' }
]
