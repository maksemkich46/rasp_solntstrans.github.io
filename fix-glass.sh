#!/usr/bin/env bash
# index.html возвращается к версии cd1ac42, на карте включается прозрачное стекло библиотеки
set -euo pipefail
[ -f Maps.jsx ] || { echo "Нет Maps.jsx. Запустите из корня репозитория."; exit 1; }

git checkout cd1ac42 -- index.html tsconfig.json src/main.tsx src/App.tsx src/Board.tsx src/Info.tsx src/ui.tsx src/index.css src/site.css src/data

cat > maps-tw.css <<'__END__'
@import "tailwindcss";
@source "./src/components/liquid-glass";

@theme {
  --font-sans: "Golos Text", system-ui, sans-serif;
}

/* без оранжевого градиента: стекло берёт цвета из того, что лежит под ним */
body { background: #e9edf0; }
html[data-theme=dark] body { background: #161b22; }
__END__

node <<'__END__'
const fs = require('fs')
const edit = (file, pairs) => {
  let t = fs.readFileSync(file, 'utf8')
  for (const [a, b] of pairs) {
    if (!t.includes(a)) throw new Error(file + ': не найдено: ' + a)
    t = t.replace(a, () => b)
  }
  fs.writeFileSync(file, t)
}
edit('Maps.jsx', [
  ["import './app.css'", "import './maps-tw.css'\nimport { GlassSurfaceProvider } from '@/components/liquid-glass/glass-surface'"],
  ["return <GlassCard live className={className} {...rest}>", "return <GlassCard live tint={0.35} blur={3} className={className} {...rest}>"],
  [".render(<App />)", ".render(<GlassSurfaceProvider surface=\"liquid\"><App /></GlassSurfaceProvider>)"],
])
edit('vite.config.js', [
  ["    fs.renameSync('dist/app.html', 'dist/index.html')\n", ""],
  ["['app.html', 'maps-app.html']", "['index.html', 'maps-app.html']"],
])
// библиотека стекла в .gitignore, поэтому Tailwind нужно указать на неё явно
edit('src/index.css', [['@import "./site.css";', '@import "./site.css";\n@source "./components/liquid-glass";']])
__END__

git rm -q --ignore-unmatch app.html app.css App.jsx database.json

bash scripts/fetch-glass.sh
npm install --no-audit --no-fund
npm run build
test -f dist/index.html && test -f dist/maps.html
echo "Сборка прошла."
