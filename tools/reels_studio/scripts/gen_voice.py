import asyncio
import json
import subprocess
from pathlib import Path
import edge_tts

ROOT = Path(r"C:\dev\bioforge_reels")
MEDIA = ROOT / "public" / "media"
SRC = ROOT / "src"
MEDIA.mkdir(parents=True, exist_ok=True)
SRC.mkdir(parents=True, exist_ok=True)

FPS = 30
VOICE = "ko-KR-InJoonNeural"
RATE = "+18%"
PITCH = "+2Hz"

SCENES = [
    {
        "id": "hook",
        "text": "잠깐, 방금 허공에 발 찼는데 왜 맞냐고?",
        "highlights": ["허공에", "왜", "맞냐고?"],
        "pad_after_sec": 0.45,
    },
    {
        "id": "xray",
        "text": "60프레임이라 눈으론 절대 안 보여서, AI한테 아예 투시경을 달아줬습니다.",
        "highlights": ["절대", "AI한테", "투시경을"],
        "pad_after_sec": 0.35,
    },
    {
        "id": "terminal",
        "text": "기술 99개를 토큰 0원으로 쫙 돌려서, 판정 꼬인 것만 자동으로 엑스레이를 찍어요.",
        "highlights": ["99개를", "토큰", "0원으로", "엑스레이를"],
        "pad_after_sec": 0.35,
    },
    {
        "id": "compare",
        "text": "2미터 밖 유령 판정은 싹 날리고, 진짜 닿아야 맞는 손맛만 남겼죠.",
        "highlights": ["유령", "판정은", "진짜", "손맛만"],
        "pad_after_sec": 0.40,
    },
    {
        "id": "outro",
        "text": "비전공 둘이 AI랑 만드는 3D 격투게임, 이 엑스레이 스킬도 곧 무료로 풀게요!",
        "highlights": ["3D", "격투게임,", "무료로", "풀게요!"],
        "pad_after_sec": 0.90,
    },
]


def ffprobe_duration(path: Path) -> float:
    out = subprocess.check_output(
        [
            "ffprobe",
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "default=noprint_wrappers=1:nokey=1",
            str(path),
        ],
        text=True,
    ).strip()
    return float(out)


async def synth_scene(scene: dict, idx: int) -> dict:
    mp3_path = MEDIA / f"voice_{idx}_{scene['id']}.mp3"
    comm = edge_tts.Communicate(scene["text"], VOICE, rate=RATE, pitch=PITCH, boundary="WordBoundary")
    words = []
    audio_chunks = bytearray()
    async for chunk in comm.stream():
        ctype = chunk.get("type")
        if ctype == "audio":
            audio_chunks.extend(chunk["data"])
        elif ctype == "WordBoundary":
            start_ms = chunk["offset"] / 10000.0
            dur_ms = chunk["duration"] / 10000.0
            words.append({
                "text": chunk["text"],
                "startMs": round(start_ms, 1),
                "endMs": round(start_ms + dur_ms, 1),
            })

    mp3_path.write_bytes(audio_chunks)
    speech_sec = ffprobe_duration(mp3_path)

    # Fallback if WordBoundary was sparse/empty: split by whitespace evenly
    if len(words) < 3:
        tokens = scene["text"].split()
        words = []
        step = (speech_sec * 1000.0) / max(1, len(tokens))
        for i, tok in enumerate(tokens):
            words.append({
                "text": tok,
                "startMs": round(i * step, 1),
                "endMs": round((i + 1) * step, 1),
            })

    # Group into punchy 2-3 word kinetic caption chunks
    chunks = []
    i = 0
    while i < len(words):
        take = 2
        if i + 2 < len(words):
            two_len = sum(len(w["text"]) for w in words[i : i + 2])
            if two_len <= 5:
                take = 3
        grp = words[i : i + take]
        chunks.append({
            "words": [
                {
                    "text": w["text"],
                    "highlight": any(h in w["text"] for h in scene["highlights"]),
                }
                for w in grp
            ],
            "startMs": grp[0]["startMs"],
            "endMs": grp[-1]["endMs"],
        })
        i += take

    total_sec = speech_sec + scene["pad_after_sec"]
    return {
        "id": scene["id"],
        "audioFile": f"media/voice_{idx}_{scene['id']}.mp3",
        "speechSec": round(speech_sec, 3),
        "durationSec": round(total_sec, 3),
        "durationInFrames": max(30, int(round(total_sec * FPS))),
        "captions": chunks,
    }


async def main() -> None:
    results = []
    cursor_frame = 0
    for idx, sc in enumerate(SCENES, 1):
        res = await synth_scene(sc, idx)
        res["startFrame"] = cursor_frame
        cursor_frame += res["durationInFrames"]
        res["endFrame"] = cursor_frame
        results.append(res)
        print(
            f"Scene {idx} [{res['id']}]: speech={res['speechSec']}s total={res['durationSec']}s "
            f"frames={res['startFrame']}..{res['endFrame']} captions={len(res['captions'])}"
        )

    timeline = {
        "fps": FPS,
        "width": 1080,
        "height": 1920,
        "totalFrames": cursor_frame,
        "totalSec": round(cursor_frame / FPS, 2),
        "scenes": results,
    }
    (SRC / "timeline.json").write_text(json.dumps(timeline, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"TIMELINE_OK total={timeline['totalSec']}s ({timeline['totalFrames']} frames)")


if __name__ == "__main__":
    asyncio.run(main())
