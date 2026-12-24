import { useEffect, useState, type ReactNode } from 'react'
import data from './data/routes.json'
import { Board } from './Board'
import { Fare, Schemes } from './Info'
import { Btn, Glass, Modal } from './ui'
import { GlassCard } from '@/components/liquid-glass/glass-card'
import { GlassSelect } from '@/components/liquid-glass/glass-select'
import { Switch } from '@/components/liquid-glass/controls/Switch'

export type Route = { fullName: string; title: string; gen?: boolean; timings: { workday?: string[]; weekend?: string[] }; vectors: Record<string, { name: string; points: { label: string; delay: number }[] }> }
const db = data as unknown as Record<string, Route>
const order = ['2М', 'К', '3п', '7', '11М', '13Э', '51Э', '78', '19М', '22']
const saved = () => { try { return localStorage.getItem('lg') !== 'off' } catch { return true } }

export function App() {
  const [glass, setGlass] = useState(saved)
  const [modal, setModal] = useState<'settings' | 'fare' | 'scheme' | null>(null)
  const [id, setId] = useState<string | null>(null)
  const [vec, setVec] = useState<string | null>(null)
  const [stop, setStop] = useState<number | null>(null)
  const [day, setDay] = useState<'workday' | 'weekend'>('workday')
  useEffect(() => {
    document.documentElement.classList.toggle('lg', glass)
    try { localStorage.setItem('lg', glass ? 'on' : 'off') } catch {}
  }, [glass])
  const route = id ? db[id] : null
  const reset = () => { setId(null); setVec(null); setStop(null) }
  const close = () => setModal(null)
  const menu = (m: typeof modal, icon: string, text: string) =>
    <Btn className="fare-toggle-btn" onClick={() => setModal(m)}><span className="btn-label"><img className="ico ico-btn" src={`/${icon}`} alt="" />{text}</span><span className="text-[#FFA000]">➔</span></Btn>
  const head = (text: string, back?: string) => <div className="mb-2 flex items-center justify-between"><label className="mb-0!">{text}</label>{back && <button type="button" className="reset-link" onClick={reset}>{back}</button>}</div>
  const options = route && vec ? route.vectors[vec].points.map((p, i) => ({ value: String(i), label: p.label + (p.delay === 0 ? ' (Начальная)' : ` (+${Math.round(p.delay)} мин)`) })) : []
  const board: ReactNode = route && id && vec && stop !== null
    ? <Board id={id} route={route} vec={vec} stop={stop} day={day} />
    : <div className="placeholder-text">Выберите параметры выше для вывода актуального расписания.</div>

  return (
    <Glass value={glass}>
      <div className="container">
        <header><h1>Солнцевский транспорт</h1></header>
        <div className="widget-content">
          <div className="mb-2.5">{menu('settings', 'setting.png', 'Настройки')}</div>
          <div className="fare-container">{menu('fare', 'free-icon-ticket-validator-2054271.png', 'Стоимость проезда')}{menu('scheme', 'free-icon-road-map-3162947.png', 'Схемы транспорта')}</div>

          {!route && <div className="field-group">{head('Выберите маршрут')}<div className="buttons-grid">
            {order.filter(k => db[k]).map(k => <Btn key={k} className="selection-btn" onClick={() => setId(k)}>{db[k].fullName}</Btn>)}
          </div></div>}

          {route && !vec && <div className="field-group">{head('Выберите направление', '↩ Сбросить')}<div className="buttons-grid">
            {Object.entries(route.vectors).map(([k, v]) => <Btn key={k} className="selection-btn" onClick={() => setVec(k)}>{v.name}</Btn>)}
          </div></div>}

          {vec && <div className="field-group">{head('Выберите остановку', '↩ Сбросить поиск')}
            {glass
              ? <GlassSelect label="" placeholder="-- Выберите остановку --" options={options} value={stop === null ? null : String(stop)} onValueChange={v => setStop(v === null ? null : Number(v))} className="w-full" />
              : <select aria-label="Остановка" className="custom-dropdown-trigger w-full" value={stop ?? ''} onChange={e => setStop(Number(e.target.value))}>
                  <option value="" disabled>-- Выберите остановку --</option>
                  {options.map(o => <option key={o.value} value={o.value}>{o.label}</option>)}
                </select>}
          </div>}

          {stop !== null && <div className="field-group">{head('Режим движения транспорта')}<div className="day-selector">
            {(['workday', 'weekend'] as const).map(d => <div key={d} className="flex-1"><Btn className={`day-option ${day === d ? 'active' : ''}`} onClick={() => setDay(d)}>{day === d ? '✓ ' : ''}{d === 'workday' ? 'Будни' : 'Выходные'}</Btn></div>)}
          </div></div>}

          {glass ? <GlassCard className="p-5">{board}</GlassCard> : <div className={`output-board ${stop !== null ? 'populated' : ''}`}>{board}</div>}
        </div>
        <div className="disclaimer-box"><strong>Внимание!</strong> Сервис, маршруты и расписание являются полностью вымышленными. Проект создан в демонстрационных целях на основе топонимики посёлка Солнцево.</div>
        <footer>Унифициционный цифровой сервис • Администрация городского округа Солнцево</footer>
      </div>

      <Modal open={modal === 'fare'} close={close} title="Стоимость проезда" label="Понятно"><Fare /></Modal>
      <Modal open={modal === 'scheme'} close={close} title="Выберите тип схемы" label="Закрыть"><Schemes /></Modal>
      {/* вне Modal: при переключении стекла окно не пересоздаётся на лету */}
      {modal === 'settings' && <div className="modal-overlay active" onClick={close}><div className="modal-card" onClick={e => e.stopPropagation()}>
        <div className="modal-title">Настройки</div>
        <div className="mb-4 text-left"><Switch key={String(glass)} checked={glass} onChange={setGlass} label="Жидкое стекло" description="Выключите, если сайт тормозит." /></div>
        <button type="button" className="modal-close-btn" onClick={close}>Закрыть</button>
      </div></div>}
    </Glass>
  )
}
