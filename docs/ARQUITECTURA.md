# ProviDent por dentro

Guía para entender todo el proyecto y poder defenderlo en el coloquio. Está escrita en lenguaje simple: cuando aparece una palabra técnica, se explica la primera vez (y todas están en el [glosario](#glosario)).

**Cómo leerla**
- Si tenés poco tiempo: leé [ProviDent en dos minutos](#1-provident-en-dos-minutos), [Las piezas grandes](#2-las-piezas-grandes) y [Por qué la elegimos así](#3-por-qué-la-elegimos-así).
- Para estudiar una funcionalidad: andá a [Cómo funciona cada cosa](#7-cómo-funciona-cada-cosa-paso-a-paso). Cada flujo dice qué archivos intervienen.
- Para practicar la defensa: [Preguntas probables](#9-preguntas-probables-en-el-coloquio).

## Índice

1. [ProviDent en dos minutos](#1-provident-en-dos-minutos)
2. [Las piezas grandes](#2-las-piezas-grandes)
3. [Por qué la elegimos así](#3-por-qué-la-elegimos-así)
4. [El frontend: carpetas y archivos](#4-el-frontend-carpetas-y-archivos)
5. [La base de datos](#5-la-base-de-datos)
6. [Las Edge Functions](#6-las-edge-functions-el-pequeño-servidor)
7. [Cómo funciona cada cosa, paso a paso](#7-cómo-funciona-cada-cosa-paso-a-paso)
8. [Seguridad: resumen para defender](#8-seguridad-resumen-para-defender)
9. [Preguntas probables en el coloquio](#9-preguntas-probables-en-el-coloquio)
10. [Límites conocidos y qué haríamos después](#10-límites-conocidos-y-qué-haríamos-después)
11. [Glosario](#glosario)

---

## 1. ProviDent en dos minutos

ProviDent es un **marketplace odontológico**: un sitio donde odontólogos, laboratorios y proveedores compran y venden entre sí, como un Mercado Libre especializado.

Hay **cuatro tipos de publicación**:

| Tipo | Qué es | Cómo se compra |
|---|---|---|
| **Insumo** (`SUPPLY`) | Un producto con stock: resinas, guantes, instrumental | Se elige la cantidad |
| **Prótesis** (`PROSTHESIS`) | Un trabajo de laboratorio a medida | Se eligen las piezas dentales y el tipo de trabajo (corona, carilla…) |
| **Modelado en yeso** (`PLASTER_SERVICE`) | Un servicio de laboratorio | Se describe el pedido |
| **Alquiler** (`RENTAL`) | Equipos que se alquilan (por ejemplo un sillón) | Se eligen fechas |

Y hay **tres roles**:

- **Comprador**: cualquiera que se registra. Compra, sigue sus pedidos y califica.
- **Vendedor**: un comprador que "activó" la venta. Publica, envía y cobra.
- **Administrador**: maneja la plataforma desde un panel aparte (`/admin`): usuarios, productos, noticias, avisos de empleo y pagos a vendedores.

**Cómo se mueve la plata:** el comprador paga todo junto con Mercado Pago a la cuenta de ProviDent. ProviDent se queda con una comisión del 5% y, cuando el comprador confirma que recibió el pedido, le transfiere al vendedor su parte.

---

## 2. Las piezas grandes

```
┌──────────────────────────┐
│  Navegador del usuario   │   La app hecha con Vue. Se descarga una vez
│  (Vue 3 + Tailwind)      │   y después cambia de pantalla sin recargar.
└────────────┬─────────────┘
             │ pide y guarda datos
             ▼
┌──────────────────────────────────────────────────────────────┐
│                         Supabase                              │
│  ┌──────────┐  ┌──────────────────┐  ┌─────────┐  ┌─────────┐ │
│  │  Auth    │  │ Base de datos    │  │ Storage │  │  Edge   │ │
│  │ (cuentas)│  │ PostgreSQL       │  │ (fotos) │  │Functions│ │
│  └──────────┘  │ + reglas (RLS)   │  └─────────┘  └────┬────┘ │
│                │ + triggers       │                    │      │
│                └──────────────────┘                    │      │
└────────────────────────────────────────────────────────┼──────┘
                                                         │ con la clave secreta
                                                         ▼
                                                 ┌──────────────┐
                                                 │ Mercado Pago │
                                                 └──────────────┘
```

- **El frontend** (la parte que ve el usuario) está hecho con **Vue 3** y se publica en **Vercel**, un servicio que sirve sitios estáticos.
- **Supabase** es el "backend como servicio": nos da cuatro cosas ya armadas.
  - **Auth**: registro, login, confirmación de email y sesiones.
  - **Base de datos PostgreSQL**: todas las tablas, más las reglas de seguridad y la lógica importante (precios, stock, pagos).
  - **Storage**: donde se guardan las fotos (productos, avatares, noticias).
  - **Edge Functions**: pequeños programas que corren en el servidor. Los usamos solo para hablar con Mercado Pago, porque necesitan una clave secreta que no puede estar en el navegador.
- **Mercado Pago** cobra. Usamos **Checkout Pro**: el comprador paga en la página de Mercado Pago, nosotros nunca vemos datos de tarjetas.

**La idea central:** el navegador muestra y pide; **la base decide**. Todo lo que tiene que ver con plata, stock o permisos se valida en la base de datos, así que aunque alguien modifique el código de su navegador no puede pagar menos, comprar sin stock ni ver datos ajenos.

---

## 3. Por qué la elegimos así

Cada decisión tiene un "por qué". Estas son las que más probablemente nos pregunten.

### Vue 3 con Vite
- Es lo que vimos en la cursada y la base fue el repo de clase ([sgallino/dv-cwm-2025-2-t](https://github.com/sgallino/dv-cwm-2025-2-t)).
- Usamos la **Options API** (`data`, `computed`, `methods`), la misma de clase: cada componente tiene siempre la misma forma, fácil de leer.
- **Vite** es la herramienta que levanta el proyecto en desarrollo y arma la versión final (`npm run build`). Es rápida y es la que recomienda Vue.

### Una SPA (Single Page Application) con Vue Router
- La página se descarga una vez y después cambia de "pantalla" sin recargar. Se siente más rápida.
- Las páginas se cargan **bajo demanda** (*lazy loading*): el código de `/admin` no se descarga hasta que alguien entra al panel. La primera carga es más liviana.
- En Vercel, `vercel.json` manda todas las rutas a `index.html` para que funcione recargar en cualquier URL.

### Supabase en lugar de un backend propio
- Nos da registro, login, base de datos, archivos y funciones de servidor sin tener que programar y mantener un servidor entero.
- Es **PostgreSQL de verdad**: podemos usar relaciones, restricciones, transacciones, funciones y triggers. No es una base "de juguete".
- La seguridad se define **en la base** con políticas (RLS), no en un servidor intermedio. Menos código y menos lugares donde equivocarse.
- Alternativa descartada: un backend propio (Node/Express o Laravel). Era más código para escribir, alojar y defender, sin ganar nada para este alcance.

### La lógica importante vive en la base
- Precios, stock, disponibilidad de alquileres, confirmación de pagos: todo lo calcula PostgreSQL con **funciones** y **triggers** (ver [sección 5](#5-la-base-de-datos)).
- Motivo: el navegador es del usuario y puede ser modificado. Si el precio lo mandara el navegador, alguien podría cambiarlo. Al calcularlo la base, es imposible.
- Además la base resuelve bien los casos de **dos personas a la vez** (dos compran la última unidad): bloquea la fila y valida de a una.

### Capa `public` y capa `private` en la base
- Las funciones que llama la app están en el esquema `public` y son "finitas": solo llaman a la de verdad, que está en `private`.
- Las de `private` corren con permisos elevados (`SECURITY DEFINER`) pero **siempre verifican quién llama** con `auth.uid()`.
- Así el navegador no puede llamar directo a la lógica con permisos altos, y la lógica queda en un solo lugar.

### Edge Functions solo para Mercado Pago
- Crear un pago necesita la **clave secreta** de Mercado Pago (Access Token). Si estuviera en el frontend, cualquiera la vería.
- Por eso esa parte corre en una Edge Function, en el servidor de Supabase, donde la clave está guardada como "secreto".
- No usamos Edge Functions para nada más: lo demás lo resuelve la base con RLS.

### Mercado Pago Checkout Pro y liquidación manual
- **Checkout Pro**: el comprador paga en la página de Mercado Pago. Nosotros no tocamos tarjetas (menos riesgo y menos requisitos legales).
- **Un solo pago a ProviDent** y después transferencia a cada vendedor. La alternativa (split automático de Mercado Pago Marketplace) exige que cada vendedor conecte su cuenta por OAuth y es mucho más compleja.
- La base guarda cuánto le toca a cada vendedor (`payment_splits`) y **retiene** la plata hasta que el comprador confirma la entrega. Así protegemos al comprador.

### Tailwind CSS v4 con clases con nombre
- Tailwind da utilidades (`p-4`, `text-sm`) para no escribir CSS desde cero y mantener todo consistente (mismos colores, espaciados y tamaños).
- Para que el HTML no quede lleno de clases, agrupamos las que se repiten en **clases con nombre** (`.button`, `.cart-item`, `.panel`) dentro de `src/styles/`, con `@apply`.
- No hay estilos en línea (`style="..."`) en ningún lado.

### Separar vistas y lógica
- **Páginas y componentes** solo muestran y reaccionan a lo que hace el usuario.
- **Servicios** (`src/services/`) hablan con Supabase y tienen la lógica. Una página nunca consulta la base directamente.
- **Sin lógica en el HTML**: en vez de `v-if="tipo === 'supply'"` escribimos `v-if="isSupply"`, y `isSupply` es una propiedad `computed`. El HTML se lee como una frase y la lógica se puede encontrar y probar.
- Ventaja para el coloquio: si nos preguntan "¿dónde se calcula X?", la respuesta siempre está en un lugar previsible.

### Patrón Observer para el estado compartido
- Varias partes de la pantalla necesitan saber quién está logueado (navbar, perfil, carrito…).
- `services/auth.js` guarda el usuario y avisa a quienes se "suscribieron" cuando cambia. Es el patrón **Observer** (observador), el mismo que vimos en clase.
- `services/toast.js` (avisos flotantes) usa la misma idea.
- El carrito usa un `ref` de Vue, que hace lo mismo de forma automática: cuando cambia la lista, todo lo que la muestra se actualiza.
- No usamos Pinia ni Vuex (librerías de estado) porque para este tamaño alcanza con esto y es más fácil de explicar.

### Carrito "optimista"
- Cuando tocás "Agregar al carrito", el carrito cambia **al instante** y se guarda por detrás. Si la base lo rechaza (por ejemplo, se agotó), se deshace y se avisa.
- Antes tardaba unos 2 segundos con un círculo girando; ahora se ve en una décima de segundo.

### Fotos achicadas en el navegador
- Antes de subir una foto la convertimos a **WebP** y la achicamos (`services/image-compress.js`). Una foto de celular de 4 MB queda en unos 100 KB.
- El usuario no tiene que preparar nada y el sitio carga rápido.

### Sin framework de tests dentro del repo
- CLAUDE.md lo deja como opcional. Validamos los flujos clave a mano y con scripts de prueba automática en el navegador durante el desarrollo, comparando la base antes y después para no dejar datos basura.

---

## 4. El frontend: carpetas y archivos

```
src/
├── main.js          Arranca la app
├── App.vue          Esqueleto: navbar + página + footer (o el panel admin)
├── router/          Qué página corresponde a cada URL
├── middleware/      Protección de /admin
├── pages/           Una por pantalla
├── components/      Piezas de las pantallas, agrupadas por tema
├── services/        Lógica y comunicación con Supabase
├── config/          Planes y datos de soporte
├── data/            Tipos de publicación del catálogo
├── styles/          Clases con nombre (CSS)
└── style.css        Colores, tipografías y el import de styles/
```

### 4.1 Arranque

- **`main.js`**: crea la app de Vue, le agrega el router y la monta en `index.html`.
- **`App.vue`**: si la ruta empieza con `/admin`, muestra solo la página (el panel tiene su propio diseño). Si no, muestra `Navbar` + la página + `Footer`, el botón de WhatsApp y los avisos flotantes.
- **`router/router.js`**: la lista de rutas. Cada una dice qué página carga y si necesita sesión (`requiresAuth`). Antes de cada navegación revisa la sesión y, si hace falta, manda al login recordando a dónde iba (`?redirect=`).
- **`middleware/admin.js`**: antes de entrar a `/admin`, verifica que haya sesión y que el usuario sea administrador. Si no, lo manda al login del panel.

### 4.2 Páginas (`src/pages/`)

| URL | Página | Qué hace |
|---|---|---|
| `/` | `Home.vue` | Portada: buscador, categorías, productos y servicios destacados, planes y los banners que llevan a Clasificados y Noticias |
| `/productos`, `/servicios` | `Products.vue` | Catálogo con búsqueda, filtro por tipo y orden |
| `/productos/:id` | `ProductDetail.vue` | Detalle de una publicación y su configuración para comprar |
| `/carrito` | `Cart.vue` | Carrito completo |
| `/checkout` | `Checkout.vue` | Domicilio, resumen y pago |
| `/pago/resultado` | `PaymentResult.vue` | Vuelta desde Mercado Pago: muestra si se pagó |
| `/mis-compras`, `/mis-compras/:id` | `MyOrders.vue`, `OrderDetail.vue` | Compras del usuario y detalle de cada una |
| `/mis-ventas` | `MySales.vue` | Ventas del vendedor y avance de los envíos |
| `/publicar` | `Publish.vue` | Crear una publicación en pasos |
| `/mis-productos` | `MyProducts.vue` | Publicaciones del vendedor: editar, pausar, eliminar |
| `/productos/:id/editar` | `ProductEdit.vue` | Editar una publicación propia |
| `/seller-setup` | `SellerSetup.vue` | Configurar ventas: activar rol, datos de cobro y envíos |
| `/metodos-envio/:id` | `ShippingMethodEdit.vue` | Editar un método de envío |
| `/mi-perfil`, `/mi-perfil/editar` | `MyProfile.vue`, `MyProfileEdit.vue` | Perfil propio y su edición |
| `/usuario/:id` | `UserProfile.vue` | Perfil público de un vendedor |
| `/planes` | `Plans.vue` | Planes para vendedores |
| `/login`, `/register`, `/auth/callback` | `Login.vue`, `Register.vue`, `AuthCallback.vue` | Entrar, registrarse y volver desde el link del email |
| `/clasificados` | `Classifieds.vue` | Avisos de empleo activos y cómo pedir que se publique uno |
| `/noticias` | `News.vue` | Todas las noticias publicadas |
| `/noticias/:slug` | `NewsDetail.vue` | Una noticia |
| `/nosotros` | `About.vue` | Misión, historia, valores y equipo (los textos están en `data/about.js`) |
| `/soporte`, `/terminos`, `/privacidad` | `Support.vue`, `Terms.vue`, `Privacy.vue` | Contacto y textos legales |
| cualquier otra | `NotFound.vue` | Página 404 |

**Panel de administración (`src/pages/admin/`)**: `Login`, `Dashboard` (resumen), `Products` y `ProductEdit`, `Users` y `UserEdit`, `Classifieds` y `ClassifiedEdit` (avisos de empleo), `News` y `NewsEdit`, `Newsletter` (suscriptores), `Settlements` (liquidaciones) y `Profile`.
Cada vista del panel tiene tres archivos: el `.vue` con el HTML, un `.js` con la lógica y un `.css` con los estilos. Lo que comparten las tablas del panel está en `admin-table.js`.

### 4.3 Componentes (`src/components/`)

Un componente es una pieza de pantalla reutilizable. Están agrupados por tema:

| Carpeta | Qué contiene |
|---|---|
| *(raíz)* | Piezas generales: `Navbar`, `Footer`, `ProductCard` (tarjeta del catálogo), `MiniCart` (carrito desplegable), `QuantityStepper` (botones − 1 +), `ConfirmModal` (ventana "¿Seguro?"), `AddressForm`, `PayoutInfoForm` (datos de cobro), `ShippingMethodForm`, `PhonePromptModal` (pide el teléfono antes de pagar o publicar), `ToastContainer` (avisos), `WhatsAppButton`, íconos y estrellas |
| `admin/` | Esqueleto del panel: barra superior (`AdminLayout`) y menú lateral (`Sidebar`) |
| `auth/` | `PasswordToggle` (mostrar/ocultar contraseña) |
| `cart/` | Partes del carrito: `CartItem`, `CartSummary`, `CartEmpty`, `ClearCartButton`, `MiniCartItem` |
| `catalog/` | Partes del catálogo: buscador y orden, filtros por tipo, estado vacío, fondo decorativo |
| `checkout/` | Pasos del checkout: domicilio, ítems agrupados por vendedor, resumen, pasos en celular |
| `classifieds/` | Clasificados: tarjeta de un aviso (`ClassifiedCard`), sus tres estilos (`classified-looks.js`) y el recuadro para pedir publicar un aviso. El detalle de un aviso es `ClassifiedModal`, en la raíz porque también lo usa el panel de administración |
| `home/` | Secciones de la portada. `HomeBanners` dibuja un `HomeBanner` por cada objeto de `data/home-banners.js` |
| `news/` | `NewsCard`: tarjeta de una noticia |
| `icons/` | Las formas de los íconos SVG como datos (el componente solo las dibuja) |
| `my-products/` | Tarjeta de una publicación propia con sus acciones |
| `navbar/` | Buscador, botón del carrito, menú **Vender** de escritorio (`SellMenu`), menú de la cuenta (solo lo personal) y menú del celular. Celular y escritorio usan los mismos links (`menu-links.js`). El del celular está agrupado en Explorar, Mi cuenta y Vender; "Vender" es un `<details>` nativo que se abre sin JavaScript. Los links están como datos en `menu-links.js` |
| `order/` | Detalle de una compra: seguimiento, productos por vendedor, panel lateral |
| `product-card/` | Botón de carrito y precio de la tarjeta del catálogo |
| `product-detail/` | Lo que cambia según el tipo en el detalle: `SupplyPurchase` (cantidad), `ProsthesisConfig` (piezas y trabajos), `PlasterConfig` (descripción), `RentalConfig` (fechas) |
| `product-forms/` | Formularios de publicación de los cuatro tipos, la vista previa y la lógica compartida |
| `profile/` | Secciones de Mi perfil: datos, domicilios, compras, vendedor, cuenta, foto, contraseña |
| `publish/` | Pasos de Publicar: elegir tipo, elegir servicio, envío del insumo, éxito |
| `sales/` | Mis ventas: totales, cada pedido y cada producto vendido |
| `seller-setup/` | Configurar ventas: barra de progreso, cada paso, cada método de envío |

**Cómo se comunican:** el padre le pasa datos al hijo con **props** (`:form="form"`) y el hijo avisa cosas al padre con **eventos** (`@saved="onSaved"`). Por ejemplo `PayoutInfoForm` emite `saved` cuando terminó de guardar y la página decide qué hacer.

### 4.4 Servicios (`src/services/`)

Los servicios son archivos de JavaScript sin HTML. Tienen funciones que las páginas llaman.

**Conexión y sesión**
- `supabase.js`: crea la conexión con Supabase usando las variables de `.env.local`.
- `auth.js`: registro, login, logout, cambio de contraseña y el usuario actual (patrón Observer).
- `password.js`: reglas de la contraseña (mínimo de caracteres, que tenga un número).
- `user-profiles.js`: leer y guardar el perfil, subir la foto, validar el teléfono.
- `admin.js`: todo lo del panel (usuarios, conteos, login de admin).

**Catálogo y publicaciones**
- `catalog.js`: lista de publicaciones activas, las del vendedor, una por id, provincias. Trae todo en **una sola consulta** (precios de prótesis y de alquiler incluidos), y vendedores, estrellas y fotos se piden **a la vez**, no uno después de otro.
- `catalog-filters.js`: búsqueda, filtro y orden del catálogo. Son **funciones puras**: reciben una lista y devuelven otra, sin tocar nada más.
- `product-publish.js`: crear una publicación de cada tipo. Si algo falla a mitad de camino, borra lo creado para no dejarla incompleta.
- `product-edit.js`: actualizar y eliminar publicaciones.
- `product-images.js`: subir la foto y armar su URL.
- `prosthesis-pricing.js`: catálogos de prótesis (materiales, tipos de trabajo, grupos dentarios) y la matriz de precios.
- `products.js`: reúne los anteriores para importarlos desde un solo lugar.
- `product-owners.js`: nombres de los vendedores de una lista de productos.
- `unavailable-products.js`: datos mínimos de publicaciones pausadas o eliminadas, para mostrarlas en gris.
- `ratings.js`: estrellas y ventas de vendedores y productos; votar.
- `rental-availability.js`: precio y unidades libres de un alquiler en ciertas fechas.

**Carrito y compra**
- `cart.js`: el carrito (lista compartida, agregar, cambiar cantidad, quitar, vaciar).
- `cart-db.js`: las consultas del carrito a Supabase.
- `cart-items.js`: arma cada ítem tal como se muestra (nombre, foto, vendedor, detalle).
- `cart-stock.js`: mensajes de stock y errores en lenguaje claro.
- `guest-cart.js`: carrito de quien no inició sesión (en el navegador).
- `addresses.js`: domicilios y pedidos del usuario.
- `shipping.js`: métodos de envío del vendedor y cotización del envío.
- `checkout.js`: iniciar el pago y verificarlo (llama a las Edge Functions).
- `edge-functions.js`: llamada común a cualquier Edge Function. Convierte la respuesta de error de la función en un error con código y mensaje; la usan `checkout.js` y `newsletter.js`.
- `sales.js`: después del pago: compras, ventas, envíos y liquidaciones.
- `order-status.js`: color de cada estado de pedido.

**Contenido**
- `news.js`: noticias. `classifieds.js`: avisos de empleo. `newsletter.js`: anotarse al newsletter y, para el admin, listar y dar de baja suscriptores.

**Utilidades**
- `format.js`: precios y fechas en formato argentino (`$4.500`, `30 de noviembre de 2026`).
- `cache.js`: memoria temporal para no pedir lo mismo muchas veces (el catálogo se vuelve a pedir a los 30 segundos).
- `image-compress.js`: achicar fotos antes de subirlas.
- `tab-refresh.js`: actualizar datos cuando el usuario vuelve a la pestaña.
- `toast.js`: avisos flotantes.

### 4.5 Configuración y datos

- `config/plans.js`: los tres planes para vendedores (Básico, Profesional y Premium; los dos últimos "próximamente").
- `config/support.js`: email y WhatsApp de soporte. Si el WhatsApp queda vacío, el botón desaparece solo.
- `data/catalog.js`: los cuatro tipos de publicación con su nombre, ícono y URL del filtro.
- `data/home-banners.js`: los banners de la portada (texto, botón, link, imagen y color). Para sumar un banner se agrega un objeto; no hay que tocar el componente.

### 4.6 Estilos

- `style.css` define el **tema** (colores `primary`, `secondary`, tipografías) e importa las hojas de `styles/`.
- `styles/` tiene una hoja por tema: `ui.css` (botones, tarjetas, avisos, modales), `forms.css`, `cart.css`, `catalog.css`, `checkout.css`, `navbar.css`, `profile.css`, etc.
- `styles/community.css` tiene Clasificados, Noticias y los banners de la portada. `styles/motion.css` tiene las animaciones atadas al scroll.
- Todo es **responsive** (se adapta al celular): por ejemplo, en celular el catálogo muestra un producto por fila y los botones de a dos se apilan.

---

## 5. La base de datos

La base es **PostgreSQL** dentro de Supabase. Los archivos `docs/database/01` a `13` la crean desde cero, en orden. `ddl.sql` tiene solo las tablas y `der.puml` el diagrama.

### 5.1 Cómo está organizada

Pensá la base como un conjunto de planillas relacionadas. Cada tabla tiene un `id` y se conecta con otras por ese id (una **clave foránea**: por ejemplo cada producto guarda el `owner_user_id` de su vendedor).

#### Usuarios y roles (`01_usuarios_y_roles.sql`)
| Tabla | Para qué |
|---|---|
| `users` | Datos de la cuenta: nombre, apellido, email, teléfono, si está activa |
| `user_profiles` | Perfil público: foto, bio, ubicación |
| `user_roles` | Qué roles tiene cada usuario (`BUYER`, `SELLER`, `ADMIN`). Un usuario puede tener varios |
| `user_sellers` | Datos de vendedor: plan, si está habilitado para cobrar |
| `user_buyers`, `user_admins` | Marcas de cada rol (heredadas del diseño original) |

Las contraseñas **no** están en estas tablas: las maneja Supabase Auth en su propio esquema (`auth.users`). Cuando alguien se registra, un trigger (`handle_new_user`) copia nombre y email a `users`, crea su perfil vacío y le da el rol de comprador.

#### Domicilios (`02_direcciones.sql`)
`addresses` (domicilios de cada usuario, con su provincia) y `provinces`.

#### Productos (`03_productos_y_catalogos.sql`)
Usamos **una tabla general y una tabla por tipo** (herencia por tablas):

```
products  ── nombre, descripción, tipo, vendedor, activo, eliminado
   ├── supply_products            precio por unidad, unidad, stock, SKU
   ├── prosthesis_products        material, días de fabricación
   │      └── product_prices      precio por tipo de trabajo y grupo dentario
   ├── plaster_service_products   precio base, días de fabricación
   └── rental_products            unidades disponibles
          └── rental_pricing      precio por día, semana o mes
product_images                    fotos de cada producto
```

Por qué así: lo común (nombre, vendedor, estado) está una sola vez en `products`, y cada tipo agrega solo lo suyo. El catálogo lee `products` y "pega" los datos del tipo.

Catálogos fijos para prótesis: `materials`, `work_types` (corona, carilla, incrustación, puente), `tooth_groups` (anteriores, premolares, molares), `teeth` (piezas con su código FDI) y `work_type_tooth_group_combinations` (qué trabajo se puede hacer en qué grupo: por ejemplo no hay carillas en molares).

**Eliminar no siempre borra:** si una publicación ya está en pedidos o carritos, la base la **archiva** (`deleted_at` + inactiva) en lugar de borrarla, para no romper el historial de compras.

#### Envíos (`04_envios_metodos.sql`, `06_envios_envios.sql`)
- `shipping_methods`: los métodos de cada vendedor ("Moto CABA", "Correo").
- `shipping_zones`: a qué provincias llega cada método.
- `shipping_rates`: precio y demora de cada zona.
- `product_shipping_methods`: qué método usa cada insumo.
- `shipments`: datos de un envío (tabla del diseño original, preparada para seguimiento).

En la app el vendedor solo carga nombre, precio, demora y provincias; la base guarda una zona por provincia con la misma tarifa.

#### Carrito y pedidos (`05_carrito_y_ordenes.sql`)
```
carts ── un carrito por usuario
  └── cart_items ── producto, cantidad, precio calculado
         ├── rental_cart_items           fechas del alquiler
         └── plaster_service_cart_items  descripción del pedido de yeso

orders ── pedido: comprador, estado, total, domicilio
  ├── order_items ── producto, cantidad, precio, estado del envío
  │      ├── rental_order_items
  │      └── plaster_service_order_items
  └── order_shipping ── envío cobrado por vendedor
```

Un detalle importante: `order_items` guarda una **foto** de los datos al momento de comprar (`snapshot_json`, precio, teléfono del vendedor). Si después el vendedor cambia el precio o el nombre, el pedido sigue mostrando lo que se compró.

#### Pagos (`07_pagos_y_splits.sql`)
| Tabla | Para qué |
|---|---|
| `payments` | Cada intento de pago con Mercado Pago y su estado |
| `payment_accounts` | Datos bancarios del vendedor (CBU/CVU o alias) |
| `payment_splits` | Cuánto le toca a cada vendedor de cada producto vendido: bruto, comisión, neto, envío y si está **retenido** o **liberado** |
| `payouts` | Transferencias que el admin ya le hizo a cada vendedor |
| `refunds`, `app_fee_receipts` | Devoluciones y comisiones (preparadas en el diseño) |
| `seller_ratings` | Estrellas que el comprador le pone a cada producto recibido |

#### Contenido (`08_articulos.sql`)
`news` y `news_images` (noticias), `classifieds` (avisos de empleo) y `newsletter_subscribers` (emails anotados al newsletter, cada uno con su código de baja) y `newsletter_campaigns` (historial de envíos, lo escribe solo la Edge Function).

### 5.2 Los estados (enums)

Un **enum** es una lista cerrada de valores posibles. Evita errores de tipeo y deja claro el ciclo de vida.

- **Pedido (`order_status`)**: `CREATED` (creado, esperando el pago) → `PAID` (pagado) → … → `CANCELED` si no se pudo completar.
- **Pago (`payment_status`)**: `PENDING` → `APPROVED` o `REJECTED` (también `REFUNDED` y `CHARGED_BACK`).
- **Plata del vendedor (`escrow_status`)**: `HELD` (retenida) → `RELEASED` (lista para transferir), o `REFUNDED`.
- **Transferencia (`payout_status`)**: `PENDING`, `PAID`, `FAILED`.
- **Tipo de producto (`product_type`)**: `SUPPLY`, `PROSTHESIS`, `PLASTER_SERVICE`, `RENTAL`.
- **Rol (`role_code`)**: `BUYER`, `SELLER`, `ADMIN`.
- **Envío de cada producto** (`order_items.fulfillment_status`): pendiente → `SHIPPED` (enviado) → `DELIVERED` (entregado).

### 5.3 Reglas de seguridad: RLS

**RLS** (*Row Level Security*, seguridad por fila) son reglas escritas en la base que dicen **quién puede ver o cambiar cada fila**. Hay más de 140 políticas en `10_politicas_rls.sql`. Ejemplos en palabras:

- Un usuario solo ve **sus** domicilios, **su** carrito y **sus** pedidos.
- Un vendedor solo edita **sus** publicaciones.
- Cualquiera puede ver las publicaciones **activas**; las pausadas solo las ve su dueño.
- El teléfono de un usuario solo lo lee él mismo (y la otra parte de un pedido pagado, a través de una función controlada).
- Un administrador puede leer y moderar todo.

Por qué importa: el frontend se conecta con una clave **pública** (`anon key`). Cualquiera podría usarla para consultar la base por su cuenta. RLS hace que, aun así, cada uno solo acceda a lo suyo. **La seguridad no depende del frontend.**

### 5.4 Funciones y triggers: la lógica que vive en la base

- Una **función** (RPC) es como un servicio que corre dentro de la base y la app llama por nombre: `supabase.rpc('get_seller_sales')`.
- Un **trigger** es algo que se ejecuta **solo** cuando pasa un evento en una tabla (por ejemplo "antes de guardar un ítem del carrito").

**Triggers importantes**
| Trigger | Cuándo salta | Qué hace |
|---|---|---|
| `on_auth_user_created` | Alguien se registra | Crea su fila en `users`, su perfil y el rol de comprador |
| `on_cart_item_price` | Se agrega o cambia un ítem del carrito | **Calcula el precio** en la base (`item_price`) e ignora el que mande el navegador |
| `on_rental_cart_item_check` | Se eligen fechas de alquiler | Rechaza fechas pasadas o sin unidades libres y calcula días y precio |
| `on_payment_check_order` | Se crea un pago | Revalida precios y disponibilidad; bloquea las filas para que dos compras de la última unidad se validen de a una |
| `on_payment_reactivate_order` | Un pago pasa a aprobado | En **una sola operación**: confirma el pedido (`PAID`), descuenta stock, guarda los teléfonos para el contacto y saca lo comprado del carrito. Si algo se pausó o agotó mientras pagaba, cancela el pedido (y queda para devolver) |
| `on_order_status_check_payment` | Un pedido cambia de estado | Impide marcar un pedido como pagado si no tiene un pago `APPROVED` |
| `on_payment_keep_approved` | Se actualiza un pago | Un pago aprobado no puede volver atrás por un aviso tardío |
| `on_product_activation` | Se activa una publicación | Impide activar una eliminada o de alguien que ya no es vendedor |
| `on_product_deleted` | Se borra una publicación | Borra sus datos asociados (precios, fotos, tipo) |
| `on_user_update_protect` | Se modifica un usuario | Solo un admin puede dar de baja, y las cuentas admin no se tocan desde la app |
| `on_payment_account_insert` | El vendedor carga datos de cobro | Lo habilita para vender |

**Funciones que llama la app (algunas)**
| Función | Qué hace |
|---|---|
| `prepare_my_cart` | Recalcula los precios del carrito y devuelve lo que ya no se puede comprar y por qué |
| `quote_rental` / `rental_available` | Precio y unidades libres de un alquiler en esas fechas (mira las reservas de **todos** los compradores) |
| `quote_my_shipping` | Cuánto cuesta el envío de cada vendedor según la provincia del domicilio |
| `get_my_order` | Detalle de una compra, solo si es del usuario |
| `get_seller_sales` | Ventas del vendedor con los datos del comprador |
| `seller_update_fulfillment` | El vendedor marca "Enviado" |
| `buyer_confirm_received` | El comprador confirma "Lo recibí" y se libera la plata del vendedor |
| `admin_get_settlements` / `admin_mark_payouts` | Liquidaciones del admin |
| `grant_seller_self` / `revoke_seller_self` | Activar o dejar de vender (no se puede dejar si hay ventas sin entregar) |
| `delete_my_product` | Eliminar o archivar una publicación |
| `rate_order_item` | Calificar un producto recibido (1 a 5 estrellas; solo si se entregó y se pagó) |
| `get_seller_stats`, `get_product_ratings` | Ventas y promedio de estrellas |
| `get_unavailable_products` | Datos mínimos de publicaciones que ya no se ven |
| `deliver_overdue_items` | Da por entregado lo enviado hace más de 7 días (se ejecuta al consultar ventas o liquidaciones) |
| `set_my_seller_plan` | Cambiar de plan |

### 5.5 Archivos (Storage)

Tres "buckets" (carpetas) públicos: `product-images`, `avatars` y `news-images`. Son públicos para que las fotos carguen rápido y el navegador las guarde. Lo que se controla es **quién puede subir o borrar**: por ejemplo, cada usuario solo escribe en la carpeta de su propio id (`avatars/{id-del-usuario}/...`).

### 5.6 Cómo cambiamos la base sin romperla

Está explicado en `CLAUDE.md`, resumido:
1. Partimos siempre de la versión actual de la función (no de una vieja).
2. Escribimos un **patch** nuevo en `docs/database/patches/` con fecha y hora en el nombre.
3. Lo probamos en una transacción que después se deshace (`ROLLBACK`).
4. Lo aplicamos y actualizamos los archivos base (`01`–`13`, `ddl.sql`, `der.puml`) en el mismo commit.

Así los archivos `01`–`13` siempre reflejan la base real, y los patches cuentan la historia de cada cambio.

---

## 6. Las Edge Functions (el pequeño servidor)

Están en `supabase/functions/` y se publican aparte (con la CLI de Supabase, no con Vercel).

| Función | Qué hace |
|---|---|
| `create-checkout` | Convierte el carrito en un pedido: identifica al comprador, **relee el carrito de la base**, valida todo (activos, stock, que no se compre a sí mismo, domicilio propio, que cada vendedor tenga cuenta de cobro), calcula el envío, crea el pedido, el pago pendiente y los repartos (5% de comisión), y pide a Mercado Pago el link de pago. Cancela los pedidos anteriores sin pagar antes y después de crear el nuevo, así aunque se pague desde dos pestañas a la vez queda **un solo pedido activo** |
| `verify-payment` | Cuando el comprador vuelve, pregunta a Mercado Pago el estado real del pago y lo aplica |
| `mp-webhook` | Mercado Pago avisa acá cuando un pago cambia. **No confía en el aviso**: vuelve a consultar el pago con nuestra clave. Valida la firma si está configurada |
| `expire-product-checkouts` | Si un vendedor pausa o elimina una publicación, vence los links de pago abiertos que la incluyen |
| `send-newsletter` | Envía el newsletter que escribe el admin. Verifica que quien llama sea admin, manda los emails por Resend (cada uno con su link de baja) y guarda el envío en el historial |
| `_shared/` | Código común: CORS, quién es admin (`admins.ts`), cliente de Resend (`resend.ts`), la plantilla del email del newsletter, cliente de Mercado Pago y `applyMercadoPagoPayment`, que aplica un pago de forma **idempotente** (si Mercado Pago avisa dos veces, no pasa nada dos veces) |

Detalle de la puesta en marcha en [`MERCADOPAGO.md`](MERCADOPAGO.md) y [`NEWSLETTER.md`](NEWSLETTER.md).

---

## 7. Cómo funciona cada cosa, paso a paso

### 7.1 Registrarse y entrar

**Archivos:** `pages/Register.vue`, `components/EmailConfirmWait.vue`, `pages/AuthCallback.vue`, `pages/Login.vue`, `services/auth.js`.

1. La persona completa nombre, apellido, email y contraseña. `password.js` exige un mínimo de caracteres y un número.
2. `register()` crea la cuenta en Supabase Auth con nombre y apellido como datos extra.
3. En la base, el trigger `handle_new_user` crea su usuario, su perfil y el rol de comprador.
4. Supabase manda un email de confirmación. Mientras tanto se muestra "Revisá tu email" (`EmailConfirmWait`). Si confirma desde otro dispositivo (por ejemplo el celular), esa pantalla lo detecta sola cada tanto y entra.
5. El link del email vuelve a `/auth/callback`, que verifica la sesión y lleva al perfil.
6. **Login**: `login()` inicia sesión, revisa que la cuenta no esté dada de baja y vuelve a la página que se quería ver (`?redirect=`, solo rutas internas para evitar redirecciones a sitios externos).
7. Los errores de Supabase (en inglés) se traducen a mensajes claros (`translateAuthError`).

**Decisión:** la foto de perfil no se pide al registrarse; se sube después en "Editar perfil" (ver CLAUDE.md: con confirmación de email el perfil todavía no existe en ese momento).

**Olvidé la contraseña:** es manual. El usuario escribe a soporte y un admin le asigna una nueva (no configuramos envío de emails propio).

### 7.2 Volverse vendedor

**Archivos:** `pages/SellerSetup.vue`, `components/seller-setup/`, `PayoutInfoForm.vue`, `ShippingMethodForm.vue`, `services/sellers.js`, `services/shipping.js`.

Tres pasos obligatorios:
1. **Activar la venta**: `grant_seller_self` le da el rol de vendedor. Antes se pide el teléfono si no lo tiene (para que los compradores lo contacten).
2. **Datos de cobro**: titular, CUIT/CUIL opcional y CBU/CVU o alias. Se guardan en `payment_accounts` y un trigger lo habilita para cobrar.
3. **Un método de envío**: nombre, precio, demora y provincias.

Después puede publicar. **Dejar de vender** (en Mi perfil → Cuenta) quita el rol y pausa sus publicaciones, salvo que tenga ventas sin entregar.

### 7.3 Publicar

**Archivos:** `pages/Publish.vue`, `components/publish/`, `components/product-forms/`, `services/product-publish.js`, `services/image-compress.js`.

1. Se elige **producto** (insumo) o **servicio**, y si es servicio, cuál (prótesis, yeso o alquiler).
2. Se completa el formulario del tipo. Cada tipo tiene su componente (`SupplyForm`, `ProsthesisForm`…) y `form-components.js` elige cuál mostrar.
   - Prótesis: una **matriz de precios** (tipo de trabajo × grupo dentario). Las combinaciones imposibles quedan deshabilitadas.
   - Alquiler: precio por día, semana y/o mes, y unidades.
   - Insumo: además se elige el **método de envío** (o se crea uno sin salir).
3. `listing-form.js` dice qué falta (`missingFields`) y el botón "Continuar" no avanza hasta completarlo.
4. **Vista previa** (`ListingPreview`) y publicar.
5. `createListing` sube la foto (achicada a WebP), crea el producto y sus datos del tipo. Si un paso falla, borra lo que había creado.

**Editar** (`ProductEdit.vue`) usa los **mismos formularios**. `edit-form.js` pasa la publicación guardada al formato del formulario y al guardar llama a la función de actualización del tipo.

### 7.4 Catálogo y búsqueda

**Archivos:** `pages/Products.vue`, `components/catalog/`, `ProductCard.vue`, `services/catalog.js`, `services/catalog-filters.js`, `services/cache.js`.

1. Se piden **una vez** todas las publicaciones activas (`listActiveProducts`) y se guardan 30 segundos en memoria.
2. La búsqueda, el filtro por tipo y el orden se hacen **en el navegador**, con `filterProducts` y `sortProducts`. Son instantáneos.
3. La búsqueda ignora mayúsculas y tildes ("protesis" encuentra "Prótesis") y busca en nombre, descripción y vendedor.
4. Los filtros se guardan en la **URL** (`?tipo=`, `?search=`, `?orden=`): se pueden compartir, sobreviven a recargar y funcionan con "Atrás".
5. Cada tarjeta muestra precio, estrellas y, si es insumo, el botón para agregar directo al carrito.

### 7.5 Detalle de un producto

**Archivos:** `pages/ProductDetail.vue`, `components/product-detail/`, `services/rental-availability.js`.

La página muestra lo común (foto, descripción, vendedor con sus estrellas) y delega lo que cambia según el tipo en un componente:
- **Insumo** (`SupplyPurchase`): cantidad con − y +, sin pasar el stock.
- **Prótesis** (`ProsthesisConfig`): se eligen piezas en una tabla y el trabajo de cada una; el total se calcula con la matriz del vendedor.
- **Yeso** (`PlasterConfig`): se describe el pedido.
- **Alquiler** (`RentalConfig`): se eligen fechas y la base responde precio y si hay unidades libres (`quote_rental`).

Todos tienen el mismo "contrato": un método `cartItem()` que valida y devuelve lo que hay que agregar. Así la página no necesita saber los detalles de cada tipo.

### 7.6 Carrito

**Archivos:** `services/cart.js`, `cart-db.js`, `cart-items.js`, `cart-stock.js`, `guest-cart.js`, `pages/Cart.vue`, `components/cart/`, `MiniCart.vue`.

- **Una sola lista para toda la app:** `cartItems` es un `ref` de Vue. El contador del navbar, el mini carrito, `/carrito` y el checkout leen la misma lista, así que se actualizan juntos.
- **Sin sesión** el carrito se guarda en el navegador (`localStorage`). Al iniciar sesión se pasa a la base.
- **Con sesión** se guarda en `carts` y `cart_items`. El precio lo pone la base (trigger), no el navegador.
- **Agregar un insumo (optimista):**
  1. Aparece al instante un ítem provisorio (`pending`) y el contador sube.
  2. Por detrás, en paralelo, se consulta el producto y si ya estaba en el carrito.
  3. Se guarda (o se suma la cantidad) y el provisorio se reemplaza por el real.
  4. Si no hay stock o se pausó, se saca y se avisa.
- **Cambiar cantidad:** se ve al instante; si se toca + varias veces seguidas, se guarda una sola vez con el valor final (espera 400 ms).
- **No disponibles:** si un producto se pausó, eliminó o se agotó, queda en el carrito en gris con el motivo, no suma al total y no deja pagar hasta quitarlo.
- **Vaciar carrito:** con confirmación, en `/carrito` y en el mini carrito.

### 7.7 Checkout y pago

**Archivos:** `pages/Checkout.vue`, `components/checkout/`, `services/checkout.js`, `services/shipping.js`, `pages/PaymentResult.vue`, Edge Functions.

1. **Domicilio**: se elige uno o se carga uno nuevo. Con la provincia, la base calcula el **envío de cada vendedor** (`quote_my_shipping`). Si un vendedor no envía a esa provincia, se avisa.
2. **Resumen**: productos agrupados por vendedor, envíos y total. En celular se muestra en pasos.
3. **Teléfono**: si el comprador no lo cargó, se pide (lo necesita el vendedor para coordinar).
4. **Pagar**: `startCheckout` llama a `create-checkout`, que **revalida todo en el servidor**, crea el pedido (`CREATED`) y devuelve el link de Mercado Pago. Si encuentra problemas (sin stock, pausado, vendedor sin datos de cobro) los devuelve y se marcan en cada producto.
5. El comprador paga en Mercado Pago.
6. **Confirmación**: Mercado Pago avisa al webhook y el comprador vuelve a `/pago/resultado`. En los dos casos se **consulta el pago a Mercado Pago** (nunca se confía en la URL). Cuando está aprobado, el trigger de la base confirma el pedido, descuenta stock y vacía lo comprado del carrito.
7. Si el pago queda pendiente, la pantalla vuelve a consultar cada pocos segundos. Si el comprador vuelve al sitio sin pasar por esa pantalla, un aviso le ofrece retomar el pago pendiente.

**Casos borde que cubrimos:**
- Dos personas compran la última unidad a la vez: la base las valida de a una; la segunda queda cancelada.
- Un vendedor pausa un producto mientras alguien paga: se vence el link; si el pago igual entra, el pedido se cancela y queda marcado para devolver.
- Mercado Pago avisa dos veces el mismo pago: no se duplica nada.
- Un pago por menos del total no marca el pedido como pagado.

### 7.8 Después de la venta

**Archivos:** `pages/MySales.vue`, `components/sales/`, `pages/MyOrders.vue`, `pages/OrderDetail.vue`, `components/order/`, `ContactBlock.vue`, `services/sales.js`, `services/ratings.js`.

1. El **vendedor** ve la venta en Mis ventas, con los datos del comprador para coordinar (WhatsApp, llamada, email).
2. Cuando lo despacha, marca **Enviado**.
3. El **comprador** ve el seguimiento (Pagado → Enviado → Entregado) y toca **Lo recibí**. Si no lo toca, a los **7 días** del envío se da por entregado solo.
4. Con la entrega, la parte del vendedor pasa de **retenida** a **lista para transferir**.
5. El comprador puede **calificar** el producto recibido con estrellas. El promedio se muestra en el catálogo y en el perfil del vendedor.

**Por qué la entrega la confirma el comprador:** si la marcara el vendedor, podría cobrar sin haber entregado. Retener la plata hasta la confirmación protege al comprador, como hacen los marketplaces grandes.

### 7.9 Liquidaciones (pagar a los vendedores)

**Archivos:** `pages/admin/Settlements.vue`, `services/sales.js`.

1. El admin ve, por vendedor, cuánto se le debe: ventas entregadas, menos 5% de comisión, más el envío.
2. Ve sus datos bancarios con botones para copiar CBU o alias.
3. Transfiere desde el banco o Mercado Pago (fuera de la app) y marca las ventas como transferidas. Queda registrado en `payouts` y el vendedor lo ve como "Transferido" en Mis ventas.
4. También ve los pagos que hay que devolver (por ejemplo, pagos que llegaron cuando ya no había stock).

### 7.10 Mis publicaciones: pausar y eliminar

**Archivos:** `pages/MyProducts.vue`, `components/my-products/MyProductCard.vue`.

- **Pausar**: deja de verse en el catálogo. Los links de pago abiertos que la incluyen se vencen (`expire-product-checkouts`).
- **Eliminar**: si nunca se vendió ni está en carritos, se borra. Si no, se **archiva**: el comprador que la tenía la sigue viendo como "no disponible" y el historial de pedidos queda intacto.

### 7.11 Perfil

**Archivos:** `pages/MyProfile.vue`, `components/profile/`, `pages/MyProfileEdit.vue`, `pages/UserProfile.vue`.

- **Mi perfil** junta todo: datos, domicilios, últimas compras, estado de vendedor (cobros, publicaciones, plan) y la cuenta (dejar de vender, cerrar sesión, pedir la baja).
- **Editar perfil**: datos y foto (se achica a 400 px antes de subirla). La contraseña se cambia verificando la actual.
- **Perfil público** (`/usuario/:id`): nombre, bio, ubicación, estrellas y publicaciones activas de un vendedor. No hace falta sesión.

### 7.12 Panel de administración

**Archivos:** `pages/admin/`, `components/admin/`, `services/admin.js`, `middleware/admin.js`.

- **Login propio** (`/admin/login`): si la cuenta no es admin, cierra la sesión y avisa.
- **Dashboard**: totales y últimas publicaciones.
- **Productos**: buscar, filtrar, pausar, editar o eliminar cualquier publicación.
- **Usuarios**: buscar, dar de baja o de alta, editar datos. Una cuenta dada de baja no puede entrar y sus productos desaparecen del catálogo. Las cuentas admin están protegidas (no se tocan desde la app).
- **Noticias** y **avisos de empleo**: crear, editar, publicar o pausar, eliminar.
- **Newsletter**: ver los suscriptores, buscarlos y darlos de baja; escribir y enviar el newsletter (con una prueba antes, a un email que elige el admin), y ver los envíos anteriores. El dashboard muestra cuántos suscriptores hay.
- **Liquidaciones**: ver 7.9.

Quién es admin se decide **en un solo lugar**: la tabla `user_roles` (rol `ADMIN`). La usan el middleware, las políticas RLS y las funciones.

### 7.13 Planes para vendedores

**Archivos:** `config/plans.js`, `pages/Plans.vue`, `components/home/PlanCard.vue`, `services/sellers.js`.

Tres planes: **Básico** (gratis, el que se usa hoy), **Profesional** y **Premium**. Los dos últimos se muestran como "próximamente" y no se pueden elegir todavía. El plan elegido se guarda en `user_sellers.plan`.

### 7.14 Clasificados y noticias

**Archivos:** `pages/Classifieds.vue`, `pages/News.vue`, `pages/NewsDetail.vue`, `components/classifieds/`, `components/news/`, `components/home/HomeBanner.vue`, `data/home-banners.js`, `services/classifieds.js`, `services/news.js`, `styles/community.css`.

1. En la portada hay dos **banners**: el naranja lleva a Clasificados y el azul a Noticias. Los textos y links salen de `data/home-banners.js`, y un solo componente (`HomeBanner`) dibuja los dos.
2. **Clasificados** (`/clasificados`) muestra los avisos activos. Al tocar "Ver aviso" se abre el detalle con el botón "Postularme por email". Abajo está el recuadro para pedirle a ProviDent que publique un aviso.
3. **Noticias** (`/noticias`) muestra todas las noticias publicadas, cada una con su foto. Cada tarjeta lleva a la nota completa (`/noticias/:slug`).
4. Los avisos y las noticias los carga el administrador desde el panel.
5. **Newsletter**: al final de Noticias está el recuadro "Enterate antes que nadie del próximo evento" (`components/news/NewsletterSignup.vue`). Guarda el email en `newsletter_subscribers`. El admin escribe el newsletter en `/admin/newsletter/enviar` y lo envía la Edge Function `send-newsletter`. Cada email trae un link "Darme de baja" que lleva a `/newsletter/baja`. Detalle en [`NEWSLETTER.md`](NEWSLETTER.md).
6. **Productos destacados** de la portada: son los 3 más nuevos que no son servicios (`featuredProducts()` en `services/catalog-filters.js`), porque los servicios tienen su propia sección más abajo.

**Decisiones para defender:**
- **Colores aptos para daltónicos.** Los banners son naranja y azul, la combinación que mejor se distingue con cualquier tipo de daltonismo. Además, nunca dependemos solo del color: cada banner tiene título, texto e ícono. El texto pasa el contraste AA: oscuro sobre naranja (6,3:1) y blanco sobre azul (5,3:1).
- **Parallax sin JavaScript.** Las animaciones están en `styles/motion.css` y se atan al scroll con `animation-timeline: view()`. Hay dos clases:
  - `scroll-rise-slow`: la imagen del banner sube despacio mientras se lee el texto.
  - `scroll-rise`: las tarjetas (categorías, productos destacados y noticias) suben y aparecen.
  - `rise-row-3` y `rise-row-4`, en el contenedor: en escritorio las tarjetas de una misma fila entran de a una.

  En celular el recorrido es más largo, porque cada tarjeta ocupa toda la pantalla y un movimiento corto casi no se nota. Las distancias son variables de CSS (`--rise-distance`), así se cambian en un solo lugar.

  En los navegadores que no la soportan, o si la persona pidió "reducir movimiento" en su sistema, todo queda quieto en su lugar.
- **La animación va en un contenedor, no en la tarjeta.** `ProductCard` ya usa `transform` para el efecto al pasar el mouse. Si la animación de scroll estuviera en la misma tarjeta, se pisarían. Por eso cada tarjeta va dentro de un `div.scroll-rise`.
- **Newsletter seguro y simple.**
  - **Quién puede hacer qué (RLS):** cualquiera puede *anotarse*, tenga cuenta o no, pero nadie puede *leer* la lista salvo el admin.
  - **Emails sin repetir:** la base guarda el email en minúsculas y sin espacios, y no deja repetirlo (`UNIQUE`). Si alguien se anota dos veces, la app le muestra el mismo "¡Listo!" que la primera vez. Así nadie puede usar el formulario para averiguar si otra persona está suscripta.
  - **Validación en dos lugares:** el formulario revisa el email antes de enviarlo, y la base lo vuelve a revisar con un `CHECK`.
  - **La clave del servicio de emails nunca llega al navegador:** solo existe dentro de la Edge Function, igual que la de Mercado Pago.
  - **Baja con código propio:** cada suscriptor tiene un `unsubscribe_token` secreto. La función `newsletter_unsubscribe` borra solo el email que tiene ese código, así nadie puede dar de baja a otra persona.
  - **Los estilos del email van escritos en cada etiqueta.** Es la excepción a la regla de "nada de estilos en línea": Gmail y Outlook ignoran las hojas de estilo, así que es la única forma de que el email se vea bien. En la app no hay ninguno.
- **`overflow: clip` en vez de `hidden`.** `hidden` convierte al elemento en un contenedor de scroll propio, y la animación tomaría ese contenedor (que nunca scrollea) en vez de la página. `clip` recorta igual pero sin ese efecto. Por eso la portada y `.page-decorated` (las páginas con formas de fondo) usan `clip`.

---

## 8. Seguridad: resumen para defender

| Riesgo | Cómo lo evitamos |
|---|---|
| Alguien cambia el precio desde el navegador | El precio lo calcula la base (trigger del carrito) y se revalida al crear el pago |
| Alguien ve datos de otro usuario | Políticas RLS en cada tabla |
| Alguien marca un pedido como pagado sin pagar | Solo las Edge Functions escriben pagos, y un trigger exige un pago `APPROVED` |
| Un aviso falso de Mercado Pago | El webhook vuelve a consultar el pago con nuestra clave; además valida la firma |
| Se filtra la clave de Mercado Pago | Está solo como secreto en Supabase, nunca en el frontend ni en el repo |
| Dos compras de la última unidad | Bloqueo de filas en la base: se validan de a una |
| Un vendedor cobra sin entregar | La plata queda retenida hasta que el comprador confirma |
| Redirección a un sitio externo después del login | `?redirect=` solo acepta rutas internas |
| Archivos ajenos en Storage | Cada usuario solo sube en su carpeta |
| Un usuario se hace admin | El rol admin solo se asigna desde la base; un trigger protege esas cuentas |

---

**Accesibilidad:** seguimos WCAG 2.2 nivel AA. El detalle de qué aplicamos y por qué está en [`ACCESIBILIDAD.md`](ACCESIBILIDAD.md).

## 9. Preguntas probables en el coloquio

**¿Por qué Supabase y no un backend propio?**
Porque nos da autenticación, base de datos PostgreSQL, archivos y funciones de servidor listos, y la seguridad se define en la base con RLS. Escribir y alojar un servidor propio era mucho más código sin un beneficio para este alcance.

**Si el frontend se conecta directo a la base, ¿no es inseguro?**
No, porque la clave que usa el frontend es pública a propósito y no da permisos por sí sola. Lo que cada uno puede hacer lo deciden las políticas RLS y las funciones de la base, que verifican quién llama con `auth.uid()`.

**¿Dónde se calcula el precio?**
En la base. El trigger `on_cart_item_price` llama a `item_price` cada vez que se guarda un ítem del carrito, y `create-checkout` vuelve a validar todo antes de cobrar.

**¿Cómo evitan vender más stock del que hay?**
El stock se revisa al agregar al carrito, al crear el pago y, sobre todo, al confirmarlo: el trigger bloquea las filas del producto y valida de a un pedido por vez. Si no alcanza, el pedido se cancela.

**¿Por qué una Edge Function para Mercado Pago?**
Porque crear y consultar pagos requiere una clave secreta. En el navegador cualquiera la vería; en la Edge Function queda guardada en el servidor.

**¿Qué pasa si el comprador cierra la página de Mercado Pago antes de volver?**
Mercado Pago igual avisa al webhook y el pedido se confirma. Si vuelve al sitio después, un aviso le muestra el estado o le ofrece retomar el pago.

**¿Por qué el carrito se actualiza antes de guardarse?**
Es una actualización optimista: mejora mucho la sensación de velocidad (de 2 segundos a una décima). Si la base rechaza el cambio, se deshace y se avisa, así que nunca queda un dato falso.

**¿Por qué una tabla por tipo de producto?**
Porque cada tipo tiene datos distintos (stock, fechas, matriz de precios). Lo común está una vez en `products` y cada tipo agrega lo suyo; así no hay columnas vacías ni datos repetidos.

**¿Por qué no hay lógica en el HTML?**
Para que la vista se lea fácil y la lógica esté en un solo lugar, con nombre. Si hay que cambiar una regla, se cambia en el `computed` o el servicio, no en varias partes del HTML.

**¿Por qué Options API y no Composition API?**
Es la que vimos en clase y la del repo base. Cada componente tiene siempre las mismas secciones (`data`, `computed`, `methods`), lo que lo hace previsible para leer y explicar.

**¿Por qué guardan una "foto" de los datos en el pedido?**
Porque el vendedor puede cambiar el precio o el nombre después. El pedido tiene que mostrar lo que realmente se compró y a qué precio.

**¿Cómo se paga al vendedor?**
El comprador paga todo a ProviDent. La base registra cuánto le toca a cada vendedor (menos 5%). Cuando el comprador confirma la entrega, esa parte se libera y el admin la transfiere y la registra.

---

## 10. Límites conocidos y qué haríamos después

Conviene decirlos con naturalidad si preguntan: muestran que conocemos el proyecto.

- **Transferencias a vendedores manuales.** Lo siguiente sería el split automático de Mercado Pago Marketplace.
- **Recuperar contraseña por soporte**, no por email automático. Se podría activar el flujo de Supabase con un servicio de envío de emails.
- **Planes Profesional y Premium "próximamente".** El Básico muestra un límite de 3 publicaciones que hoy es informativo; habría que aplicarlo en la base al publicar.
- **El catálogo se filtra en el navegador.** Con pocos cientos de publicaciones es lo más rápido; con miles habría que paginar y buscar en la base.
- **Envíos sin integración con un correo.** El vendedor carga precio y demora a mano; la tabla `shipments` está preparada para seguimiento real.
- **Newsletter sin dominio propio.** Sin un dominio verificado en Resend, solo se puede enviar a la dirección dueña de la cuenta de Resend (alcanza para la demo). Para enviar a todos los suscriptores hay que verificar un dominio (ver `NEWSLETTER.md`).
- **El formulario del newsletter no tiene límite de envíos.** Cualquiera puede anotar emails sin cuenta. Si se abusara, se agregaría un captcha o un límite por IP en una Edge Function.
- **Tests automáticos dentro del repo.** Los flujos se validaron a mano y con scripts de prueba en el navegador; el paso siguiente sería Vitest para los servicios puros (por ejemplo `catalog-filters.js`).

---

## Glosario

- **Backend / frontend**: el frontend es lo que corre en el navegador y ve el usuario; el backend es lo que corre en un servidor (acá, Supabase).
- **SPA**: aplicación de una sola página; cambia de pantalla sin recargar.
- **Componente**: pieza de pantalla reutilizable de Vue (un archivo `.vue`).
- **Props / eventos**: cómo un componente recibe datos de su padre (props) y le avisa cosas (eventos).
- **`computed`**: valor calculado a partir de otros que Vue actualiza solo cuando cambian.
- **`ref`**: valor reactivo de Vue: cuando cambia, todo lo que lo muestra se actualiza.
- **Servicio**: archivo de JavaScript con funciones de lógica o de acceso a datos, sin HTML.
- **Patrón Observer**: un objeto guarda un dato y avisa a los que se suscribieron cuando cambia.
- **Lazy loading**: cargar el código de una página recién cuando se necesita.
- **API / RPC**: forma de pedirle algo a otro sistema. RPC es llamar a una función de la base por su nombre.
- **PostgreSQL**: el motor de base de datos relacional que usa Supabase.
- **Clave foránea**: columna que apunta al `id` de otra tabla (relaciona tablas).
- **Enum**: lista cerrada de valores permitidos para una columna.
- **RLS (Row Level Security)**: reglas en la base que deciden qué filas puede ver o cambiar cada usuario.
- **Trigger**: código de la base que se ejecuta solo cuando pasa algo en una tabla.
- **`SECURITY DEFINER`**: función que corre con los permisos de quien la creó (más altos); por eso siempre verifica quién la llama.
- **`auth.uid()`**: el id del usuario que hace la consulta, según su sesión.
- **JWT**: el "pase" firmado que identifica al usuario logueado en cada pedido.
- **Edge Function**: pequeño programa que corre en el servidor de Supabase.
- **Webhook**: dirección a la que otro sistema (Mercado Pago) avisa cuando pasa algo.
- **Idempotente**: que hacerlo dos veces da el mismo resultado que hacerlo una.
- **Snapshot**: copia de los datos en un momento dado (por ejemplo el precio al comprar).
- **Escrow / retenido**: plata que se guarda hasta que se cumple una condición (la entrega).
- **Actualización optimista**: mostrar el cambio antes de que el servidor lo confirme, y deshacerlo si falla.
- **Caché**: copia temporal de datos para no pedirlos de nuevo.
- **localStorage**: espacio del navegador para guardar datos (lo usa el carrito de invitado).
- **WebP**: formato de imagen liviano.
- **Responsive**: que se adapta a pantallas de distintos tamaños.
- **Tailwind / `@apply`**: Tailwind da clases utilitarias de CSS; `@apply` las agrupa en una clase con nombre.
- **Patch / migración**: archivo SQL con un cambio puntual a la base.
- **CORS**: permiso que da un servidor para que un sitio de otro dominio lo llame.
