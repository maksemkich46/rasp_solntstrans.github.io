import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwind from '@tailwindcss/vite'
export default defineConfig({ base: '/', build: { rolldownOptions: { input: ['index.html', 'maps.html'] } }, plugins: [react(), tailwind()], resolve: { alias: { '@': '/src' } } })
