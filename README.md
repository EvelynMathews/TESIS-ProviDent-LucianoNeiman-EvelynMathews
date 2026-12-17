# ProviDent

Marketplace de productos y servicios odontológicos. Proyecto de tesis de **Luciano Neiman** y **Evelyn Mathews** para la carrera de Diseño y Programación Web (Da Vinci).

Permite a odontólogos y proveedores:
- Publicar y vender insumos, prótesis, alquileres de equipos y servicios de yeso.
- Comprar con carrito, domicilios de entrega y pago con Mercado Pago (Checkout Pro).
- Coordinar envíos con el vendedor.
- Gestionar ventas, cobros y liquidaciones desde el panel de administración.

## Stack

- Vue 3 + Vite + Tailwind CSS v4
- Supabase (Postgres, Auth, Storage, Edge Functions)
- Mercado Pago Checkout Pro (Edge Functions en `supabase/functions/`)
- Deploy en Vercel

## Instalación

### Requisitos previos
- Node.js 16+
- npm

### Pasos

1. Clonar el repositorio

```bash
git clone git@github.com:EvelynMathews/TESIS-ProviDent-LucianoNeiman-EvelynMathews.git
cd TESIS-ProviDent-LucianoNeiman-EvelynMathews
```

2. Instalar dependencias

```bash
npm install
```

3. Variables de entorno

Copiar `.env.example` a `.env.local` y completar con las credenciales de Supabase (Project Settings → API):

```bash
cp .env.example .env.local
```

```
VITE_SUPABASE_URL=https://ptnyqciqjzpuekwslbcv.supabase.co
VITE_SUPABASE_ANON_KEY=tu_supabase_anon_key_aqui
```

4. Ejecutar en modo desarrollo

```bash
npm run dev
```

## Accesos

- Sitio local: http://localhost:5173
- Panel de administración: http://localhost:5173/admin/login
- Sitio desplegado: https://provident-omega.vercel.app

Las credenciales de prueba de administración están en `datos-users-ejemplo.txt`.

## Base de datos

- Dashboard: https://supabase.com/dashboard/project/ptnyqciqjzpuekwslbcv
- Scripts SQL: `docs/database/`. Para crear la base desde cero, ejecutar `01` a `13` en orden (reflejan el estado real).
- `patches/`: historial de cambios ya aplicados. `seeds/`: datos de demostración, opcionales.

La app corre local pero se conecta a la base de datos real de Supabase, así que los datos son los mismos que en producción.

## Pagos

La integración de Mercado Pago (Checkout Pro) está documentada en [`docs/MERCADOPAGO.md`](docs/MERCADOPAGO.md). Las Edge Functions (`create-checkout`, `mp-webhook`, `verify-payment`) se despliegan desde `supabase/functions/` con la CLI de Supabase.

## Newsletter

La gente se anota desde Noticias y el admin escribe y envía el newsletter desde el panel. El envío lo hace la Edge Function `send-newsletter` con Resend. Cómo configurarlo: [`docs/NEWSLETTER.md`](docs/NEWSLETTER.md).

## Accesibilidad

Seguimos las pautas WCAG 2.2 nivel AA. Qué aplicamos, por qué y cómo lo verificamos: [`docs/ACCESIBILIDAD.md`](docs/ACCESIBILIDAD.md).

## Estructura

```
src/
├── pages/           Vistas enrutadas (Home, Productos, Checkout, Mi perfil, admin, etc.)
├── components/      Piezas de las vistas, agrupadas por tema (cart/, profile/, product-forms/…)
├── services/        Acceso a Supabase y lógica de dominio (auth, cart, products, checkout…)
├── router/          Vue Router (rutas lazy, meta títulos, scrollBehavior, catch-all)
├── middleware/      Protección de las rutas de /admin
├── config/, data/   Planes, soporte y tipos de publicación
├── styles/          Clases con nombre por tema (botones, carrito, catálogo…)
└── style.css        Tema de Tailwind e import de styles/
```

Cómo se conectan las partes y los flujos principales (carrito, publicar, pago, liquidaciones): [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md).

## Landing de presentación

`public/landing/` es una página aparte (HTML y CSS, sin build) que presenta el proyecto y lleva a la app con un link y un código QR. Vite copia `public/` tal cual a `dist/`, así que se publica en el mismo deploy en https://provident-omega.vercel.app/landing/, sin necesidad de un segundo proyecto de Vercel. El `vercel.json` excluye `landing/` del rewrite del SPA y redirige `/landing` a `/landing/` para que las rutas relativas de la página resuelvan bien.

Para verla en local alcanza con abrir `public/landing/index.html` con doble clic. Más detalles en [`public/landing/README.md`](public/landing/README.md).

## Scripts

- `npm run dev` — servidor de desarrollo
- `npm run build` — build de producción en `dist/`
- `npm run preview` — preview local del build

## Estado del proyecto

En etapa de cierre para la pre-tesis. Las funcionalidades principales (auth, catálogo, carrito, checkout con MP, panel admin, ventas y liquidaciones) están operativas.

---

Proyecto de tesis — Luciano Neiman & Evelyn Mathews
