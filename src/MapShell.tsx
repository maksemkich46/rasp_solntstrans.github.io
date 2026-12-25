import { useEffect } from 'react'

const RouteIcon = () => <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="6" cy="19" r="2.2" /><circle cx="18" cy="5" r="2.2" /><path d="M8.2 19H16a3.5 3.5 0 0 0 0-7H8a3.5 3.5 0 0 1 0-7h7.8" /></svg>

export function MapShell() {
  // Движок ищет элементы по id, поэтому запускаем его после появления разметки
  useEffect(() => {
    if (document.getElementById('engine')) return
    const s = document.createElement('script')
    s.id = 'engine'
    s.src = '/map-engine.js'
    document.body.appendChild(s)
  }, [])
  return <>
    <div id="loader" role="status" aria-live="polite">
      <div className="bus-ld" />
      <div><b id="ldt">Загружаем карту…</b><div className="mu" id="lds">Солнцевский транспорт</div></div>
      <div className="bar"><i /></div>
      <button id="ldr" type="button">Повторить</button>
    </div>
    <div id="map" />
    <div id="hint" className="glass"><div id="hintT"><b>Солнцевский транспорт</b></div></div>
    <div id="zoom" className="glass">
      <button id="zi" aria-label="Приблизить">+</button>
      <button id="zo" aria-label="Отдалить">−</button>
      <button id="td" aria-label="Объёмная карта (3D)"><span id="tdl">3D</span></button>
    </div>
    <button id="rbtn" className="glass" aria-label="Построить маршрут"><RouteIcon /></button>
    <div id="sheet" className="glass" />
  </>
}
