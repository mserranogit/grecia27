# Plan de Desarrollo — App Móvil Grecia 2027 (Flutter · Android)

> **Proyecto:** Gran Ruta del Egeo: Cícladas y Dodecaneso (24 de mayo – 14 de junio de 2027 · 22 días / 21 noches)  
> **Base de referencia:** Aplicación web v2.0 (`web/` y `web/data/`)  
> **Destino de código móvil:** `mobile/` (proyecto Flutter para Android)  
> **Fecha de elaboración:** 29 de diciembre de 2026  

---

## 1. Resumen Ejecutivo y Decisiones Acordadas

Este documento define el plan completo, estructurado por fases, para diseñar, construir y validar la **aplicación móvil nativa en Flutter para Android** del viaje *Grecia 2027*, tomando como base toda la riqueza de datos, calidad visual, enlaces, alojamientos, rutas, mapas y recomendaciones de la versión web, pero rediseñada desde cero para un uso **cómodo, táctil, rápido y 100 % fiable en movilidad**.

| Área | Decisión acordada |
|---|---|
| **Tecnología** | **Flutter** (Dart) dentro de la carpeta `mobile/`. |
| **Plataforma objetivo** | **Solo Android** (generación de APK instalable directamente en los móviles). |
| **Funcionamiento y datos** | **100 % offline**: los 9 JSON de `web/data/` se sincronizan y empaquetan en `mobile/assets/data/` al compilar el APK. |
| **Textos y tablas en móvil** | **Resumen inteligente + desplegable «Ver detalle completo»**: textos breves y escaneables por defecto, tablas compactas, sin perder ni un solo dato ni enlace de la web. |
| **Arquitectura de navegación** | **Pantalla de inicio (Home) con botones grandes** + **Menú lateral deslizante (Drawer)** + **Bottom Navigation Bar contextual** (Tarjetas / Tabla compacta / Mapa OSM) en todas las secciones con múltiples vistas. |
| **Mapas y desplazamientos** | **OpenStreetMap (`flutter_map`)** en todos los desplazamientos en coche o a pie, con **trazado de ruta real** (polilíneas precalculadas offline), **caché offline por isla** y botón grande directo a **Google Maps** para navegación GPS en coche. |
| **Identidad visual** | Misma paleta corporativa **«Egeo Premium»** y tipografía de la web (`Outfit` + `Plus Jakarta Sans`), con acabado moderno de alta gama. |
| **Comodidades extra en viaje** | **Modo alto contraste / lectura al sol** (+ tema claro Egeo y oscuro opcional), **tarjeta inteligente «Hoy en el viaje»** en inicio y **buscador global rápido** en 1 toque. |
| **Fase posterior (Audioguías)** | Arquitectura preparada desde el día 1 para **audioguías en MP3/M4A** (voz IA natural en español), **mini-player flotante** y reproducción **100 % offline**. |

---

## 2. Identidad Visual «Egeo Premium» y Principios UX Móvil

### 2.1 Paleta Corporativa Heredada de la Web (`web/css/styles.css`)

La app mantiene exactamente la identidad cromática de la web para garantizar continuidad visual y sensación de producto editorial *premium*:

| Token | Hex | Uso principal en Flutter |
|---|---|---|
| `primary` (Azul Egeo Profundo) | `#0A2540` | AppBar, cabecera del Drawer, títulos principales, botones primarios. |
| `primaryLight` | `#1A3E63` | Degradados de cabecera, tarjetas hero y estados activos. |
| `accent` (Azul Mediterráneo) | `#0077B6` | Enlaces grandes, iconos activos en Bottom Navigation Bar, rutas en mapa. |
| `turquoise` (Turquesa Egeo) | `#0096C7` | Badges de transporte/ferris, acentos secundarios, rutas marítimas. |
| `gold` (Dorado Solar) | `#E09F3E` | Destacados premium, recomendaciones, alternativa recomendada, estrellas. |
| `goldLight` / `goldDark` | `#FFF3CD` / `#B27A29` | Fondos de avisos importantes y consejos de auditoría. |
| `coral` | `#E63946` | Alertas críticas (cierre de monumentos, horarios límite, permisos ferry). |
| `sand` / `scaffoldBg` | `#FBFBF9` / `#F8FAFC` | Fondos limpios y cálidos con alto contraste frente a tarjetas blancas `#FFFFFF`. |
| `seniorGreen` / `seniorBg` | `#15803D` / `#DCFCE7` | Etiquetas de descuento UE 65+ (mayo) y coches 68 años sin recargo. |
| `textMain` / `textMuted` | `#1E293B` / `#64748B` | Jerarquía tipográfica legible. |

### 2.2 Temas de Visualización
1. **Egeo Claro (por defecto):** estética limpia, mediterránea, tarjetas con bordes suaves (`#E2E8F0`), radios amplios (`16–20 dp`) y sombras sutiles.
2. **Alto Contraste / Lectura al Sol:** pensado para uso real en exteriores (puertos, carreteras, yacimientos arqueológicos bajo el sol griego): fondo blanco puro `#FFFFFF`, texto negro `#000000`, bordes reforzados (`1.5–2 dp`), botones con contraste AAA (≥ 7:1) y eliminación de transparencias.
3. **Modo Oscuro (opcional):** superficie azul noche `#071728` / `#0F2742` para consultar el itinerario por la noche en el hotel sin deslumbrar.

### 2.3 Tipografía Offline y Ergonomía Táctil
- **Fuentes empaquetadas localmente** en `mobile/assets/fonts/` (sin depender de internet): **`Outfit`** (títulos, números de día, precios) y **`Plus Jakarta Sans`** (cuerpo, tarjetas, tablas).
- **Objetivos táctiles generosos:**
  - Todo botón principal, tarjeta clicable y elemento de menú tendrá una altura mínima de **52–64 dp** (por encima del estándar mínimo de 48 dp de Material 3).
  - **Enlaces externos grandes:** nunca enlaces de texto minúsculos incrustados en párrafos. Cada enlace (Booking, Blue Star, SeaJets, Avis, tickets.hh.gr, Google Maps, webs oficiales) se presenta como un **botón/chip grande con icono, etiqueta clara e indicador de enlace externo** (mínimo `48 dp` de alto y separación mínima de `8–12 dp` entre botones).
- **Textos más cortos y escaneables:**
  - Cada pantalla muestra primero una **ficha ejecutiva** (horario, km/tiempo, precio, 2–3 puntos clave y botones de acción grandes).
  - Debajo, un acordeón claro **«Ver detalle completo / Guía ampliada»** permite leer toda la información íntegra de la web sin saturar la vista inicial.
- **Tablas compactas para móvil:**
  - Máximo **3–4 columnas visibles** sin scroll horizontal forzado (p. ej. `Día / Isla / Hito / Precio` o `Isla / Opción A / Opción B`).
  - Cabecera fija (*sticky header*), filas con altura táctil de `52 dp` y **toque en cualquier fila** para abrir la ficha detallada o saltar al día/isla correspondiente.

---

## 3. Arquitectura de Navegación y Experiencia de Usuario

### 3.1 Pantalla de Inicio (Home Premium)
Al abrir la aplicación, el usuario aterriza en una pantalla limpia, moderna y directa:

1. **Cabecera Egeo Premium:**
   - Botón grande de **menú deslizante (☰)** a la izquierda.
   - Título *Grecia 2027* y subtítulo *24 Mayo – 14 Junio · 22 Días*.
   - Botón rápido de **Buscador Global (🔍)** y acceso directo al cambio de **Modo Sol / Contraste (☀️)** a la derecha.
2. **Tarjeta Inteligente «Hoy en el viaje»:**
   - **Antes del 24/05/2027:** muestra cuenta atrás elegante («Faltan X días para despegar a Mykonos») con botón directo al **Día 1** y al **Checklist / Auditoría**.
   - **Durante el viaje (24/05 – 14/06/2027):** detecta automáticamente la fecha del teléfono y destaca el **Día actual** (isla, titular, alojamiento de esa noche y botones directos: **Ver día**, **Ver mapa**, **Navegar en Google Maps**).
   - **Tras el viaje:** muestra resumen del recorrido y acceso rápido a cualquier día.
3. **Cuadrícula de Botones Grandes de Acceso Principal (2 columnas, tarjetas amplias con icono, título y micro-badge):**
   - 📅 **Días** *(22 días · Programa diario)*
   - 🏝️ **Islas** *(9 islas · 7 bases + 2 excursiones)*
   - 🏨 **Alojamientos** *(7 bases · Opción A vs B)*
   - 🚗 **Desplazamientos** *(Vuelos, Ferris y Coches SCDW)*
   - 🗺️ **Mapas y Rutas** *(OSM offline + Google Maps)*
   - 🏛️ **Monumentos y Guías** *(37 sitios · Tarifas 65+)*
   - ⭐ **Recomendaciones** *(Auditoría, Consejos y Alternativas A–E)*
   - 💶 **Presupuesto** *(Consolidado v2.0 · Opción A/B)*
   - 🎧 **Audioguías** *(Badge «Próximamente · Fase 7», activable cuando se añadan los audios)*

### 3.2 Menú Deslizante Lateral (Drawer)
Accesible desde cualquier pantalla mediante gesto deslizante desde el borde izquierdo o botón ☰:
- Cabecera corporativa con resumen del viaje (24 Mayo – 14 Junio 2027 · Perfil Senior 68 años).
- **Inicio (Home)** y **Buscador global**.
- **Planificación:** Resumen 22 días, Programa Diario (con selector desplegable Día 1…22), Programa por Isla (selector desplegable 9 islas).
- **Logística:** Alojamientos (A/B), Vuelos (3), Ferris (7), Coches de alquiler (21 días SCDW).
- **Cultura y Mapas:** Mapas y Rutas OSM, Monumentos y Guías (por isla), Audioguías (Fase 7).
- **Control y Finanzas:** Presupuesto v2.0, Recomendaciones y Auditoría, Alternativas A–E, Webs Oficiales.
- **Ajustes rápidos en el pie del Drawer:**
  - Selector de tema: *Egeo Claro / Alto Contraste Sol / Oscuro*.
  - Gestor de **Mapas Offline** (estado de descarga por isla).

### 3.3 Bottom Navigation Bar Contextual (Múltiples Vistas del Mismo Contenido)
En todas las secciones donde tiene sentido explorar la información de varias formas, se mostrará un **Bottom Navigation Bar** claro (iconos grandes + etiqueta legible siempre visible) para cambiar instantáneamente de vista manteniendo los filtros activos:

| Sección | Vistas en Bottom Navigation Bar |
|---|---|
| **Programa Diario (lista / resumen)** | `Tarjetas` · `Tabla` · `Mapa OSM` |
| **Detalle de un Día (Día 1–22)** | `Resumen` · `Ruta y Mapa` · `Guía y Tips` |
| **Programa por Isla (9 islas)** | `Tarjetas` · `Tabla` · `Mapa OSM` |
| **Alojamientos (7 bases A/B)** | `Tarjetas` · `Tabla A/B` · `Mapa OSM` |
| **Desplazamientos (Vuelos / Ferris / Coches)** | `Tarjetas` · `Tabla` · `Mapa OSM` |
| **Monumentos y Guías (37 sitios)** | `Tarjetas` · `Tabla` · `Mapa OSM` |
| **Mapas y Rutas (Hub global)** | `Por Día` · `Por Isla` · `Desplazamientos` |

### 3.4 Botones Grandes de Acción Rápida en Cada Ficha
En las tarjetas y pantallas de detalle, las acciones principales siempre aparecen como **botones grandes y claros** con color e icono consistente:
- **Ver día** (abre el día correspondiente del itinerario).
- **Ver alojamiento** (salta a la ficha Opción A / B de esa isla y noche).
- **Ver ruta** (desglosa tramos en coche / a pie con km, minutos y paradas).
- **Ver mapa** (abre el mapa OSM interactivo centrado en ese día, isla o desplazamiento).
- **Navegar en Google Maps** (abre la app de Google Maps directamente en modo conducción o a pie hacia el destino/ruta).
- **Ver guía** (abre los monumentos/guía cultural de esa isla o día).
- **Ver recomendaciones** (muestra consejos senior, alertas y alternativas aplicables a ese punto).

---

## 4. Interconexión Total del Contenido (Grafo de Navegación)

Todo el viaje funciona como una **red viva e interconectada** mediante `go_router` e identificadores únicos (`dayId`, `islandId`, `accommodationId`, `flightId`, `ferryId`, `carId`, `monumentId`, `routeId`):

```
[Día N] ──► [Isla] ──► [Monumentos de la isla] ──► [Mapa OSM del sitio] ──► [Google Maps]
   │          │                 │
   │          ├──► [Alojamiento A/B] ──► [Booking.com] / [Mapa OSM] / [Google Maps]
   │          ├──► [Coche alquiler SCDW] ──► [Oficina puerto/aeropuerto] / [Web agencia]
   │          └──► [Audioguía (Fase 7)]
   │
   ├──► [Desplazamientos del día (Vuelo / Ferry / Ruta coche / A pie)] ──► [Mapa OSM + Ruta real]
   ├──► [Recomendaciones / Alertas senior de ese día]
   └──► [Día anterior ◄── ──► Día siguiente]
```

- Desde un **Día** puedes saltar en 1 toque a su **Isla**, su **Alojamiento**, su **Ferry/Vuelo/Coche**, sus **Monumentos** y su **Mapa OSM**.
- Desde un **Monumento** puedes ver en qué **Día(s)** se visita, en qué **Isla** está, abrir su ubicación en **Mapa OSM**, lanzar **Google Maps**, abrir la **web oficial de entradas** y (en Fase 7) reproducir su **Audioguía**.
- Desde un **Alojamiento** ves qué **Días** duermes allí, cómo llegar desde el puerto/aeropuerto en **Mapa OSM + Google Maps**, y enlaces grandes a **Booking.com** (Opción A y Opción B).
- Desde el **Buscador Global** (en 1 toque desde el Home o Drawer) escribes p. ej. *«Delos»*, *«Avis»*, *«Naoussa»*, *«Día 15»* o *«Blue Star»* y te muestra resultados agrupados con salto directo.

---

## 5. Estrategia de Mapas OSM, Rutas Reales y Navegación GPS

### 5.1 Motor de Mapas Offline con OpenStreetMap (`flutter_map`)
- **Librería:** `flutter_map` + `latlong2` + `flutter_map_marker_cluster` (agrupación limpia de pines cuando hay muchos monumentos) + `flutter_map_tile_caching` (FMTC) para almacenamiento offline persistente.
- **Presencia obligatoria en todo desplazamiento coche o a pie:**
  - Cada **Día** (22 mapas con waypoints tipados: aeropuerto, puerto, hotel, monumento, playa, pueblo).
  - Cada **Isla** (9 mapas con el circuito completo de la isla).
  - Cada **Alojamiento** (ubicación exacta + trayecto desde puerto/aeropuerto).
  - Cada **Desplazamiento** (puertos de ferris, aeropuertos, oficinas de alquiler de coche y tramos de carretera/paseo).
  - Cada **Monumento** (mapa individual y mapa conjunto filtrable por isla).

### 5.2 Trazado Real de Rutas (Coche y A Pie) 100 % Offline
- En la web, `itinerario.json` contiene `waypoints` y `routeCoords` simplificados.
- Para la app móvil, crearemos un **script de precalculado en fase de compilación** (`mobile/tool/build_routes.dart` o Python) que consulte **OSRM** (perfiles `driving` y `foot`) usando los `waypoints` oficiales de cada día e isla, y guarde las **geometrías reales por carretera y sendero** (formato Polyline comprimido + distancia real en km + duración estimada) en `mobile/assets/data/rutas_osrm.json`.
- **Resultado:** en el móvil la app dibuja la **carretera real curva a curva** sin necesidad de internet y muestra distancia y tiempo exactos por tramo.

### 5.3 Caché Offline de Mapas por Isla
- Pantalla **Gestor de Mapas Offline** (accesible desde el Drawer y desde el Hub de Mapas):
  - Lista las **9 islas** (Mykonos, Delos, Syros, Paros/Antíparos, Naxos, Milos, Kos, Rodas) con tamaño estimado de descarga en MB (niveles de zoom 11–16).
  - Botón grande **«Descargar todas las islas (Wi-Fi)»** y descarga individual por isla con barra de progreso.
  - Una vez descargadas en casa antes del viaje, todos los mapas OSM se ven sin consumir datos ni depender de cobertura en ferris o calas.

### 5.4 Integración Directa con Google Maps para Navegación en Coche
- En cada ruta, día, alojamiento, puerto o monumento habrá un botón grande destacado: **«🧭 Navegar en Google Maps»**.
- Mediante `url_launcher` + Android Intent (`google.navigation:q=lat,lng&mode=d` para coche, `mode=w` para a pie, o URL multi-parada `https://www.google.com/maps/dir/...` usando los `gmapsUrl` ya verificados en los JSON), abre directamente la app de Google Maps lista para iniciar la guía por voz.

---

## 6. Arquitectura Técnica de la App Flutter (`mobile/`)

### 6.1 Stack Recomendado (Dependencias Clave)
- **Framework:** Flutter 3.x (Material 3) · Target Android API 24+ (Android 7.0 a 15+).
- **Estado e Inyección:** `flutter_riverpod` (limpio, reactivo, ideal para estado de temas, buscador, mapas y reproductor de audio).
- **Navegación:** `go_router` (rutas tipadas y navegación cruzada limpia entre cualquier entidad).
- **Mapas OSM:** `flutter_map`, `latlong2`, `flutter_map_marker_cluster`, `flutter_map_tile_caching`.
- **Enlaces y GPS:** `url_launcher` (Google Maps, Booking, aerolíneas, ferris, tickets.hh.gr).
- **Persistencia local:** `shared_preferences` (preferencia de tema/contraste, último día visitado, estado de mapas descargados).
- **Audioguías (Fase 7):** `just_audio` + `audio_service` (reproducción en segundo plano, controles en notificación/pantalla de bloqueo y soporte offline).

### 6.2 Estructura de Carpetas Propuesta
```text
mobile/
├── assets/
│   ├── data/                  # Copia sincronizada de web/data/*.json + rutas_osrm.json
│   ├── fonts/                 # Outfit y Plus Jakarta Sans (.ttf offline)
│   ├── icons/                 # Icono de app y marcadores personalizados de mapa
│   └── audio/                 # (Fase 7) Manifiesto y audios MP3/M4A offline
├── tool/
│   ├── sync_web_data.ps1      # Sincroniza web/data/ -> mobile/assets/data/ y valida integridad
│   └── generate_osrm_routes.py# Precalcula rutas reales coche/pie -> rutas_osrm.json
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── router.dart        # Rutas go_router e interconexión total
│   │   └── theme/             # Egeo Claro, Alto Contraste Sol, Modo Oscuro
│   ├── core/
│   │   ├── widgets/           # Botones grandes, tarjetas colapsables, tablas compactas, enlaces-botón
│   │   ├── utils/             # Lanzador Google Maps, formateadores, detector «Hoy en el viaje»
│   │   └── search/            # Motor de búsqueda global en memoria
│   ├── data/
│   │   ├── models/            # Modelos Dart tipados (Day, Island, Accommodation, Flight, Ferry, Car, Monument, Budget, Route)
│   │   └── repositories/      # Carga desde rootBundle + índices de relación cruzada
│   └── features/
│       ├── home/              # Pantalla de inicio (Hoy + Botones grandes)
│       ├── drawer/            # Menú deslizante lateral
│       ├── daily/             # Programa diario (Tarjetas / Tabla / Mapa) + Detalle de día
│       ├── islands/           # Programa por isla (Tarjetas / Tabla / Mapa) + Detalle de isla
│       ├── accommodations/    # Alojamientos Opción A vs B (Tarjetas / Tabla / Mapa)
│       ├── transport/         # Vuelos, Ferris y Coches SCDW (Tarjetas / Tabla / Mapa)
│       ├── monuments/         # Catálogo 37 monumentos y guías (Tarjetas / Tabla / Mapa)
│       ├── maps/              # Hub de Mapas OSM, widget reutilizable de mapa y Gestor Offline
│       ├── budget/            # Presupuesto consolidado v2.0 (Opción A vs B)
│       ├── recommendations/   # Auditoría, Consejos Senior, Alternativas A–E y Webs Oficiales
│       └── audioguides/       # (Fase 7) Reproductor mini-player, catálogo y descargas
└── android/                   # Configuración Android (permisos internet/storage, icono, nombre «Grecia 2027»)
```

---

## 7. Plan de Ejecución Detallado por Fases

### Fase 0 — Preparación del Entorno, Estructura y Pipeline de Datos
**Objetivo:** Dejar listo el proyecto Flutter Android en `mobile/` y automatizar la sincronización con la versión web para que la web siga siendo la fuente única de verdad.

- **Tareas:**
  1. Inicializar proyecto Flutter en `mobile/` configurado para Android (`applicationId`, nombre visible *Grecia 2027*, icono corporativo Egeo y *splash screen* nativa).
  2. Crear script `mobile/tool/sync_web_data.ps1` que copie los 9 archivos JSON de `web/data/` a `mobile/assets/data/` y valide que no haya errores de formato ni coordenadas faltantes.
  3. Crear script `mobile/tool/generate_osrm_routes.py` para generar `rutas_osrm.json` con las polilíneas reales por carretera (coche) y peatonales (a pie) de todos los días e islas, incluyendo km y minutos reales.
  4. Descargar y empaquetar las fuentes `Outfit` y `Plus Jakarta Sans` en `mobile/assets/fonts/`.
- **Entregable:** Proyecto Flutter compilando un APK base en Android con todos los JSON y rutas precalculadas dentro del paquete.

---

### Fase 1 — Sistema de Diseño «Egeo Premium» y Componentes Táctiles
**Objetivo:** Construir el lenguaje visual corporativo y la librería de widgets reutilizables optimizados para móvil.

- **Tareas:**
  1. Implementar los 3 temas (`EgeoLightTheme`, `HighContrastSunTheme`, `EgeoDarkTheme`) respetando exactamente los colores de `web/css/styles.css`.
  2. Crear la librería de componentes táctiles grandes (`lib/core/widgets/`):
     - `HomeActionTile`: botón grande de inicio con icono, título, subtítulo y badge.
     - `PrimaryActionButton` / `ActionButtonRow`: botones grandes y claros para *Ver día*, *Ver alojamiento*, *Ver ruta*, *Ver mapa*, *Ver guía*, *Ver recomendaciones*, *Google Maps*.
     - `ExternalLinkButton`: enlace grande estilo botón/tarjeta con icono de plataforma (Booking, Blue Star, Avis, tickets.hh.gr, etc.).
     - `ExpandableSummaryCard`: bloque de texto corto escaneable + botón claro «Ver detalle completo».
     - `CompactDataTable`: tabla compacta móvil (3–4 columnas, cabecera fija, filas clicables de ≥ 52 dp).
     - `ContextualBottomBar`: barra inferior reutilizable para conmutar vistas (*Tarjetas / Tabla / Mapa*).
     - `SeniorBadge`: píldoras visuales claras para descuentos 65+ (mayo vs junio), coches 68 años sin recargo y alertas.
- **Entregable:** Catálogo de componentes visuales verificado en emulador/móvil en los 3 modos de tema.

---

### Fase 2 — Capa de Datos Offline, Grafo de Interconexión y Buscador Global
**Objetivo:** Cargar el 100 % de los datos al arrancar en milisegundos, enlazar todas las entidades entre sí y habilitar la búsqueda instantánea.

- **Tareas:**
  1. Crear modelos Dart inmutables para los 9 JSON (`viaje_config`, `itinerario`, `islas`, `alojamientos`, `vuelos`, `ferris`, `coches_alquiler`, `monumentos`, `presupuesto`) más `rutas_osrm`.
  2. Implementar `TripRepository` con índices cruzados en memoria:
     - `getIslandForDay(day)`, `getDaysForIsland(islandId)`
     - `getAccommodationForDay(day)`, `getDaysForAccommodation(accId)`
     - `getMonumentsForDay(day)`, `getMonumentsForIsland(islandId)`
     - `getTransportsForDay(day)` (vuelos, ferris y coche activo ese día)
     - `getRouteForDay(day)`, `getRoutesForIsland(islandId)`
  3. Implementar el **Buscador Global** (búsqueda tolerante a tildes y mayúsculas sobre días, islas, monumentos, hoteles, ferris, vuelos, coches y recomendaciones) con resultados agrupados y navegación directa en 1 toque.
- **Entregable:** Capa de datos 100 % offline con pruebas unitarias de integridad de enlaces y relaciones cruzadas.

---

### Fase 3 — Navegación Principal: Home, Tarjeta «Hoy» y Menú Lateral (Drawer)
**Objetivo:** Construir el esqueleto navegable completo de la app con sensación fluida y nativa.

- **Tareas:**
  1. Configurar `go_router` con rutas limpias para todas las secciones y fichas de detalle (soportando botón atrás de Android de forma natural).
  2. Construir la **Pantalla de Inicio (Home)**:
     - Cabecera con acceso al Drawer, Buscador Global y botón rápido de Modo Sol / Contraste.
     - **Tarjeta inteligente «Hoy en el viaje»** (lógica de fechas 24/05/2027 – 14/06/2027: cuenta atrás previa, día en curso durante el viaje con accesos directos a mapa/Google Maps/alojamiento, y resumen posterior).
     - **Cuadrícula de botones grandes** a todas las secciones principales.
  3. Construir el **Menú Deslizante Lateral (Drawer)** con submenús desplegables de los 22 días y 9 islas, acceso a todas las secciones, selector de tema y acceso al Gestor de Mapas Offline.
- **Entregable:** Navegación end-to-end funcional entre Home, Drawer, Buscador y esqueletos de todas las secciones.

---

### Fase 4 — Motor de Mapas OSM, Rutas Reales y Navegación Google Maps
**Objetivo:** Dotar a la app de mapas interactivos de alta calidad con OpenStreetMap en todos los desplazamientos y soporte offline completo.

- **Tareas:**
  1. Crear el componente reutilizable `AegeanOsmMap` con `flutter_map`:
     - Marcadores diferenciados por color e icono (aeropuerto, puerto, hotel, monumento, playa, pueblo).
     - Dibujado de polilíneas reales (`rutas_osrm.json`) diferenciando visualmente **tramo en coche** (línea continua azul mediterráneo), **tramo a pie** (línea discontinua dorada/verde) y **tramo marítimo/ferry** (línea punteada turquesa).
     - Panel inferior deslizante (*bottom sheet*) al tocar cualquier marcador con resumen corto y botones grandes (**Ver ficha**, **Navegar en Google Maps**).
     - Controles táctiles grandes: centrar ruta, zoom +/-, pantalla completa y botón de ubicación actual (GPS opcional).
  2. Implementar el lanzador dedicado de **Google Maps** (`MapsLauncher`) para navegación en coche (ruta multi-parada del día o destino concreto) y a pie.
  3. Construir el **Hub de Mapas y Rutas** (con Bottom Navigation Bar: `Por Día` · `Por Isla` · `Desplazamientos`) y el **Gestor de Descarga Offline de Mapas** por isla (Mykonos, Delos, Syros, Paros/Antíparos, Naxos, Milos, Kos, Rodas).
- **Entregable:** Mapas OSM funcionando con rutas reales, caché offline probada en modo avión y lanzamiento verificado hacia Google Maps.

---

### Fase 5 — Implementación de Todas las Secciones con Vistas Múltiples e Interconexión
**Objetivo:** Construir cada módulo funcional con textos cortos + desplegable completo, tablas compactas, enlaces grandes y Bottom Navigation Bar contextual.

1. **Programa Diario (22 días) y Resumen:**
   - Vista general con Bottom Navigation Bar: `Tarjetas` (agrupadas por isla), `Tabla` (compacta: Día · Fecha · Isla · Hito) y `Mapa OSM` (recorrido global del viaje).
   - Ficha de **Detalle de Día** con Bottom Navigation Bar: `Resumen` (mañana/tarde/noche conciso + desplegable completo + botones *Ver alojamiento*, *Ver isla*, *Ver guía*, *Ver recomendaciones*), `Ruta y Mapa` (mapa OSM del día + desglose km/tiempo + botón grande *Navegar en Google Maps*) y `Guía y Tips` (monumentos del día, opciones A/B y consejo senior).
   - Navegación rápida **◄ Día anterior | Día siguiente ►** y selector desplegable de día.
2. **Programa por Isla (9 islas):**
   - Bottom Navigation Bar: `Tarjetas` · `Tabla` (Isla · Noches · Km · Base) · `Mapa OSM` (9 islas del Egeo).
   - Ficha de isla enlazada con sus días, alojamiento A/B, coche de alquiler, monumentos, playas y mapa de circuito completo + Google Maps.
3. **Alojamientos (7 bases · Opción A vs Opción B):**
   - Bottom Navigation Bar: `Tarjetas` (comparativa visual clara A apartamento vs B hotel + veredicto) · `Tabla A/B` (compacta con precios y tasas climáticas) · `Mapa OSM` (ubicación de los 7 alojamientos).
   - Botones grandes a **Booking.com (Opción A y Opción B)**, **Ver días en este hotel**, **Ver mapa** y **Navegar en Google Maps**.
4. **Desplazamientos (Vuelos, Ferris y Coches SCDW):**
   - Selector superior claro: `Vuelos (3)` · `Ferris (7)` · `Coches (21d SCDW)`.
   - Bottom Navigation Bar en cada pestaña: `Tarjetas` · `Tabla` · `Mapa OSM` (aeropuertos, puertos y oficinas de alquiler).
   - Enlaces grandes a Skyscanner, Iberia, Aegean, Sky Express, Blue Star, SeaJets, Delos Tours, Avis, Hertz, Enterprise y Avance; enlace directo al día de cada desplazamiento y aviso destacado de política senior 68 años + SCDW sin franquicia.
5. **Monumentos y Guías (37 sitios):**
   - Filtros rápidos por isla y por tarifa (Gratis / -50 % Mayo UE 65+ / Tarifa Junio).
   - Bottom Navigation Bar: `Tarjetas` · `Tabla` (Monumento · Horario · Tarifa Senior) · `Mapa OSM` (pines agrupados de todos los sitios).
   - Ficha de monumento con resumen corto + desplegable, accesibilidad, horario, precio general vs senior, enlace grande a `tickets.hh.gr` / web oficial, botón **Ver día de visita**, **Google Maps** y espacio reservado para **Audioguía (Fase 7)**.
6. **Presupuesto Global v2.0:**
   - Resumen visual claro Opción A (5.609 € base / ~7.849 € total) vs Opción B (5.977 € base / ~8.067 € total).
   - Tabla compacta por partidas (Vuelos, Ferris, Alojamientos, Tasa climática, Coches SCDW, Combustible, Entradas) y nota de ahorro senior UE 65+.
7. **Recomendaciones, Auditoría, Alternativas (A–E) y Webs Oficiales:**
   - Pestañas claras: `Consejos y Auditoría` · `Alternativas A–E` · `Webs Oficiales`.
   - Botones grandes para abrir cada web oficial (ODAP `tickets.hh.gr`, ferries, aerolíneas, Booking, etc.) y saltos directos a las islas/días afectados por cada recomendación.

- **Entregable:** App funcional completa con el 100 % del contenido de la web adaptado a móvil e interconectado.

---

### Fase 6 — Pruebas en Dispositivo Android Real, Pulido «Premium» y Compilación APK
**Objetivo:** Garantizar estabilidad total, legibilidad en exteriores y experiencia sin fricciones antes del viaje.

- **Tareas:**
  1. **Prueba en modo avión real:** verificar que absolutamente todas las pantallas, textos, tablas, buscador, rutas OSRM y mapas descargados funcionan sin Wi-Fi ni datos móviles.
  2. **Auditoría táctil y visual (dispositivo real Android):**
     - Verificar que ningún texto se corta ni provoca *overflow* en pantallas de 5,8" a 6,8".
     - Probar el **Modo Alto Contraste** en exterior a plena luz del sol.
     - Comprobar todos los enlaces externos (Booking, aerolíneas, ferris, agencias de coche, `tickets.hh.gr`) y el lanzamiento a **Google Maps** en modo coche.
  3. **Optimización de rendimiento y tamaño del APK:** compresión de recursos, *tree-shaking* de iconos y compilación release (`flutter build apk --release` y opción `split-per-abi` para APK más ligero).
  4. Documentar en `mobile/README.md` cómo actualizar los JSON desde `web/data/` y regenerar el APK en 2 comandos.
- **Entregable:** APK Release firmado y probado, listo para instalar en los móviles del viaje.

---

### Fase 7 (Fase Posterior) — Sistema de Audioguías Offline (MP3/M4A)
**Objetivo:** Añadir audioguías narradas con voz IA natural en español para los monumentos y sitios clave del viaje, con reproducción 100 % offline y sin interrumpir la navegación por la app.

- **7.1 Diseño de Datos y Producción de Audios:**
  - Crear catálogo `mobile/assets/audio/audioguias.json` vinculado por `monumentId` e `islandId` (título, duración, isla, monumento, guión de texto sincronizado, nombre de archivo MP3/M4A y tamaño).
  - Redactar guiones amenos, históricos y prácticos (3–6 minutos por sitio clave: Delos, Palacio del Gran Maestre, Lindos, Asclepeion de Kos, Teatro de Milos, Ekatontapiliani, Portara de Naxos, etc.) y generarlos en formato **M4A (AAC 64–96 kbps)** para equilibrar máxima calidad vocal y peso reducido (~2–3 MB por audioguía).
- **7.2 Reproductor de Audio Nativo (`just_audio` + `audio_service`):**
  - **Mini-player flotante persistente** sobre el Bottom Navigation Bar cuando haya una audioguía reproduciéndose (permite seguir viendo el mapa o las fotos mientras escuchas).
  - **Pantalla de reproductor completo:** carátula del sitio, botones grandes de Play/Pausa, retroceder/avanzar **15 segundos**, selector de velocidad (`0.85x / 1.0x / 1.25x`), barra de progreso y pestaña **«Leer guión»** para seguir el texto si hay ruido ambiente.
  - **Controles en pantalla de bloqueo y notificación de Android** (y pausa automática si entra una llamada o instrucción de Google Maps).
- **7.3 Integración y Uso Offline:**
  - Botón grande **«🎧 Escuchar audioguía»** visible directamente en la ficha de cada monumento, en el detalle del día y en los marcadores del mapa OSM.
  - Sección **Audioguías** activada en el Home y en el Drawer, agrupada por isla, con estado de disponibilidad 100 % offline (empaquetadas en el APK o gestionadas por lotes de isla).
- **Entregable:** Módulo completo de audioguías offline integrado en la app Android.

---

## 8. Criterios de Calidad y Verificación (*Definition of Done*)

La versión móvil se considerará terminada cuando cumpla todos estos puntos:
- [ ] **Coherencia total con la web:** los 22 días, 9 islas, 7 alojamientos (A y B), 3 vuelos, 7 ferris, 21 días de coche SCDW, 37 monumentos, presupuesto v2.0 y auditoría coinciden al 100 % con `web/data/`.
- [ ] **Cero fricción táctil:** todos los botones, enlaces, filas de tabla y pestañas cumplen tamaño táctil cómodo (≥ 48–56 dp).
- [ ] **Mapas OSM en todos los desplazamientos:** ningún traslado en coche o a pie carece de mapa OSM interactivo con ruta real y botón directo a **Google Maps**.
- [ ] **Offline verificado:** la app arranca y opera al 100 % en modo avión (incluyendo mapas previamente cacheados por isla).
- [ ] **Interconexión verificada:** se puede navegar en 1–2 toques entre cualquier día, isla, monumento, alojamiento, transporte y mapa.
- [ ] **Legibilidad exterior:** el tema corporativo Egeo Claro y el Modo Alto Contraste Sol ofrecen contraste óptimo y estética *premium*.
- [ ] **Preparada para Fase 7:** arquitectura lista para enchufar las audioguías MP3/M4A sin refactorizar las pantallas existentes.
