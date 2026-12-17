// Links del menú del celular, agrupados por lo que la persona quiere hacer.
export const EXPLORE_LINKS = [
  { label: 'Catálogo', to: '/productos' },
  { label: 'Clasificados', to: '/clasificados' },
  { label: 'Noticias', to: '/noticias' }
]

const ACCOUNT_LINKS = [
  { label: 'Mi perfil', to: '/mi-perfil' },
  { label: 'Mis compras', to: '/mis-compras' }
]

const ADMIN_LINK = { label: 'Panel de administración', to: '/admin/dashboard', highlight: true }

const SELLER_LINKS = [
  { label: 'Publicar', to: '/publicar' },
  { label: 'Mis publicaciones', to: '/mis-productos' },
  { label: 'Mis ventas', to: '/mis-ventas' },
  { label: 'Métodos de envío', to: '/seller-setup' },
  { label: 'Mi plan', to: '/planes' }
]

export function accountLinksFor(isAdmin) {
  return isAdmin ? [ADMIN_LINK, ...ACCOUNT_LINKS] : ACCOUNT_LINKS
}

// Quien todavía no vende ve cómo empezar; sin cuenta, "Empezar a vender" lleva a registrarse
export function sellLinksFor({ loggedIn, isSeller }) {
  if (loggedIn && isSeller) return SELLER_LINKS
  return [
    { label: 'Empezar a vender', to: loggedIn ? '/seller-setup' : '/register' },
    { label: 'Planes para vendedores', to: '/planes' }
  ]
}

// La ruta actual es la del link o una página dentro de él (/mis-compras/123 cuenta como /mis-compras)
export function isInside(path, to) {
  return path === to || path.startsWith(`${to}/`)
}
