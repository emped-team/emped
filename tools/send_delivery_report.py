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
DEFAULT_BASE_URL = "https://emped-team.github.io/emped/studio/"
DEFAULT_WIN_DOWNLOAD_URL = "https://github.com/emped-team/emped/releases/latest/download/HeroCraft-win64.zip"
DEFAULT_CLIP_URL = "https://emped-team.github.io/emped/assets/clips/v4_hero_gameplay_3s.mp4"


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


def build_messages(entry: Dict[str, Any], base_url: str) -> Dict[str, str]:
    base = base_url.rstrip("/") + "/"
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
    report_url = base + rel_report
    calendar_url = base + "#deliveries"
    win_download_url = str(
        entry.get("windows_download_url")
        or DEFAULT_WIN_DOWNLOAD_URL
    )
    clip_url = str(entry.get("clip_url") or DEFAULT_CLIP_URL)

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
            f"3초 실플레이 클립: {clip_url}",
            f"보고서 바로가기: {report_url}",
            f"납품 캘린더: {calendar_url}",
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
      <div style="margin-top:18px;">
        <a href="{html.escape(win_download_url)}" style="display:inline-block;padding:11px 18px;background:#E5392D;color:#FFFFFF;text-decoration:none;font-weight:700;font-size:14px;border-radius:2px;margin-right:8px;margin-bottom:8px;">Windows PC 다운로드 (.exe) ↓</a>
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
            f'• 3초 실플레이 클립: <a href="{html.escape(clip_url)}">{html.escape(clip_url)}</a>',
            f'• 보고서: <a href="{html.escape(report_url)}">{html.escape(report_url)}</a>',
            f'• 캘린더: <a href="{html.escape(calendar_url)}">{html.escape(calendar_url)}</a>',
            f'• 교육 허브(한줌 #09): <a href="{html.escape(base + "learning/")}">{html.escape(base + "learning/")}</a>',
        ]
    )
    telegram_html = "\n".join(tg_lines)

    return {
        "subject": subject,
        "plain": plain_body,
        "html": html_body,
        "telegram_html": telegram_html,
        "report_url": report_url,
        "calendar_url": calendar_url,
        "clip_url": clip_url,
    }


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

    parser = argparse.ArgumentParser(description="EMPED 정기 납품 알림 발송기 (Gmail SSL / Telegram 대체)")
    parser.add_argument("--id", default=None, help="납품 ID (미지정 시 최신 항목)")
    parser.add_argument("--dry-run", action="store_true", help="실발송 없이 경로 및 렌더 결과만 확인")
    parser.add_argument("--base-url", default=DEFAULT_BASE_URL, help=f"공개 /studio/ URL (기본: {DEFAULT_BASE_URL})")
    parser.add_argument("--env-file", type=Path, default=None, help="외부 메일 env 파일 (기본: ~/.emped_mail.env)")
    args = parser.parse_args(argv)

    try:
        entry = load_delivery_entry(repo_root, args.id)
    except Exception as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1

    gmail_addr, gmail_pass, recipients, mail_src = load_mail_config(args.env_file)
    msgs = build_messages(entry, args.base_url)

    use_gmail = bool(gmail_addr and gmail_pass and recipients)
    route = "gmail-smtp" if use_gmail else "telegram-fallback"

    masked_recips = ", ".join(mask_email(r) for r in recipients) if recipients else "(none)"
    print(f"=== [EMPED Delivery Notifier] id={entry.get('id')} route={route} dry_run={args.dry_run} ===")
    print(f"Mail env source : {mail_src}")
    print(f"Sender (masked) : {mask_email(gmail_addr)}")
    print(f"Recips (masked) : {masked_recips} (count={len(recipients)})")
    print(f"Subject         : {msgs['subject']}")
    print(f"Clip URL        : {msgs['clip_url']}")
    print(f"Report URL      : {msgs['report_url']}")
    print(f"Calendar URL    : {msgs['calendar_url']}")

    if args.dry_run:
        print("--- Preview ---")
        print(msgs["telegram_html"] if route == "telegram-fallback" else msgs["plain"])
        print("=== DRY-RUN OK (EXIT=0) ===")
        return 0

    if use_gmail:
        try:
            send_gmail_ssl(gmail_addr, gmail_pass, recipients, msgs["subject"], msgs["plain"], msgs["html"])
            print(f"[OK] Gmail SMTP sent to {len(recipients)} recipient(s).")
            return 0
        except Exception as exc:
            print(f"[ERROR] Gmail SMTP failed: {exc}", file=sys.stderr)
            return 1

    # Telegram fallback when GMAIL_ADDRESS or GMAIL_APP_PASSWORD is missing
    tg_token, tg_chat_id, tg_src = load_telegram_credentials()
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
        return 0
    except Exception as exc:
        print(f"[ERROR] Telegram fallback failed: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
