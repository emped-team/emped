#!/usr/bin/env python3
"""Automated 3-Split PatchNote Reel builder (Remotion 4 + edge-tts + 3-track FFmpeg mix).

Co-Founders Regular Delivery Reel factory (07:30 / 19:30 KST) — strictly separated from
external BioForge Media promo reels (`CombatXRayReelV2`). NEVER auto-uploads to SNS.
"""

from __future__ import annotations

import argparse
import json
import os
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
DEFAULT_OUT_PATH = REPO_ROOT / "site" / "assets" / "reels" / "patchnote_2026-12-06_v123.mp4"
DEFAULT_AUDIT_DIR = Path(r"C:\dev\emped_videos\patchnote_reel_audit")
DEFAULT_SHOWCASE_JSON = REPO_ROOT / "site" / "data" / "reels_showcase.json"
DEFAULT_LATEST_CHANGED_JSON = REPO_ROOT / "site" / "data" / "latest_changed_clips.json"

DEFAULT_PATCH_CLIPS = (
    REPO_ROOT / "site" / "assets" / "clips" / "v4_hero_gameplay_3s.mp4",
    REPO_ROOT / "site" / "assets" / "clips" / "studio_after_3s.mp4",
    REPO_ROOT / "site" / "assets" / "clips" / "v4_full_combat_10s.mp4",
)

TOTAL_DURATION_SEC = 27.5
TOTAL_FRAMES = 825
FPS = 30
VOICE = "ko-KR-InJoonNeural"
VOICE_RATE = "+10%"

TRANSITION_CUES_SEC = (2.5, 9.5, 16.5, 23.5)

KEYFRAME_TIMESTAMPS = (
    ("01_title.png", 1.0),
    ("02_patch1.png", 5.5),
    ("03_patch2.png", 12.5),
    ("04_patch3.png", 19.5),
    ("05_3split_stack.png", 25.5),
)

DEFAULT_NARRATION_SCRIPTS = [
    {
        "id": "title",
        "start_sec": 0.0,
        "end_sec": 2.5,
        "text": "12월 6일 v1.2.3 납품 핵심 패치 세 가지입니다.",
        "highlights": ["v1.2.3", "핵심", "패치", "세"],
    },
    {
        "id": "patch1",
        "start_sec": 2.5,
        "end_sec": 9.5,
        "text": "첫 번째, 클린 쿼드 아바타 v3와 날렵이 뚱이 서른두 종 신규 모션! 여섯 체형과 헤어, 이케이 셀 셰이더에 주먹 쥠까지 전면 개편했습니다.",
        "highlights": ["클린", "쿼드", "아바타", "v3와", "서른두", "신규", "전면"],
    },
    {
        "id": "patch2",
        "start_sec": 9.5,
        "end_sec": 16.5,
        "text": "두 번째, 인게임 전투 허드 오대 리뉴얼! 임시 글자를 퇴출하고 1피 2피 실3D 얼굴 초상화와 사선 베벨, 에스크 메뉴를 적용했습니다.",
        "highlights": ["전투", "허드", "오대", "리뉴얼!", "실3D", "초상화와", "사선"],
    },
    {
        "id": "patch3",
        "start_sec": 16.5,
        "end_sec": 23.5,
        "text": "세 번째, 칠십이종 팔커맨드 삼축 시사실! 모션과 이펙트, 타격음을 분리 평가하고 즉석 소리 교체와 슬로모션, 서버 동기화까지 지원합니다.",
        "highlights": ["칠십이종", "삼축", "시사실!", "분리", "평가하고", "소리", "동기화까지"],
    },
    {
        "id": "split3",
        "start_sec": 23.5,
        "end_sec": 27.5,
        "text": "상중하 3분할로 한눈에 비교하고, 시사실에서 바로 채택해 주세요!",
        "highlights": ["3분할로", "한눈에", "시사실에서", "채택해"],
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


def validate_props_schema(props: Dict[str, Any]) -> List[str]:
    errors: List[str] = []
    for key in ("release_label", "title_main", "title_sub", "patches", "captions"):
        if key not in props:
            errors.append(f"Missing required key: {key}")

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
            if e > TOTAL_DURATION_SEC + 0.1:
                errors.append(f"captions[{i}] exceeds {TOTAL_DURATION_SEC}s: end_sec={e}")
    return errors


def deterministic_captions_for_segment(seg: Dict[str, Any]) -> List[Dict[str, Any]]:
    start_sec = float(seg["start_sec"]) + 0.10
    end_sec = float(seg["end_sec"]) - 0.16
    span = max(0.5, end_sec - start_sec)
    tokens = str(seg["text"]).split()
    highlights = [str(h) for h in seg.get("highlights", [])]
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
        with open(mp3_path, "wb") as f:
            f.write(audio_bytes)
        results.append({
            "idx": idx,
            "mp3_path": mp3_path,
            "words": words,
        })
    print(json.dumps({"ok": True, "results": results}, ensure_ascii=False))

asyncio.run(main())
"""


def generate_voiceover_and_captions(
    scripts: List[Dict[str, Any]], work_dir: Path
) -> Tuple[Path, List[Dict[str, Any]], str]:
    """Generate 27.5s voiceover WAV and WordBoundary captions via uvx edge-tts, with safe fallback."""
    ffmpeg_bin = which_tool("ffmpeg") or "ffmpeg"
    uvx_bin = which_tool("uvx")
    vo_out_wav = work_dir / "narration_27_5s.wav"

    all_captions: List[Dict[str, Any]] = []
    segment_wavs: List[Tuple[float, Path]] = []
    mode_used = "fallback_deterministic"

    if uvx_bin:
        try:
            payload = {
                "voice": VOICE,
                "rate": VOICE_RATE,
                "out_dir": str(work_dir).replace("\\", "/"),
                "segments": scripts,
            }
            proc = subprocess.run(
                [uvx_bin, "--from", "edge-tts", "python", "-c", EDGE_TTS_WORKER_SCRIPT],
                input=json.dumps(payload, ensure_ascii=False),
                text=True,
                encoding="utf-8",
                capture_output=True,
                timeout=90,
                check=True,
            )
            parsed = json.loads(proc.stdout.strip().splitlines()[-1])
            if not parsed.get("ok"):
                raise RuntimeError("edge-tts worker returned ok=false")

            for seg, res in zip(scripts, parsed["results"]):
                raw_mp3 = Path(res["mp3_path"])
                if not raw_mp3.is_file() or raw_mp3.stat().st_size < 128:
                    raise RuntimeError(f"Empty TTS output: {raw_mp3}")
                speech_sec = ffprobe_duration(raw_mp3)
                slot_start = float(seg["start_sec"])
                slot_end = float(seg["end_sec"])
                lead_in = 0.08
                max_dur = max(0.5, (slot_end - slot_start) - lead_in - 0.12)
                tempo = 1.0
                if speech_sec > max_dur:
                    tempo = min(1.5, speech_sec / max_dur)

                seg_wav = work_dir / f"vo_seg_{res['idx']}.wav"
                af_parts = []
                if tempo > 1.005:
                    af_parts.append(f"atempo={tempo:.4f}")
                af_parts.append(f"atrim=0:{max_dur:.3f}")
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
                        str(seg_wav),
                    ],
                    check=True,
                )
                segment_wavs.append((slot_start + lead_in, seg_wav))

                words = res.get("words") or []
                highlights = [str(h) for h in seg.get("highlights", [])]
                if len(words) < 2:
                    all_captions.extend(deterministic_captions_for_segment(seg))
                else:
                    for w in words:
                        s_abs = slot_start + lead_in + (float(w["start_rel"]) / tempo)
                        e_abs = slot_start + lead_in + (float(w["end_rel"]) / tempo)
                        e_abs = min(slot_end - 0.05, max(s_abs + 0.06, e_abs))
                        if s_abs >= slot_end - 0.06:
                            continue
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
            mode_used = f"edge-tts:{VOICE}({VOICE_RATE})"
        except Exception as exc:
            print(f"[WARN] edge-tts failed ({exc}); using deterministic caption + silent voice fallback.")
            all_captions = []
            segment_wavs = []

    if not segment_wavs:
        for seg in scripts:
            all_captions.extend(deterministic_captions_for_segment(seg))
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
                f"{TOTAL_DURATION_SEC:.2f}",
                str(vo_out_wav),
            ],
            check=True,
        )
        return vo_out_wav, all_captions, "fallback_deterministic"

    # Assemble all 5 voiceover segments onto a single 27.5s 48kHz stereo track
    cmd = [ffmpeg_bin, "-y", "-loglevel", "error"]
    filter_parts: List[str] = []
    mix_labels: List[str] = []
    for i, (delay_sec, seg_wav) in enumerate(segment_wavs):
        cmd.extend(["-i", str(seg_wav)])
        delay_ms = max(0, int(round(delay_sec * 1000)))
        lbl = f"v{i}"
        filter_parts.append(f"[{i}:a]aformat=sample_rates=48000:channel_layouts=stereo,adelay={delay_ms}|{delay_ms}[{lbl}]")
        mix_labels.append(f"[{lbl}]")

    n_in = len(segment_wavs)
    filter_parts.append(
        f"{''.join(mix_labels)}amix=inputs={n_in}:duration=longest:normalize=0,apad=whole_dur={TOTAL_DURATION_SEC:.2f},atrim=0:{TOTAL_DURATION_SEC:.2f}[vout]"
    )
    cmd.extend(["-filter_complex", ";".join(filter_parts), "-map", "[vout]", "-ar", "48000", "-ac", "2", str(vo_out_wav)])
    subprocess.run(cmd, check=True)
    return vo_out_wav, all_captions, mode_used


def sync_sources_to_workspace(props_data: Dict[str, Any], props_path: Path) -> None:
    ws_src = REELS_WORKSPACE / "src"
    ws_src.mkdir(parents=True, exist_ok=True)
    for fname in ("PatchNoteReel3Split.tsx", "Root.tsx"):
        src_f = TOOLS_SRC_DIR / fname
        if not src_f.is_file():
            raise FileNotFoundError(f"Missing Remotion source: {src_f}")
        shutil.copy2(src_f, ws_src / fname)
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
) -> None:
    ffmpeg_bin = which_tool("ffmpeg") or "ffmpeg"
    out_mp4.parent.mkdir(parents=True, exist_ok=True)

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
        f"[2:a]aformat=sample_rates=48000:channel_layouts=stereo,atrim=0:{TOTAL_DURATION_SEC:.2f},volume=-19dB,afade=t=in:st=0:d=0.45,afade=t=out:st={TOTAL_DURATION_SEC - 1.3:.2f}:d=1.3[bgm]",
    ]
    mix_inputs = ["[voice]", "[bgm]"]
    for i, cue_sec in enumerate(TRANSITION_CUES_SEC):
        in_idx = 3 + i
        delay_ms = int(round(cue_sec * 1000))
        lbl = f"sfx{i}"
        filters.append(
            f"[{in_idx}:a]aformat=sample_rates=48000:channel_layouts=stereo,volume=-9dB,adelay={delay_ms}|{delay_ms}[{lbl}]"
        )
        mix_inputs.append(f"[{lbl}]")

    filters.append(
        f"{''.join(mix_inputs)}amix=inputs={len(mix_inputs)}:duration=first:normalize=0,alimiter=limit=0.95,atrim=0:{TOTAL_DURATION_SEC:.2f}[aout]"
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
            f"{TOTAL_DURATION_SEC:.2f}",
            str(out_mp4),
        ]
    )
    subprocess.run(cmd, check=True)


def extract_thumbnail_and_keyframes(out_mp4: Path, audit_dir: Path) -> Tuple[Path, List[Path]]:
    ffmpeg_bin = which_tool("ffmpeg") or "ffmpeg"
    thumb_jpg = out_mp4.with_suffix(".jpg")
    subprocess.run(
        [
            ffmpeg_bin,
            "-y",
            "-loglevel",
            "error",
            "-ss",
            "4.0",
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
    for fname, sec in KEYFRAME_TIMESTAMPS:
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


def verify_rendered_mp4(out_mp4: Path) -> Dict[str, Any]:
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

    return {
        "width": w,
        "height": h,
        "video_codec": vcodec,
        "audio_codec": acodec,
        "sample_rate": sr,
        "duration_sec": round(dur, 3),
        "file_bytes": out_mp4.stat().st_size,
    }


def update_showcase_metrics(out_mp4: Path, thumb_jpg: Path, stats: Dict[str, Any]) -> None:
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
        top["keyframe_audit"] = f"5/5 EXTRACTED ({DEFAULT_AUDIT_DIR})"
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
    slot_metas: Optional[List[Optional[Dict[str, Any]]]] = None,
    bridge_info: str = "default_fallback",
) -> int:
    print("=== PatchNoteReel3Split Dry-Check ===")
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
    print(f"[OK] Props schema valid ({len(props_data['captions'])} caption items, release={props_data['release_label']})")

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
        print(f"[OK] CC0 BGM={bgm.name} | Transition SFX={[s.name for s in sfx]}")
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

    print(f"[PLAN] Render workspace : {REELS_WORKSPACE}")
    print(f"[PLAN] Composition      : PatchNoteReel3Split (1080x1920 @ {FPS}fps, {TOTAL_FRAMES}f = {TOTAL_DURATION_SEC}s)")
    print(f"[PLAN] Output target    : {out_mp4}")
    print(f"[PLAN] Audit keyframes  : {DEFAULT_AUDIT_DIR} (01_title..05_3split_stack)")
    print("DRY_CHECK_PASS")
    return 0


def main() -> int:
    configure_utf8_console()
    parser = argparse.ArgumentParser(description="Build BioForge 3-Split PatchNote Reel (PatchNoteReel3Split)")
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
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT_PATH, help="Final output MP4 path")
    parser.add_argument("--props", type=Path, default=DEFAULT_PROPS_PATH, help="PatchNote props JSON path")
    parser.add_argument("--audit-dir", type=Path, default=DEFAULT_AUDIT_DIR, help="Output dir for 5 keyframe PNGs")
    parser.add_argument("--skip-render", action="store_true", help="Stage inputs & voice/props only; skip Remotion render")
    parser.add_argument("--dry-check", action="store_true", help="Non-destructive preflight verification")
    parser.add_argument("--update-showcase", action="store_true", help="Update site/data/reels_showcase.json metrics after render")
    args = parser.parse_args()

    patch_inputs, slot_metas, bridge_info = resolve_patch_inputs_and_meta(
        args.patch1, args.patch2, args.patch3, args.changed_json
    )
    if args.dry_check:
        return run_dry_check(patch_inputs, args.out, args.props, slot_metas=slot_metas, bridge_info=bridge_info)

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

    scripts = props_data.get("narration_scripts") or DEFAULT_NARRATION_SCRIPTS
    with tempfile.TemporaryDirectory(prefix="bf_patchnote_") as tmp:
        work_dir = Path(tmp)
        voice_wav, captions, voice_mode = generate_voiceover_and_captions(scripts, work_dir)
        props_data["captions"] = captions
        schema_errors = validate_props_schema(props_data)
        if schema_errors:
            for err in schema_errors:
                print(f"[ERROR] Props validation: {err}", file=sys.stderr)
            return 1

        sync_sources_to_workspace(props_data, args.props)
        print(f"[TTS] mode={voice_mode} | captions={len(captions)} words")

        if args.skip_render:
            print("[SKIP-RENDER] Staged videos, captions, and Remotion sources cleanly.")
            return 0

        npx_bin = which_tool("npx")
        if not npx_bin:
            print("[ERROR] npx not found on PATH.", file=sys.stderr)
            return 1

        raw_out = REELS_WORKSPACE / "out" / "patchnote_raw.mp4"
        raw_out.parent.mkdir(parents=True, exist_ok=True)
        print("[REMOTION] Rendering PatchNoteReel3Split...")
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
                "--crf=21",
            ],
            cwd=str(REELS_WORKSPACE),
            check=True,
        )

        print("[FFMPEG] Mixing 3 audio tracks (Voice 0dB + BGM -19dB + 4x CC0 SFX -9dB)...")
        mix_3track_audio(raw_out, voice_wav, bgm_path, sfx_cues, args.out)
        thumb_jpg, keyframes = extract_thumbnail_and_keyframes(args.out, args.audit_dir)
        stats = verify_rendered_mp4(args.out)

        if args.update_showcase:
            update_showcase_metrics(args.out, thumb_jpg, stats)

        print(
            f"[DONE] out={args.out} ({stats['width']}x{stats['height']}, {stats['duration_sec']}s, "
            f"{stats['video_codec']}+{stats['audio_codec']} {stats['sample_rate']}Hz, {stats['file_bytes']}B)"
        )
        print(f"[THUMB] {thumb_jpg}")
        print(f"[KEYFRAMES] {', '.join(k.name for k in keyframes)} -> {args.audit_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
