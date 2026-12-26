import { useEffect, useReducer, useRef, useState } from 'react'
import { createRoot } from 'react-dom/client'
import { flushSync } from 'react-dom'
import { GlassButton, GlassCard } from '@/components/liquid-glass'
import { GlassSelect } from '@/components/liquid-glass/glass-select'
import { GlassInput } from '@/components/liquid-glass/glass-input'
import './maps-tw.css'
import { GlassSurfaceProvider } from '@/components/liquid-glass/glass-surface'
import './src/generated/maps.css'
import './maps-ui.css'
import { main, RT, ST, DB, NODES, chip, hm, travel } from './src/generated/engine.js'

// Тумблер «Жидкое стекло» находится в настройках главной страницы
const GLASS = (() => { try { return localStorage.getItem('lg') !== 'off' } catch { return true } })()

function Loader() {
  return (
    <div>
      <div id="loader" role="status" aria-live="polite">
        <Panel className="flex flex-col items-center gap-4 p-6">
          <div className="bus-ld" />
          <div><b id="ldt">Загружаем карту…</b><div className="mu" id="lds">Солнцевский транспорт</div></div>
          <div className="bar"><i /></div>
          <Btn id="ldr">Повторить</Btn>
        </Panel>
      </div>
    </div>
  )
}

const Html = ({ html, ...rest }) => <span {...rest} dangerouslySetInnerHTML={{ __html: html }} />

function Btn({ children, className = '', plain = '', ...rest }) {
  if (GLASS) return <GlassButton className={(className.includes('size-9!') ? '' : 'h-auto! whitespace-normal ') + className} {...rest}>{children}</GlassButton>
  return <button type="button" className={plain} {...rest}>{children}</button>
}

function Panel({ children, className = '', ...rest }) {
  if (GLASS) return <GlassCard live tint={0.12} blur={1.5} className={className} {...rest}>{children}</GlassCard>
  return <div className={'glass ' + className} {...rest}>{children}</div>
}

const ZOOM = GLASS ? 'size-[46px]! p-0! text-lg' : ''
function Round({ children, ...rest }) {
  const button = <button type="button" className="grid size-full cursor-pointer place-items-center rounded-full font-bold" {...rest}>{children}</button>
  if (!GLASS) return button
  return <GlassCard live tint={0.12} blur={1.5} className="size-12 shrink-0 rounded-full">{button}</GlassCard>
}

const Close = ({ onClick }) => <Btn size="sm" className={GLASS ? "size-9! min-w-0! shrink-0 p-0!" : ""} plain="x" aria-label="Закрыть" onClick={onClick}>×</Btn>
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

function TimeField({ value, onChange }) {
  if (GLASS) return <GlassInput type="time" size="sm" className="w-32" clearable={false} aria-label="Время выезда" value={value} onValueChange={onChange} />
  return <input type="time" value={value} onChange={(e) => onChange(e.target.value)} />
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
          <label className="mu flex items-center gap-2">Выезд в <TimeField value={PL.time} onChange={(value) => { PL.time = value; api.renderPlan(); api.go() }} /></label>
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
      <Loader />
      <div id="map" />
      <Panel id="hint"><div id="hint-text" /></Panel>
      <div id="zoom" className={GLASS ? '' : 'glass'}>
        <Round id="zi" aria-label="Приблизить">+</Round>
        <Round id="zo" aria-label="Отдалить">−</Round>
        <Round id="td" aria-label={dim ? 'Плоская карта (2D)' : 'Объёмная карта (3D)'}>{dim ? '2D' : '3D'}</Round>
        <Round id="rbtn" aria-label="Построить маршрут" onClick={() => (map.state().kind === 'p' ? map.clear() : map.openPlanner())}>
          <svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><circle cx="6" cy="19" r="2.2" /><circle cx="18" cy="5" r="2.2" /><path d="M8.2 19H16a3.5 3.5 0 0 0 0-7H8a3.5 3.5 0 0 1 0-7h7.8" /></svg>
        </Round>
      </div>
      <Panel id="sheet">
        {kind === 'p' ? <Planner api={map} />
          : selS !== null && selS !== undefined ? <StopSheet api={map} index={selS} />
          : sel ? <RouteSheet api={map} k={sel.k} vid={sel.vid} />
          : null}
      </Panel>
    </div>
  )
}

createRoot(document.getElementById('root')).render(<GlassSurfaceProvider surface="liquid"><App /></GlassSurfaceProvider>)
