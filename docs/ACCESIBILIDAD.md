# Accesibilidad en ProviDent

Qué aplicamos para que ProviDent se pueda usar sin importar cómo navega cada persona (con mouse, solo con teclado, con lector de pantalla, con baja visión, con daltonismo o desde un celular), por qué lo hicimos y cómo lo verificamos.

## La norma que seguimos

Tomamos como referencia las **WCAG 2.2, nivel AA** (Pautas de Accesibilidad para el Contenido Web, del W3C). Es el estándar internacional, y el nivel AA es el que exigen la mayoría de las leyes. En Argentina, la **Ley 26.653** de accesibilidad web también se basa en estas pautas.

Las WCAG se ordenan en cuatro principios. Este documento usa el mismo orden:

1. **Perceptible**: todos pueden ver, escuchar o leer el contenido.
2. **Operable**: todos pueden usar la página, también sin mouse.
3. **Comprensible**: se entiende qué pasa y qué hacer.
4. **Robusto**: funciona bien con distintos navegadores y con lectores de pantalla.

## 1. Perceptible

| Qué aplicamos | Por qué | Dónde |
|---|---|---|
| **Contraste de color AA**: el texto común tiene al menos 4,5:1 contra su fondo. | Para que se lea bien con baja visión, al sol o en una pantalla mala. | Colores en `src/style.css`. Algunos ejemplos:<br>• El pie usa `#12826A`, casi el mismo verde de la marca (`#148F75`) pero apenas más profundo, con todo el texto en blanco (4,7:1). Con el verde exacto daba 4,0:1.<br>• El botón "Escribir por WhatsApp" conserva el verde de WhatsApp, pero con texto verde oscuro (6,2:1), porque el blanco daba 2:1.<br>• Oscurecimos los colores de las etiquetas del panel de admin.<br><br>Así se mantiene la identidad de la marca y se cumple el mínimo. |
| **Apto para daltónicos**: los banners de la portada son naranja y azul, la combinación que mejor se distingue con cualquier tipo de daltonismo. | Cerca de 1 de cada 12 hombres tiene algún tipo de daltonismo. | `components/home/HomeBanner.vue`, `styles/community.css` |
| **Nunca solo el color**: los estados se dicen también con texto ("Sin stock", "Pausado", "Publicado", "Tu plan"). | Si alguien no distingue el color, igual entiende. | Etiquetas en tarjetas, mis publicaciones y el panel. |
| **Texto alternativo en las imágenes**: cada foto tiene un `alt` que la describe (en un producto, su nombre). Las imágenes decorativas tienen `alt=""` y los íconos `aria-hidden="true"`. | El lector de pantalla lee el `alt`. Si una imagen es solo decoración, conviene que no la lea, porque solo agrega ruido. | `ProductCard.vue`, `ProductDetail.vue`, `NewsCard.vue`, íconos SVG. |
| **Diseño adaptable**: todo funciona desde 280px de ancho sin scroll de costado, y se puede agrandar el texto. | Personas que usan zoom o celulares chicos. | Todas las páginas (probado de 280 a 1440px). |

## 2. Operable

| Qué aplicamos | Por qué | Dónde |
|---|---|---|
| **Todo se usa con teclado**: botones y links reales (`<button>`, `<a>`), sin `div` con clic. | Hay personas que no pueden usar mouse (motricidad, lesiones) y navegan con Tab y Enter. | Toda la app. |
| **Foco visible**: un contorno azul marca dónde está el teclado. En el pie es blanco, para que se vea sobre el verde oscuro. | Sin esa marca, quien usa teclado no sabe dónde está parado. | `styles/base.css` (`:focus-visible`) |
| **Link "Saltar al contenido"**: es lo primero al apretar Tab. | Evita recorrer todo el menú en cada página para llegar al contenido. | `App.vue`, `styles/base.css` |
| **Ventanas modales accesibles** (directiva `v-dialog`): al abrirse el foco entra en la ventana, Tab no se escapa, Escape la cierra y al cerrarse el foco vuelve al botón que la abrió. El primer botón con foco es el más seguro (por ejemplo "Cancelar"). | Sin esto, quien usa teclado o lector de pantalla queda "detrás" de la ventana sin poder usarla. | `src/directives/dialog.js`, usada en las 9 ventanas modales. |
| **Menús que se cierran con Escape** y con clic afuera; solo uno abierto a la vez. | Comportamiento esperado y predecible. | `Navbar.vue` |
| **Al cambiar de página, el foco va al contenido** (no al cambiar solo un filtro). | En una app de una sola página (SPA) el navegador no avisa que cambió la página; así el lector de pantalla la anuncia. | `router/router.js` |
| **Botones de buen tamaño**: al menos 44px de alto, y nada que se toque mide menos de 24px. | Más fácil de tocar con el dedo o con temblor en las manos. | Clases `.button` en `styles/ui.css`, links del pie. |
| **Respeta "reducir movimiento"**: si la persona lo activó en su sistema, el parallax y las formas animadas quedan quietos. | El movimiento puede marear o distraer (por ejemplo, con trastornos vestibulares). | `styles/motion.css`, `styles/base.css` (`prefers-reduced-motion`) |
| **Títulos de pestaña distintos por página** ("Catálogo · ProviDent"). | Es lo primero que lee un lector de pantalla y ayuda a ubicarse entre pestañas. | `router/router.js` |

## 3. Comprensible

| Qué aplicamos | Por qué | Dónde |
|---|---|---|
| **Idioma declarado** (`lang` en el HTML). | El lector de pantalla pronuncia en español. | `index.html` |
| **Cada campo tiene su etiqueta** (`<label for>`) y los errores quedan unidos al campo (`aria-describedby`, `aria-invalid`). | Al llegar a un campo con error, el lector dice cuál es el error. | Formularios: registro, login, domicilios, publicar, newsletter. |
| **Mensajes que se anuncian solos**: errores con `role="alert"`, avisos con `role="status"`/`aria-live`, y botones "cargando" con `aria-busy`. | Si algo cambia en pantalla sin recargar, quien no ve la pantalla igual se entera. | Toasts, carrito, checkout, newsletter, resultado del pago. |
| **Textos claros y en lenguaje simple**: "Te llevamos a Mercado Pago…", "No pudimos anotarte. Intentá de nuevo". | Se entiende qué pasó y qué hacer. | Toda la app. |
| **Menú ordenado por lo que querés hacer**: Explorar, Mi cuenta, Vender. | Menos opciones a la vista; es más fácil encontrar lo que se busca. | `navbar/menu-links.js` |

## 4. Robusto

| Qué aplicamos | Por qué | Dónde |
|---|---|---|
| **HTML semántico**: `header`, `nav`, `main`, `footer`, `section`, `article`, listas reales y títulos en orden (un `h1` por página). | El lector de pantalla permite saltar por regiones y títulos. | Toda la app. |
| **HTML válido**: pasa el validador del W3C sin errores. | Un HTML correcto se interpreta igual en todos los navegadores y lectores. | Probado en la portada, Clasificados, Noticias y la baja del newsletter. |
| **ARIA solo donde hace falta**: `aria-expanded` en los menús, `aria-current` en el paso actual, `aria-label` en los botones que son solo un ícono (carrito, cerrar, menú). | La regla es usar HTML nativo primero (por ejemplo `<details>` para el grupo "Vender") y ARIA solo para lo que el HTML no dice. | `Navbar.vue`, `MobileMenu.vue`, `CartButton.vue` |

## Cómo lo verificamos

1. **Auditoría automática con axe-core**, el mismo motor que usa Lighthouse de Chrome, contra las reglas WCAG 2.2 A y AA, en **28 páginas**:
   - las páginas públicas, en escritorio y en celular;
   - las páginas con sesión iniciada;
   - el panel de administración.

   Resultado: **0 fallas**. Al principio encontró poco contraste en el pie, en el botón de WhatsApp y en las etiquetas del panel, y un link del pie de 23px de alto; los corregimos.
2. **Lighthouse de Chrome:** **100 de 100 en accesibilidad** en la portada, Catálogo, Clasificados, Noticias, Planes, Soporte, Ingresar y Crear cuenta.
   - Al principio daba 95–96, porque las tarjetas aparecían con transparencia en la animación de scroll, y mientras tanto su texto tenía poco contraste.
   - Sacamos la transparencia: las tarjetas suben igual, pero el texto siempre se ve completo.
3. **Prueba con teclado**:
   - "Saltar al contenido" funciona y el foco se ve en todos los elementos.
   - Las ventanas modales retienen el foco, se cierran con Escape y devuelven el foco al botón que las abrió.
   - Al cambiar de página, el foco va al contenido.
4. **Contraste calculado** con la fórmula de las WCAG para cada combinación de colores nueva (por ejemplo, texto oscuro sobre naranja 6,3:1 y blanco sobre azul 5,3:1).
5. **Validador HTML del W3C** sin errores.

## Qué es axe-core y cómo repetir la prueba

**axe-core** es una herramienta gratuita de código abierto que revisa una página y lista lo que no cumple las pautas WCAG. Por ejemplo, revisa:
- el contraste de colores;
- las imágenes sin texto alternativo;
- los campos sin etiqueta;
- los botones sin nombre;
- los títulos desordenados.

La hace la empresa Deque, y es el motor que usan por dentro las herramientas de accesibilidad de Chrome (Lighthouse) y de Microsoft.

**Cómo lo usamos:** con un script, el navegador abrió cada página sola y le aplicó axe-core con las reglas de WCAG 2.2 A y AA. Cubrimos 28 páginas:
- las públicas, en tamaño escritorio y celular;
- las de usuario con sesión iniciada;
- el panel de administración.

**Cómo repetirlo en cualquier compu, sin instalar nada:**
1. Abrir la página en Chrome.
2. Clic derecho → **Inspeccionar** → pestaña **Lighthouse**.
3. Tildar solo **Accesibilidad** y apretar **Analizar**.
4. Lighthouse usa axe-core por dentro y muestra un puntaje de 0 a 100 con el detalle de cada problema.

También existe la extensión gratuita **axe DevTools** para Chrome, que hace lo mismo desde su propia pestaña.

## Límites conocidos

- **No hicimos una prueba completa con un lector de pantalla real** (NVDA en Windows o VoiceOver en Mac/iPhone). Las pruebas automáticas cubren buena parte, pero no todo; es lo siguiente que haríamos.
- **Las fotos de productos y noticias las carga cada usuario o el admin.** El `alt` del producto es su nombre; una descripción más completa dependería de quien publica.
- **El parallax no funciona en Firefox** (todavía no soporta esa función de CSS). Ahí las tarjetas quedan quietas, que también es accesible.
- **El botón flotante de WhatsApp** mantiene el ícono blanco sobre su verde, porque es el logo de la marca, y las pautas no exigen contraste a los logos. El botón con texto de la página de Soporte sí cumple.
- **El email del newsletter** tiene estilos escritos en cada etiqueta, porque los programas de email lo exigen, pero mantiene buen contraste y una versión en solo texto.

## Para explicarlo en el coloquio

> "Seguimos las pautas WCAG 2.2 nivel AA, que son el estándar internacional y en las que se basa la ley argentina 26.653. Cuidamos el contraste de colores, usamos naranja y azul porque es la combinación que mejor distinguen las personas con daltonismo, y nunca transmitimos información solo con color. Todo se usa con teclado: hay un link para saltar al contenido, el foco siempre se ve, y las ventanas modales retienen el foco y se cierran con Escape. Los formularios tienen etiquetas y los errores se anuncian al lector de pantalla. Respetamos la opción de reducir movimiento del sistema. Lo verificamos con axe-core, el motor de Lighthouse, en 28 páginas, con 0 fallas, y con el validador del W3C."
