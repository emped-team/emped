#!/usr/bin/env python3
"""EMPED 정기 납품 알림 발송기 (Gmail SMTP SSL + Telegram 자동 대체 · stdlib 전용).

자격증명은 환경변수 또는 리포지토리 외부 로컬 env 파일(~/.emped_mail.env)에서만 로드합니다.
절대 메일 주소·앱 비밀번호·토큰을 리포지토리나 로그에 평문 노출하지 않습니다.

사용 예시:
  py tools/send_delivery_report.py --dry-run
  py tools/send_delivery_report.py --id 2026-12-03-1230 --dry-run
  py tools/send_delivery_report.py --id 2026-12-03-1230
"""

from __future__ import annotations

import argparse
import html
import json
import os
import re
import smtplib
import ssl
import sys
import urllib.error
import urllib.request
import uuid
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from send_telegram_hanjum import (  # noqa: E402
    configure_utf8_console,
    load_credentials as load_telegram_credentials,
    parse_env_file,
    send_telegram_message,
)

DEFAULT_MAIL_ENV_PATHS = [
    Path.home() / ".emped_mail.env",
]
DEFAULT_BASE_URL = "https://emped-team.github.io/emped/"
DEFAULT_WIN_DOWNLOAD_URL = "https://github.com/emped-team/emped/releases/latest/download/HeroCraft-win64.zip"
DEFAULT_CLIP_URL = "https://emped-team.github.io/emped/assets/clips/v4_hero_gameplay_3s.mp4"
DEFAULT_REELS_URL = "https://emped-team.github.io/emped/assets/reels/patchnote_2026-12-07_v124.mp4"
DEFAULT_REELS_TITLE = "데일리 패치노트 릴스 (9:16 3분할 · 45~90초 자연 호흡 Hyunsu)"
DEFAULT_REELS_REL_MP4 = Path("site/assets/reels/patchnote_2026-12-07_v124.mp4")
DEFAULT_REELS_REL_THUMB = Path("site/assets/reels/patchnote_2026-12-07_v124.jpg")


def mask_email(addr: str) -> str:
    s = (addr or "").strip()
    if "@" not in s:
        return "<NONE>" if not s else s[:2] + "***"
    local, domain = s.split("@", 1)
    l_mask = (local[:2] + "***") if len(local) > 2 else (local[:1] + "***")
    parts = domain.split(".")
    d_mask = (parts[0][:2] + "***." + ".".join(parts[1:])) if len(parts) > 1 else (domain[:2] + "***")
    return f"{l_mask}@{d_mask}"


def load_mail_config(custom_env_file: Optional[Path] = None) -> Tuple[str, str, List[str], str]:
    gmail_addr = os.environ.get("GMAIL_ADDRESS", "").strip()
    gmail_pass = os.environ.get("GMAIL_APP_PASSWORD", "").strip()
    raw_recips = os.environ.get("REPORT_RECIPIENTS", "").strip()
    sources: List[str] = []

    candidates: List[Path] = []
    if custom_env_file is not None:
        candidates.append(custom_env_file)
    for p in DEFAULT_MAIL_ENV_PATHS:
        if p not in candidates:
            candidates.append(p)

    for env_path in candidates:
        if not env_path.is_file():
            continue
        parsed = parse_env_file(env_path)
        used = False
        if not gmail_addr and parsed.get("GMAIL_ADDRESS"):
            gmail_addr = parsed["GMAIL_ADDRESS"].strip()
            used = True
        if not gmail_pass and parsed.get("GMAIL_APP_PASSWORD"):
            gmail_pass = parsed["GMAIL_APP_PASSWORD"].strip()
            used = True
        if not raw_recips and parsed.get("REPORT_RECIPIENTS"):
            raw_recips = parsed["REPORT_RECIPIENTS"].strip()
            used = True
        if used or env_path.is_file():
            sources.append(str(env_path))

    recipients = [
        item.strip()
        for item in re.split(r"[,;\s]+", raw_recips)
        if item.strip() and "@" in item
    ]
    return gmail_addr, gmail_pass, recipients, (", ".join(sources) if sources else "none")


def load_delivery_entry(repo_root: Path, delivery_id: Optional[str]) -> Dict[str, Any]:
    deliveries_path = repo_root / "site" / "data" / "deliveries.json"
    if not deliveries_path.is_file():
        raise FileNotFoundError(f"deliveries.json을 찾을 수 없습니다: {deliveries_path}")
    data = json.loads(deliveries_path.read_text(encoding="utf-8"))
    entries = data.get("deliveries") or []
    if not entries:
        raise ValueError("deliveries.json에 납품 기록이 없습니다.")
    if delivery_id:
        for item in entries:
            if str(item.get("id")) == delivery_id:
                return item
        raise ValueError(f"deliveries.json에서 id='{delivery_id}' 항목을 찾지 못했습니다.")
    entries_sorted = sorted(entries, key=lambda x: str(x.get("id", "")), reverse=True)
    return entries_sorted[0]


def format_mmdd(date_str: str) -> str:
    m = re.match(r"^\d{4}-(\d{2})-(\d{2})$", (date_str or "").strip())
    if m:
        return f"{m.group(1)}/{m.group(2)}"
    return date_str or "??/??"


def normalize_site_root(base_url: str) -> str:
    root = (base_url or DEFAULT_BASE_URL).strip().rstrip("/")
    if root.endswith("/studio"):
        root = root[: -len("/studio")]
    return root + "/"


def build_messages(entry: Dict[str, Any], base_url: str) -> Dict[str, str]:
    site_root = normalize_site_root(base_url)
    rid = str(entry.get("id", ""))
    date_str = str(entry.get("date", ""))
    slot = str(entry.get("slot", ""))
    status = str(entry.get("status", "hold")).lower()
    st_kr = "통과" if status == "pass" else ("보류" if status == "hold" else "예정")
    badge_color = "#22C55E" if status == "pass" else ("#E5392D" if status == "hold" else "#64748B")

    summary = str(entry.get("summary") or entry.get("title") or "")
    auditor = str(entry.get("auditor") or "")
    commit_sha = str(entry.get("commit") or "")

    rel_report = str(entry.get("report") or f"./reports/{rid}/").lstrip("./")
    report_url = rel_report if rel_report.startswith(("http://", "https://")) else (site_root + rel_report)
    calendar_url = site_root + "studio/telemetry/#deliveries"
    review_url = site_root + "studio/review/"
    reels_screening_url = site_root + "studio/review/#board-reels"
    learning_url = site_root + "learning/wiki/"
    win_download_url = str(
        entry.get("windows_download_url")
        or DEFAULT_WIN_DOWNLOAD_URL
    )
    clip_url = str(entry.get("clip_url") or DEFAULT_CLIP_URL)
    reels_url = str(entry.get("reels_url") or DEFAULT_REELS_URL)
    reels_title = str(entry.get("reels_title") or DEFAULT_REELS_TITLE)

    subject = f"[BioForge × HeroCraft 납품] {format_mmdd(date_str)} {slot} · {st_kr}"

    plain_lines = [
        f"{subject}",
        f"상태: {st_kr} ({status.upper()})" + (f" | 커밋: {commit_sha}" if commit_sha else ""),
        f"요약: {summary}",
    ]
    if auditor:
        plain_lines.append(f"감사관: {auditor}")
    plain_lines.extend(
        [
            "",
            f"Windows PC 다운로드 (HeroCraft.exe · Forward+): {win_download_url}",
            f"시사 · 선정실 ↗ (39종 청음 · 모션 · VFX · HUD · 릴스): {review_url}",
            f"릴스 시사본 ({reels_title} · 9:16 Remotion v2, SNS 자동 업로드 OFF): {reels_url}",
            f"웹 릴스 시사실: {reels_screening_url}",
            f"3초 실플레이 클립: {clip_url}",
            f"보고서 바로가기: {report_url}",
            f"납품 캘린더: {calendar_url}",
            f"BioForge Intelligence (LLM Wiki): {learning_url}",
        ]
    )
    plain_body = "\n".join(plain_lines)

    auditor_html = (
        f'<p style="margin:8px 0 0;font-size:13px;color:#4C505B;">'
        f"<strong>감사관:</strong> {html.escape(auditor)}</p>"
        if auditor
        else ""
    )

    html_body = f"""<!doctype html>
<html lang="ko">
  <body style="margin:0;padding:20px;background:#F5F3EE;color:#14151A;font-family:'Pretendard','Malgun Gothic',sans-serif;">
    <div style="max-width:560px;margin:0 auto;background:#FAF8F4;border:1px solid #14151A;border-top:4px solid #E5392D;padding:20px;">
      <div style="display:inline-block;padding:4px 10px;background:#121318;color:#FFFFFF;font-size:12px;font-weight:700;border-left:4px solid {badge_color};">
        {html.escape(st_kr)} · {html.escape(format_mmdd(date_str))} {html.escape(slot)} KST
      </div>
      <h2 style="margin:14px 0 8px;font-size:19px;line-height:1.35;color:#14151A;">{html.escape(summary)}</h2>
      {auditor_html}
      <p style="margin:10px 0 0;font-size:12px;color:#4C505B;">
        <strong>동봉 릴스 v2:</strong> {html.escape(reels_title)} <em>(시사 전용 · SNS 자동 업로드 OFF)</em>
      </p>
      <div style="margin-top:16px;">
        <a href="{html.escape(win_download_url)}" style="display:inline-block;padding:11px 18px;background:#E5392D;color:#FFFFFF;text-decoration:none;font-weight:700;font-size:14px;border-radius:2px;margin-right:8px;margin-bottom:8px;">Windows PC 다운로드 (.exe) ↓</a>
        <a href="{html.escape(review_url)}" style="display:inline-block;padding:10px 16px;background:#1D4ED8;color:#FFFFFF;text-decoration:none;font-weight:700;font-size:14px;border:1px solid #1D4ED8;border-radius:2px;margin-right:8px;margin-bottom:8px;">시사 · 선정실 ↗</a>
        <a href="{html.escape(reels_url)}" style="display:inline-block;padding:10px 16px;background:#14151A;color:#FACC15;text-decoration:none;font-weight:700;font-size:14px;border:1px solid #14151A;border-radius:2px;margin-right:8px;margin-bottom:8px;">릴스 시사본 ▶</a>
        <a href="{html.escape(clip_url)}" style="display:inline-block;padding:10px 16px;background:#FAF8F4;color:#14151A;text-decoration:none;font-weight:700;font-size:14px;border:1px solid #14151A;border-radius:2px;margin-right:8px;margin-bottom:8px;">3초 실플레이 클립 ▶</a>
        <a href="{html.escape(report_url)}" style="display:inline-block;padding:10px 16px;background:#14151A;color:#FFFFFF;text-decoration:none;font-weight:700;font-size:14px;border-radius:2px;margin-right:8px;margin-bottom:8px;">보고서 보기 ↗</a>
        <a href="{html.escape(calendar_url)}" style="display:inline-block;padding:10px 16px;background:#FAF8F4;color:#14151A;text-decoration:none;font-weight:700;font-size:14px;border:1px solid #14151A;border-radius:2px;">납품 캘린더</a>
      </div>
      <p style="margin:16px 0 0;font-size:11px;color:#717582;">BIOFORGE STUDIO · HEROCRAFT · ID {html.escape(rid)} · COMMIT {html.escape(commit_sha)}</p>
    </div>
  </body>
</html>
"""

    tg_lines = [
        f"🚀 <b>{html.escape(subject)}</b>",
        f"• 요약: {html.escape(summary)}",
    ]
    if auditor:
        tg_lines.append(f"• 감사관: {html.escape(auditor)}")
    tg_lines.extend(
        [
            f'• Windows PC (.exe): <a href="{html.escape(win_download_url)}">HeroCraft-win64.zip 다운로드</a>',
            f'• 시사 · 선정실 ↗: <a href="{html.escape(review_url)}">{html.escape(review_url)}</a>',
            f'• 릴스 시사본 ▶: <a href="{html.escape(reels_url)}">{html.escape(reels_title)}</a> (자동 업로드 OFF)',
            f'• 3초 실플레이 클립: <a href="{html.escape(clip_url)}">{html.escape(clip_url)}</a>',
            f'• 보고서: <a href="{html.escape(report_url)}">{html.escape(report_url)}</a>',
            f'• 캘린더: <a href="{html.escape(calendar_url)}">{html.escape(calendar_url)}</a>',
            f'• BioForge Intelligence: <a href="{html.escape(learning_url)}">{html.escape(learning_url)}</a>',
        ]
    )
    telegram_html = "\n".join(tg_lines)

    reels_caption = (
        f"🎬 <b>[BioForge 납품 릴스 v2 시사본] {html.escape(format_mmdd(date_str))} {html.escape(slot)} KST</b>\n"
        f"<i>※ 공동창업자 폰 시사 전용 · 외부 SNS 자동 업로드 OFF (auto_upload=false)</i>\n\n"
        f"• 제목: <b>{html.escape(reels_title)}</b>\n"
        f"• 웹 시사실: {html.escape(reels_screening_url)}\n"
        f"• 납품 ID: <code>{html.escape(rid)}</code>"
    )

    return {
        "subject": subject,
        "plain": plain_body,
        "html": html_body,
        "telegram_html": telegram_html,
        "reels_caption": reels_caption,
        "report_url": report_url,
        "review_url": review_url,
        "calendar_url": calendar_url,
        "clip_url": clip_url,
        "reels_url": reels_url,
        "reels_title": reels_title,
    }


def _build_multipart(
    fields: List[Tuple[str, str]],
    files: List[Tuple[str, str, str, bytes]],
) -> Tuple[bytes, str]:
    boundary = f"----BioForgeDeliveryReels{uuid.uuid4().hex}"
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


def resolve_reels_local_files(
    repo_root: Path,
    entry: Dict[str, Any],
    override_video: Optional[Path] = None,
) -> Tuple[Path, Optional[Path]]:
    if override_video is not None:
        video_path = override_video if override_video.is_absolute() else (repo_root / override_video)
    elif entry.get("reels_local_path"):
        raw = Path(str(entry["reels_local_path"]))
        video_path = raw if raw.is_absolute() else (repo_root / raw)
    else:
        video_path = repo_root / DEFAULT_REELS_REL_MP4

    thumb_candidate = video_path.with_suffix(".jpg")
    if not thumb_candidate.is_file():
        fallback_thumb = repo_root / DEFAULT_REELS_REL_THUMB
        thumb_candidate = fallback_thumb if fallback_thumb.is_file() else None  # type: ignore[assignment]
    return video_path, thumb_candidate if (thumb_candidate and thumb_candidate.is_file()) else None


def send_telegram_reels_video(
    token: str,
    chat_id: str,
    video_path: Path,
    thumb_path: Optional[Path],
    caption: str,
    duration_sec: int = 26,
) -> Dict[str, Any]:
    fields = [
        ("chat_id", chat_id),
        ("caption", caption),
        ("parse_mode", "HTML"),
        ("width", "1080"),
        ("height", "1920"),
        ("duration", str(duration_sec)),
        ("supports_streaming", "true"),
    ]
    files = [("video", video_path.name, "video/mp4", video_path.read_bytes())]
    if thumb_path is not None and thumb_path.is_file():
        files.append(("thumbnail", thumb_path.name, "image/jpeg", thumb_path.read_bytes()))

    body, content_type = _build_multipart(fields, files)
    url = f"https://api.telegram.org/bot{token}/sendVideo"
    req = urllib.request.Request(url, data=body, headers={"Content-Type": content_type}, method="POST")

    def scrub(msg: str) -> str:
        return msg.replace(token, "<REDACTED_TOKEN>").replace(chat_id, "<REDACTED_CHAT_ID>")

    try:
        with urllib.request.urlopen(req, timeout=120) as resp:
            data = json.loads(resp.read().decode("utf-8", errors="replace"))
    except urllib.error.HTTPError as exc:
        detail = scrub(exc.read().decode("utf-8", errors="replace"))
        raise RuntimeError(f"Telegram sendVideo HTTP {exc.code}: {detail}") from None
    except urllib.error.URLError as exc:
        raise RuntimeError(f"Telegram sendVideo URL error: {scrub(str(exc.reason))}") from None

    if not data.get("ok"):
        raise RuntimeError(f"Telegram sendVideo API error: {scrub(json.dumps(data, ensure_ascii=False))}")
    return data


def send_gmail_ssl(
    sender: str,
    app_password: str,
    recipients: List[str],
    subject: str,
    plain_body: str,
    html_body: str,
) -> None:
    msg = MIMEMultipart("alternative")
    msg["Subject"] = subject
    msg["From"] = sender
    msg["To"] = ", ".join(recipients)
    msg.attach(MIMEText(plain_body, "plain", "utf-8"))
    msg.attach(MIMEText(html_body, "html", "utf-8"))

    context = ssl.create_default_context()
    with smtplib.SMTP_SSL("smtp.gmail.com", 465, context=context, timeout=20) as server:
        server.login(sender, app_password)
        server.sendmail(sender, recipients, msg.as_string())


def main(argv: Optional[List[str]] = None) -> int:
    configure_utf8_console()
    repo_root = Path(__file__).resolve().parent.parent

    parser = argparse.ArgumentParser(description="BioForge × HeroCraft 정기 납품 알림 발송기 (Gmail SSL + Telegram 릴스 v2 시사)")
    parser.add_argument("--id", default=None, help="납품 ID (미지정 시 최신 항목)")
    parser.add_argument("--dry-run", action="store_true", help="실발송 없이 경로 및 렌더 결과만 확인")
    parser.add_argument("--base-url", default=DEFAULT_BASE_URL, help=f"공개 사이트 루트 URL (기본: {DEFAULT_BASE_URL})")
    parser.add_argument("--env-file", type=Path, default=None, help="외부 메일 env 파일 (기본: ~/.emped_mail.env)")
    parser.add_argument("--reels-video", type=Path, default=None, help="텔레그램 시사 동봉용 9:16 릴스 MP4 경로")
    parser.add_argument("--no-reels-telegram", action="store_true", help="텔레그램 9:16 릴스 시사 동봉 비활성화")
    args = parser.parse_args(argv)

    try:
        entry = load_delivery_entry(repo_root, args.id)
    except Exception as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1

    gmail_addr, gmail_pass, recipients, mail_src = load_mail_config(args.env_file)
    tg_token, tg_chat_id, tg_src = load_telegram_credentials()
    msgs = build_messages(entry, args.base_url)
    reels_mp4, reels_thumb = resolve_reels_local_files(repo_root, entry, args.reels_video)
    reels_exists = reels_mp4.is_file()
    reels_size_mb = (reels_mp4.stat().st_size / (1024 * 1024)) if reels_exists else 0.0

    use_gmail = bool(gmail_addr and gmail_pass and recipients)
    route = "gmail-smtp" if use_gmail else "telegram-fallback"

    masked_recips = ", ".join(mask_email(r) for r in recipients) if recipients else "(none)"
    print(f"=== [BioForge Delivery Notifier] id={entry.get('id')} route={route} dry_run={args.dry_run} ===")
    print(f"Mail env source : {mail_src}")
    print(f"Sender (masked) : {mask_email(gmail_addr)}")
    print(f"Recips (masked) : {masked_recips} (count={len(recipients)})")
    print(f"Telegram creds  : token={'OK' if tg_token else 'MISSING'} | chat_id={'OK' if tg_chat_id else 'MISSING'} ({tg_src})")
    print(f"Subject         : {msgs['subject']}")
    print(f"Reels URL       : {msgs['reels_url']}")
    print(f"Reels Local MP4 : {reels_mp4} ({'OK ' + f'{reels_size_mb:.2f} MB' if reels_exists else 'MISSING'})")
    print(f"Reels Thumb     : {reels_thumb if reels_thumb else '(none)'}")
    print(f"Reels AutoSend  : {'DISABLED (--no-reels-telegram)' if args.no_reels_telegram else 'ENABLED (Telegram sendVideo 1080x1920, auto_upload=false)'}")
    print(f"Clip URL        : {msgs['clip_url']}")
    print(f"Review Studio   : {msgs['review_url']}")
    print(f"Report URL      : {msgs['report_url']}")
    print(f"Calendar URL    : {msgs['calendar_url']}")

    if args.dry_run:
        print("--- Preview ---")
        print(msgs["telegram_html"] if route == "telegram-fallback" else msgs["plain"])
        print("--- Telegram Reels v2 Caption Preview ---")
        print(msgs["reels_caption"])
        print("=== DRY-RUN OK (EXIT=0) ===")
        return 0

    if use_gmail:
        try:
            send_gmail_ssl(gmail_addr, gmail_pass, recipients, msgs["subject"], msgs["plain"], msgs["html"])
            print(f"[OK] Gmail SMTP sent to {len(recipients)} recipient(s).")
        except Exception as exc:
            print(f"[ERROR] Gmail SMTP failed: {exc}", file=sys.stderr)
            return 1
    else:
        if not tg_token or not tg_chat_id:
            print(
                "[ERROR] Gmail 미설정 상태이며 Telegram 자격증명도 찾을 수 없습니다.",
                file=sys.stderr,
            )
            return 1
        try:
            resp = send_telegram_message(tg_token, tg_chat_id, msgs["telegram_html"], parse_mode="HTML")
            msg_id = (resp.get("result") or {}).get("message_id", "unknown")
            print(f"[OK] Telegram fallback sent (ok={resp.get('ok')}, message_id={msg_id}, src={tg_src}).")
        except Exception as exc:
            print(f"[ERROR] Telegram fallback failed: {exc}", file=sys.stderr)
            return 1

    if not args.no_reels_telegram:
        if not reels_exists:
            print(f"[WARN] Reels local MP4 missing, skipping Telegram sendVideo: {reels_mp4}", file=sys.stderr)
        elif not tg_token or not tg_chat_id:
            print("[WARN] Telegram credentials missing, skipping Reels sendVideo preview.", file=sys.stderr)
        else:
            try:
                v_resp = send_telegram_reels_video(
                    token=tg_token,
                    chat_id=tg_chat_id,
                    video_path=reels_mp4,
                    thumb_path=reels_thumb,
                    caption=msgs["reels_caption"],
                )
                v_msg_id = (v_resp.get("result") or {}).get("message_id", "unknown")
                print(
                    f"[OK] Telegram Reels v2 sendVideo sent (message_id={v_msg_id}, "
                    f"size={reels_size_mb:.2f} MB, 1080x1920, auto_upload=false)."
                )
            except Exception as exc:
                print(f"[ERROR] Telegram Reels v2 sendVideo failed: {exc}", file=sys.stderr)
                return 1

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
