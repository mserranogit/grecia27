#!/usr/bin/env python3
"""Precalcula rutas reales (coche y a pie) usando OSRM para la app móvil Grecia 2027.

Lee mobile/assets/data/itinerario.json, islas.json y ferris.json y genera
mobile/assets/data/rutas_osrm.json con:
  - Polilíneas comprimidas (Google Polyline5) reales por carretera/sendero.
  - Distancia (km) y duración estimada (min) por tramo y total del día/isla.
  - Detección automática de saltos marítimos (ferry) o aéreos (vuelo) para no
    trazar carreteras imposibles sobre el Egeo.
  - Respaldo automático a línea recta/coordenadas del JSON si OSRM falla.

Uso:
    python mobile/tool/generate_osrm_routes.py
"""

from __future__ import annotations

import json
import math
import pathlib
import sys
import time
import urllib.error
import urllib.request
from typing import Any

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
DATA_DIR = REPO_ROOT / "mobile" / "assets" / "data"
OUTPUT_PATH = DATA_DIR / "rutas_osrm.json"

OSRM_DRIVING_BASE = "https://router.project-osrm.org/route/v1/driving"
OSRM_FOOT_BASE = "https://routing.openstreetmap.de/routed-foot/route/v1/foot"
USER_AGENT = "Grecia2027MobileRouteBuilder/1.0"

# Distancia máxima (km) entre dos paradas consecutivas antes de asumir cruce marítimo o aéreo.
MAX_ROAD_JUMP_KM = 90.0
# En islas pequeñas, paradas muy cercanas (<2.5 km) con tipo paseo/monumento se pueden marcar a pie.
WALKING_ISLAND_IDS = {"delos", "koufonisia"}


def haversine_km(lat1: float, lng1: float, lat2: float, lng2: float) -> float:
    r = 6371.0
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    dphi = math.radians(lat2 - lat1)
    dlng = math.radians(lng2 - lng1)
    a = math.sin(dphi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(dlng / 2) ** 2
    return 2 * r * math.asin(min(1.0, math.sqrt(a)))


def encode_polyline(points: list[tuple[float, float]]) -> str:
    """Codifica una lista de tuplas (lat, lng) en Google Polyline5."""
    result: list[str] = []
    prev_lat = 0
    prev_lng = 0
    for lat, lng in points:
        lat_i = round(lat * 1e5)
        lng_i = round(lng * 1e5)
        for delta in (lat_i - prev_lat, lng_i - prev_lng):
            v = ~(delta << 1) if delta < 0 else (delta << 1)
            while v >= 0x20:
                result.append(chr((0x20 | (v & 0x1F)) + 63))
                v >>= 5
            result.append(chr(v + 63))
        prev_lat, prev_lng = lat_i, lng_i
    return "".join(result)


def decode_polyline(encoded: str) -> list[tuple[float, float]]:
    points: list[tuple[float, float]] = []
    idx = 0
    lat = 0
    lng = 0
    length = len(encoded)
    while idx < length:
        for is_lng in (False, True):
            shift = 0
            result = 0
            while True:
                b = ord(encoded[idx]) - 63
                idx += 1
                result |= (b & 0x1F) << shift
                shift += 5
                if b < 0x20:
                    break
            delta = ~(result >> 1) if (result & 1) else (result >> 1)
            if is_lng:
                lng += delta
            else:
                lat += delta
        points.append((lat / 1e5, lng / 1e5))
    return points


def query_osrm(
    p1: tuple[float, float],
    p2: tuple[float, float],
    profile: str = "driving",
    retries: int = 2,
) -> dict[str, Any] | None:
    """Consulta OSRM para un tramo entre p1=(lat,lng) y p2=(lat,lng)."""
    base = OSRM_FOOT_BASE if profile == "foot" else OSRM_DRIVING_BASE
    url = (
        f"{base}/{p1[1]:.6f},{p1[0]:.6f};{p2[1]:.6f},{p2[0]:.6f}"
        "?overview=full&geometries=polyline&steps=false"
    )
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    for attempt in range(retries + 1):
        try:
            with urllib.request.urlopen(req, timeout=15) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            if data.get("code") == "Ok" and data.get("routes"):
                route = data["routes"][0]
                return {
                    "polyline": route["geometry"],
                    "distanceKm": round(route["distance"] / 1000.0, 2),
                    "durationMin": round(route["duration"] / 60.0, 1),
                    "source": "osrm",
                }
            return None
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
            if attempt < retries:
                time.sleep(0.9 * (attempt + 1))
            else:
                return None
    return None


def classify_segment(
    wp1: dict[str, Any],
    wp2: dict[str, Any],
    day_island_id: str,
    day_logistics_type: str,
) -> str:
    """Determina si el tramo entre wp1 y wp2 es driving, foot, sea o air."""
    lat1, lng1 = float(wp1["coords"][0]), float(wp1["coords"][1])
    lat2, lng2 = float(wp2["coords"][0]), float(wp2["coords"][1])
    dist = haversine_km(lat1, lng1, lat2, lng2)

    t1 = str(wp1.get("type", "")).lower()
    t2 = str(wp2.get("type", "")).lower()
    n1 = str(wp1.get("name", "")).lower()
    n2 = str(wp2.get("name", "")).lower()
    log_low = day_logistics_type.lower()

    # Salto aéreo entre aeropuertos o distancia muy larga
    if (t1 == "airport" and t2 == "airport") or dist > MAX_ROAD_JUMP_KM:
        return "air" if ("vuelo" in log_low or t1 == "airport" or t2 == "airport") else "sea"

    # Cruces explícitos en ferry/barco entre puertos o islas distintas
    if t1 == "port" and t2 == "port" and dist > 2.0:
        return "sea"
    if ("delos" in n1) != ("delos" in n2) and dist > 1.5:
        return "sea"
    if ("koufonisi" in n1 or "koufonisia" in n1) != ("koufonisi" in n2 or "koufonisia" in n2) and dist > 2.0:
        return "sea"
    if ("kimolos" in n1 or "psathi" in n1 or "ellinika" in n1 or "skiadi" in n1 or "prassa" in n1) != (
        "kimolos" in n2 or "psathi" in n2 or "ellinika" in n2 or "skiadi" in n2 or "prassa" in n2
    ) and dist > 2.0:
        return "sea"
    is_pounta_1 = "pounta" in n1 or "pounda" in n1
    is_pounta_2 = "pounta" in n2 or "pounda" in n2
    if is_pounta_1 != is_pounta_2 and (
        "antíparos" in n1 or "antiparos" in n1 or "antíparos" in n2 or "antiparos" in n2
    ):
        return "sea"

    # Isla peatonal o paseo corto dentro de la misma chora/recinto
    if day_island_id in WALKING_ISLAND_IDS and ("delos" in n1 and "delos" in n2):
        return "foot"
    if dist < 0.75 and t1 in ("monument", "beach", "village") and t2 in ("monument", "beach", "village"):
        return "foot"
    if day_island_id == "mykonos" and dist < 1.2 and (
        ("paraportiani" in n1 or "molinos" in n1 or "venice" in n1)
        and ("paraportiani" in n2 or "molinos" in n2 or "venice" in n2)
    ):
        return "foot"

    return "driving"


def make_fallback_segment(
    p1: tuple[float, float],
    p2: tuple[float, float],
    mode: str,
) -> dict[str, Any]:
    dist = round(haversine_km(p1[0], p1[1], p2[0], p2[1]), 2)
    if mode == "driving":
        speed_kmh = 38.0
    elif mode == "foot":
        speed_kmh = 4.2
    elif mode == "sea":
        speed_kmh = 28.0
    else:
        speed_kmh = 650.0
    duration = round((dist / speed_kmh) * 60.0, 1) if dist > 0 else 0.0
    return {
        "polyline": encode_polyline([p1, p2]),
        "distanceKm": dist,
        "durationMin": duration,
        "source": "straight_fallback",
    }


def build_segments_for_waypoints(
    waypoints: list[dict[str, Any]],
    island_id: str,
    logistics_type: str,
    label: str,
) -> dict[str, Any]:
    segments: list[dict[str, Any]] = []
    total_driving_km = 0.0
    total_driving_min = 0.0
    total_foot_km = 0.0
    total_foot_min = 0.0
    osrm_hits = 0
    osrm_misses = 0

    for i in range(len(waypoints) - 1):
        wp1 = waypoints[i]
        wp2 = waypoints[i + 1]
        p1 = (float(wp1["coords"][0]), float(wp1["coords"][1]))
        p2 = (float(wp2["coords"][0]), float(wp2["coords"][1]))

        if haversine_km(p1[0], p1[1], p2[0], p2[1]) < 0.02:
            continue

        mode = classify_segment(wp1, wp2, island_id, logistics_type)
        seg_data: dict[str, Any] | None = None

        if mode in ("driving", "foot"):
            seg_data = query_osrm(p1, p2, profile=mode)
            time.sleep(0.35)
            # Evitar rutas absurdas por ferry devueltas por OSRM (p.ej. >2.8x distancia lineal y >25 km)
            if seg_data is not None:
                straight = haversine_km(p1[0], p1[1], p2[0], p2[1])
                if straight > 3.0 and seg_data["distanceKm"] > max(25.0, straight * 3.5):
                    print(f"    [SEA?] {label}: {wp1['name']} -> {wp2['name']} OSRM={seg_data['distanceKm']}km vs linea={straight:.1f}km -> marcando sea")
                    mode = "sea"
                    seg_data = None

        if seg_data is None:
            seg_data = make_fallback_segment(p1, p2, mode)
            if mode in ("driving", "foot"):
                osrm_misses += 1
        else:
            osrm_hits += 1

        if mode == "driving":
            total_driving_km += seg_data["distanceKm"]
            total_driving_min += seg_data["durationMin"]
        elif mode == "foot":
            total_foot_km += seg_data["distanceKm"]
            total_foot_min += seg_data["durationMin"]

        segments.append(
            {
                "from": wp1["name"],
                "to": wp2["name"],
                "fromCoords": [round(p1[0], 5), round(p1[1], 5)],
                "toCoords": [round(p2[0], 5), round(p2[1], 5)],
                "mode": mode,
                **seg_data,
            }
        )

    return {
        "totalDrivingKm": round(total_driving_km, 2),
        "totalDrivingMin": round(total_driving_min, 1),
        "totalFootKm": round(total_foot_km, 2),
        "totalFootMin": round(total_foot_min, 1),
        "osrmSegments": osrm_hits,
        "fallbackSegments": osrm_misses,
        "segments": segments,
    }


def main() -> int:
    if not (DATA_DIR / "itinerario.json").exists():
        print("Error: falta mobile/assets/data/itinerario.json. Ejecuta primero sync_web_data.ps1", file=sys.stderr)
        return 1

    itinerario = json.loads((DATA_DIR / "itinerario.json").read_text(encoding="utf-8"))
    islas = json.loads((DATA_DIR / "islas.json").read_text(encoding="utf-8"))
    ferris = json.loads((DATA_DIR / "ferris.json").read_text(encoding="utf-8"))

    days_out: dict[str, Any] = {}
    islands_out: dict[str, Any] = {}
    ferries_out: dict[str, Any] = {}

    total_osrm = 0
    total_fallback = 0

    print("=== Precalculando rutas OSRM para los 22 días ===")
    for day in itinerario:
        day_num = int(day["day"])
        island_id = str(day.get("islandId", ""))
        logistics_type = str(day.get("logistics", {}).get("type", ""))
        waypoints = day.get("waypoints", [])
        label = f"Día {day_num:02d} ({island_id})"

        result = build_segments_for_waypoints(waypoints, island_id, logistics_type, label)
        total_osrm += result["osrmSegments"]
        total_fallback += result["fallbackSegments"]
        days_out[str(day_num)] = {
            "day": day_num,
            "islandId": island_id,
            **result,
        }
        print(
            f"  {label}: coche {result['totalDrivingKm']} km ({result['totalDrivingMin']} min) | "
            f"pie {result['totalFootKm']} km | osrm={result['osrmSegments']} fb={result['fallbackSegments']}"
        )

    print("\n=== Precalculando circuitos por isla ===")
    # Para cada isla, combinamos los waypoints únicos en orden de sus días (excluyendo aeropuertos de Madrid/Atenas)
    for isla in islas:
        isl_id = isla["id"]
        seen: set[tuple[int, int]] = set()
        combined_wps: list[dict[str, Any]] = []
        for day in itinerario:
            if day.get("islandId") != isl_id:
                continue
            for wp in day.get("waypoints", []):
                lat, lng = float(wp["coords"][0]), float(wp["coords"][1])
                if lat < 35.5 or lat > 38.0 or lng < 23.0 or lng > 29.0:
                    continue
                key = (round(lat * 1000), round(lng * 1000))
                if key not in seen:
                    seen.add(key)
                    combined_wps.append(wp)

        if len(combined_wps) >= 2:
            result = build_segments_for_waypoints(
                combined_wps, isl_id, "Coche", f"Isla {isl_id}"
            )
            total_osrm += result["osrmSegments"]
            total_fallback += result["fallbackSegments"]
        else:
            result = {
                "totalDrivingKm": 0.0,
                "totalDrivingMin": 0.0,
                "totalFootKm": 0.0,
                "totalFootMin": 0.0,
                "osrmSegments": 0,
                "fallbackSegments": 0,
                "segments": [],
            }

        islands_out[isl_id] = {
            "islandId": isl_id,
            "name": isla["name"],
            **result,
        }
        print(
            f"  Isla {isl_id}: {len(combined_wps)} paradas | "
            f"coche {result['totalDrivingKm']} km | osrm={result['osrmSegments']} fb={result['fallbackSegments']}"
        )

    print("\n=== Generando trazados marítimos de ferris ===")
    for fe in ferris:
        dep = fe["ports"]["dep"]
        arr = fe["ports"]["arr"]
        p1 = (float(dep["coords"][0]), float(dep["coords"][1]))
        p2 = (float(arr["coords"][0]), float(arr["coords"][1]))
        seg = make_fallback_segment(p1, p2, "sea")
        ferries_out[fe["id"]] = {
            "id": fe["id"],
            "route": fe["route"],
            "from": dep["name"],
            "to": arr["name"],
            "mode": "sea",
            **seg,
        }

    payload = {
        "schemaVersion": 1,
        "generatedAt": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "encoding": "polyline5",
        "stats": {
            "days": len(days_out),
            "islands": len(islands_out),
            "ferries": len(ferries_out),
            "osrmSegments": total_osrm,
            "fallbackSegments": total_fallback,
        },
        "days": days_out,
        "islands": islands_out,
        "ferries": ferries_out,
    }

    OUTPUT_PATH.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    size_kb = OUTPUT_PATH.stat().st_size / 1024.0
    print(f"\nGuardado {OUTPUT_PATH} ({size_kb:.1f} KB) | osrm={total_osrm} | fallback={total_fallback}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
