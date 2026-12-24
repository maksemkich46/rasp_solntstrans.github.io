import { useEffect } from 'react'
import { GlassButton } from '@/components/liquid-glass/glass-button'
import { GlassCard } from '@/components/liquid-glass/glass-card'

const RouteIcon = () => <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="6" cy="19" r="2.2" /><circle cx="18" cy="5" r="2.2" /><path d="M8.2 19H16a3.5 3.5 0 0 0 0-7H8a3.5 3.5 0 0 1 0-7h7.8" /></svg>

export function MapShell({ glass }: { glass: boolean }) {
  // Движок ищет элементы по id, поэтому запускаем его после появления разметки
  useEffect(() => {
    if (document.getElementById('engine')) return
    const s = document.createElement('script')
    s.id = 'engine'
    s.src = '/map-engine.js'
    document.body.appendChild(s)
  }, [])
  const btn = 'size-12! p-0! text-xl! font-bold'
  const zoom = [['zi', 'Приблизить', '+'], ['zo', 'Отдалить', '−'], ['td', 'Объёмная карта (3D)', '3D']]
  return <>
    <div id="loader" role="status" aria-live="polite">
      <div className="bus-ld" />
      <div><b id="ldt">Загружаем карту…</b><div className="mu" id="lds">Солнцевский транспорт</div></div>
      <div className="bar"><i /></div>
      <button id="ldr" type="button">Повторить</button>
    </div>
    <div id="map" />
    {glass ? <div id="hint"><GlassCard className="p-4"><div id="hintT"><b>Солнцевский транспорт</b></div></GlassCard></div>
      : <div id="hint" className="glass"><div id="hintT"><b>Солнцевский транспорт</b></div></div>}
    <div id="zoom" className={glass ? '' : 'glass'}>
      {zoom.map(([id, label, text]) => {
        const inner = <span id={id === 'td' ? 'tdl' : undefined}>{text}</span>
        return glass ? <GlassButton key={id} id={id} aria-label={label} className={btn}>{inner}</GlassButton>
          : <button key={id} id={id} aria-label={label}>{inner}</button>
      })}
    </div>
    {glass ? <GlassButton id="rbtn" aria-label="Построить маршрут" className={btn}><RouteIcon /></GlassButton>
      : <button id="rbtn" className="glass" aria-label="Построить маршрут"><RouteIcon /></button>}
    {glass
      ? <div id="sheet"><GlassCard className="absolute! inset-0 rounded-[26px]"><div id="sheetBody" /></GlassCard></div>
      : <div id="sheet" className="glass" />}
  </>
}
