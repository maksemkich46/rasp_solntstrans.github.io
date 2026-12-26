export const Fare = () => <>
<div className="modal-fare-grid">
      <div className="modal-fare-item">
        <div className="modal-fare-label">Картой / СБП</div>
        <div className="modal-fare-price">32 ₽</div>
      </div>
      <div className="modal-fare-item">
        <div className="modal-fare-label">Наличными</div>
        <div className="modal-fare-price">39 ₽</div>
      </div>
    </div>
    <div className="modal-disclaimer">Льготы действуют на всех маршрутах городского округа.</div>
    
    <div className="concept-fine-box">
      <div className="concept-fine-title">ШТРАФ ЗА БЕЗБИЛЕТНЫЙ ПРОЕЗД:</div>
      <div className="concept-fine-amount">1500 ₽</div>
      <div className="concept-fine-subtitle">Штраф уже за повторное нарушение: 3000 ₽</div>
    </div>

    </>

export const Schemes = () => <>
<div className="modal-scheme-list">
      <a href="maps.html" className="scheme-option-card" style={{ backgroundImage: "url('/MapboxScheme.jpg'), linear-gradient(135deg, #1E293B, #0F172A)" }}>
        <span className="scheme-option-title">Интерактивная схема с расписанием</span>
      </a>

      <a href="https://yandex.ru/maps/?um=constructor%3Aadde7256b0867267b61a6d15bfdd2ef8c316e64ab25f849999afc411588e47d2&source=constructorLink" target="_blank" rel="noopener" className="scheme-option-card" style={{ backgroundImage: "url('/yandex_scheme.jpg'), linear-gradient(135deg, #FFB300, #FF6D00)" }}>
        <span className="scheme-option-title">Электронная схема</span>
      </a>
    </div>

    </>
