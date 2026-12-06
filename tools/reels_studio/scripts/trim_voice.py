import json
import subprocess
from pathlib import Path

root = Path(r"C:\dev\bioforge_reels")
tl_path = root / "src" / "timeline.json"
tl = json.loads(tl_path.read_text(encoding="utf-8"))
FPS = tl["fps"]

extra_hl = {
    "허공에", "왜", "맞냐고", "절대", "AI한테", "투시경을",
    "99개를", "토큰", "0원으로", "엑스레이를", "유령", "판정은",
    "진짜", "손맛만", "3D", "격투게임", "무료로", "풀게요",
}

cursor = 0
for sc in tl["scenes"]:
    for cap in sc["captions"]:
        for w in cap["words"]:
            clean = w["text"].strip(".,?! ")
            w["highlight"] = any(h in clean for h in extra_hl)
    last_end_ms = sc["captions"][-1]["endMs"]
    pad_ms = 650 if sc["id"] == "outro" else 220
    tight_sec = (last_end_ms + pad_ms) / 1000.0
    src_mp3 = root / "public" / sc["audioFile"]
    tmp_mp3 = src_mp3.with_suffix(".trim.mp3")
    subprocess.run(
        [
            "ffmpeg", "-y", "-loglevel", "error",
            "-i", str(src_mp3),
            "-t", f"{tight_sec:.3f}",
            "-af", f"afade=t=out:st={max(0.1, tight_sec - 0.06):.3f}:d=0.06",
            str(tmp_mp3),
        ],
        check=True,
    )
    tmp_mp3.replace(src_mp3)
    frames = max(30, int(round(tight_sec * FPS)))
    sc["durationSec"] = round(tight_sec, 3)
    sc["durationInFrames"] = frames
    sc["startFrame"] = cursor
    cursor += frames
    sc["endFrame"] = cursor
    print(f"{sc['id']}: {tight_sec:.2f}s ({sc['startFrame']}..{sc['endFrame']})")

tl["totalFrames"] = cursor
tl["totalSec"] = round(cursor / FPS, 2)
tl_path.write_text(json.dumps(tl, ensure_ascii=False, indent=2), encoding="utf-8")
print(f"TIGHT_TIMELINE_OK total={tl['totalSec']}s ({tl['totalFrames']} frames)")
