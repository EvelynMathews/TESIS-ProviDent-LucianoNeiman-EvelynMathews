// Formas SVG de los iconos de envío (24x24, trazo de 1.75px).
export const SHIPPING_ICONS = {
  truck: [
    { tag: 'path', attrs: { d: 'M14 17V6a1 1 0 00-1-1H3a1 1 0 00-1 1v10a1 1 0 001 1h1.5' } },
    { tag: 'path', attrs: { d: 'M14 8h3.5l3.5 4.5V16a1 1 0 01-1 1h-1.5' } },
    { tag: 'path', attrs: { d: 'M9.5 17h5' } },
    { tag: 'circle', attrs: { cx: '7', cy: '17', r: '2' } },
    { tag: 'circle', attrs: { cx: '17', cy: '17', r: '2' } }
  ],
  price: [
    { tag: 'rect', attrs: { x: '2', y: '6', width: '20', height: '12', rx: '2' } },
    { tag: 'circle', attrs: { cx: '12', cy: '12', r: '2.5' } },
    { tag: 'path', attrs: { d: 'M6 12h.01M18 12h.01' } }
  ],
  clock: [
    { tag: 'circle', attrs: { cx: '12', cy: '12', r: '9' } },
    { tag: 'path', attrs: { d: 'M12 7v5l3 2' } }
  ],
  pin: [
    { tag: 'path', attrs: { d: 'M19 10c0 5-7 11-7 11s-7-6-7-11a7 7 0 0114 0z' } },
    { tag: 'circle', attrs: { cx: '12', cy: '10', r: '2.5' } }
  ],
  country: [
    { tag: 'circle', attrs: { cx: '12', cy: '12', r: '9' } },
    { tag: 'path', attrs: { d: 'M3 12h18' } },
    { tag: 'path', attrs: { d: 'M12 3a14 14 0 010 18 14 14 0 010-18z' } }
  ],
  map: [
    { tag: 'path', attrs: { d: 'M9 4L3 6.5v13.5l6-2.5 6 2.5 6-2.5V4l-6 2.5L9 4z' } },
    { tag: 'path', attrs: { d: 'M9 4v13.5M15 6.5V20' } }
  ],
  package: [
    { tag: 'path', attrs: { d: 'M21 8l-9-5-9 5v8l9 5 9-5V8z' } },
    { tag: 'path', attrs: { d: 'M3 8l9 5 9-5' } },
    { tag: 'path', attrs: { d: 'M12 13v8' } },
    { tag: 'path', attrs: { d: 'M7.5 5.5l9 5' } }
  ]
}
