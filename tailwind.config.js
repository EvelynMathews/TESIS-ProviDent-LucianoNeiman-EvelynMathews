// Solo carga el plugin de Flowbite (estilos base de formularios). Los colores y las tipografías están en el @theme de src/style.css.
/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{vue,js,ts,jsx,tsx}",
    "./node_modules/flowbite/**/*.js"
  ],
  plugins: [
    require('flowbite/plugin')
  ],
}
