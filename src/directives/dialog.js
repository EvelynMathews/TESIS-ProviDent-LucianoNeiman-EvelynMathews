/**
 * v-dialog="cerrar": comportamiento accesible de una ventana modal.
 * Al abrirse lleva el foco adentro, Escape la cierra, Tab no se escapa de la ventana
 * y al cerrarse el foco vuelve al botón que la abrió. Con varias abiertas, solo responde la de arriba.
 */
const FOCUSABLE = 'a[href], button:not([disabled]), input:not([disabled]):not([type="hidden"]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])'
const openDialogs = []

function focusables(el) {
  return [...el.querySelectorAll(FOCUSABLE)].filter(node => node.offsetParent !== null)
}

function keepFocusInside(event, el) {
  const items = focusables(el)
  if (!items.length) {
    event.preventDefault()
    el.focus()
    return
  }
  const first = items[0]
  const last = items[items.length - 1]
  if (event.shiftKey && document.activeElement === first) {
    event.preventDefault()
    last.focus()
  } else if (!event.shiftKey && document.activeElement === last) {
    event.preventDefault()
    first.focus()
  }
}

export default {
  mounted(el, binding) {
    el._dialog = {
      close: binding.value,
      previousFocus: document.activeElement,
      onKeydown(event) {
        if (openDialogs[openDialogs.length - 1] !== el) return
        if (event.key === 'Escape' && typeof el._dialog.close === 'function') {
          event.stopPropagation()
          el._dialog.close()
        } else if (event.key === 'Tab') {
          keepFocusInside(event, el)
        }
      }
    }
    if (!el.hasAttribute('tabindex')) el.setAttribute('tabindex', '-1')
    openDialogs.push(el)
    document.addEventListener('keydown', el._dialog.onKeydown)
    requestAnimationFrame(() => (focusables(el)[0] || el).focus())
  },
  updated(el, binding) {
    el._dialog.close = binding.value
  },
  unmounted(el) {
    document.removeEventListener('keydown', el._dialog.onKeydown)
    openDialogs.splice(openDialogs.indexOf(el), 1)
    const previous = el._dialog.previousFocus
    if (previous && document.contains(previous)) previous.focus()
  }
}
