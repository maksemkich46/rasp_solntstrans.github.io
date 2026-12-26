import { useEffect, useState } from 'react'
import type { Route } from './App'

const transit = (h: number, m: number) => { const t = h * 60 + m; return t < 240 ? t + 1440 : t }
const pad = (n: number) => String(n).padStart(2, '0')
const left = (t: number) => t < 60 ? `${t} мин` : `${Math.floor(t / 60)} ч${t % 60 ? ` ${t % 60} мин` : ''}`
function moscow() {
  const [h, m] = new Intl.DateTimeFormat('ru-RU', { timeZone: 'Europe/Moscow', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).format(new Date()).split(':').map(Number)
  return { h, m, t: transit(h, m) }
}

export function Board({ id, route, vec, stop, day }: { id: string; route: Route; vec: string; stop: number; day: 'workday' | 'weekend' }) {
  const [, tick] = useState(0)
  const [open, setOpen] = useState(false)
  useEffect(() => { const i = setInterval(() => tick(n => n + 1), 15000); return () => clearInterval(i) }, [])
  const vector = route.vectors[vec], point = vector.points[stop], times = route.timings[day], now = moscow()
  const delay = Math.round(point.delay) + 1
  const all = (times ?? []).map(s => { const [h, m] = s.split(':').map(Number); return transit(h, m) + delay })
  let next = all.filter(t => t >= now.t), gone = all.filter(t => t < now.t)
  const tomorrow = next.length === 0
  if (tomorrow) { next = all; gone = [] }
  const str = (t: number) => `${pad(Math.floor(t / 60) % 24)}:${pad(t % 60)}`
  const diff = next[0] + (tomorrow ? 1440 : 0) - now.t

  return <>
    <div className="meta-route-name">{route.title}</div>
    <div className="meta-direction"><img className="ico" src="/free-icon-directional-arrows-4229482.png" alt="" />{vector.name}</div>
    <div className="meta-current-stop"><img className="ico ico-lg" src="/free-icon-bus-stop-3580523.png" alt="" />Остановка: {point.label}</div>
    <div className="mb-4 text-[13px] font-medium text-slate-500">Текущее время (МСК): <strong>{pad(now.h)}:{pad(now.m)}</strong></div>
    {id === '2' && point.label === 'Кафе «Афродита»' ? <div className="font-bold text-red-600">Расписания нет, так как остановка закрыта</div>
    : !all.length ? <div className="font-bold text-red-600">Рейсы не предусмотрены.</div>
    : <>
      {tomorrow && <div className="tomorrow-badge"><span>🌙 Все рейсы на сегодня завершены. Отображается расписание на <strong>завтра</strong>!</span></div>}
      <div className="mb-1 text-sm font-bold text-slate-500">{tomorrow ? 'Рейсы на завтра:' : 'Предстоящие рейсы:'}</div>
      <div className="grid-container">{next.map((t, i) => <div className="time-card" key={i}>
        <div className={`time-badge ${i === 0 ? 'next-closest' : ''}`}>{str(t)}</div>
        {i === 0 && (diff <= 1 && !tomorrow ? <span className="arrival-status arriving">автобус прибывает</span> : <span className="arrival-status">через {left(diff)}</span>)}
      </div>)}</div>
      {gone.length > 0 && <div className={`departed-section ${open ? 'open' : ''}`}>
        <button type="button" className="departed-toggle-btn" onClick={() => setOpen(!open)}><span>📜 Показать ушедшие рейсы ({gone.length})</span><span className="arrow">▼</span></button>
        <div className="departed-panel" style={{ maxHeight: open ? 2000 : 0 }}><div className="grid-container">{gone.map((t, i) => <div className="time-card" key={i}><div className="time-badge departed">{str(t)}</div></div>)}</div></div>
      </div>}
      {route.gen && <span className="disclaimer">Расписание этого маршрута составлено автоматически.</span>}
      <span className="disclaimer">* Время прибытия рассчитано автоматически с учётом удалённости от старта (+{delay} мин). Табло обновляется автоматически.</span>
    </>}
  </>
}
