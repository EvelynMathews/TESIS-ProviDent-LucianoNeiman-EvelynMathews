/**
 * Ejecuta `refresh` cuando el usuario vuelve a la pestaña (como mucho una vez cada 10 segundos).
 * Devuelve la función para dejar de escuchar.
 */
const MIN_INTERVAL = 10 * 1000

export function onTabReturn(refresh) {
  let last = Date.now()
  const handler = () => {
    if (document.hidden || Date.now() - last < MIN_INTERVAL) return
    last = Date.now()
    refresh()
  }
  document.addEventListener('visibilitychange', handler)
  return () => document.removeEventListener('visibilitychange', handler)
}
