import { defineConfig } from 'vite'
import react from '@vitejs/plugin-react'
import tailwindcss from '@tailwindcss/vite'
import fs from 'node:fs'
import { fileURLToPath } from 'node:url'

// Картинки, CNAME и т.п. копируются в dist без изменений
const keep = /(\.(png|jpe?g|svg|ico|webp|gif|txt|xml|webmanifest)|^CNAME)$/

const site = {
  name: 'site-files',
  closeBundle() {
    fs.renameSync('dist/app.html', 'dist/index.html')
    fs.renameSync('dist/maps-app.html', 'dist/maps.html')
    for (const f of fs.readdirSync('.')) {
      if (keep.test(f) && fs.statSync(f).isFile()) fs.copyFileSync(f, 'dist/' + f)
    }
  },
}

export default defineConfig({
  base: './',
  plugins: [react(), tailwindcss(), site],
  resolve: { alias: { '@': fileURLToPath(new URL('./src', import.meta.url)) } },
  build: { rollupOptions: { input: ['app.html', 'maps-app.html'] } },
})
