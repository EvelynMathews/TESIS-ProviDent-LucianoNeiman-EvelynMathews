<script src="./sidebar.js"></script>

<template>
  <aside class="admin-sidebar" :class="{ open }">
    <h3 class="sidebar-title">Panel de Administración</h3>
    <nav>
      <ul class="menu-list">
        <li v-for="item in menuItems" :key="item.path" class="menu-item">
          <RouterLink
            :to="item.path"
            class="menu-link"
            :class="{ active: isActive(item.path) }"
            @click="navigate"
          >
            <svg class="menu-icon" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"
              stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
              <component :is="shape.tag" v-for="(shape, index) in iconShapes(item.icon)" :key="index" v-bind="shape.attrs" />
            </svg>
            <span>{{ item.name }}</span>
          </RouterLink>
        </li>
      </ul>
    </nav>
  </aside>
</template>

<style src="./sidebar.css" scoped></style>
