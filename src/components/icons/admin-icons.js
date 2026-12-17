// Formas SVG del menú del panel de administración (24x24, trazo de 2px).
export const ADMIN_ICONS = {
  dashboard: [
    { tag: 'rect', attrs: { x: '3', y: '3', width: '7', height: '7', rx: '1' } },
    { tag: 'rect', attrs: { x: '14', y: '3', width: '7', height: '7', rx: '1' } },
    { tag: 'rect', attrs: { x: '14', y: '14', width: '7', height: '7', rx: '1' } },
    { tag: 'rect', attrs: { x: '3', y: '14', width: '7', height: '7', rx: '1' } }
  ],
  products: [
    { tag: 'path', attrs: { d: 'M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z' } },
    { tag: 'polyline', attrs: { points: '3.27 6.96 12 12.01 20.73 6.96' } },
    { tag: 'line', attrs: { x1: '12', y1: '22.08', x2: '12', y2: '12' } }
  ],
  users: [
    { tag: 'path', attrs: { d: 'M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2' } },
    { tag: 'circle', attrs: { cx: '9', cy: '7', r: '4' } },
    { tag: 'path', attrs: { d: 'M23 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75' } }
  ],
  settlements: [
    { tag: 'rect', attrs: { x: '2', y: '6', width: '20', height: '12', rx: '2' } },
    { tag: 'circle', attrs: { cx: '12', cy: '12', r: '2.5' } },
    { tag: 'path', attrs: { d: 'M6 10v4M18 10v4' } }
  ],
  classifieds: [
    { tag: 'rect', attrs: { x: '2', y: '7', width: '20', height: '14', rx: '2' } },
    { tag: 'path', attrs: { d: 'M16 21V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16' } }
  ],
  news: [
    { tag: 'path', attrs: { d: 'M4 4h13v14a2 2 0 0 0 2 2H6a2 2 0 0 1-2-2V4zM17 9h3v9a2 2 0 0 1-2 2M8 8h5M8 12h5M8 16h5' } }
  ],
  newsletter: [
    { tag: 'rect', attrs: { x: '2', y: '4', width: '20', height: '16', rx: '2' } },
    { tag: 'path', attrs: { d: 'M22 6l-10 7L2 6' } }
  ],
  profile: [
    { tag: 'path', attrs: { d: 'M20 21v-2a4 4 0 0 0-4-4H8a4 4 0 0 0-4 4v2' } },
    { tag: 'circle', attrs: { cx: '12', cy: '7', r: '4' } }
  ]
}
