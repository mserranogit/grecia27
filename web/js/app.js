/**
 * APLICACIÓN WEB INTERACTIVA - ITINERARIO ISLAS GRIEGAS 2027
 * Controlador de navegación, renderizado dinámico y mapas interactivos
 */

// Estado global de la aplicación
const AppState = {
  currentView: 'daily',     // 'daily', 'islands', 'flights', 'ferries', 'hotels', 'cars', 'monuments', 'budget'
  currentDay: 1,            // 1 a 21
  currentIslandId: 'mykonos',
  monumentFilterIsland: 'all',
  monumentSearchText: '',
  tableViewMode: null,      // 'cards' o 'table'
  activeMap: null           // Instancia Leaflet activa para evitar memory leaks
};

// Inicialización de la aplicación (espera carga modular de datos si procede)
async function startApp() {
  if (typeof loadGreciaData === 'function') {
    await loadGreciaData();
  }
  initNavigation();
  renderView('daily');
}

document.addEventListener('DOMContentLoaded', () => {
  startApp();
  let resizeTimer;
  window.addEventListener('resize', () => {
    clearTimeout(resizeTimer);
    resizeTimer = setTimeout(() => {
      if (AppState.activeMap) AppState.activeMap.invalidateSize();
    }, 200);
  });
});

/**
 * Control y eventos de la barra lateral y navegación
 */
function initNavigation() {
  const sidebar = document.getElementById('sidebar');
  const appContainer = document.querySelector('.app-container');
  const btnSidebarToggle = document.getElementById('btn-sidebar-toggle');
  const btnMobileMenu = document.getElementById('btn-mobile-menu');
  const mobileOverlay = document.getElementById('mobile-overlay');
  const daysSubmenuToggle = document.getElementById('days-submenu-toggle');
  const daysSubmenu = document.getElementById('days-submenu');

  // Toggle colapso escritorio
  if (btnSidebarToggle) {
    btnSidebarToggle.addEventListener('click', () => {
      appContainer.classList.toggle('sidebar-collapsed');
      setTimeout(() => {
        if (AppState.activeMap) AppState.activeMap.invalidateSize();
      }, 350);
    });
  }

  // Toggle menú móvil
  if (btnMobileMenu) {
    btnMobileMenu.addEventListener('click', () => {
      sidebar.classList.add('mobile-open');
      mobileOverlay.classList.add('active');
    });
  }

  if (mobileOverlay) {
    mobileOverlay.addEventListener('click', () => {
      sidebar.classList.remove('mobile-open');
      mobileOverlay.classList.remove('active');
    });
  }

  // Acordeón del programa diario
  if (daysSubmenuToggle && daysSubmenu) {
    // Generar enlaces del día 1 al 22 en el submenú
    daysSubmenu.innerHTML = ITINERARY_DATA.days.map(d => `
      <li class="nav-item">
        <a class="nav-link sub-day-link" data-day="${d.day}">
          <span>Día ${d.day}</span>
          <span style="font-size:0.75rem;opacity:0.7;">${d.island}</span>
        </a>
      </li>
    `).join('');

    daysSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      daysSubmenu.classList.toggle('open');
    });

    // Clic en enlace de día individual del submenú
    daysSubmenu.querySelectorAll('.sub-day-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const dayNum = parseInt(link.dataset.day, 10);
        AppState.currentDay = dayNum;
        setActiveNavLink('nav-daily');
        renderView('daily');
        closeMobileSidebar();
      });
    });
  }

  // Acordeón del programa por isla
  const islandsSubmenuToggle = document.getElementById('islands-submenu-toggle');
  const islandsSubmenu = document.getElementById('islands-submenu');
  if (islandsSubmenuToggle && islandsSubmenu) {
    // Generar enlaces de las 8 islas en el submenú
    islandsSubmenu.innerHTML = ITINERARY_DATA.islands.map(isl => `
      <li class="nav-item">
        <a class="nav-link sub-island-link" data-island="${isl.id}">
          <span>${isl.name}</span>
          <span style="font-size:0.75rem;opacity:0.7;">${isl.daysCount.split(' ')[0]} ${isl.daysCount.split(' ')[1] || ''}</span>
        </a>
      </li>
    `).join('');

    islandsSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      islandsSubmenu.classList.toggle('open');
    });

    // Clic en enlace de isla individual del submenú
    islandsSubmenu.querySelectorAll('.sub-island-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const islandId = link.dataset.island;
        AppState.currentIslandId = islandId;
        setActiveNavLink('nav-islands');
        renderView('islands');
        closeMobileSidebar();
      });
    });
  }

  // 1. Acordeón de Alojamientos (Booking.com)
  const hotelsSubmenuToggle = document.getElementById('hotels-submenu-toggle');
  const hotelsSubmenu = document.getElementById('hotels-submenu');
  if (hotelsSubmenuToggle && hotelsSubmenu) {
    hotelsSubmenu.innerHTML = ITINERARY_DATA.accommodations.map(acc => `
      <li class="nav-item">
        <a class="nav-link sub-hotel-link" data-hotel="${acc.id}">
          <span>🏨 ${acc.island}</span>
          <span style="font-size:0.72rem;opacity:0.75;">${acc.name.split(' ')[0]}</span>
        </a>
      </li>
    `).join('');

    hotelsSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      hotelsSubmenu.classList.toggle('open');
    });

    hotelsSubmenu.querySelectorAll('.sub-hotel-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const hotelId = link.dataset.hotel;
        setActiveNavLink('nav-hotels');
        renderView('hotels');
        scrollToTarget(`hotel-card-${hotelId}`);
        closeMobileSidebar();
      });
    });
  }

  // 2. Acordeón de Vuelos
  const flightsSubmenuToggle = document.getElementById('flights-submenu-toggle');
  const flightsSubmenu = document.getElementById('flights-submenu');
  if (flightsSubmenuToggle && flightsSubmenu) {
    flightsSubmenu.innerHTML = ITINERARY_DATA.flights.map(fl => `
      <li class="nav-item">
        <a class="nav-link sub-flight-link" data-flight="${fl.id}">
          <span>✈️ ${fl.airports.origin.code} ➔ ${fl.airports.dest.code}</span>
          <span style="font-size:0.72rem;opacity:0.75;">${fl.day.split(' ')[0]} ${fl.day.split(' ')[1]}</span>
        </a>
      </li>
    `).join('');

    flightsSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      flightsSubmenu.classList.toggle('open');
    });

    flightsSubmenu.querySelectorAll('.sub-flight-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const flightId = link.dataset.flight;
        setActiveNavLink('nav-flights');
        renderView('flights');
        scrollToTarget(`flight-row-${flightId}`);
        closeMobileSidebar();
      });
    });
  }

  // 3. Acordeón de Ferris
  const ferriesSubmenuToggle = document.getElementById('ferries-submenu-toggle');
  const ferriesSubmenu = document.getElementById('ferries-submenu');
  if (ferriesSubmenuToggle && ferriesSubmenu) {
    ferriesSubmenu.innerHTML = ITINERARY_DATA.ferries.map(fer => `
      <li class="nav-item">
        <a class="nav-link sub-ferry-link" data-ferry="${fer.id}">
          <span>⛴️ ${fer.route.split('(')[0].trim()}</span>
          <span style="font-size:0.72rem;opacity:0.75;">${fer.day.split(' ')[0]} ${fer.day.split(' ')[1]}</span>
        </a>
      </li>
    `).join('');

    ferriesSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      ferriesSubmenu.classList.toggle('open');
    });

    ferriesSubmenu.querySelectorAll('.sub-ferry-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const ferryId = link.dataset.ferry;
        setActiveNavLink('nav-ferries');
        renderView('ferries');
        scrollToTarget(`ferry-row-${ferryId}`);
        closeMobileSidebar();
      });
    });
  }

  // 4. Acordeón de Coches de Alquiler
  const carsSubmenuToggle = document.getElementById('cars-submenu-toggle');
  const carsSubmenu = document.getElementById('cars-submenu');
  if (carsSubmenuToggle && carsSubmenu) {
    carsSubmenu.innerHTML = ITINERARY_DATA.carRentals.rentals.map((r, idx) => `
      <li class="nav-item">
        <a class="nav-link sub-car-link" data-car-idx="${idx}">
          <span>🚗 ${r.island}</span>
          <span style="font-size:0.72rem;opacity:0.75;">${r.days}d • ${r.cost.split(' ')[0]}</span>
        </a>
      </li>
    `).join('');

    carsSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      carsSubmenu.classList.toggle('open');
    });

    carsSubmenu.querySelectorAll('.sub-car-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const carIdx = link.dataset.carIdx;
        setActiveNavLink('nav-cars');
        renderView('cars');
        scrollToTarget(`car-row-${carIdx}`);
        closeMobileSidebar();
      });
    });
  }

  // 5. Acordeón de Monumentos (Selector y Filtro por Isla)
  const monumentsSubmenuToggle = document.getElementById('monuments-submenu-toggle');
  const monumentsSubmenu = document.getElementById('monuments-submenu');
  if (monumentsSubmenuToggle && monumentsSubmenu) {
    const totalSites = ITINERARY_DATA.monumentsByIsland.reduce((sum, m) => sum + m.sites.length, 0);
    const monumentIslands = [
      { name: "Todas las islas", filter: "all", count: `${totalSites} sitios` },
      ...ITINERARY_DATA.monumentsByIsland.map(m => ({
        name: m.island,
        filter: m.island,
        count: `${m.sites.length} sitios`
      }))
    ];

    monumentsSubmenu.innerHTML = monumentIslands.map(item => `
      <li class="nav-item">
        <a class="nav-link sub-monument-link" data-monument-island="${item.filter}">
          <span>🏛️ ${item.name}</span>
          <span style="font-size:0.72rem;opacity:0.75;">${item.count}</span>
        </a>
      </li>
    `).join('');

    monumentsSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      monumentsSubmenu.classList.toggle('open');
    });

    monumentsSubmenu.querySelectorAll('.sub-monument-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const filterVal = link.dataset.monumentIsland;
        AppState.monumentFilterIsland = filterVal;
        setActiveNavLink('nav-monuments');
        renderView('monuments');
        closeMobileSidebar();
      });
    });
  }

  // 6. Acordeón de Presupuesto Global
  const budgetSubmenuToggle = document.getElementById('budget-submenu-toggle');
  const budgetSubmenu = document.getElementById('budget-submenu');
  if (budgetSubmenuToggle && budgetSubmenu) {
    const budgetParts = [
      { label: "📋 Resumen v2.0 (A/B)", target: "audit-cuadro-8", cost: "5.609 €" },
      { label: "✈️ Vuelos (3 tramos)", target: "budget-row-flights", cost: "1.240 €" },
      { label: "⛴️ Ferris (7 rutas)", target: "budget-row-ferries", cost: "419 €" },
      { label: "🏨 Alojamientos (21n A/B)", target: "budget-row-hotels", cost: "2.505 €" },
      { label: "🌡️ Tasa climática", target: "budget-row-tax", cost: "42 €/140 €" },
      { label: "🚗 Coches SCDW (21d)", target: "budget-row-cars", cost: "963 €" },
      { label: "⛽ Combustible (~935 km)", target: "budget-row-fuel", cost: "135 €" },
      { label: "🏛️ Monumentos (May/Jun)", target: "budget-row-monuments", cost: "305 €" }
    ];

    budgetSubmenu.innerHTML = budgetParts.map(bp => `
      <li class="nav-item">
        <a class="nav-link sub-budget-link" data-budget-target="${bp.target}">
          <span>${bp.label}</span>
          <span style="font-size:0.72rem;opacity:0.75;">${bp.cost}</span>
        </a>
      </li>
    `).join('');

    budgetSubmenuToggle.addEventListener('click', (e) => {
      e.preventDefault();
      e.stopPropagation();
      budgetSubmenu.classList.toggle('open');
    });

    budgetSubmenu.querySelectorAll('.sub-budget-link').forEach(link => {
      link.addEventListener('click', (e) => {
        e.preventDefault();
        const targetId = link.dataset.budgetTarget;
        setActiveNavLink('nav-budget');
        renderView('budget');
        scrollToTarget(targetId);
        closeMobileSidebar();
      });
    });
  }

  // Botón de impresión o exportación a PDF
  const btnPrint = document.getElementById('btn-print-itinerary');
  if (btnPrint) {
    btnPrint.addEventListener('click', () => {
      window.print();
    });
  }

  // Navegación principal
  document.querySelectorAll('.nav-link[data-view]').forEach(link => {
    link.addEventListener('click', (e) => {
      e.preventDefault();
      const view = link.dataset.view;
      setActiveNavLink(link.id);
      renderView(view);
      if (link.id === 'nav-alternatives') {
        scrollToTarget('audit-alternativas');
      } else if (link.id === 'nav-resources') {
        scrollToTarget('audit-recursos');
      }
      closeMobileSidebar();
    });
  });
}

/**
 * Función auxiliar para desplazamiento suave y resaltado dinámico de elementos
 */
function scrollToTarget(targetId) {
  setTimeout(() => {
    const el = document.getElementById(targetId);
    if (el) {
      el.scrollIntoView({ behavior: 'smooth', block: 'center', inline: 'nearest' });
      el.classList.add('row-target-highlight');
      setTimeout(() => el.classList.remove('row-target-highlight'), 2300);
    }
  }, 120);
}

function closeMobileSidebar() {
  const sidebar = document.getElementById('sidebar');
  const mobileOverlay = document.getElementById('mobile-overlay');
  if (sidebar) sidebar.classList.remove('mobile-open');
  if (mobileOverlay) mobileOverlay.classList.remove('active');
}

function setActiveNavLink(activeId) {
  document.querySelectorAll('.sidebar .nav-link').forEach(link => link.classList.remove('active'));
  const activeLink = document.getElementById(activeId);
  if (activeLink) activeLink.classList.add('active');
}

/**
 * Renderizado de vistas principales
 */
function renderView(viewName) {
  AppState.currentView = viewName;
  const contentArea = document.getElementById('main-content-body');
  const pageTitle = document.getElementById('page-title');

  // Limpiar mapa anterior si existía
  if (AppState.activeMap) {
    AppState.activeMap.remove();
    AppState.activeMap = null;
  }

  window.scrollTo({ top: 0, behavior: 'smooth' });

  switch (viewName) {
    case 'summary':
      if (pageTitle) pageTitle.textContent = "Resumen del Viaje";
      renderSummaryView(contentArea);
      break;
    case 'daily':
      if (pageTitle) pageTitle.textContent = "Programa Diario";
      renderDailyView(contentArea);
      break;
    case 'islands':
      if (pageTitle) pageTitle.textContent = "Programa por Isla";
      renderIslandsView(contentArea);
      break;
    case 'flights':
      if (pageTitle) pageTitle.textContent = "Vuelos y Traslados Aéreos";
      renderFlightsView(contentArea);
      break;
    case 'ferries':
      if (pageTitle) pageTitle.textContent = "Ferris y Barcos de Pasaje";
      renderFerriesView(contentArea);
      break;
    case 'hotels':
      if (pageTitle) pageTitle.textContent = "Alojamientos (Booking.com)";
      renderHotelsView(contentArea);
      break;
    case 'cars':
      if (pageTitle) pageTitle.textContent = "Coches de Alquiler & Conductor Senior";
      renderCarsView(contentArea);
      break;
    case 'monuments':
      if (pageTitle) pageTitle.textContent = "Monumentos y Sitios Arqueológicos";
      renderMonumentsView(contentArea);
      break;
    case 'budget':
      if (pageTitle) pageTitle.textContent = "Presupuesto Consolidado";
      renderBudgetView(contentArea);
      break;
    case 'audit':
      if (pageTitle) pageTitle.textContent = "Auditoría & Consejos de Calidad";
      renderAuditView(contentArea);
      break;
  }
}

/* ==========================================================================
   0. VISTA: RESUMEN (Lista rápida de los 22 días)
   ========================================================================== */
function renderSummaryView(container) {
  const days = ITINERARY_DATA.days || [];

  const html = `
    <div class="section-hero">
      <h2>🗒️ Resumen de los 22 Días del Viaje</h2>
      <p>Vista rápida de todo el itinerario (24 de mayo – 14 de junio de 2027). Pulsa en cualquier día para abrir su ficha completa con horarios, mapa, opciones A/B y notas senior.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">📅 <strong>22 días / 21 noches</strong></div>
        <div class="hero-stat-pill">🏝️ <strong>9 islas</strong> (7 bases + Delos y Antíparos)</div>
        <div class="hero-stat-pill">🟢 D1–D8 Mayo (-50% UE 65+) • 🟡 D9–D22 Junio</div>
      </div>
    </div>

    <div class="summary-list">
      ${days.map(d => {
        const shortDate = (d.date || '').replace(' de 2027', '');
        const isMay = d.seniorTag === 'mayo';
        return `
          <button type="button" class="summary-row" data-day="${d.day}" aria-label="Ver detalle del Día ${d.day} en ${d.island}">
            <div class="summary-day-badge">Día ${d.day}</div>
            <div class="summary-main">
              <div class="summary-top">
                <span class="summary-island">📍 ${d.island}</span>
                <span class="summary-date">📅 ${shortDate}</span>
              </div>
              <div class="summary-title">${d.title}</div>
            </div>
            <div class="summary-meta">
              <span class="summary-pill ${isMay ? 'may' : 'june'}">${isMay ? '🟢 -50%' : '🟡 General'}</span>
              <span class="summary-arrow">Ver día →</span>
            </div>
          </button>
        `;
      }).join('')}
    </div>
  `;

  container.innerHTML = html;

  container.querySelectorAll('.summary-row').forEach(btn => {
    btn.addEventListener('click', () => {
      const dayNum = parseInt(btn.dataset.day, 10);
      AppState.currentDay = dayNum;
      setActiveNavLink('nav-daily');
      renderView('daily');
    });
  });
}

/* ==========================================================================
   1. VISTA: PROGRAMA DIARIO (Días 1 al 22)
   ========================================================================== */
function renderDailyView(container) {
  const dayData = ITINERARY_DATA.days.find(d => d.day === AppState.currentDay) || ITINERARY_DATA.days[0];

  const html = `
    <!-- Barra de Navegación del Día -->
    <div class="day-navigator">
      <button class="btn-nav-day" id="btn-prev-day" ${dayData.day === 1 ? 'disabled' : ''}>
        ← Día Anterior
      </button>

      <div style="display:flex;align-items:center;gap:0.75rem;">
        <label for="day-select" style="font-size:0.85rem;font-weight:700;color:var(--color-text-muted);">IR AL DÍA:</label>
        <select id="day-select" class="day-selector-select">
          ${ITINERARY_DATA.days.map(d => `
            <option value="${d.day}" ${d.day === dayData.day ? 'selected' : ''}>
              Día ${d.day} - ${d.island} (${d.date.replace(' de 2027', '')})
            </option>
          `).join('')}
        </select>
      </div>

      <button class="btn-nav-day" id="btn-next-day" ${dayData.day === ITINERARY_DATA.days.length ? 'disabled' : ''}>
        Día Siguiente →
      </button>
    </div>

    <!-- Contenido del Día -->
    <div class="day-grid">
      <!-- Columna Izquierda: Itinerario y Opciones -->
      <div class="day-itinerary-card">
        <div class="day-header-badge" style="flex-wrap:wrap;gap:0.5rem;">
          <span class="island-tag">${dayData.island}</span>
          <span class="day-date">📅 ${dayData.date}</span>
          ${dayData.seniorTag === 'mayo'
            ? `<span style="background:#dcfce7;color:#166534;font-size:0.75rem;font-weight:700;padding:0.25rem 0.65rem;border-radius:999px;border:1px solid #86efac;">🟢 MAYO: -50% UE 65+ en museos estatales</span>`
            : `<span style="background:#fef9c3;color:#854d0e;font-size:0.75rem;font-weight:700;padding:0.25rem 0.65rem;border-radius:999px;border:1px solid #fde047;">🟡 JUNIO: tarifa general (sin dto. 65+)</span>`
          }
        </div>

        <h2 class="day-title">Día ${dayData.day}: ${dayData.title}</h2>
        <p class="day-summary">${dayData.summary}</p>

        <!-- Bloques de tiempo -->
        <div class="time-slot morning">
          <div class="time-icon-badge">🌅</div>
          <div class="time-content">
            <h4>Mañana</h4>
            <p>${dayData.itinerary.morning}</p>
          </div>
        </div>

        <div class="time-slot afternoon">
          <div class="time-icon-badge">☀️</div>
          <div class="time-content">
            <h4>Tarde</h4>
            <p>${dayData.itinerary.afternoon}</p>
          </div>
        </div>

        <div class="time-slot evening">
          <div class="time-icon-badge">🌙</div>
          <div class="time-content">
            <h4>Noche</h4>
            <p>${dayData.itinerary.evening}</p>
          </div>
        </div>

        <!-- Opciones A / B (50% Cultura vs 50% Relax) -->
        <div class="options-box">
          <div class="options-title">
            <span>⚖️ Alternativas de la Jornada (Arqueología vs. Relax)</span>
          </div>
          <div class="option-item">
            <span class="option-letter">A</span>
            <div><strong>Opción A (Cultural/Activa):</strong> ${dayData.options.a}</div>
          </div>
          <div class="option-item">
            <span class="option-letter b">B</span>
            <div><strong>Opción B (Relax/Playa):</strong> ${dayData.options.b}</div>
          </div>
          ${dayData.altLinks && dayData.altLinks.length ? `
            <div style="margin-top:0.85rem;display:flex;flex-wrap:wrap;gap:0.5rem;">
              ${dayData.altLinks.map(al => `
                <button type="button" class="btn-alt-jump" data-alt-target="${al.id}" style="background:#fefce8;border:1px solid #facc15;color:#854d0e;font-weight:700;font-size:0.84rem;padding:0.5rem 0.9rem;border-radius:var(--radius-sm);cursor:pointer;display:inline-flex;align-items:center;gap:0.35rem;">
                  ${al.label}
                </button>
              `).join('')}
            </div>
          ` : ''}
        </div>

        <!-- Alojamiento del Día (Opción A y Opción B) -->
        ${dayData.accommodation ? `
          <div style="margin-top:0.9rem;background:#eff6ff;border:1px solid #bfdbfe;border-radius:var(--radius-sm);padding:0.75rem 1rem;font-size:0.84rem;color:#1e3a8a;display:flex;align-items:center;gap:0.5rem;">
            <span style="font-size:1.1rem;">🏨</span>
            <span><strong>Alojamiento:</strong> ${dayData.accommodation}</span>
          </div>
        ` : ''}

        <!-- Consejo Senior y Climatología -->
        <div style="margin-top:0.75rem;background:#f8fafc;border:1px dashed var(--color-border);border-radius:var(--radius-sm);padding:0.75rem 1rem;font-size:0.83rem;color:var(--color-text-muted);display:flex;align-items:flex-start;gap:0.5rem;line-height:1.5;">
          <span style="font-size:1.1rem;">💡</span>
          <span><strong>Nota Senior (68 años):</strong> ${dayData.seniorTip || 'Llevar calzado cerrado antideslizante para pavimentos de piedra pulida y sombrero. En días con viento Meltemi, elegid calas orientadas al sur.'}</span>
        </div>
      </div>

      <!-- Columna Derecha: Mapa Interactivo y Cronograma Logístico -->
      <div class="day-sidebar-card">
        <!-- Tarjeta del Mapa -->
        <div class="map-container-card">
          <div class="map-header">
            <h3>🗺️ Ruta del Día ${dayData.day}</h3>
            <span class="badge-tag blue">${dayData.logistics.type}</span>
          </div>
          
          <div id="day-map" class="map-wrapper"></div>

          <div class="gmaps-btn-wrapper">
            <a href="${dayData.gmapsUrl}" target="_blank" rel="noopener noreferrer" class="btn-gmaps">
              <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor">
                <path d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7.75 7-13c0-3.87-3.13-7-7-7zm0 9.5c-1.38 0-2.5-1.12-2.5-2.5s1.12-2.5 2.5-2.5 2.5 1.12 2.5 2.5-1.12 2.5-2.5 2.5z"/>
              </svg>
              Abrir ruta completa en Google Maps
            </a>
          </div>
        </div>

        <!-- Tarjeta de Logística y Tiempos -->
        <div class="logistics-card">
          <h3>⏱️ Ficha Logística y Tiempos</h3>
          <ul class="logistics-list">
            ${dayData.logistics.details.map(item => `
              <li class="logistics-item">${item}</li>
            `).join('')}
          </ul>
        </div>
      </div>
    </div>
  `;

  container.innerHTML = html;

  // Eventos de botones de navegación
  const btnPrev = document.getElementById('btn-prev-day');
  const btnNext = document.getElementById('btn-next-day');
  const daySelect = document.getElementById('day-select');

  if (btnPrev) {
    btnPrev.addEventListener('click', () => {
      if (AppState.currentDay > 1) {
        AppState.currentDay--;
        renderDailyView(container);
      }
    });
  }

  if (btnNext) {
    btnNext.addEventListener('click', () => {
      if (AppState.currentDay < ITINERARY_DATA.days.length) {
        AppState.currentDay++;
        renderDailyView(container);
      }
    });
  }

  if (daySelect) {
    daySelect.addEventListener('change', (e) => {
      AppState.currentDay = parseInt(e.target.value, 10);
      renderDailyView(container);
    });
  }

  // Botones de salto directo a Alternativas A-E en el Anexo de Auditoría
  container.querySelectorAll('.btn-alt-jump').forEach(btn => {
    btn.addEventListener('click', () => {
      const targetId = btn.dataset.altTarget;
      setActiveNavLink('nav-alternatives');
      renderView('audit');
      scrollToTarget(targetId);
    });
  });

  // Inicializar mapa de Leaflet
  initLeafletMap('day-map', dayData.mapCenter, dayData.zoom, dayData.waypoints, dayData.routeCoords);
}

/* ==========================================================================
   2. VISTA: PROGRAMA POR ISLA
   ========================================================================== */
function renderIslandsView(container) {
  const islandData = ITINERARY_DATA.islands.find(isl => isl.id === AppState.currentIslandId) || ITINERARY_DATA.islands[0];
  const currentIndex = ITINERARY_DATA.islands.findIndex(isl => isl.id === islandData.id);

  // Sincronizar submenú del sidebar si existe
  const islandsSubmenu = document.getElementById('islands-submenu');
  if (islandsSubmenu) {
    islandsSubmenu.querySelectorAll('.sub-island-link').forEach(link => {
      link.classList.toggle('active', link.dataset.island === islandData.id);
    });
  }

  // Reunir todos los waypoints y rutas de los días asociados a esta isla
  const islandDays = ITINERARY_DATA.days.filter(d => d.islandId === islandData.id || d.island.includes(islandData.name));
  const combinedWaypoints = [];
  const seenWaypoints = new Set();
  const combinedRoutes = [];

  islandDays.forEach(d => {
    d.waypoints.forEach(wp => {
      if (!seenWaypoints.has(wp.name)) {
        seenWaypoints.add(wp.name);
        combinedWaypoints.push(wp);
      }
    });
    if (d.routeCoords) {
      combinedRoutes.push(d.routeCoords);
    }
  });

  const html = `
    <!-- Barra de Navegación de la Isla (Igual que en Programa Diario) -->
    <div class="day-navigator">
      <button class="btn-nav-day" id="btn-prev-island" ${currentIndex <= 0 ? 'disabled' : ''}>
        ← Isla Anterior
      </button>

      <div style="display:flex;align-items:center;gap:0.75rem;">
        <label for="island-select" style="font-size:0.85rem;font-weight:700;color:var(--color-text-muted);">IR A LA ISLA:</label>
        <select id="island-select" class="day-selector-select">
          ${ITINERARY_DATA.islands.map(isl => `
            <option value="${isl.id}" ${isl.id === islandData.id ? 'selected' : ''}>
              ${isl.name} (${isl.daysCount})
            </option>
          `).join('')}
        </select>
      </div>

      <button class="btn-nav-day" id="btn-next-island" ${currentIndex >= ITINERARY_DATA.islands.length - 1 ? 'disabled' : ''}>
        Isla Siguiente →
      </button>
    </div>

    <div class="section-hero" style="margin-top:1.25rem;">
      <h2>🏝️ Programa y Rutas por Isla (9 Islas — v2.0)</h2>
      <p>Visión global de las 7 islas base con pernocta más Delos y Antíparos (excursiones de día). Distancias, horarios de cierre en martes y opciones de alojamiento actualizadas a diciembre de 2026.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">📍 <strong>9 Islas</strong> (7 bases + 2 excursiones)</div>
        <div class="hero-stat-pill">🚗 <strong>~935 km</strong> acumulados estimados</div>
        <div class="hero-stat-pill">⛽ ~135 € gasolina (~2,10 €/L)</div>
      </div>
    </div>

    <!-- Pestañas de Islas -->
    <div class="island-tabs">
      ${ITINERARY_DATA.islands.map(isl => `
        <button class="island-tab-btn ${isl.id === islandData.id ? 'active' : ''}" data-island="${isl.id}">
          ${isl.name}
        </button>
      `).join('')}
    </div>

    <!-- Detalle de la Isla Seleccionada -->
    <div class="island-detail-grid">
      <!-- Columna Izquierda: Información y Estadísticas -->
      <div class="island-info-card">
        <span class="island-tag">${islandData.daysCount}</span>
        <h2 style="font-size:1.85rem;margin:0.5rem 0 0.75rem;">${islandData.name}</h2>
        <p style="font-size:0.95rem;color:var(--color-text-muted);line-height:1.6;">${islandData.description}</p>

        <div class="island-meta-bar">
          <div class="island-meta-item">
            <span class="meta-label">Total en Coche</span>
            <span class="meta-value">${islandData.totalKm}</span>
          </div>
          <div class="island-meta-item">
            <span class="meta-label">Tiempo Conducción</span>
            <span class="meta-value">${islandData.totalDrivingTime}</span>
          </div>
          <div class="island-meta-item">
            <span class="meta-label">Vehículo</span>
            <span class="meta-value" style="font-size:0.9rem;">${islandData.carRent}</span>
          </div>
          <div class="island-meta-item">
            <span class="meta-label">Alojamiento Base</span>
            <span class="meta-value" style="font-size:0.9rem;">${islandData.hotel}</span>
          </div>
        </div>

        <h4 style="margin-top:1.25rem;font-size:1.05rem;">✨ Hitos y Lugares Clave en la Isla:</h4>
        <ul class="island-highlights-list">
          ${islandData.highlights.map(h => `
            <li><span style="color:var(--color-accent)">✓</span> ${h}</li>
          `).join('')}
        </ul>
      </div>

      <!-- Columna Derecha: Mapa Completo de la Isla -->
      <div class="map-container-card">
        <div class="map-header">
          <h3>🗺️ Mapa General de Desplazamientos: ${islandData.name}</h3>
          <span class="badge-tag green">${islandData.totalKm}</span>
        </div>

        <div id="island-map" class="map-wrapper" style="height:360px;"></div>

        <div class="gmaps-btn-wrapper">
          <a href="${islandData.gmapsQuery}" target="_blank" rel="noopener noreferrer" class="btn-gmaps">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="currentColor">
              <path d="M12 2C8.13 2 5 5.13 5 9c0 5.25 7 13 7 13s7-7.75 7-13c0-3.87-3.13-7-7-7zm0 9.5c-1.38 0-2.5-1.12-2.5-2.5s1.12-2.5 2.5-2.5 2.5 1.12 2.5 2.5-1.12 2.5-2.5 2.5z"/>
            </svg>
            Abrir todos los desplazamientos en Google Maps
          </a>
        </div>
      </div>
    </div>
  `;

  container.innerHTML = html;

  // Eventos de botones de navegación entre islas
  const btnPrev = document.getElementById('btn-prev-island');
  const btnNext = document.getElementById('btn-next-island');
  const islandSelect = document.getElementById('island-select');

  if (btnPrev) {
    btnPrev.addEventListener('click', () => {
      if (currentIndex > 0) {
        AppState.currentIslandId = ITINERARY_DATA.islands[currentIndex - 1].id;
        renderIslandsView(container);
      }
    });
  }

  if (btnNext) {
    btnNext.addEventListener('click', () => {
      if (currentIndex < ITINERARY_DATA.islands.length - 1) {
        AppState.currentIslandId = ITINERARY_DATA.islands[currentIndex + 1].id;
        renderIslandsView(container);
      }
    });
  }

  if (islandSelect) {
    islandSelect.addEventListener('change', (e) => {
      AppState.currentIslandId = e.target.value;
      renderIslandsView(container);
    });
  }

  // Eventos de botones de pestañas
  container.querySelectorAll('.island-tab-btn').forEach(btn => {
    btn.addEventListener('click', () => {
      AppState.currentIslandId = btn.dataset.island;
      renderIslandsView(container);
    });
  });

  // Inicializar mapa de la isla
  initLeafletMap('island-map', islandData.mapCenter, islandData.zoom, combinedWaypoints, combinedRoutes[0] || null);
}

/* ==========================================================================
   3. VISTA: VUELOS
   ========================================================================== */
function renderFlightsView(container) {
  const html = `
    <div class="section-hero">
      <h2>✈️ Vuelos Internacionales y Domésticos (Ruta Open-Jaw — v2.0)</h2>
      <p>Entrada por Mykonos, salto inter-archipiélago Milos → Atenas → Kos y regreso Rodas → Atenas → Madrid con Aegean Airlines. <em>Aviso mayo 2027:</em> comprobar si el lunes 24/05 opera vuelo directo MAD→JMK o escala corta en Atenas.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">💶 <strong>1.240 €</strong> base (2 pers.) • rango 1.120–1.520 €</div>
        <div class="hero-stat-pill">🧳 Precomprar maleta 23 kg online (evita recargo en aeropuerto)</div>
        <div class="hero-stat-pill">⏱️ Ahorro de ~14h de barco entre archipiélagos</div>
      </div>
    </div>

    <!-- Tabla Maestra de Vuelos con Sistema Híbrido Tarjetas/Tabla -->
    <div class="table-card-wrapper">
      <div class="table-view-header">
        <h3 class="table-title">🛫 Listado de Conexiones Aéreas</h3>
        <div class="table-view-toggle">
          <button type="button" class="btn-toggle-view" data-view="cards" title="Ver en tarjetas apiladas">📱 Tarjetas</button>
          <button type="button" class="btn-toggle-view" data-view="table" title="Ver en tabla tradicional">📊 Tabla</button>
        </div>
      </div>

      <div class="table-responsive">
        <table class="data-table">
          <thead>
            <tr>
              <th>Día / Fecha</th>
              <th>Ruta</th>
              <th>Tipo & Aerolínea</th>
              <th>Horarios Estimados</th>
              <th>Duración</th>
              <th>Coste (2 pax)</th>
              <th>Reserva Directa</th>
            </tr>
          </thead>
          <tbody>
            ${ITINERARY_DATA.flights.map(fl => `
              <tr id="flight-row-${fl.id}">
                <td data-label="Día / Fecha" class="cell-primary"><strong>${fl.day}</strong></td>
                <td data-label="Ruta" class="cell-highlight"><span class="route-highlight">${fl.route}</span></td>
                <td data-label="Tipo & Línea">
                  <span class="badge-tag ${fl.type.includes('Internacional') ? 'blue' : 'purple'}">${fl.type}</span>
                  <div class="cell-subtext">${fl.airline}</div>
                </td>
                <td data-label="Horarios">
                  <div class="schedule-item"><strong>Salida:</strong> ${fl.departure}</div>
                  <div class="schedule-item"><strong>Llegada:</strong> ${fl.arrival}</div>
                </td>
                <td data-label="Duración">${fl.duration}</td>
                <td data-label="Coste (2 pax)"><span class="price-pill">${fl.price}</span></td>
                <td data-label="Reserva" class="cell-actions">
                  <div class="action-btn-group">
                    ${fl.links.map(l => `
                      <a href="${l.url}" target="_blank" rel="noopener noreferrer" class="btn-action-link">
                        ${l.title} ↗
                      </a>
                    `).join('')}
                  </div>
                </td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      </div>
      <div class="table-scroll-hint">⇄ Desliza horizontalmente la tabla para ver todas las columnas</div>
    </div>

    <!-- Desglose de Fichas de Aeropuertos y Tiempos de Seguridad -->
    <h3 style="margin:1.5rem 0 1rem;font-size:1.3rem;">📋 Tiempos de Presentación y Protocolo en Aeropuertos</h3>
    <div class="protocol-cards-grid">
      ${ITINERARY_DATA.flights.map(fl => `
        <div style="background:#ffffff;border-radius:var(--radius-md);padding:1.25rem;border:1px solid var(--color-border);box-shadow:var(--shadow-sm);">
          <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:0.6rem;">
            <span class="badge-tag blue">${fl.route.split('➔')[0]} ➔ ${fl.route.split('➔')[1]}</span>
            <span style="font-size:0.8rem;font-weight:700;color:var(--color-text-muted);">${fl.day.split('(')[0]}</span>
          </div>
          <div style="font-size:0.85rem;margin-bottom:0.4rem;"><strong>⏰ Presentación:</strong> ${fl.times.presentation}</div>
          <div style="font-size:0.85rem;margin-bottom:0.4rem;"><strong>🛂 Filtro Seguridad:</strong> ${fl.times.security}</div>
          <div style="font-size:0.85rem;margin-bottom:0.4rem;"><strong>🚪 Embarque:</strong> ${fl.times.boarding}</div>
          <div style="font-size:0.85rem;"><strong>🧳 Desembarque y Maletas:</strong> ${fl.times.disembark}</div>
        </div>
      `).join('')}
    </div>
  `;

  container.innerHTML = html;
  initTableViewToggles(container);
}

/* ==========================================================================
   4. VISTA: FERRIS
   ========================================================================== */
function renderFerriesView(container) {
  const html = `
    <div class="section-hero">
      <h2>⛴️ Ferris y Barcos de Pasaje (v2.0)</h2>
      <p>Las 7 travesías marítimas actualizadas. <strong>Nota Senior 68 años:</strong> Blue Star y SeaJets no dan descuento general 65+ en rutas nacionales, y Dodekanisos solo desde 75 años. Daos de alta gratis en <strong>Seasmiles</strong> (Attica Group / Blue Star) para ahorrar hasta un 10% en rutas elegibles.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">💶 <strong>419 €</strong> total (2 pers.) / 209,50 € pers.</div>
        <div class="hero-stat-pill">⏱️ Naxos → Milos real: <strong>3h 40m – 4h</strong></div>
        <div class="hero-stat-pill">⚓ Opción ahorro Kos→Rodas: Blue Star (~40–60 €)</div>
      </div>
    </div>

    <div class="table-card-wrapper">
      <div class="table-view-header">
        <h3 class="table-title">⚓ Travesías Marítimas Interinsulares</h3>
        <div class="table-view-toggle">
          <button type="button" class="btn-toggle-view" data-view="cards" title="Ver en tarjetas apiladas">📱 Tarjetas</button>
          <button type="button" class="btn-toggle-view" data-view="table" title="Ver en tabla tradicional">📊 Tabla</button>
        </div>
      </div>

      <div class="table-responsive">
        <table class="data-table">
          <thead>
            <tr>
              <th>Día</th>
              <th>Trayecto Marítimo</th>
              <th>Naviera / Barco</th>
              <th>Duración</th>
              <th>Coste (2 pax)</th>
              <th>Puertos y Embarque</th>
              <th>Comprar Billetes</th>
            </tr>
          </thead>
          <tbody>
            ${ITINERARY_DATA.ferries.map(fer => `
              <tr id="ferry-row-${fer.id}">
                <td data-label="Día" class="cell-primary"><strong>${fer.day}</strong></td>
                <td data-label="Trayecto" class="cell-highlight">
                  <span class="route-highlight">${fer.route}</span>
                  <div class="cell-subtext">${fer.schedule}</div>
                </td>
                <td data-label="Naviera"><span class="badge-tag orange">${fer.operator}</span></td>
                <td data-label="Duración">${fer.duration}</td>
                <td data-label="Coste (2 pax)"><span class="price-pill">${fer.price}</span></td>
                <td data-label="Puertos y Embarque">
                  <div style="font-size:0.85rem;">
                    <div><strong>Origen:</strong> ${fer.ports.dep.name}</div>
                    <div><strong>Destino:</strong> ${fer.ports.arr.name}</div>
                    <div class="cell-subtext">${fer.times}</div>
                  </div>
                </td>
                <td data-label="Billetes" class="cell-actions">
                  <div class="action-btn-group">
                    <a href="${fer.link}" target="_blank" rel="noopener noreferrer" class="btn-action-link">
                      Reservar en Naviera ↗
                    </a>
                    <a href="https://www.ferryhopper.com/es/" target="_blank" rel="noopener noreferrer" class="btn-action-link ferryhopper-link">
                      Ferryhopper ↗
                    </a>
                  </div>
                </td>
              </tr>
              ${fer.id === 'ferry-6' ? `
              <tr id="ferry-air-bridge" style="background:#f5f3ff;">
                <td data-label="Día" class="cell-primary"><strong>Día 15 (Lun 7 de junio)</strong></td>
                <td data-label="Trayecto" class="cell-highlight">
                  <span class="route-highlight" style="color:#6d28d9;">✈️ Milos (MLO) ➔ Atenas (ATH) ➔ Kos (KGS)</span>
                  <div class="cell-subtext">Salto en <strong>AVIÓN</strong> (no hay ferry directo Cícladas–Dodecaneso; por mar serían ~14h vía El Pireo o Santorini)</div>
                </td>
                <td data-label="Transporte"><span class="badge-tag purple">Enlace Aéreo (Sky Express / Olympic)</span></td>
                <td data-label="Duración">~3h 30m – 4h 00m<div class="cell-subtext">(con escala ATH)</div></td>
                <td data-label="Coste (2 pax)"><span class="price-pill" style="color:#6d28d9;">340 € (en Vuelos)</span></td>
                <td data-label="Aeropuertos">
                  <div style="font-size:0.85rem;">
                    <div><strong>Origen:</strong> Aeropuerto de Milos (MLO)</div>
                    <div><strong>Destino:</strong> Aeropuerto de Kos (KGS)</div>
                    <div class="cell-subtext">Incluido en el presupuesto de Vuelos, no en el de Ferris.</div>
                  </div>
                </td>
                <td data-label="Detalle" class="cell-actions">
                  <div class="action-btn-group">
                    <button type="button" class="btn-action-link" id="btn-jump-mlo-kgs" style="cursor:pointer;background:#6d28d9;color:#ffffff;border-color:#6d28d9;">
                      ✈️ Ver en Vuelos ➔
                    </button>
                  </div>
                </td>
              </tr>
              ` : ''}
            `).join('')}
          </tbody>
        </table>
      </div>
      <div class="table-scroll-hint">⇄ Desliza horizontalmente la tabla para ver todas las columnas</div>
    </div>

    <!-- Consejos Prácticos de Embarque -->
    <div style="background:#ffffff;border-radius:var(--radius-lg);padding:1.5rem;border:1px solid var(--color-border);margin-top:1.5rem;">
      <h3 style="font-size:1.15rem;margin-bottom:0.75rem;color:var(--color-primary);">💡 Recomendaciones Clave para Ferris en Temporada (Mayo - Junio):</h3>
      <ul style="padding-left:1.5rem;font-size:0.9rem;color:var(--color-text-main);line-height:1.6;">
        <li><strong>Llegada al muelle:</strong> Presentarse 45-50 minutos antes de la salida programada (10 minutos bastan para el barco local Pounda-Antiparos).</li>
        <li><strong>Check-in online:</strong> La mayoría de navieras (SeaJets, Blue Star) permiten el check-in web 48 horas antes descargando la tarjeta de embarque con código QR en el móvil.</li>
        <li><strong>Equipaje:</strong> Se deja en las bodegas inferiores del ferry por destino de isla y se viaja cómodamente en el salón de pasaje con aire acondicionado.</li>
      </ul>
    </div>
  `;

  container.innerHTML = html;
  initTableViewToggles(container);

  const btnJumpFlight = document.getElementById('btn-jump-mlo-kgs');
  if (btnJumpFlight) {
    btnJumpFlight.addEventListener('click', () => {
      setActiveNavLink('nav-flights');
      renderView('flights');
      scrollToTarget('flight-row-fl-2');
    });
  }
}

/* ==========================================================================
   5. VISTA: ALOJAMIENTOS (Booking.com)
   ========================================================================== */
function renderHotelsView(container) {
  const html = `
    <div class="section-hero">
      <h2>🏨 Alojamientos Comparados: Opción A (Apartamento) vs. Opción B (Hotel)</h2>
      <p>Dos opciones verificadas por isla (diciembre 2026) incluyendo la <strong>Tasa de Resiliencia Climática</strong> (temporada alta abr–oct): 2 €/n en apartamentos estándar* (8 €/n si alquiler vacacional &lt;80 m²) y 5–10 €/n en hoteles 3–4★.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">🏠 <strong>Opción A (21n):</strong> 2.505 € + 42 € tasa* = <strong>2.547 €</strong></div>
        <div class="hero-stat-pill">🏨 <strong>Opción B (21n):</strong> 2.775 € + 140 € tasa = <strong>2.915 €</strong> (+368 €)</div>
        <div class="hero-stat-pill">⭐ Veredicto clave: en <strong>Rodas (+12 €)</strong> y <strong>Syros (−4 €)</strong> el hotel compensa mucho</div>
      </div>
    </div>

    <div class="hotel-cards-grid">
      ${ITINERARY_DATA.accommodations.map(acc => `
        <div class="hotel-card" id="hotel-card-${acc.id}">
          <div class="hotel-card-header">
            <span class="hotel-island">${acc.island} • ${acc.nights}</span>
            <h3 class="hotel-name">A: ${acc.name}</h3>
            <span class="hotel-rating">★ ${acc.rating}</span>
          </div>

          <div class="hotel-card-body">
            <div class="hotel-detail-row">
              <span style="color:var(--color-text-muted);">Tipo:</span>
              <strong>${acc.type}</strong>
            </div>
            <div class="hotel-detail-row">
              <span style="color:var(--color-text-muted);">Precio / noche:</span>
              <strong>${acc.priceNight}</strong>
            </div>
            <div class="hotel-detail-row">
              <span style="color:var(--color-text-muted);">Ubicación:</span>
              <span style="text-align:right;max-width:220px;">${acc.location}</span>
            </div>
            <p class="hotel-desc"><strong>Accesibilidad & Parking:</strong> ${acc.highlights}</p>
            <div style="margin-top:0.5rem;display:flex;justify-content:space-between;align-items:center;gap:0.5rem;padding-top:0.5rem;border-top:1px dashed var(--color-border);">
              <span class="price-pill" style="font-size:0.95rem;">${acc.priceTotal}</span>
              <a href="${acc.url}" target="_blank" rel="noopener noreferrer" class="btn-booking" style="padding:0.4rem 0.75rem;font-size:0.8rem;">
                Booking A ↗
              </a>
            </div>

            ${acc.optionB ? `
              <div style="margin-top:0.9rem;background:#f8fafc;border:1px solid #cbd5e1;border-radius:var(--radius-sm);padding:0.8rem;">
                <div style="display:flex;justify-content:space-between;align-items:center;gap:0.4rem;margin-bottom:0.35rem;">
                  <strong style="color:#0f172a;font-size:0.9rem;">🏨 Opción B: ${acc.optionB.name} (${acc.optionB.stars})</strong>
                  <span style="font-size:0.75rem;font-weight:700;background:#e0f2fe;color:#0369a1;padding:0.15rem 0.45rem;border-radius:999px;">★ ${acc.optionB.rating}</span>
                </div>
                <div style="font-size:0.8rem;color:#334155;line-height:1.45;">
                  <div><strong>Desayuno:</strong> ${acc.optionB.breakfast}</div>
                  <div><strong>Parking / Acceso:</strong> ${acc.optionB.parking}</div>
                  <div><strong>Precio:</strong> ${acc.optionB.priceNight}/n • Subtotal ${acc.optionB.subtotal} € + ${acc.optionB.climateTax} € tasa = <strong>${acc.optionB.totalWithTax}</strong> <span style="color:${acc.optionB.diffVsA.startsWith('-') ? '#15803d' : '#b45309'};font-weight:700;">(${acc.optionB.diffVsA} vs A)</span></div>
                </div>
                <div style="margin-top:0.5rem;display:flex;justify-content:flex-end;">
                  <a href="${acc.optionB.url}" target="_blank" rel="noopener noreferrer" class="btn-action-link" style="font-size:0.76rem;padding:0.25rem 0.6rem;">
                    Ver Hotel B en Booking ↗
                  </a>
                </div>
              </div>
            ` : ''}

            ${acc.verdict ? `
              <div style="margin-top:0.65rem;background:#f0fdf4;border:1px solid #bbf7d0;border-radius:var(--radius-sm);padding:0.55rem 0.75rem;font-size:0.8rem;color:#166534;">
                <strong>💡 Veredicto:</strong> ${acc.verdict}
              </div>
            ` : ''}
          </div>
        </div>
      `).join('')}
    </div>
  `;

  container.innerHTML = html;
}

/* ==========================================================================
   6. VISTA: COCHES DE ALQUILER & CONDUCTOR SENIOR
   ========================================================================== */
function renderCarsView(container) {
  const cars = ITINERARY_DATA.carRentals;

  const html = `
    <div class="section-hero">
      <h2>🚗 Coches de Alquiler (21 Días Reales) &amp; Conductor de 68 Años</h2>
      <p>Alquiler compacto independiente en las 7 islas (3+2+3+3+3+3+4 = <strong>21 días reales</strong>, corregido desde v1) con <strong>Seguro a Todo Riesgo Sin Franquicia (SCDW)</strong> y verificación de edad para 68 años sin recargos.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">💶 <strong>963 €</strong> alquileres (705 € base + 258 € SCDW) + <strong>135 €</strong> gas = <strong>1.098 €</strong></div>
        <div class="hero-stat-pill" style="background:rgba(22,163,74,0.3);border-color:#86efac;color:#86efac;">
          🛡️ <strong>SCDW Cero Franquicia INCLUIDO</strong>
        </div>
        <div class="hero-stat-pill">✅ Avis / Hertz / Enterprise sin tope • Avance máx. 75</div>
      </div>
    </div>

    <!-- Alertas: Conductor Senior y Cobertura Cero Franquicia -->
    <div class="senior-alerts-grid">
      <div class="senior-alert-box" style="margin-bottom:0;">
        <div class="senior-alert-icon">🛡️</div>
        <div class="senior-alert-text">
          <h4>Verificación Conductor Senior (68 años en 2027)</h4>
          <p>${cars.seniorPolicy.details}</p>
          <p style="margin-top:0.4rem;font-weight:700;color:var(--color-senior);">Estado: ${cars.seniorPolicy.status} en Avis, Hertz, Enterprise y Avance.</p>
        </div>
      </div>

      <div class="senior-alert-box" style="background:#eff6ff;border-color:#93c5fd;margin-bottom:0;">
        <div class="senior-alert-icon">✨</div>
        <div class="senior-alert-text">
          <h4 style="color:#1d4ed8;">Seguro Todo Riesgo Sin Franquicia (SCDW)</h4>
          <p style="color:#1e40af;">${cars.insurancePolicy.details}</p>
          <p style="margin-top:0.4rem;font-weight:700;color:#1d4ed8;">Cobertura Total: Cero retención de fianza por daños/robo.</p>
        </div>
      </div>
    </div>

    <!-- Tabla de Alquiler de Coches con Selector Tarjetas/Tabla -->
    <div class="table-card-wrapper">
      <div class="table-view-header">
        <h3 class="table-title">🚗 Flota por Isla y Cobertura Cero Franquicia</h3>
        <div class="table-view-toggle">
          <button type="button" class="btn-toggle-view" data-view="cards" title="Ver en tarjetas apiladas">📱 Tarjetas</button>
          <button type="button" class="btn-toggle-view" data-view="table" title="Ver en tabla tradicional">📊 Tabla</button>
        </div>
      </div>

      <div class="table-responsive">
        <table class="data-table">
          <thead>
            <tr>
              <th>Isla</th>
              <th>Días</th>
              <th>Categoría</th>
              <th>Proveedor</th>
              <th>Oficina Entrega</th>
              <th>Base</th>
              <th>Todo Riesgo (SCDW)</th>
              <th>Coste Total</th>
              <th>Condición Senior</th>
              <th>Reserva</th>
            </tr>
          </thead>
          <tbody>
            ${cars.rentals.map((r, idx) => `
              <tr id="car-row-${idx}">
                <td data-label="Isla" class="cell-primary"><strong>${r.island}</strong></td>
                <td data-label="Días">${r.days} d</td>
                <td data-label="Categoría"><span class="badge-tag blue">${r.carType}</span></td>
                <td data-label="Proveedor"><strong>${r.provider}</strong></td>
                <td data-label="Oficina Entrega"><span style="font-size:0.85rem;">${r.office}</span></td>
                <td data-label="Tarifa Base"><span style="color:var(--color-text-muted);font-size:0.85rem;">${r.baseCost}</span></td>
                <td data-label="Seguro SCDW 0€"><span style="color:#15803d;font-weight:600;font-size:0.85rem;">+${r.insuranceCost}</span></td>
                <td data-label="Coste Total"><span class="price-pill" style="color:#1d4ed8;">${r.cost}</span></td>
                <td data-label="Condición Senior"><span class="senior-badge-tag">${r.seniorTerms}</span></td>
                <td data-label="Reserva" class="cell-actions">
                  <a href="${r.link}" target="_blank" rel="noopener noreferrer" class="btn-action-link">
                    Web Casa ↗
                  </a>
                </td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      </div>
      <div class="table-scroll-hint">⇄ Desliza horizontalmente la tabla para ver todas las columnas</div>
    </div>

    <div style="background:#ffffff;border-radius:var(--radius-lg);padding:1.5rem;border:1px solid var(--color-border);margin-top:1rem;">
      <h4 style="font-size:1.1rem;margin-bottom:0.5rem;color:var(--color-primary);">⛽ Combustible Estimado (v2.0):</h4>
      <p style="font-size:0.9rem;color:var(--color-text-muted);">Cálculo realista para <strong>~935 km</strong> totales (gasolina Sin Plomo 95 insular ~2,10 €/L, consumo medio 6,5 L/100 km): <strong>~135 €</strong> para todo el viaje.</p>
    </div>
  `;

  container.innerHTML = html;
  initTableViewToggles(container);
}


/* ==========================================================================
   7. VISTA: MONUMENTOS Y YACIMIENTOS (Con Descuento Senior UE 65+)
   ========================================================================== */
function renderMonumentsView(container) {
  const allIslands = ITINERARY_DATA.monumentsByIsland;
  const totalCatalog = allIslands.reduce((sum, isl) => sum + isl.sites.length, 0);

  let filteredMonuments = [];
  allIslands.forEach(isl => {
    if (AppState.monumentFilterIsland === 'all' || AppState.monumentFilterIsland === isl.island) {
      isl.sites.forEach(site => {
        if (!AppState.monumentSearchText || 
            site.name.toLowerCase().includes(AppState.monumentSearchText.toLowerCase()) ||
            site.desc.toLowerCase().includes(AppState.monumentSearchText.toLowerCase())) {
          filteredMonuments.push({ ...site, islandName: isl.island });
        }
      });
    }
  });

  const html = `
    <div class="section-hero">
      <h2>🏛️ Catálogo de Monumentos y Yacimientos (Reforma Abril 2025)</h2>
      <p>Precios y horarios actualizados a diciembre de 2026. <strong>Regla Senior UE 65+ vigente:</strong> el descuento del 50% solo aplica <strong>del 24 al 31 de mayo</strong> (Días 1–8: ahorro real 47 €). <strong>Del 1 al 14 de junio</strong> (Días 9–22) se paga tarifa general completa. Portal oficial: <strong>tickets.hh.gr</strong>.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">🟢 <strong>Mayo (D1–D8):</strong> -50% UE 65+ (65 € los 2)</div>
        <div class="hero-stat-pill">🟡 <strong>Junio (D9–D22):</strong> Tarifa general (240 € los 2)</div>
        <div class="hero-stat-pill">🏛️ <strong>${totalCatalog} Sitios</strong> • Total entradas: <strong>305 €</strong> (2 pax)</div>
      </div>
    </div>

    <!-- Barra de Filtros y Búsqueda -->
    <div class="monument-filter-bar">
      <div style="display:flex;align-items:center;gap:0.75rem;flex-wrap:wrap;">
        <label for="monument-island-select" style="font-size:0.85rem;font-weight:700;color:var(--color-text-muted);">FILTRAR POR ISLA:</label>
        <select id="monument-island-select" class="day-selector-select" style="padding:0.4rem 0.8rem;">
          <option value="all" ${AppState.monumentFilterIsland === 'all' ? 'selected' : ''}>Todas las Islas (${totalCatalog} sitios)</option>
          ${allIslands.map(isl => `
            <option value="${isl.island}" ${AppState.monumentFilterIsland === isl.island ? 'selected' : ''}>
              ${isl.island} (${isl.sites.length})
            </option>
          `).join('')}
        </select>
      </div>

      <div style="display:flex;align-items:center;gap:0.5rem;">
        <input type="text" id="monument-search-input" placeholder="Buscar monumento o yacimiento..." 
               value="${AppState.monumentSearchText}" 
               style="font-family:inherit;padding:0.45rem 0.85rem;border:1.5px solid var(--color-border);border-radius:var(--radius-sm);font-size:0.88rem;outline:none;min-width:240px;">
      </div>
    </div>

    <!-- Grid de Tarjetas de Monumentos -->
    <div class="monument-cards-grid">
      ${filteredMonuments.map(m => {
        let accessBadge = '<div class="badge-accessibility easy">🟢 Acceso llano y cómodo</div>';
        if (m.accessibility === 'demanding') {
          accessBadge = '<div class="badge-accessibility demanding">⚠️ Exigente / Desnivel o escalones pronunciados</div>';
        } else if (m.accessibility === 'moderate') {
          accessBadge = '<div class="badge-accessibility moderate">🟡 Moderado / Suelo irregular o escalones</div>';
        }

        return `
        <div class="monument-card">
          <div class="monument-card-header">
            <span class="monument-island-tag">${m.islandName}${m.seasonBadge ? ` • ${m.seasonBadge}` : ''}</span>
            <h3 class="monument-title">${m.name}</h3>
          </div>

          <p class="monument-desc">${m.desc}</p>

          ${accessBadge}

          <div class="monument-meta-list" style="margin-top:0.75rem;">
            <div><strong>📍 Ubicación:</strong> ${m.location}</div>
            <div><strong>🕒 Horario Temporada:</strong> ${m.hours}</div>
          </div>

          <div class="monument-price-row">
            <div>
              <div style="font-size:0.75rem;color:var(--color-text-muted);">Tarifa General</div>
              <span style="font-weight:700;color:var(--color-primary);">${m.priceGeneral}</span>
            </div>
            <div style="text-align:right;">
              <span class="senior-badge-tag">Vuestro precio: ${m.priceSenior}</span>
            </div>
          </div>

          <div style="margin-top:1rem;display:flex;justify-content:flex-end;">
            <a href="${m.link}" target="_blank" rel="noopener noreferrer" class="btn-action-link">
              Web Oficial / tickets.hh.gr ↗
            </a>
          </div>
        </div>
      `;}).join('')}
    </div>
  `;

  container.innerHTML = html;

  // Eventos de filtrado
  const selectIsland = document.getElementById('monument-island-select');
  const searchInput = document.getElementById('monument-search-input');

  if (selectIsland) {
    selectIsland.addEventListener('change', (e) => {
      AppState.monumentFilterIsland = e.target.value;
      renderMonumentsView(container);
    });
  }

  if (searchInput) {
    searchInput.addEventListener('input', (e) => {
      AppState.monumentSearchText = e.target.value;
      renderMonumentsView(container);
    });
  }
}

/* ==========================================================================
   8. VISTA: PRESUPUESTO GLOBAL
   ========================================================================== */
function renderBudgetView(container) {
  const c8 = ITINERARY_DATA.auditCuadro8 || {
    totalTwoPax: "5.609 €",
    totalPerPax: "2.804,50 €",
    totalOpcionBTwoPax: "5.977 €",
    totalOpcionBPerPax: "2.988,50 €",
    budgetTotalEstimado: "~7.849 €",
    budgetTotalPerPax: "~3.924,50 €",
    budgetTotalOpcionB: "~8.067 €",
    budgetTotalOpcionBPerPax: "~4.033,50 €",
    items: []
  };

  const rowsHtml = c8.items.map(item => `
    <tr id="${item.rowId || `audit-c8-row-${item.id}`}">
      <td class="cell-primary" style="font-weight: 700; color: var(--color-text-muted);">${item.id}</td>
      <td data-label="Concepto" class="cell-primary"><strong>${item.icon} ${item.concept}</strong></td>
      <td data-label="Alcance">${item.scope}</td>
      <td data-label="Opción A (Apto)" style="text-align: right; font-weight: 700;">${item.amount}</td>
      <td data-label="Opción B (Hotel)" style="text-align: right; font-weight: 600; color: #1e3a8a;">${item.amountB || item.amount}</td>
      <td data-label="Por Persona (A)" style="text-align: right; color: var(--color-text-muted);">${item.perPax}</td>
      <td data-label="Estado" style="text-align: center;"><span class="audit-status-badge">${item.status}</span></td>
    </tr>
  `).join('');

  const html = `
    <div class="section-hero" id="budget-summary-hero">
      <h2>💰 Presupuesto Global Consolidado — v2.0 (Diciembre 2026)</h2>
      <p>Comparativa completa entre <strong>Opción A (apartamentos/estudios)</strong> y <strong>Opción B (hoteles, mayoría con desayuno incluido)</strong> para 2 personas jubiladas (68 años), incorporando la reforma de tarifas de abril de 2025, la tasa de resiliencia climática, 21 días reales de coche SCDW y gastos reales.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill" style="background:rgba(2,132,199,0.25);border-color:#38bdf8;color:#0284c7;">
          🏠 <strong>Base Opción A:</strong> ${c8.totalTwoPax} (${c8.totalPerPax} / pax)
        </div>
        <div class="hero-stat-pill" style="background:rgba(30,58,138,0.2);border-color:#93c5fd;color:#1e3a8a;">
          🏨 <strong>Base Opción B:</strong> ${c8.totalOpcionBTwoPax} (${c8.totalOpcionBPerPax} / pax)
        </div>
        <div class="hero-stat-pill" style="background:rgba(22,163,74,0.25);border-color:#86efac;color:#15803d;">
          🎖️ <strong>Total Real (A / B):</strong> ${c8.budgetTotalEstimado} / ${c8.budgetTotalOpcionB}
        </div>
      </div>
    </div>

    <div class="table-card-wrapper" id="audit-cuadro-8" style="border: 2px solid #0284c7; margin-bottom: 2.5rem; box-shadow: var(--shadow-md);">
      <div class="table-view-header" style="background: linear-gradient(135deg, #0f172a 0%, #1e3a8a 100%); color: #ffffff; padding: 1.25rem 1.5rem; border-radius: var(--radius-md) var(--radius-md) 0 0; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 1rem;">
        <div>
          <div style="display: flex; align-items: center; gap: 0.6rem; margin-bottom: 0.35rem;">
            <span style="background: #38bdf8; color: #0f172a; font-size: 0.72rem; font-weight: 800; padding: 0.2rem 0.55rem; border-radius: var(--radius-full); text-transform: uppercase;">v2.0 Auditada</span>
            <span style="color: #93c5fd; font-size: 0.85rem; font-weight: 600;">24 Mayo – 14 Junio 2027</span>
          </div>
          <h3 style="color: #ffffff; font-size: 1.3rem; margin: 0; font-family: 'Outfit', sans-serif;">📋 ${c8.title}</h3>
          <p style="color: #cbd5e1; font-size: 0.86rem; margin: 0.35rem 0 0 0;">Incluye partidas base (1–7) y previsiones reales adicionales (8–11). Todas las sumas verificadas al céntimo.</p>
        </div>
        <div class="table-view-toggle">
          <button type="button" class="btn-toggle-view" data-view="cards" title="Ver en tarjetas apiladas" style="color: #ffffff; border-color: rgba(255,255,255,0.4);">📱 Tarjetas</button>
          <button type="button" class="btn-toggle-view" data-view="table" title="Ver en tabla tradicional" style="color: #ffffff; border-color: rgba(255,255,255,0.4);">📊 Tabla</button>
        </div>
      </div>

      <div class="table-responsive">
        <table class="data-table">
          <thead>
            <tr>
              <th style="width: 45px;">#</th>
              <th>Concepto</th>
              <th>Detalle y Condiciones Verificadas</th>
              <th style="text-align: right;">Opción A (2 pax)</th>
              <th style="text-align: right;">Opción B (2 pax)</th>
              <th style="text-align: right;">Por Pers. (A)</th>
              <th style="text-align: center;">Estado</th>
            </tr>
          </thead>
          <tbody>
            ${rowsHtml}
            <tr class="budget-total-row" style="background: #eff6ff !important; border-top: 2.5px solid #38bdf8;">
              <td colspan="3" class="cell-primary" style="font-weight: 800; color: #0369a1 !important;">
                💶 SUBTOTAL BASE CERRADO (Partidas 1–7, sin manutención ni extras)
              </td>
              <td data-label="Base A" style="text-align: right; font-weight: 800; color: #0369a1; font-size: 1.15rem;">${c8.totalTwoPax}</td>
              <td data-label="Base B" style="text-align: right; font-weight: 800; color: #1e3a8a; font-size: 1.15rem;">${c8.totalOpcionBTwoPax}</td>
              <td data-label="Por Pers. A" style="text-align: right; font-weight: 700; color: #0369a1;">${c8.totalPerPax}</td>
              <td style="text-align: center;"><span class="audit-status-badge" style="background:#0284c7;color:#fff;">BASE v2</span></td>
            </tr>
            <tr class="budget-total-row" style="background: #f0fdf4 !important; border-top: 2px solid #86efac;">
              <td colspan="3" class="cell-primary" style="font-weight: 800; color: #15803d !important; font-size: 1.05rem;">
                🌟 TOTAL REAL ESTIMADO TODO INCLUIDO (Partidas 1–11)
              </td>
              <td data-label="Total A" style="text-align: right; font-weight: 800; color: #15803d; font-size: 1.25rem;">${c8.budgetTotalEstimado}</td>
              <td data-label="Total B" style="text-align: right; font-weight: 800; color: #1e3a8a; font-size: 1.25rem;">${c8.budgetTotalOpcionB}</td>
              <td data-label="Por Pers. A" style="text-align: right; font-weight: 800; color: #15803d;">${c8.budgetTotalPerPax}</td>
              <td style="text-align: center;"><span class="audit-status-badge" style="background:#15803d;color:#fff;">ESTIMADO</span></td>
            </tr>
          </tbody>
        </table>
      </div>

      <div style="background: #f8fafc; padding: 1.1rem 1.35rem; border-top: 1px solid var(--color-border); font-size: 0.88rem; color: #334155; display: flex; align-items: flex-start; gap: 0.85rem; line-height: 1.55;">
        <span style="font-size: 1.3rem; line-height: 1;">📌</span>
        <div>
          <strong>Nota importante tasa climática (*):</strong> Si algún apartamento de la Opción A estuviera registrado como alquiler vacacional de corta estancia (&lt;80 m²) en lugar de estudio turístico estándar, la tasa pasaría de 2 €/n a 8 €/n (hasta <strong>+126 €</strong> en 21 noches). Confirmadlo por mensaje con cada anfitrión en Booking.com.<br>
          <strong>Nota entradas culturales:</strong> Ahorro real UE 65+ en mayo = <strong>47 €</strong> (65 € pagados frente a 112 € general). En junio se paga tarifa general completa (240 €). Si en Kos sigue activo el bono 3 días de 15 €, se ahorrarían <strong>20 €</strong> adicionales.
        </div>
      </div>
    </div>
  `;

  container.innerHTML = html;
  initTableViewToggles(container);
}



/* ==========================================================================
   9. VISTA: AUDITORÍA & CONSEJOS DE CALIDAD
   ========================================================================== */
function renderAuditView(container) {
  const html = `
    <div class="section-hero">
      <h2>📋 Informe de Auditoría y Verificación de Calidad</h2>
      <p>Control riguroso de viabilidad, tarifas oficiales del Estado griego, accesibilidad física para conductor de 68 años y recomendaciones para disfrutar al 100% de la combinación entre historia antigua y descanso playero.</p>
      <div class="section-hero-stats">
        <div class="hero-stat-pill">🏛️ 50% Arqueología / 🏖️ 50% Playas</div>
        <div class="hero-stat-pill">🛡️ Seguro Cero Franquicia en todas las islas</div>
        <div class="hero-stat-pill">✈️ Ruta Open-Jaw: Salida desde Rodas</div>
      </div>
    </div>

    <div class="audit-grid">
      <!-- Tarjeta 1: Equilibrio Cultura y Playa -->
      <div class="audit-card">
        <div class="audit-card-header">
          <span class="audit-card-title">⚖️ Equilibrio Cultural y Playero</span>
          <span class="audit-status-badge">Verificado 100%</span>
        </div>
        <div class="audit-card-body">
          El itinerario respeta la regla de oro del viajero exigente: <strong>visitas arqueológicas intensas por la mañana (08:30 - 12:30)</strong> cuando la piedra caliza no irradia calor extremo, y <strong>tardes de relax en calas, playas de arena o balnearios termales (14:30 - 18:30)</strong>. Cada día dispone de una <em>Opción A (cultural)</em> y una <em>Opción B (relax)</em> para adaptar el esfuerzo según el día.
        </div>
        <div class="audit-recommendation-box">
          <strong>Consejo de Oro:</strong> En Delos y Lindos, comenzad la visita a primera hora (08:00 - 09:00). La luz para fotografía es sublime y evitaréis la llegada de excursiones masivas de cruceros.
        </div>
      </div>

      <!-- Tarjeta 2: Tarifas y Descuento Senior UE -->
      <div class="audit-card">
        <div class="audit-card-header">
          <span class="audit-card-title">💶 Precios Abril 2025 &amp; Dto. UE 65+</span>
          <span class="audit-status-badge">Actualizado dic. 2026</span>
        </div>
        <div class="audit-card-body">
          Con la reforma de abril de 2025 (portal oficial <strong>tickets.hh.gr</strong>), los grandes sitios pasaron a <strong>20 €</strong> (Delos, Lindos, Palacio del Gran Maestre) y el <strong>descuento del 50% UE 65+ solo aplica del 1 oct al 31 mayo</strong>. En vuestro viaje ahorráis <strong>47 €</strong> en mayo (Días 1–8) y pagáis tarifa general en junio (Días 9–22). Total entradas: <strong>305 €</strong> los dos.
        </div>
        <div class="audit-recommendation-box" style="display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:0.75rem;">
          <div>
            <strong>Acreditación:</strong> DNI o pasaporte español en taquilla. En Naxos (Deméter) llevad efectivo. En Kos preguntad por el bono 3 días de 15 €.
          </div>
          <button type="button" class="btn-toggle-view" style="font-size:0.78rem;padding:0.35rem 0.75rem;background:var(--color-primary);color:#ffffff;border-radius:var(--radius-sm);border:none;cursor:pointer;font-weight:600;" onclick="document.getElementById('nav-budget').click();setTimeout(() => scrollToTarget('audit-cuadro-8'), 100);">
            📋 Ver Presupuesto v2.0 ➔
          </button>
        </div>
      </div>

      <!-- Tarjeta 3: Alquiler de Coches y Seguro Senior -->
      <div class="audit-card">
        <div class="audit-card-header">
          <span class="audit-card-title">🚗 Coches con Seguro Cero Franquicia</span>
          <span class="audit-status-badge">Protección Total</span>
        </div>
        <div class="audit-card-body">
          Las agencias seleccionadas (Avis, Hertz, Enterprise, Avance) <strong>admiten conductores de hasta 75 años sin suplemento</strong>. El presupuesto contempla el seguro máximo <em>SCDW / Cero Franquicia</em>, suprimiendo la retención de 800 € - 1.200 € en tarjeta de crédito y cubriendo chapa, lunas y bajos.
        </div>
        <div class="audit-recommendation-box">
          <strong>Consejo de Conducción:</strong> Alquilar coches compactos independientes en cada isla ahorra más de 400 € en billetes de embarque de ferris y evita complicadas maniobras en bodegas de barcos.
        </div>
      </div>

      <!-- Tarjeta 4: Puntualidad de Ferris y Viento Meltemi -->
      <div class="audit-card">
        <div class="audit-card-header">
          <span class="audit-card-title">⛴️ Ferris & Viento Meltemi</span>
          <span class="audit-status-badge">Logística Segura</span>
        </div>
        <div class="audit-card-body">
          Los buques de <strong>Blue Star Ferries</strong> tienen una puntualidad superior al 95% y estabilidad casi total ante oleaje. Los catamaranes de <strong>SeaJets</strong> ahorran tiempo entre Naxos y Milos, pero en días de viento norte fuerte pueden registrar retrasos de 30 minutos.
        </div>
        <div class="audit-recommendation-box">
          <strong>Climatología:</strong> Si sopla viento del norte (Meltemi), elegid las playas de la costa sur (como Plaka en Naxos, Firiplaka en Milos o Lindos en Rodas), que permanecen en calma total.
        </div>
      </div>

      <!-- Tarjeta 5: Vuelo Multidestino Open-Jaw -->
      <div class="audit-card">
        <div class="audit-card-header">
          <span class="audit-card-title">✈️ Salida Directa desde Rodas</span>
          <span class="audit-status-badge">Optimización Clave</span>
        </div>
        <div class="audit-card-body">
          Volver a Madrid directamente desde Rodas vía Atenas con Aegean Airlines elimina el vuelo interno de retroceso a Mykonos, ahorra dinero y <strong>gana 2 días limpios</strong> para disfrutar de 4 noches completas en Rodas.
        </div>
        <div class="audit-recommendation-box">
          <strong>Equipaje:</strong> Al viajar con billete Star Alliance (Aegean), las maletas se facturan en Rodas (RHO) y viajan directamente hasta Madrid-Barajas T2.
        </div>
      </div>

      <!-- Tarjeta 6: Accesibilidad Física y Calzado -->
      <div class="audit-card">
        <div class="audit-card-header">
          <span class="audit-card-title">👟 Accesibilidad y Calzado</span>
          <span class="audit-status-badge">Confort Senior</span>
        </div>
        <div class="audit-card-body">
          Los yacimientos arqueológicos de la Antigua Grecia cuentan con suelos de piedra y mármol pulidos por milenios de pisadas. En Lindos la subida tiene un desnivel de +116 metros con escalones irregulares. Se recomienda encarecidamente utilizar <strong>calzado deportivo cerrado con suela antideslizante</strong> y bastón ligero de apoyo si se desea.
        </div>
        <div class="audit-recommendation-box">
          <strong>Alojamiento en Rodas:</strong> Old Town Nest está en zona peatonal (sin parking propio y posibles escalones). Por solo <strong>+12 € en 4 noches</strong>, <strong>Semiramis City Hotel 4★</strong> ofrece ascensor, parking gratis y desayuno buffet.
        </div>
      </div>
    </div>

    <!-- SECCIÓN 6.2: MATRIZ JUSTIFICADA DE DÍAS POR ISLA -->
    <div class="table-card-wrapper" id="audit-days-matrix" style="margin-top: 2.5rem; border: 2px solid #0284c7; box-shadow: var(--shadow-md);">
      <div class="table-view-header" style="background: linear-gradient(135deg, #0f172a 0%, #1e3a8a 100%); color: #ffffff; padding: 1.25rem 1.5rem; border-radius: var(--radius-md) var(--radius-md) 0 0; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 1rem;">
        <div>
          <div style="display: flex; align-items: center; gap: 0.6rem; margin-bottom: 0.35rem;">
            <span style="background: #38bdf8; color: #0f172a; font-size: 0.72rem; font-weight: 800; padding: 0.2rem 0.55rem; border-radius: var(--radius-full); text-transform: uppercase;">Apartado 6.2 Auditoría</span>
            <span style="color: #93c5fd; font-size: 0.85rem; font-weight: 600;">Planificación Estratégica & Racionalidad</span>
          </div>
          <h3 style="color: #ffffff; font-size: 1.25rem; margin: 0; font-family: 'Outfit', sans-serif;">🗺️ Matriz Justificada de Días por Isla</h3>
          <p style="color: #cbd5e1; font-size: 0.86rem; margin: 0.35rem 0 0 0;">Justificación exhaustiva del número de jornadas en cada destino según su patrimonio de la Grecia Antigua, playas, excursiones marítimas y ritmo senior sin prisas.</p>
        </div>
        <div class="table-view-toggle">
          <button type="button" class="btn-toggle-view" data-view="cards" title="Ver en tarjetas apiladas" style="color: #ffffff; border-color: rgba(255,255,255,0.4);">📱 Tarjetas</button>
          <button type="button" class="btn-toggle-view" data-view="table" title="Ver en tabla tradicional" style="color: #ffffff; border-color: rgba(255,255,255,0.4);">📊 Tabla</button>
        </div>
      </div>

      <div class="table-responsive">
        <table class="data-table">
          <thead>
            <tr>
              <th style="min-width: 140px;">Isla / Destino</th>
              <th style="min-width: 110px; text-align: center;">Días / Noches</th>
              <th style="min-width: 220px;">Monumentos y Arqueología</th>
              <th style="min-width: 190px;">Playas y Relax</th>
              <th style="min-width: 190px;">Excursiones y Actividades</th>
              <th style="min-width: 260px;">¿Por qué este número de días? (Justificación)</th>
            </tr>
          </thead>
          <tbody>
            ${(ITINERARY_DATA.daysJustification || []).map(item => `
              <tr>
                <td data-label="Isla" class="cell-primary">
                  <strong>🏝️ ${item.island}</strong>
                </td>
                <td data-label="Estancia" style="text-align: center;">
                  <span class="audit-status-badge" style="background: rgba(2,132,199,0.12); color: #0284c7; border-color: #38bdf8; font-weight: 800;">
                    ${item.badge}
                  </span>
                </td>
                <td data-label="Monumentos y Arqueología" style="font-size: 0.88rem; line-height: 1.5;">
                  ${item.monuments}
                </td>
                <td data-label="Playas y Relax" style="font-size: 0.88rem; line-height: 1.5;">
                  ${item.beaches}
                </td>
                <td data-label="Excursiones y Actividades" style="font-size: 0.88rem; line-height: 1.5;">
                  ${item.activities}
                </td>
                <td data-label="¿Por qué estos días?" style="font-size: 0.86rem; color: #334155; line-height: 1.5; background: #f8fafc;">
                  <strong>Justificación:</strong> ${item.whyDays}
                </td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      </div>
      <div class="table-scroll-hint">⇄ Desliza horizontalmente la tabla para ver todas las columnas</div>
    </div>

    <!-- SECCIÓN 12: ALTERNATIVAS PARA MEJORAR EL VIAJE -->
    <div style="margin-top: 2.75rem;" id="audit-alternativas">
      <div style="display:flex;align-items:center;gap:0.75rem;margin-bottom:1.5rem;padding-bottom:0.75rem;border-bottom:2px solid var(--color-border);">
        <span style="font-size:1.8rem;">🌟</span>
        <div>
          <h3 style="font-size:1.4rem;font-weight:700;color:var(--color-primary);margin:0;">12. Alternativas para Mejorar el Viaje</h3>
          <p style="margin:0;font-size:0.88rem;color:var(--color-text-muted);">Cinco propuestas de alto valor para enriquecer o personalizar el equilibrio entre arqueología, gastronomía y paisajes naturales.</p>
        </div>
      </div>

      <div class="audit-grid">
        <!-- Alternativa A: Sifnos -->
        <div class="audit-card" id="alt-card-A">
          <div class="audit-card-header">
            <span class="audit-card-title">🍷 Alternativa A: Añadir Sifnos en lugar de 1 noche de Syros</span>
            <span class="audit-status-badge" style="background:#fef3c7;color:#92400e;">+45–90 € (2 pax)</span>
          </div>
          <div class="audit-card-body">
            <strong>Sifnos</strong> (entre Syros y Paros) destaca por la gastronomía más aclamada de las Cícladas, alfarería artesanal y el Monasterio de Chrissopigi sobre el mar.
          </div>
          <div class="audit-recommendation-box">
            <strong>Veredicto Senior:</strong> Implica añadir otro cambio de hotel con solo 1 noche en Syros y 1 en Sifnos. Mejor dejar Sifnos para otro viaje.
          </div>
        </div>

        <!-- Alternativa B: Bodrum Turquía -->
        <div class="audit-card" id="alt-card-B">
          <div class="audit-card-header">
            <span class="audit-card-title">🛳️ Alternativa B: Excursión a Bodrum (Turquía) desde Kos</span>
            <span class="audit-status-badge" style="background:#e0e7ff;color:#3730a3;">+130–165 € (2 pax)</span>
          </div>
          <div class="audit-card-body">
            Ferry Kos ↔ Bodrum (25–35 min, <strong>~35–48 €/pax I/V</strong>). Incluye el <strong>Castillo de San Pedro / Museo de Arqueología Submarina</strong> (<strong>22 €</strong> desde abril 2027; Sala Serçe Limanı +6 €) y el <strong>Mausoleo de Halicarnaso</strong> (<strong>5 €</strong> desde abril 2027).
          </div>
          <div class="audit-recommendation-box" style="background:#fff1f2;border-color:#fecdd3;color:#9f1239;">
            ⚠️ <strong>Requisito:</strong> Obligatorio <strong>PASAPORTE español en vigor</strong> (mín. 6 meses; sin visado hasta 90 días). El DNI NO sirve.
          </div>
        </div>

        <!-- Alternativa C: Prasonisi + Monte Ataviros -->
        <div class="audit-card" id="alt-card-C">
          <div class="audit-card-header">
            <span class="audit-card-title">🏖️ Alternativa C: Prasonisi + Monte Ataviros (Día 21)</span>
            <span class="audit-status-badge" style="background:#dcfce7;color:#166534;">+~10 € gasolina</span>
          </div>
          <div class="audit-card-body">
            <strong>Prasonisi</strong> (istmo de arena llana donde se encuentran el Mediterráneo y el Egeo) y el <strong>Monte Ataviros</strong> (1.215 m, templo arcaico de Zeus Atabirio) antes de Embonas. Añade ~50 km y 1h.
          </div>
          <div class="audit-recommendation-box">
            <strong>Nota Senior:</strong> Prasonisi es muy llana y accesible; la subida a la cumbre de Ataviros es estrecha y con curvas.
          </div>
        </div>

        <!-- Alternativa D: Nisyros -->
        <div class="audit-card" id="alt-card-D">
          <div class="audit-card-header">
            <span class="audit-card-title">🌋 Alternativa D: Volcán activo de Nisyros (cráter Stefanos)</span>
            <span class="audit-status-badge" style="background:#fee2e2;color:#991b1b;">+55–85 € (2 pax)</span>
          </div>
          <div class="audit-card-body">
            Ferry desde Kos/Kardamena (30–40 min, <strong>~20–25 €/pax I/V</strong>) + acceso al <strong>cráter Stefanos</strong> (<strong>~3–5 €/pax</strong>), con fumarolas activas y el pueblo blanco de Mandraki.
          </div>
          <div class="audit-recommendation-box">
            <strong>Nota Senior:</strong> Calor y olor a azufre en el cráter; no recomendable si hay asma, problemas respiratorios o poca estabilidad.
          </div>
        </div>

        <!-- Alternativa E: Termas de Kallithea + Siete Manantiales (Epta Piges) -->
        <div class="audit-card" id="alt-card-E">
          <div class="audit-card-header">
            <span class="audit-card-title">🏛️ Alternativa E: Termas de Kallithea + Siete Manantiales (Epta Piges)</span>
            <span class="audit-status-badge" style="background:#f3e8ff;color:#6b21a8;">Kallithea 5 € / Epta Piges GRATIS</span>
          </div>
          <div class="audit-card-body">
            <em>Corrección v1 → v2:</em> En la v1 figuraba la inexistente «Cueva de las Siete Doncellas»; el paraje real cerca de Faliraki/Kolymbia es <strong>Siete Manantiales (<em>Epta Piges</em>)</strong> — <strong>GRATIS</strong> (parking gratis), pinar, lago y túnel de 186 m. Combinable con <strong>Kallithea Springs</strong> (<strong>5 €/pax</strong>, mayo–octubre).
          </div>
          <div class="audit-recommendation-box">
            <strong>Nota Senior:</strong> El túnel de <em>Epta Piges</em> es oscuro y tiene agua fría hasta el tobillo; hay <strong>sendero exterior gratuito</strong> que evita el túnel.
          </div>
        </div>
      </div>
    </div>

    <!-- SECCIÓN: DIRECTORIO DE RECURSOS Y WEBS OFICIALES -->
    <div style="margin-top: 3rem;" id="audit-recursos">
      <div style="display:flex;align-items:center;gap:0.75rem;margin-bottom:1.5rem;padding-bottom:0.75rem;border-bottom:2px solid var(--color-border);">
        <span style="font-size:1.8rem;">🌐</span>
        <div>
          <h3 style="font-size:1.4rem;font-weight:700;color:var(--color-primary);margin:0;">Directorio de Webs y Recursos Oficiales de Reserva</h3>
          <p style="margin:0;font-size:0.88rem;color:var(--color-text-muted);">Enlaces directos a aerolíneas, navieras, Booking, rent-a-car con cobertura SCDW, entradas oficiales ODAP y meteorología marina.</p>
        </div>
      </div>

      <div class="audit-grid">
        <!-- Vuelos -->
        <div class="audit-card">
          <div class="audit-card-header">
            <span class="audit-card-title">✈️ Aerolíneas y Vuelos</span>
            <span class="audit-status-badge" style="background:#e0f2fe;color:#0369a1;">Vuelos I/V + Doméstico</span>
          </div>
          <div class="audit-card-body" style="padding:0.75rem 1rem;">
            <ul style="list-style:none;padding:0;margin:0;display:flex;flex-direction:column;gap:0.6rem;font-size:0.86rem;">
              <li><strong><a href="https://www.iberiaexpress.com/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Iberia Express ➔</a></strong> Vuelo directo Madrid (MAD) ➔ Mykonos (JMK) Día 1.</li>
              <li><strong><a href="https://en.aegeanair.com/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Aegean Airlines ➔</a></strong> Milos ➔ Kos (vía Atenas, Día 15) y Rodas ➔ Madrid (vía Atenas, Día 22).</li>
              <li><strong><a href="https://www.skyscanner.es/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Skyscanner España ➔</a></strong> Monitorización de tarifas y alertas de vuelos.</li>
              <li><strong><a href="https://www.google.com/travel/flights" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Google Flights ➔</a></strong> Seguimiento de puntualidad y estado de conexiones.</li>
            </ul>
          </div>
        </div>

        <!-- Navieras y Ferris -->
        <div class="audit-card">
          <div class="audit-card-header">
            <span class="audit-card-title">⛴️ Navieras y Ferris</span>
            <span class="audit-status-badge" style="background:#e0e7ff;color:#3730a3;">7 Travesías Marítimas</span>
          </div>
          <div class="audit-card-body" style="padding:0.75rem 1rem;">
            <ul style="list-style:none;padding:0;margin:0;display:flex;flex-direction:column;gap:0.6rem;font-size:0.86rem;">
              <li><strong><a href="https://www.seajets.com/es" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">SeaJets ➔</a></strong> Catamaranes rápidos: Mykonos ➔ Syros y Naxos ➔ Milos.</li>
              <li><strong><a href="https://www.bluestarferries.com/es-es" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Blue Star Ferries ➔</a></strong> Buques convencionales: Syros ➔ Paros y Paros ➔ Naxos.</li>
              <li><strong><a href="https://www.12ne.gr/en/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Dodekanisos Seaways ➔</a></strong> Catamarán Dodecaneso: Kos ➔ Rodas.</li>
              <li><strong><a href="https://delostours.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Delos Tours ➔</a></strong> Barco oficial para la excursión Mykonos ↔ Delos UNESCO.</li>
              <li><strong><a href="https://www.ferryhopper.com/es/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Ferryhopper ➔</a></strong> Emisión de e-tickets y Ferry Tracker en tiempo real.</li>
            </ul>
          </div>
        </div>

        <!-- Alojamientos Booking -->
        <div class="audit-card">
          <div class="audit-card-header">
            <span class="audit-card-title">🏨 Alojamientos Seleccionados</span>
            <span class="audit-status-badge" style="background:#dcfce7;color:#166534;">7 Bases >9,0 Booking</span>
          </div>
          <div class="audit-card-body" style="padding:0.75rem 1rem;">
            <ul style="list-style:none;padding:0;margin:0;display:flex;flex-direction:column;gap:0.5rem;font-size:0.84rem;">
              <li><strong>Mykonos:</strong> <a href="https://www.booking.com/hotel/gr/alexandra-suites-tourlos.es.html" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Alexandra Suites (Tourlos) ➔</a></li>
              <li><strong>Syros:</strong> <a href="https://www.booking.com/hotel/gr/avalon-luxury-suites-ermoupoli.es.html" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">AVALON Luxury Suites (Ermoupoli) ➔</a></li>
              <li><strong>Paros:</strong> <a href="https://www.booking.com/hotel/gr/zoumis-residence.es.html" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Zoumis Residence (Naoussa) ➔</a></li>
              <li><strong>Naxos:</strong> <a href="https://www.booking.com/hotel/gr/galazia-apartments-naxos-chora.es.html" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Galazia Apartments (Chora) ➔</a></li>
              <li><strong>Milos:</strong> <a href="https://www.booking.com/hotel/gr/anais-milos-suites.es.html" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Anais Milos Suites (Adamas) ➔</a></li>
              <li><strong>Kos:</strong> <a href="https://www.booking.com/hotel/gr/orpheus-studios-kos.es.html" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Orpheus Studios (Kos Town) ➔</a></li>
              <li><strong>Rodas:</strong> <a href="https://www.booking.com/hotel/gr/old-town-nest.es.html" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Old Town Nest (Ciudad Medieval) ➔</a></li>
            </ul>
          </div>
        </div>

        <!-- Coches de Alquiler -->
        <div class="audit-card">
          <div class="audit-card-header">
            <span class="audit-card-title">🚗 Coches con Seguro SCDW</span>
            <span class="audit-status-badge" style="background:#fef3c7;color:#92400e;">Cero Franquicia / Senior OK</span>
          </div>
          <div class="audit-card-body" style="padding:0.75rem 1rem;">
            <ul style="list-style:none;padding:0;margin:0;display:flex;flex-direction:column;gap:0.6rem;font-size:0.86rem;">
              <li><strong><a href="https://www.avis.es/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Avis Grecia ➔</a></strong> Bases en Mykonos, Paros y Rodas.</li>
              <li><strong><a href="https://www.hertz.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Hertz Grecia ➔</a></strong> Puerto de Ermoupoli (Syros).</li>
              <li><strong><a href="https://www.enterprise.es/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Enterprise Grecia ➔</a></strong> Puerto de Naxos y Aeropuerto de Kos.</li>
              <li><strong><a href="https://www.avance.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Avance Car Rental ➔</a></strong> Puerto de Adamas (Milos).</li>
            </ul>
          </div>
        </div>

        <!-- Monumentos y Cultura -->
        <div class="audit-card">
          <div class="audit-card-header">
            <span class="audit-card-title">🏛️ Entradas Oficiales y Cultura</span>
            <span class="audit-status-badge" style="background:#fee2e2;color:#991b1b;">50% Dto. Senior UE</span>
          </div>
          <div class="audit-card-body" style="padding:0.75rem 1rem;">
            <ul style="list-style:none;padding:0;margin:0;display:flex;flex-direction:column;gap:0.6rem;font-size:0.86rem;">
              <li><strong><a href="https://tickets.hh.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Hellenic Heritage e-Ticket (ODAP) ➔</a></strong> Portal oficial único (sustituye hhticket.gr). 50% UE 65+ hasta el 31 mayo; tarifa general desde el 1 junio.</li>
              <li><strong><a href="http://odysseus.culture.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Portal Odysseus (Min. Cultura) ➔</a></strong> Planos, horarios y fichas de yacimientos.</li>
              <li><strong><a href="https://ekatontapyliani.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Panagia Ekatontapiliani ➔</a></strong> Templo paleocristiano del siglo IV en Paros.</li>
              <li><strong><a href="https://antiparos.com/cave-of-antiparos/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Cueva de Antíparos ➔</a></strong> Horarios de acceso a la cueva kárstica.</li>
            </ul>
          </div>
        </div>

        <!-- Meteorología y Cartografía -->
        <div class="audit-card">
          <div class="audit-card-header">
            <span class="audit-card-title">🌊 Cartografía, Viento y Mar</span>
            <span class="audit-status-badge" style="background:#f3e8ff;color:#6b21a8;">Meltemi & Olas</span>
          </div>
          <div class="audit-card-body" style="padding:0.75rem 1rem;">
            <ul style="list-style:none;padding:0;margin:0;display:flex;flex-direction:column;gap:0.6rem;font-size:0.86rem;">
              <li><strong><a href="https://poseidon.hcmr.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Poseidon Weather System ➔</a></strong> Predicción oficial de oleaje y viento en el Egeo.</li>
              <li><strong><a href="https://www.meteo.gr/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Meteo.gr ➔</a></strong> Previsión del viento Meltemi y temperaturas insulares.</li>
              <li><strong><a href="https://www.google.com/maps" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">Google Maps ➔</a></strong> Navegación por carreteras y calas insulares.</li>
              <li><strong><a href="https://www.openstreetmap.org/" target="_blank" rel="noopener noreferrer" style="color:var(--color-primary);text-decoration:underline;">OpenStreetMap ➔</a></strong> Senderismo cicládico y cartografía libre de la app.</li>
            </ul>
          </div>
        </div>
      </div>
    </div>
  `;

  container.innerHTML = html;
  initTableViewToggles(container);
}

/**
 * Control del selector de modo de vista para tablas (Tarjetas apiladas vs Tabla completa)
 */
function initTableViewToggles(container) {
  const isMobile = window.innerWidth <= 768;
  const currentMode = AppState.tableViewMode || (isMobile ? 'cards' : 'table');

  container.querySelectorAll('.table-card-wrapper').forEach(wrapper => {
    const tableResp = wrapper.querySelector('.table-responsive');
    const toggleBtns = wrapper.querySelectorAll('.btn-toggle-view');
    const scrollHint = wrapper.querySelector('.table-scroll-hint');
    if (!tableResp) return;

    // Aplicar modo actual
    tableResp.classList.remove('mode-cards', 'mode-table');
    tableResp.classList.add(`mode-${currentMode}`);

    if (scrollHint) {
      scrollHint.classList.toggle('visible', currentMode === 'table');
    }

    toggleBtns.forEach(btn => {
      btn.classList.toggle('active', btn.dataset.view === currentMode);
      btn.addEventListener('click', (e) => {
        e.preventDefault();
        const viewMode = btn.dataset.view;
        AppState.tableViewMode = viewMode;

        // Actualizar todos los conmutadores en la vista activa
        container.querySelectorAll('.table-card-wrapper').forEach(w => {
          const tr = w.querySelector('.table-responsive');
          const sh = w.querySelector('.table-scroll-hint');
          const btns = w.querySelectorAll('.btn-toggle-view');
          if (tr) {
            tr.classList.remove('mode-cards', 'mode-table');
            tr.classList.add(`mode-${viewMode}`);
          }
          if (sh) {
            sh.classList.toggle('visible', viewMode === 'table');
          }
          btns.forEach(b => b.classList.toggle('active', b.dataset.view === viewMode));
        });
      });
    });
  });
}

/* ==========================================================================
   UTILIDADES: MAPAS LEAFLET Y MARCADORES
   ========================================================================== */
function initLeafletMap(containerId, center, zoom, waypoints, routeCoords) {
  const mapElem = document.getElementById(containerId);
  if (!mapElem || typeof L === 'undefined') return;

  // Crear mapa
  const map = L.map(containerId, {
    center: center,
    zoom: zoom,
    scrollWheelZoom: false
  });

  AppState.activeMap = map;

  // Capas de mapas 100% compatibles con ejecución local (file:///) SIN bloqueos y SIN API Key
  // Capa 1: Google Maps Callejero Oficial (en español)
  const googleStreets = L.tileLayer('https://mt{s}.google.com/vt/lyrs=m&hl=es&x={x}&y={y}&z={z}', {
    subdomains: ['0', '1', '2', '3'],
    maxZoom: 20,
    attribution: '&copy; Google Maps'
  });

  // Capa 2: Google Maps Satélite / Híbrido con carreteras
  const googleHybrid = L.tileLayer('https://mt{s}.google.com/vt/lyrs=y&hl=es&x={x}&y={y}&z={z}', {
    subdomains: ['0', '1', '2', '3'],
    maxZoom: 20,
    attribution: '&copy; Google Maps Satélite'
  });

  // Capa 3: Esri World Street Map (excelente alternativa mundial sin restricciones de origen)
  const esriStreet = L.tileLayer('https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}', {
    maxZoom: 19,
    attribution: '&copy; Esri &mdash; National Geographic, DeLorme, NAVTEQ'
  });

  // Activar Google Maps Callejero por defecto
  googleStreets.addTo(map);

  // Selector de capas en la esquina superior derecha
  const baseLayers = {
    "🗺️ Google Maps": googleStreets,
    "🛰️ Google Satélite": googleHybrid,
    "🧭 Esri Callejero": esriStreet
  };
  L.control.layers(baseLayers, null, { position: 'topright', collapsed: true }).addTo(map);

  // Iconos personalizados con emojis
  function createCustomIcon(type) {
    let emoji = "📍";
    let bg = "#0077b6";
    if (type === 'monument') { emoji = "🏛️"; bg = "#d97706"; }
    else if (type === 'beach') { emoji = "🏖️"; bg = "#0284c7"; }
    else if (type === 'hotel') { emoji = "🏨"; bg = "#16a34a"; }
    else if (type === 'port') { emoji = "⚓"; bg = "#2563eb"; }
    else if (type === 'airport') { emoji = "✈️"; bg = "#7c3aed"; }

    return L.divIcon({
      className: 'custom-leaflet-marker',
      html: `
        <div style="background:${bg};color:#ffffff;width:32px;height:32px;border-radius:50%;display:flex;align-items:center;justify-content:center;font-size:15px;box-shadow:0 2px 6px rgba(0,0,0,0.3);border:2px solid #ffffff;">
          ${emoji}
        </div>
      `,
      iconSize: [32, 32],
      iconAnchor: [16, 16],
      popupAnchor: [0, -16]
    });
  }

  // Añadir marcadores
  const bounds = [];
  if (waypoints && waypoints.length) {
    waypoints.forEach(wp => {
      const marker = L.marker(wp.coords, { icon: createCustomIcon(wp.type) }).addTo(map);
      marker.bindPopup(`
        <div style="font-family:'Outfit',sans-serif;font-weight:700;font-size:0.95rem;color:#0a2540;margin-bottom:2px;">
          ${wp.name}
        </div>
        <div style="font-size:0.8rem;color:#475569;">
          ${wp.desc || ''}
        </div>
      `);
      bounds.push(wp.coords);
    });
  }

  // Trazar línea de ruta
  if (routeCoords && routeCoords.length > 1) {
    L.polyline(routeCoords, {
      color: '#0077b6',
      weight: 4,
      opacity: 0.8,
      dashArray: '6, 6'
    }).addTo(map);

    routeCoords.forEach(c => bounds.push(c));
  }

  // Ajustar vista a todos los puntos
  if (bounds.length > 1) {
    map.fitBounds(bounds, { padding: [30, 30] });
  }

  // Forzar redibujado de Leaflet tras render inicial
  setTimeout(() => {
    map.invalidateSize();
  }, 250);
}
