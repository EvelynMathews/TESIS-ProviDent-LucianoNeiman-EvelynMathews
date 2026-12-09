<script>
export default {
  name: 'OrganicShapes',
  props: {
    variant: { type: String, default: 'page' },
    count: { type: Number, required: true }
  },
  computed: {
    baseClass() {
      return this.variant === 'page' ? 'organic-shape' : `organic-shape-${this.variant}`
    }
  },
  methods: {
    shapeClass(n) {
      return [this.baseClass, `${this.baseClass}-${n}`]
    }
  }
}
</script>

<template>
  <div v-for="n in count" :key="n" :class="shapeClass(n)" aria-hidden="true"></div>
</template>
