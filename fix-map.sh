#!/usr/bin/env bash
# Если свой стиль карты не найден (404), карта откроется на стандартном стиле Mapbox
set -euo pipefail
[ -f scripts/extract.mjs ] || { echo "Нет scripts/extract.mjs. Запустите из корня репозитория."; exit 1; }

node <<'EOF'
const fs = require('fs')
const file = 'scripts/extract.mjs'
let code = fs.readFileSync(file, 'utf8')
if (code.includes('STYLE_FALLBACK')) process.exit(0)
const anchor = "return {engine:engine.replace(mapStart,mapStart+'preserveDrawingBuffer:true,')"
if (!code.includes(anchor)) throw new Error('Не найдено место для правки в scripts/extract.mjs')
const patch = `// STYLE_FALLBACK: запасной стиль, если свой удалён или недоступен
  const onError="map.on('error',e=>{if(!ready&&!loadFail){";
  if(!engine.includes(onError)) throw new Error('Не найден обработчик ошибок карты');
  engine=engine.replace(onError,()=>"let fellBack=false;\\nmap.on('error',e=>{if(!ready&&!fellBack&&e&&e.error&&e.error.status===404&&String(e.error.url).includes('/styles/v1/burmalda/')){fellBack=true;console.warn('Свой стиль карты не найден, включён стандартный');map.setStyle('mapbox://styles/mapbox/standard');return}\\nif(!ready&&!loadFail){");
  `
code = code.replace(anchor, () => patch + anchor)
code = code.replace('const top=cut(', 'const top=cut(').replace("const engine=top+`", "let engine=top+`")
fs.writeFileSync(file, code)
EOF

bash scripts/fetch-glass.sh
npm install --no-audit --no-fund
npm run build
grep -q "mapbox://styles/mapbox/standard" src/generated/engine.js
echo "Сборка прошла."
