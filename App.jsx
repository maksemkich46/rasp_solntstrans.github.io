import { StrictMode, useEffect, useState } from 'react'
import { createRoot } from 'react-dom/client'
import { GlassButton, GlassCard, GlassTabs } from '@/components/liquid-glass'
import { GlassDialog, GlassDialogContent, GlassDialogTitle, GlassDialogClose } from '@/components/liquid-glass/glass-dialog'
import { GlassSelect } from '@/components/liquid-glass/glass-select'
import { Switch } from '@/components/liquid-glass/controls/Switch'
import database from './database.json'
import './app.css'

const ROUTE_ORDER = ['2М', 'К', '3п', '7', '11М', '13Э', '51Э', '78', '19М', '22']
const DAYS = [{ value: 'workday', label: 'Будни' }, { value: 'weekend', label: 'Выходные' }]
const YANDEX = 'https://yandex.ru/maps/?um=constructor%3Aadde7256b0867267b61a6d15bfdd2ef8c316e64ab25f849999afc411588e47d2&source=constructorLink'

const readGlass = () => { try { return localStorage.getItem('lg') !== 'off' } catch { return true } }

// Сутки перевозок: всё раньше 04:00 относится к предыдущему дню
const transit = (h, m) => { const t = h * 60 + m; return t < 240 ? t + 1440 : t }
const pad = (n) => String(n).padStart(2, '0')

function moscowNow() {
  const parts = new Intl.DateTimeFormat('ru-RU', { timeZone: 'Europe/Moscow', hour: 'numeric', minute: 'numeric' }).formatToParts(new Date())
  const get = (type) => parseInt(parts.find((p) => p.type === type).value, 10)
  return { h: get('hour'), m: get('minute') }
}

const left = (min) => min < 60 ? min + ' мин' : Math.floor(min / 60) + ' ч' + (min % 60 ? ' ' + (min % 60) + ' мин' : '')

/* ---------- Стекло из библиотеки или обычные элементы, если тумблер выключен ---------- */

function Btn({ glass, active, onClick, children, className = '' }) {
  const layout = 'w-full h-auto! min-h-12 py-3 whitespace-normal font-semibold ' + className
  if (glass) {
    return (
      <GlassButton material={active ? 'tinted' : 'clear'} onClick={onClick} className={layout + (active ? ' bg-slate-900 text-white' : '')}>
        {children}
      </GlassButton>
    )
  }
  return (
    <button type="button" onClick={onClick}
      className={'flex cursor-pointer items-center justify-center gap-2 rounded-xl border border-slate-900/15 px-4 ' + (active ? 'bg-slate-900 text-white ' : 'bg-slate-50 ') + layout}>
      {children}
    </button>
  )
}

function Panel({ glass, className, children }) {
  return glass
    ? <GlassCard className={className}>{children}</GlassCard>
    : <div className={'rounded-3xl bg-white shadow-xl ' + className}>{children}</div>
}

function Modal({ glass, open, onClose, title, closeText = 'Закрыть', children }) {
  if (glass) {
    return (
      <GlassDialog open={open} onOpenChange={(v) => { if (!v) onClose() }}>
        <GlassDialogContent className="max-h-[92vh] w-[95vw] max-w-md overflow-y-auto">
          <GlassDialogTitle>{title}</GlassDialogTitle>
          {children}
          <GlassDialogClose variant="solid">{closeText}</GlassDialogClose>
        </GlassDialogContent>
      </GlassDialog>
    )
  }
  if (!open) return null
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-slate-900/40 p-3" onClick={onClose}>
      <div role="dialog" aria-modal="true" aria-label={title} onClick={(e) => e.stopPropagation()}
        className="flex max-h-[92vh] w-full max-w-md flex-col gap-4 overflow-y-auto rounded-3xl bg-white p-6 text-center">
        <h2 className="text-lg font-bold">{title}</h2>
        {children}
        <button type="button" onClick={onClose} className="cursor-pointer rounded-xl bg-slate-900 p-3 font-bold text-white">{closeText}</button>
      </div>
    </div>
  )
}

function GlassToggle({ on, onChange }) {
  const text = 'Прозрачные панели из жидкого стекла. Выключите, если сайт тормозит.'
  if (on) return <Switch label="Жидкое стекло" description={text} labelSide="left" color="#FFA000" checked={on} onChange={onChange} />
  return (
    <label className="flex items-center justify-between gap-4 text-left">
      <span><b className="block">Жидкое стекло</b><span className="text-sm text-slate-500">{text}</span></span>
      <button type="button" role="switch" aria-checked="false" aria-label="Жидкое стекло" onClick={() => onChange(true)}
        className="h-8 w-14 shrink-0 cursor-pointer rounded-full bg-slate-900/30 p-1">
        <span className="block size-6 rounded-full bg-white shadow" />
      </button>
    </label>
  )
}

function StopPicker({ glass, points, value, onChange }) {
  const options = points.map((p, i) => ({ value: String(i), label: p.label + (p.delay === 0 ? ' (Начальная)' : ' (+' + p.delay + ' мин)') }))
  const current = value === null ? null : String(value)
  const set = (v) => onChange(v === null || v === '' ? null : Number(v))
  if (glass) {
    return <GlassSelect className="w-full" label="Выберите остановку" placeholder="-- Выберите остановку --" options={options} value={current} onValueChange={set} />
  }
  return (
    <label className="block text-xs font-bold uppercase">
      Выберите остановку
      <select value={current ?? ''} onChange={(e) => set(e.target.value)} className="mt-2 w-full rounded-xl border border-slate-900/15 bg-white p-3 text-base font-semibold normal-case">
        <option value="" disabled>-- Выберите остановку --</option>
        {options.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
      </select>
    </label>
  )
}

/* ---------- Табло ---------- */

const Times = ({ children }) => <div className="mt-2 grid grid-cols-4 gap-2.5">{children}</div>

function Board({ glass, route, vector, stopIdx, day }) {
  const [, tick] = useState(0)
  const [showGone, setShowGone] = useState(false)
  useEffect(() => {
    const id = setInterval(() => tick((n) => n + 1), 15000)
    return () => clearInterval(id)
  }, [])

  const point = vector.points[stopIdx]
  const clock = moscowNow()
  const now = transit(clock.h, clock.m)
  // округляем: иначе дробная задержка даёт время вида 06:2.99
  const offset = Math.round(point.delay + 1)
  const all = route.timings[day].map((s) => {
    const [h, m] = s.split(':').map(Number)
    const t = transit(h, m) + offset
    return { t, text: pad(Math.floor(t / 60) % 24) + ':' + pad(t % 60) }
  })
  let gone = all.filter((a) => a.t < now)
  let next = all.filter((a) => a.t >= now)
  const tomorrow = next.length === 0
  if (tomorrow) { next = all; gone = [] }

  const head = (
    <>
      <span className="inline-block rounded-full border border-orange-200 bg-orange-50 px-3 py-1 text-sm font-bold uppercase">{route.title}</span>
      <p className="mt-3 text-sm font-semibold text-slate-600">
        <img src="./free-icon-directional-arrows-4229482.png" alt="" className="mr-2 inline size-4" />{vector.name}
      </p>
      <p className="my-2 text-xl font-bold">
        <img src="./free-icon-bus-stop-3580523.png" alt="" className="mr-2 inline size-6" />Остановка: {point.label}
      </p>
      <p className="mb-4 text-sm text-slate-500">Текущее время (МСК): <strong>{pad(clock.h)}:{pad(clock.m)}</strong></p>
    </>
  )

  if (route === database['2'] && point.label === 'Кафе «Афродита»') {
    return <>{head}<p className="font-bold text-red-600">Расписания нет, так как остановка закрыта</p></>
  }

  return (
    <>
      {head}
      {tomorrow && (
        <p className="mb-4 rounded-xl border border-[#FFA000] bg-orange-50 p-3 text-sm font-bold text-orange-800">
          🌙 Все рейсы на сегодня завершены. Отображается расписание на завтра!
        </p>
      )}
      <p className="text-sm font-bold text-slate-500">{tomorrow ? 'Рейсы на завтра:' : 'Предстоящие рейсы:'}</p>
      <Times>
        {next.map((a, i) => {
          const diff = (tomorrow ? a.t + 1440 : a.t) - now
          return (
            <div key={i} className="flex flex-col items-center gap-1">
              <span className={'w-full rounded-xl py-2 text-center font-bold text-white ' + (i === 0 ? 'bg-emerald-500 ring-4 ring-emerald-500/30' : 'bg-slate-900/80')}>{a.text}</span>
              {i === 0 && (diff <= 1 && !tomorrow
                ? <span className="animate-pulse text-center text-xs font-bold text-red-500">автобус прибывает</span>
                : <span className="text-center text-xs font-bold text-emerald-600">через {left(diff)}</span>)}
            </div>
          )
        })}
      </Times>
      {gone.length > 0 && (
        <div className="mt-5">
          <Btn glass={glass} onClick={() => setShowGone(!showGone)}>📜 {showGone ? 'Скрыть' : 'Показать'} ушедшие рейсы ({gone.length})</Btn>
          {showGone && (
            <Times>{gone.map((a, i) => <span key={i} className="rounded-xl bg-slate-900/10 py-2 text-center text-slate-500 line-through">{a.text}</span>)}</Times>
          )}
        </div>
      )}
      {route.gen && <p className="mt-3 text-xs text-slate-500">Расписание этого маршрута составлено автоматически.</p>}
      <p className="mt-3 text-xs text-slate-500">* Время прибытия рассчитано автоматически с учётом удалённости от старта (+{offset} мин). Табло обновляется автоматически.</p>
    </>
  )
}

/* ---------- Страница ---------- */

function App() {
  const [glass, setGlass] = useState(readGlass)
  const [modal, setModal] = useState(null)
  const [routeId, setRoute] = useState(null)
  const [vecId, setVec] = useState(null)
  const [stopIdx, setStop] = useState(null)
  const [day, setDay] = useState('workday')

  const toggleGlass = (on) => {
    setGlass(on)
    try { localStorage.setItem('lg', on ? 'on' : 'off') } catch {}
  }
  const reset = () => { setRoute(null); setVec(null); setStop(null) }
  const close = () => setModal(null)

  const route = routeId === null ? null : database[routeId]
  const vector = route && vecId ? route.vectors[vecId] : null
  const icon = (src) => <img src={'./' + src} alt="" className="size-6" />
  const heading = (text) => (
    <div className="mb-2 flex items-center justify-between text-xs font-bold uppercase">
      {text}
      {routeId !== null && <button type="button" onClick={reset} className="cursor-pointer text-orange-600 normal-case underline">↩ Сбросить</button>}
    </div>
  )

  return (
    <main className="mx-auto max-w-[650px] px-2 py-4 sm:py-10">
      <Panel glass={glass} className="overflow-hidden">
        <header className="bg-[#FFA000]/70 px-6 py-8">
          <h1 className="text-3xl font-bold tracking-tight text-slate-900">Солнцевский транспорт</h1>
        </header>

        <div className="space-y-5 p-5 sm:p-8">
          <div className="space-y-2.5">
            <Btn glass={glass} onClick={() => setModal('settings')}>{icon('setting.png')}Настройки</Btn>
            <div className="grid gap-2.5 sm:grid-cols-2">
              <Btn glass={glass} onClick={() => setModal('fare')}>{icon('free-icon-ticket-validator-2054271.png')}Стоимость проезда</Btn>
              <Btn glass={glass} onClick={() => setModal('scheme')}>{icon('free-icon-road-map-3162947.png')}Схемы транспорта</Btn>
            </div>
          </div>

          {!route && (
            <section>
              {heading('Выберите маршрут')}
              <div className="space-y-2.5">
                {ROUTE_ORDER.map((k) => <Btn key={k} glass={glass} onClick={() => setRoute(k)}>{database[k].fullName}</Btn>)}
              </div>
            </section>
          )}

          {route && !vector && (
            <section>
              {heading('Выберите направление')}
              <div className="space-y-2.5">
                {Object.entries(route.vectors).map(([k, v]) => <Btn key={k} glass={glass} onClick={() => setVec(k)}>{v.name}</Btn>)}
              </div>
            </section>
          )}

          {vector && (
            <section>
              {heading('')}
              <StopPicker glass={glass} points={vector.points} value={stopIdx} onChange={setStop} />
            </section>
          )}

          {vector && stopIdx !== null && (
            <section>
              <p className="mb-2 text-xs font-bold uppercase">Режим движения транспорта</p>
              {glass ? (
                <GlassTabs aria-label="Режим движения транспорта" size="lg" options={DAYS} value={day} onValueChange={setDay} />
              ) : (
                <div className="grid grid-cols-2 gap-2.5">
                  {DAYS.map((d) => <Btn key={d.value} glass={false} active={day === d.value} onClick={() => setDay(d.value)}>{d.label}</Btn>)}
                </div>
              )}
            </section>
          )}

          <div className="rounded-2xl border border-slate-900/15 bg-white/60 p-5">
            {vector && stopIdx !== null
              ? <Board glass={glass} route={route} vector={vector} stopIdx={stopIdx} day={day} />
              : <p className="text-center text-slate-600">Выберите параметры выше для вывода актуального расписания.</p>}
          </div>
        </div>

        <p className="border-t border-white/50 p-5 text-center text-[13px] text-slate-700">
          <strong>Внимание!</strong> Сервис, маршруты и расписание являются полностью вымышленными. Проект создан в демонстрационных целях на основе топонимики посёлка Солнцево.
        </p>
        <footer className="bg-slate-900/80 px-5 py-4 text-center text-sm font-semibold text-slate-300">
          Унифициционный цифровой сервис • Администрация городского округа Солнцево
        </footer>
      </Panel>

      <Modal glass={glass} open={modal === 'settings'} onClose={close} title="Настройки">
        <GlassToggle on={glass} onChange={toggleGlass} />
      </Modal>

      <Modal glass={glass} open={modal === 'fare'} onClose={close} title="Стоимость проезда" closeText="Понятно">
        <div className="grid grid-cols-2 gap-3 text-center">
          {[['Картой / СБП', '32 ₽'], ['Наличными', '39 ₽']].map(([name, price]) => (
            <div key={name} className="rounded-2xl border-2 border-[#FFA000] bg-orange-50 p-4 text-slate-900">
              <p className="text-xs font-bold text-orange-800 uppercase">{name}</p>
              <p className="text-3xl font-bold">{price}</p>
            </div>
          ))}
        </div>
        <p className="text-center text-sm">Льготы действуют на всех маршрутах городского округа.</p>
        <div className="rounded-2xl border-2 border-red-300 bg-red-50 p-5 text-center text-red-700">
          <p className="font-bold uppercase">Штраф за безбилетный проезд:</p>
          <p className="text-6xl font-extrabold">1500 ₽</p>
          <p className="mt-3 text-sm text-slate-500">Штраф уже за повторное нарушение: 3000 ₽</p>
        </div>
      </Modal>

      <Modal glass={glass} open={modal === 'scheme'} onClose={close} title="Выберите тип схемы">
        <div className="grid grid-cols-2 gap-3">
          {[
            ['maps.html', 'MapboxScheme.jpg', 'Интерактивная схема с расписанием', false],
            [YANDEX, 'yandex_scheme.jpg', 'Электронная схема', true],
          ].map(([href, img, title, external]) => (
            <a key={img} href={href} target={external ? '_blank' : undefined} rel={external ? 'noopener' : undefined}
              className="relative aspect-[3/4] overflow-hidden rounded-2xl border border-white/80">
              <img src={'./' + img} alt="" className="absolute inset-0 size-full object-cover" />
              <span className="absolute inset-x-0 bottom-0 bg-gradient-to-t from-slate-900/95 p-3 pt-12 text-left text-sm font-bold text-white">{title}</span>
            </a>
          ))}
        </div>
      </Modal>
    </main>
  )
}

createRoot(document.getElementById('root')).render(<StrictMode><App /></StrictMode>)
