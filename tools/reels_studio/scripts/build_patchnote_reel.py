#!/usr/bin/env python3
"""Automated 3-Split PatchNote Reel builder (Remotion 4 + edge-tts + 3-track FFmpeg mix).

Co-Founders Regular Delivery Reel factory (07:30 / 19:30 KST) — strictly separated from
external BioForge Media promo reels (`CombatXRayReelV2`). NEVER auto-uploads to SNS.

Pacing & Voice Policy (2026-12-07 Co-Founders Rule):
- Default voice: `ko-KR-HyunsuMultilingualNeural` (calm, natural Korean + English tech terms)
- Rate policy  : default `+1%`, strictly clamped to `+0%..+3%` (zero sped-up narration / zero `atempo`)
- Duration     : dynamic 45.0s..90.0s (`1350..2700` frames @ 30fps) driven by measured TTS + breathing gaps
- Breathing gap: `0.52s` real `anullsrc` silence between segments (`0.45..0.60s` rule)
- Keyframes    : 6 dynamic audit PNGs (`01_title`..`06_cta_end`)
"""

from __future__ import annotations

import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple


REPO_ROOT = Path(r"C:\dev\emped")
REELS_WORKSPACE = Path(r"C:\dev\bioforge_reels")
TOOLS_SRC_DIR = REPO_ROOT / "tools" / "reels_studio" / "src"
DEFAULT_PROPS_PATH = TOOLS_SRC_DIR / "patchnote_props.json"
DEFAULT_OUT_PATH = REPO_ROOT / "site" / "assets" / "reels" / "patchnote_2026-12-07_v124.mp4"
DEFAULT_AUDIT_DIR = Path(r"C:\dev\emped_videos\patchnote_reel_audit")
DEFAULT_SHOWCASE_JSON = REPO_ROOT / "site" / "data" / "reels_showcase.json"
DEFAULT_LATEST_CHANGED_JSON = REPO_ROOT / "site" / "data" / "latest_changed_clips.json"

DEFAULT_PATCH_CLIPS = (
    REPO_ROOT / "site" / "assets" / "clips" / "v4_hero_gameplay_3s.mp4",
    REPO_ROOT / "site" / "assets" / "clips" / "studio_after_3s.mp4",
    REPO_ROOT / "site" / "assets" / "clips" / "v4_full_combat_10s.mp4",
)

FPS = 30
MIN_TOTAL_FRAMES = 1350  # 45.0s @ 30fps
MAX_TOTAL_FRAMES = 2700  # 90.0s @ 30fps
MIN_TOTAL_SEC = MIN_TOTAL_FRAMES / FPS
MAX_TOTAL_SEC = MAX_TOTAL_FRAMES / FPS

DEFAULT_VOICE = "ko-KR-HyunsuMultilingualNeural"
VOICE = DEFAULT_VOICE
DEFAULT_VOICE_RATE = "+1%"
VOICE_RATE = DEFAULT_VOICE_RATE
MIN_RATE_PERCENT = 0
MAX_RATE_PERCENT = 3

BREATHING_GAP_SEC = 0.52  # Real anullsrc silence gap between segments (0.45~0.60s)
MIN_BREATHING_GAP_SEC = 0.45
MAX_BREATHING_GAP_SEC = 0.60
SEGMENT_LEAD_IN_SEC = 0.06  # Subtle 2-frame breath right after transition SFX

SEGMENT_KEYS = ("title", "patch1", "patch2", "patch3", "split")
SCRIPT_ID_TO_SEGMENT_KEY = {
    "title": "title",
    "patch1": "patch1",
    "patch2": "patch2",
    "patch3": "patch3",
    "split3": "split",
    "split": "split",
}

MIN_SEGMENT_SEC = {
    "title": 4.0,   # ~3.5s intro + 0.50s breathing pause
    "patch1": 12.0, # padded to >= 12.0s so combat/Before-After footage plays unhurriedly
    "patch2": 12.0,
    "patch3": 12.0,
    "split": 8.0,   # ~8-10s 3-split stack + closing narration + 0.50s breathing end
}
SEGMENT_BREATHING_SEC = {
    "title": 0.50,
    "patch1": 0.55,
    "patch2": 0.55,
    "patch3": 0.55,
    "split": 0.50,
}
SEGMENT_FLOOR_FRAMES = {
    "title": 90,
    "patch1": 300,
    "patch2": 300,
    "patch3": 300,
    "split": 180,
}

DEFAULT_SEGMENT_FRAMES = {
    "title": 120,   # 4.0s
    "patch1": 480,  # 16.0s
    "patch2": 480,  # 16.0s
    "patch3": 480,  # 16.0s
    "split": 300,   # 10.0s
    "total": 1860,  # 62.0s (within 45.0s..90.0s)
}

KEYFRAME_FILENAMES = (
    "01_title.png",
    "02_patch1.png",
    "03_patch2.png",
    "04_patch3.png",
    "05_3split_stack.png",
    "06_cta_end.png",
)

DEFAULT_NARRATION_SCRIPTS = [
    {
        "id": "title",
        "start_sec": 0.0,
        "end_sec": 6.5,
        "text": "12월 7일 바이오포지 데일리 패치노트, 오늘의 핵심 업데이트 세 가지를 차분히 살펴보겠습니다.",
        "highlights": ["바이오포지", "핵심", "업데이트", "세"],
    },
    {
        "id": "patch1",
        "start_sec": 6.5,
        "end_sec": 24.5,
        "text": (
            "첫 번째는 RFC 006 번트 피시 3밴드 셀 이펙트와 3겹 실녹음 타격음 비교 검증입니다. "
            "비네온 3밴드 셀과 BC7 압축으로 추가 메모리를 2.2메가바이트로 억제하고, "
            "실제 아바타 v3 전투에 Before After 60프레임 촬영을 마쳤습니다."
        ),
        "highlights": ["RFC", "006", "3밴드", "3겹", "타격음", "BC7", "Before", "After"],
    },
    {
        "id": "patch2",
        "start_sec": 24.5,
        "end_sec": 42.5,
        "text": (
            "두 번째는 옵시디언 3D 각성 파일럿과 3드라이버 실GPU 호환 검증입니다. "
            "과도한 형광 에미션을 1.35 이하 비네온 3밴드 셀로 정화해, "
            "불칸과 다이렉트X 12, 오픈GL 3 세 드라이버 모두 마젠타 오류 0건을 확인했습니다."
        ),
        "highlights": ["옵시디언", "3D", "각성", "3드라이버", "비네온", "마젠타", "0건을"],
    },
    {
        "id": "patch3",
        "start_sec": 42.5,
        "end_sec": 61.5,
        "text": (
            "세 번째는 스튜디오 웹 정기 납품 캘린더 전면 부활과 에셋 구매 결재 보드 신설입니다. "
            "아침과 저녁 납품 슬롯을 펼친 그리드로 복구하고, "
            "13종 무료·유료 에셋의 비교 영상과 상업 라이선스를 바로 결재할 수 있게 연결했습니다."
        ),
        "highlights": ["정기", "납품", "캘린더", "에셋", "구매", "결재", "라이선스를"],
    },
    {
        "id": "split3",
        "start_sec": 61.5,
        "end_sec": 72.5,
        "text": (
            "상중하 3분할 화면으로 오늘의 세 가지 패치를 한눈에 비교해 보세요. "
            "모든 클립과 구매 후보는 스튜디오 시사실에서 바로 채택하실 수 있습니다."
        ),
        "highlights": ["3분할", "한눈에", "비교해", "시사실에서", "채택하실"],
    },
]


def configure_utf8_console() -> None:
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def validate_and_clamp_rate(rate_str: str) -> str:
    """Strictly validate and clamp edge-tts rate into +0%..+3% (natural pace only)."""
    cleaned = str(rate_str).strip()
    m = re.match(r"^([+-]?)(\d+)%$", cleaned)
    if not m:
        raise ValueError(
            f"Invalid TTS rate '{rate_str}'. Expected percentage within +{MIN_RATE_PERCENT}%..+{MAX_RATE_PERCENT}%."
        )
    sign_str, digits = m.groups()
    val = int(digits)
    if sign_str == "-":
        val = -val
    if val < MIN_RATE_PERCENT or val > MAX_RATE_PERCENT:
        clamped = max(MIN_RATE_PERCENT, min(MAX_RATE_PERCENT, val))
        print(
            f"[WARN] TTS rate '{cleaned}' exceeds natural-pace policy (+{MIN_RATE_PERCENT}%..+{MAX_RATE_PERCENT}%); "
            f"clamping to '+{clamped}%'.",
            file=sys.stderr,
        )
        val = clamped
    return f"+{val}%"


def validate_breathing_gap(gap_sec: float) -> float:
    """Validate and clamp inter-segment breathing pause strictly into 0.45..0.60s."""
    val = float(gap_sec)
    if val < MIN_BREATHING_GAP_SEC or val > MAX_BREATHING_GAP_SEC:
        clamped = max(MIN_BREATHING_GAP_SEC, min(MAX_BREATHING_GAP_SEC, val))
        print(
            f"[WARN] Breathing gap {val:.2f}s outside {MIN_BREATHING_GAP_SEC:.2f}..{MAX_BREATHING_GAP_SEC:.2f}s; "
            f"clamping to {clamped:.2f}s.",
            file=sys.stderr,
        )
        return round(clamped, 3)
    return round(val, 3)


def which_tool(name: str) -> Optional[str]:
    found = shutil.which(name)
    if found:
        return found
    if os.name == "nt":
        for ext in (".cmd", ".exe", ".bat"):
            cand = shutil.which(name + ext)
            if cand:
                return cand
    return None


def ffprobe_info(path: Path) -> Dict[str, Any]:
    ffprobe_bin = which_tool("ffprobe") or "ffprobe"
    out = subprocess.check_output(
        [
            ffprobe_bin,
            "-v",
            "error",
            "-show_streams",
            "-show_format",
            "-of",
            "json",
            str(path),
        ],
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    return json.loads(out)


def ffprobe_duration(path: Path) -> float:
    info = ffprobe_info(path)
    dur_raw = info.get("format", {}).get("duration")
    if dur_raw is not None:
        return float(dur_raw)
    for st in info.get("streams", []):
        if st.get("duration") is not None:
            return float(st["duration"])
    return 3.0


def find_existing_path(candidates: List[Path]) -> Optional[Path]:
    for cand in candidates:
        if cand.is_file():
            return cand
    return None


def resolve_audio_sources() -> Tuple[Path, List[Path]]:
    bgm = find_existing_path(
        [
            REPO_ROOT / "assets" / "audio" / "bgm" / "bgm_sky_colosseum.ogg",
            REPO_ROOT / "assets" / "audio" / "bgm" / "bgm_crimson_horizon.ogg",
            REELS_WORKSPACE / "public" / "media" / "bgm.mp3",
            REELS_WORKSPACE / "public" / "media" / "bgm.ogg",
        ]
    )
    if bgm is None:
        raise FileNotFoundError("No CC0 arena BGM file found in assets/audio/bgm or bioforge_reels/public/media.")

    sfx_cues: List[Path] = []
    cue_candidates = [
        [
            REPO_ROOT / "assets" / "audio" / "sfx" / "combat_cc0" / "mat_blade_whoosh_01.ogg",
            REELS_WORKSPACE / "public" / "media" / "sfx_blade.mp3",
        ],
        [
            REPO_ROOT / "assets" / "audio" / "sfx" / "combat_cc0" / "mat_ink_whoosh_01.ogg",
            REPO_ROOT / "assets" / "audio" / "sfx" / "combat_cc0" / "mat_fist_whoosh_01.ogg",
            REELS_WORKSPACE / "public" / "media" / "sfx_fist.mp3",
        ],
        [
            REPO_ROOT / "assets" / "audio" / "sfx" / "combat_cc0" / "mat_blade_whoosh_02.ogg",
            REELS_WORKSPACE / "public" / "media" / "sfx_blade.mp3",
        ],
        [
            REPO_ROOT / "assets" / "audio" / "sfx" / "combat_cc0" / "mat_special_burst_01.ogg",
            REELS_WORKSPACE / "public" / "media" / "sfx_special.mp3",
        ],
    ]
    for group in cue_candidates:
        found = find_existing_path(group)
        if found is None:
            raise FileNotFoundError(f"No CC0 transition SFX found in: {group}")
        sfx_cues.append(found)
    return bgm, sfx_cues


def compute_segment_starts(segment_frames: Dict[str, int]) -> Dict[str, int]:
    cursor = 0
    starts: Dict[str, int] = {}
    for key in SEGMENT_KEYS:
        starts[key] = cursor
        cursor += int(segment_frames[key])
    return starts


def compute_transition_cues_sec(segment_starts: Dict[str, int]) -> Tuple[float, float, float, float]:
    return (
        round(segment_starts["patch1"] / FPS, 3),
        round(segment_starts["patch2"] / FPS, 3),
        round(segment_starts["patch3"] / FPS, 3),
        round(segment_starts["split"] / FPS, 3),
    )


def compute_keyframe_plan(
    segment_starts: Dict[str, int], segment_frames: Dict[str, int]
) -> List[Tuple[str, float]]:
    """Compute exact dynamic timestamps for the 6 mandatory audit keyframes."""
    total_frames = int(segment_frames["total"])
    cta_end_frame = max(
        segment_starts["split"] + 30,
        total_frames - max(12, int(round(0.45 * FPS))),
    )
    return [
        ("01_title.png", round((segment_starts["title"] + 0.45 * segment_frames["title"]) / FPS, 2)),
        ("02_patch1.png", round((segment_starts["patch1"] + 0.45 * segment_frames["patch1"]) / FPS, 2)),
        ("03_patch2.png", round((segment_starts["patch2"] + 0.45 * segment_frames["patch2"]) / FPS, 2)),
        ("04_patch3.png", round((segment_starts["patch3"] + 0.45 * segment_frames["patch3"]) / FPS, 2)),
        ("05_3split_stack.png", round((segment_starts["split"] + 0.35 * segment_frames["split"]) / FPS, 2)),
        ("06_cta_end.png", round(cta_end_frame / FPS, 2)),
    ]


def compute_dynamic_segment_frames(
    speech_durations: Dict[str, float], gap_sec: float
) -> Tuple[Dict[str, int], Dict[str, int]]:
    """Compute exact 30fps segment frames from measured speech + breathing pauses, clamped to 45..90s."""
    frames: Dict[str, int] = {}
    for key in SEGMENT_KEYS:
        speech_sec = max(0.5, float(speech_durations.get(key, MIN_SEGMENT_SEC[key] - gap_sec)))
        breath_sec = max(gap_sec, SEGMENT_BREATHING_SEC[key])
        needed_sec = max(MIN_SEGMENT_SEC[key], SEGMENT_LEAD_IN_SEC + speech_sec + breath_sec)
        frames[key] = max(SEGMENT_FLOOR_FRAMES[key], int(math.ceil(needed_sec * FPS)))

    total = sum(frames[k] for k in SEGMENT_KEYS)
    if total < MIN_TOTAL_FRAMES:
        deficit = MIN_TOTAL_FRAMES - total
        pad_keys = ("patch1", "patch2", "patch3", "split")
        per_slot = deficit // len(pad_keys)
        rem = deficit - per_slot * len(pad_keys)
        for key in pad_keys:
            frames[key] += per_slot
        frames["split"] += rem
    elif total > MAX_TOTAL_FRAMES:
        excess = total - MAX_TOTAL_FRAMES
        reduce_keys = ("patch1", "patch2", "patch3", "split", "title")
        slack_total = sum(max(0, frames[k] - SEGMENT_FLOOR_FRAMES[k]) for k in reduce_keys)
        if slack_total > 0:
            for key in reduce_keys:
                if excess <= 0:
                    break
                slack = max(0, frames[key] - SEGMENT_FLOOR_FRAMES[key])
                cut = min(slack, int(math.ceil((excess * slack) / slack_total)))
                frames[key] -= cut
                excess -= cut
            for key in reduce_keys:
                if excess <= 0:
                    break
                slack = max(0, frames[key] - SEGMENT_FLOOR_FRAMES[key])
                cut = min(slack, excess)
                frames[key] -= cut
                excess -= cut

    total = sum(frames[k] for k in SEGMENT_KEYS)
    frames["total"] = total
    starts = compute_segment_starts(frames)
    return frames, starts


def extract_segment_frames_from_props(props: Dict[str, Any]) -> Tuple[Dict[str, int], Dict[str, int]]:
    raw_seg = props.get("segment_frames")
    if isinstance(raw_seg, dict) and all(k in raw_seg for k in SEGMENT_KEYS):
        seg = {k: int(raw_seg[k]) for k in SEGMENT_KEYS}
        seg["total"] = sum(seg[k] for k in SEGMENT_KEYS)
    else:
        seg = dict(DEFAULT_SEGMENT_FRAMES)
    starts = compute_segment_starts(seg)
    return seg, starts


def validate_props_schema(props: Dict[str, Any]) -> List[str]:
    errors: List[str] = []
    for key in (
        "release_label",
        "title_main",
        "title_sub",
        "patches",
        "captions",
        "segment_frames",
        "total_frames",
    ):
        if key not in props:
            errors.append(f"Missing required key: {key}")

    if "voice_rate" in props:
        rate_str = str(props["voice_rate"]).strip()
        m = re.match(r"^([+-]?)(\d+)%$", rate_str)
        if not m:
            errors.append(f"Invalid `voice_rate`: {rate_str}")
        else:
            sign_str, digits = m.groups()
            rval = -int(digits) if sign_str == "-" else int(digits)
            if rval < MIN_RATE_PERCENT or rval > MAX_RATE_PERCENT:
                errors.append(
                    f"`voice_rate`={rate_str} violates +{MIN_RATE_PERCENT}%..+{MAX_RATE_PERCENT}% natural-pace rule"
                )

    seg_frames = props.get("segment_frames")
    total_frames = int(props.get("total_frames", 0) or 0)
    if not isinstance(seg_frames, dict):
        errors.append("`segment_frames` must be an object with title/patch1/patch2/patch3/split.")
    else:
        seg_sum = 0
        for key in SEGMENT_KEYS:
            val = seg_frames.get(key)
            if not isinstance(val, int) or val <= 0:
                errors.append(f"`segment_frames.{key}` must be a positive integer")
            else:
                seg_sum += val
        if seg_sum != total_frames:
            errors.append(f"`total_frames` ({total_frames}) != sum(segment_frames) ({seg_sum})")
        if total_frames < MIN_TOTAL_FRAMES or total_frames > MAX_TOTAL_FRAMES:
            errors.append(
                f"`total_frames` ({total_frames}f = {total_frames / FPS:.2f}s) outside "
                f"{MIN_TOTAL_FRAMES}..{MAX_TOTAL_FRAMES}f ({MIN_TOTAL_SEC:.1f}s..{MAX_TOTAL_SEC:.1f}s)"
            )

    total_sec = total_frames / FPS if total_frames > 0 else MAX_TOTAL_SEC

    patches = props.get("patches", [])
    if not isinstance(patches, list) or len(patches) != 3:
        errors.append("`patches` must be an array of exactly 3 objects.")
    else:
        for i, p in enumerate(patches):
            for req in ("num", "tag", "headline", "subline", "video_file", "clip_start_sec"):
                if req not in p:
                    errors.append(f"patches[{i}] missing `{req}`")

    captions = props.get("captions", [])
    if not isinstance(captions, list) or len(captions) == 0:
        errors.append("`captions` must be a non-empty array.")
    else:
        for i, c in enumerate(captions):
            for req in ("start_sec", "end_sec", "text", "highlight"):
                if req not in c:
                    errors.append(f"captions[{i}] missing `{req}`")
            s = float(c.get("start_sec", 0.0))
            e = float(c.get("end_sec", 0.0))
            if e <= s:
                errors.append(f"captions[{i}] invalid timing: start_sec={s} >= end_sec={e}")
            if e > total_sec + 0.1:
                errors.append(f"captions[{i}] exceeds {total_sec:.2f}s: end_sec={e}")
    return errors


def deterministic_captions_for_window(
    text: str,
    highlights: List[str],
    start_sec: float,
    end_sec: float,
) -> List[Dict[str, Any]]:
    span = max(0.5, end_sec - start_sec)
    tokens = str(text).split()
    weights = [max(1, len(tok.strip(".,?!·"))) for tok in tokens]
    total_w = max(1, sum(weights))
    cursor = start_sec
    items: List[Dict[str, Any]] = []
    for tok, w in zip(tokens, weights):
        dur = span * (w / total_w)
        clean = tok.strip(".,?! ")
        items.append(
            {
                "start_sec": round(cursor, 3),
                "end_sec": round(cursor + dur, 3),
                "text": tok,
                "highlight": any(h in tok or h in clean for h in highlights),
            }
        )
        cursor += dur
    return items


EDGE_TTS_WORKER_SCRIPT = r"""
import asyncio, json, sys
import edge_tts

async def main():
    payload = json.loads(sys.stdin.read())
    voice = payload["voice"]
    rate = payload["rate"]
    out_dir = payload["out_dir"]
    results = []
    for idx, seg in enumerate(payload["segments"]):
        mp3_path = f"{out_dir}/vo_{idx}.mp3"
        comm = edge_tts.Communicate(seg["text"], voice, rate=rate, boundary="WordBoundary")
        words = []
        sentences = []
        audio_bytes = bytearray()
        async for chunk in comm.stream():
            ctype = chunk.get("type")
            if ctype == "audio":
                audio_bytes.extend(chunk["data"])
            elif ctype == "WordBoundary":
                s = chunk["offset"] / 10000000.0
                d = chunk["duration"] / 10000000.0
                words.append({
                    "text": chunk["text"],
                    "start_rel": s,
                    "end_rel": s + max(0.05, d),
                })
            elif ctype == "SentenceBoundary":
                s = chunk["offset"] / 10000000.0
                d = chunk["duration"] / 10000000.0
                sentences.append({
                    "text": chunk["text"],
                    "start_rel": s,
                    "end_rel": s + max(0.10, d),
                })
        with open(mp3_path, "wb") as f:
            f.write(audio_bytes)
        results.append({
            "idx": idx,
            "id": seg.get("id", f"seg_{idx}"),
            "mp3_path": mp3_path,
            "words": words,
            "sentences": sentences,
        })
    print(json.dumps({"ok": True, "results": results}, ensure_ascii=False))

asyncio.run(main())
"""


def build_exact_segment_audio_with_anullsrc(
    ffmpeg_bin: str,
    raw_mp3: Path,
    slot_wav_out: Path,
    lead_in_sec: float,
    speech_cap_sec: float,
    raw_speech_sec: float,
    slot_dur_sec: float,
    work_dir: Path,
    idx: int,
) -> float:
    """Build exact-duration 48kHz stereo segment WAV using real anullsrc breathing silence (zero atempo)."""
    trimmed_speech_sec = min(raw_speech_sec, speech_cap_sec)
    speech_wav = work_dir / f"vo_speech_{idx}.wav"
    af_parts = ["aformat=sample_rates=48000:channel_layouts=stereo"]
    if raw_speech_sec > speech_cap_sec + 0.02:
        fade_start = max(0.0, speech_cap_sec - 0.15)
        af_parts.append(f"atrim=0:{speech_cap_sec:.4f}")
        af_parts.append(f"afade=t=out:st={fade_start:.4f}:d=0.15")
    af_parts.append("asetpts=PTS-STARTPTS")

    subprocess.run(
        [
            ffmpeg_bin,
            "-y",
            "-loglevel",
            "error",
            "-i",
            str(raw_mp3),
            "-af",
            ",".join(af_parts),
            "-ar",
            "48000",
            "-ac",
            "2",
            str(speech_wav),
        ],
        check=True,
    )

    tail_silence_sec = max(0.05, slot_dur_sec - lead_in_sec - trimmed_speech_sec)
    filter_complex = (
        f"[0:a]aformat=sample_rates=48000:channel_layouts=stereo,atrim=0:{lead_in_sec:.4f},asetpts=PTS-STARTPTS[lead];"
        f"[1:a]aformat=sample_rates=48000:channel_layouts=stereo,asetpts=PTS-STARTPTS[body];"
        f"[2:a]aformat=sample_rates=48000:channel_layouts=stereo,atrim=0:{tail_silence_sec:.4f},asetpts=PTS-STARTPTS[tail];"
        f"[lead][body][tail]concat=n=3:v=0:a=1,apad=whole_dur={slot_dur_sec:.4f},atrim=0:{slot_dur_sec:.4f},asetpts=PTS-STARTPTS[out]"
    )
    subprocess.run(
        [
            ffmpeg_bin,
            "-y",
            "-loglevel",
            "error",
            "-f",
            "lavfi",
            "-i",
            "anullsrc=r=48000:cl=stereo",
            "-i",
            str(speech_wav),
            "-f",
            "lavfi",
            "-i",
            "anullsrc=r=48000:cl=stereo",
            "-filter_complex",
            filter_complex,
            "-map",
            "[out]",
            "-ar",
            "48000",
            "-ac",
            "2",
            str(slot_wav_out),
        ],
        check=True,
    )
    return trimmed_speech_sec


def generate_voiceover_and_captions(
    scripts: List[Dict[str, Any]],
    work_dir: Path,
    voice: str = DEFAULT_VOICE,
    rate: str = DEFAULT_VOICE_RATE,
    gap_sec: float = BREATHING_GAP_SEC,
    fallback_segment_frames: Optional[Dict[str, int]] = None,
) -> Tuple[Path, List[Dict[str, Any]], str, Dict[str, int], Dict[str, int]]:
    """Synthesize per-segment natural-pace TTS, measure via ffprobe, insert real 0.52s anullsrc gaps, and compute dynamic segment_frames."""
    clamped_rate = validate_and_clamp_rate(rate)
    safe_gap_sec = validate_breathing_gap(gap_sec)
    ffmpeg_bin = which_tool("ffmpeg") or "ffmpeg"
    uvx_bin = which_tool("uvx")
    vo_out_wav = work_dir / "narration_dynamic.wav"

    ordered_scripts: List[Tuple[str, Dict[str, Any]]] = []
    for idx, seg in enumerate(scripts[:5]):
        seg_id = str(seg.get("id", SEGMENT_KEYS[idx]))
        seg_key = SCRIPT_ID_TO_SEGMENT_KEY.get(seg_id, SEGMENT_KEYS[idx])
        ordered_scripts.append((seg_key, seg))
    if len(ordered_scripts) != 5:
        raise ValueError(f"Expected 5 narration segments (title, patch1..3, split3), got {len(ordered_scripts)}")

    all_captions: List[Dict[str, Any]] = []
    slot_wavs: List[Path] = []
    segment_frames: Dict[str, int] = dict(fallback_segment_frames or DEFAULT_SEGMENT_FRAMES)
    segment_starts: Dict[str, int] = compute_segment_starts(segment_frames)
    mode_used = "fallback_deterministic"

    if uvx_bin:
        try:
            payload = {
                "voice": voice,
                "rate": clamped_rate,
                "out_dir": str(work_dir).replace("\\", "/"),
                "segments": [seg for _, seg in ordered_scripts],
            }
            proc = subprocess.run(
                [uvx_bin, "--from", "edge-tts", "python", "-c", EDGE_TTS_WORKER_SCRIPT],
                input=json.dumps(payload, ensure_ascii=False),
                text=True,
                encoding="utf-8",
                capture_output=True,
                timeout=180,
                check=True,
            )
            parsed = json.loads(proc.stdout.strip().splitlines()[-1])
            if not parsed.get("ok"):
                raise RuntimeError("edge-tts worker returned ok=false")

            # Step 1: Measure exact natural duration of each segment MP3 via ffprobe
            measured_speech_sec: Dict[str, float] = {}
            raw_mp3_paths: List[Path] = []
            for (seg_key, _), res in zip(ordered_scripts, parsed["results"]):
                raw_mp3 = Path(res["mp3_path"])
                if not raw_mp3.is_file() or raw_mp3.stat().st_size < 128:
                    raise RuntimeError(f"Empty TTS output: {raw_mp3}")
                dur_sec = ffprobe_duration(raw_mp3)
                measured_speech_sec[seg_key] = dur_sec
                raw_mp3_paths.append(raw_mp3)
                print(f"[TTS-PROBE] {seg_key:6s}: speech={dur_sec:.2f}s ({voice}, rate={clamped_rate})")

            # Step 2: Compute exact dynamic segment_frames clamped to 45..90s (1350..2700f)
            segment_frames, segment_starts = compute_dynamic_segment_frames(
                measured_speech_sec, safe_gap_sec
            )
            total_sec = segment_frames["total"] / FPS
            print(
                f"[TIMING] Computed dynamic timeline: {segment_frames['total']}f ({total_sec:.2f}s) | "
                f"title={segment_frames['title']}f, p1={segment_frames['patch1']}f, "
                f"p2={segment_frames['patch2']}f, p3={segment_frames['patch3']}f, "
                f"split={segment_frames['split']}f | gap={safe_gap_sec:.2f}s"
            )

            # Step 3: Build per-segment exact-slot WAVs with real anullsrc breathing gaps & offset captions
            for idx, ((seg_key, seg), res, raw_mp3) in enumerate(
                zip(ordered_scripts, parsed["results"], raw_mp3_paths)
            ):
                seg_start_sec = segment_starts[seg_key] / FPS
                slot_dur_sec = segment_frames[seg_key] / FPS
                seg_end_sec = seg_start_sec + slot_dur_sec
                breath_sec = max(safe_gap_sec, SEGMENT_BREATHING_SEC[seg_key])
                speech_cap_sec = max(0.5, slot_dur_sec - SEGMENT_LEAD_IN_SEC - breath_sec)
                raw_speech_sec = measured_speech_sec[seg_key]

                slot_wav = work_dir / f"vo_slot_{idx}_{seg_key}.wav"
                actual_speech_sec = build_exact_segment_audio_with_anullsrc(
                    ffmpeg_bin=ffmpeg_bin,
                    raw_mp3=raw_mp3,
                    slot_wav_out=slot_wav,
                    lead_in_sec=SEGMENT_LEAD_IN_SEC,
                    speech_cap_sec=speech_cap_sec,
                    raw_speech_sec=raw_speech_sec,
                    slot_dur_sec=slot_dur_sec,
                    work_dir=work_dir,
                    idx=idx,
                )
                slot_wavs.append(slot_wav)

                words = res.get("words") or []
                sentences = res.get("sentences") or []
                highlights = [str(h) for h in seg.get("highlights", [])]
                caption_ceiling = seg_end_sec - max(0.15, breath_sec * 0.6)

                if len(words) >= 2:
                    for w in words:
                        s_abs = seg_start_sec + SEGMENT_LEAD_IN_SEC + float(w["start_rel"])
                        e_abs = seg_start_sec + SEGMENT_LEAD_IN_SEC + float(w["end_rel"])
                        if s_abs >= caption_ceiling - 0.04:
                            continue
                        e_abs = min(caption_ceiling, max(s_abs + 0.06, e_abs))
                        tok = str(w["text"]).strip()
                        if not tok:
                            continue
                        clean = tok.strip(".,?! ")
                        all_captions.append(
                            {
                                "start_sec": round(s_abs, 3),
                                "end_sec": round(e_abs, 3),
                                "text": tok,
                                "highlight": any(h in tok or h in clean for h in highlights),
                            }
                        )
                elif sentences:
                    for sent in sentences:
                        s_abs = seg_start_sec + SEGMENT_LEAD_IN_SEC + float(sent["start_rel"])
                        e_abs = min(
                            caption_ceiling,
                            seg_start_sec + SEGMENT_LEAD_IN_SEC + float(sent["end_rel"]),
                        )
                        if e_abs > s_abs + 0.08:
                            all_captions.extend(
                                deterministic_captions_for_window(
                                    str(sent["text"]), highlights, s_abs, e_abs
                                )
                            )
                else:
                    all_captions.extend(
                        deterministic_captions_for_window(
                            str(seg["text"]),
                            highlights,
                            seg_start_sec + SEGMENT_LEAD_IN_SEC,
                            min(caption_ceiling, seg_start_sec + SEGMENT_LEAD_IN_SEC + actual_speech_sec),
                        )
                    )

            mode_used = f"edge-tts:{voice}({clamped_rate},gap={safe_gap_sec:.2f}s)"
        except Exception as exc:
            print(f"[WARN] edge-tts failed ({exc}); using deterministic caption + silent voice fallback.")
            all_captions = []
            slot_wavs = []

    if not slot_wavs:
        segment_frames = dict(fallback_segment_frames or DEFAULT_SEGMENT_FRAMES)
        segment_frames["total"] = sum(segment_frames[k] for k in SEGMENT_KEYS)
        segment_starts = compute_segment_starts(segment_frames)
        total_sec = segment_frames["total"] / FPS

        for seg_key, seg in ordered_scripts:
            seg_start_sec = segment_starts[seg_key] / FPS
            slot_dur_sec = segment_frames[seg_key] / FPS
            breath_sec = max(safe_gap_sec, SEGMENT_BREATHING_SEC[seg_key])
            highlights = [str(h) for h in seg.get("highlights", [])]
            all_captions.extend(
                deterministic_captions_for_window(
                    str(seg["text"]),
                    highlights,
                    seg_start_sec + SEGMENT_LEAD_IN_SEC,
                    seg_start_sec + max(0.8, slot_dur_sec - breath_sec),
                )
            )
        subprocess.run(
            [
                ffmpeg_bin,
                "-y",
                "-loglevel",
                "error",
                "-f",
                "lavfi",
                "-i",
                "anullsrc=r=48000:cl=stereo",
                "-t",
                f"{total_sec:.3f}",
                str(vo_out_wav),
            ],
            check=True,
        )
        return vo_out_wav, all_captions, "fallback_deterministic", segment_frames, segment_starts

    # Concatenate all 5 exact-slot WAVs (each already includes real anullsrc breathing silence)
    total_sec = segment_frames["total"] / FPS
    cmd = [ffmpeg_bin, "-y", "-loglevel", "error"]
    concat_inputs: List[str] = []
    for i, swav in enumerate(slot_wavs):
        cmd.extend(["-i", str(swav)])
        concat_inputs.append(f"[{i}:a]")
    filter_expr = (
        f"{''.join(concat_inputs)}concat=n={len(slot_wavs)}:v=0:a=1,"
        f"aformat=sample_rates=48000:channel_layouts=stereo,"
        f"apad=whole_dur={total_sec:.4f},atrim=0:{total_sec:.4f}[vout]"
    )
    cmd.extend(["-filter_complex", filter_expr, "-map", "[vout]", "-ar", "48000", "-ac", "2", str(vo_out_wav)])
    subprocess.run(cmd, check=True)
    return vo_out_wav, all_captions, mode_used, segment_frames, segment_starts


def sync_sources_to_workspace(props_data: Dict[str, Any], props_path: Path) -> None:
    ws_src = REELS_WORKSPACE / "src"
    ws_src.mkdir(parents=True, exist_ok=True)

    tsx_src = TOOLS_SRC_DIR / "PatchNoteReel3Split.tsx"
    if not tsx_src.is_file():
        raise FileNotFoundError(f"Missing Remotion source: {tsx_src}")
    shutil.copy2(tsx_src, ws_src / "PatchNoteReel3Split.tsx")

    root_src = TOOLS_SRC_DIR / "Root.tsx"
    ws_root = ws_src / "Root.tsx"
    if not root_src.is_file():
        raise FileNotFoundError(f"Missing Remotion source: {root_src}")
    preserve_ws_root = False
    if ws_root.is_file():
        ws_root_txt = ws_root.read_text(encoding="utf-8")
        if (
            "PatchNoteReel3Split" in ws_root_txt
            and "calculatePatchNoteMetadata" in ws_root_txt
            and "AvatarV3MotionReelEp02" in ws_root_txt
        ):
            preserve_ws_root = True
    if not preserve_ws_root:
        shutil.copy2(root_src, ws_root)

    serialized = json.dumps(props_data, ensure_ascii=False, indent=2) + "\n"
    props_path.write_text(serialized, encoding="utf-8")
    (ws_src / "patchnote_props.json").write_text(serialized, encoding="utf-8")


def stage_patch_videos(
    patch_inputs: Tuple[Path, Path, Path], props_data: Dict[str, Any]
) -> Dict[str, Any]:
    patch_dir = REELS_WORKSPACE / "public" / "patchnote"
    patch_dir.mkdir(parents=True, exist_ok=True)
    patches = props_data.get("patches", [])
    if len(patches) != 3:
        raise ValueError("patchnote_props.json must contain 3 patch objects.")

    for idx, src_mp4 in enumerate(patch_inputs):
        if not src_mp4.is_file():
            raise FileNotFoundError(f"Patch #{idx + 1} input video not found: {src_mp4}")
        dest_mp4 = patch_dir / f"p{idx + 1}.mp4"
        shutil.copy2(src_mp4, dest_mp4)
        dur_sec = ffprobe_duration(dest_mp4)
        patches[idx]["video_file"] = f"patchnote/p{idx + 1}.mp4"
        patches[idx]["clip_duration_sec"] = round(dur_sec, 3)
        print(f"[STAGE] Patch #{idx + 1}: {src_mp4.name} -> {dest_mp4} ({dur_sec:.2f}s)")
    return props_data


def verify_brand_mark() -> Path:
    mark = REELS_WORKSPACE / "public" / "brand" / "bioforge_mark_dark.svg"
    if mark.is_file():
        return mark
    fallback = REPO_ROOT / "site" / "assets" / "brand" / "bioforge_mark_dark.svg"
    if fallback.is_file():
        mark.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(fallback, mark)
        return mark
    raise FileNotFoundError(f"Missing official brand mark: {mark}")


def mix_3track_audio(
    raw_video: Path,
    voice_wav: Path,
    bgm_path: Path,
    sfx_cues: List[Path],
    out_mp4: Path,
    total_duration_sec: float,
    transition_cues_sec: Tuple[float, float, float, float],
) -> None:
    ffmpeg_bin = which_tool("ffmpeg") or "ffmpeg"
    out_mp4.parent.mkdir(parents=True, exist_ok=True)
    fade_out_start = max(0.5, total_duration_sec - 1.5)

    cmd = [
        ffmpeg_bin,
        "-y",
        "-loglevel",
        "error",
        "-i",
        str(raw_video),
        "-i",
        str(voice_wav),
        "-stream_loop",
        "-1",
        "-i",
        str(bgm_path),
    ]
    for sfx in sfx_cues:
        cmd.extend(["-i", str(sfx)])

    filters = [
        "[1:a]aformat=sample_rates=48000:channel_layouts=stereo,volume=0dB[voice]",
        (
            f"[2:a]aformat=sample_rates=48000:channel_layouts=stereo,"
            f"atrim=0:{total_duration_sec:.3f},volume=-19dB,"
            f"afade=t=in:st=0:d=0.50,afade=t=out:st={fade_out_start:.3f}:d=1.50[bgm]"
        ),
    ]
    mix_inputs = ["[voice]", "[bgm]"]
    for i, cue_sec in enumerate(transition_cues_sec):
        in_idx = 3 + i
        delay_ms = max(0, int(round(cue_sec * 1000)))
        lbl = f"sfx{i}"
        filters.append(
            f"[{in_idx}:a]aformat=sample_rates=48000:channel_layouts=stereo,volume=-9dB,adelay={delay_ms}|{delay_ms}[{lbl}]"
        )
        mix_inputs.append(f"[{lbl}]")

    filters.append(
        f"{''.join(mix_inputs)}amix=inputs={len(mix_inputs)}:duration=first:normalize=0,"
        f"alimiter=limit=0.95,atrim=0:{total_duration_sec:.3f}[aout]"
    )

    cmd.extend(
        [
            "-filter_complex",
            ";".join(filters),
            "-map",
            "0:v:0",
            "-map",
            "[aout]",
            "-c:v",
            "libx264",
            "-preset",
            "medium",
            "-crf",
            "21",
            "-pix_fmt",
            "yuv420p",
            "-c:a",
            "aac",
            "-ar",
            "48000",
            "-ac",
            "2",
            "-b:a",
            "192k",
            "-movflags",
            "+faststart",
            "-t",
            f"{total_duration_sec:.3f}",
            str(out_mp4),
        ]
    )
    subprocess.run(cmd, check=True)


def extract_thumbnail_and_keyframes(
    out_mp4: Path,
    audit_dir: Path,
    keyframe_plan: List[Tuple[str, float]],
    thumb_sec: Optional[float] = None,
) -> Tuple[Path, List[Path]]:
    ffmpeg_bin = which_tool("ffmpeg") or "ffmpeg"
    thumb_jpg = out_mp4.with_suffix(".jpg")
    if thumb_sec is None:
        thumb_sec = keyframe_plan[1][1] if len(keyframe_plan) > 1 else 6.0
    subprocess.run(
        [
            ffmpeg_bin,
            "-y",
            "-loglevel",
            "error",
            "-ss",
            f"{thumb_sec:.2f}",
            "-i",
            str(out_mp4),
            "-frames:v",
            "1",
            "-q:v",
            "2",
            str(thumb_jpg),
        ],
        check=True,
    )

    audit_dir.mkdir(parents=True, exist_ok=True)
    keyframes: List[Path] = []
    for fname, sec in keyframe_plan:
        dest = audit_dir / fname
        subprocess.run(
            [
                ffmpeg_bin,
                "-y",
                "-loglevel",
                "error",
                "-ss",
                f"{sec:.2f}",
                "-i",
                str(out_mp4),
                "-frames:v",
                "1",
                str(dest),
            ],
            check=True,
        )
        keyframes.append(dest)
    return thumb_jpg, keyframes


def verify_rendered_mp4(
    out_mp4: Path, expected_duration_sec: Optional[float] = None
) -> Dict[str, Any]:
    info = ffprobe_info(out_mp4)
    v_stream = next((s for s in info.get("streams", []) if s.get("codec_type") == "video"), None)
    a_stream = next((s for s in info.get("streams", []) if s.get("codec_type") == "audio"), None)
    if not v_stream or not a_stream:
        raise RuntimeError(f"Missing video or audio stream in {out_mp4}")

    w = int(v_stream.get("width", 0))
    h = int(v_stream.get("height", 0))
    vcodec = str(v_stream.get("codec_name", ""))
    acodec = str(a_stream.get("codec_name", ""))
    sr = str(a_stream.get("sample_rate", ""))
    dur = float(info.get("format", {}).get("duration", 0.0))

    if (w, h) != (1080, 1920):
        raise RuntimeError(f"Unexpected dimensions {w}x{h} (expected 1080x1920)")
    if vcodec != "h264":
        raise RuntimeError(f"Unexpected video codec: {vcodec} (expected h264)")
    if acodec != "aac" or sr != "48000":
        raise RuntimeError(f"Unexpected audio stream: {acodec} {sr}Hz (expected aac 48000Hz)")
    if dur < MIN_TOTAL_SEC - 0.5 or dur > MAX_TOTAL_SEC + 0.5:
        raise RuntimeError(
            f"Rendered duration {dur:.2f}s outside {MIN_TOTAL_SEC:.1f}s..{MAX_TOTAL_SEC:.1f}s natural-pace window"
        )
    if expected_duration_sec is not None and abs(dur - expected_duration_sec) > 0.75:
        raise RuntimeError(
            f"Rendered duration {dur:.2f}s drifted from expected {expected_duration_sec:.2f}s"
        )

    return {
        "width": w,
        "height": h,
        "video_codec": vcodec,
        "audio_codec": acodec,
        "sample_rate": sr,
        "duration_sec": round(dur, 3),
        "file_bytes": out_mp4.stat().st_size,
    }


def update_showcase_metrics(
    out_mp4: Path,
    thumb_jpg: Path,
    stats: Dict[str, Any],
    audit_dir: Path,
    voice: str,
    voice_rate: str,
    gap_sec: float,
) -> None:
    if not DEFAULT_SHOWCASE_JSON.is_file():
        return
    data = json.loads(DEFAULT_SHOWCASE_JSON.read_text(encoding="utf-8"))
    items = data.get("items", [])
    if not items:
        return
    top = items[0]
    if top.get("template") == "PatchNoteReel3Split":
        top["status"] = "screening_ready"
        top["duration_sec"] = stats["duration_sec"]
        top["file_bytes"] = stats["file_bytes"]
        top["file_mb"] = round(stats["file_bytes"] / (1024 * 1024), 3)
        if thumb_jpg.is_file():
            top["poster_bytes"] = thumb_jpg.stat().st_size
        top["video_codec"] = stats["video_codec"]
        top["audio_codec"] = stats["audio_codec"]
        top["voice"] = voice
        top["voice_rate"] = voice_rate
        top["breathing_gap_sec"] = gap_sec
        top["keyframe_audit"] = f"6/6 EXTRACTED ({audit_dir})"
        DEFAULT_SHOWCASE_JSON.write_text(
            json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )


def resolve_changed_clip_path(rel_path: str) -> Path:
    norm = str(rel_path).strip()
    p = Path(norm)
    if p.is_absolute():
        return p
    norm_fwd = norm.replace("\\", "/").lstrip("/")
    if norm_fwd.startswith("assets/"):
        return REPO_ROOT / "site" / norm_fwd
    return REPO_ROOT / norm_fwd


def resolve_patch_inputs_and_meta(
    arg_p1: Optional[Path],
    arg_p2: Optional[Path],
    arg_p3: Optional[Path],
    changed_json_path: Path,
) -> Tuple[Tuple[Path, Path, Path], List[Optional[Dict[str, Any]]], str]:
    raw_args = (arg_p1, arg_p2, arg_p3)
    auto_items: List[Dict[str, Any]] = []
    bridge_meta = "default_fallback"

    if changed_json_path.is_file():
        try:
            payload = json.loads(changed_json_path.read_text(encoding="utf-8"))
            top3 = payload.get("top3", [])
            if isinstance(top3, list) and top3:
                auto_items = [it for it in top3 if isinstance(it, dict)]
                bridge_meta = (
                    f"{changed_json_path} "
                    f"(mode={payload.get('mode', '?')}, changed={payload.get('changed_count', 0)}, "
                    f"verified={payload.get('verified_count', 0)}, generated={payload.get('generated_at_kst', '?')})"
                )
        except (OSError, json.JSONDecodeError) as exc:
            print(f"[WARN] Could not parse {changed_json_path} ({exc}); falling back to defaults.", file=sys.stderr)

    resolved_paths: List[Path] = []
    slot_metas: List[Optional[Dict[str, Any]]] = []
    used_auto = 0
    for idx, explicit in enumerate(raw_args):
        if explicit is not None:
            resolved_paths.append(explicit)
            slot_metas.append(None)
            continue
        if idx < len(auto_items):
            item = auto_items[idx]
            rel = str(item.get("mp4_rel_path", "")).strip()
            cand = resolve_changed_clip_path(rel) if rel else DEFAULT_PATCH_CLIPS[idx]
            if cand.is_file():
                resolved_paths.append(cand)
                slot_metas.append(
                    {
                        "clip_id": str(item.get("clip_id", cand.stem)),
                        "badge": str(item.get("badge", "")).strip(),
                        "title": str(item.get("title", "")).strip(),
                        "summary_ko": str(item.get("summary_ko", "")).strip(),
                        "source": str(item.get("source", "auto")),
                    }
                )
                used_auto += 1
                continue
        resolved_paths.append(DEFAULT_PATCH_CLIPS[idx])
        slot_metas.append(None)

    if used_auto == 0 and any(a is not None for a in raw_args):
        bridge_meta = "explicit_cli_args"
    elif used_auto == 0:
        bridge_meta = "default_fallback"
    return (resolved_paths[0], resolved_paths[1], resolved_paths[2]), slot_metas, bridge_meta


def apply_auto_patch_metadata(
    props_data: Dict[str, Any], slot_metas: List[Optional[Dict[str, Any]]]
) -> Dict[str, Any]:
    updated = json.loads(json.dumps(props_data, ensure_ascii=False))
    patches = updated.get("patches", [])
    if not isinstance(patches, list) or len(patches) != 3:
        return updated
    for idx, meta in enumerate(slot_metas):
        if not meta:
            continue
        if meta.get("badge"):
            patches[idx]["tag"] = meta["badge"]
        if meta.get("title"):
            patches[idx]["headline"] = meta["title"]
        if meta.get("summary_ko"):
            patches[idx]["subline"] = meta["summary_ko"]
    return updated


def run_dry_check(
    patch_inputs: Tuple[Path, Path, Path],
    out_mp4: Path,
    props_path: Path,
    audit_dir: Path,
    voice: str,
    rate: str,
    gap_sec: float,
    slot_metas: Optional[List[Optional[Dict[str, Any]]]] = None,
    bridge_info: str = "default_fallback",
) -> int:
    print("=== PatchNoteReel3Split Dry-Check ===")
    try:
        clamped_rate = validate_and_clamp_rate(rate)
        safe_gap = validate_breathing_gap(gap_sec)
    except ValueError as exc:
        print(f"[FAIL] {exc}", file=sys.stderr)
        return 1

    print(
        f"[VOICE] voice={voice} | rate={clamped_rate} "
        f"(clamp: +{MIN_RATE_PERCENT}%..+{MAX_RATE_PERCENT}%) | breathing_gap={safe_gap:.2f}s (anullsrc)"
    )
    print(f"[AUTO-BRIDGE] Source: {bridge_info}")
    if not props_path.is_file():
        print(f"[FAIL] Props file missing: {props_path}", file=sys.stderr)
        return 1

    props_data = json.loads(props_path.read_text(encoding="utf-8"))
    if slot_metas:
        props_data = apply_auto_patch_metadata(props_data, slot_metas)
    schema_errors = validate_props_schema(props_data)
    if schema_errors:
        for err in schema_errors:
            print(f"[FAIL] Schema error: {err}", file=sys.stderr)
        return 1

    seg_frames, seg_starts = extract_segment_frames_from_props(props_data)
    total_frames = seg_frames["total"]
    total_sec = total_frames / FPS
    cues_sec = compute_transition_cues_sec(seg_starts)
    keyframe_plan = compute_keyframe_plan(seg_starts, seg_frames)

    print(
        f"[OK] Props schema valid ({len(props_data['captions'])} caption items, "
        f"release={props_data['release_label']}, total={total_frames}f/{total_sec:.2f}s)"
    )

    for fname in ("PatchNoteReel3Split.tsx", "Root.tsx"):
        repo_f = TOOLS_SRC_DIR / fname
        ws_f = REELS_WORKSPACE / "src" / fname
        if not repo_f.is_file() or not ws_f.is_file():
            print(f"[FAIL] Missing {fname} in repo or workspace", file=sys.stderr)
            return 1
    print("[OK] Remotion TSX & Root sources present in repo and workspace")

    try:
        mark = verify_brand_mark()
        print(f"[OK] Brand mark verified: {mark}")
    except FileNotFoundError as exc:
        print(f"[FAIL] {exc}", file=sys.stderr)
        return 1

    try:
        bgm, sfx = resolve_audio_sources()
        print(f"[OK] CC0 BGM={bgm.name} | Transition SFX={[s.name for s in sfx]} @ {list(cues_sec)}s")
    except FileNotFoundError as exc:
        print(f"[FAIL] {exc}", file=sys.stderr)
        return 1

    for idx, p in enumerate(patch_inputs, 1):
        status = f"OK ({p})" if p.is_file() else f"PENDING ({p})"
        meta = slot_metas[idx - 1] if slot_metas and idx - 1 < len(slot_metas) else None
        if meta:
            print(
                f"[INPUT #{idx}] {status} | auto={meta['clip_id']} [{meta['badge']}] "
                f"{meta['title']} :: {meta['summary_ko']}"
            )
        else:
            print(f"[INPUT #{idx}] {status}")

    for tool_name in ("ffmpeg", "ffprobe", "npx", "uvx"):
        found = which_tool(tool_name)
        if not found:
            print(f"[FAIL] Missing required CLI tool: {tool_name}", file=sys.stderr)
            return 1
        print(f"[TOOL] {tool_name}: {found}")

    kf_summary = ", ".join(f"{name}@{sec:.2f}s" for name, sec in keyframe_plan)
    print(f"[PLAN] Render workspace : {REELS_WORKSPACE}")
    print(
        f"[PLAN] Composition      : PatchNoteReel3Split (1080x1920 @ {FPS}fps, "
        f"dynamic {MIN_TOTAL_FRAMES}..{MAX_TOTAL_FRAMES}f = {MIN_TOTAL_SEC:.1f}s..{MAX_TOTAL_SEC:.1f}s; "
        f"current={total_frames}f / {total_sec:.2f}s)"
    )
    print(
        f"[PLAN] Segments         : title={seg_frames['title']}f, patch1={seg_frames['patch1']}f, "
        f"patch2={seg_frames['patch2']}f, patch3={seg_frames['patch3']}f, split={seg_frames['split']}f"
    )
    print(f"[PLAN] Output target    : {out_mp4}")
    print(f"[PLAN] Audit keyframes  : {len(keyframe_plan)}/6 -> {audit_dir} ({kf_summary})")
    print("DRY_CHECK_PASS")
    return 0


def main() -> int:
    configure_utf8_console()
    parser = argparse.ArgumentParser(
        description="Build BioForge 3-Split PatchNote Reel (PatchNoteReel3Split, natural 45-90s pace)"
    )
    parser.add_argument(
        "--patch1",
        type=Path,
        default=None,
        help="Patch #1 MP4 clip path (default: auto-load TOP #1 from site/data/latest_changed_clips.json)",
    )
    parser.add_argument(
        "--patch2",
        type=Path,
        default=None,
        help="Patch #2 MP4 clip path (default: auto-load TOP #2 from site/data/latest_changed_clips.json)",
    )
    parser.add_argument(
        "--patch3",
        type=Path,
        default=None,
        help="Patch #3 MP4 clip path (default: auto-load TOP #3 from site/data/latest_changed_clips.json)",
    )
    parser.add_argument(
        "--changed-json",
        type=Path,
        default=DEFAULT_LATEST_CHANGED_JSON,
        help="Path to latest_changed_clips.json generated by tools/shoot_studio.py",
    )
    parser.add_argument(
        "--voice",
        type=str,
        default=DEFAULT_VOICE,
        help=f"Microsoft edge-tts voice (default: {DEFAULT_VOICE})",
    )
    parser.add_argument(
        "--rate",
        type=str,
        default=DEFAULT_VOICE_RATE,
        help=f"edge-tts natural rate, strictly clamped to +{MIN_RATE_PERCENT}%..+{MAX_RATE_PERCENT}% (default: {DEFAULT_VOICE_RATE})",
    )
    parser.add_argument(
        "--gap-sec",
        type=float,
        default=BREATHING_GAP_SEC,
        help=f"Real anullsrc breathing pause between segments in seconds ({MIN_BREATHING_GAP_SEC}..{MAX_BREATHING_GAP_SEC}, default: {BREATHING_GAP_SEC})",
    )
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT_PATH, help="Final output MP4 path")
    parser.add_argument("--props", type=Path, default=DEFAULT_PROPS_PATH, help="PatchNote props JSON path")
    parser.add_argument("--audit-dir", type=Path, default=DEFAULT_AUDIT_DIR, help="Output dir for 6 keyframe PNGs")
    parser.add_argument("--skip-render", action="store_true", help="Stage inputs & voice/props only; skip Remotion render")
    parser.add_argument("--dry-check", action="store_true", help="Non-destructive preflight verification")
    parser.add_argument("--update-showcase", action="store_true", help="Update site/data/reels_showcase.json metrics after render")
    args = parser.parse_args()

    patch_inputs, slot_metas, bridge_info = resolve_patch_inputs_and_meta(
        args.patch1, args.patch2, args.patch3, args.changed_json
    )
    if args.dry_check:
        return run_dry_check(
            patch_inputs=patch_inputs,
            out_mp4=args.out,
            props_path=args.props,
            audit_dir=args.audit_dir,
            voice=args.voice,
            rate=args.rate,
            gap_sec=args.gap_sec,
            slot_metas=slot_metas,
            bridge_info=bridge_info,
        )

    clamped_rate = validate_and_clamp_rate(args.rate)
    safe_gap_sec = validate_breathing_gap(args.gap_sec)

    if not args.props.is_file():
        print(f"[ERROR] Props JSON not found: {args.props}", file=sys.stderr)
        return 1

    props_data = json.loads(args.props.read_text(encoding="utf-8"))
    props_data = apply_auto_patch_metadata(props_data, slot_metas)
    print(f"[AUTO-BRIDGE] {bridge_info}")
    mark = verify_brand_mark()
    print(f"[BRAND] Verified: {mark}")

    bgm_path, sfx_cues = resolve_audio_sources()
    props_data = stage_patch_videos(patch_inputs, props_data)

    existing_seg_frames, _ = extract_segment_frames_from_props(props_data)
    scripts = props_data.get("narration_scripts") or DEFAULT_NARRATION_SCRIPTS
    with tempfile.TemporaryDirectory(prefix="bf_patchnote_") as tmp:
        work_dir = Path(tmp)
        voice_wav, captions, voice_mode, seg_frames, seg_starts = generate_voiceover_and_captions(
            scripts=scripts,
            work_dir=work_dir,
            voice=args.voice,
            rate=clamped_rate,
            gap_sec=safe_gap_sec,
            fallback_segment_frames=existing_seg_frames,
        )
        total_frames = int(seg_frames["total"])
        total_sec = total_frames / FPS
        transition_cues_sec = compute_transition_cues_sec(seg_starts)
        keyframe_plan = compute_keyframe_plan(seg_starts, seg_frames)

        # Keep props JSON 100% synchronized with dynamic segment timings & voice metadata
        props_data["voice"] = args.voice
        props_data["voice_rate"] = clamped_rate
        props_data["breathing_gap_sec"] = safe_gap_sec
        props_data["segment_frames"] = seg_frames
        props_data["segment_starts_frames"] = seg_starts
        props_data["total_frames"] = total_frames
        props_data["captions"] = captions
        if isinstance(props_data.get("narration_scripts"), list):
            for idx, seg in enumerate(props_data["narration_scripts"][:5]):
                seg_key = SCRIPT_ID_TO_SEGMENT_KEY.get(str(seg.get("id", "")), SEGMENT_KEYS[idx])
                seg["start_sec"] = round(seg_starts[seg_key] / FPS, 3)
                seg["end_sec"] = round((seg_starts[seg_key] + seg_frames[seg_key]) / FPS, 3)

        schema_errors = validate_props_schema(props_data)
        if schema_errors:
            for err in schema_errors:
                print(f"[ERROR] Props validation: {err}", file=sys.stderr)
            return 1

        sync_sources_to_workspace(props_data, args.props)
        print(
            f"[TTS] mode={voice_mode} | captions={len(captions)} words | "
            f"total={total_frames}f ({total_sec:.2f}s) | sfx_cues={list(transition_cues_sec)}s"
        )

        if args.skip_render:
            print("[SKIP-RENDER] Staged videos, dynamic timeline, captions, and Remotion sources cleanly.")
            return 0

        npx_bin = which_tool("npx")
        if not npx_bin:
            print("[ERROR] npx not found on PATH.", file=sys.stderr)
            return 1

        raw_out = REELS_WORKSPACE / "out" / "patchnote_raw.mp4"
        raw_out.parent.mkdir(parents=True, exist_ok=True)
        print(f"[REMOTION] Rendering PatchNoteReel3Split ({total_frames}f = {total_sec:.2f}s)...")
        subprocess.run(
            [
                npx_bin,
                "remotion",
                "render",
                "src/index.ts",
                "PatchNoteReel3Split",
                "out/patchnote_raw.mp4",
                "--props=src/patchnote_props.json",
                "--codec=h264",
                "--crf=24",
            ],
            cwd=str(REELS_WORKSPACE),
            check=True,
        )

        print(
            f"[FFMPEG] Mixing 3 audio tracks (Voice 0dB + BGM -19dB + 4x CC0 SFX -9dB @ {list(transition_cues_sec)}s)..."
        )
        mix_3track_audio(
            raw_video=raw_out,
            voice_wav=voice_wav,
            bgm_path=bgm_path,
            sfx_cues=sfx_cues,
            out_mp4=args.out,
            total_duration_sec=total_sec,
            transition_cues_sec=transition_cues_sec,
        )
        thumb_sec = round((seg_starts["patch1"] + 0.35 * seg_frames["patch1"]) / FPS, 2)
        thumb_jpg, keyframes = extract_thumbnail_and_keyframes(
            out_mp4=args.out,
            audit_dir=args.audit_dir,
            keyframe_plan=keyframe_plan,
            thumb_sec=thumb_sec,
        )
        stats = verify_rendered_mp4(args.out, expected_duration_sec=total_sec)

        if args.update_showcase:
            update_showcase_metrics(
                out_mp4=args.out,
                thumb_jpg=thumb_jpg,
                stats=stats,
                audit_dir=args.audit_dir,
                voice=args.voice,
                voice_rate=clamped_rate,
                gap_sec=safe_gap_sec,
            )

        print(
            f"[DONE] out={args.out} ({stats['width']}x{stats['height']}, {stats['duration_sec']}s, "
            f"{stats['video_codec']}+{stats['audio_codec']} {stats['sample_rate']}Hz, {stats['file_bytes']}B)"
        )
        print(f"[THUMB] {thumb_jpg}")
        print(f"[KEYFRAMES] {len(keyframes)}/6: {', '.join(k.name for k in keyframes)} -> {args.audit_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
