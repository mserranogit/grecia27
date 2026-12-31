/**
 * ITINERARIO ISLAS GRIEGAS (CÍCLADAS v3.0) - 24 MAYO AL 10 JUNIO 2027
 * Base de datos maestra y cargador modular de datos JSON
 *
 * Carga los datos desde los ficheros independientes en /data/:
 * - viaje_config.json (configuración del viaje, fechas, perfil, viajeros)
 * - presupuesto.json (auditoría económica, Cuadro 8, partidas y previsiones)
 * - itinerario.json (programa diario 1 al 18, waypoints y mapas)
 * - vuelos.json (2 vuelos Open-Jaw: MAD→JMK y MLO→ATH→MAD)
 * - ferris.json (8 travesías marítimas en Cícladas)
 * - alojamientos.json (5 bases de alojamiento A/B)
 * - coches_alquiler.json (17 días de alquiler con cobertura SCDW Cero Franquicia)
 * - monumentos.json (monumentos y parajes naturales con Tarifa Senior UE 65+)
 * - islas.json (fichas insulares, geolocalización y justificación de estancias)
 */

let ITINERARY_DATA = {
  tripConfig: {},
  tripInfo: {},
  recursosYWebs: {},
  presupuesto: {},
  auditCuadro8: {},
  daysJustification: [],
  flights: [],
  ferries: [],
  accommodations: [],
  carRentals: { rentals: [] },
  monumentsByIsland: [],
  islands: [],
  days: []
};

/**
 * Función asíncrona principal para cargar todos los ficheros JSON
 */
async function loadGreciaData() {
  try {
    const basePath = './data';
    const v = '3.2.0';
    const loadJson = (file) => fetch(`${basePath}/${file}?v=${v}`, { cache: 'no-cache' }).then(r => {
      if (!r.ok) throw new Error(`HTTP ${r.status} al cargar ${file}`);
      return r.json();
    });

    const [
      viajeConfig,
      presupuesto,
      itinerario,
      vuelos,
      ferris,
      alojamientos,
      coches,
      monumentos,
      islas
    ] = await Promise.all([
      loadJson('viaje_config.json'),
      loadJson('presupuesto.json'),
      loadJson('itinerario.json'),
      loadJson('vuelos.json'),
      loadJson('ferris.json'),
      loadJson('alojamientos.json'),
      loadJson('coches_alquiler.json'),
      loadJson('monumentos.json'),
      loadJson('islas.json')
    ]);

    // Asignación de datos estructurados
    ITINERARY_DATA.tripConfig = viajeConfig.viaje || viajeConfig;
    ITINERARY_DATA.tripInfo = viajeConfig.tripInfo || viajeConfig.viaje || {};
    ITINERARY_DATA.recursosYWebs = viajeConfig.recursosYWebs || {};
    ITINERARY_DATA.presupuesto = presupuesto || {};
    ITINERARY_DATA.auditCuadro8 = presupuesto.auditCuadro8 || {};
    
    // Unificación de fuente: daysJustification se extrae directamente de islas.json
    ITINERARY_DATA.daysJustification = (islas || []).filter(isl => isl.justification).map(isl => ({
      island: isl.name,
      badge: isl.justification.badge,
      days: isl.justification.days,
      nights: isl.justification.nights,
      monuments: isl.justification.monuments,
      beaches: isl.justification.beaches,
      activities: isl.justification.activities,
      whyDays: isl.justification.whyDays
    }));

    ITINERARY_DATA.days = itinerario || [];
    ITINERARY_DATA.flights = vuelos || [];
    ITINERARY_DATA.ferries = ferris || [];
    ITINERARY_DATA.accommodations = alojamientos || [];
    ITINERARY_DATA.carRentals = coches || {};
    ITINERARY_DATA.monumentsByIsland = monumentos || [];
    ITINERARY_DATA.islands = islas || [];

    // Compatibilidad global en window
    window.ITINERARY_DATA = ITINERARY_DATA;

    console.info('✓ Base de datos modular Grecia 2027 cargada con éxito desde ficheros JSON (con presupuesto.json e islas.json unificados).');
    return ITINERARY_DATA;
  } catch (error) {
    console.warn('Aviso al cargar JSON (posible ejecución local file:// sin servidor web):', error);
    return ITINERARY_DATA;
  }
}

// Ejecución inmediata si el entorno ya permite fetch
if (typeof window !== 'undefined') {
  window.ITINERARY_DATA = ITINERARY_DATA;
  window.loadGreciaData = loadGreciaData;
}
