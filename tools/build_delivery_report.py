#!/usr/bin/env python3
"""BioForge × HeroCraft 납품 보고서 슬라이드 HTML 생성기 (Python 표준 라이브러리 전용).

입력: site/reports/<id>/report.json
출력: site/reports/<id>/index.html

보안 가드:
  - /studio/는 공개 페이지이므로 이메일 주소(@), 로컬 사용자 경로, 토큰 패턴이
    포함되면 빌드를 즉시 실패(EXIT=1)시켜 개인정보 유출을 차단합니다.
"""

from __future__ import annotations

import argparse
import html
import json
import re
import sys
from pathlib import Path
from typing import Any, Dict, List


EMAIL_RE = re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")
LOCAL_USER_PATH_RE = re.compile(r"[A-Za-z]:\\Users\\|/Users/", re.IGNORECASE)
SECRET_KEY_RE = re.compile(r"(TELEGRAM_BOT_TOKEN|GMAIL_APP_PASSWORD|ANTIGRAVITY_CSRF_TOKEN)\s*=", re.IGNORECASE)

DEFAULT_KEY_CARDS = [
    ("C", "약공격 / 연타 콤보 (C→C→C)"),
    ("X", "강공격 / 홀드 가드브레이크"),
    ("X+C", "전방 180° 가드 · 반격"),
    ("V", "점프 · 착지 직전 낙법"),
    ("Z+C", "조준 약기술 · 견제"),
    ("Z+X", "조준 강기술 · 띄우기/특수"),
    ("방향 2연타", "대시 (D+C / D+X 연계)"),
]

EDITORIAL_SLIDE_CSS = """
    <style>
      /* BioForge × HeroCraft — Frontend Slides Anti-AI-Slop Editorial Refinement */
      html, body {
        overflow-x: clip;
        word-break: keep-all;
        -moz-osx-font-smoothing: grayscale;
      }
      .mono {
        font-variant-numeric: tabular-nums;
      }
      .deck-topbar {
        height: 52px;
        border-bottom: 1px solid var(--hairline-strong);
        background: rgba(245, 243, 238, 0.96);
      }
      .deck-brand {
        font-family: var(--font-display);
        font-size: 13px;
        letter-spacing: 0.05em;
      }
      .deck-back-link,
      .btn-primary,
      .btn-outline,
      .deck-step-btn,
      .deck-dot {
        transition: background-color 0.15s cubic-bezier(0.2, 0, 0, 1),
          color 0.15s cubic-bezier(0.2, 0, 0, 1),
          border-color 0.15s cubic-bezier(0.2, 0, 0, 1),
          transform 0.14s cubic-bezier(0.2, 0, 0, 1);
      }
      .deck-back-link:focus-visible,
      .btn-primary:focus-visible,
      .btn-outline:focus-visible,
      .deck-step-btn:focus-visible,
      .deck-dot:focus-visible {
        outline: 2px solid var(--vermilion);
        outline-offset: 2px;
      }
      .btn-primary:not(:disabled):active,
      .btn-outline:not(:disabled):active,
      .deck-step-btn:not(:disabled):active {
        transform: scale(0.97);
      }
      .slide {
        padding: 68px 20px 68px;
      }
      .slide-inner {
        max-width: 1080px;
        gap: 18px;
      }
      .slide-title {
        font-size: clamp(24px, 4.2vw, 40px);
        line-height: 1.16;
        letter-spacing: -0.028em;
        text-wrap: balance;
      }
      .cover-card {
        background: var(--paper-card);
        color: var(--ink);
        border: 1px solid var(--ink);
        border-top: 3px solid var(--vermilion);
        border-left: 1px solid var(--ink);
        border-radius: 2px;
        padding: clamp(24px, 4.5vw, 44px);
        gap: 18px;
        box-shadow: 0 1px 2px rgba(20, 21, 26, 0.05), 0 16px 36px rgba(20, 21, 26, 0.07);
      }
      .cover-id {
        color: var(--ink-soft);
        font-weight: 600;
      }
      .verdict-badge {
        background: var(--obsidian);
        color: #FFFFFF;
        border-width: 1px;
        font-size: 12px;
        padding: 5px 12px;
      }
      .cover-title {
        color: var(--ink);
        font-size: clamp(26px, 5vw, 44px);
        line-height: 1.14;
        letter-spacing: -0.03em;
        text-wrap: balance;
      }
      .cover-summary {
        color: var(--ink-muted);
        font-size: clamp(15px, 2.2vw, 18px);
        line-height: 1.62;
        max-width: 66ch;
        text-wrap: pretty;
      }
      .cover-meta-row {
        padding-top: 14px;
        border-top: 1px solid var(--hairline);
        color: var(--ink-muted);
      }
      .meta-chip {
        background: var(--paper);
        border: 1px solid var(--hairline-strong);
        color: var(--ink);
        font-weight: 600;
      }
      .change-card,
      .showcase-card {
        border: 1px solid var(--hairline-strong);
        box-shadow: 0 1px 2px rgba(20, 21, 26, 0.04);
      }
      .slide-dark .showcase-card {
        border-color: var(--obsidian-border);
      }
      .video-pane {
        outline: 1px solid oklch(0 0 0 / 0.1);
        outline-offset: -1px;
      }
      .slide-dark .video-pane {
        outline-color: oklch(1 0 0 / 0.1);
      }
      .key-card {
        border: 1px solid var(--hairline-strong);
        box-shadow: none;
        padding: 12px 14px;
        gap: 6px;
      }
      .gate-row {
        padding: 12px 16px;
        border-left: 2px solid var(--obsidian-border);
      }
      .gate-row.is-pass {
        border-left-color: var(--led-pass);
      }
      .gate-row.is-fail {
        border-left-color: var(--vermilion);
      }
      @media (prefers-reduced-motion: no-preference) {
        @keyframes bioforgeSlideIn {
          from { opacity: 0; transform: translateY(10px); }
          to { opacity: 1; transform: translateY(0); }
        }
        .slide-inner > * {
          animation: bioforgeSlideIn 0.28s cubic-bezier(0.2, 0, 0, 1) both;
        }
        .slide-inner > *:nth-child(2) { animation-delay: 45ms; }
        .slide-inner > *:nth-child(3) { animation-delay: 90ms; }
        .slide-inner > *:nth-child(4) { animation-delay: 135ms; }
      }
      .cover-layout {
        display: grid;
        grid-template-columns: minmax(0, 1.15fr) minmax(0, 0.85fr);
        gap: 22px;
        align-items: center;
      }
      .cover-copy-col {
        display: flex;
        flex-direction: column;
        gap: 14px;
        min-width: 0;
      }
      .cover-clip-card {
        display: flex;
        flex-direction: column;
        gap: 6px;
        min-width: 0;
      }
      .cover-clip-caption {
        margin: 0;
        font-size: 11.5px;
        line-height: 1.45;
        color: var(--ink-soft);
      }
      @media (max-width: 860px) {
        .cover-layout {
          grid-template-columns: minmax(0, 1fr);
          gap: 16px;
        }
      }
      @media (prefers-reduced-motion: reduce) {
        .slide-inner > * { animation: none; }
        .deck-back-link, .btn-primary, .btn-outline, .deck-step-btn, .deck-dot { transition: none; }
      }
    </style>"""


def configure_utf8_console() -> None:
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def esc(value: Any) -> str:
    return html.escape(str(value or ""), quote=True)


def check_no_pii(raw_text: str, source_path: Path) -> None:
    if EMAIL_RE.search(raw_text):
        raise ValueError(f"보안 차단: {source_path}에 이메일 주소(@) 패턴이 포함되어 있습니다.")
    if LOCAL_USER_PATH_RE.search(raw_text):
        raise ValueError(f"보안 차단: {source_path}에 로컬 사용자 경로가 포함되어 있습니다.")
    if SECRET_KEY_RE.search(raw_text):
        raise ValueError(f"보안 차단: {source_path}에 비밀 환경변수 패턴이 포함되어 있습니다.")


DEFAULT_HERO_CLIP_MP4 = "../../assets/clips/v4_hero_gameplay_3s.mp4"
DEFAULT_HERO_CLIP_POSTER = "../../assets/clips/v4_hero_gameplay_3s.jpg"


def render_video_pane(
    media_stem: str,
    label: str,
    is_after: bool = False,
    mp4_url: str | None = None,
    poster_url: str | None = None,
) -> str:
    cls = "video-pane-label mono is-after" if is_after else "video-pane-label mono"
    mp4 = esc(mp4_url) if mp4_url else f"./media/{esc(media_stem)}.mp4"
    poster = esc(poster_url) if poster_url else f"./media/{esc(media_stem)}.jpg"
    return (
        f'<div class="video-pane">'
        f'<span class="{cls}">{esc(label)}</span>'
        f'<video autoplay muted loop playsinline preload="metadata" poster="{poster}">'
        f'<source src="{mp4}" type="video/mp4" />'
        f"</video>"
        f'<div class="video-placeholder mono" hidden>'
        f"<span>영상은 배포본에서 재생</span>"
        f"<span>{esc(media_stem)}.mp4</span>"
        f"</div>"
        f"</div>"
    )


def render_hero_clip_pane(hero_clip_cfg: Any) -> str:
    if hero_clip_cfg is False:
        return ""
    mp4_url = DEFAULT_HERO_CLIP_MP4
    poster_url = DEFAULT_HERO_CLIP_POSTER
    label = "3S LIVE PLAY · VULKAN FORWARD+"
    caption = "HeroCraft v4 실플레이 3초 자동재생 루프 (Vulkan Forward+)"
    if isinstance(hero_clip_cfg, dict):
        if hero_clip_cfg.get("enabled") is False:
            return ""
        mp4_url = str(hero_clip_cfg.get("src") or mp4_url).strip()
        poster_url = str(hero_clip_cfg.get("poster") or poster_url).strip()
        label = str(hero_clip_cfg.get("label") or label).strip()
        caption = str(hero_clip_cfg.get("caption") or caption).strip()
    elif isinstance(hero_clip_cfg, str) and hero_clip_cfg.strip():
        mp4_url = hero_clip_cfg.strip()
        if mp4_url.endswith(".mp4"):
            poster_url = mp4_url[:-4] + ".jpg"
    stem = Path(mp4_url).stem or "v4_hero_gameplay_3s"
    pane_html = render_video_pane(stem, label, True, mp4_url=mp4_url, poster_url=poster_url)
    cap_html = f'<p class="cover-clip-caption mono">{esc(caption)}</p>' if caption else ""
    return f'<div class="cover-clip-card">{pane_html}{cap_html}</div>'


def render_changes_slide(changes: List[Dict[str, Any]]) -> str:
    cards: List[str] = []
    for idx, item in enumerate(changes[:3], start=1):
        title = item.get("title", f"변경 #{idx}")
        tag = item.get("tag", f"0{idx}")
        caption = item.get("caption", "")
        before_stem = str(item.get("before_media") or "").strip()
        after_stem = str(item.get("after_media") or "").strip()
        before_note = str(item.get("before_note") or "").strip()

        if before_stem and after_stem:
            split_html = (
                '<div class="split-videos">'
                + render_video_pane(before_stem, "BEFORE", False)
                + render_video_pane(after_stem, "AFTER", True)
                + "</div>"
            )
        else:
            stem = after_stem or before_stem
            split_html = (
                '<div class="split-videos is-single">'
                + render_video_pane(stem, "AFTER", True)
                + "</div>"
            )

        note_html = f'<p class="before-note mono">이전: {esc(before_note)}</p>' if before_note else ""
        cards.append(
            f'<article class="change-card">'
            f'<div class="card-head"><span>{esc(title)}</span><span class="card-tag mono">{esc(tag)}</span></div>'
            f"{split_html}"
            f'<p class="card-caption">{esc(caption)}</p>'
            f"{note_html}"
            f"</article>"
        )
    return "\n".join(cards)


def render_showcase_slide(items: List[Dict[str, Any]]) -> str:
    cards: List[str] = []
    for item in items[:3]:
        body_name = item.get("body", "")
        move_name = item.get("move", "")
        media_stem = str(item.get("media") or "").strip()
        caption = item.get("caption", "")
        cards.append(
            f'<article class="showcase-card">'
            f'<div class="card-head"><span>{esc(body_name)}</span><span class="card-tag mono">{esc(move_name)}</span></div>'
            f'<div class="split-videos is-single">{render_video_pane(media_stem, "LOOP 30FPS", True)}</div>'
            f'<p class="card-caption">{esc(caption)}</p>'
            f"</article>"
        )
    return "\n".join(cards)


def render_gates_slide(gates: List[Dict[str, Any]], auditor: Dict[str, Any]) -> str:
    rows: List[str] = []
    for idx, g in enumerate(gates[:5], start=1):
        st = str(g.get("status", "pending")).lower()
        if st == "pass":
            cls, icon = "is-pass", "✓"
        elif st in ("fail", "hold", "warn"):
            cls, icon = "is-fail", "✗"
        else:
            cls, icon = "is-pending", "—"
        rows.append(
            f'<div class="gate-row {cls}">'
            f'<span class="gate-icon mono" aria-hidden="true">{icon}</span>'
            f'<div class="gate-body">'
            f'<div class="gate-name">{idx}. {esc(g.get("name", ""))}</div>'
            f'<div class="gate-note">{esc(g.get("note", ""))}</div>'
            f"</div>"
            f"</div>"
        )
    verdict = str(auditor.get("verdict", "HOLD")).upper()
    aud_model = str(auditor.get("model_label") or "CARBON HIGH AUDITOR").upper()
    aud_cls = "is-pass" if verdict == "APPROVE" else "is-hold"
    aud_line = auditor.get("one_line", "감사관 판정 기록 없음")
    aud_html = (
        f'<div class="auditor-box {aud_cls}">'
        f'<div class="auditor-label mono">{esc(aud_model)} VERDICT // {esc(verdict)}</div>'
        f'<p class="auditor-line">{esc(aud_line)}</p>'
        f"</div>"
    )
    return f'<div class="gates-list">{"".join(rows)}</div>\n{aud_html}'


def render_report_html(report: Dict[str, Any]) -> str:
    rid = str(report.get("id", ""))
    date_str = str(report.get("date", ""))
    slot = str(report.get("slot", ""))
    status = str(report.get("status", "hold")).lower()
    st_cls = "is-pass" if status == "pass" else ("is-hold" if status == "hold" else "is-planned")
    st_label = "통과 · PASS" if status == "pass" else ("보류 · HOLD" if status == "hold" else "예정 · PLANNED")

    title = str(report.get("title", f"HeroCraft 납품 보고서 {rid}"))
    summary = str(report.get("summary", ""))
    commit_sha = str(report.get("commit", ""))
    generated_at = str(report.get("generated_at", ""))
    win_download_url = str(
        report.get(
            "windows_download_url",
            "https://github.com/emped-team/emped/releases/latest/download/HeroCraft-win64.zip",
        )
    )
    play_url = str(report.get("play_url", "https://emped-team.github.io/emped/preview/"))
    hero_clip_html = render_hero_clip_pane(report.get("hero_clip_3s"))
    cover_cta_html = (
        f'<div class="cta-row" style="margin-top:14px;">'
        f'<a class="btn-primary" href="{esc(win_download_url)}" target="_blank" rel="noopener">Windows PC 다운로드 (HeroCraft.exe · Forward+) ↓</a>'
        f'<a class="btn-outline" href="{esc(play_url)}" target="_blank" rel="noopener">웹 빠른 확인 (Preview) ↗</a>'
        f"</div>"
    )

    changes = report.get("changes") or []
    showcase = report.get("showcase") or []
    gates = report.get("gates") or []
    auditor = report.get("auditor") or {}
    mobile_pad_note = str(
        report.get(
            "mobile_pad_note",
            "모바일 접속 시 좌측 가상 조이스틱 + 우측 C/X/V/Z 격투 패드가 자동 표시됩니다.",
        )
    )
    remaining = (report.get("remaining") or [])[:3]
    next_preview = str(report.get("next_preview", "다음 정기 납품에서 잔여 항목 보강 예정"))

    key_cards_html = "\n".join(
        f'<div class="key-card"><span class="key-cap mono">{esc(k)}</span><span class="key-desc">{esc(v)}</span></div>'
        for k, v in DEFAULT_KEY_CARDS
    )
    remaining_html = "\n".join(
        f'<li class="next-item">{esc(line)}</li>' for line in remaining
    ) or '<li class="next-item">현재 기록된 잔여 결함이 없습니다.</li>'

    dots_html = "\n".join(
        f'<button type="button" class="deck-dot{" is-active" if i == 0 else ""}" aria-label="{i + 1}번 슬라이드"></button>'
        for i in range(6)
    )

    return f"""<!doctype html>
<html lang="ko">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>BioForge · HeroCraft 납품 보고서 · {esc(date_str)} {esc(slot)}</title>
    <meta name="theme-color" content="#F5F3EE" />
    <link rel="preconnect" href="https://cdn.jsdelivr.net" crossorigin />
    <link rel="preconnect" href="https://fonts.googleapis.com" />
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin />
    <link
      rel="stylesheet"
      href="https://cdn.jsdelivr.net/gh/orioncactus/pretendard@v1.3.9/dist/web/variable/pretendardvariable.min.css"
    />
    <link
      rel="stylesheet"
      href="https://fonts.googleapis.com/css2?family=JetBrains+Mono:wght@400;500;600;700&family=Space+Grotesk:wght@500;600;700&display=swap"
    />
    <link rel="stylesheet" href="../report.css" />{EDITORIAL_SLIDE_CSS}
  </head>
  <body>
    <header class="deck-topbar">
      <a class="deck-brand mono" href="../../#deliveries">
        <span class="deck-brand-dot" aria-hidden="true"></span>
        <span>BIOFORGE // DELIVERY</span>
      </a>
      <span class="deck-counter mono" id="deck-counter">01 / 06</span>
      <a class="deck-back-link mono" href="../../#deliveries">캘린더 ←</a>
    </header>

    <main class="deck-scroller" id="deck-scroller">
      <!-- Slide 1: Cover -->
      <section class="slide" aria-label="표지">
        <div class="slide-inner">
          <div class="cover-card">
            <div class="cover-top">
              <span class="cover-id mono">HEROCRAFT DELIVERY #{esc(rid)} · {esc(date_str)} {esc(slot)} KST</span>
              <span class="verdict-badge {st_cls} mono"><i class="led {st_cls}"></i>{st_label}</span>
            </div>
            <div class="{'cover-layout' if hero_clip_html else 'cover-copy-col'}">
              <div class="cover-copy-col">
                <h1 class="cover-title">{esc(title)}</h1>
                <p class="cover-summary">{esc(summary)}</p>
              </div>
              {hero_clip_html}
            </div>
            <div class="cover-meta-row mono">
              <span class="meta-chip">STUDIO BioForge</span>
              <span class="meta-chip">COMMIT {esc(commit_sha)}</span>
              <span class="meta-chip">SLOT {esc(slot)} KST</span>
              <span class="meta-chip">BUILT {esc(generated_at)}</span>
            </div>
            {cover_cta_html}
          </div>
          <p class="slide-lead mono">아래로 스와이프하거나 → 키로 슬라이드를 넘기세요.</p>
        </div>
      </section>

      <!-- Slide 2: Top 3 Changes (Before / After Video) -->
      <section class="slide" aria-label="핵심 변경 3장">
        <div class="slide-inner">
          <span class="slide-kicker mono">02 / CORE CHANGES (BEFORE · AFTER)</span>
          <h2 class="slide-title">핵심 변경 3장</h2>
          <div class="changes-grid">
            {render_changes_slide(changes)}
          </div>
        </div>
      </section>

      <!-- Slide 3: 3-Body Motion Showcase -->
      <section class="slide slide-dark" aria-label="모션 쇼케이스">
        <div class="slide-inner">
          <span class="slide-kicker mono">03 / 3-BODY MOTION SHOWCASE</span>
          <h2 class="slide-title">3체형 공격→피격→복귀 루프</h2>
          <div class="showcase-grid">
            {render_showcase_slide(showcase)}
          </div>
        </div>
      </section>

      <!-- Slide 4: 5 Gates + Independent Auditor -->
      <section class="slide slide-dark" aria-label="납품 관문 현황">
        <div class="slide-inner">
          <span class="slide-kicker mono">04 / 5-GATE CHECK &amp; INDEPENDENT AUDITOR</span>
          <h2 class="slide-title">납품 관문 5개 현황</h2>
          {render_gates_slide(gates, auditor)}
        </div>
      </section>

      <!-- Slide 5: 3-Minute Test Guide -->
      <section class="slide" aria-label="3분 테스트 가이드">
        <div class="slide-inner">
          <span class="slide-kicker mono">05 / 3-MIN QUICK TEST</span>
          <h2 class="slide-title">3분 테스트 가이드</h2>
          <div class="key-grid">
            {key_cards_html}
          </div>
          <div class="mobile-pad-note">{esc(mobile_pad_note)}</div>
          <div class="cta-row">
            <a class="btn-primary" href="{esc(win_download_url)}" target="_blank" rel="noopener">Windows PC 다운로드 (HeroCraft.exe) ↓</a>
            <a class="btn-outline" href="{esc(play_url)}" target="_blank" rel="noopener">웹 빠른 확인 (Preview) ↗</a>
            <a class="btn-outline" href="../../#deliveries">납품 캘린더로</a>
          </div>
        </div>
      </section>

      <!-- Slide 6: Remaining Issues & Next Delivery -->
      <section class="slide slide-dark" aria-label="남은 문제와 다음 납품 예고">
        <div class="slide-inner">
          <span class="slide-kicker mono">06 / REMAINING &amp; NEXT SLOT</span>
          <h2 class="slide-title">남은 문제 · 다음 납품 예고</h2>
          <ul class="next-list">
            {remaining_html}
          </ul>
          <div class="next-slot-box mono">NEXT // {esc(next_preview)}</div>
          <div class="cta-row">
            <a class="btn-primary" href="{esc(win_download_url)}" target="_blank" rel="noopener">Windows PC 다운로드 (HeroCraft.exe) ↓</a>
            <a class="btn-outline" href="../../#deliveries">납품 캘린더로 돌아가기 ←</a>
          </div>
        </div>
      </section>
    </main>

    <footer class="deck-footer-nav">
      <button type="button" class="deck-step-btn mono" id="deck-prev">◀ 이전</button>
      <div class="deck-dots" role="tablist" aria-label="슬라이드 이동">
        {dots_html}
      </div>
      <button type="button" class="deck-step-btn mono" id="deck-next">다음 ▶</button>
    </footer>

    <script src="../report.js"></script>
    <script>
      (() => {{
        const mq = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)');
        if (!mq) return;
        const applyReducedMotion = () => {{
          document.querySelectorAll('.video-pane video').forEach((v) => {{
            if (mq.matches) {{
              v.removeAttribute('autoplay');
              v.controls = true;
              try {{ v.pause(); }} catch (_) {{}}
            }}
          }});
        }};
        document.querySelectorAll('.video-pane video').forEach((v) => {{
          v.addEventListener('pointerdown', () => {{ v.dataset.userPlayed = '1'; }});
          v.addEventListener('keydown', () => {{ v.dataset.userPlayed = '1'; }});
          v.addEventListener('play', () => {{
            if (mq.matches && v.dataset.userPlayed !== '1') {{
              try {{ v.pause(); }} catch (_) {{}}
            }}
          }});
        }});
        applyReducedMotion();
        if (typeof mq.addEventListener === 'function') {{
          mq.addEventListener('change', applyReducedMotion);
        }}
      }})();
    </script>
  </body>
</html>
"""


def build_report(repo_root: Path, delivery_id: str) -> Path:
    report_dir = repo_root / "site" / "reports" / delivery_id
    json_path = report_dir / "report.json"
    if not json_path.is_file():
        raise FileNotFoundError(f"report.json을 찾을 수 없습니다: {json_path}")

    raw_text = json_path.read_text(encoding="utf-8")
    check_no_pii(raw_text, json_path)
    data = json.loads(raw_text)

    out_html = render_report_html(data)
    check_no_pii(out_html, report_dir / "index.html")
    out_path = report_dir / "index.html"
    out_path.write_text(out_html, encoding="utf-8")
    return out_path


def main(argv: List[str] | None = None) -> int:
    configure_utf8_console()
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description="BioForge × HeroCraft 납품 보고서 슬라이드 HTML 생성기")
    parser.add_argument("--id", required=True, help="납품 ID (예: 2026-12-03-1230)")
    parser.add_argument("--repo-root", type=Path, default=repo_root)
    args = parser.parse_args(argv)

    try:
        out_path = build_report(args.repo_root.resolve(), args.id)
    except Exception as exc:
        print(f"[ERROR] {exc}", file=sys.stderr)
        return 1

    print(f"[OK] Built delivery report: {out_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
