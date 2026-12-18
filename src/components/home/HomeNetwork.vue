<script>
import { MAP_ARGENTINA, MAP_NEIGHBORS, CITIES, AVATARS, DEVICES } from './network-illustration'

export default {
  name: 'HomeNetwork',
  data() {
    return {
      argentina: MAP_ARGENTINA,
      neighbors: MAP_NEIGHBORS,
      cities: CITIES,
      avatars: AVATARS,
      devices: DEVICES
    }
  },
  methods: {
    placeAt(item) {
      return `translate(${item.x} ${item.y})`
    },
    avatarClass(avatar, index) {
      return [`net-avatar-${index + 1}`, { 'net-extra': avatar.extra }]
    },
    linkClass(avatar, index) {
      return [`net-link-${index + 1}`, { 'net-extra': avatar.extra }]
    },
    pinClass(index) {
      return `net-pin-${index + 1}`
    },
    deviceClass(index) {
      return `net-device-${index + 1}`
    }
  }
}
</script>

<template>
  <section class="network-section" aria-labelledby="network-title">
    <div class="network-inner">
      <div class="network-text">
        <p class="network-eyebrow">Red profesional</p>
        <h2 id="network-title" class="network-title">ProviDent: más que una aplicación, una red profesional</h2>
        <p class="network-copy">
          Odontólogos, laboratorios, proveedores y estudiantes de toda la Argentina, conectados en un solo lugar
          para comprar, vender, sumar equipo y mantenerse al día.
        </p>
      </div>

      <div class="network-art">
        <svg class="network-svg" viewBox="0 0 600 600" role="img" aria-labelledby="network-art-title">
          <title id="network-art-title">Mapa de Argentina con profesionales de distintas ciudades conectados por ProviDent</title>
          <defs>
            <clipPath id="net-globe-clip">
              <circle cx="300" cy="300" r="190" />
            </clipPath>
            <clipPath id="net-avatar-clip">
              <circle r="38" />
            </clipPath>
          </defs>

          <circle class="net-orbit" cx="300" cy="300" r="262" />
          <circle class="net-orbit-inner" cx="300" cy="300" r="226" />

          <g class="net-globe">
            <circle class="net-globe-ring" cx="300" cy="300" r="198" />
            <g class="net-globe-map">
              <circle class="net-ocean" cx="300" cy="300" r="190" />
              <path v-for="(country, index) in neighbors" :key="index" class="net-country" :d="country" />
              <path class="net-argentina" :d="argentina" />
            </g>
          </g>

          <path v-for="(avatar, index) in avatars" :key="`link-${avatar.id}`" class="net-link" :class="linkClass(avatar, index)" :d="avatar.link" />

          <g v-for="(city, index) in cities" :key="city.name" :class="pinClass(index)">
            <circle class="net-pulse" :cx="city.x" :cy="city.y" r="6" />
            <circle class="net-pin" :cx="city.x" :cy="city.y" r="5" />
          </g>

          <g v-for="(avatar, index) in avatars" :key="avatar.id" class="net-avatar" :class="avatarClass(avatar, index)" :transform="placeAt(avatar)">
            <g class="net-avatar-float">
              <circle class="net-avatar-ring" r="42" />
              <g class="net-avatar-face">
                <component :is="shape.tag" v-for="(shape, shapeIndex) in avatar.shapes" :key="shapeIndex" v-bind="shape.attrs" :class="shape.cls" />
              </g>
            </g>
          </g>

          <g v-for="(device, index) in devices" :key="device.id" class="net-device-item" :class="deviceClass(index)" :transform="placeAt(device)">
            <g class="net-device-float">
              <component :is="shape.tag" v-for="(shape, shapeIndex) in device.shapes" :key="shapeIndex" v-bind="shape.attrs" :class="shape.cls" />
            </g>
          </g>

          <path class="net-spark net-spark-1" d="M88 120l4 11 11 4-11 4-4 11-4-11-11-4 11-4z" />
          <path class="net-spark net-spark-2" d="M520 470l3 8 8 3-8 3-3 8-3-8-8-3 8-3z" />
          <path class="net-spark net-spark-3" d="M500 96l3 8 8 3-8 3-3 8-3-8-8-3 8-3z" />
        </svg>
      </div>
    </div>
  </section>
</template>
