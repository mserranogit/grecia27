# Guías y Textos para Audioguías — Grecia 2027

Carpeta maestra **compartida entre la versión web (`web/`) y la aplicación móvil Flutter (`mobile/`)**.

## Resumen completado (Itinerario v3.0 — 9 islas cicládicas)

- **Total de pistas:** 61 (9 historias generales + 50 monumentos/parajes, con 2 piezas divididas en parte 1/2 y 2/2).
- **Cobertura de monumentos:** 50 / 50 (100%).
- **Duración total:** 100,75 min (~1 h 41 min).
- **Tamaño total:** 68,81 MB.
- **Voz y formato:** `es-ES-ElviraNeural`, ritmo `-5%`, **M4A (AAC 96 kbps, 44,1 kHz, mono, `-16 LUFS`, `+faststart`)**.

| Isla | Catálogo | Pistas | Duración | Tamaño | Carpeta |
|---|---|---|---|---|---|
| **Mykonos** | `catalogo_mykonos.json` | 10 | 24,29 min | 16,59 MB | `guias/mykonos/` |
| **Delos (UNESCO)** | `catalogo_delos.json` | 7 | 17,02 min | 11,63 MB | `guias/delos/` |
| **Syros** | `catalogo_syros.json` | 5 | 11,13 min | 7,59 MB | `guias/syros/` |
| **Paros** | `catalogo_paros.json` | 7 | 11,01 min | 7,50 MB | `guias/paros/` |
| **Antíparos** | `catalogo_antiparos.json` | 4 | 5,43 min | 3,67 MB | `guias/antiparos/` |
| **Naxos** | `catalogo_naxos.json` | 10 | 12,57 min | 8,60 MB | `guias/naxos/` |
| **Koufonisia** | `catalogo_koufonisia.json` | 3 | 3,09 min | 2,12 MB | `guias/koufonisia/` |
| **Milos** | `catalogo_milos.json` | 8 | 9,58 min | 6,55 MB | `guias/milos/` |
| **Kimolos** | `catalogo_kimolos.json` | 7 | 6,62 min | 4,55 MB | `guias/kimolos/` |
| **TOTAL** | **9 catálogos** | **61** | **100,75 min** | **68,81 MB** | — |

## Convención de organización

```text
guias/
├── README.md
├── generar_audios.py              # Script generador (edge-tts + ffmpeg loudnorm + mutagen)
├── catalogo_<isla>.json           # Índice estructurado vinculado a monumentId y días
└── <isla>/
    ├── texto/                     # Guiones en Markdown (guion limpio + notas prácticas)
    └── audio/                     # Audios M4A normalizados servidos en /guias/<isla>/audio/
```

## Integración web

La web (`web/`) carga dinámicamente los 9 catálogos desde `./guias/catalogo_<isla>.json` mediante `web/js/audioguides.js` + `web/css/audioguides.css`, e incluye:
- Sección dedicada **🎧 Audioguías** en el menú lateral (`CULTURA`) con pestañas por isla, buscador, lector de guiones y descarga M4A.
- **Reproductor persistente inferior** (play/pausa, anterior/siguiente, `-15s / +15s`, barra de progreso, velocidad `0.9×–1.25×` y botón de guion).
- Botones de escucha integrados en **Monumentos**, **Programa por isla** y **Programa diario**.
