import { createRoot } from 'react-dom/client'
import { MapShell } from './MapShell'
import './maps.css'

let glass = true
try { glass = localStorage.getItem('lg') !== 'off' } catch {}
document.documentElement.classList.toggle('lg', glass)
if (!glass) document.getElementById('lgStyle')?.remove()

createRoot(document.getElementById('root')!).render(<MapShell glass={glass} />)
