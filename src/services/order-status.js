/** Clase de color para el estado de un pedido (verde entregado, azul en curso, amarillo sin pagar). */
export function orderStatusClass(status) {
  if (['DELIVERED', 'COMPLETED'].includes(status)) return 'order-status-done'
  if (['PAID', 'SHIPPED', 'FULFILLING'].includes(status)) return 'order-status-active'
  if (status === 'CREATED') return 'order-status-waiting'
  return 'order-status-other'
}
