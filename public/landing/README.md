# Landing de ProviDent

Es la página de presentación del proyecto. Cuenta qué es ProviDent y lleva a la app (https://provident-omega.vercel.app) con un botón y un código QR.

## Por qué la hicimos así

- **Página aparte y no una ruta más de la app.** La landing es una introducción y la app es otra cosa. Separadas, un cambio en una no puede romper la otra.
- **Solo HTML y CSS, sin Vue ni Tailwind.** Es una página que solo se muestra, no tiene formularios, sesión ni datos de la base. No necesita un framework ni compilar nada: se abre y funciona, y es más fácil de explicar.
- **Misma estética que la app.** Copiamos los colores de `src/style.css` como variables de CSS al principio de `styles.css`. También usa las mismas tipografías (Montserrat y Poppins), el mismo logo, las mismas fotos y las formas de color de fondo de la portada.
- **QR como imagen fija (`img/qr-provident.svg`).** Lo generamos una sola vez con la librería `qrcode`. La URL de la app no cambia, así que no tiene sentido generarlo cada vez que alguien entra. Al ser SVG se ve nítido en cualquier tamaño, también impreso o en una diapositiva.
- **HTML semántico.** Usamos las etiquetas según lo que significan:
  - un solo `h1` (el nombre), un `h2` por sección y `h3` dentro de cada sección, sin saltear niveles;
  - `header`, `nav`, `main`, `section`, `article`, `figure` y `footer`;
  - listas `ul`/`ol` para las categorías y los pasos.
- **Todos los estilos en `styles.css`.** No hay atributos `style` ni etiquetas `<style>`. Hasta el trazo de los íconos SVG y los números de los pasos salen del CSS: los números los pone un contador de CSS (`counter`), así el HTML solo tiene el texto.
- **Valida en la W3C.** El HTML pasa el validador de https://validator.w3.org sin errores ni advertencias. El CSS pasa el de https://jigsaw.w3.org/css-validator sin errores. Queda un solo aviso, que dice que el validador no revisa el valor de las variables de CSS: no es un error.
- **Responsive, pensado primero para el celular.** Los estilos base son para pantallas chicas: todo en una columna y los botones a lo ancho. Con `@media` se agregan columnas en tablet (768px) y en escritorio (1024px). La tarjetita del QR sobre la foto aparece solo en pantallas grandes, porque desde el celular ya estás en el celular.

## Posicionamiento en buscadores (SEO)

SEO es lo que hacemos para que Google entienda de qué trata la página y la muestre cuando alguien busca esos temas. Lo que aplicamos:

- **Palabras clave.** Elegimos las frases que buscaría un odontólogo: *marketplace odontológico*, *insumos odontológicos*, *prótesis dentales*, *laboratorio dental*, *alquiler de equipos*, *servicios de yeso*, *empleo odontológico* y *noticias odontológicas*. Las repetimos de forma natural donde más pesan:
  - en el `<title>`, que es el título azul del resultado de Google;
  - en la `meta description`, que es el texto gris debajo del título;
  - en los títulos `h1`, `h2` y `h3`;
  - en el texto de la página.
- **Negritas con `<strong>`.** Marcamos esas palabras con `<strong>` y no con `<b>`. `<strong>` dice que el texto es *importante*, no solo que se ve en negrita. Le suma un poco al buscador y además ayuda al que lee rápido a encontrar lo principal. No conviene abusar: si todo está en negrita, nada se destaca, y Google castiga el relleno de palabras clave.
- **`alt` descriptivo en las imágenes.** Google no "ve" las fotos: lee el `alt`. Por eso dice, por ejemplo, "Odontólogo comprando insumos odontológicos desde el celular". Los íconos y logos decorativos tienen `alt=""` para que los lectores de pantalla los salteen.
- **`meta keywords`.** La agregamos porque resume las palabras clave, aunque Google hoy casi no la tiene en cuenta. Lo que más pesa es el título, la descripción y el contenido.
- **Open Graph (`og:`).** Define el título, el texto y la imagen que aparecen cuando se comparte el link por WhatsApp o redes.
- **`lang="es-AR"`**, para que el buscador sepa que la página es en español de Argentina.
- **Que cargue rápido y se vea bien en el celular.** Google lo tiene en cuenta:
  - las fotos son `.webp`, más livianas;
  - las de abajo cargan recién al llegar a ellas (`loading="lazy"`);
  - cada imagen tiene `width` y `height`, así la página no "salta" mientras carga.

## Archivos

- `index.html`: el contenido, dividido en portada, qué es, categorías, cómo funciona, empleos y noticias, acceso con QR y pie.
- `styles.css`: todos los estilos, ordenados por sección.
- `img/`: el logo (azul y blanco), las fotos y el QR.

## Cómo verla en la compu

Es una página estática, así que no necesita servidor: alcanza con abrir `public/landing/index.html` con doble clic. Las rutas a los estilos y las imágenes son relativas (`styles.css`, `img/...`), por eso funcionan igual en la compu y en Vercel.

También se puede abrir con la extensión **Live Server** de VS Code (clic derecho en `public/landing/index.html` → *Open with Live Server*), que recarga la página sola al guardar cambios.

## Cómo publicarla

No hace falta un proyecto aparte en Vercel. Vite copia `public/` tal cual a `dist/` al compilar la app, así que la landing queda incluida en el mismo deploy. En `vercel.json`:

- el rewrite del SPA excluye `landing/`, así los archivos de la landing se sirven como están y no vuelven el `index.html` de Vue;
- un redirect manda `/landing` a `/landing/` para que las rutas relativas (`styles.css`, `img/...`) resuelvan contra `/landing/` y no contra la raíz.

Queda publicada en https://provident-omega.vercel.app/landing/.
