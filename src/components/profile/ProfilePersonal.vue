<script>
/** Datos personales en Mi perfil, con accesos para completar lo que falta y cambiar la contraseña. */
export default {
  name: 'ProfilePersonal',
  props: {
    profile: { type: Object, required: true }
  },
  computed: {
    fullName() {
      return `${this.profile.name} ${this.profile.lastName}`
    },
    location() {
      return this.profile.location || 'Sin completar'
    },
    locationClass() {
      return this.profile.location ? 'font-semibold text-gray-800' : 'text-gray-600'
    },
    bio() {
      return this.profile.bio || 'Sin completar'
    },
    bioClass() {
      return this.profile.bio ? 'text-gray-800' : 'text-gray-600'
    }
  }
}
</script>

<template>
  <div class="panel p-6">
    <h2 class="title-section">Datos personales</h2>
    <dl class="space-y-4">
      <div>
        <dt class="text-sm text-gray-600">Nombre completo</dt>
        <dd class="font-semibold text-gray-800 m-0">{{ fullName }}</dd>
      </div>
      <div>
        <dt class="text-sm text-gray-600">Email</dt>
        <dd class="font-semibold text-gray-800 m-0 break-all">{{ profile.email }}</dd>
      </div>
      <div>
        <dt class="text-sm text-gray-600">Ubicación</dt>
        <dd class="m-0" :class="locationClass">
          {{ location }}
          <RouterLink v-if="!profile.location" to="/mi-perfil/editar" class="link ml-1 text-sm">Agregar</RouterLink>
        </dd>
      </div>
      <div>
        <dt class="text-sm text-gray-600">Sobre vos</dt>
        <dd class="m-0 whitespace-pre-line" :class="bioClass">{{ bio }}<RouterLink v-if="!profile.bio" to="/mi-perfil/editar" class="link ml-2 text-sm">Agregar</RouterLink></dd>
      </div>
    </dl>

    <div class="mt-6 pt-5 border-t border-gray-100">
      <h3 class="text-base font-semibold text-gray-800 mb-3">Contraseña</h3>
      <RouterLink to="/mi-perfil/editar#cambiar-contrasena" class="button button-sm button-outline h-10">Cambiar contraseña</RouterLink>
    </div>
  </div>
</template>
