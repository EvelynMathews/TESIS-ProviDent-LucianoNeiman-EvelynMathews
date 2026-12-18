<script>
import OrganicShapes from '../components/home/OrganicShapes.vue'
import ValueCard from '../components/about/ValueCard.vue'
import TeamMemberCard from '../components/about/TeamMemberCard.vue'
import { MISSION, VALUES, TEAM } from '../data/about'

export default {
  name: 'About',
  components: { OrganicShapes, ValueCard, TeamMemberCard },
  data() {
    return {
      mission: MISSION,
      values: VALUES,
      team: TEAM
    }
  }
}
</script>

<template>
  <section class="page-decorated">
    <OrganicShapes variant="profile" :count="6" />

    <div class="page-wide-container">
      <header class="community-header">
        <p class="community-eyebrow">Nosotros</p>
        <h1 class="community-title">Somos ProviDent</h1>
        <p class="community-lead">El marketplace que conecta a odontólogos, laboratorios y proveedores de toda la Argentina.</p>
      </header>

      <section class="about-block" aria-labelledby="about-mission-title">
        <h2 id="about-mission-title" class="about-heading">Nuestra misión</h2>
        <p class="about-mission">{{ mission }}</p>
      </section>

      <section class="about-block about-story" aria-labelledby="about-story-title">
        <h2 id="about-story-title" class="about-heading">Por qué nació</h2>
        <p>
          ProviDent nació de la experiencia directa en el rubro odontológico. Conseguir insumos confiables,
          un laboratorio para una prótesis o un equipo en alquiler dependía de contactos, llamadas y el boca en boca.
        </p>
        <p>
          Quisimos reunir todo en un solo lugar: con precios claros, pago seguro y envíos coordinados con cada vendedor,
          para que tanto un consultorio grande como un profesional que recién empieza tengan las mismas oportunidades.
        </p>
      </section>

      <section class="about-block" aria-labelledby="about-values-title">
        <h2 id="about-values-title" class="about-heading">Lo que nos guía</h2>
        <div class="values-grid rise-row-4">
          <ValueCard v-for="value in values" :key="value.title" v-bind="value" class="scroll-rise" />
        </div>
      </section>

      <section class="about-block" aria-labelledby="about-team-title">
        <h2 id="about-team-title" class="about-heading">El equipo</h2>
        <p class="about-team-intro">
          ProviDent es el proyecto de tesis de la carrera de Diseño y Programación Web de la Escuela Da Vinci.
        </p>
        <div class="team-grid">
          <TeamMemberCard v-for="member in team" :key="member.name" v-bind="member" class="scroll-rise" />
        </div>
      </section>

      <section class="about-cta" aria-labelledby="about-cta-title">
        <h2 id="about-cta-title" class="about-cta-title">¿Tenés dudas o una propuesta?</h2>
        <p class="about-cta-text">Escribinos y te respondemos a la brevedad.</p>
        <div class="about-cta-actions">
          <RouterLink to="/soporte" class="button button-lg button-white">Escribinos</RouterLink>
          <RouterLink to="/productos" class="button button-lg about-cta-outline">Explorar el catálogo</RouterLink>
        </div>
      </section>
    </div>
  </section>
</template>
