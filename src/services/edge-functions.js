/**
 * Llamada a una Edge Function. Si la función responde con un error de negocio ({ error: { code, message } })
 * se lanza un EdgeFunctionError con ese código y mensaje, así cada servicio decide qué mostrar.
 */
import { supabase } from './supabase'

export class EdgeFunctionError extends Error {
  constructor(code, message, details = {}) {
    super(message)
    this.code = code
    this.details = details
  }
}

export async function invokeEdgeFunction(name, body) {
  const { data, error } = await supabase.functions.invoke(name, { body })
  if (!error) return data

  // FunctionsHttpError trae la respuesta de la función; sin respuesta es un problema de conexión
  let payload = null
  try { payload = await error.context?.json() } catch { /* sin cuerpo */ }
  const { code = 'NETWORK', message = '', ...details } = payload?.error || {}
  throw new EdgeFunctionError(code, message, details)
}
