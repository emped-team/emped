#!/usr/bin/env python3
"""Standalone Telegram sendVideo preview sender for BioForge Reels v2 (Remotion).

Zero external dependencies. Reads TELEGRAM_BOT_TOKEN and TELEGRAM_CHAT_ID from
environment variables or ~/.emped_telegram.env. Never prints raw secrets.
NEVER auto-uploads to Instagram/YouTube — Co-Founders phone preview only.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import urllib.error
import urllib.request
import uuid
from pathlib import Path
from typing import Dict, List, Optional, Tuple


def configure_utf8_console() -> None:
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def parse_env_file(path: Path) -> Dict[str, str]:
    values: Dict[str, str] = {}
    if not path.is_file():
        return values
    for raw_line in path.read_text(encoding="utf-8-sig").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[len("export "):].strip()
        if "=" not in line:
            continue
        key, val = line.split("=", 1)
        key, val = key.strip(), val.strip()
        if len(val) >= 2 and ((val[0] == '"' and val[-1] == '"') or (val[0] == "'" and val[-1] == "'")):
            val = val[1:-1]
        if key:
            values[key] = val
    return values


def load_credentials() -> Tuple[Optional[str], Optional[str], str]:
    token = os.environ.get("TELEGRAM_BOT_TOKEN", "").strip() or None
    chat_id = os.environ.get("TELEGRAM_CHAT_ID", "").strip() or None
    if token and chat_id:
        return token, chat_id, "env"
    env_path = Path.home() / ".emped_telegram.env"
    parsed = parse_env_file(env_path)
    if not token and parsed.get("TELEGRAM_BOT_TOKEN"):
        token = parsed["TELEGRAM_BOT_TOKEN"].strip()
    if not chat_id and parsed.get("TELEGRAM_CHAT_ID"):
        chat_id = parsed["TELEGRAM_CHAT_ID"].strip()
    return token, chat_id, str(env_path) if parsed else "not_found"


def build_multipart(
    fields: List[Tuple[str, str]],
    files: List[Tuple[str, str, str, bytes]],
) -> Tuple[bytes, str]:
    boundary = f"----BioForgeReelsV2{uuid.uuid4().hex}"
    chunks: List[bytes] = []
    for name, value in fields:
        chunks.append(f"--{boundary}\r\n".encode("utf-8"))
        chunks.append(f'Content-Disposition: form-data; name="{name}"\r\n\r\n'.encode("utf-8"))
        chunks.append(value.encode("utf-8"))
        chunks.append(b"\r\n")
    for field_name, filename, content_type, data in files:
        chunks.append(f"--{boundary}\r\n".encode("utf-8"))
        chunks.append(
            f'Content-Disposition: form-data; name="{field_name}"; filename="{filename}"\r\n'.encode("utf-8")
        )
        chunks.append(f"Content-Type: {content_type}\r\n\r\n".encode("utf-8"))
        chunks.append(data)
        chunks.append(b"\r\n")
    chunks.append(f"--{boundary}--\r\n".encode("utf-8"))
    return b"".join(chunks), f"multipart/form-data; boundary={boundary}"


def main() -> int:
    configure_utf8_console()
    parser = argparse.ArgumentParser(description="Send BioForge Reels v2 preview MP4 to Co-Founders Telegram")
    parser.add_argument("--video", type=Path, required=True)
    parser.add_argument("--thumb", type=Path, default=None)
    parser.add_argument("--duration", type=int, default=26)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    if not args.video.is_file():
        print(f"[ERROR] Video not found: {args.video}", file=sys.stderr)
        return 1

    token, chat_id, source = load_credentials()
    size_mb = args.video.stat().st_size / (1024 * 1024)

    caption = (
        "🎬 <b>[BioForge 릴스 v2 시사본] Remotion 키네틱 리빌드</b>\n"
        "<i>※ 공동창업자 폰 시사 전용 · SNS 자동 업로드 OFF</i>\n\n"
        "<b>기존 v1(PPT) → v2(Remotion) 바뀐 점</b>\n"
        "• 정지 슬라이드 → <b>실제 3D 전투 영상 풀폭 루프</b>\n"
        "• 10.4초 멈춤 → <b>macOS 터미널 99개 모션 자동 스캔</b>\n"
        "• X-Ray 정지컷 → <b>레이저 스캔 와이프 + 히트박스 텔레메트리</b>\n"
        "• 밋밋한 비교 → <b>Before ❌ / After ✅ 상하 동시 분할</b>\n"
        "• 무음+보고체 → <b>단어별 노랑 팝업 자막 + BGM 덕킹 + 타격 SFX</b>\n\n"
        f"📐 1080×1920 (9:16) · 30fps · {args.duration}초 · {size_mb:.1f} MB\n"
        "보시고 톤/속도/자막 크기 피드백 주시면 이 템플릿 그대로 릴스 공장으로 고정할게요!"
    )

    if args.dry_run:
        print(f"[DRY-RUN] video={args.video} ({size_mb:.2f} MB) | thumb={args.thumb} | source={source}")
        print(f"[DRY-RUN] token={'OK' if token else 'MISSING'} | chat_id={'OK' if chat_id else 'MISSING'}")
        print(caption)
        return 0

    if not token or not chat_id:
        print("[ERROR] Telegram credentials missing.", file=sys.stderr)
        return 1

    fields = [
        ("chat_id", chat_id),
        ("caption", caption),
        ("parse_mode", "HTML"),
        ("width", "1080"),
        ("height", "1920"),
        ("duration", str(args.duration)),
        ("supports_streaming", "true"),
    ]
    files = [("video", args.video.name, "video/mp4", args.video.read_bytes())]
    if args.thumb and args.thumb.is_file():
        files.append(("thumbnail", args.thumb.name, "image/jpeg", args.thumb.read_bytes()))

    body, content_type = build_multipart(fields, files)
    url = f"https://api.telegram.org/bot{token}/sendVideo"
    req = urllib.request.Request(url, data=body, headers={"Content-Type": content_type}, method="POST")

    def scrub(msg: str) -> str:
        return msg.replace(token, "<REDACTED_TOKEN>").replace(chat_id, "<REDACTED_CHAT_ID>")

    print(f"[TELEGRAM] Uploading {args.video.name} ({size_mb:.2f} MB)...")
    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            data = json.loads(resp.read().decode("utf-8", errors="replace"))
    except urllib.error.HTTPError as e:
        print(f"[ERROR] HTTP {e.code}: {scrub(e.read().decode('utf-8', errors='replace'))}", file=sys.stderr)
        return 1
    except urllib.error.URLError as e:
        print(f"[ERROR] URL error: {scrub(str(e.reason))}", file=sys.stderr)
        return 1

    if not data.get("ok"):
        print(f"[ERROR] API error: {scrub(json.dumps(data, ensure_ascii=False))}", file=sys.stderr)
        return 1

    msg_id = data.get("result", {}).get("message_id")
    print(f"[TELEGRAM OK] message_id={msg_id} | size={size_mb:.2f} MB | auto_upload=false")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
