# Grecia 2027 · App Móvil (Flutter · Android) — v1.3.0 (100 % Offline + Audioguías embebidas)

Aplicación móvil nativa **100 % offline** para Android del viaje *Gran Ruta de las Cícladas 2027* (24 de mayo – 10 de junio de 2027 · **18 días / 17 noches · 9 islas en 5 bases**).

> Plan maestro por fases: [`../documentos/planes/plan-viaje-movil.md`](../documentos/planes/plan-viaje-movil.md)

## Características incluidas (Fases 0–7)

- **Identidad visual «Egeo Premium»** con 3 modos instantáneos: **Egeo Claro**, **Modo Sol (Alto Contraste AAA)** y **Oscuro Azul Noche**.
- **Fuentes offline:** `Outfit` y `Plus Jakarta Sans` empaquetadas localmente en `assets/fonts/`.
- **Datos 100 % empaquetados offline:** los 9 JSON sincronizados desde `../web/data/` + `assets/data/rutas_osrm.json` (`144` tramos reales por carretera y a pie vía OSRM + `7` trazados marítimos).
- **Inicio (Home Premium):** tarjeta inteligente **«Hoy en el viaje»** (cuenta atrás / día actual / resumen), barra de búsqueda en 1 toque y cuadrícula de botones grandes táctiles (`≥ 48–54 dp`).
- **Menú deslizante lateral (Drawer)** con submenús desplegables de los 18 días y 9 islas, selector de tema y acceso al Gestor de Mapas Offline.
- **Vistas múltiples contextuales (Bottom Navigation Bar):** alterna entre `Tarjetas` / `Tabla compacta` / `Mapa OSM` en Programa Diario, Islas, Alojamientos, Desplazamientos y Monumentos.
- **Mapas OpenStreetMap (`flutter_map`):** polilíneas reales diferenciadas (coche / a pie / ferry / vuelo), marcadores tipados con *bottom sheet*, **Gestor de descarga offline por isla** y botón directo a **Google Maps** para navegación GPS en coche.
- **Interconexión total y Buscador Global:** navegación en 1 toque entre 18 días, 9 islas cicládicas, 5 alojamientos (Opción A/B), 2 vuelos Open-Jaw, 8 ferris, 17 días de coche SCDW (68 años sin recargo), 50 monumentos/parajes, presupuesto v3.0 (`4.576 €` base A / `4.967 €` base B), auditoría, alternativas A–C y webs oficiales.
- **Audioguías Offline (Fase 7):** 9 catálogos, **61 guiones** y **61 audios M4A** (`68,81 MB`, `100,75 min`, `50/50` monumentos + 9 historias generales) **incluidos directamente dentro del APK** para funcionar **100 % en modo avión** sin descargas ni cobertura. Reproductor `just_audio` con **mini-player persistente**, **reproductor completo** (`-15s/+15s`, velocidad `0.9×–1.25×`, lector de guion) y accesos directos en **Home**, **Drawer**, **Monumentos**, **Islas** y **Días**.

## Actualizar datos y regenerar el APK (2 comandos)

### 1. Sincronizar JSON y audioguías desde `web/data/` y `guias/`
```powershell
powershell -ExecutionPolicy Bypass -File .\tool\sync_web_data.ps1
powershell -ExecutionPolicy Bypass -File .\tool\sync_audio_assets.ps1
```
*(Opcional si cambiaron coordenadas o paradas: `python .\tool\generate_osrm_routes.py`)*

### 2. Compilar APK Release optimizado para Android
```powershell
flutter build apk --release --split-per-abi
```
Los APK listos para instalar quedan en `build/app/outputs/flutter-apk/`:
- `app-arm64-v8a-release.apk` (móviles Android modernos de 64 bits — el más ligero y recomendado).
- `app-armeabi-v7a-release.apk` (móviles Android más antiguos de 32 bits).
- `app-x86_64-release.apk` (emuladores).

Para un único APK universal compatible con cualquier móvil:
```powershell
flutter build apk --release
```

## Verificación de calidad

```powershell
flutter analyze
flutter test
```
