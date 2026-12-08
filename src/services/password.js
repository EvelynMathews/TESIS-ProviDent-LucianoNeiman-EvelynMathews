/**
 * Regla de contraseña de toda la app: simple pero no trivial (es un entorno de prueba).
 */
export const PASSWORD_MIN = 8
export const PASSWORD_HINT = `Mínimo ${PASSWORD_MIN} caracteres y al menos un número.`

/** Mensaje de error, o '' si la contraseña cumple. */
export function passwordError(password = '') {
  if (password.length < PASSWORD_MIN) return `Usá al menos ${PASSWORD_MIN} caracteres.`
  if (!/\d/.test(password)) return 'Agregá al menos un número.'
  return ''
}
