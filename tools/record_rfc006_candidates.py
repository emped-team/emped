#!/usr/bin/env python3
"""
RFC-006 Step 3 Candidate & Before/After 60fps Sound-ON Recorder + Verifier.
- Captures real Vulkan Forward+ avatar_v3 frames & SfxHelper 3-layer CC0 audio events via
  tools/capture_rfc006_candidates.gd (single Godot boot).
- Composites 960x540 60fps 1:1 split-screen Before vs After MP4 with crisp Korean/English
  editorial header bars and synced Before (single .ogg) -> After (3-layer CC0) audio showcase:
    * C:/dev/emped_videos/rfc006_pilot/rfc006_before_vs_after_3s_60fps.mp4
    * C:/dev/emped/site/assets/clips/candidates/rfc006_before_vs_after_3s.mp4
    * C:/dev/emped_videos/rfc006_pilot/rfc006_before_vs_after_keyframe.png
- Encodes 60fps Sound-ON mounted VFX clips:
    * site/assets/clips/candidates/vfx_cand_cel_multislash_3s.mp4 (+ vfx_burnt_fish_keyframe.png)
    * site/assets/clips/candidates/vfx_cand_awk_shockwave_3s.mp4 (+ vfx_obssidian_keyframe.png)
- Encodes all 7 re-captured Clean Quad avatar_v3 motion candidate MP4s (30fps, Sound-ON 48kHz AAC):
    * mot_v4_combo3, mot_v4_launcher_air, mot_v4_hit_ukemi,
      mot_ual2_combo3, mot_kaykit_combo3, mot_ual2_dodge_roll, mot_cc0_upper_kick
- Updates site/assets/clips/candidates/manifest.json.
- Verifies all 10 candidate MP4s + external 60fps master for h264+aac 48kHz/2ch, PCM >= 0.15,
  size < 3.0 MB, and neon-magenta pixel ratio (R>210, G<70, B>180) <= 0.004.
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
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parent.parent
SFX_ROOT = REPO_ROOT / "assets" / "audio" / "sfx"
PILOT_DIR = Path("C:/dev/emped_videos/rfc006_pilot")
RAW_ROOT = PILOT_DIR / "raw"
SPLIT_FRAMES_DIR = RAW_ROOT / "rfc006_before_vs_after_split"
CLIPS_ROOT = REPO_ROOT / "site" / "assets" / "clips"
CANDIDATES_DIR = CLIPS_ROOT / "candidates"
MANIFEST_PATH = CANDIDATES_DIR / "manifest.json"
GODOT_EXE = (
    Path(os.environ.get("LOCALAPPDATA", ""))
    / "Programs"
    / "Godot"
    / "Godot_v4.7.2-stable_win64_console.exe"
)

SAMPLE_RATE = 48000
CHANNELS = 2
MAX_FILE_BYTES = 3 * 1024 * 1024
MIN_PEAK_AMP = 0.15
MAGENTA_R_MIN = 210
MAGENTA_G_MAX = 70
MAGENTA_B_MIN = 180
MAGENTA_MAX_RATIO = 0.004

CANDIDATE_CLIPS_60FPS = (
    "vfx_cand_cel_multislash_3s",
    "vfx_cand_awk_shockwave_3s",
)

CANDIDATE_CLIPS_30FPS = (
    "mot_v4_combo3",
    "mot_v4_launcher_air",
    "mot_v4_hit_ukemi",
    "mot_ual2_combo3",
    "mot_kaykit_combo3",
    "mot_ual2_dodge_roll",
    "mot_cc0_upper_kick",
)

ALL_TEN_CANDIDATES = (
    "rfc006_before_vs_after_3s",
    *CANDIDATE_CLIPS_60FPS,
    *CANDIDATE_CLIPS_30FPS,
)

_AUDIO_CACHE: dict[str, np.ndarray] = {}


def configure_utf8_console() -> None:
    for stream in (sys.stdout, sys.stderr):
        reconf = getattr(stream, "reconfigure", None)
        if callable(reconf):
            try:
                reconf(encoding="utf-8", errors="replace")
            except OSError:
                pass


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


def mix_events_to_wav(
    events: list[dict[str, Any]],
    duration_sec: float,
    wav_out: Path,
    makeup_db: float = 2.0,
) -> float:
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
        vol_db = float(ev.get("volume_db", -4.0))
        ms = max(0, int(round(float(ev.get("ms", 0)))))

        clip_arr = resample_stereo(src, pitch)
        gain = db_to_linear(vol_db + makeup_db)
        start_idx = int(ms * (SAMPLE_RATE // 1000))
        if start_idx >= total_samples:
            continue
        copy_len = min(clip_arr.shape[0], total_samples - start_idx)
        if copy_len > 0:
            buf[start_idx : start_idx + copy_len] += clip_arr[:copy_len] * gain

    # Soft bus limiter matching SFX bus Compressor+HardLimiter ceiling (-0.5 dB ~ 0.944)
    buf = 0.92 * np.tanh(buf / 0.92)
    peak = float(np.max(np.abs(buf))) if buf.size else 0.0
    pcm16 = np.clip(np.round(buf * 32767.0), -32768, 32767).astype(np.int16)

    wav_out.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(wav_out), "wb") as wf:
        wf.setnchannels(CHANNELS)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm16.tobytes())
    return peak


def run_ffmpeg_encode_frames(
    frames_dir: Path,
    wav_path: Path,
    out_mp4: Path,
    fps: int,
    crf: int = 23,
) -> None:
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-v",
        "error",
        "-framerate",
        str(fps),
        "-i",
        str(frames_dir / "f_%04d.png"),
        "-i",
        str(wav_path),
        "-c:v",
        "libx264",
        "-preset",
        "medium",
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


def load_font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = (
        [
            "C:/Windows/Fonts/malgunbd.ttf",
            "C:/Windows/Fonts/malgun.ttf",
            "C:/Windows/Fonts/segoeuib.ttf",
        ]
        if bold
        else [
            "C:/Windows/Fonts/malgun.ttf",
            "C:/Windows/Fonts/segoeui.ttf",
        ]
    )
    for fp in candidates:
        if os.path.exists(fp):
            try:
                return ImageFont.truetype(fp, size)
            except OSError:
                continue
    return ImageFont.load_default()


def crop_and_fit_half(img: Image.Image, target_w: int, target_h: int) -> Image.Image:
    """Center-crop 640x360 cleanly to target aspect ratio and upscale with Lanczos."""
    src_w, src_h = img.size
    target_aspect = target_w / float(target_h)
    src_aspect = src_w / float(src_h)
    if src_aspect > target_aspect:
        crop_w = int(round(src_h * target_aspect))
        left = max(0, (src_w - crop_w) // 2)
        box = (left, 0, left + crop_w, src_h)
    else:
        crop_h = int(round(src_w / target_aspect))
        top = max(0, (src_h - crop_h) // 2)
        box = (0, top, src_w, top + crop_h)
    return img.crop(box).resize((target_w, target_h), Image.Resampling.LANCZOS)


def build_split_screen_before_after() -> dict[str, Any]:
    before_meta_p = RAW_ROOT / "rfc006_before_pass.meta.json"
    after_meta_p = RAW_ROOT / "rfc006_after_pass.meta.json"
    before_ev_p = RAW_ROOT / "rfc006_before_pass.events.json"
    after_ev_p = RAW_ROOT / "rfc006_after_pass.events.json"

    before_meta = json.loads(before_meta_p.read_text(encoding="utf-8"))
    after_meta = json.loads(after_meta_p.read_text(encoding="utf-8"))
    before_events = json.loads(before_ev_p.read_text(encoding="utf-8"))
    after_events = json.loads(after_ev_p.read_text(encoding="utf-8"))

    before_dir = Path(before_meta["frames_dir"])
    after_dir = Path(after_meta["frames_dir"])
    n_frames = min(int(before_meta["frame_count"]), int(after_meta["frame_count"]))

    SPLIT_FRAMES_DIR.mkdir(parents=True, exist_ok=True)
    for old_png in SPLIT_FRAMES_DIR.glob("*.png"):
        old_png.unlink()

    out_w, out_h = 960, 540
    header_h = 46
    footer_h = 24
    pane_h = out_h - header_h
    pane_w = 479

    font_hdr = load_font(15, bold=True)
    font_pill = load_font(12, bold=True)
    font_foot = load_font(12, bold=False)

    def _compose_frame(idx: int) -> None:
        bf = Image.open(before_dir / f"f_{idx:04d}.png").convert("RGB")
        af = Image.open(after_dir / f"f_{idx:04d}.png").convert("RGB")

        canvas = Image.new("RGB", (out_w, out_h), (20, 23, 30))
        left_img = crop_and_fit_half(bf, pane_w, pane_h)
        right_img = crop_and_fit_half(af, pane_w, pane_h)
        canvas.paste(left_img, (0, header_h))
        canvas.paste(right_img, (pane_w + 2, header_h))

        draw = ImageDraw.Draw(canvas)

        # Header bars (Non-Neon Editorial Obsidian + Warm Gold accent on AFTER)
        is_after_audio_phase = idx >= (n_frames // 2)
        left_hdr_bg = (38, 43, 52) if not is_after_audio_phase else (26, 29, 36)
        right_hdr_bg = (28, 35, 48) if is_after_audio_phase else (22, 26, 34)
        draw.rectangle([0, 0, pane_w - 1, header_h - 1], fill=left_hdr_bg)
        draw.rectangle([pane_w + 2, 0, out_w - 1, header_h - 1], fill=right_hdr_bg)

        # Subtle top indicator bars (muted slate vs HeroCraft Warm Gold #F59E0B)
        draw.rectangle([0, 0, pane_w - 1, 3], fill=(148, 163, 184) if not is_after_audio_phase else (71, 85, 105))
        draw.rectangle([pane_w + 2, 0, out_w - 1, 3], fill=(245, 158, 11))

        # Header titles
        draw.text((12, 13), "BEFORE · 기존 정지 PNG + 단일 SFX", fill=(232, 236, 242), font=font_hdr)
        draw.text((pane_w + 14, 13), "AFTER · Burnt Fish 3밴드 셀 + 3겹 CC0 SFX", fill=(250, 248, 244), font=font_hdr)

        # Audio phase indicator pill (bottom-right of active pane header / top corner of video)
        if not is_after_audio_phase:
            draw.rounded_rectangle([12, header_h + 10, 162, header_h + 34], radius=4, fill=(30, 35, 44), outline=(148, 163, 184))
            draw.text((20, header_h + 14), "AUDIO: BEFORE 단일", fill=(226, 232, 240), font=font_pill)
        else:
            draw.rounded_rectangle([pane_w + 14, header_h + 10, pane_w + 184, header_h + 34], radius=4, fill=(45, 32, 12), outline=(245, 158, 11))
            draw.text((pane_w + 22, header_h + 14), "AUDIO: AFTER 3겹 CC0", fill=(253, 224, 154), font=font_pill)

        # Subtle bottom technical caption strips
        overlay = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
        odraw = ImageDraw.Draw(overlay)
        odraw.rectangle([0, out_h - footer_h, pane_w - 1, out_h], fill=(15, 18, 24, 198))
        odraw.rectangle([pane_w + 2, out_h - footer_h, out_w, out_h], fill=(15, 18, 24, 198))
        odraw.text((12, out_h - footer_h + 4), "Kenney 정지 빌보드 PNG · hit_light 단일 .ogg", fill=(203, 213, 225, 240), font=font_foot)
        odraw.text((pane_w + 14, out_h - footer_h + 4), "BC7 +2.22MB · 3-Driver PASS · Whoosh+Snap+10ms Thud", fill=(250, 232, 185, 250), font=font_foot)
        canvas = Image.alpha_composite(canvas.convert("RGBA"), overlay).convert("RGB")

        # Center 2px crisp ivory divider
        draw2 = ImageDraw.Draw(canvas)
        draw2.rectangle([pane_w, 0, pane_w + 1, out_h - 1], fill=(242, 238, 228))

        canvas.save(SPLIT_FRAMES_DIR / f"f_{idx:04d}.png", compress_level=1)

    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        list(pool.map(_compose_frame, range(n_frames)))

    # Audio track: 0.0-1.49s BEFORE single .ogg, 1.50-3.00s AFTER 3-layer CC0 SFX
    combined_events: list[dict[str, Any]] = []
    for ev in before_events:
        if float(ev.get("ms", 0)) < 1490.0:
            combined_events.append(ev)
    for ev in after_events:
        if float(ev.get("ms", 0)) >= 1490.0:
            combined_events.append(ev)

    wav_path = RAW_ROOT / "rfc006_before_vs_after_3s.mix.wav"
    peak = mix_events_to_wav(combined_events, 3.0, wav_path, makeup_db=2.0)

    out_master = PILOT_DIR / "rfc006_before_vs_after_3s_60fps.mp4"
    out_web = CANDIDATES_DIR / "rfc006_before_vs_after_3s.mp4"
    for crf in (22, 24, 26, 28):
        run_ffmpeg_encode_frames(SPLIT_FRAMES_DIR, wav_path, out_master, fps=60, crf=crf)
        if out_master.stat().st_size < int(2.85 * 1024 * 1024):
            break
    CANDIDATES_DIR.mkdir(parents=True, exist_ok=True)
    shutil.copy2(out_master, out_web)

    # Extract peak heavy slash+impact keyframe PNG (prefer second half so AFTER audio badge also shows!)
    peak_idx = int(after_meta.get("peak_keyframe_idx", 148))
    if peak_idx < 90 and peak_idx + 90 < n_frames:
        peak_idx += 90
    peak_idx = max(0, min(n_frames - 1, peak_idx))
    kf_out = PILOT_DIR / "rfc006_before_vs_after_keyframe.png"
    shutil.copy2(SPLIT_FRAMES_DIR / f"f_{peak_idx:04d}.png", kf_out)

    return {
        "id": "rfc006_before_vs_after_3s",
        "out_master": str(out_master),
        "out_web": str(out_web),
        "keyframe_png": str(kf_out),
        "peak_frame_idx": peak_idx,
        "peak_pcm": peak,
        "bytes": out_web.stat().st_size,
        "fps": 60,
        "before_hits": int(before_meta.get("hits_landed", 0)),
        "after_hits": int(after_meta.get("hits_landed", 0)),
    }


def encode_single_candidate(clip_id: str, fps: int, keyframe_out: Path | None = None) -> dict[str, Any]:
    meta_path = RAW_ROOT / f"{clip_id}.meta.json"
    events_path = RAW_ROOT / f"{clip_id}.events.json"
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    events = json.loads(events_path.read_text(encoding="utf-8"))
    frames_dir = Path(meta["frames_dir"])
    duration_sec = float(meta.get("duration_sec", 3.0))

    wav_path = RAW_ROOT / f"{clip_id}.mix.wav"
    peak = mix_events_to_wav(events, duration_sec, wav_path, makeup_db=2.0)

    out_mp4 = CANDIDATES_DIR / f"{clip_id}.mp4"
    for crf in (22, 24, 26, 28):
        run_ffmpeg_encode_frames(frames_dir, wav_path, out_mp4, fps=fps, crf=crf)
        if out_mp4.stat().st_size < int(2.85 * 1024 * 1024):
            break

    kf_saved = ""
    if keyframe_out is not None:
        n_frames = int(meta.get("frame_count", 180))
        pk = max(0, min(n_frames - 1, int(meta.get("peak_keyframe_idx", n_frames // 3))))
        src_png = frames_dir / f"f_{pk:04d}.png"
        if src_png.exists():
            keyframe_out.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src_png, keyframe_out)
            kf_saved = str(keyframe_out)

    return {
        "id": clip_id,
        "out_mp4": str(out_mp4),
        "bytes": out_mp4.stat().st_size,
        "fps": fps,
        "peak_pcm": peak,
        "sfx_events": len(events),
        "keyframe_png": kf_saved,
        "meta": meta,
    }


def probe_mp4(mp4_path: Path) -> dict[str, Any]:
    cmd = [
        "ffprobe",
        "-v",
        "error",
        "-show_entries",
        "format=duration,size",
        "-show_entries",
        "stream=codec_type,codec_name,width,height,r_frame_rate,avg_frame_rate,sample_rate,channels",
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

    fps_val = 0.0
    if v_stream:
        rfr = str(v_stream.get("avg_frame_rate") or v_stream.get("r_frame_rate") or "0/1")
        if "/" in rfr:
            num, den = rfr.split("/", 1)
            fps_val = float(num) / max(1.0, float(den))
        else:
            fps_val = float(rfr)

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
        "fps": round(fps_val, 2),
        "v_codec": v_stream.get("codec_name") if v_stream else None,
        "width": int(v_stream.get("width", 0)) if v_stream else 0,
        "height": int(v_stream.get("height", 0)) if v_stream else 0,
        "a_codec": a_stream.get("codec_name") if a_stream else None,
        "sample_rate": int(a_stream.get("sample_rate", 0)) if a_stream else 0,
        "channels": int(a_stream.get("channels", 0)) if a_stream else 0,
        "peak_pcm": round(peak, 4),
    }


def check_magenta_ratio(mp4_path: Path, duration_sec: float) -> float:
    dur = max(0.3, float(duration_sec))
    sample_ts = [round(dur * f, 3) for f in (0.12, 0.25, 0.38, 0.50, 0.62, 0.74, 0.86, 0.94)]
    worst = 0.0
    tmp_png = PILOT_DIR / "_tmp_magenta_probe.png"
    for ts in sample_ts:
        subprocess.run(
            [
                "ffmpeg",
                "-y",
                "-v",
                "error",
                "-ss",
                f"{ts:.3f}",
                "-i",
                str(mp4_path),
                "-frames:v",
                "1",
                str(tmp_png),
            ],
            check=True,
        )
        if not tmp_png.exists():
            continue
        with Image.open(tmp_png) as img:
            rgb = np.asarray(img.convert("RGB"), dtype=np.uint8)
        mask = (
            (rgb[..., 0] > MAGENTA_R_MIN)
            & (rgb[..., 1] < MAGENTA_G_MAX)
            & (rgb[..., 2] > MAGENTA_B_MIN)
        )
        ratio = float(mask.mean()) if rgb.size else 0.0
        if ratio > worst:
            worst = ratio
    if tmp_png.exists():
        tmp_png.unlink()
    return round(worst, 6)


def update_candidates_manifest(results_map: dict[str, dict[str, Any]]) -> None:
    if not MANIFEST_PATH.exists():
        return
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    manifest["generated_at"] = dt.datetime.now(dt.timezone(dt.timedelta(hours=9))).strftime("%Y-%m-%d")

    cands = manifest.get("candidates", [])
    by_id = {str(c.get("id", "")): c for c in cands}

    # Ensure rfc006_before_vs_after_3s is registered as first VFX entry in manifest
    ba_mp4 = CANDIDATES_DIR / "rfc006_before_vs_after_3s.mp4"
    ba_entry = {
        "id": "rfc006_before_vs_after_3s",
        "path": "site/assets/clips/candidates/rfc006_before_vs_after_3s.mp4",
        "web_url": "/assets/clips/candidates/rfc006_before_vs_after_3s.mp4",
        "category": "vfx",
        "group": "rfc006_before_after",
        "resolution": "960x540",
        "capture_resolution": "640x360x2",
        "fps": 60,
        "frame_count": 180,
        "duration_sec": 3.0,
        "bytes": ba_mp4.stat().st_size if ba_mp4.exists() else 0,
        "hud_visible": False,
        "source_asset": "RFC-006 Before (Kenney static PNG + single .ogg) vs After (Burnt Fish Lite 3-band cel BC7 + SfxHelper 3-layer CC0 SFX)",
        "license": "Commercial Build OK / Public-Repo Source Restricted (staged outside repo)",
        "fighter_loadout": "Clean Quad avatar_v3 (body_female_agile + blade_sword vs body_male_balanced + bare_fist)",
        "has_audio_aac": True,
    }
    if "rfc006_before_vs_after_3s" not in by_id:
        cands.insert(0, ba_entry)
        by_id["rfc006_before_vs_after_3s"] = ba_entry
    else:
        by_id["rfc006_before_vs_after_3s"].update(ba_entry)

    for cid, entry in by_id.items():
        mp4 = CANDIDATES_DIR / f"{cid}.mp4"
        if mp4.exists():
            entry["bytes"] = mp4.stat().st_size
            entry["has_audio_aac"] = True
        if cid in CANDIDATE_CLIPS_60FPS:
            entry["fps"] = 60
            entry["frame_count"] = 180
            entry["resolution"] = "640x360"
            entry["capture_resolution"] = "640x360"
        elif cid in CANDIDATE_CLIPS_30FPS:
            entry["fps"] = 30
            entry["frame_count"] = 90
            entry["resolution"] = "640x360"
            entry["capture_resolution"] = "640x360"
        if cid == "vfx_cand_cel_multislash_3s":
            entry["source_asset"] = "Real mounted sanitized Burnt Fish Lite 3-band cel slash + tight 0.26-0.34m impact starburst (vfx_rfc006_pilot.gd, BC7 +2.22MB) + SfxHelper 3-layer CC0 SFX"
            entry["fighter_loadout"] = "Clean Quad avatar_v3 (body_female_agile + blade_sword & body_male_balanced + bare_fist)"
        elif cid == "vfx_cand_awk_shockwave_3s":
            entry["source_asset"] = "Real mounted sanitized Obssidian Free 3D awakening burst (vfx_rfc006_pilot.gd, 3-band non-neon cel, EMISSION<=1.35) + SfxHelper 3-layer CC0 SFX"
            entry["fighter_loadout"] = "Clean Quad avatar_v3 (body_male_balanced + blade_sword vs body_female_agile + bare_fist)"
        elif cid == "mot_cc0_upper_kick":
            entry["license"] = "CC0 1.0 (HeroCraft External CC0 Combat Library — emped_external_cc0_combat.tres)"
            entry["fighter_loadout"] = "Clean Quad avatar_v3 (body_male_balanced + boxing_gloves, 67 bones)"
        elif cid == "mot_ual2_combo3":
            entry["animation_clips_used"] = ["ual2/Sword_Heavy_Combo"]
            entry["fighter_loadout"] = "Clean Quad avatar_v3 (body_female_agile + blade_sword, 67 bones)"
        elif cid == "mot_kaykit_combo3":
            entry["animation_clips_used"] = [
                "kk/Melee_2H_Attack_Chop",
                "kk/Melee_1H_Attack_Slice_Diagonal",
                "kk/Melee_1H_Attack_Slice_Horizontal",
            ]
            entry["fighter_loadout"] = "Clean Quad avatar_v3 (body_female_agile + blade_sword, 67 bones)"
        elif cid == "mot_ual2_dodge_roll":
            entry["animation_clips_used"] = [
                "ual2/Sword_Dash",
                "ual2/NinjaJump_Start",
                "ual2/NinjaJump_Land",
                "base/Roll",
            ]
            entry["fighter_loadout"] = "Clean Quad avatar_v3 (body_female_agile + bare_fist, 67 bones)"

    total_bytes = 0
    full_path = CLIPS_ROOT / "v4_full_combat_10s.mp4"
    if full_path.exists():
        total_bytes += full_path.stat().st_size
    for c in cands:
        total_bytes += int(c.get("bytes", 0))
    manifest["candidates"] = cands
    manifest["total_clips"] = len(cands) + (1 if full_path.exists() else 0)
    manifest["total_bytes"] = total_bytes
    manifest["total_mb"] = round(total_bytes / (1024 * 1024), 2)
    MANIFEST_PATH.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def run_godot_capture() -> None:
    if not GODOT_EXE.exists():
        raise FileNotFoundError(f"Godot executable not found: {GODOT_EXE}")
    cmd = [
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
        "tools/capture_rfc006_candidates.gd",
    ]
    subprocess.run(cmd, check=True)


def run_verify_all() -> int:
    print("\n=== RFC-006 CANDIDATE 10-MP4 + MASTER QUALITY GATE ===")
    targets: list[tuple[str, Path, int]] = [
        ("master_60fps", PILOT_DIR / "rfc006_before_vs_after_3s_60fps.mp4", 60),
    ]
    for cid in ALL_TEN_CANDIDATES:
        exp_fps = 60 if (cid == "rfc006_before_vs_after_3s" or cid in CANDIDATE_CLIPS_60FPS) else 30
        targets.append((cid, CANDIDATES_DIR / f"{cid}.mp4", exp_fps))

    failures: list[str] = []
    rows: list[dict[str, Any]] = []
    for label, mp4, exp_fps in targets:
        if not mp4.is_file():
            failures.append(f"MISSING: {mp4}")
            continue
        info = probe_mp4(mp4)
        mag = check_magenta_ratio(mp4, info["duration"])
        info["magenta_ratio"] = mag
        info["label"] = label
        rows.append(info)
        ok = (
            info["v_codec"] == "h264"
            and info["a_codec"] == "aac"
            and info["sample_rate"] == SAMPLE_RATE
            and info["channels"] == CHANNELS
            and info["peak_pcm"] >= MIN_PEAK_AMP
            and info["bytes"] < MAX_FILE_BYTES
            and mag <= MAGENTA_MAX_RATIO
            and abs(info["fps"] - exp_fps) <= 1.0
        )
        if not ok:
            failures.append(f"FAIL {label}: {info}")
        print(
            f"[{'PASS' if ok else 'FAIL'}] {label:<30} "
            f"{info['width']}x{info['height']} {info['fps']:5.1f}fps {info['duration']:4.2f}s "
            f"{info['bytes']/1024:6.1f}KB aac={info['sample_rate']}Hz/{info['channels']}ch "
            f"peak={info['peak_pcm']:.4f} mag={mag:.6f}"
        )

    summary_json = PILOT_DIR / "rfc006_candidates_verify.json"
    summary_json.write_text(json.dumps({"rows": rows, "failures": failures}, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    if failures:
        for f in failures:
            print("FAILURE:", f, file=sys.stderr)
        return 1
    print("RFC006_ALL_CANDIDATES_AND_MAGENTA_GATES_PASS")
    return 0


def main() -> int:
    configure_utf8_console()
    parser = argparse.ArgumentParser(description="RFC-006 60fps Before/After & avatar_v3 Candidates Pipeline")
    parser.add_argument("--skip-capture", action="store_true", help="Skip Godot Vulkan capture; mix & encode from raw frames")
    parser.add_argument("--verify-only", action="store_true", help="Run ffprobe + PCM + magenta pixel verification only")
    args = parser.parse_args()

    if args.verify_only:
        return run_verify_all()

    if not args.skip_capture:
        run_godot_capture()

    preload_all_sfx()
    results_map: dict[str, dict[str, Any]] = {}

    ba_res = build_split_screen_before_after()
    results_map["rfc006_before_vs_after_3s"] = ba_res
    print(
        f"[SPLIT_60FPS] rfc006_before_vs_after_3s "
        f"{ba_res['bytes']/1024:6.1f}KB peak={ba_res['peak_pcm']:.4f} "
        f"hits=({ba_res['before_hits']}/{ba_res['after_hits']}) kf={ba_res['keyframe_png']}"
    )

    keyframe_targets = {
        "vfx_cand_cel_multislash_3s": PILOT_DIR / "vfx_burnt_fish_keyframe.png",
        "vfx_cand_awk_shockwave_3s": PILOT_DIR / "vfx_obssidian_keyframe.png",
    }
    for cid in CANDIDATE_CLIPS_60FPS:
        res = encode_single_candidate(cid, fps=60, keyframe_out=keyframe_targets.get(cid))
        results_map[cid] = res
        print(
            f"[VFX_60FPS]   {cid:<30} {res['bytes']/1024:6.1f}KB "
            f"peak={res['peak_pcm']:.4f} sfx={res['sfx_events']} kf={res['keyframe_png']}"
        )

    for cid in CANDIDATE_CLIPS_30FPS:
        res = encode_single_candidate(cid, fps=30)
        results_map[cid] = res
        print(
            f"[MOT_30FPS]   {cid:<30} {res['bytes']/1024:6.1f}KB "
            f"peak={res['peak_pcm']:.4f} sfx={res['sfx_events']}"
        )

    update_candidates_manifest(results_map)
    return run_verify_all()


if __name__ == "__main__":
    sys.exit(main())
