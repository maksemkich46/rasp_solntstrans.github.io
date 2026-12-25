#!/usr/bin/env bash
# Распаковка React-версии сайта и пробная сборка. Запуск из корня репозитория: bash setup-site-v2.sh
set -euo pipefail

mkdir -p .github/workflows scripts legacy
if [ ! -f legacy/maps.html ]; then
  [ -f maps.html ] || { echo "Нет maps.html. Положите ваш файл в корень репозитория."; exit 1; }
  cp maps.html legacy/maps.html
fi

cat > 'app.html' <<'__END_OF_FILE__'
<!DOCTYPE html>
<html lang="ru">
<head><meta name="AIGC" content="{&quot;Label&quot;:&quot;1&quot;,&quot;ContentProducer&quot;:&quot;CherryStudio&quot;,&quot;ProduceID&quot;:&quot;01a2ad4f-9bd9-772f-b300-3e15b472fea4&quot;,&quot;ReservedCode1&quot;:&quot;&quot;,&quot;ContentPropagator&quot;:&quot;CherryStudio&quot;,&quot;PropagateID&quot;:&quot;01a2ad4f-9bd9-772f-b300-3e15b472fea4&quot;,&quot;ReservedCode2&quot;:&quot;&quot;}"><meta name="author" content="Cherry Studio">
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Солнцевский Транспорт — Интерактивное Расписание</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Golos+Text:wght@400;500;600;700;800&display=swap" rel="stylesheet">
</head>
<body>
  <div id="root"></div>
  <script type="module" src="/App.jsx"></script>
</body>
</html>
__END_OF_FILE__

cat > 'app.css' <<'__END_OF_FILE__'
@import "tailwindcss";
@source "./src/components/liquid-glass";

@theme {
  --font-sans: "Golos Text", system-ui, sans-serif;
}

body {
  min-height: 100vh;
  color: #1e293b;
  background: #ff9500 linear-gradient(135deg, #ffb300, #ff6d00) fixed;
}
__END_OF_FILE__

cat > 'App.jsx' <<'__END_OF_FILE__'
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
__END_OF_FILE__

cat > 'database.json' <<'__END_OF_FILE__'
{
  "2М": {
    "fullName": "Автобус 2М (Автостанция — ЖДС Шумаково)",
    "title": "Маршрут 2М",
    "timings": {
      "workday": [
        "06:00",
        "06:30",
        "07:00",
        "07:30",
        "08:00",
        "08:30",
        "09:00",
        "10:00",
        "11:00",
        "12:00",
        "13:00",
        "14:00",
        "15:00",
        "15:30",
        "16:00",
        "16:30",
        "17:00",
        "17:30",
        "18:00",
        "18:30",
        "19:00",
        "20:00",
        "21:00",
        "22:30"
      ],
      "weekend": [
        "07:00",
        "08:00",
        "09:00",
        "10:00",
        "11:00",
        "12:00",
        "13:00",
        "14:00",
        "15:00",
        "16:00",
        "17:00",
        "18:00",
        "19:00",
        "20:00",
        "21:00",
        "22:00"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: ЖДС Шумаково",
        "points": [
          {
            "label": "Автостанция",
            "delay": 0
          },
          {
            "label": "Почтовая улица, д29",
            "delay": 1.99
          },
          {
            "label": "Сеть быстрого питания \"Сити\"",
            "delay": 3.35
          },
          {
            "label": "Ветклиника",
            "delay": 5.05
          },
          {
            "label": "Кафе \"Афродита\"",
            "delay": 6.31
          },
          {
            "label": "Дом Культуры",
            "delay": 7.8
          },
          {
            "label": "Дорожная улица",
            "delay": 10.96
          },
          {
            "label": "Зуевский ДК",
            "delay": 12.46
          },
          {
            "label": "Улица Погореловка",
            "delay": 13.76
          },
          {
            "label": "Пляж",
            "delay": 15.63
          },
          {
            "label": "Урочище Дубовое",
            "delay": 18.11
          },
          {
            "label": "Малая Зуевка",
            "delay": 19.29
          },
          {
            "label": "Малозуевское кладбище",
            "delay": 21.07
          },
          {
            "label": "Урочище Зуевское (по требованию)",
            "delay": 23.51
          },
          {
            "label": "Пляж",
            "delay": 25.28
          },
          {
            "label": "Урочище Мандрыкино (по требованию)",
            "delay": 27.13
          },
          {
            "label": "Меловая-1",
            "delay": 29.88
          },
          {
            "label": "Заречная улица - Меловая-2",
            "delay": 31.6
          },
          {
            "label": "Меловая-3",
            "delay": 33.92
          },
          {
            "label": "Корпоративная",
            "delay": 36.94
          },
          {
            "label": "Улица Марии Овсянниковой",
            "delay": 39.38
          },
          {
            "label": "Выползовское кладбище",
            "delay": 44.12
          },
          {
            "label": "Урочище Выгори",
            "delay": 45.87
          },
          {
            "label": "Выползово",
            "delay": 47.93
          },
          {
            "label": "Гвардейская улица",
            "delay": 50.42
          },
          {
            "label": "Урочище Роща",
            "delay": 52.22
          },
          {
            "label": "Второе Максимово",
            "delay": 54.14
          },
          {
            "label": "Сеймская улица",
            "delay": 57.68
          },
          {
            "label": "Машнино",
            "delay": 60.76
          },
          {
            "label": "Урочище Алех",
            "delay": 63.35
          },
          {
            "label": "Шумаковский пляж",
            "delay": 65.71
          },
          {
            "label": "Набережная улица - Шумаково",
            "delay": 67.64
          },
          {
            "label": "Шумаково",
            "delay": 68.83
          },
          {
            "label": "Центральная улица - Шумаково",
            "delay": 70.03
          },
          {
            "label": "Ленинчи - Железнодороностанционный",
            "delay": 72.37
          },
          {
            "label": "ЖДС Шумаково (Конечная)",
            "delay": 73.43
          }
        ]
      },
      "backward": {
        "name": "В сторону: Автостанция",
        "points": [
          {
            "label": "ЖДС Шумаково",
            "delay": 0
          },
          {
            "label": "Станционная улица",
            "delay": 1.56
          },
          {
            "label": "Центральная улица - Шумаково",
            "delay": 3.41
          },
          {
            "label": "Шумаково",
            "delay": 4.61
          },
          {
            "label": "Набережная улица - Шумаково",
            "delay": 5.8
          },
          {
            "label": "Шумаковский пляж",
            "delay": 7.73
          },
          {
            "label": "Озеро Глинка",
            "delay": 10.09
          },
          {
            "label": "Машнино",
            "delay": 12.68
          },
          {
            "label": "Сеймская улица",
            "delay": 15.75
          },
          {
            "label": "Второе Максимово",
            "delay": 19.3
          },
          {
            "label": "Урочище Роща",
            "delay": 21.21
          },
          {
            "label": "Гвардейская улица",
            "delay": 23.01
          },
          {
            "label": "Выползово",
            "delay": 25.5
          },
          {
            "label": "Урочище Выгори",
            "delay": 27.56
          },
          {
            "label": "Выползовское кладбище",
            "delay": 29.31
          },
          {
            "label": "Улица Марии Овсянниковой",
            "delay": 34.05
          },
          {
            "label": "Корпоративная",
            "delay": 36.5
          },
          {
            "label": "Меловая-3",
            "delay": 39.51
          },
          {
            "label": "Заречная улица - Меловая-2",
            "delay": 41.84
          },
          {
            "label": "Меловая-1",
            "delay": 43.55
          },
          {
            "label": "Урочище Мандрыкино (по требованию)",
            "delay": 46.31
          },
          {
            "label": "Пляж",
            "delay": 48.16
          },
          {
            "label": "Урочище Зуевское (по требованию)",
            "delay": 49.92
          },
          {
            "label": "Малозуевское кладбище",
            "delay": 52.36
          },
          {
            "label": "Урочище Дубовое",
            "delay": 54.68
          },
          {
            "label": "Пляж",
            "delay": 57.16
          },
          {
            "label": "Улица Погореловка",
            "delay": 59.02
          },
          {
            "label": "Зуевский ДК",
            "delay": 60.32
          },
          {
            "label": "Ручей Меловский - Дорожный",
            "delay": 62.99
          },
          {
            "label": "Базарная улица",
            "delay": 64.48
          },
          {
            "label": "Кафе \"Афродита\"",
            "delay": 66.48
          },
          {
            "label": "Ветклиника",
            "delay": 67.74
          },
          {
            "label": "Сеть быстрого питания \"Сити\"",
            "delay": 69.43
          },
          {
            "label": "Почтовая улица, д8",
            "delay": 71.3
          },
          {
            "label": "Автостанция (Конечная)",
            "delay": 72.78
          }
        ]
      }
    }
  },
  "К": {
    "fullName": "Автобус К (Детский лагерь) [Кольцевой]",
    "title": "Маршрут К [Кольцевой]",
    "timings": {
      "workday": [
        "06:00",
        "07:30",
        "09:00",
        "10:30",
        "12:00",
        "13:30",
        "15:00",
        "16:30",
        "18:00",
        "19:30",
        "21:00",
        "22:20"
      ],
      "weekend": [
        "06:30",
        "08:50",
        "11:10",
        "13:30",
        "15:50",
        "18:10",
        "20:30",
        "22:20"
      ]
    },
    "vectors": {
      "circular": {
        "name": "Кольцевой (По часовой стрелке)",
        "points": [
          {
            "label": "Детский лагерь (до кольцевого участка)",
            "delay": 0
          },
          {
            "label": "Поворот на улицу Чекулаева (до кольцевого участка)",
            "delay": 2
          },
          {
            "label": "Сеть быстрого питания \"Сити\" (до кольцевого участка)",
            "delay": 4
          },
          {
            "label": "Переулок Победы (до кольцевого участка)",
            "delay": 6
          },
          {
            "label": "Улица Чекулаева (до кольцевого участка)",
            "delay": 8
          },
          {
            "label": "АЗС на Заречной (до кольцевого участка)",
            "delay": 10
          },
          {
            "label": "Улица Чибисовка (в кольцевом участке)",
            "delay": 12
          },
          {
            "label": "Профессиональное училище №34 (в кольцевом участке)",
            "delay": 14
          },
          {
            "label": "Обоянская улица, 21 (в кольцевом участке)",
            "delay": 16
          },
          {
            "label": "Река Ивица (в кольцевом участке)",
            "delay": 18
          },
          {
            "label": "Обоянская улица, 5 (в кольцевом участке)",
            "delay": 20
          },
          {
            "label": "Водонапорная башня (по требованию) (в кольцевом участке)",
            "delay": 22
          },
          {
            "label": "Улица Вылетаевка, 17 (в кольцевом участке)",
            "delay": 24
          },
          {
            "label": "Ж/Д Переезд на Жуковке (в кольцевом участке)",
            "delay": 26
          },
          {
            "label": "ДСП «Адмирал» (в кольцевом участке)",
            "delay": 28
          },
          {
            "label": "Болотный переулок (в кольцевом участке)",
            "delay": 30
          },
          {
            "label": "АЗС на Заречной (после кольцевого участка)",
            "delay": 32
          },
          {
            "label": "Улица Чекулаева (после кольцевого участка)",
            "delay": 34
          },
          {
            "label": "Сеть быстрого питания \"Сити\" (после кольцевого участка)",
            "delay": 36
          },
          {
            "label": "2-я улица Пушкина (после кольцевого участка)",
            "delay": 38
          },
          {
            "label": "Первомайский переулок (после кольцевого участка)",
            "delay": 40
          },
          {
            "label": "Поворот на Заречную улицу (после кольцевого участка)",
            "delay": 42
          },
          {
            "label": "Детский лагерь (после кольцевого участка)",
            "delay": 44
          }
        ]
      }
    }
  },
  "3п": {
    "fullName": "Автобус 3п (Река Сейм — Центр)",
    "title": "Маршрут 3п",
    "timings": {
      "workday": [
        "06:00",
        "07:30",
        "09:00",
        "10:30",
        "12:00",
        "13:30",
        "15:00",
        "16:30",
        "18:00",
        "19:30",
        "21:00",
        "22:40"
      ],
      "weekend": [
        "06:20",
        "08:20",
        "10:20",
        "12:20",
        "14:20",
        "16:20",
        "18:20",
        "20:20",
        "22:40"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: Центр",
        "points": [
          {
            "label": "Река Сейм",
            "delay": 0
          },
          {
            "label": "Улица Королькова",
            "delay": 1.16
          },
          {
            "label": "1-я Луговая улица",
            "delay": 2.47
          },
          {
            "label": "Солнцевская школа",
            "delay": 5.51
          },
          {
            "label": "Улица 50 лет Октября (по требованию)",
            "delay": 7.05
          },
          {
            "label": "Центр (Конечная)",
            "delay": 8.23
          }
        ]
      },
      "backward": {
        "name": "В сторону: Река Сейм",
        "points": [
          {
            "label": "Центр",
            "delay": 0
          },
          {
            "label": "Улица 40 лет Октября (по требованию)",
            "delay": 1.41
          },
          {
            "label": "МФЦ",
            "delay": 2.36
          },
          {
            "label": "Кафе \"Урарту\"",
            "delay": 4.15
          },
          {
            "label": "1-я Луговая улица",
            "delay": 6.41
          },
          {
            "label": "Улица Королькова",
            "delay": 7.72
          },
          {
            "label": "Река Сейм (Конечная)",
            "delay": 8.88
          }
        ]
      }
    }
  },
  "7": {
    "fullName": "Автобус 7 (Рябиновая улица — Автостанция)",
    "title": "Маршрут 7",
    "timings": {
      "workday": [
        "06:10",
        "08:10",
        "10:10",
        "12:10",
        "14:10",
        "16:10",
        "18:10",
        "20:10",
        "22:40"
      ],
      "weekend": [
        "06:40",
        "09:40",
        "12:40",
        "15:40",
        "18:40",
        "21:40"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: Автостанция",
        "points": [
          {
            "label": "Рябиновая улица",
            "delay": 0
          },
          {
            "label": "Могильничи",
            "delay": 1.34
          },
          {
            "label": "Улица Поповка",
            "delay": 2.65
          },
          {
            "label": "Зуевское Старое кладбище",
            "delay": 4.16
          },
          {
            "label": "Центральная улица - Заречная",
            "delay": 5.75
          },
          {
            "label": "Зуевская школа",
            "delay": 7.25
          },
          {
            "label": "Зуевский детский сад",
            "delay": 8.51
          },
          {
            "label": "Улица Меловское",
            "delay": 10.04
          },
          {
            "label": "Чижевских",
            "delay": 11.4
          },
          {
            "label": "Пожарная часть",
            "delay": 13.09
          },
          {
            "label": "Филиал Сбербанка",
            "delay": 14.15
          },
          {
            "label": "Центр",
            "delay": 15.27
          },
          {
            "label": "Магазин \"Пятёрочка\"",
            "delay": 16.21
          },
          {
            "label": "Солнцевский центр соцпомощи \"Успех\"",
            "delay": 17.34
          },
          {
            "label": "Автостанция (Конечная)",
            "delay": 18.63
          }
        ]
      },
      "backward": {
        "name": "В сторону: Рябиновая улица",
        "points": [
          {
            "label": "Автостанция",
            "delay": 0
          },
          {
            "label": "Солнцевский центр соцпомощи \"Успех\"",
            "delay": 1.29
          },
          {
            "label": "Магазин \"Пятёрочка\"",
            "delay": 2.42
          },
          {
            "label": "Центр",
            "delay": 3.36
          },
          {
            "label": "Филиал Сбербанка",
            "delay": 4.48
          },
          {
            "label": "Пожарная часть",
            "delay": 5.54
          },
          {
            "label": "Чижевских",
            "delay": 7.23
          },
          {
            "label": "Улица Меловское",
            "delay": 8.59
          },
          {
            "label": "Зуевский детский сад",
            "delay": 10.12
          },
          {
            "label": "Зуевская школа",
            "delay": 11.38
          },
          {
            "label": "Центральная улица - Заречная",
            "delay": 12.88
          },
          {
            "label": "Зуевское Новое кладбище",
            "delay": 14.73
          },
          {
            "label": "Улица Вылетаевка",
            "delay": 15.81
          },
          {
            "label": "Могильничи",
            "delay": 17.29
          },
          {
            "label": "Рябиновая улица (Конечная)",
            "delay": 18.63
          }
        ]
      }
    }
  },
  "11М": {
    "fullName": "Автобус 11М (ЖДС Шумаково — Река Сейм)",
    "title": "Маршрут 11М",
    "timings": {
      "workday": [
        "06:00",
        "07:00",
        "08:00",
        "09:00",
        "10:30",
        "12:00",
        "13:30",
        "15:00",
        "16:00",
        "17:00",
        "18:00",
        "19:00",
        "20:30",
        "21:30",
        "22:35"
      ],
      "weekend": [
        "07:00",
        "08:30",
        "10:00",
        "11:30",
        "13:00",
        "14:30",
        "16:00",
        "17:30",
        "19:00",
        "20:30",
        "22:00"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: Река Сейм",
        "points": [
          {
            "label": "ЖДС Шумаково",
            "delay": 0
          },
          {
            "label": "Станционная улица",
            "delay": 1.55
          },
          {
            "label": "Машкино",
            "delay": 2.66
          },
          {
            "label": "Школа",
            "delay": 4.1
          },
          {
            "label": "Речная улица",
            "delay": 6.01
          },
          {
            "label": "Алексеевка",
            "delay": 8.01
          },
          {
            "label": "Улица И. Р.  Медведевой",
            "delay": 10.31
          },
          {
            "label": "Максимово",
            "delay": 11.62
          },
          {
            "label": "Полевая улица",
            "delay": 13.39
          },
          {
            "label": "Барский лес",
            "delay": 14.79
          },
          {
            "label": "Халино",
            "delay": 16.42
          },
          {
            "label": "Улица Победы",
            "delay": 18.3
          },
          {
            "label": "Дорохо-Доренское",
            "delay": 19.8
          },
          {
            "label": "Конарево-2",
            "delay": 21.94
          },
          {
            "label": "Центральная улица - ЖДС Гридасово",
            "delay": 24.0
          },
          {
            "label": "ЖДС Гридасово",
            "delay": 25.98
          },
          {
            "label": "Урочище Солнцевское",
            "delay": 28.4
          },
          {
            "label": "Лесная улица",
            "delay": 30.23
          },
          {
            "label": "Солнцевское ПАТП",
            "delay": 33.21
          },
          {
            "label": "Ивановка",
            "delay": 34.67
          },
          {
            "label": "Центральная улица - Ивановка",
            "delay": 35.92
          },
          {
            "label": "Сеймская улица",
            "delay": 37.19
          },
          {
            "label": "Улица Чекулаева",
            "delay": 41.04
          },
          {
            "label": "Кафе \"Урарту\"",
            "delay": 43.22
          },
          {
            "label": "Почта России",
            "delay": 45.11
          },
          {
            "label": "Первомайская улица",
            "delay": 46.11
          },
          {
            "label": "Базарная улица, дом 26",
            "delay": 47.36
          },
          {
            "label": "Базарная улица",
            "delay": 48.81
          },
          {
            "label": "2-я Луговая улица, д108",
            "delay": 50.07
          },
          {
            "label": "Улица Строителей, д18A",
            "delay": 51.64
          },
          {
            "label": "Улица Строителей, д26",
            "delay": 52.94
          },
          {
            "label": "улица Строителей, д34",
            "delay": 53.99
          },
          {
            "label": "2-я Луговая улица",
            "delay": 55.65
          },
          {
            "label": "Набережная улица",
            "delay": 56.9
          },
          {
            "label": "Река Сейм (Конечная)",
            "delay": 59.77
          }
        ]
      },
      "backward": {
        "name": "В сторону: ЖДС Шумаково",
        "points": [
          {
            "label": "Река Сейм",
            "delay": 0
          },
          {
            "label": "Набережная улица",
            "delay": 2.87
          },
          {
            "label": "2-я Луговая улица",
            "delay": 4.12
          },
          {
            "label": "Ветклиника",
            "delay": 5.55
          },
          {
            "label": "Улица Строителей, д26",
            "delay": 6.84
          },
          {
            "label": "Улица Строителей, д18A",
            "delay": 8.14
          },
          {
            "label": "2-я Луговая улица, д108",
            "delay": 9.71
          },
          {
            "label": "Базарная улица",
            "delay": 10.96
          },
          {
            "label": "Базарная улица, дом 26",
            "delay": 12.42
          },
          {
            "label": "Солнцевская школа",
            "delay": 14.53
          },
          {
            "label": "Переулок Победы",
            "delay": 16.7
          },
          {
            "label": "АЗС на Заречной",
            "delay": 18.79
          },
          {
            "label": "Болотный переулок",
            "delay": 20.29
          },
          {
            "label": "ДСП \"Адмирал\"",
            "delay": 21.96
          },
          {
            "label": "Сеймская улица",
            "delay": 23.23
          },
          {
            "label": "Центральная улица - Ивановка",
            "delay": 24.51
          },
          {
            "label": "Ивановка",
            "delay": 25.76
          },
          {
            "label": "Солнцевское ПАТП",
            "delay": 27.21
          },
          {
            "label": "Лесная улица",
            "delay": 30.19
          },
          {
            "label": "Урочище Солнцевское",
            "delay": 32.02
          },
          {
            "label": "ЖДС Гридасово",
            "delay": 34.44
          },
          {
            "label": "Центральная улица - ЖДС Гридасово",
            "delay": 36.43
          },
          {
            "label": "Конарево-2",
            "delay": 38.48
          },
          {
            "label": "Дорохо-Доренское",
            "delay": 40.62
          },
          {
            "label": "Улица Победы",
            "delay": 42.12
          },
          {
            "label": "Халино",
            "delay": 44.0
          },
          {
            "label": "Барский лес",
            "delay": 45.64
          },
          {
            "label": "Полевая улица",
            "delay": 47.04
          },
          {
            "label": "Максимово",
            "delay": 48.8
          },
          {
            "label": "Урочище Максимовское",
            "delay": 50.56
          },
          {
            "label": "Алексеевка",
            "delay": 52.41
          },
          {
            "label": "Речная улица",
            "delay": 54.41
          },
          {
            "label": "Школа",
            "delay": 56.32
          },
          {
            "label": "Машкино",
            "delay": 57.76
          },
          {
            "label": "Ленинчи - Железнодороностанционный",
            "delay": 59.38
          },
          {
            "label": "ЖДС Шумаково (Конечная)",
            "delay": 60.42
          }
        ]
      }
    }
  },
  "13Э": {
    "fullName": "Автобус 13Э (Детский лагерь — Субботино) [Экспресс]",
    "title": "Маршрут 13Э",
    "timings": {
      "workday": [
        "05:50",
        "06:30",
        "07:10",
        "08:00",
        "09:00",
        "10:30",
        "12:00",
        "13:30",
        "15:00",
        "16:00",
        "17:00",
        "18:00",
        "19:30",
        "21:00"
      ],
      "weekend": [
        "06:40",
        "08:20",
        "10:00",
        "11:40",
        "13:20",
        "15:00",
        "16:40",
        "18:20",
        "20:00",
        "21:40"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: Субботино",
        "points": [
          {
            "label": "Детский лагерь",
            "delay": 0
          },
          {
            "label": "Поворот на Заречную улицу",
            "delay": 1.23
          },
          {
            "label": "ЦРБ",
            "delay": 2.73
          },
          {
            "label": "Улица Чекулаева",
            "delay": 3.99
          },
          {
            "label": "Улица Свободы",
            "delay": 5.57
          },
          {
            "label": "1-я Привокзальная улица",
            "delay": 6.88
          },
          {
            "label": "Автостанция",
            "delay": 8.44
          },
          {
            "label": "Солнцевский центр соцпомощи \"Успех\"",
            "delay": 10.13
          },
          {
            "label": "Стоматология",
            "delay": 11.55
          },
          {
            "label": "Магазин \"Пятёрочка\"",
            "delay": 13.0
          },
          {
            "label": "Центр",
            "delay": 13.93
          },
          {
            "label": "Филиал Сбербанка",
            "delay": 15.04
          },
          {
            "label": "Улица 50 лет Октября",
            "delay": 16.47
          },
          {
            "label": "Первомайская улица",
            "delay": 17.65
          },
          {
            "label": "МФЦ",
            "delay": 19.03
          },
          {
            "label": "Улица 40 лет Октября",
            "delay": 20.01
          },
          {
            "label": "Филиал Сбербанка",
            "delay": 21.74
          },
          {
            "label": "Пожарная часть",
            "delay": 22.93
          },
          {
            "label": "Чижевских",
            "delay": 24.34
          },
          {
            "label": "Улица Меловское",
            "delay": 25.86
          },
          {
            "label": "Зуевский ДК",
            "delay": 27.49
          },
          {
            "label": "Улица Погореловка",
            "delay": 28.79
          },
          {
            "label": "Пляж",
            "delay": 30.65
          },
          {
            "label": "Урочище Дубовое",
            "delay": 33.14
          },
          {
            "label": "Малая Зуевка",
            "delay": 34.44
          },
          {
            "label": "Урочище Голичье (по требованию)",
            "delay": 43.79
          },
          {
            "label": "Луговая улица",
            "delay": 47.0
          },
          {
            "label": "Медпункт",
            "delay": 48.31
          },
          {
            "label": "Школа",
            "delay": 49.8
          },
          {
            "label": "Река Лещинка",
            "delay": 51.22
          },
          {
            "label": "Поворот на Луговую улицу",
            "delay": 53.15
          },
          {
            "label": "Луговая улица",
            "delay": 54.58
          },
          {
            "label": "Поворот на Самсоновку",
            "delay": 56.56
          },
          {
            "label": "Луговая улица",
            "delay": 58.45
          },
          {
            "label": "Поворот на Луговую улицу",
            "delay": 59.87
          },
          {
            "label": "Река Лещинка",
            "delay": 61.78
          },
          {
            "label": "Школа",
            "delay": 63.21
          },
          {
            "label": "Администрация Субботина",
            "delay": 64.68
          },
          {
            "label": "Субботинское кладбище",
            "delay": 66.05
          },
          {
            "label": "Субботинский ДК",
            "delay": 67.14
          },
          {
            "label": "Субботино (Конечная)",
            "delay": 68.59
          }
        ]
      },
      "backward": {
        "name": "В сторону: Детский лагерь",
        "points": [
          {
            "label": "Субботино",
            "delay": 0
          },
          {
            "label": "Субботинский ДК",
            "delay": 1.45
          },
          {
            "label": "Субботинское кладбище",
            "delay": 2.54
          },
          {
            "label": "Церковь",
            "delay": 3.8
          },
          {
            "label": "Школа",
            "delay": 5.39
          },
          {
            "label": "Река Лещинка",
            "delay": 6.81
          },
          {
            "label": "Поворот на Луговую улицу",
            "delay": 8.72
          },
          {
            "label": "Луговая улица",
            "delay": 10.14
          },
          {
            "label": "Поворот на Самсоновку",
            "delay": 12.04
          },
          {
            "label": "Луговая улица",
            "delay": 14.01
          },
          {
            "label": "Поворот на Луговую улицу",
            "delay": 15.44
          },
          {
            "label": "Река Лещинка",
            "delay": 17.37
          },
          {
            "label": "Школа",
            "delay": 18.79
          },
          {
            "label": "Центральная улица",
            "delay": 20.32
          },
          {
            "label": "Луговая улица",
            "delay": 21.59
          },
          {
            "label": "Урочище Голичье (по требованию)",
            "delay": 24.8
          },
          {
            "label": "Малая Зуевка",
            "delay": 34.15
          },
          {
            "label": "Урочище Дубовое",
            "delay": 35.45
          },
          {
            "label": "Пляж",
            "delay": 37.94
          },
          {
            "label": "Улица Погореловка",
            "delay": 39.8
          },
          {
            "label": "Зуевский ДК",
            "delay": 41.1
          },
          {
            "label": "Улица Меловское",
            "delay": 42.73
          },
          {
            "label": "Чижевских",
            "delay": 44.26
          },
          {
            "label": "Пожарная часть",
            "delay": 45.66
          },
          {
            "label": "Филиал Сбербанка",
            "delay": 46.85
          },
          {
            "label": "Центр",
            "delay": 47.95
          },
          {
            "label": "Улица Октябрьская",
            "delay": 48.71
          },
          {
            "label": "Магазин \"Пятёрочка\"",
            "delay": 53.0
          },
          {
            "label": "Стоматология",
            "delay": 54.44
          },
          {
            "label": "Солнцевский центр соцпомощи \"Успех\"",
            "delay": 55.86
          },
          {
            "label": "Автостанция",
            "delay": 57.55
          },
          {
            "label": "Переулок Победы",
            "delay": 59.02
          },
          {
            "label": "Улица Больничная",
            "delay": 60.47
          },
          {
            "label": "Улица Таманская",
            "delay": 61.77
          },
          {
            "label": "ЦРБ",
            "delay": 63.26
          },
          {
            "label": "Поворот на 2-ую улицу Пушкина",
            "delay": 64.42
          },
          {
            "label": "Детский лагерь (Конечная)",
            "delay": 65.99
          }
        ]
      }
    },
    "gen": true
  },
  "51Э": {
    "fullName": "Автобус 51Э (Субботино — Стародубцево) [Экспресс]",
    "title": "Маршрут 51Э",
    "timings": {
      "workday": [
        "07:05",
        "08:25",
        "10:15",
        "13:15",
        "16:15",
        "18:15",
        "20:45"
      ],
      "weekend": [
        "07:55",
        "11:15",
        "14:35",
        "17:55",
        "21:15",
        "22:55"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: Стародубцево",
        "points": [
          {
            "label": "Субботино",
            "delay": 0
          },
          {
            "label": "Субботино (Альт.)",
            "delay": 2.36
          },
          {
            "label": "Старый Лещин",
            "delay": 9.05
          },
          {
            "label": "Козьмодемьяновка",
            "delay": 11.92
          },
          {
            "label": "Большая Козьмодемьяновка",
            "delay": 14.61
          },
          {
            "label": "Богдановка",
            "delay": 20.68
          },
          {
            "label": "Ниженка",
            "delay": 22.99
          },
          {
            "label": "Стародубцево",
            "delay": 29.12
          },
          {
            "label": "Ефросимовка",
            "delay": 32.48
          },
          {
            "label": "Стародубцево (Конечная)",
            "delay": 34.86
          }
        ]
      },
      "backward": {
        "name": "В сторону: Субботино",
        "points": [
          {
            "label": "Стародубцево",
            "delay": 0
          },
          {
            "label": "Ефросимовка",
            "delay": 2.39
          },
          {
            "label": "Стародубцево",
            "delay": 5.74
          },
          {
            "label": "Ниженка",
            "delay": 11.87
          },
          {
            "label": "Богдановка",
            "delay": 14.18
          },
          {
            "label": "Большая Козьмодемьяновка",
            "delay": 20.25
          },
          {
            "label": "Козьмодемьяновка",
            "delay": 22.95
          },
          {
            "label": "Старый Лещин",
            "delay": 25.81
          },
          {
            "label": "Субботино (Альт.)",
            "delay": 32.5
          },
          {
            "label": "Субботино (Конечная)",
            "delay": 34.86
          }
        ]
      }
    },
    "gen": true
  },
  "78": {
    "fullName": "Автобус 78 (ДСП «Адмирал» — Маликов сад)",
    "title": "Маршрут 78",
    "timings": {
      "workday": [
        "06:30",
        "07:10",
        "07:50",
        "08:30",
        "09:10",
        "09:50",
        "10:30",
        "11:10",
        "11:50",
        "12:30",
        "13:10",
        "13:50",
        "14:30",
        "15:10",
        "15:50",
        "16:30",
        "17:10",
        "17:50",
        "18:30",
        "19:10",
        "19:50",
        "20:30"
      ],
      "weekend": [
        "07:30",
        "08:30",
        "09:30",
        "10:30",
        "11:30",
        "12:30",
        "13:30",
        "14:30",
        "15:30",
        "16:30",
        "17:30",
        "18:30",
        "19:30"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: Маликов сад",
        "points": [
          {
            "label": "ДСП \"Адмирал\"",
            "delay": 0
          },
          {
            "label": "Болотный переулок",
            "delay": 2.16
          },
          {
            "label": "АЗС на Заречной",
            "delay": 3.5
          },
          {
            "label": "Улица Чекулаева",
            "delay": 4.91
          },
          {
            "label": "Кафе \"Урарту\"",
            "delay": 7.02
          },
          {
            "label": "Ветклиника",
            "delay": 8.91
          },
          {
            "label": "Кафе \"Афродита\"",
            "delay": 10.14
          },
          {
            "label": "Дом Культуры",
            "delay": 11.5
          },
          {
            "label": "Ручей Меловский - Дорожный",
            "delay": 13.43
          },
          {
            "label": "Дорожная улица",
            "delay": 15.12
          },
          {
            "label": "Зуевский ДК",
            "delay": 16.61
          },
          {
            "label": "Новая улица",
            "delay": 17.77
          },
          {
            "label": "Никольская церковь",
            "delay": 18.74
          },
          {
            "label": "Центральная улица - Заречная",
            "delay": 19.76
          },
          {
            "label": "Заречная улица, д17",
            "delay": 20.82
          },
          {
            "label": "Маликов сад (Конечная)",
            "delay": 22.25
          }
        ]
      },
      "backward": {
        "name": "В сторону: ДСП \"Адмирал\"",
        "points": [
          {
            "label": "Маликов сад",
            "delay": 0
          },
          {
            "label": "Заречная улица, д17",
            "delay": 1.43
          },
          {
            "label": "Центральная улица - Заречная",
            "delay": 2.49
          },
          {
            "label": "Новая улица",
            "delay": 3.83
          },
          {
            "label": "Зуевский ДК",
            "delay": 4.99
          },
          {
            "label": "Дорожная улица",
            "delay": 6.47
          },
          {
            "label": "Ручей Меловский - Дорожный",
            "delay": 8.17
          },
          {
            "label": "Базарная улица",
            "delay": 9.74
          },
          {
            "label": "Кафе \"Афродита\"",
            "delay": 11.46
          },
          {
            "label": "Кафе \"Урарту\"",
            "delay": 13.93
          },
          {
            "label": "Переулок Победы",
            "delay": 15.29
          },
          {
            "label": "ДСП \"Адмирал\" (Конечная)",
            "delay": 19.65
          }
        ]
      }
    },
    "gen": true
  },
  "19М": {
    "fullName": "Автобус 19М (Малая Зуевка — Дежевка)",
    "title": "Маршрут 19М",
    "timings": {
      "workday": [
        "06:30",
        "07:10",
        "07:50",
        "08:30",
        "09:10",
        "09:50",
        "10:30",
        "11:10",
        "11:50",
        "12:30",
        "13:10",
        "13:50",
        "14:30",
        "15:10",
        "15:50",
        "16:30",
        "17:10",
        "17:50",
        "18:30",
        "19:10",
        "19:50",
        "20:30"
      ],
      "weekend": [
        "07:30",
        "08:30",
        "09:30",
        "10:30",
        "11:30",
        "12:30",
        "13:30",
        "14:30",
        "15:30",
        "16:30",
        "17:30",
        "18:30",
        "19:30"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: Дежевка",
        "points": [
          {
            "label": "Малая Зуевка",
            "delay": 0
          },
          {
            "label": "Урочище Дубовое",
            "delay": 1.78
          },
          {
            "label": "Пляж",
            "delay": 4.36
          },
          {
            "label": "Улица Погореловка",
            "delay": 6.16
          },
          {
            "label": "Зуевский ДК",
            "delay": 7.55
          },
          {
            "label": "Никольская церковь",
            "delay": 9.1
          },
          {
            "label": "Центральная улица - Заречная",
            "delay": 10.12
          },
          {
            "label": "Зуевское Новое кладбище",
            "delay": 11.8
          },
          {
            "label": "Зуевка-2",
            "delay": 13.42
          },
          {
            "label": "Центральная улица - Поворотная, д100",
            "delay": 14.69
          },
          {
            "label": "Центральная улица - Поворотная, д164",
            "delay": 16.37
          },
          {
            "label": "Центральная улица - Поворотная, д162",
            "delay": 18.03
          },
          {
            "label": "ЖДС Надежевка",
            "delay": 21.29
          },
          {
            "label": "Поворот на Луговую улицу - Александровскую",
            "delay": 23.72
          },
          {
            "label": "Александровка",
            "delay": 24.83
          },
          {
            "label": "Река Ржава",
            "delay": 26.39
          },
          {
            "label": "Надежевка",
            "delay": 27.69
          },
          {
            "label": "Поворот на Луговую улицу - Надежевскую",
            "delay": 29.09
          },
          {
            "label": "Центральная улица - Дежевская, д2",
            "delay": 31.38
          },
          {
            "label": "Дежевская школа",
            "delay": 32.68
          },
          {
            "label": "Дежевка (Конечная)",
            "delay": 34.05
          }
        ]
      },
      "backward": {
        "name": "В сторону: Малая Зуевка",
        "points": [
          {
            "label": "Дежевка",
            "delay": 0
          },
          {
            "label": "Школьная улица",
            "delay": 0.8
          },
          {
            "label": "Дежевская школа",
            "delay": 2.02
          },
          {
            "label": "Центральная улица - Дежевская, д2",
            "delay": 3.32
          },
          {
            "label": "Поворот на Луговую улицу - Надежевскую",
            "delay": 5.61
          },
          {
            "label": "Надежевка",
            "delay": 7.01
          },
          {
            "label": "Река Ржава",
            "delay": 8.31
          },
          {
            "label": "Александровка",
            "delay": 9.87
          },
          {
            "label": "Поворот на Луговую улицу - Александровскую",
            "delay": 10.98
          },
          {
            "label": "ЖДС Надежевка",
            "delay": 13.41
          },
          {
            "label": "Центральная улица - Поворотная, д162",
            "delay": 16.67
          },
          {
            "label": "Центральная улица - Поворотная, д164",
            "delay": 18.33
          },
          {
            "label": "Центральная улица - Поворотная, д100",
            "delay": 20.01
          },
          {
            "label": "Зуевка-2",
            "delay": 21.28
          },
          {
            "label": "Зуевское Новое кладбище",
            "delay": 22.9
          },
          {
            "label": "Центральная улица - Заречная",
            "delay": 24.58
          },
          {
            "label": "Никольская церковь",
            "delay": 25.6
          },
          {
            "label": "Зуевский ДК",
            "delay": 27.15
          },
          {
            "label": "Улица Погореловка",
            "delay": 28.54
          },
          {
            "label": "Пляж",
            "delay": 30.34
          },
          {
            "label": "Урочище Дубовое",
            "delay": 32.92
          },
          {
            "label": "Малая Зуевка (Конечная)",
            "delay": 34.7
          }
        ]
      }
    },
    "gen": true
  },
  "22": {
    "fullName": "Автобус 22 (Рябиновая улица — ДСП «Адмирал»)",
    "title": "Маршрут 22",
    "timings": {
      "workday": [
        "06:30",
        "08:30",
        "10:30",
        "12:30",
        "14:30",
        "16:30",
        "18:30",
        "20:30"
      ],
      "weekend": [
        "07:00",
        "10:00",
        "13:00",
        "16:00",
        "19:00"
      ]
    },
    "vectors": {
      "forward": {
        "name": "В сторону: ДСП \"Адмирал\"",
        "points": [
          {
            "label": "Рябиновая улица",
            "delay": 0
          },
          {
            "label": "Улица Кочерыжник",
            "delay": 1.2
          },
          {
            "label": "Улица Кочерыжник, д10",
            "delay": 2.44
          },
          {
            "label": "Рябиновая улица, д1",
            "delay": 3.69
          },
          {
            "label": "Улица Кочерыжник, д1",
            "delay": 4.96
          },
          {
            "label": "Садовая улица",
            "delay": 6.27
          },
          {
            "label": "Полевая улица",
            "delay": 7.54
          },
          {
            "label": "Ручей Меловский - Горьковская",
            "delay": 8.9
          },
          {
            "label": "Улица Максима Горького, д66",
            "delay": 10.51
          },
          {
            "label": "Улица Максима Горького, д86",
            "delay": 11.69
          },
          {
            "label": "Улица Максима Горького, д106",
            "delay": 12.96
          },
          {
            "label": "Улица Максима Горького, д116",
            "delay": 14.18
          },
          {
            "label": "Поворот на улицу Максима Горького",
            "delay": 16.42
          },
          {
            "label": "Профучилище №34",
            "delay": 18.82
          },
          {
            "label": "Обоянская улица, д21",
            "delay": 20.78
          },
          {
            "label": "Река Ивица",
            "delay": 22.2
          },
          {
            "label": "Обоянская улица, д5",
            "delay": 23.58
          },
          {
            "label": "Водонапорная башня",
            "delay": 25.34
          },
          {
            "label": "Улица Вылетаевка, д17",
            "delay": 26.97
          },
          {
            "label": "ЖД Переезд - Жуковка",
            "delay": 28.61
          },
          {
            "label": "ДСП \"Адмирал\" (Конечная)",
            "delay": 30.46
          }
        ]
      },
      "backward": {
        "name": "В сторону: Рябиновая улица",
        "points": [
          {
            "label": "ДСП \"Адмирал\"",
            "delay": 0
          },
          {
            "label": "ЖД Переезд - Жуковка",
            "delay": 1.84
          },
          {
            "label": "Улица Вылетаевка, д17",
            "delay": 3.49
          },
          {
            "label": "Водонапорная башня",
            "delay": 5.11
          },
          {
            "label": "Обоянская улица, д5",
            "delay": 6.88
          },
          {
            "label": "Река Ивица",
            "delay": 8.25
          },
          {
            "label": "Обоянская улица, д21",
            "delay": 9.68
          },
          {
            "label": "Профучилище №34",
            "delay": 11.63
          },
          {
            "label": "Филатовичи",
            "delay": 14.81
          },
          {
            "label": "Улица Максима Горького, д116",
            "delay": 16.28
          },
          {
            "label": "Улица Максима Горького, д106",
            "delay": 17.5
          },
          {
            "label": "Улица Максима Горького, д86",
            "delay": 18.77
          },
          {
            "label": "Улица Максима Горького, д66",
            "delay": 19.95
          },
          {
            "label": "Улица Максима Горького",
            "delay": 21.55
          },
          {
            "label": "Полевая улица",
            "delay": 22.91
          },
          {
            "label": "Садовая улица",
            "delay": 24.18
          },
          {
            "label": "Улица Кочерыжник, д1",
            "delay": 25.49
          },
          {
            "label": "Рябиновая улица, д1",
            "delay": 26.77
          },
          {
            "label": "Улица Кочерыжник, д10",
            "delay": 28.01
          },
          {
            "label": "Улица Кочерыжник",
            "delay": 29.26
          },
          {
            "label": "Рябиновая улица (Конечная)",
            "delay": 30.46
          }
        ]
      }
    },
    "gen": true
  }
}
__END_OF_FILE__

cat > 'package.json' <<'__END_OF_FILE__'
{
  "name": "sat-schedule",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "vite",
    "build": "node scripts/extract.mjs && vite build"
  },
  "dependencies": {
    "@ui-sdk/core": "0.1.0-beta.13",
    "@ui-sdk/react": "0.1.0-beta.13",
    "react": "^19.2.8",
    "react-dom": "^19.2.8",
    "three": "^0.180.0"
  },
  "devDependencies": {
    "@tailwindcss/vite": "^4.3.3",
    "@vitejs/plugin-react": "^6.0.5",
    "tailwindcss": "^4.3.3",
    "vite": "^8.2.1"
  }
}
__END_OF_FILE__

cat > 'vite.config.js' <<'__END_OF_FILE__'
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
__END_OF_FILE__

cat > '.github/workflows/deploy.yml' <<'__END_OF_FILE__'
name: Deploy to GitHub Pages

on:
  push:
    branches: [main]
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

concurrency:
  group: pages
  cancel-in-progress: true

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5

      - run: bash scripts/fetch-glass.sh

      - uses: actions/setup-node@v5
        with:
          node-version: 24

      - run: npm install --no-audit --no-fund
      - run: npm run build

      - uses: actions/upload-pages-artifact@v4
        with:
          path: dist

  deploy:
    needs: build
    runs-on: ubuntu-latest
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    steps:
      - id: deployment
        uses: actions/deploy-pages@v4
__END_OF_FILE__

cat > 'scripts/fetch-glass.sh' <<'__END_OF_FILE__'
#!/usr/bin/env bash
# Библиотека стекла берётся без изменений, с зафиксированного коммита
set -euo pipefail
tmp=$(mktemp -d)
git init -q "$tmp"
git -C "$tmp" fetch -q --depth 1 https://github.com/bilalgursen/liquid-glass 38ed8b9b2792e80cc6878230f395318a9c1d4d61
git -C "$tmp" checkout -q FETCH_HEAD
mkdir -p src/components
rm -rf src/components/liquid-glass
cp -r "$tmp/src/components/liquid-glass" src/components/
rm -rf "$tmp"
__END_OF_FILE__

cat > 'scripts/extract.mjs' <<'__END_OF_FILE__'
// Берёт из legacy/maps.html движок карты (данные, движение, планировщик, номера PLATE_IMG) и стили.
// Правки расписаний и номеров делайте в legacy/maps.html.
import fs from 'node:fs'

function extract(html){
  const cut=(a,b)=>{const i=html.indexOf(a),j=html.indexOf(b,i+a.length);if(i<0||j<0)throw new Error('Не найден фрагмент maps.html: '+a+' … '+b);return html.slice(i,j)};
  const top=cut('const DATA=','function main(){');
  const view=cut('mapboxgl.accessToken=MBT;','function render(anim){')
    .replace("td.textContent=p?'2D':'3D';","ui.setDim(p);")
    .replace("td.setAttribute('aria-label',p?'Плоская карта (2D)':'Объёмная карта (3D)')","");
  const sheet=cut('/* Выдвижное окно','/* ===== Окно планировщика ===== */');
  const planner=cut('const PL={',"$('rbtn').onclick=");
  const cap=cut('function capHTML(p){','/* ===== Стеклянные');
  const calc=cut('function setFromMap(i,c){','function showOpts(){').replace("const e=$('pc'+i);if(e)e.innerHTML=capHTML(q)","ui.emit()");
  const buses=cut('/* Автобусы: позиция','gate(()=>{').replace(/\}\s*$/,'');
  const body=[view,sheet,planner,cap,calc,buses].join('\n').replaceAll("$('hint')","$('hint-text')");
  const engine=top+`
export function main(ui){
function render(anim){ui.emit();if(anim!==undefined)$('sheet').classList.toggle('fx',!!anim)}
function renderPlan(anim){render(anim)}
function showOpts(){ui.emit()}
${body}
setInterval(()=>{if(kind==='p'&&PL.pick===null&&PL.pts.every(p=>p.c)&&!PL.time&&!document.activeElement.matches('input,select'))runPlan()},60000);
return {PL,clear,showRoute,openPlanner,renderPlan,setSheet,drawPins,go,selectOpt,optHTML,capHTML,times,nextT,tAt,state:()=>({kind,selS,sel})}
}
export {RT,ST,DB,NODES,chip,hm,travel}
`;
  const styles=html.match(/<style>([\s\S]*?)<\/style>/);
  if(!styles)throw new Error('Не найдены стили maps.html');
  return {engine,css:styles[1]};
}

const { engine, css } = extract(fs.readFileSync('legacy/maps.html', 'utf8').replace(/\r\n/g, '\n'))
fs.mkdirSync('src/generated', { recursive: true })
fs.writeFileSync('src/generated/engine.js', engine)
fs.writeFileSync('src/generated/maps.css', css)
__END_OF_FILE__

cat > 'maps-app.html' <<'__END_OF_FILE__'
<!DOCTYPE html>
<html lang="ru">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
  <meta name="theme-color" content="#e9edf0">
  <title>Солнцевский транспорт — живая карта</title>
  <link href="https://api.mapbox.com/mapbox-gl-js/v3.25.0/mapbox-gl.css" rel="stylesheet">
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Golos+Text:wght@400;500;600;700;800&display=swap" rel="stylesheet">
</head>
<body>
  <div id="root"></div>
  <script src="https://api.mapbox.com/mapbox-gl-js/v3.25.0/mapbox-gl.js"></script>
  <script type="module" src="/Maps.jsx"></script>
</body>
</html>
__END_OF_FILE__

cat > 'maps-ui.css' <<'__END_OF_FILE__'
/* Поправки для стеклянных компонентов поверх старых стилей карты */
.lg #zoom { overflow: visible; gap: 8px; }
.lg #zoom button + button { border-top: 0; }
#sheet .hd h3 { font-weight: 700; }
__END_OF_FILE__

cat > 'Maps.jsx' <<'__END_OF_FILE__'
import { useEffect, useReducer, useRef, useState } from 'react'
import { createRoot } from 'react-dom/client'
import { flushSync } from 'react-dom'
import { GlassButton, GlassCard } from '@/components/liquid-glass'
import { GlassSelect } from '@/components/liquid-glass/glass-select'
import './app.css'
import './src/generated/maps.css'
import './maps-ui.css'
import { main, RT, ST, DB, NODES, chip, hm, travel } from './src/generated/engine.js'

// Тумблер «Жидкое стекло» находится в настройках главной страницы
const GLASS = (() => { try { return localStorage.getItem('lg') !== 'off' } catch { return true } })()

const LOADER = { __html: '<div id="loader" role="status" aria-live="polite"><div class="bus-ld"></div><div><b id="ldt">Загружаем карту…</b><div class="mu" id="lds">Солнцевский транспорт</div></div><div class="bar"><i></i></div><button id="ldr" type="button">Повторить</button></div>' }

const Html = ({ html, ...rest }) => <span {...rest} dangerouslySetInnerHTML={{ __html: html }} />

function Btn({ children, className = '', plain = '', ...rest }) {
  if (GLASS) return <GlassButton className={'h-auto! whitespace-normal ' + className} {...rest}>{children}</GlassButton>
  return <button type="button" className={plain} {...rest}>{children}</button>
}

function Panel({ children, className = '', ...rest }) {
  if (GLASS) return <GlassCard className={className} {...rest}>{children}</GlassCard>
  return <div className="glass" {...rest}>{children}</div>
}

const Close = ({ onClick }) => <Btn size="sm" plain="x" aria-label="Закрыть" onClick={onClick}>×</Btn>
const Row = ({ children, onClick }) => <Btn className="w-full justify-start py-2 text-left" plain="row" onClick={onClick}><span className="block w-full">{children}</span></Btn>
const Grab = () => <div className="grab"><i /></div>

function StopSheet({ api, index }) {
  const stop = ST[index]
  return (
    <>
      <Grab />
      <div className="top">
        <div className="hd">
          <div><h3>{stop.n || 'Остановка'}</h3>{stop.d && <div className="mu">{stop.d}</div>}</div>
          <Close onClick={api.clear} />
        </div>
      </div>
      <div className="bd">
        {stop.s.map(([k, f, vs]) => {
          if (!DB[k]) return <Row key={k} onClick={() => api.showRoute(k, Object.keys(RT[k].v)[0])}><Html html={chip(k)} /><span className="mu">расписание не опубликовано</span></Row>
          return vs.map((vid) => {
            const v = RT[k].v[vid]
            return (
              <Row key={k + vid} onClick={() => api.showRoute(k, vid)}>
                <Html html={chip(k)} /><b>{DB[k].vectors[vid].name}</b>
                <Html className="tm block" html={api.times(k, api.tAt(v, travel(v, f) * v.L) / 60, 3)} />
              </Row>
            )
          })
        })}
      </div>
    </>
  )
}

function RouteSheet({ api, k, vid }) {
  const route = RT[k], data = DB[k], v = data && route.v[vid]
  const other = data && Object.keys(route.v).find((x) => x !== vid)
  return (
    <>
      <Grab />
      <div className="top">
        <div className="hd">
          <div>
            <h3><Html html={chip(k)} />{data ? data.title.replace('Маршрут ', '') : 'Маршрут ' + k}</h3>
            <div className="mu">{data ? data.fullName.replace(/^Автобус \S+ /, '') : 'Расписание для этого маршрута не опубликовано'}</div>
          </div>
          <Close onClick={api.clear} />
        </div>
        {data ? (
          <>
            <div style={{ marginTop: 8 }}><b>{data.vectors[vid].name}</b> <span className="mu">· в пути ≈ {Math.round(v.D / 60)} мин</span></div>
            <div className="tm">Отправление: <Html html={api.times(k, 0, 3)} /></div>
            {other && <Btn size="sm" plain="sw" onClick={() => api.showRoute(k, other)}>⇄ Обратное направление</Btn>}
          </>
        ) : <div className="mu" style={{ marginTop: 8 }}>Линия показана на карте, автобусы по ней не ходят.</div>}
      </div>
      <div className="bd">
        {data && (
          <>
            <table><tbody>
              {v.pt.map((p, i) => {
                const next = api.nextT(k, p.t / 60, 1)[0]
                return <tr key={i}><td>{p.label}</td><td>{next !== undefined ? hm(next) : '—'}</td></tr>
              })}
            </tbody></table>
            {data.gen && <div className="mu" style={{ marginTop: 6 }}>Расписание этого маршрута составлено автоматически.</div>}
          </>
        )}
      </div>
    </>
  )
}

const stopOptions = () => Object.keys(RT).filter((k) => DB[k]).flatMap((k) =>
  Object.keys(RT[k].v).flatMap((vid) => {
    const v = RT[k].v[vid]
    const group = k + ' · ' + (vid === 'circular' ? 'кольцевой' : 'в сторону ' + DB[k].vectors[vid].name.replace('В сторону: ', ''))
    return v.pt.map((p, i) => ({ value: String(v.n0 + i), label: p.label, group }))
  }))

function PointPicker({ point, title, placeholder, onChange }) {
  const [all] = useState(stopOptions)
  const onMap = point.c && point.node === undefined
  const options = onMap ? [{ value: 'map', label: 'Точка на карте', group: 'Карта' }, ...all] : all
  const value = point.node !== undefined ? String(point.node) : onMap ? 'map' : null
  if (GLASS) return <GlassSelect className="w-full" label={title} placeholder={placeholder} options={options} value={value} onValueChange={onChange} />
  const groups = [...new Set(options.map((o) => o.group))]
  return (
    <select aria-label={title} value={value ?? ''} onChange={(e) => onChange(e.target.value)}>
      <option value="">{placeholder}</option>
      {groups.map((g) => (
        <optgroup key={g} label={g}>{options.filter((o) => o.group === g).map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}</optgroup>
      ))}
    </select>
  )
}

function Planner({ api }) {
  const PL = api.PL, n = PL.pts.length
  const ready = PL.pts.every((p) => p.c)
  const name = (i) => (i === 0 ? 'А' : i === n - 1 ? 'Б' : String(i))
  const placeholder = (i) => (i === 0 ? 'Откуда: выберите остановку' : i === n - 1 ? 'Куда: выберите остановку' : 'Точка по пути')

  const setPoint = (i, value) => {
    if (value === 'map') return
    if (!value) PL.pts[i] = {}
    else {
      const node = NODES[Number(value)]
      PL.pts[i] = { c: node.p, label: node.label, node: Number(value) }
    }
    api.renderPlan(); api.drawPins(); api.go()
  }
  const pick = (i) => {
    PL.pick = PL.pick === i ? null : i
    api.renderPlan()
    if (PL.pick !== null) api.setSheet('peek', true)
  }
  const remove = (i) => { PL.pts.splice(i, 1); api.renderPlan(); api.drawPins(); api.go() }
  const add = () => { PL.pts.splice(n - 1, 0, {}); api.renderPlan() }

  let note = null
  if (PL.pick !== null) note = 'Нажмите на карту, чтобы поставить точку.'
  else if (!ready) note = 'Выберите, откуда и куда: остановку из списка или нажмите «На карте» и поставьте точку. Можно добавить точки по пути.'
  else if (!PL.opts.length) note = 'Подходящих рейсов не нашёл: точки дальше 1,5 км от остановок или рейсов по расписанию нет.'

  return (
    <>
      <Grab />
      <div className="top">
        <div className="hd"><h3>Маршрут</h3><Close onClick={api.clear} /></div>
        {PL.pts.map((p, i) => (
          <div className="pr" key={i}>
            <span className="pn">{name(i)}</span>
            <div className="ps">
              <PointPicker point={p} title={'Точка ' + name(i)} placeholder={placeholder(i)} onChange={(value) => setPoint(i, value)} />
              <div className="pc" dangerouslySetInnerHTML={{ __html: api.capHTML(p) }} />
            </div>
            <Btn size="sm" plain={PL.pick === i ? 'pk on' : 'pk'} onClick={() => pick(i)}>{PL.pick === i ? 'Нажмите на карту' : 'На карте'}</Btn>
            {n > 2 && i > 0 && i < n - 1 && <Btn size="sm" plain="pd" aria-label="Убрать" onClick={() => remove(i)}>×</Btn>}
          </div>
        ))}
        <div className="pr2">
          {n < 4 ? <Btn size="sm" plain="sw" onClick={add}>+ Точка по пути</Btn> : <span />}
          <label className="mu">Выезд в <input type="time" value={PL.time} onChange={(e) => { PL.time = e.target.value; api.renderPlan(); api.go() }} /></label>
        </div>
      </div>
      <div className="bd">
        {note ? <div className="mu" style={{ padding: '10px 0' }}>{note}</div> : (
          <>
            {PL.opts.map((o, i) => (
              <Btn key={i} className="my-2 w-full justify-start py-2 text-left" plain={i === PL.sel ? 'oc on' : 'oc'}
                onClick={() => { if (i !== PL.sel) api.selectOpt(i, true) }}>
                <div className="w-full" dangerouslySetInnerHTML={{ __html: api.optHTML(o, i).replace(/^<button[^>]*>|<\/button>$/g, '') }} />
              </Btn>
            ))}
            <div className="mu">{PL.rfail ? 'Не удалось получить пешие маршруты — пешие участки показаны по прямой.' : 'Автобусы — по расписанию сайта. Пешие участки отмечены «≈», пока не уточнены.'}</div>
          </>
        )}
      </div>
    </>
  )
}

function App() {
  const api = useRef(null)
  const [, refresh] = useReducer((x) => x + 1, 0)
  const [dim, setDim] = useState(false)

  useEffect(() => {
    if (api.current) return
    try {
      api.current = main({ emit: () => flushSync(refresh), setDim })
      refresh()
    } catch (e) {
      console.error(e)
      document.getElementById('loader')?.classList.add('err')
      document.getElementById('ldt').textContent = 'Не удалось запустить карту'
      document.getElementById('lds').textContent = 'Нужен браузер с поддержкой WebGL и доступ к api.mapbox.com.'
    }
  }, [])

  const map = api.current
  const { kind, selS, sel } = map ? map.state() : {}

  return (
    <div className={GLASS ? 'lg' : ''}>
      <div dangerouslySetInnerHTML={LOADER} />
      <div id="map" />
      <Panel id="hint"><div id="hint-text" /></Panel>
      <div id="zoom" className={GLASS ? '' : 'glass'}>
        <Btn id="zi" aria-label="Приблизить">+</Btn>
        <Btn id="zo" aria-label="Отдалить">−</Btn>
        <Btn id="td" aria-label={dim ? 'Плоская карта (2D)' : 'Объёмная карта (3D)'}>{dim ? '2D' : '3D'}</Btn>
      </div>
      <Btn id="rbtn" plain="glass" aria-label="Построить маршрут"
        onClick={() => (map.state().kind === 'p' ? map.clear() : map.openPlanner())}>
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="6" cy="19" r="2.2" /><circle cx="18" cy="5" r="2.2" /><path d="M8.2 19H16a3.5 3.5 0 0 0 0-7H8a3.5 3.5 0 0 1 0-7h7.8" /></svg>
      </Btn>
      <Panel id="sheet">
        {kind === 'p' ? <Planner api={map} />
          : selS !== null && selS !== undefined ? <StopSheet api={map} index={selS} />
          : sel ? <RouteSheet api={map} k={sel.k} vid={sel.vid} />
          : null}
      </Panel>
    </div>
  )
}

createRoot(document.getElementById('root')).render(<App />)
__END_OF_FILE__

branch=$(git branch --show-current 2>/dev/null || true)
if [ -n "$branch" ]; then
  sed -i "s/branches: \[main\]/branches: [$branch]/" .github/workflows/deploy.yml
fi

for line in node_modules/ dist/ src/generated/ src/components/liquid-glass/; do
  grep -qxF "$line" .gitignore 2>/dev/null || printf '\n%s\n' "$line" >> .gitignore
done

echo "Файлы распакованы. Пробная сборка..."
bash scripts/fetch-glass.sh
npm install --no-audit --no-fund
npm run build
echo "Сборка прошла. Можно делать commit и push."
