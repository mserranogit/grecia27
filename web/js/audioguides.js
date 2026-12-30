/* ==========================================================================
   MÓDULO DE AUDIOGUÍAS — GRECIA 2027 (WEB)
   Carga los catálogos compartidos de /guias/catalogo_<isla>.json,
   gestiona el reproductor persistente inferior, el lector de guiones y
   los botones de escucha integrados en Monumentos, Islas y Días.
   ========================================================================== */

(function () {
  'use strict';

  const ISLAND_IDS = [
    'mykonos',
    'delos',
    'syros',
    'paros',
    'antiparos',
    'naxos',
    'koufonisia',
    'milos',
    'kimolos'
  ];

  const ISLAND_DISPLAY_TO_ID = {
    'Mykonos': 'mykonos',
    'Delos (UNESCO)': 'delos',
    'Delos': 'delos',
    'Syros': 'syros',
    'Paros': 'paros',
    'Antíparos': 'antiparos',
    'Antiparos': 'antiparos',
    'Naxos': 'naxos',
    'Koufonisia': 'koufonisia',
    'Milos': 'milos',
    'Kimolos': 'kimolos'
  };

  const SPEEDS = [0.9, 1, 1.15, 1.25];

  const state = {
    loaded: false,
    catalogs: [],           // Array de catálogos cargados
    tracks: [],             // Lista plana ordenada de todas las pistas
    tracksById: new Map(),
    tracksByMonument: new Map(),
    tracksByIsland: new Map(),
    filterIsland: 'all',
    searchText: '',
    currentTrackId: null,
    isPlaying: false,
    speedIdx: 1,
    audio: null,
    playerEl: null,
    modalEl: null,
    currentViewContainer: null
  };

  function normalizeText(str) {
    return (str || '')
      .toLowerCase()
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '');
  }

  function formatTime(sec) {
    if (!Number.isFinite(sec) || sec < 0) return '0:00';
    const total = Math.floor(sec);
    const m = Math.floor(total / 60);
    const s = total % 60;
    return `${m}:${String(s).padStart(2, '0')}`;
  }

  function formatMinutes(min) {
    if (!Number.isFinite(min)) return '—';
    return `${min.toFixed(1).replace('.', ',')} min`;
  }

  function formatSizeMB(bytes) {
    if (!Number.isFinite(bytes) || bytes <= 0) return '';
    return `${(bytes / 1024 / 1024).toFixed(1).replace('.', ',')} MB`;
  }

  function escapeHtml(str) {
    return String(str || '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function islandNameToId(name) {
    if (!name) return '';
    if (ISLAND_DISPLAY_TO_ID[name]) return ISLAND_DISPLAY_TO_ID[name];
    const norm = normalizeText(name);
    for (const id of ISLAND_IDS) {
      if (norm.includes(id)) return id;
    }
    return '';
  }

  async function loadCatalogs() {
    if (state.loaded) return state.catalogs;

    const v = '3.1.0';
    const results = await Promise.all(
      ISLAND_IDS.map(async (id) => {
        try {
          const resp = await fetch(`./guias/catalogo_${id}.json?v=${v}`, { cache: 'no-cache' });
          if (!resp.ok) return null;
          return await resp.json();
        } catch (_err) {
          return null;
        }
      })
    );

    state.catalogs = results.filter(Boolean);
    state.tracks = [];
    state.tracksById.clear();
    state.tracksByMonument.clear();
    state.tracksByIsland.clear();

    for (const cat of state.catalogs) {
      const enriched = (cat.tracks || []).map((t) => ({
        ...t,
        islandId: cat.islandId,
        islandName: cat.islandName,
        audioUrl: `./${t.audioPath}`,
        scriptUrl: `./${t.scriptPath}`
      }));
      state.tracksByIsland.set(cat.islandId, enriched);

      for (const tr of enriched) {
        state.tracks.push(tr);
        state.tracksById.set(tr.trackId, tr);
        if (tr.monumentId) {
          if (!state.tracksByMonument.has(tr.monumentId)) {
            state.tracksByMonument.set(tr.monumentId, []);
          }
          state.tracksByMonument.get(tr.monumentId).push(tr);
        }
      }
    }

    state.loaded = true;
    updateSidebarBadge();
    return state.catalogs;
  }

  function updateSidebarBadge() {
    const badge = document.getElementById('audioguides-nav-badge');
    if (badge) {
      if (state.tracks.length > 0) {
        badge.textContent = `${state.tracks.length} audios`;
      } else {
        badge.textContent = 'Próx.';
      }
    }
  }

  function getTotalStats() {
    const totalTracks = state.tracks.length;
    const totalSeconds = state.tracks.reduce((acc, t) => acc + (t.durationSeconds || (t.estimatedMinutes || 0) * 60), 0);
    const totalBytes = state.tracks.reduce((acc, t) => acc + (t.sizeBytes || 0), 0);
    return {
      totalTracks,
      totalMinutes: totalSeconds / 60,
      totalBytes,
      totalIslands: state.catalogs.length
    };
  }

  function ensureAudioElement() {
    if (state.audio) return state.audio;
    const audio = new Audio();
    audio.preload = 'metadata';

    audio.addEventListener('timeupdate', updatePlayerProgress);
    audio.addEventListener('loadedmetadata', updatePlayerProgress);
    audio.addEventListener('play', () => {
      state.isPlaying = true;
      syncPlayButtons();
    });
    audio.addEventListener('pause', () => {
      state.isPlaying = false;
      syncPlayButtons();
    });
    audio.addEventListener('ended', () => {
      state.isPlaying = false;
      syncPlayButtons();
      playNext(true);
    });
    audio.addEventListener('error', () => {
      state.isPlaying = false;
      syncPlayButtons();
      const errEl = state.playerEl && state.playerEl.querySelector('.ag-player-meta');
      if (errEl) errEl.textContent = 'No se pudo cargar el archivo de audio en este entorno.';
    });

    state.audio = audio;
    return audio;
  }

  function ensureMiniPlayer() {
    if (state.playerEl) return state.playerEl;

    const el = document.createElement('div');
    el.id = 'audio-mini-player';
    el.className = 'ag-mini-player hidden';
    el.setAttribute('role', 'region');
    el.setAttribute('aria-label', 'Reproductor de audioguía');
    el.innerHTML = `
      <div class="ag-player-inner">
        <div class="ag-player-info">
          <div class="ag-player-badge">🎧</div>
          <div class="ag-player-text">
            <div class="ag-player-title" id="ag-p-title">—</div>
            <div class="ag-player-meta" id="ag-p-meta">—</div>
          </div>
        </div>

        <div class="ag-player-controls">
          <button type="button" class="ag-ctrl-btn" id="ag-btn-prev" title="Pista anterior" aria-label="Pista anterior">⏮</button>
          <button type="button" class="ag-ctrl-btn ag-ctrl-skip" id="ag-btn-back15" title="Retroceder 15 segundos" aria-label="Retroceder 15 segundos">-15s</button>
          <button type="button" class="ag-ctrl-btn ag-ctrl-play" id="ag-btn-play" title="Reproducir / Pausar" aria-label="Reproducir o pausar">▶</button>
          <button type="button" class="ag-ctrl-btn ag-ctrl-skip" id="ag-btn-fwd15" title="Avanzar 15 segundos" aria-label="Avanzar 15 segundos">+15s</button>
          <button type="button" class="ag-ctrl-btn" id="ag-btn-next" title="Pista siguiente" aria-label="Pista siguiente">⏭</button>
        </div>

        <div class="ag-player-timeline">
          <span class="ag-time" id="ag-t-cur">0:00</span>
          <input type="range" id="ag-seek" class="ag-seek" min="0" max="100" value="0" step="0.1" aria-label="Progreso de reproducción">
          <span class="ag-time" id="ag-t-dur">0:00</span>
        </div>

        <div class="ag-player-actions">
          <button type="button" class="ag-chip-btn" id="ag-btn-speed" title="Velocidad de reproducción">1×</button>
          <button type="button" class="ag-chip-btn" id="ag-btn-script" title="Leer guion de narración">📄 Guion</button>
          <button type="button" class="ag-ctrl-btn ag-ctrl-close" id="ag-btn-close" title="Cerrar reproductor" aria-label="Cerrar reproductor">✕</button>
        </div>
      </div>
    `;

    document.body.appendChild(el);

    el.querySelector('#ag-btn-play').addEventListener('click', () => {
      const audio = ensureAudioElement();
      if (!state.currentTrackId) return;
      if (audio.paused) {
        audio.play().catch(() => {});
      } else {
        audio.pause();
      }
    });

    el.querySelector('#ag-btn-prev').addEventListener('click', () => playPrev());
    el.querySelector('#ag-btn-next').addEventListener('click', () => playNext(false));
    el.querySelector('#ag-btn-back15').addEventListener('click', () => {
      const audio = ensureAudioElement();
      audio.currentTime = Math.max(0, (audio.currentTime || 0) - 15);
    });
    el.querySelector('#ag-btn-fwd15').addEventListener('click', () => {
      const audio = ensureAudioElement();
      if (Number.isFinite(audio.duration)) {
        audio.currentTime = Math.min(audio.duration, (audio.currentTime || 0) + 15);
      }
    });

    const seek = el.querySelector('#ag-seek');
    seek.addEventListener('input', () => {
      const audio = ensureAudioElement();
      if (Number.isFinite(audio.duration) && audio.duration > 0) {
        audio.currentTime = (parseFloat(seek.value) / 100) * audio.duration;
      }
    });

    el.querySelector('#ag-btn-speed').addEventListener('click', () => {
      state.speedIdx = (state.speedIdx + 1) % SPEEDS.length;
      const spd = SPEEDS[state.speedIdx];
      ensureAudioElement().playbackRate = spd;
      el.querySelector('#ag-btn-speed').textContent = `${spd}×`;
    });

    el.querySelector('#ag-btn-script').addEventListener('click', () => {
      if (state.currentTrackId) openScriptModal(state.currentTrackId);
    });

    el.querySelector('#ag-btn-close').addEventListener('click', closePlayer);

    state.playerEl = el;
    return el;
  }

  function updatePlayerProgress() {
    if (!state.playerEl || !state.audio) return;
    const cur = state.audio.currentTime || 0;
    const dur = state.audio.duration || 0;
    const curEl = state.playerEl.querySelector('#ag-t-cur');
    const durEl = state.playerEl.querySelector('#ag-t-dur');
    const seekEl = state.playerEl.querySelector('#ag-seek');
    if (curEl) curEl.textContent = formatTime(cur);
    if (durEl) durEl.textContent = formatTime(dur);
    if (seekEl && dur > 0) {
      seekEl.value = ((cur / dur) * 100).toFixed(2);
    }
  }

  function syncPlayButtons() {
    if (state.playerEl) {
      const playBtn = state.playerEl.querySelector('#ag-btn-play');
      if (playBtn) {
        playBtn.textContent = state.isPlaying ? '⏸' : '▶';
      }
    }

    document.querySelectorAll('[data-ag-track]').forEach((btn) => {
      const id = btn.getAttribute('data-ag-track');
      const isCurrent = id === state.currentTrackId;
      const activePlaying = isCurrent && state.isPlaying;
      btn.classList.toggle('is-playing', activePlaying);
      btn.classList.toggle('is-current', isCurrent);

      const iconSpan = btn.querySelector('.ag-btn-icon');
      const labelSpan = btn.querySelector('.ag-btn-label');
      if (iconSpan) iconSpan.textContent = activePlaying ? '⏸' : '🎧';
      if (labelSpan && btn.hasAttribute('data-ag-default-label')) {
        labelSpan.textContent = activePlaying
          ? 'Pausar'
          : btn.getAttribute('data-ag-default-label');
      }
    });
  }

  function playTrack(trackId) {
    const track = state.tracksById.get(trackId);
    if (!track) return;

    const audio = ensureAudioElement();
    const player = ensureMiniPlayer();

    if (state.currentTrackId === trackId) {
      if (audio.paused) {
        audio.play().catch(() => {});
      } else {
        audio.pause();
      }
      return;
    }

    state.currentTrackId = trackId;
    audio.src = track.audioUrl;
    audio.playbackRate = SPEEDS[state.speedIdx];
    audio.currentTime = 0;

    player.classList.remove('hidden');
    document.body.classList.add('has-audio-player');

    player.querySelector('#ag-p-title').textContent = track.title;
    const durLabel = track.durationSeconds ? formatTime(track.durationSeconds) : formatMinutes(track.estimatedMinutes);
    const dayLabel = (track.dayNumbers || []).length ? `Día ${track.dayNumbers.join(', ')}` : '';
    player.querySelector('#ag-p-meta').textContent = [track.islandName, dayLabel, durLabel].filter(Boolean).join(' • ');

    audio.play().catch(() => {});
    syncPlayButtons();
  }

  function playNext(autoOnlySameIsland = false) {
    if (!state.tracks.length) return;
    const idx = state.tracks.findIndex((t) => t.trackId === state.currentTrackId);
    if (idx < 0 || idx >= state.tracks.length - 1) return;
    const next = state.tracks[idx + 1];
    if (autoOnlySameIsland && state.tracks[idx] && next.islandId !== state.tracks[idx].islandId) {
      return;
    }
    playTrack(next.trackId);
  }

  function playPrev() {
    if (!state.tracks.length) return;
    const idx = state.tracks.findIndex((t) => t.trackId === state.currentTrackId);
    if (idx <= 0) {
      if (state.audio) state.audio.currentTime = 0;
      return;
    }
    playTrack(state.tracks[idx - 1].trackId);
  }

  function closePlayer() {
    if (state.audio) {
      state.audio.pause();
      state.audio.src = '';
    }
    state.currentTrackId = null;
    state.isPlaying = false;
    if (state.playerEl) state.playerEl.classList.add('hidden');
    document.body.classList.remove('has-audio-player');
    syncPlayButtons();
  }

  async function openScriptModal(trackId) {
    const track = state.tracksById.get(trackId);
    if (!track) return;

    if (!state.modalEl) {
      const m = document.createElement('div');
      m.className = 'ag-modal-overlay';
      m.innerHTML = `
        <div class="ag-modal" role="dialog" aria-modal="true" aria-labelledby="ag-modal-title">
          <div class="ag-modal-header">
            <div>
              <div class="ag-modal-eyebrow" id="ag-modal-eyebrow">—</div>
              <h3 id="ag-modal-title">—</h3>
            </div>
            <button type="button" class="ag-modal-close" aria-label="Cerrar guion">✕</button>
          </div>
          <div class="ag-modal-body" id="ag-modal-body">Cargando guion…</div>
          <div class="ag-modal-footer">
            <button type="button" class="ag-inline-btn" id="ag-modal-play">
              <span class="ag-btn-icon">🎧</span>
              <span class="ag-btn-label">Escuchar audio</span>
            </button>
          </div>
        </div>
      `;
      m.addEventListener('click', (e) => {
        if (e.target === m || e.target.closest('.ag-modal-close')) {
          m.classList.remove('open');
        }
      });
      document.body.appendChild(m);
      state.modalEl = m;
    }

    const modal = state.modalEl;
    modal.querySelector('#ag-modal-eyebrow').textContent = `${track.islandName} • ${track.type === 'history' ? 'Historia general' : 'Audioguía de monumento'}`;
    modal.querySelector('#ag-modal-title').textContent = track.title;
    modal.querySelector('#ag-modal-body').innerHTML = '<p style="color:var(--color-text-muted);">Cargando guion de narración…</p>';

    const modalPlayBtn = modal.querySelector('#ag-modal-play');
    modalPlayBtn.setAttribute('data-ag-track', track.trackId);
    modalPlayBtn.setAttribute('data-ag-default-label', 'Escuchar audio');
    modalPlayBtn.onclick = () => playTrack(track.trackId);

    modal.classList.add('open');
    syncPlayButtons();

    try {
      const resp = await fetch(track.scriptUrl, { cache: 'no-cache' });
      if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
      const md = await resp.text();
      let bodyText = md;
      if (md.includes('## Guion de narración')) {
        bodyText = md.split('## Guion de narración')[1].split(/\n---\s*\n|\n##\s+/)[0].trim();
      }
      const paragraphs = bodyText
        .split(/\n{2,}/)
        .map((p) => `<p>${escapeHtml(p.replace(/\n/g, ' ').trim())}</p>`)
        .join('');
      modal.querySelector('#ag-modal-body').innerHTML = paragraphs;
    } catch (_err) {
      modal.querySelector('#ag-modal-body').innerHTML = '<p style="color:var(--color-coral);">No se pudo cargar el archivo de texto del guion.</p>';
    }
  }

  function getTracksForIsland(islandId) {
    return state.tracksByIsland.get(islandId) || [];
  }

  function getHistoryTrack(islandId) {
    return getTracksForIsland(islandId).find((t) => t.type === 'history') || null;
  }

  function getTracksForMonument(islandName, siteIndex) {
    const id = islandNameToId(islandName);
    if (!id) return [];
    const monId = `${id}_${siteIndex}`;
    return state.tracksByMonument.get(monId) || [];
  }

  function getTracksForDay(dayNum) {
    return state.tracks.filter((t) => Array.isArray(t.dayNumbers) && t.dayNumbers.includes(dayNum));
  }

  function renderMonumentAudioButtons(islandName, siteIndex) {
    const tracks = getTracksForMonument(islandName, siteIndex);
    if (!tracks.length) return '';

    return `
      <div class="ag-monument-row">
        ${tracks.map((tr) => {
          const isCurrent = state.currentTrackId === tr.trackId;
          const activePlaying = isCurrent && state.isPlaying;
          const dur = tr.durationSeconds ? formatTime(tr.durationSeconds) : formatMinutes(tr.estimatedMinutes);
          const partLabel = tr.part ? ` ${tr.part}` : '';
          const defaultLabel = `Audioguía${partLabel} (${dur})`;
          return `
            <button type="button" class="ag-inline-btn ${activePlaying ? 'is-playing' : ''}" data-ag-track="${escapeHtml(tr.trackId)}" data-ag-default-label="${escapeHtml(defaultLabel)}">
              <span class="ag-btn-icon">${activePlaying ? '⏸' : '🎧'}</span>
              <span class="ag-btn-label">${activePlaying ? 'Pausar' : escapeHtml(defaultLabel)}</span>
            </button>
          `;
        }).join('')}
        ${tracks.length === 1 ? `
          <button type="button" class="ag-ghost-btn" data-ag-script="${escapeHtml(tracks[0].trackId)}" title="Leer texto del guion">
            📄 Texto
          </button>
        ` : ''}
      </div>
    `;
  }

  function renderIslandHistoryBanner(islandId) {
    const ids = islandId === 'paros' ? ['paros', 'antiparos'] : [islandId];
    const tracks = ids.flatMap((id) => getTracksForIsland(id));
    if (!tracks.length) return '';
    const histories = ids
      .map((id) => getHistoryTrack(id))
      .filter(Boolean);
    const totalMin = tracks.reduce((sum, t) => sum + (t.durationSeconds || (t.estimatedMinutes || 0) * 60), 0) / 60;
    const bannerTitle = islandId === 'paros' ? 'Paros y Antíparos' : tracks[0].islandName;

    return `
      <div class="ag-island-banner">
        <div class="ag-island-banner-text">
          <div class="ag-island-banner-title">🎧 Audioguías de ${escapeHtml(bannerTitle)}</div>
          <div class="ag-island-banner-sub">${tracks.length} pistas en español • ${formatMinutes(totalMin)} totales</div>
        </div>
        <div class="ag-island-banner-actions">
          ${histories.map((history) => {
            const isPlaying = state.currentTrackId === history.trackId && state.isPlaying;
            const dur = history.durationSeconds ? formatTime(history.durationSeconds) : formatMinutes(history.estimatedMinutes);
            const label = islandId === 'paros'
              ? `Historia ${history.islandName} (${dur})`
              : `Historia general (${dur})`;
            return `
              <button type="button" class="ag-inline-btn ${isPlaying ? 'is-playing' : ''}" data-ag-track="${escapeHtml(history.trackId)}" data-ag-default-label="${escapeHtml(label)}">
                <span class="ag-btn-icon">${isPlaying ? '⏸' : '🎧'}</span>
                <span class="ag-btn-label">${isPlaying ? 'Pausar' : escapeHtml(label)}</span>
              </button>
            `;
          }).join('')}
          <button type="button" class="ag-ghost-btn" data-ag-goto-island="${escapeHtml(islandId)}">
            Ver todas →
          </button>
        </div>
      </div>
    `;
  }

  function renderDayAudioStrip(dayNum) {
    const tracks = getTracksForDay(dayNum);
    if (!tracks.length) return '';

    return `
      <div class="ag-day-strip">
        <div class="ag-day-strip-head">
          <span>🎧 <strong>Audioguías para el Día ${dayNum}</strong> (${tracks.length} pistas)</span>
          <button type="button" class="ag-ghost-btn" data-ag-goto-view="audioguides">Abrir biblioteca →</button>
        </div>
        <div class="ag-day-chips">
          ${tracks.map((tr) => {
            const activePlaying = state.currentTrackId === tr.trackId && state.isPlaying;
            const dur = tr.durationSeconds ? formatTime(tr.durationSeconds) : formatMinutes(tr.estimatedMinutes);
            const shortTitle = tr.type === 'history'
              ? `Historia · ${tr.islandName}`
              : `${tr.title.length > 36 ? tr.title.slice(0, 35) + '…' : tr.title}`;
            const label = `${shortTitle} (${dur})`;
            return `
              <button type="button" class="ag-day-chip ${activePlaying ? 'is-playing' : ''}" data-ag-track="${escapeHtml(tr.trackId)}" data-ag-default-label="${escapeHtml(label)}">
                <span class="ag-btn-icon">${activePlaying ? '⏸' : '🎧'}</span>
                <span class="ag-btn-label">${activePlaying ? 'Pausar' : escapeHtml(label)}</span>
              </button>
            `;
          }).join('')}
        </div>
      </div>
    `;
  }

  function bindAudioEvents(rootEl) {
    if (!rootEl) return;

    rootEl.querySelectorAll('[data-ag-track]').forEach((btn) => {
      if (btn.dataset.agBound === '1') return;
      btn.dataset.agBound = '1';
      btn.addEventListener('click', (e) => {
        e.preventDefault();
        e.stopPropagation();
        playTrack(btn.getAttribute('data-ag-track'));
      });
    });

    rootEl.querySelectorAll('[data-ag-script]').forEach((btn) => {
      if (btn.dataset.agBound === '1') return;
      btn.dataset.agBound = '1';
      btn.addEventListener('click', (e) => {
        e.preventDefault();
        e.stopPropagation();
        openScriptModal(btn.getAttribute('data-ag-script'));
      });
    });

    rootEl.querySelectorAll('[data-ag-goto-island]').forEach((btn) => {
      if (btn.dataset.agBound === '1') return;
      btn.dataset.agBound = '1';
      btn.addEventListener('click', (e) => {
        e.preventDefault();
        state.filterIsland = btn.getAttribute('data-ag-goto-island');
        if (typeof setActiveNavLink === 'function') setActiveNavLink('nav-audioguides');
        if (typeof renderView === 'function') renderView('audioguides');
      });
    });

    rootEl.querySelectorAll('[data-ag-goto-view]').forEach((btn) => {
      if (btn.dataset.agBound === '1') return;
      btn.dataset.agBound = '1';
      btn.addEventListener('click', (e) => {
        e.preventDefault();
        state.filterIsland = 'all';
        if (typeof setActiveNavLink === 'function') setActiveNavLink('nav-audioguides');
        if (typeof renderView === 'function') renderView('audioguides');
      });
    });

    rootEl.querySelectorAll('[data-ag-goto-day]').forEach((btn) => {
      if (btn.dataset.agBound === '1') return;
      btn.dataset.agBound = '1';
      btn.addEventListener('click', (e) => {
        e.preventDefault();
        const dayNum = parseInt(btn.getAttribute('data-ag-goto-day'), 10);
        if (window.AppState) window.AppState.currentDay = dayNum;
        if (typeof AppState !== 'undefined') AppState.currentDay = dayNum;
        if (typeof setActiveNavLink === 'function') setActiveNavLink('nav-daily');
        if (typeof renderView === 'function') renderView('daily');
      });
    });

    syncPlayButtons();
  }

  function renderView(container) {
    state.currentViewContainer = container;
    const stats = getTotalStats();
    const normSearch = normalizeText(state.searchText);

    const visibleCatalogs = state.catalogs
      .filter((cat) => state.filterIsland === 'all' || cat.islandId === state.filterIsland)
      .map((cat) => {
        const list = (state.tracksByIsland.get(cat.islandId) || []).filter((tr) => {
          if (!normSearch) return true;
          return normalizeText(tr.title).includes(normSearch) ||
            normalizeText(cat.islandName).includes(normSearch);
        });
        return { cat, tracks: list };
      })
      .filter((entry) => entry.tracks.length > 0);

    const html = `
      <div class="section-hero">
        <h2>🎧 Biblioteca de Audioguías en Español</h2>
        <p>Narraciones conversacionales creadas especialmente para el viaje por las <strong>9 islas cicládicas</strong>: una historia general por isla y pistas breves para cada monumento y excursión. Voz neural <strong>es-ES-ElviraNeural</strong> masterizada a <strong>-16 LUFS</strong> para escucha cómoda con auriculares o altavoz.</p>
        <div class="section-hero-stats">
          <div class="hero-stat-pill">🎵 <strong>${stats.totalTracks} pistas</strong> listas</div>
          <div class="hero-stat-pill">🏝️ <strong>${stats.totalIslands} islas</strong> cubiertas</div>
          <div class="hero-stat-pill">⏱️ <strong>${formatMinutes(stats.totalMinutes)}</strong> totales</div>
          ${stats.totalBytes > 0 ? `<div class="hero-stat-pill">💾 <strong>${formatSizeMB(stats.totalBytes)}</strong> (M4A AAC 96 kbps)</div>` : ''}
        </div>
      </div>

      <div class="monument-filter-bar ag-filter-bar">
        <div class="ag-filter-tabs">
          <button type="button" class="ag-tab-btn ${state.filterIsland === 'all' ? 'active' : ''}" data-ag-filter="all">
            Todas (${stats.totalTracks})
          </button>
          ${state.catalogs.map((cat) => {
            const count = (cat.tracks || []).length;
            return `
              <button type="button" class="ag-tab-btn ${state.filterIsland === cat.islandId ? 'active' : ''}" data-ag-filter="${escapeHtml(cat.islandId)}">
                ${escapeHtml(cat.islandName.replace(' (UNESCO)', ''))} (${count})
              </button>
            `;
          }).join('')}
        </div>

        <input type="text" id="ag-search-input" placeholder="Buscar isla o monumento..." value="${escapeHtml(state.searchText)}" class="ag-search-input">
      </div>

      ${visibleCatalogs.length === 0 ? `
        <div class="ag-empty">
          ${state.tracks.length === 0
            ? 'No se pudieron cargar los catálogos de audioguías (asegúrate de abrir la web desde el servidor Nginx/Coolify o un servidor HTTP local).'
            : 'No hay pistas que coincidan con tu búsqueda.'}
        </div>
      ` : visibleCatalogs.map(({ cat, tracks }) => {
        const islandSec = tracks.reduce((sum, t) => sum + (t.durationSeconds || (t.estimatedMinutes || 0) * 60), 0);
        return `
          <section class="ag-island-section">
            <div class="ag-island-header">
              <div>
                <h3>🏝️ ${escapeHtml(cat.islandName)}</h3>
                <span class="ag-island-meta">${tracks.length} pistas • ${formatMinutes(islandSec / 60)}</span>
              </div>
              <button type="button" class="ag-inline-btn" data-ag-track="${escapeHtml(tracks[0].trackId)}">
                <span class="ag-btn-icon">🎧</span>
                <span class="ag-btn-label">Reproducir isla</span>
              </button>
            </div>

            <div class="ag-track-list">
              ${tracks.map((tr) => {
                const isHistory = tr.type === 'history';
                const isCurrent = state.currentTrackId === tr.trackId;
                const activePlaying = isCurrent && state.isPlaying;
                const dur = tr.durationSeconds ? formatTime(tr.durationSeconds) : formatMinutes(tr.estimatedMinutes);
                const size = formatSizeMB(tr.sizeBytes);
                return `
                  <article class="ag-track-card ${isHistory ? 'is-history' : ''} ${isCurrent ? 'is-current' : ''}">
                    <button type="button" class="ag-track-play ${activePlaying ? 'is-playing' : ''}" data-ag-track="${escapeHtml(tr.trackId)}" aria-label="${activePlaying ? 'Pausar' : 'Reproducir'} ${escapeHtml(tr.title)}">
                      <span class="ag-btn-icon">${activePlaying ? '⏸' : '🎧'}</span>
                    </button>
                    <div class="ag-track-body">
                      <div class="ag-track-badges">
                        <span class="ag-type-pill ${isHistory ? 'history' : 'monument'}">${isHistory ? 'Historia general' : 'Monumento'}</span>
                        ${tr.part ? `<span class="ag-part-pill">Parte ${escapeHtml(tr.part)}</span>` : ''}
                        ${(tr.dayNumbers || []).map((d) => `<button type="button" class="ag-day-link" data-ag-goto-day="${d}">Día ${d}</button>`).join('')}
                      </div>
                      <h4 class="ag-track-title">${escapeHtml(tr.title)}</h4>
                      <div class="ag-track-meta">⏱️ ${dur}${size ? ` • 💾 ${size}` : ''}</div>
                    </div>
                    <div class="ag-track-actions">
                      <button type="button" class="ag-ghost-btn" data-ag-script="${escapeHtml(tr.trackId)}">📄 Guion</button>
                      <a href="${escapeHtml(tr.audioUrl)}" download="${escapeHtml(tr.audioFile)}" class="ag-ghost-btn" title="Descargar MP4/M4A">⬇</a>
                    </div>
                  </article>
                `;
              }).join('')}
            </div>
          </section>
        `;
      }).join('')}
    `;

    container.innerHTML = html;

    container.querySelectorAll('[data-ag-filter]').forEach((btn) => {
      btn.addEventListener('click', () => {
        state.filterIsland = btn.getAttribute('data-ag-filter');
        renderView(container);
      });
    });

    const search = document.getElementById('ag-search-input');
    if (search) {
      search.addEventListener('input', (e) => {
        const pos = e.target.selectionStart;
        state.searchText = e.target.value;
        renderView(container);
        const ref = document.getElementById('ag-search-input');
        if (ref) {
          ref.focus();
          ref.setSelectionRange(pos, pos);
        }
      });
    }

    bindAudioEvents(container);
  }

  window.AudioGuide = {
    loadCatalogs,
    getTracksForIsland,
    getHistoryTrack,
    getTracksForMonument,
    getTracksForDay,
    playTrack,
    playNext,
    playPrev,
    closePlayer,
    openScriptModal,
    renderMonumentAudioButtons,
    renderIslandHistoryBanner,
    renderDayAudioStrip,
    bindAudioEvents,
    renderView,
    getTotalStats,
    getState: () => state
  };
})();
