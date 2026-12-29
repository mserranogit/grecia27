#!/usr/bin/env python3
"""Genera audioguías M4A de alta calidad en español a partir de guias/catalogo_<isla>.json.

Pipeline:
  1. Extrae exclusivamente la sección `## Guion de narración` de cada Markdown.
  2. Sintetiza voz neural en español con `edge-tts` (por defecto `es-ES-ElviraNeural`, ritmo `-5%`).
  3. Normaliza volumen (-16 LUFS) y codifica con `ffmpeg` a M4A (AAC 96 kbps, 44.1 kHz, mono, +faststart)
     con metadatos de título/álbum para reproducción impecable en móvil y web.
  4. Actualiza `catalogo_<isla>.json` con duración real, tamaño y estado `audio_ready`.

Uso:
    python guias/generar_audios.py mykonos
    python guias/generar_audios.py mykonos --voice es-ES-AlvaroNeural --rate -4%
"""

from __future__ import annotations

import argparse
import asyncio
import json
import pathlib
import re
import subprocess
import sys
import tempfile
from typing import Any

import edge_tts
from mutagen.mp4 import MP4

REPO_ROOT = pathlib.Path(__file__).resolve().parents[1]
GUIAS_DIR = REPO_ROOT / "guias"

DEFAULT_VOICE = "es-ES-ElviraNeural"
DEFAULT_RATE = "-5%"


def extract_narration_text(md_path: pathlib.Path) -> str:
    """Extrae únicamente el texto hablado dentro de `## Guion de narración`."""
    raw = md_path.read_text(encoding="utf-8")
    if "## Guion de narración" not in raw:
        raise ValueError(f"No se encontró la sección '## Guion de narración' en {md_path}")

    after_header = raw.split("## Guion de narración", 1)[1]
    spoken = re.split(r"\n---\s*\n|\n##\s+", after_header, maxsplit=1)[0]

    # Limpieza de posibles marcas Markdown residuales
    spoken = re.sub(r"\*\*([^*]+)\*\*", r"\1", spoken)
    spoken = re.sub(r"\*([^*]+)\*", r"\1", spoken)
    spoken = re.sub(r"`([^`]+)`", r"\1", spoken)
    spoken = re.sub(r"\n{3,}", "\n\n", spoken)
    return spoken.strip()


async def synthesize_to_mp3(text: str, out_mp3: pathlib.Path, voice: str, rate: str) -> None:
    communicate = edge_tts.Communicate(text=text, voice=voice, rate=rate)
    await communicate.save(str(out_mp3))


def master_to_m4a(
    src_mp3: pathlib.Path,
    dst_m4a: pathlib.Path,
    title: str,
    island_name: str,
    track_number: int,
    total_tracks: int,
) -> None:
    dst_m4a.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(src_mp3),
        "-af",
        "loudnorm=I=-16:TP=-1.5:LRA=11",
        "-ac",
        "1",
        "-ar",
        "44100",
        "-c:a",
        "aac",
        "-b:a",
        "96k",
        "-movflags",
        "+faststart",
        "-metadata",
        f"title={title}",
        "-metadata",
        f"album=Grecia 2027 · {island_name}",
        "-metadata",
        "artist=Audioguía Grecia 2027",
        "-metadata",
        f"track={track_number}/{total_tracks}",
        str(dst_m4a),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, check=False)
    if res.returncode != 0:
        raise RuntimeError(f"ffmpeg falló en {dst_m4a.name}: {res.stderr.strip()}")


async def process_island(
    island_id: str,
    voice: str,
    rate: str,
    force: bool = False,
) -> int:
    catalog_path = GUIAS_DIR / f"catalogo_{island_id}.json"
    if not catalog_path.exists():
        print(f"Error: no existe {catalog_path}", file=sys.stderr)
        return 1

    catalog: dict[str, Any] = json.loads(catalog_path.read_text(encoding="utf-8"))
    tracks: list[dict[str, Any]] = catalog["tracks"]
    island_name = catalog.get("islandName", island_id.capitalize())
    total_tracks = len(tracks)

    print(f"=== Generando {total_tracks} audioguías para {island_name} ===")
    print(f"Voz: {voice} | Velocidad: {rate} | Formato: M4A (AAC 96 kbps, 44.1 kHz, -16 LUFS)")

    total_seconds = 0.0
    total_bytes = 0

    with tempfile.TemporaryDirectory(prefix="grecia27_tts_") as tmpdir:
        tmp_path = pathlib.Path(tmpdir)
        for idx, track in enumerate(tracks, start=1):
            script_path = REPO_ROOT / track["scriptPath"]
            audio_rel = track.get("audioPath") or f"guias/{island_id}/audio/{track['audioFile']}"
            audio_path = REPO_ROOT / audio_rel
            track["audioPath"] = audio_rel

            if audio_path.exists() and not force:
                print(f"  [{idx:02d}/{total_tracks:02d}] Saltando (ya existe): {audio_path.name}")
            else:
                narration = extract_narration_text(script_path)
                words = len(narration.split())
                tmp_mp3 = tmp_path / f"{track['trackId']}.mp3"

                print(f"  [{idx:02d}/{total_tracks:02d}] Sintetizando {audio_path.name} ({words} palabras)...", flush=True)
                await synthesize_to_mp3(narration, tmp_mp3, voice=voice, rate=rate)
                master_to_m4a(
                    tmp_mp3,
                    audio_path,
                    title=track["title"],
                    island_name=island_name,
                    track_number=idx,
                    total_tracks=total_tracks,
                )

            mp4 = MP4(str(audio_path))
            duration_s = round(float(mp4.info.length), 1)
            size_b = audio_path.stat().st_size
            total_seconds += duration_s
            total_bytes += size_b

            track["durationSeconds"] = duration_s
            track["estimatedMinutes"] = round(duration_s / 60.0, 2)
            track["sizeBytes"] = size_b
            track["voice"] = voice
            track["rate"] = rate
            track["status"] = "audio_ready"

            print(
                f"          -> OK {duration_s/60.0:.2f} min ({size_b/1024/1024:.2f} MB)",
                flush=True,
            )

    catalog["totalDurationSeconds"] = round(total_seconds, 1)
    catalog["estimatedTotalMinutes"] = round(total_seconds / 60.0, 2)
    catalog["totalSizeBytes"] = total_bytes
    catalog["voice"] = voice
    catalog["rate"] = rate
    catalog["format"] = "m4a (AAC 96 kbps, 44.1 kHz, mono, -16 LUFS)"

    catalog_path.write_text(
        json.dumps(catalog, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )

    print(
        f"\nCompletado: {total_tracks} archivos en guias/{island_id}/audio/ | "
        f"{total_seconds/60.0:.2f} min totales | {total_bytes/1024/1024:.2f} MB"
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Generador de audioguías Grecia 2027")
    parser.add_argument("island", help="ID de la isla (ej. mykonos)")
    parser.add_argument("--voice", default=DEFAULT_VOICE, help="Voz neural edge-tts")
    parser.add_argument("--rate", default=DEFAULT_RATE, help="Ajuste de velocidad (ej. -5%, +0%)")
    parser.add_argument("--force", action="store_true", help="Regenerar audios existentes")
    args = parser.parse_args()
    return asyncio.run(process_island(args.island, args.voice, args.rate, args.force))


if __name__ == "__main__":
    raise SystemExit(main())
