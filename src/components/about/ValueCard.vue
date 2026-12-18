<script>
export default {
  name: 'ValueCard',
  props: {
    title: { type: String, required: true },
    text: { type: String, required: true },
    icon: { type: Array, required: true }
  }
}
</script>

<template>
  <article class="value-card">
    <svg class="value-card-icon" viewBox="0 0 24 24" aria-hidden="true">
      <component :is="shape.tag" v-for="(shape, index) in icon" :key="index" v-bind="shape.attrs" />
    </svg>
    <h3 class="value-card-title">{{ title }}</h3>
    <p class="value-card-text">{{ text }}</p>
  </article>
</template>
