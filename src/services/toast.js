/**
 * Avisos flotantes. `showToast` agrega uno y `ToastContainer` los muestra; se van solos a los pocos segundos.
 */

let toasts = []
let observers = []
let nextId = 1

function notifyAll() {
  observers.forEach(callback => callback([...toasts]))
}

export function dismissToast(id) {
  toasts = toasts.filter(t => t.id !== id)
  notifyAll()
}

export function showToast(message, type = 'success', duration = 3500, action = null) {
  if (toasts.some(t => t.message === message)) return
  const id = nextId++
  toasts = [...toasts, { id, message, type, action }]
  notifyAll()
  setTimeout(() => dismissToast(id), duration)
}

export function subscribeToToasts(callback) {
  observers.push(callback)
  callback([...toasts])
  return () => {
    observers = observers.filter(obs => obs !== callback)
  }
}
