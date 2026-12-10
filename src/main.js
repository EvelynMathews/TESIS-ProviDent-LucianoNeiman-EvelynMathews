/**
 * Arranca la app: carga los estilos, el router y monta App.vue.
 */
import { createApp } from 'vue'
import router from "./router/router";
import App from './App.vue'

import './style.css'

createApp(App).use(router).mount('#app')
