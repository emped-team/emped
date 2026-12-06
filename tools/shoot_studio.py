#!/usr/bin/env python3
"""HeroCraft 0-Token Deterministic Incremental Capture & Quality Gate Studio.

Standardized workflow driven by declarative `tools/move_matrix_spec.json`:
  - `--seed-cache`:  Seed SHA-256 dependency cache from verified clips on disk (0s Godot) + run 3 gates.
  - `--changed`:     Hash-diff visual/audio/output dependencies -> skip unchanged, audio-remix audio-only
                     deltas, or filtered Godot re-shoot visual deltas + run 3 gates.
  - `--audio-only`:  Skip Godot 3D rendering completely (0s) -> parallel FFmpeg `-c:v copy` audio remix
                     from raw events + CC0 `.ogg` SFX + run 3 gates.
  - `--body/--weapon/--cmd`: Pinpoint subset recapture (or combine with `--audio-only`/`--verify-only`).
  - `--all`:         Full clean 72-clip Godot capture + encode + `site/data/move_matrix.json` refresh.
  - `--verify-only`: Run the 3-part automatic quality gate without re-shooting or remixing.

Every successful run writes `site/data/latest_changed_clips.json` for automatic 3-Split PatchNote Reel
consumption (`tools/reels_studio/scripts/build_patchnote_reel.py`).
NEVER modifies `override.cfg` or runs git/deploy commands.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import datetime as dt
import hashlib
import io
import json
import os
import subprocess
import sys
import time
import wave
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_SPEC_PATH = REPO_ROOT / "tools" / "move_matrix_spec.json"
SFX_ROOT = REPO_ROOT / "assets" / "audio" / "sfx"
DEFAULT_GODOT_EXE = (
    Path(os.environ.get("LOCALAPPDATA", ""))
    / "Programs"
    / "Godot"
    / "Godot_v4.7.2-stable_win64_console.exe"
)
KST = dt.timezone(dt.timedelta(hours=9))

WEAPON_PRIORITY = {"sword": 3, "gloves": 2, "bare": 1}
BODY_PRIORITY = {"agile": 3, "heavy": 2, "balanced": 1}


def configure_utf8_console() -> None:
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def now_kst_iso() -> str:
    return dt.datetime.now(KST).isoformat(timespec="seconds")


def db_to_linear(db: float) -> float:
    return float(10.0 ** (db / 20.0))


def resolve_repo_path(path_str: str) -> Path:
    p = Path(path_str)
    if p.is_absolute():
        return p
    return REPO_ROOT / p


def resolve_sfx_path(res_path: str) -> Path | None:
    if not res_path:
        return None
    norm = res_path.strip()
    if norm.startswith("res://"):
        p = REPO_ROOT / norm[len("res://") :]
        return p if p.is_file() else None
    p = Path(norm)
    if p.is_file():
        return p
    p2 = REPO_ROOT / norm
    if p2.is_file():
        return p2
    p3 = SFX_ROOT / norm
    return p3 if p3.is_file() else None


@dataclass(frozen=True)
class ClipSpec:
    clip_key: str
    matrix_id: str
    filter_tuple: str
    body: dict[str, Any]
    weapon: dict[str, Any]
    cmd: dict[str, Any]
    out_mp4: Path
    mp4_rel_path: str
    raw_events_path: Path
    raw_meta_path: Path
    raw_silent_mp4: Path
    raw_frames_dir: Path


class DependencyHasher:
    """In-memory cached SHA-256 content hasher for zero-redundancy incremental builds."""

    def __init__(self, spec: dict[str, Any], repo_root: Path) -> None:
        self.spec = spec
        self.repo_root = repo_root
        self._file_hashes: dict[Path, str] = {}
        self._shared_visual_files = self._expand_globs(
            spec.get("dependency_globs", {}).get("visual_shared", [])
        )

    def _expand_globs(self, patterns: list[str]) -> list[Path]:
        found: set[Path] = set()
        for pat in patterns:
            for p in self.repo_root.glob(pat):
                if p.is_file():
                    found.add(p.resolve())
        return sorted(found, key=lambda p: str(p).lower())

    def hash_file(self, path: Path) -> str:
        resolved = path.resolve()
        cached = self._file_hashes.get(resolved)
        if cached is not None:
            return cached
        if not resolved.is_file():
            self._file_hashes[resolved] = "MISSING"
            return "MISSING"
        h = hashlib.sha256()
        with resolved.open("rb") as f:
            for chunk in iter(lambda: f.read(1 << 20), b""):
                h.update(chunk)
        digest = h.hexdigest()
        self._file_hashes[resolved] = digest
        return digest

    def invalidate_file(self, path: Path) -> None:
        self._file_hashes.pop(path.resolve(), None)

    def _rel_label(self, path: Path) -> str:
        try:
            return str(path.resolve().relative_to(self.repo_root.resolve())).replace("\\", "/")
        except ValueError:
            return str(path.resolve()).replace("\\", "/")

    def _digest_entries(self, paths: list[Path], extra_meta: dict[str, Any]) -> str:
        h = hashlib.sha256()
        seen: set[Path] = set()
        for p in sorted({x.resolve() for x in paths}, key=lambda x: str(x).lower()):
            if p in seen:
                continue
            seen.add(p)
            h.update(self._rel_label(p).encode("utf-8"))
            h.update(b"=")
            h.update(self.hash_file(p).encode("ascii"))
            h.update(b"\n")
        h.update(b"__META__=")
        h.update(json.dumps(extra_meta, sort_keys=True, ensure_ascii=False).encode("utf-8"))
        return h.hexdigest()

    def clip_hashes(self, clip: ClipSpec) -> dict[str, str]:
        visual_paths: list[Path] = list(self._shared_visual_files)
        for rel in clip.body.get("dependency_files", []):
            visual_paths.append(resolve_repo_path(rel))
        for rel in clip.weapon.get("dependency_files", []):
            visual_paths.append(resolve_repo_path(rel))

        visual_meta = {
            "body_id": clip.body["body_id"],
            "avatar_body_id": clip.body.get("avatar_body_id"),
            "head_id": clip.body.get("head_id"),
            "hair_id": clip.body.get("hair_id"),
            "face_preset_idx": clip.body.get("face_preset_idx"),
            "eye_style": clip.body.get("eye_style"),
            "hair_tint": clip.body.get("hair_tint"),
            "weapon_id": clip.weapon["weapon_id"],
            "expect_weapon_mesh_visible": bool(clip.weapon.get("expect_weapon_mesh_visible", False)),
            "cmd_id": clip.cmd["cmd_id"],
            "ticks": int(clip.cmd["ticks"]),
            "camera_preset": self.spec.get("camera_preset", {}),
        }
        visual_sha = self._digest_entries(visual_paths, visual_meta)

        sfx_cfg = self.spec.get("sfx_mapping", {})
        mat = str(clip.weapon.get("sfx_material", "flesh_punch"))
        audio_paths: list[Path] = []
        for rel in sfx_cfg.get("materials", {}).get(mat, []):
            audio_paths.append(resolve_repo_path(rel))
        for rel in sfx_cfg.get("common_reactions", []):
            audio_paths.append(resolve_repo_path(rel))

        if clip.raw_events_path.is_file():
            audio_paths.append(clip.raw_events_path)
            try:
                events = json.loads(clip.raw_events_path.read_text(encoding="utf-8"))
                for ev in events:
                    p = resolve_sfx_path(str(ev.get("res_path", "")))
                    if p is not None:
                        audio_paths.append(p)
            except (OSError, json.JSONDecodeError):
                pass

        audio_meta = {
            "sfx_material": mat,
            "sample_rate": int(sfx_cfg.get("sample_rate", 48000)),
            "channels": int(sfx_cfg.get("channels", 2)),
            "aac_bitrate": str(sfx_cfg.get("aac_bitrate", "144k")),
            "makeup_gain_db": float(sfx_cfg.get("makeup_gain_db", 7.5)),
            "soft_limiter_ceiling": float(sfx_cfg.get("soft_limiter_ceiling", 0.89)),
        }
        audio_sha = self._digest_entries(audio_paths, audio_meta)
        output_sha = self.hash_file(clip.out_mp4) if clip.out_mp4.is_file() else ""
        return {
            "visual_sha256": visual_sha,
            "audio_sha256": audio_sha,
            "output_sha256": output_sha,
        }


def load_spec(spec_path: Path) -> dict[str, Any]:
    if not spec_path.is_file():
        raise FileNotFoundError(f"Spec file not found: {spec_path}")
    return json.loads(spec_path.read_text(encoding="utf-8"))


def build_clip_catalog(spec: dict[str, Any]) -> list[ClipSpec]:
    raw_dir = Path(spec["raw_cache_dir"])
    out_dir_rel = str(spec["output_clips_dir"]).replace("\\", "/").strip("/")
    out_dir = REPO_ROOT / out_dir_rel
    catalog: list[ClipSpec] = []
    for body in spec["bodies"]:
        b_slug = str(body["slug"])
        for weapon in spec["weapons"]:
            w_slug = str(weapon["slug"])
            for cmd in spec["commands"]:
                cmd_id = str(cmd["cmd_id"])
                ck = f"{b_slug}_{w_slug}_{cmd_id}"
                catalog.append(
                    ClipSpec(
                        clip_key=ck,
                        matrix_id=f"mtx_{ck}",
                        filter_tuple=f"{b_slug}:{w_slug}:{cmd_id}",
                        body=body,
                        weapon=weapon,
                        cmd=cmd,
                        out_mp4=out_dir / f"{ck}.mp4",
                        mp4_rel_path=f"{out_dir_rel}/{ck}.mp4",
                        raw_events_path=raw_dir / f"{ck}.events.json",
                        raw_meta_path=raw_dir / f"{ck}.meta.json",
                        raw_silent_mp4=raw_dir / f"{ck}.video.mp4",
                        raw_frames_dir=raw_dir / ck,
                    )
                )
    return catalog


def _split_csv_args(raw_values: list[str] | None) -> list[str]:
    out: list[str] = []
    if not raw_values:
        return out
    for v in raw_values:
        for tok in v.split(","):
            t = tok.strip().lower()
            if t:
                out.append(t)
    return out


def resolve_selected_clips(
    spec: dict[str, Any],
    catalog: list[ClipSpec],
    body_args: list[str] | None,
    weapon_args: list[str] | None,
    cmd_args: list[str] | None,
    clip_args: list[str] | None,
) -> tuple[list[ClipSpec], bool]:
    body_map: dict[str, str] = {}
    for b in spec["bodies"]:
        body_map[str(b["slug"]).lower()] = str(b["slug"]).lower()
        body_map[str(b["body_id"]).lower()] = str(b["slug"]).lower()

    weapon_map: dict[str, str] = {}
    for w in spec["weapons"]:
        weapon_map[str(w["slug"]).lower()] = str(w["slug"]).lower()
        weapon_map[str(w["weapon_id"]).lower()] = str(w["slug"]).lower()

    cmd_map: dict[str, str] = {}
    for c in spec["commands"]:
        cid = str(c["cmd_id"]).lower()
        cmd_map[cid] = cid
        for alias in c.get("aliases", []):
            cmd_map[str(alias).lower()] = cid

    sel_bodies: set[str] = set()
    for tok in _split_csv_args(body_args):
        if tok not in body_map:
            raise ValueError(f"Unknown --body '{tok}'. Valid: {sorted(body_map.keys())}")
        sel_bodies.add(body_map[tok])

    sel_weapons: set[str] = set()
    for tok in _split_csv_args(weapon_args):
        if tok not in weapon_map:
            raise ValueError(f"Unknown --weapon '{tok}'. Valid: {sorted(weapon_map.keys())}")
        sel_weapons.add(weapon_map[tok])

    sel_cmds: set[str] = set()
    for tok in _split_csv_args(cmd_args):
        if tok not in cmd_map:
            raise ValueError(f"Unknown --cmd '{tok}'. Valid: {sorted(cmd_map.keys())}")
        sel_cmds.add(cmd_map[tok])

    sel_clips: set[str] = set()
    valid_keys = {c.clip_key for c in catalog}
    for tok in _split_csv_args(clip_args):
        norm = tok[4:] if tok.startswith("mtx_") else tok
        if norm not in valid_keys:
            raise ValueError(f"Unknown --clip '{tok}'. Example: agile_sword_zxc")
        sel_clips.add(norm)

    is_filtered = bool(sel_bodies or sel_weapons or sel_cmds or sel_clips)
    if not is_filtered:
        return list(catalog), False

    selected: list[ClipSpec] = []
    for clip in catalog:
        if sel_clips and clip.clip_key not in sel_clips:
            continue
        if sel_bodies and str(clip.body["slug"]).lower() not in sel_bodies:
            continue
        if sel_weapons and str(clip.weapon["slug"]).lower() not in sel_weapons:
            continue
        if sel_cmds and str(clip.cmd["cmd_id"]).lower() not in sel_cmds:
            continue
        selected.append(clip)

    if not selected:
        raise ValueError("Filter selection matched 0 clips.")
    return selected, True


class AudioMixer:
    """Thread-safe CC0 .ogg decoder & exact-millisecond WAV mixer."""

    def __init__(self, sfx_cfg: dict[str, Any]) -> None:
        self.sample_rate = int(sfx_cfg.get("sample_rate", 48000))
        self.channels = int(sfx_cfg.get("channels", 2))
        self.aac_bitrate = str(sfx_cfg.get("aac_bitrate", "144k"))
        self.makeup_gain_db = float(sfx_cfg.get("makeup_gain_db", 7.5))
        self.limiter_ceiling = float(sfx_cfg.get("soft_limiter_ceiling", 0.89))
        self._cache: dict[str, np.ndarray] = {}

    def decode_ogg(self, ogg_path: Path) -> np.ndarray:
        key = str(ogg_path.resolve())
        cached = self._cache.get(key)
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
            str(self.sample_rate),
            "-ac",
            str(self.channels),
            "pipe:1",
        ]
        proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
        arr = np.frombuffer(proc.stdout, dtype=np.float32)
        if arr.size == 0:
            arr = np.zeros((1, self.channels), dtype=np.float32)
        else:
            n_frames = arr.size // self.channels
            arr = arr[: n_frames * self.channels].reshape((n_frames, self.channels)).copy()
        self._cache[key] = arr
        return arr

    def preload_for_clips(self, clips: list[ClipSpec], workers: int) -> int:
        unique_paths: set[Path] = set()
        for clip in clips:
            if not clip.raw_events_path.is_file():
                continue
            try:
                events = json.loads(clip.raw_events_path.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError):
                continue
            for ev in events:
                p = resolve_sfx_path(str(ev.get("res_path", "")))
                if p is not None:
                    unique_paths.add(p.resolve())
        to_decode = [p for p in sorted(unique_paths) if str(p) not in self._cache]
        if not to_decode:
            return 0
        with concurrent.futures.ThreadPoolExecutor(max_workers=min(workers, max(1, len(to_decode)))) as pool:
            list(pool.map(self.decode_ogg, to_decode))
        return len(to_decode)

    @staticmethod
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

    def mix_events_to_wav(self, events: list[dict[str, Any]], duration_sec: float, wav_out: Path) -> float:
        total_samples = max(self.sample_rate // 2, int(round(duration_sec * self.sample_rate)))
        buf = np.zeros((total_samples, self.channels), dtype=np.float32)
        for ev in events:
            sfx_file = resolve_sfx_path(str(ev.get("res_path", "")))
            if sfx_file is None:
                continue
            src = self.decode_ogg(sfx_file)
            pitch = float(ev.get("pitch_scale", 1.0))
            vol_db = float(ev.get("volume_db", -6.0))
            ms = max(0, int(round(float(ev.get("ms", 0)))))
            clip_arr = self.resample_stereo(src, pitch)
            gain = db_to_linear(vol_db + self.makeup_gain_db)
            start_idx = int(ms * (self.sample_rate // 1000))
            if start_idx >= total_samples:
                continue
            copy_len = min(clip_arr.shape[0], total_samples - start_idx)
            if copy_len > 0:
                buf[start_idx : start_idx + copy_len] += clip_arr[:copy_len] * gain

        ceil = self.limiter_ceiling
        buf = ceil * np.tanh(buf / ceil)
        peak = float(np.max(np.abs(buf))) if buf.size else 0.0
        pcm16 = np.clip(np.round(buf * 32767.0), -32768, 32767).astype(np.int16)

        wav_out.parent.mkdir(parents=True, exist_ok=True)
        with wave.open(str(wav_out), "wb") as wf:
            wf.setnchannels(self.channels)
            wf.setsampwidth(2)
            wf.setframerate(self.sample_rate)
            wf.writeframes(pcm16.tobytes())
        return peak


def ffprobe_streams(mp4_path: Path) -> dict[str, Any]:
    cmd = [
        "ffprobe",
        "-v",
        "error",
        "-show_entries",
        "format=duration,size",
        "-show_entries",
        "stream=codec_type,codec_name,width,height,sample_rate,channels",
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
    return {
        "bytes": int(fmt.get("size", mp4_path.stat().st_size)),
        "duration": float(fmt.get("duration", 0.0)),
        "v_codec": v_stream.get("codec_name") if v_stream else None,
        "width": int(v_stream.get("width", 0)) if v_stream else 0,
        "height": int(v_stream.get("height", 0)) if v_stream else 0,
        "a_codec": a_stream.get("codec_name") if a_stream else None,
        "sample_rate": int(a_stream.get("sample_rate", 0)) if a_stream else 0,
        "channels": int(a_stream.get("channels", 0)) if a_stream else 0,
    }


def encode_frames_with_audio(
    frames_dir: Path,
    wav_path: Path,
    out_mp4: Path,
    sfx_cfg: dict[str, Any],
    max_file_bytes: int,
) -> int:
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    tmp_mp4 = out_mp4.with_suffix(".encode.tmp.mp4")
    sr = str(int(sfx_cfg.get("sample_rate", 48000)))
    ch = str(int(sfx_cfg.get("channels", 2)))
    abr = str(sfx_cfg.get("aac_bitrate", "144k"))
    try:
        for crf in (24, 27, 30):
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
                abr,
                "-ar",
                sr,
                "-ac",
                ch,
                "-shortest",
                "-movflags",
                "+faststart",
                str(tmp_mp4),
            ]
            subprocess.run(cmd, check=True)
            if tmp_mp4.stat().st_size < max_file_bytes:
                break
        os.replace(tmp_mp4, out_mp4)
        return out_mp4.stat().st_size
    finally:
        if tmp_mp4.exists():
            tmp_mp4.unlink(missing_ok=True)


def remix_audio_copy_video(
    src_mp4: Path,
    wav_path: Path,
    out_mp4: Path,
    sfx_cfg: dict[str, Any],
    video_is_h264: bool,
) -> int:
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    tmp_mp4 = out_mp4.with_suffix(".remix.tmp.mp4")
    sr = str(int(sfx_cfg.get("sample_rate", 48000)))
    ch = str(int(sfx_cfg.get("channels", 2)))
    abr = str(sfx_cfg.get("aac_bitrate", "144k"))
    v_args = ["-c:v", "copy"] if video_is_h264 else ["-c:v", "libx264", "-preset", "fast", "-crf", "24", "-pix_fmt", "yuv420p"]
    cmd = [
        "ffmpeg",
        "-y",
        "-v",
        "error",
        "-i",
        str(src_mp4),
        "-i",
        str(wav_path),
        "-map",
        "0:v:0",
        "-map",
        "1:a:0",
        *v_args,
        "-c:a",
        "aac",
        "-b:a",
        abr,
        "-ar",
        sr,
        "-ac",
        ch,
        "-shortest",
        "-movflags",
        "+faststart",
        str(tmp_mp4),
    ]
    try:
        subprocess.run(cmd, check=True)
        os.replace(tmp_mp4, out_mp4)
        return out_mp4.stat().st_size
    finally:
        if tmp_mp4.exists():
            tmp_mp4.unlink(missing_ok=True)


def remix_single_clip_audio_only(
    clip: ClipSpec,
    mixer: AudioMixer,
    spec: dict[str, Any],
    move_matrix_index: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    if not clip.raw_events_path.is_file():
        raise FileNotFoundError(f"Missing raw SFX events for {clip.clip_key}: {clip.raw_events_path}")
    events = json.loads(clip.raw_events_path.read_text(encoding="utf-8"))

    duration_sec = 0.0
    if clip.raw_meta_path.is_file():
        meta = json.loads(clip.raw_meta_path.read_text(encoding="utf-8"))
        duration_sec = float(meta.get("duration_sec", 0.0))
    if duration_sec <= 0.0 and clip.matrix_id in move_matrix_index:
        duration_sec = float(move_matrix_index[clip.matrix_id].get("duration_sec", 0.0))

    src_video: Path | None = None
    if clip.raw_silent_mp4.is_file():
        src_video = clip.raw_silent_mp4
    elif clip.out_mp4.is_file():
        src_video = clip.out_mp4

    sfx_cfg = spec.get("sfx_mapping", {})
    max_bytes = int(spec.get("quality_gates", {}).get("max_file_bytes", 3 * 1024 * 1024))
    wav_path = Path(spec["raw_cache_dir"]) / f"{clip.clip_key}.mix.wav"

    if src_video is not None:
        probe = ffprobe_streams(src_video)
        if duration_sec <= 0.0:
            duration_sec = float(probe.get("duration", 2.8))
        peak = mixer.mix_events_to_wav(events, duration_sec, wav_path)
        out_bytes = remix_audio_copy_video(
            src_mp4=src_video,
            wav_path=wav_path,
            out_mp4=clip.out_mp4,
            sfx_cfg=sfx_cfg,
            video_is_h264=(probe.get("v_codec") == "h264"),
        )
        method = "copy_h264" if probe.get("v_codec") == "h264" else "reencode_v"
    elif (clip.raw_frames_dir / "f_0000.png").is_file():
        if duration_sec <= 0.0:
            duration_sec = round(float(clip.cmd["ticks"]) / 60.0, 2)
        peak = mixer.mix_events_to_wav(events, duration_sec, wav_path)
        out_bytes = encode_frames_with_audio(clip.raw_frames_dir, wav_path, clip.out_mp4, sfx_cfg, max_bytes)
        method = "frames_fallback"
    else:
        raise FileNotFoundError(
            f"No cached video or raw frames for {clip.clip_key} "
            f"(checked {clip.raw_silent_mp4}, {clip.out_mp4}, {clip.raw_frames_dir})"
        )

    return {
        "clip_key": clip.clip_key,
        "bytes": out_bytes,
        "peak_pcm": peak,
        "method": method,
    }


def encode_single_clip_from_raw(
    clip: ClipSpec,
    mixer: AudioMixer,
    spec: dict[str, Any],
) -> dict[str, Any]:
    if not clip.raw_meta_path.is_file() or not clip.raw_events_path.is_file():
        raise FileNotFoundError(f"Missing raw meta/events after Godot capture for {clip.clip_key}")
    meta = json.loads(clip.raw_meta_path.read_text(encoding="utf-8"))
    events = json.loads(clip.raw_events_path.read_text(encoding="utf-8"))
    frames_dir = Path(meta.get("frames_dir", str(clip.raw_frames_dir)))
    duration_sec = float(meta.get("duration_sec", round(float(clip.cmd["ticks"]) / 60.0, 2)))
    wav_path = Path(spec["raw_cache_dir"]) / f"{clip.clip_key}.mix.wav"
    sfx_cfg = spec.get("sfx_mapping", {})
    max_bytes = int(spec.get("quality_gates", {}).get("max_file_bytes", 3 * 1024 * 1024))

    peak = mixer.mix_events_to_wav(events, duration_sec, wav_path)
    out_bytes = encode_frames_with_audio(frames_dir, wav_path, clip.out_mp4, sfx_cfg, max_bytes)
    return {
        "clip_key": clip.clip_key,
        "bytes": out_bytes,
        "peak_pcm": peak,
        "meta": meta,
        "events": events,
    }


def resolve_godot_exe() -> Path:
    env_override = os.environ.get("GODOT_EXE", "").strip()
    if env_override:
        p = Path(env_override)
        if p.is_file():
            return p
    if DEFAULT_GODOT_EXE.is_file():
        return DEFAULT_GODOT_EXE
    raise FileNotFoundError(f"Godot executable not found: {DEFAULT_GODOT_EXE}")


def run_godot_subset_capture(spec: dict[str, Any], clips: list[ClipSpec], is_full_all: bool) -> float:
    godot_exe = resolve_godot_exe()
    cam = spec.get("camera_preset", {})
    res = cam.get("resolution", [640, 360])
    res_str = f"{int(res[0])}x{int(res[1])}"
    phys_fps = str(int(cam.get("physics_fps", 60)))
    gd_script = str(spec.get("godot_script", "tools/capture_move_matrix_batch.gd"))

    cmd = [
        str(godot_exe),
        "--path",
        str(REPO_ROOT),
        "--rendering-method",
        "forward_plus",
        "--windowed",
        "--resolution",
        res_str,
        "--fixed-fps",
        phys_fps,
        "--disable-vsync",
        "-s",
        gd_script,
        "--",
        "--only-matrix",
    ]
    env = os.environ.copy()
    if not is_full_all:
        filter_str = ",".join(c.filter_tuple for c in clips)
        cmd.append(f"--filter={filter_str}")
        env["SHOOT_STUDIO_FILTER"] = filter_str
    else:
        env.pop("SHOOT_STUDIO_FILTER", None)

    print(
        f"[GODOT] Launching Vulkan Forward+ capture ({'ALL 72' if is_full_all else f'{len(clips)} clip(s)'}, {res_str})..."
    )
    t0 = time.perf_counter()
    subprocess.run(cmd, env=env, check=True)
    elapsed = time.perf_counter() - t0
    print(f"[GODOT] Capture finished in {elapsed:.2f}s")
    return elapsed


def _dedup_timestamps_ms(raw_ms: list[int], min_gap_ms: int) -> list[int]:
    out: list[int] = []
    for ms in sorted(set(raw_ms)):
        if not out or (ms - out[-1]) >= min_gap_ms:
            out.append(ms)
    return out


def load_valid_sfx_ids(spec: dict[str, Any]) -> set[str]:
    p = resolve_repo_path(str(spec.get("sfx_audition_json", "site/data/sfx_audition.json")))
    if not p.is_file():
        return set()
    data = json.loads(p.read_text(encoding="utf-8"))
    return {str(it.get("id", "")).strip() for it in data.get("items", []) if str(it.get("id", "")).strip()}


def extract_sfx_telemetry(
    events: list[dict[str, Any]],
    cmd_id: str,
    body_id: str,
    sfx_material: str,
    fallback_whoosh_ms: int,
    fallback_hit_ms: int,
    valid_sfx_ids: set[str],
) -> tuple[list[int], list[int], str]:
    whoosh_raw: list[int] = []
    hit_raw: list[int] = []
    event_stems: list[str] = []

    for ev in events:
        rp = str(ev.get("res_path", "")).strip()
        rp_l = rp.lower()
        ms = max(0, int(round(float(ev.get("ms", 0)))))
        stem = Path(rp).stem
        if stem:
            event_stems.append(stem)
        if "whoosh" in rp_l or "slash.ogg" in rp_l:
            whoosh_raw.append(ms)
        if any(
            tok in rp_l
            for tok in (
                "hit",
                "heavy",
                "guard_block",
                "guard_counter",
                "guard_break",
                "special_burst",
                "ground_bounce",
            )
        ):
            hit_raw.append(ms)

    whoosh_ts = _dedup_timestamps_ms(whoosh_raw, 60)
    hit_ts = _dedup_timestamps_ms(hit_raw, 55)
    if not hit_ts and events:
        fb = fallback_hit_ms if fallback_hit_ms >= 0 else max(0, int(round(float(events[-1].get("ms", 0)))))
        hit_ts = [fb]

    chosen_id = ""
    if cmd_id == "xc_guard":
        for cand in ("mat_guard_block_01", "mat_guard_block_02", "guard_counter"):
            if cand in event_stems and (not valid_sfx_ids or cand in valid_sfx_ids):
                chosen_id = cand
                break
        if not chosen_id:
            chosen_id = "mat_guard_block_01"
    else:
        prefer_heavy = cmd_id in ("zxc", "zx") or body_id == "body_heavy"
        preferred_stems = [
            st
            for st in event_stems
            if (not valid_sfx_ids or st in valid_sfx_ids)
            and any(k in st for k in ("hit", "heavy", "burst", "bounce"))
        ]
        if prefer_heavy:
            heavy_first = [st for st in preferred_stems if any(k in st for k in ("heavy", "burst", "bounce"))]
            if heavy_first:
                chosen_id = heavy_first[0]
        if not chosen_id and preferred_stems:
            chosen_id = preferred_stems[0]

    if not chosen_id or (valid_sfx_ids and chosen_id not in valid_sfx_ids):
        is_heavy_ctx = cmd_id in ("zxc", "zx") or body_id == "body_heavy"
        if sfx_material == "blade_slash":
            chosen_id = "mat_blade_heavy_01" if is_heavy_ctx else "mat_blade_hit_01"
        elif sfx_material == "heavy_blunt":
            chosen_id = "mat_blunt_heavy_01" if is_heavy_ctx else "mat_blunt_hit_01"
        else:
            chosen_id = "mat_fist_heavy_01" if is_heavy_ctx else "mat_fist_hit_01"

    return whoosh_ts, hit_ts, chosen_id


def build_matrix_entry_from_meta(
    meta: dict[str, Any],
    events: list[dict[str, Any]],
    valid_sfx_ids: set[str],
) -> dict[str, Any]:
    title_clean = (
        str(meta["title_ko"])
        .replace(" (띄우기→!)", "")
        .replace(" (OTG 픽업 →C / X / DXC)", " (OTG 픽업)")
        .strip()
    )
    whoosh_ts, hit_ts, default_hit_sfx_id = extract_sfx_telemetry(
        events=events,
        cmd_id=str(meta["cmd_id"]),
        body_id=str(meta["body_id"]),
        sfx_material=str(meta["sfx_material"]),
        fallback_whoosh_ms=int(meta.get("first_whoosh_ms", -1)),
        fallback_hit_ms=int(meta.get("first_hit_ms", -1)),
        valid_sfx_ids=valid_sfx_ids,
    )
    return {
        "id": str(meta["id"]),
        "body_id": str(meta["body_id"]),
        "weapon_id": str(meta["weapon_id"]),
        "slot_order": int(meta["slot_order"]),
        "cmd_id": str(meta["cmd_id"]),
        "keycaps": list(meta["keycaps"]),
        "cmd_role": str(meta["cmd_role"]),
        "title_ko": title_clean,
        "video_path": str(meta["video_path"]),
        "duration_sec": float(meta["duration_sec"]),
        "hits_landed": int(meta["hits_landed"]),
        "total_damage": float(meta["total_damage"]),
        "sfx_material": str(meta["sfx_material"]),
        "sfx_event_count": int(meta["sfx_event_count"]),
        "first_whoosh_ms": whoosh_ts[0] if whoosh_ts else int(meta.get("first_whoosh_ms", 0)),
        "first_hit_ms": hit_ts[0] if hit_ts else int(meta.get("first_hit_ms", 0)),
        "whoosh_timestamps_ms": whoosh_ts,
        "hit_timestamps_ms": hit_ts,
        "default_hit_sfx_id": default_hit_sfx_id,
        "sword_mesh_verified": bool(meta.get("sword_mesh_verified", False)),
        "has_audio_aac": True,
    }


def load_move_matrix_index(spec: dict[str, Any]) -> tuple[dict[str, Any], dict[str, dict[str, Any]]]:
    mm_path = resolve_repo_path(str(spec["move_matrix_json"]))
    if not mm_path.is_file():
        return {}, {}
    payload = json.loads(mm_path.read_text(encoding="utf-8"))
    idx = {str(c.get("id", "")): c for c in payload.get("clips", []) if c.get("id")}
    return payload, idx


def merge_move_matrix_json(
    spec: dict[str, Any],
    updated_results: list[dict[str, Any]],
    full_rebuild: bool,
) -> dict[str, dict[str, Any]]:
    mm_path = resolve_repo_path(str(spec["move_matrix_json"]))
    valid_sfx_ids = load_valid_sfx_ids(spec)
    existing_payload, existing_idx = load_move_matrix_index(spec)

    merged: dict[str, dict[str, Any]] = {} if full_rebuild else dict(existing_idx)
    for res in updated_results:
        entry = build_matrix_entry_from_meta(res["meta"], res["events"], valid_sfx_ids)
        merged[entry["id"]] = entry

    body_order = [str(b["body_id"]) for b in spec["bodies"]]
    wep_order = [str(w["weapon_id"]) for w in spec["weapons"]]
    sorted_clips = sorted(
        merged.values(),
        key=lambda c: (
            body_order.index(c["body_id"]) if c["body_id"] in body_order else 999,
            wep_order.index(c["weapon_id"]) if c["weapon_id"] in wep_order else 999,
            int(c.get("slot_order", 99)),
        ),
    )

    bodies_out = [
        {
            "id": str(b["body_id"]),
            "short": str(b["slug"]),
            "tab_label": str(b.get("tab_label", b["label_ko"])),
            "tab_sub": str(b.get("tab_sub", "")),
            "engine_name": str(b["label_ko"]),
        }
        for b in spec["bodies"]
    ]
    weapons_out = [
        {
            "id": str(w["weapon_id"]),
            "short": str(w["slug"]),
            "label": str(w["label_ko"]),
            "sfx_material": str(w["sfx_material"]),
        }
        for w in spec["weapons"]
    ]

    payload = {
        "schema_version": 2,
        "generated_at": now_kst_iso(),
        "audio_codec": f"aac {int(spec['sfx_mapping'].get('sample_rate', 48000))}Hz stereo",
        "total_clips": len(sorted_clips),
        "bodies": existing_payload.get("bodies") or bodies_out,
        "weapons": existing_payload.get("weapons") or weapons_out,
        "clips": sorted_clips,
    }
    mm_path.parent.mkdir(parents=True, exist_ok=True)
    mm_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return {str(c["id"]): c for c in sorted_clips}


def measure_pcm_peak(mp4_path: Path, sample_rate: int, channels: int) -> float:
    cmd = [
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
        str(sample_rate),
        "-ac",
        str(channels),
        "pipe:1",
    ]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
    arr = np.frombuffer(proc.stdout, dtype=np.float32)
    return float(np.max(np.abs(arr))) if arr.size else 0.0


def inspect_magenta_keyframes(
    mp4_path: Path,
    duration_sec: float,
    hit_timestamps_ms: list[int],
    gate_cfg: dict[str, Any],
) -> tuple[float, list[dict[str, float]]]:
    r_min = int(gate_cfg.get("magenta_r_min", 210))
    g_max = int(gate_cfg.get("magenta_g_max", 70))
    b_min = int(gate_cfg.get("magenta_b_min", 180))

    dur = max(0.2, float(duration_sec))
    raw_ts: list[float] = [dur * 0.5]
    if hit_timestamps_ms:
        raw_ts.append(hit_timestamps_ms[0] / 1000.0)
        if len(hit_timestamps_ms) > 1:
            raw_ts.append(hit_timestamps_ms[-1] / 1000.0)

    sample_ts: list[float] = []
    for t in raw_ts:
        clamped = max(0.05, min(dur - 0.05, float(t)))
        if not any(abs(clamped - prev) < 0.18 for prev in sample_ts):
            sample_ts.append(clamped)

    worst_ratio = 0.0
    details: list[dict[str, float]] = []
    for ts in sample_ts:
        cmd = [
            "ffmpeg",
            "-v",
            "error",
            "-ss",
            f"{ts:.3f}",
            "-i",
            str(mp4_path),
            "-frames:v",
            "1",
            "-f",
            "image2pipe",
            "-vcodec",
            "png",
            "pipe:1",
        ]
        proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
        if not proc.stdout:
            continue
        with Image.open(io.BytesIO(proc.stdout)) as img:
            rgb = np.asarray(img.convert("RGB"), dtype=np.uint8)
        mask = (rgb[..., 0] > r_min) & (rgb[..., 1] < g_max) & (rgb[..., 2] > b_min)
        ratio = float(mask.mean()) if rgb.size else 0.0
        details.append({"ts_sec": round(ts, 3), "magenta_ratio": round(ratio, 6)})
        if ratio > worst_ratio:
            worst_ratio = ratio
    return worst_ratio, details


def verify_single_clip(
    clip: ClipSpec,
    spec: dict[str, Any],
    move_matrix_index: dict[str, dict[str, Any]],
) -> dict[str, Any]:
    gate_cfg = spec.get("quality_gates", {})
    exp_v = str(gate_cfg.get("video_codec", "h264"))
    exp_a = str(gate_cfg.get("audio_codec", "aac"))
    exp_sr = int(gate_cfg.get("sample_rate", 48000))
    exp_ch = int(gate_cfg.get("channels", 2))
    min_peak = float(gate_cfg.get("min_peak_pcm", 0.15))
    max_bytes = int(gate_cfg.get("max_file_bytes", 3 * 1024 * 1024))
    max_magenta = float(gate_cfg.get("magenta_max_ratio", 0.004))

    reasons: list[str] = []
    if not clip.out_mp4.is_file():
        return {
            "clip_key": clip.clip_key,
            "weapon_id": clip.weapon["weapon_id"],
            "passed": False,
            "gate1_pass": False,
            "gate2_pass": False,
            "gate3_pass": False,
            "bytes": 0,
            "peak_pcm": 0.0,
            "magenta_ratio": 1.0,
            "weapon_mesh_ok": False,
            "reasons": [f"missing_mp4:{clip.out_mp4}"],
        }

    # Gate 1: Stream / Audio / Size
    probe = ffprobe_streams(clip.out_mp4)
    peak_pcm = measure_pcm_peak(clip.out_mp4, exp_sr, exp_ch) if probe.get("a_codec") else 0.0
    g1_ok = True
    if probe.get("v_codec") != exp_v:
        g1_ok = False
        reasons.append(f"v_codec={probe.get('v_codec')}!=h264")
    if probe.get("a_codec") != exp_a:
        g1_ok = False
        reasons.append(f"a_codec={probe.get('a_codec')}!=aac")
    if int(probe.get("sample_rate", 0)) != exp_sr or int(probe.get("channels", 0)) != exp_ch:
        g1_ok = False
        reasons.append(f"audio={probe.get('sample_rate')}Hz/{probe.get('channels')}ch!={exp_sr}Hz/{exp_ch}ch")
    if peak_pcm < min_peak:
        g1_ok = False
        reasons.append(f"peak_pcm={peak_pcm:.3f}<{min_peak:.2f}")
    if int(probe.get("bytes", 0)) >= max_bytes:
        g1_ok = False
        reasons.append(f"size={probe.get('bytes')}>={max_bytes}")

    # Gather hit timestamps for Gate 2 & metadata for Gate 3
    mm_entry = move_matrix_index.get(clip.matrix_id, {})
    raw_meta: dict[str, Any] = {}
    if clip.raw_meta_path.is_file():
        try:
            raw_meta = json.loads(clip.raw_meta_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            raw_meta = {}

    hit_ts: list[int] = list(mm_entry.get("hit_timestamps_ms") or [])
    if not hit_ts and raw_meta.get("first_hit_ms") is not None:
        fh = int(raw_meta["first_hit_ms"])
        if fh > 0:
            hit_ts = [fh]

    # Gate 2: Banned Neon Magenta Pixel Detector
    magenta_ratio, keyframe_samples = inspect_magenta_keyframes(
        clip.out_mp4,
        float(probe.get("duration", 2.8)),
        hit_ts,
        gate_cfg,
    )
    g2_ok = magenta_ratio <= max_magenta
    if not g2_ok:
        reasons.append(f"neon_magenta_ratio={magenta_ratio:.5f}>{max_magenta:.4f}")

    # Gate 3: Weapon Mesh Visibility
    expect_mesh = bool(clip.weapon.get("expect_weapon_mesh_visible", False))
    g3_ok = True
    mesh_verified = False
    if expect_mesh:
        sources: list[tuple[str, bool]] = []
        if raw_meta:
            val = bool(raw_meta.get("weapon_mesh_visible", raw_meta.get("sword_mesh_verified", False)))
            sources.append(("raw_meta", val))
        if mm_entry:
            val = bool(mm_entry.get("sword_mesh_verified", False))
            sources.append(("move_matrix", val))
        if not sources:
            g3_ok = False
            reasons.append("weapon_mesh_meta_missing")
        else:
            mesh_verified = all(v for _, v in sources)
            if not mesh_verified:
                g3_ok = False
                reasons.append(f"weapon_mesh_unverified:{sources}")
    else:
        mesh_verified = True  # N/A for bare_fist

    return {
        "clip_key": clip.clip_key,
        "weapon_id": str(clip.weapon["weapon_id"]),
        "expect_mesh": expect_mesh,
        "passed": g1_ok and g2_ok and g3_ok,
        "gate1_pass": g1_ok,
        "gate2_pass": g2_ok,
        "gate3_pass": g3_ok,
        "bytes": int(probe.get("bytes", 0)),
        "duration_sec": round(float(probe.get("duration", 0.0)), 3),
        "peak_pcm": round(peak_pcm, 4),
        "magenta_ratio": round(magenta_ratio, 6),
        "keyframes": keyframe_samples,
        "weapon_mesh_ok": mesh_verified,
        "reasons": reasons,
    }


def run_quality_gates(
    clips: list[ClipSpec],
    spec: dict[str, Any],
    move_matrix_index: dict[str, dict[str, Any]],
    workers: int,
) -> tuple[bool, list[dict[str, Any]], dict[str, Any]]:
    t0 = time.perf_counter()
    with concurrent.futures.ThreadPoolExecutor(max_workers=min(workers, max(1, len(clips)))) as pool:
        results = list(pool.map(lambda c: verify_single_clip(c, spec, move_matrix_index), clips))
    elapsed = time.perf_counter() - t0

    total = len(results)
    g1_pass = sum(1 for r in results if r["gate1_pass"])
    g2_pass = sum(1 for r in results if r["gate2_pass"])
    g3_pass = sum(1 for r in results if r["gate3_pass"])
    all_pass = sum(1 for r in results if r["passed"])
    fails = [r for r in results if not r["passed"]]

    min_peak = min((r["peak_pcm"] for r in results), default=0.0)
    max_kb = max((r["bytes"] / 1024.0 for r in results), default=0.0)
    max_mag = max((r["magenta_ratio"] for r in results), default=0.0)

    by_weapon: dict[str, list[dict[str, Any]]] = {}
    for r in results:
        by_weapon.setdefault(r["weapon_id"], []).append(r)

    sword_rows = by_weapon.get("blade_sword", [])
    sword_pass = sum(1 for r in sword_rows if r["gate3_pass"])
    gloves_rows = by_weapon.get("boxing_gloves", [])
    gloves_pass = sum(1 for r in gloves_rows if r["gate3_pass"])

    print(f"\n=== 0-TOKEN 3-PART QUALITY GATE ({total} clips, {elapsed:.2f}s) ===")
    print(
        f"  [Gate 1 Stream/Audio]   {g1_pass}/{total} {'PASS' if g1_pass == total else 'FAIL'} "
        f"(h264+aac 48kHz/2ch, min_peak={min_peak:.3f}>=0.15, max_size={max_kb:.1f}KB<3072KB)"
    )
    print(
        f"  [Gate 2 Neon Magenta]   {g2_pass}/{total} {'PASS' if g2_pass == total else 'FAIL'} "
        f"(max_ratio={max_mag:.5f}<=0.00400, fails={total - g2_pass})"
    )
    mesh_detail_parts = []
    if sword_rows:
        mesh_detail_parts.append(f"blade_sword={sword_pass}/{len(sword_rows)}")
    if gloves_rows:
        mesh_detail_parts.append(f"boxing_gloves={gloves_pass}/{len(gloves_rows)}")
    mesh_detail = ", ".join(mesh_detail_parts) if mesh_detail_parts else "bare_only"
    print(
        f"  [Gate 3 Weapon Mesh]    {g3_pass}/{total} {'PASS' if g3_pass == total else 'FAIL'} ({mesh_detail})"
    )

    if fails:
        for r in fails:
            print(f"  [FAIL] {r['clip_key']}: {', '.join(r['reasons'])}", file=sys.stderr)
    else:
        print(f"  [OVERALL] {all_pass}/{total} ALL_3_QUALITY_GATES_PASS")

    summary = {
        "passed": len(fails) == 0,
        "checked_count": total,
        "passed_count": all_pass,
        "gate1_stream_audio_pass": g1_pass,
        "gate2_magenta_pass": g2_pass,
        "gate2_magenta_fails": total - g2_pass,
        "gate2_max_ratio": round(max_mag, 6),
        "gate3_weapon_mesh_pass": g3_pass,
        "sword_verified": f"{sword_pass}/{len(sword_rows)}" if sword_rows else "N/A",
        "gloves_verified": f"{gloves_pass}/{len(gloves_rows)}" if gloves_rows else "N/A",
        "min_peak_pcm": round(min_peak, 4),
        "max_file_kb": round(max_kb, 1),
        "elapsed_sec": round(elapsed, 2),
    }
    return len(fails) == 0, results, summary


def load_hash_cache(cache_path: Path) -> dict[str, Any]:
    if not cache_path.is_file():
        return {"schema_version": 1, "clips": {}}
    try:
        data = json.loads(cache_path.read_text(encoding="utf-8"))
        if isinstance(data, dict) and isinstance(data.get("clips"), dict):
            return data
    except (OSError, json.JSONDecodeError):
        pass
    return {"schema_version": 1, "clips": {}}


def save_hash_cache(cache_path: Path, cache_data: dict[str, Any]) -> None:
    cache_path.parent.mkdir(parents=True, exist_ok=True)
    cache_data["schema_version"] = 1
    cache_data["updated_at_kst"] = now_kst_iso()
    tmp = cache_path.with_suffix(".tmp.json")
    tmp.write_text(json.dumps(cache_data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    os.replace(tmp, cache_path)


def build_changed_clip_card(
    clip: ClipSpec,
    move_matrix_index: dict[str, dict[str, Any]],
    change_kind: str,
) -> dict[str, Any]:
    mm = move_matrix_index.get(clip.matrix_id, {})
    raw_meta: dict[str, Any] = {}
    if clip.raw_meta_path.is_file():
        try:
            raw_meta = json.loads(clip.raw_meta_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            raw_meta = {}

    move_title = str(mm.get("title_ko") or raw_meta.get("title_ko") or clip.cmd["label_ko"]).strip()
    body_ko = str(clip.body["label_ko"])
    wep_ko = str(clip.weapon["label_ko"])
    cmd_tag = str(clip.cmd.get("badge_tag", clip.cmd["cmd_id"].upper()))
    wep_slug_u = str(clip.weapon["slug"]).upper()
    kind_ko = "48kHz CC0 타격음 재믹싱" if change_kind == "audio_only" else "실GPU 증분 재촬영·검수 완료"

    return {
        "clip_id": clip.clip_key,
        "mp4_rel_path": clip.mp4_rel_path,
        "badge": f"{wep_slug_u} · {cmd_tag}",
        "title": f"{body_ko} {wep_ko} — {clip.cmd['label_ko']}",
        "summary_ko": f"{move_title} ({kind_ko})",
        "source": "changed",
    }


def write_latest_changed_clips_json(
    spec: dict[str, Any],
    mode: str,
    changed_clips: list[tuple[ClipSpec, str]],
    verified_count: int,
    gate_summary: dict[str, Any],
    move_matrix_index: dict[str, dict[str, Any]],
) -> Path:
    ranked_changed = sorted(
        changed_clips,
        key=lambda item: (
            int(item[0].cmd.get("priority", 0)),
            WEAPON_PRIORITY.get(str(item[0].weapon["slug"]), 0),
            BODY_PRIORITY.get(str(item[0].body["slug"]), 0),
        ),
        reverse=True,
    )

    top3: list[dict[str, Any]] = []
    seen_ids: set[str] = set()
    for clip, kind in ranked_changed:
        if len(top3) >= 3:
            break
        if clip.clip_key in seen_ids or not clip.out_mp4.is_file():
            continue
        top3.append(build_changed_clip_card(clip, move_matrix_index, kind))
        seen_ids.add(clip.clip_key)

    for fb in spec.get("flagship_fallbacks", []):
        if len(top3) >= 3:
            break
        cid = str(fb["clip_id"])
        rel = str(fb["mp4_rel_path"]).replace("\\", "/")
        if cid in seen_ids:
            continue
        if not resolve_repo_path(rel).is_file():
            continue
        top3.append(
            {
                "clip_id": cid,
                "mp4_rel_path": rel,
                "badge": str(fb["badge"]),
                "title": str(fb["title"]),
                "summary_ko": str(fb["summary_ko"]),
                "source": "flagship_fallback",
            }
        )
        seen_ids.add(cid)

    payload = {
        "schema_version": 1,
        "generated_at_kst": now_kst_iso(),
        "mode": mode,
        "changed_count": len(changed_clips),
        "verified_count": verified_count,
        "changed_clip_ids": [c.clip_key for c, _ in changed_clips],
        "quality_gate": gate_summary,
        "top3": top3,
    }
    out_path = resolve_repo_path(str(spec["latest_changed_json"]))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return out_path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="HeroCraft 0-Token Deterministic Incremental Capture & Quality Gate Studio"
    )
    mode_grp = parser.add_mutually_exclusive_group()
    mode_grp.add_argument(
        "--seed-cache",
        action="store_true",
        help="Seed SHA-256 hash cache from verified clips on disk (0s Godot) and run all 3 gates",
    )
    mode_grp.add_argument(
        "--changed",
        action="store_true",
        help="Re-shoot/remix only clips whose SHA-256 input or output hashes changed",
    )
    mode_grp.add_argument(
        "--audio-only",
        action="store_true",
        help="Skip Godot (0s) and parallel-remix audio with ffmpeg -c:v copy from raw events + .ogg",
    )
    mode_grp.add_argument(
        "--all",
        action="store_true",
        help="Full clean 72-clip Godot capture + encode + site/data/move_matrix.json refresh",
    )
    mode_grp.add_argument(
        "--verify-only",
        action="store_true",
        help="Run the 3-part quality gate only (no capture, no remix)",
    )
    parser.add_argument("--body", action="append", help="Filter body slug/id (comma-separated: agile,balanced,heavy)")
    parser.add_argument("--weapon", action="append", help="Filter weapon slug/id (comma-separated: bare,gloves,sword)")
    parser.add_argument(
        "--cmd",
        action="append",
        help="Filter command slug/alias (comma-separated: ccc,xx_ccx,air_route,dash_atk,dash_cx,zc,zx,zxc,xc_guard,xc)",
    )
    parser.add_argument("--clip", action="append", help="Filter exact clip key(s) (comma-separated)")
    parser.add_argument("--workers", type=int, default=8, help="Parallel worker threads (default: 8)")
    parser.add_argument("--spec", type=Path, default=DEFAULT_SPEC_PATH, help="Declarative spec JSON path")
    return parser.parse_args()


def main() -> int:
    configure_utf8_console()
    t_total = time.perf_counter()
    args = parse_args()

    spec = load_spec(args.spec)
    catalog = build_clip_catalog(spec)
    selected, is_filtered = resolve_selected_clips(
        spec, catalog, args.body, args.weapon, args.cmd, args.clip
    )

    if args.seed_cache:
        mode = "seed-cache"
    elif args.verify_only:
        mode = "verify-only"
    elif args.audio_only:
        mode = "audio-only"
    elif args.all:
        mode = "all"
    elif args.changed:
        mode = "changed"
    elif is_filtered:
        mode = "pinpoint"
    else:
        mode = "changed"

    if mode == "all" and is_filtered:
        print("[WARN] --all ignores subset filters and runs full 72-clip clean capture.")
        selected = list(catalog)
        is_filtered = False

    workers = max(1, int(args.workers))
    cache_path = Path(spec["hash_cache_file"])
    cache_data = load_hash_cache(cache_path)
    hasher = DependencyHasher(spec, REPO_ROOT)
    _, move_matrix_index = load_move_matrix_index(spec)

    print(
        f"=== HeroCraft Shoot Studio (mode={mode}, selected={len(selected)}/{len(catalog)}, workers={workers}) ==="
    )

    godot_elapsed = 0.0
    changed_records: list[tuple[ClipSpec, str]] = []
    clips_to_cache_update: list[ClipSpec] = []

    if mode == "seed-cache":
        print(f"[SEED] Computing SHA-256 dependency fingerprints for {len(selected)} clips (Godot skipped: 0.00s)...")
        t_h = time.perf_counter()
        computed_hashes = {c.clip_key: hasher.clip_hashes(c) for c in selected}
        print(f"[SEED] Hashed dependencies in {time.perf_counter() - t_h:.2f}s")
        clips_to_cache_update = list(selected)

    elif mode == "verify-only":
        print(f"[VERIFY] Running 3-part quality gate on {len(selected)} clips (Godot skipped: 0.00s)...")
        computed_hashes = {}

    elif mode == "audio-only":
        print(f"[AUDIO-ONLY] Skipping Godot 3D rendering (0.00s); remixing {len(selected)} clip(s) with -c:v copy...")
        t_mix = time.perf_counter()
        mixer = AudioMixer(spec.get("sfx_mapping", {}))
        decoded_cnt = mixer.preload_for_clips(selected, workers)
        with concurrent.futures.ThreadPoolExecutor(max_workers=min(workers, max(1, len(selected)))) as pool:
            futs = [pool.submit(remix_single_clip_audio_only, c, mixer, spec, move_matrix_index) for c in selected]
            for c, fut in zip(selected, futs):
                res = fut.result()
                hasher.invalidate_file(c.out_mp4)
                changed_records.append((c, "audio_only"))
                print(
                    f"  [REMIX] {res['clip_key']:<26} {res['bytes']/1024:6.1f}KB "
                    f"peak={res['peak_pcm']:.3f} ({res['method']})"
                )
        print(
            f"[AUDIO-ONLY] Remixed {len(selected)} clip(s) (decoded {decoded_cnt} .ogg files) "
            f"in {time.perf_counter() - t_mix:.2f}s"
        )
        computed_hashes = {c.clip_key: hasher.clip_hashes(c) for c in selected}
        clips_to_cache_update = list(selected)

    elif mode in ("all", "pinpoint"):
        is_full_all = mode == "all"
        if is_full_all:
            out_dir = REPO_ROOT / str(spec["output_clips_dir"])
            out_dir.mkdir(parents=True, exist_ok=True)
            valid_names = {f"{c.clip_key}.mp4" for c in catalog}
            removed = 0
            for old_mp4 in out_dir.glob("*.mp4"):
                if old_mp4.name not in valid_names:
                    old_mp4.unlink()
                    removed += 1
            if removed:
                print(f"[CLEAN] Removed {removed} stale non-spec matrix MP4(s).")

        godot_elapsed = run_godot_subset_capture(spec, selected, is_full_all=is_full_all)
        t_enc = time.perf_counter()
        mixer = AudioMixer(spec.get("sfx_mapping", {}))
        mixer.preload_for_clips(selected, workers)
        enc_results: list[dict[str, Any]] = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=min(workers, 6, max(1, len(selected)))) as pool:
            futs = [pool.submit(encode_single_clip_from_raw, c, mixer, spec) for c in selected]
            for c, fut in zip(selected, futs):
                res = fut.result()
                enc_results.append(res)
                hasher.invalidate_file(c.out_mp4)
                changed_records.append((c, "visual_recapture"))
                print(f"  [ENCODE] {res['clip_key']:<26} {res['bytes']/1024:6.1f}KB peak={res['peak_pcm']:.3f}")
        print(f"[ENCODE] Encoded {len(enc_results)} clip(s) in {time.perf_counter() - t_enc:.2f}s")
        move_matrix_index = merge_move_matrix_json(spec, enc_results, full_rebuild=is_full_all)
        computed_hashes = {c.clip_key: hasher.clip_hashes(c) for c in selected}
        clips_to_cache_update = list(selected)

    elif mode == "changed":
        t_h = time.perf_counter()
        cached_clips: dict[str, Any] = cache_data.get("clips", {})
        visual_dirty: list[ClipSpec] = []
        audio_dirty: list[ClipSpec] = []
        unchanged: list[ClipSpec] = []
        computed_hashes = {}

        for clip in selected:
            cur = hasher.clip_hashes(clip)
            computed_hashes[clip.clip_key] = cur
            prev = cached_clips.get(clip.clip_key)
            if not prev or not clip.out_mp4.is_file():
                visual_dirty.append(clip)
            elif cur["visual_sha256"] != prev.get("visual_sha256"):
                visual_dirty.append(clip)
            elif cur["audio_sha256"] != prev.get("audio_sha256"):
                audio_dirty.append(clip)
            elif cur["output_sha256"] != prev.get("output_sha256"):
                visual_dirty.append(clip)
            else:
                unchanged.append(clip)

        print(
            f"[DIFF] Checked {len(selected)} clips in {time.perf_counter() - t_h:.2f}s -> "
            f"unchanged={len(unchanged)}, audio_dirty={len(audio_dirty)}, visual_dirty={len(visual_dirty)}"
        )

        if not visual_dirty and not audio_dirty:
            print("[DIFF] Warm cache hit! 0 clips re-shot (Godot skipped: 0.00s).")
        else:
            mixer = AudioMixer(spec.get("sfx_mapping", {}))
            if visual_dirty:
                godot_elapsed = run_godot_subset_capture(
                    spec, visual_dirty, is_full_all=(len(visual_dirty) == len(catalog))
                )
                mixer.preload_for_clips(visual_dirty, workers)
                enc_results = []
                with concurrent.futures.ThreadPoolExecutor(
                    max_workers=min(workers, 6, max(1, len(visual_dirty)))
                ) as pool:
                    futs = [pool.submit(encode_single_clip_from_raw, c, mixer, spec) for c in visual_dirty]
                    for c, fut in zip(visual_dirty, futs):
                        res = fut.result()
                        enc_results.append(res)
                        hasher.invalidate_file(c.out_mp4)
                        changed_records.append((c, "visual_recapture"))
                        print(f"  [ENCODE] {res['clip_key']:<26} {res['bytes']/1024:6.1f}KB peak={res['peak_pcm']:.3f}")
                move_matrix_index = merge_move_matrix_json(spec, enc_results, full_rebuild=False)

            if audio_dirty:
                t_a = time.perf_counter()
                mixer.preload_for_clips(audio_dirty, workers)
                with concurrent.futures.ThreadPoolExecutor(
                    max_workers=min(workers, max(1, len(audio_dirty)))
                ) as pool:
                    futs = [
                        pool.submit(remix_single_clip_audio_only, c, mixer, spec, move_matrix_index)
                        for c in audio_dirty
                    ]
                    for c, fut in zip(audio_dirty, futs):
                        res = fut.result()
                        hasher.invalidate_file(c.out_mp4)
                        changed_records.append((c, "audio_only"))
                        print(
                            f"  [REMIX] {res['clip_key']:<26} {res['bytes']/1024:6.1f}KB "
                            f"peak={res['peak_pcm']:.3f} ({res['method']})"
                        )
                print(f"[DIFF] Audio-only remixed {len(audio_dirty)} clip(s) in {time.perf_counter() - t_a:.2f}s")

            for c, _ in changed_records:
                computed_hashes[c.clip_key] = hasher.clip_hashes(c)
            clips_to_cache_update = [c for c, _ in changed_records]

    # Run 0-token 3-part quality gate on ALL selected clips
    gates_ok, gate_rows, gate_summary = run_quality_gates(selected, spec, move_matrix_index, workers)
    if not gates_ok:
        print(
            f"[ABORT] Quality gate failed ({gate_summary['passed_count']}/{gate_summary['checked_count']}). "
            "Hash cache NOT updated.",
            file=sys.stderr,
        )
        return 1

    # Persist warm hash cache only after ALL 3 quality gates PASS
    if clips_to_cache_update:
        gate_by_key = {r["clip_key"]: r for r in gate_rows}
        cache_clips = cache_data.setdefault("clips", {})
        ts_now = now_kst_iso()
        for clip in clips_to_cache_update:
            hdict = computed_hashes.get(clip.clip_key) or hasher.clip_hashes(clip)
            gr = gate_by_key.get(clip.clip_key, {})
            cache_clips[clip.clip_key] = {
                "visual_sha256": hdict["visual_sha256"],
                "audio_sha256": hdict["audio_sha256"],
                "output_sha256": hdict["output_sha256"],
                "verified_at_kst": ts_now,
                "bytes": gr.get("bytes", 0),
                "peak_pcm": gr.get("peak_pcm", 0.0),
                "magenta_ratio": gr.get("magenta_ratio", 0.0),
                "weapon_mesh_ok": gr.get("weapon_mesh_ok", True),
            }
        cache_data["spec_path"] = str(args.spec)
        save_hash_cache(cache_path, cache_data)
        print(f"[CACHE] Saved {len(clips_to_cache_update)} verified fingerprint(s) -> {cache_path}")

    latest_path = write_latest_changed_clips_json(
        spec=spec,
        mode=mode,
        changed_clips=changed_records,
        verified_count=gate_summary["passed_count"],
        gate_summary=gate_summary,
        move_matrix_index=move_matrix_index,
    )
    total_elapsed = time.perf_counter() - t_total
    print(f"[BRIDGE] Wrote TOP 3 PatchNote auto-bridge -> {latest_path}")
    print(
        f"[DONE] mode={mode} changed={len(changed_records)} verified={gate_summary['passed_count']}/{len(selected)} "
        f"godot={godot_elapsed:.2f}s total={total_elapsed:.2f}s"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
