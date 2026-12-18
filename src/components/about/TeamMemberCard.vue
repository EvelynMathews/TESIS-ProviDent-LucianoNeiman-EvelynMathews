<script>
export default {
  name: 'TeamMemberCard',
  props: {
    name: { type: String, required: true },
    initials: { type: String, required: true },
    role: { type: String, required: true },
    tone: { type: String, default: 'primary' }
  },
  computed: {
    avatarClass() {
      return `team-avatar-${this.tone}`
    }
  }
}
</script>

<template>
  <article class="team-card">
    <span class="team-avatar" :class="avatarClass" aria-hidden="true">{{ initials }}</span>
    <div>
      <h3 class="team-name">{{ name }}</h3>
      <p class="team-role">{{ role }}</p>
    </div>
  </article>
</template>
