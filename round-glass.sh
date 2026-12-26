#!/usr/bin/env bash
# Карта: прозрачное стекло, круглые кнопки в один ряд
set -euo pipefail
[ -f Maps.jsx ] || { echo "Нет Maps.jsx. Запустите из корня репозитория."; exit 1; }

node <<'__END__'
const fs = require('fs')
let t = fs.readFileSync('Maps.jsx', 'utf8')
const rep = (a, b) => {
  if (!t.includes(a)) throw new Error('Maps.jsx: не найдено: ' + a)
  t = t.replace(a, () => b)
}

rep('<GlassCard live tint={0.35} blur={3} ', '<GlassCard live tint={0.12} blur={1.5} ')

// Круглые кнопки карты: GlassCard с live, чтобы стекло обновлялось при движении карты
rep("const Close = ", `function Round({ children, ...rest }) {
  const button = <button type="button" className="grid size-full cursor-pointer place-items-center rounded-full font-bold" {...rest}>{children}</button>
  if (!GLASS) return button
  return <GlassCard live tint={0.12} blur={1.5} className="size-12 shrink-0 rounded-full">{button}</GlassCard>
}

const Close = `)

const from = t.indexOf('<div id="zoom"')
const to = t.indexOf('<Panel id="sheet">')
if (from < 0 || to < from) throw new Error('Maps.jsx: не найдены кнопки карты')
t = t.slice(0, from) + `<div id="zoom" className={GLASS ? '' : 'glass'}>
        <Round id="zi" aria-label="Приблизить">+</Round>
        <Round id="zo" aria-label="Отдалить">−</Round>
        <Round id="td" aria-label={dim ? 'Плоская карта (2D)' : 'Объёмная карта (3D)'}>{dim ? '2D' : '3D'}</Round>
        <Round id="rbtn" aria-label="Построить маршрут" onClick={() => (map.state().kind === 'p' ? map.clear() : map.openPlanner())}>
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="6" cy="19" r="2.2" /><circle cx="18" cy="5" r="2.2" /><path d="M8.2 19H16a3.5 3.5 0 0 0 0-7H8a3.5 3.5 0 0 1 0-7h7.8" /></svg>
        </Round>
      </div>
      ` + t.slice(to)

// крестик тоже круглый
rep('<Btn size="sm" plain="x" ', '<Btn size="sm" className={GLASS ? "size-9! min-w-0! shrink-0 p-0!" : ""} plain="x" ')
rep("'h-auto! whitespace-normal ' + className", "(className.includes('size-9!') ? '' : 'h-auto! whitespace-normal ') + className")
fs.writeFileSync('Maps.jsx', t)

fs.appendFileSync('maps-ui.css', `
/* стекло не видит холст карты, пока у его обёртки нулевая высота */
#map .mapboxgl-canvas-container { position: absolute; inset: 0; }

/* все кнопки карты одним ровным столбцом */
#zoom #rbtn { position: static; top: auto; right: auto; animation: none; }
.lg #zoom { gap: 10px; background: none; box-shadow: none; }
.lg #zoom button, .lg #zoom button:hover, .lg #zoom button:active { width: 100%; height: 100%; border: 0; background: transparent; color: var(--ink); }
`)
__END__

bash scripts/fetch-glass.sh
npm install --no-audit --no-fund
npm run build
echo "Сборка прошла."
