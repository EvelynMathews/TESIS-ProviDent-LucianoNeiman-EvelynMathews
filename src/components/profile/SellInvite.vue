<script>
/** Invitación a vender en Mi perfil, para quien todavía no es vendedor. */
export default {
  name: 'SellInvite'
}
</script>

<template>
  <div class="sell-invite">
    <div class="flex-1">
      <h2 class="font-heading text-xl font-bold text-gray-800 mb-1">¿Querés vender en ProviDent?</h2>
      <p class="text-gray-700 m-0">Activá tu cuenta de vendedor y publicá insumos, prótesis o alquileres. Empezás con el plan Básico (5% de comisión por venta).</p>
      <RouterLink to="/planes" class="inline-block mt-1 text-sm font-semibold text-accent-800 hover:underline">Ver los planes</RouterLink>
    </div>
    <RouterLink to="/seller-setup" class="button button-lg button-accent whitespace-nowrap">Empezar a vender</RouterLink>
  </div>
</template>
