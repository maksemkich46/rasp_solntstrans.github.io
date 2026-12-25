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
  let engine=top+`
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
  // Карта должна отдавать свой кадр, иначе стеклу нечего преломлять
  const mapStart='new mapboxgl.Map({';
  if(!engine.includes(mapStart)) throw new Error('Не найдено создание карты');
  // Старое оформление кнопок не должно перекрашивать кнопки библиотеки
  const glassCss=styles[1]
    .replace(/#zoom button(?![\w-])/g,'#zoom button:not([data-glass-host])')
    .replace(/#loader button(?![\w-])/g,'#loader button:not([data-glass-host])')
    .replace(/#rbtn:active\{[^}]*\}/g,'');
  // STYLE_FALLBACK: запасной стиль, если свой удалён или недоступен
  const onError="map.on('error',e=>{if(!ready&&!loadFail){";
  if(!engine.includes(onError)) throw new Error('Не найден обработчик ошибок карты');
  engine=engine.replace(onError,()=>"let fellBack=false;\nmap.on('error',e=>{if(!ready&&!fellBack&&e&&e.error&&e.error.status===404&&String(e.error.url).includes('/styles/v1/burmalda/')){fellBack=true;console.warn('Свой стиль карты не найден, включён стандартный');map.setStyle('mapbox://styles/mapbox/standard');return}\nif(!ready&&!loadFail){");
  return {engine:engine.replace(mapStart,mapStart+'preserveDrawingBuffer:true,'),css:glassCss};
}

const { engine, css } = extract(fs.readFileSync('legacy/maps.html', 'utf8').replace(/\r\n/g, '\n'))
fs.mkdirSync('src/generated', { recursive: true })
fs.writeFileSync('src/generated/engine.js', engine)
fs.writeFileSync('src/generated/maps.css', css)
