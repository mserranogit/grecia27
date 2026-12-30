# Guías y Textos para Audioguías — Grecia 2027

Carpeta maestra **compartida entre la versión web (`web/`) y la aplicación móvil Flutter (`mobile/`)**.

## Convención de organización

```text
guias/
├── README.md
├── catalogo_mykonos.json          # Índice estructurado de pistas (vinculadas a monumentId)
├── catalogo_delos.json            # Índice estructurado de pistas de Delos (UNESCO)
├── mykonos/
│   ├── texto/                     # Guiones en Markdown listos para leer o narrar
│   │   ├── 00_historia_general_mykonos.md
│   │   ├── 01_panagia_paraportiani.md
│   │   ├── 02a_museo_arqueologico_historia_rinia.md
│   │   ├── 02b_museo_arqueologico_pithos_troya.md
│   │   ├── 03_faro_armenistis.md
│   │   ├── 04_paleokastro_ano_mera.md
│   │   ├── 05_monasterio_panagia_tourliani.md
│   │   ├── 06_molinos_kato_mili_y_little_venice.md
│   │   ├── 07_museo_maritimo_del_egeo.md
│   │   └── 08_casa_tradicional_de_lena.md
│   └── audio/                     # Audios generados (.m4a)
└── delos/
    ├── texto/
    │   ├── 00_historia_general_delos.md
    │   ├── 01_santuario_apolo_y_artemisa.md
    │   ├── 02_terraza_de_los_leones.md
    │   ├── 03a_teatro_y_gran_cisterna.md
    │   ├── 03b_casas_de_los_mosaicos.md
    │   ├── 04_museo_arqueologico_delos.md
    │   └── 05_monte_kynthos.md
    └── audio/                     # Audios generados (.m4a)
```

## Estructura de cada guion (`.md`)

1. **Metadatos** (ID de pista, `monumentId`, duración estimada, momento recomendado).
2. **Sección `## Guion de narración`**: texto limpio y conversacional en español, listo para leer en voz alta o convertir directamente a audio **M4A/MP3** con voz IA natural (sin URLs ni listas robóticas).
3. **Sección `## Notas prácticas (no narrar)`**: horarios, tarifas UE 65+ y accesibilidad, separada del guion hablado para que el generador de voz no la lea.

## Estado por isla (Itinerario v3.0 — solo Cícladas)
- [x] Mykonos (10 pistas, 24,29 min)
- [x] Delos (UNESCO) (7 pistas, 17,02 min)
- [ ] Syros
- [ ] Paros y Antíparos
- [ ] Naxos y Koufonisia
- [ ] Milos y Kimolos
