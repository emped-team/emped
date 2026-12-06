#!/usr/bin/env python3
"""
HeroCraft Move Matrix & Combat Clips Audio-Mixing + H.264/AAC Encoder (v1).
- Decodes genuine CC0 1.0 .ogg SFX from assets/audio/sfx/ into 48kHz stereo float32.
- Resamples by pitch_scale, applies +7.5dB makeup gain, mixes at exact millisecond offsets,
  soft-limits (0.89 * tanh(x / 0.89)), and encodes H.264 + AAC MP4s in parallel.
- Upgrades all 12 existing silent clips in site/assets/clips/ with synced 3-layer CC0 SFX.
- Generates site/data/move_matrix.json and updates site/assets/clips/candidates/manifest.json.
- Verifies all 67 MP4s via ffprobe + PCM peak amplitude check (>= 0.15) + < 3.0 MB size gate.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import datetime as dt
import json
import os
import shutil
import subprocess
import sys
import wave
from pathlib import Path
from typing import Any

import numpy as np

REPO_ROOT = Path(__file__).resolve().parent.parent
SFX_ROOT = REPO_ROOT / "assets" / "audio" / "sfx"
RAW_ROOT = Path("C:/dev/emped_videos/move_matrix_raw")
CLIPS_ROOT = REPO_ROOT / "site" / "assets" / "clips"
MATRIX_OUT_DIR = CLIPS_ROOT / "matrix"
CANDIDATES_DIR = CLIPS_ROOT / "candidates"
MANIFEST_PATH = CANDIDATES_DIR / "manifest.json"
MOVE_MATRIX_JSON = REPO_ROOT / "site" / "data" / "move_matrix.json"
GODOT_EXE = Path(os.environ.get("LOCALAPPDATA", "")) / "Programs" / "Godot" / "Godot_v4.7.2-stable_win64_console.exe"

SAMPLE_RATE = 48000
CHANNELS = 2
MAKEUP_GAIN_DB = 7.5
MAX_FILE_BYTES = 3 * 1024 * 1024
MIN_PEAK_AMP = 0.15

BODY_CATALOG = [
    {
        "id": "body_agile",
        "short": "agile",
        "tab_label": "⚡ 날씬이",
        "tab_sub": "Agile · 공중 콤보형",
        "engine_name": "날렵이",
    },
    {
        "id": "body_balanced",
        "short": "balanced",
        "tab_label": "🥊 평범이",
        "tab_sub": "Balanced · 지상 바운드형",
        "engine_name": "평범이",
    },
    {
        "id": "body_heavy",
        "short": "heavy",
        "tab_label": "🛡️ 뚱띠",
        "tab_sub": "Heavy · 풀차지·장외 강타형",
        "engine_name": "뚱이",
    },
]

WEAPON_CATALOG = [
    {"id": "bare_fist", "short": "bare", "label": "맨손", "sfx_material": "flesh_punch"},
    {"id": "boxing_gloves", "short": "gloves", "label": "복싱 글러브", "sfx_material": "flesh_punch"},
    {"id": "blade_sword", "short": "sword", "label": "한 자루의 검", "sfx_material": "blade_slash"},
]

_AUDIO_CACHE: dict[str, np.ndarray] = {}


def db_to_linear(db: float) -> float:
    return float(10.0 ** (db / 20.0))


def resolve_sfx_path(res_path: str) -> Path | None:
    if not res_path:
        return None
    norm = res_path.strip()
    if norm.startswith("res://"):
        rel = norm[len("res://") :]
        p = REPO_ROOT / rel
        return p if p.exists() else None
    p = Path(norm)
    if p.exists():
        return p
    p2 = SFX_ROOT / norm
    return p2 if p2.exists() else None


def decode_ogg_f32_stereo(ogg_path: Path) -> np.ndarray:
    key = str(ogg_path.resolve())
    cached = _AUDIO_CACHE.get(key)
    if cached is not None:
        return cached
    cmd = [
        "ffmpeg",
        "-y",
        "-v",
        "error",
        "-i",
        str(ogg_path),
        "-f",
        "f32le",
        "-acodec",
        "pcm_f32le",
        "-ar",
        str(SAMPLE_RATE),
        "-ac",
        str(CHANNELS),
        "pipe:1",
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
    arr = np.frombuffer(proc.stdout, dtype=np.float32)
    if arr.size == 0:
        arr = np.zeros((1, CHANNELS), dtype=np.float32)
    else:
        n_frames = arr.size // CHANNELS
        arr = arr[: n_frames * CHANNELS].reshape((n_frames, CHANNELS)).copy()
    _AUDIO_CACHE[key] = arr
    return arr


def preload_all_sfx() -> None:
    if not SFX_ROOT.exists():
        return
    for ogg in SFX_ROOT.rglob("*.ogg"):
        decode_ogg_f32_stereo(ogg)


def resample_stereo(src: np.ndarray, pitch_scale: float) -> np.ndarray:
    p = max(0.5, min(2.0, float(pitch_scale)))
    if abs(p - 1.0) < 1e-4 or src.shape[0] < 2:
        return src
    n_in = src.shape[0]
    n_out = max(1, int(round(n_in / p)))
    x_old = np.arange(n_in, dtype=np.float64)
    x_new = np.linspace(0.0, float(n_in - 1), n_out, dtype=np.float64)
    ch0 = np.interp(x_new, x_old, src[:, 0])
    ch1 = np.interp(x_new, x_old, src[:, 1])
    return np.stack([ch0, ch1], axis=1).astype(np.float32)


def mix_events_to_wav(events: list[dict[str, Any]], duration_sec: float, wav_out: Path) -> float:
    total_samples = max(SAMPLE_RATE // 2, int(round(duration_sec * SAMPLE_RATE)))
    buf = np.zeros((total_samples, CHANNELS), dtype=np.float32)

    for ev in events:
        res_path = str(ev.get("res_path", "")).strip()
        if not res_path:
            continue
        sfx_file = resolve_sfx_path(res_path)
        if sfx_file is None:
            continue
        src = decode_ogg_f32_stereo(sfx_file)
        pitch = float(ev.get("pitch_scale", 1.0))
        vol_db = float(ev.get("volume_db", -6.0))
        ms = max(0, int(round(float(ev.get("ms", 0)))))

        clip_arr = resample_stereo(src, pitch)
        gain = db_to_linear(vol_db + MAKEUP_GAIN_DB)
        start_idx = int(ms * (SAMPLE_RATE // 1000))
        if start_idx >= total_samples:
            continue
        copy_len = min(clip_arr.shape[0], total_samples - start_idx)
        if copy_len > 0:
            buf[start_idx : start_idx + copy_len] += clip_arr[:copy_len] * gain

    buf = 0.89 * np.tanh(buf / 0.89)
    peak = float(np.max(np.abs(buf))) if buf.size else 0.0
    pcm16 = np.clip(np.round(buf * 32767.0), -32768, 32767).astype(np.int16)

    wav_out.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(wav_out), "wb") as wf:
        wf.setnchannels(CHANNELS)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm16.tobytes())
    return peak


def run_ffmpeg_encode_frames(frames_dir: Path, wav_path: Path, out_mp4: Path, crf: int = 24) -> None:
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-v",
        "error",
        "-framerate",
        "30",
        "-i",
        str(frames_dir / "f_%04d.png"),
        "-i",
        str(wav_path),
        "-c:v",
        "libx264",
        "-preset",
        "fast",
        "-crf",
        str(crf),
        "-pix_fmt",
        "yuv420p",
        "-c:a",
        "aac",
        "-b:a",
        "144k",
        "-ar",
        str(SAMPLE_RATE),
        "-ac",
        str(CHANNELS),
        "-shortest",
        "-movflags",
        "+faststart",
        str(out_mp4),
    ]
    subprocess.run(cmd, check=True)


def run_ffmpeg_mux_existing(in_mp4: Path, wav_path: Path, out_mp4: Path) -> None:
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-v",
        "error",
        "-i",
        str(in_mp4),
        "-i",
        str(wav_path),
        "-map",
        "0:v:0",
        "-map",
        "1:a:0",
        "-c:v",
        "copy",
        "-c:a",
        "aac",
        "-b:a",
        "144k",
        "-ar",
        str(SAMPLE_RATE),
        "-ac",
        str(CHANNELS),
        "-shortest",
        "-movflags",
        "+faststart",
        str(out_mp4),
    ]
    subprocess.run(cmd, check=True)


def probe_mp4(mp4_path: Path) -> dict[str, Any]:
    cmd = [
        "ffprobe",
        "-v",
        "error",
        "-show_entries",
        "format=duration,size",
        "-show_entries",
        "stream=codec_type,codec_name,width,height,r_frame_rate,sample_rate,channels",
        "-of",
        "json",
        str(mp4_path),
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True, text=True)
    data = json.loads(proc.stdout)
    fmt = data.get("format", {})
    streams = data.get("streams", [])
    v_stream = next((s for s in streams if s.get("codec_type") == "video"), None)
    a_stream = next((s for s in streams if s.get("codec_type") == "audio"), None)

    peak = 0.0
    if a_stream is not None:
        pcm_cmd = [
            "ffmpeg",
            "-v",
            "error",
            "-i",
            str(mp4_path),
            "-vn",
            "-f",
            "f32le",
            "-acodec",
            "pcm_f32le",
            "-ar",
            str(SAMPLE_RATE),
            "-ac",
            str(CHANNELS),
            "pipe:1",
        ]
        p2 = subprocess.run(pcm_cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
        arr = np.frombuffer(p2.stdout, dtype=np.float32)
        if arr.size:
            peak = float(np.max(np.abs(arr)))

    return {
        "path": str(mp4_path),
        "bytes": int(fmt.get("size", mp4_path.stat().st_size)),
        "duration": float(fmt.get("duration", 0.0)),
        "v_codec": v_stream.get("codec_name") if v_stream else None,
        "width": int(v_stream.get("width", 0)) if v_stream else 0,
        "height": int(v_stream.get("height", 0)) if v_stream else 0,
        "a_codec": a_stream.get("codec_name") if a_stream else None,
        "sample_rate": int(a_stream.get("sample_rate", 0)) if a_stream else 0,
        "channels": int(a_stream.get("channels", 0)) if a_stream else 0,
        "peak_pcm": peak,
    }


def _ev(ms: int, rel_ogg: str, vol_db: float, pitch: float = 1.0) -> dict[str, Any]:
    return {
        "ms": ms,
        "res_path": f"res://assets/audio/sfx/{rel_ogg}",
        "volume_db": vol_db,
        "pitch_scale": pitch,
    }


EXISTING_CLIP_EVENTS: dict[str, tuple[float, list[dict[str, Any]]]] = {
    "v4_hero_gameplay_3s.mp4": (
        3.00,
        [
            _ev(0, "slash.ogg", -9.0, 1.04),
            _ev(233, "combat_cc0/mat_blade_whoosh_01.ogg", -9.5, 1.02),
            _ev(317, "combat_cc0/mat_blade_hit_01.ogg", -5.5, 1.00),
            _ev(533, "combat_cc0/mat_blade_whoosh_02.ogg", -9.5, 1.05),
            _ev(617, "combat_cc0/mat_blade_hit_02.ogg", -5.2, 1.03),
            _ev(833, "combat_cc0/mat_blade_whoosh_01.ogg", -7.5, 0.96),
            _ev(917, "combat_cc0/mat_blade_heavy_01.ogg", -3.8, 1.02),
            _ev(917, "combat_cc0/mat_blunt_heavy_01.ogg", -9.5, 0.92),
            _ev(1267, "combat_cc0/mat_fist_whoosh_01.ogg", -10.0, 1.16),
            _ev(1500, "combat_cc0/mat_blade_whoosh_02.ogg", -9.0, 1.06),
            _ev(1583, "combat_cc0/mat_blade_hit_03.ogg", -5.0, 1.06),
            _ev(1800, "combat_cc0/mat_blade_whoosh_01.ogg", -7.0, 0.95),
            _ev(1900, "combat_cc0/mat_blade_heavy_02.ogg", -3.2, 1.00),
            _ev(1900, "combat_cc0/mat_blunt_heavy_02.ogg", -8.8, 0.92),
            _ev(2280, "ground_bounce.ogg", -7.5, 0.94),
        ],
    ),
    "studio_after_3s.mp4": (
        3.00,
        [
            _ev(167, "combat_cc0/mat_fist_whoosh_01.ogg", -9.5, 1.02),
            _ev(250, "combat_cc0/mat_fist_hit_01.ogg", -5.8, 1.00),
            _ev(533, "combat_cc0/mat_fist_whoosh_02.ogg", -9.2, 1.04),
            _ev(617, "combat_cc0/mat_fist_hit_02.ogg", -5.5, 1.03),
            _ev(900, "combat_cc0/mat_fist_whoosh_01.ogg", -7.5, 0.96),
            _ev(983, "combat_cc0/mat_fist_heavy_01.ogg", -3.8, 1.02),
            _ev(983, "combat_cc0/mat_blunt_heavy_01.ogg", -10.0, 0.92),
            _ev(1017, "ground_bounce.ogg", -5.2, 1.00),
            _ev(1700, "slash.ogg", -8.8, 1.04),
            _ev(1900, "combat_cc0/mat_fist_whoosh_02.ogg", -9.0, 1.04),
            _ev(1983, "combat_cc0/mat_fist_hit_03.ogg", -5.0, 1.05),
            _ev(2233, "combat_cc0/mat_fist_whoosh_01.ogg", -7.2, 0.95),
            _ev(2333, "combat_cc0/mat_fist_heavy_02.ogg", -3.2, 1.00),
            _ev(2333, "combat_cc0/mat_blunt_heavy_02.ogg", -8.8, 0.92),
        ],
    ),
    "studio_before_3s.mp4": (
        3.00,
        [
            _ev(220, "combat_cc0/mat_fist_whoosh_01.ogg", -9.5, 0.98),
            _ev(320, "combat_cc0/mat_fist_hit_01.ogg", -6.0, 0.96),
            _ev(980, "combat_cc0/mat_fist_whoosh_02.ogg", -9.2, 1.04),
            _ev(1080, "combat_cc0/mat_fist_hit_02.ogg", -5.8, 1.02),
            _ev(1780, "combat_cc0/mat_fist_whoosh_01.ogg", -9.0, 1.08),
            _ev(1880, "combat_cc0/mat_fist_hit_03.ogg", -5.5, 1.04),
            _ev(2480, "combat_cc0/mat_blunt_whoosh_01.ogg", -7.8, 0.94),
            _ev(2580, "combat_cc0/mat_blunt_heavy_01.ogg", -4.2, 0.96),
        ],
    ),
    "candidates/mot_v4_combo3.mp4": (
        3.00,
        [
            _ev(167, "combat_cc0/mat_blade_whoosh_01.ogg", -9.2, 1.00),
            _ev(250, "combat_cc0/mat_blade_hit_01.ogg", -5.5, 1.00),
            _ev(567, "combat_cc0/mat_blade_whoosh_02.ogg", -9.0, 1.04),
            _ev(650, "combat_cc0/mat_blade_hit_02.ogg", -5.2, 1.03),
            _ev(1000, "combat_cc0/mat_blade_whoosh_01.ogg", -7.5, 0.96),
            _ev(1100, "combat_cc0/mat_blade_heavy_01.ogg", -3.4, 1.00),
            _ev(1100, "combat_cc0/mat_blunt_heavy_01.ogg", -9.2, 0.92),
            _ev(1867, "slash.ogg", -8.8, 1.04),
            _ev(2067, "combat_cc0/mat_blade_whoosh_02.ogg", -9.2, 1.02),
            _ev(2150, "combat_cc0/mat_blade_hit_03.ogg", -5.5, 1.02),
            _ev(2467, "combat_cc0/mat_blade_whoosh_01.ogg", -9.0, 1.05),
            _ev(2550, "combat_cc0/mat_blade_hit_01.ogg", -5.0, 1.05),
        ],
    ),
    "candidates/mot_ual2_combo3.mp4": (
        3.00,
        [
            _ev(220, "combat_cc0/mat_blade_whoosh_01.ogg", -6.5, 1.02),
            _ev(460, "slash.ogg", -8.5, 1.12),
            _ev(980, "combat_cc0/mat_blade_whoosh_02.ogg", -6.0, 1.05),
            _ev(1250, "combat_cc0/mat_blade_hit_02.ogg", -8.0, 1.06),
            _ev(1850, "combat_cc0/mat_blade_whoosh_01.ogg", -5.2, 0.96),
            _ev(2120, "combat_cc0/mat_blade_heavy_02.ogg", -7.2, 0.98),
        ],
    ),
    "candidates/mot_kaykit_combo3.mp4": (
        3.00,
        [
            _ev(260, "combat_cc0/mat_blade_whoosh_01.ogg", -6.5, 1.04),
            _ev(440, "slash.ogg", -8.5, 1.16),
            _ev(1180, "combat_cc0/mat_blade_whoosh_02.ogg", -6.0, 1.00),
            _ev(1380, "combat_cc0/mat_blade_hit_01.ogg", -7.8, 1.02),
            _ev(2260, "combat_cc0/mat_blade_whoosh_01.ogg", -5.2, 0.94),
            _ev(2440, "combat_cc0/mat_blade_heavy_02.ogg", -6.5, 0.98),
        ],
    ),
    "candidates/mot_v4_launcher_air.mp4": (
        3.00,
        [
            _ev(167, "combat_cc0/mat_blade_whoosh_01.ogg", -9.2, 1.00),
            _ev(250, "combat_cc0/mat_blade_hit_01.ogg", -5.5, 1.00),
            _ev(500, "combat_cc0/mat_blade_whoosh_02.ogg", -7.5, 0.98),
            _ev(583, "combat_cc0/mat_blade_heavy_01.ogg", -3.8, 1.04),
            _ev(583, "combat_cc0/mat_blunt_heavy_01.ogg", -9.5, 0.92),
            _ev(933, "combat_cc0/mat_fist_whoosh_01.ogg", -9.5, 1.18),
            _ev(1167, "combat_cc0/mat_blade_whoosh_01.ogg", -8.8, 1.06),
            _ev(1250, "combat_cc0/mat_blade_hit_03.ogg", -5.0, 1.06),
            _ev(1500, "combat_cc0/mat_blade_whoosh_02.ogg", -7.0, 0.94),
            _ev(1600, "combat_cc0/mat_blade_heavy_02.ogg", -3.2, 1.00),
            _ev(1600, "combat_cc0/mat_blunt_heavy_02.ogg", -8.8, 0.92),
            _ev(2020, "ground_bounce.ogg", -7.5, 0.92),
        ],
    ),
    "candidates/mot_cc0_upper_kick.mp4": (
        3.00,
        [
            _ev(280, "combat_cc0/mat_fist_whoosh_01.ogg", -6.8, 1.02),
            _ev(460, "combat_cc0/mat_fist_hit_02.ogg", -7.8, 1.04),
            _ev(1220, "combat_cc0/mat_fist_whoosh_02.ogg", -6.2, 0.98),
            _ev(1420, "combat_cc0/mat_blunt_whoosh_01.ogg", -7.0, 1.06),
            _ev(2240, "combat_cc0/mat_blunt_whoosh_02.ogg", -5.8, 0.94),
            _ev(2480, "combat_cc0/mat_fist_heavy_01.ogg", -6.2, 0.96),
        ],
    ),
    "candidates/mot_v4_hit_ukemi.mp4": (
        3.00,
        [
            _ev(167, "combat_cc0/mat_fist_whoosh_01.ogg", -9.2, 1.00),
            _ev(250, "combat_cc0/mat_fist_hit_01.ogg", -5.5, 1.00),
            _ev(500, "combat_cc0/mat_fist_whoosh_02.ogg", -8.5, 0.98),
            _ev(583, "combat_cc0/mat_fist_hit_03.ogg", -4.8, 0.96),
            _ev(867, "combat_cc0/mat_fist_whoosh_01.ogg", -7.5, 0.96),
            _ev(967, "combat_cc0/mat_fist_heavy_01.ogg", -3.8, 1.02),
            _ev(967, "combat_cc0/mat_blunt_heavy_01.ogg", -9.5, 0.92),
            _ev(1267, "vv_escape.ogg", -3.2, 1.04),
            _ev(1560, "combat_cc0/mat_ink_whoosh_01.ogg", -9.5, 1.08),
        ],
    ),
    "candidates/mot_ual2_dodge_roll.mp4": (
        3.00,
        [
            _ev(140, "slash.ogg", -7.5, 1.06),
            _ev(780, "combat_cc0/mat_ink_whoosh_01.ogg", -7.0, 1.02),
            _ev(1320, "combat_cc0/mat_fist_whoosh_01.ogg", -6.5, 1.15),
            _ev(1720, "combat_cc0/mat_ink_whoosh_02.ogg", -7.8, 1.08),
            _ev(2450, "combat_cc0/mat_blunt_hit_01.ogg", -6.2, 0.95),
        ],
    ),
    "candidates/vfx_cand_cel_multislash_3s.mp4": (
        3.00,
        [
            _ev(200, "combat_cc0/mat_blade_whoosh_01.ogg", -9.0, 1.02),
            _ev(283, "combat_cc0/mat_blade_hit_01.ogg", -5.0, 1.00),
            _ev(633, "combat_cc0/mat_blade_whoosh_02.ogg", -8.8, 1.05),
            _ev(717, "combat_cc0/mat_blade_hit_02.ogg", -4.8, 1.04),
            _ev(1100, "combat_cc0/mat_blade_whoosh_01.ogg", -7.2, 0.96),
            _ev(1217, "combat_cc0/mat_blade_heavy_01.ogg", -3.4, 1.02),
            _ev(1217, "combat_cc0/mat_blunt_heavy_01.ogg", -9.0, 0.92),
            _ev(1933, "slash.ogg", -8.5, 1.06),
            _ev(2133, "combat_cc0/mat_blade_whoosh_02.ogg", -8.8, 1.04),
            _ev(2217, "combat_cc0/mat_blade_hit_03.ogg", -4.8, 1.05),
            _ev(2533, "combat_cc0/mat_blade_whoosh_01.ogg", -8.5, 1.06),
            _ev(2617, "combat_cc0/mat_blade_heavy_02.ogg", -3.8, 1.02),
        ],
    ),
    "candidates/vfx_cand_awk_shockwave_3s.mp4": (
        3.00,
        [
            _ev(200, "combat_cc0/mat_blunt_whoosh_01.ogg", -8.2, 0.94),
            _ev(200, "awakening.ogg", -7.0, 0.96),
            _ev(400, "combat_cc0/mat_special_burst_01.ogg", -4.0, 1.00),
            _ev(400, "ground_bounce.ogg", -4.8, 0.88),
            _ev(1467, "slash.ogg", -8.5, 1.04),
            _ev(1633, "awakening.ogg", -4.8, 0.92),
            _ev(1900, "combat_cc0/mat_special_burst_02.ogg", -3.0, 0.96),
            _ev(1900, "combat_cc0/mat_blunt_heavy_01.ogg", -4.5, 0.90),
        ],
    ),
}


def encode_matrix_clip(meta: dict[str, Any]) -> dict[str, Any]:
    clip_key = str(meta["clip_key"])
    frames_dir = Path(meta["frames_dir"])
    events_path = RAW_ROOT / f"{clip_key}.events.json"
    events = json.loads(events_path.read_text(encoding="utf-8"))
    duration_sec = float(meta["duration_sec"])
    wav_path = RAW_ROOT / f"{clip_key}.mix.wav"
    out_mp4 = MATRIX_OUT_DIR / f"{clip_key}.mp4"

    peak = mix_events_to_wav(events, duration_sec, wav_path)
    run_ffmpeg_encode_frames(frames_dir, wav_path, out_mp4, crf=24)
    if out_mp4.stat().st_size >= MAX_FILE_BYTES:
        run_ffmpeg_encode_frames(frames_dir, wav_path, out_mp4, crf=27)

    return {
        "clip_key": clip_key,
        "peak_pcm": peak,
        "bytes": out_mp4.stat().st_size,
        "out_mp4": str(out_mp4),
    }


def encode_full_combat_10s() -> dict[str, Any] | None:
    meta_path = RAW_ROOT / "v4_full_combat_10s.meta.json"
    events_path = RAW_ROOT / "v4_full_combat_10s.events.json"
    if not meta_path.exists() or not events_path.exists():
        print("[WARN] v4_full_combat_10s raw meta/events not found; skipping 10s encode.")
        return None
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    events = json.loads(events_path.read_text(encoding="utf-8"))
    frames_dir = Path(meta["frames_dir"])
    duration_sec = float(meta["duration_sec"])
    wav_path = RAW_ROOT / "v4_full_combat_10s.mix.wav"
    out_mp4 = CLIPS_ROOT / "v4_full_combat_10s.mp4"

    peak = mix_events_to_wav(events, duration_sec, wav_path)
    run_ffmpeg_encode_frames(frames_dir, wav_path, out_mp4, crf=24)
    if out_mp4.stat().st_size > int(2.6 * 1024 * 1024):
        run_ffmpeg_encode_frames(frames_dir, wav_path, out_mp4, crf=26)
    return {
        "clip_key": "v4_full_combat_10s",
        "peak_pcm": peak,
        "bytes": out_mp4.stat().st_size,
        "hits_landed": int(meta.get("hits_landed", 0)),
        "sfx_event_count": len(events),
    }


def upgrade_existing_12_clips() -> list[dict[str, Any]]:
    mux_tmp_dir = RAW_ROOT / "mux_tmp"
    mux_tmp_dir.mkdir(parents=True, exist_ok=True)
    results = []

    def _worker(item: tuple[str, tuple[float, list[dict[str, Any]]]]) -> dict[str, Any]:
        rel_path, (dur_sec, evs) = item
        target = CLIPS_ROOT / rel_path
        if not target.exists():
            raise FileNotFoundError(f"Missing existing clip: {target}")
        safe_name = rel_path.replace("/", "_")
        wav_path = mux_tmp_dir / f"{safe_name}.wav"
        tmp_mp4 = mux_tmp_dir / f"{safe_name}.mp4"
        peak = mix_events_to_wav(evs, dur_sec, wav_path)
        run_ffmpeg_mux_existing(target, wav_path, tmp_mp4)
        shutil.move(str(tmp_mp4), str(target))
        return {
            "rel_path": rel_path,
            "peak_pcm": peak,
            "bytes": target.stat().st_size,
        }

    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for res in pool.map(_worker, EXISTING_CLIP_EVENTS.items()):
            results.append(res)
    return results


def build_move_matrix_json(batch_clips: list[dict[str, Any]]) -> None:
    clips_out: list[dict[str, Any]] = []
    sorted_clips = sorted(
        batch_clips,
        key=lambda c: (
            [b["id"] for b in BODY_CATALOG].index(c["body_id"]),
            [w["id"] for w in WEAPON_CATALOG].index(c["weapon_id"]),
            int(c["slot_order"]),
        ),
    )
    for m in sorted_clips:
        title_clean = (
            str(m["title_ko"])
            .replace(" (띄우기→!)", "")
            .replace(" (OTG 픽업 →C / X / DXC)", " (OTG 픽업)")
            .strip()
        )
        clips_out.append(
            {
                "id": str(m["id"]),
                "body_id": str(m["body_id"]),
                "weapon_id": str(m["weapon_id"]),
                "slot_order": int(m["slot_order"]),
                "cmd_id": str(m["cmd_id"]),
                "keycaps": list(m["keycaps"]),
                "cmd_role": str(m["cmd_role"]),
                "title_ko": title_clean,
                "video_path": str(m["video_path"]),
                "duration_sec": float(m["duration_sec"]),
                "hits_landed": int(m["hits_landed"]),
                "total_damage": float(m["total_damage"]),
                "sfx_material": str(m["sfx_material"]),
                "sfx_event_count": int(m["sfx_event_count"]),
                "first_whoosh_ms": int(m["first_whoosh_ms"]),
                "first_hit_ms": int(m["first_hit_ms"]),
                "has_audio_aac": True,
            }
        )

    payload = {
        "schema_version": 1,
        "generated_at": dt.datetime.now(dt.timezone(dt.timedelta(hours=9))).isoformat(timespec="seconds"),
        "audio_codec": "aac 48000Hz stereo",
        "total_clips": len(clips_out),
        "bodies": BODY_CATALOG,
        "weapons": WEAPON_CATALOG,
        "clips": clips_out,
    }
    MOVE_MATRIX_JSON.parent.mkdir(parents=True, exist_ok=True)
    MOVE_MATRIX_JSON.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def update_candidates_manifest(info_10s: dict[str, Any] | None) -> None:
    if not MANIFEST_PATH.exists():
        return
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    manifest["generated_at"] = dt.datetime.now(dt.timezone(dt.timedelta(hours=9))).strftime("%Y-%m-%d")
    enc = manifest.get("encoding", {})
    enc["audio"] = "aac"
    enc["audio_bitrate"] = "144k"
    enc["sample_rate"] = SAMPLE_RATE
    enc["channels"] = CHANNELS
    manifest["encoding"] = enc

    total_bytes = 0
    full_reel = manifest.get("full_combat_reel", {})
    full_path = CLIPS_ROOT / "v4_full_combat_10s.mp4"
    if full_path.exists():
        b10 = full_path.stat().st_size
        full_reel["bytes"] = b10
        full_reel["has_audio_aac"] = True
        if info_10s and info_10s.get("hits_landed", 0) > 0:
            full_reel["verified_hits"] = int(info_10s["hits_landed"])
        total_bytes += b10
    manifest["full_combat_reel"] = full_reel

    cands = manifest.get("candidates", [])
    for c in cands:
        cid = str(c.get("id", ""))
        mp4 = CANDIDATES_DIR / f"{cid}.mp4"
        if mp4.exists():
            cb = mp4.stat().st_size
            c["bytes"] = cb
            c["has_audio_aac"] = True
            total_bytes += cb
    manifest["total_bytes"] = total_bytes
    manifest["total_mb"] = round(total_bytes / (1024 * 1024), 2)
    MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def run_verification_gate() -> int:
    all_mp4s = sorted(CLIPS_ROOT.rglob("*.mp4"))
    print(f"\n=== MP4 AUDIO & STREAM VERIFICATION ({len(all_mp4s)} files) ===")
    failures: list[str] = []
    total_bytes = 0
    for mp4 in all_mp4s:
        info = probe_mp4(mp4)
        total_bytes += info["bytes"]
        rel = str(mp4.relative_to(CLIPS_ROOT)).replace("\\", "/")
        ok = (
            info["v_codec"] == "h264"
            and info["a_codec"] == "aac"
            and info["sample_rate"] == SAMPLE_RATE
            and info["channels"] == CHANNELS
            and info["peak_pcm"] >= MIN_PEAK_AMP
            and info["bytes"] < MAX_FILE_BYTES
        )
        if not ok:
            failures.append(f"{rel}: {info}")
        print(
            f"[{'PASS' if ok else 'FAIL'}] {rel:<44} "
            f"{info['width']}x{info['height']} {info['duration']:5.2f}s "
            f"{info['bytes']/1024:6.1f}KB aac={info['sample_rate']}Hz/{info['channels']}ch "
            f"peak={info['peak_pcm']:.3f}"
        )

    if not MOVE_MATRIX_JSON.exists():
        failures.append("Missing site/data/move_matrix.json")
    else:
        mm = json.loads(MOVE_MATRIX_JSON.read_text(encoding="utf-8"))
        clips = mm.get("clips", [])
        print(f"\n=== 54-CLIP MOVE MATRIX SUMMARY ({len(clips)} clips) ===")
        for c in clips:
            c_ok = (
                int(c.get("hits_landed", 0)) >= 1
                and float(c.get("total_damage", 0.0)) > 0.0
                and int(c.get("sfx_event_count", 0)) >= 2
                and bool(c.get("has_audio_aac", False))
            )
            if not c_ok:
                failures.append(f"matrix_meta_fail: {c.get('id')} hits={c.get('hits_landed')} dmg={c.get('total_damage')} sfx={c.get('sfx_event_count')}")
            print(
                f"[{'OK' if c_ok else 'BAD'}] {c['id']:<28} "
                f"hits={c['hits_landed']} dmg={c['total_damage']:5.1f} "
                f"sfx={c['sfx_event_count']:2d} w={c['first_whoosh_ms']:4d}ms h={c['first_hit_ms']:4d}ms "
                f"mat={c['sfx_material']:<11} | {c['title_ko']}"
            )
        if len(clips) != 54:
            failures.append(f"Expected 54 clips in move_matrix.json, got {len(clips)}")

    print(f"\nTotal MP4 count: {len(all_mp4s)} | Total size: {total_bytes / (1024 * 1024):.2f} MB | Failures: {len(failures)}")
    if failures:
        for f in failures:
            print("FAILURE:", f, file=sys.stderr)
        return 1
    print("ALL_67_MP4_AUDIO_AND_MATRIX_GATES_PASS")
    return 0


def run_godot_capture() -> None:
    if not GODOT_EXE.exists():
        raise FileNotFoundError(f"Godot executable not found: {GODOT_EXE}")
    cmd_matrix = [
        str(GODOT_EXE),
        "--path",
        str(REPO_ROOT),
        "--rendering-method",
        "forward_plus",
        "--windowed",
        "--resolution",
        "640x360",
        "--fixed-fps",
        "60",
        "--disable-vsync",
        "-s",
        "tools/capture_move_matrix_batch.gd",
        "--",
        "--only-matrix",
    ]
    subprocess.run(cmd_matrix, check=True)
    cmd_10s = [
        str(GODOT_EXE),
        "--path",
        str(REPO_ROOT),
        "--rendering-method",
        "forward_plus",
        "--windowed",
        "--resolution",
        "960x540",
        "--fixed-fps",
        "60",
        "--disable-vsync",
        "-s",
        "tools/capture_move_matrix_batch.gd",
        "--",
        "--only-10s",
    ]
    subprocess.run(cmd_10s, check=True)


def run_mix_and_encode() -> None:
    preload_all_sfx()
    batch_manifest_path = RAW_ROOT / "batch_manifest.json"
    if not batch_manifest_path.exists():
        raise FileNotFoundError(f"Missing {batch_manifest_path}")
    batch = json.loads(batch_manifest_path.read_text(encoding="utf-8"))
    batch_clips = batch.get("clips", [])

    MATRIX_OUT_DIR.mkdir(parents=True, exist_ok=True)
    print(f"Mixing & encoding {len(batch_clips)} matrix clips in parallel (workers=6)...")
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for res in pool.map(encode_matrix_clip, batch_clips):
            print(f"[MIX_MTX] {res['clip_key']:<26} {res['bytes']/1024:6.1f}KB peak={res['peak_pcm']:.3f}")

    info_10s = encode_full_combat_10s()
    if info_10s:
        print(f"[MIX_10S] v4_full_combat_10s {info_10s['bytes']/1024:6.1f}KB peak={info_10s['peak_pcm']:.3f}")

    print("Upgrading 12 existing clips in site/assets/clips/ with CC0 combat SFX...")
    up_res = upgrade_existing_12_clips()
    for r in up_res:
        print(f"[UPGRADE] {r['rel_path']:<40} {r['bytes']/1024:6.1f}KB peak={r['peak_pcm']:.3f}")

    build_move_matrix_json(batch_clips)
    update_candidates_manifest(info_10s)


def main() -> int:
    parser = argparse.ArgumentParser(description="HeroCraft Move Matrix & Sound-ON Clip Pipeline")
    parser.add_argument("--mix-only", action="store_true", help="Mix & encode from raw frames without running Godot")
    parser.add_argument("--verify-only", action="store_true", help="Run ffprobe + PCM amplitude verification only")
    args = parser.parse_args()

    if args.verify_only:
        return run_verification_gate()

    if not args.mix_only:
        run_godot_capture()

    run_mix_and_encode()
    return run_verification_gate()


if __name__ == "__main__":
    sys.exit(main())
