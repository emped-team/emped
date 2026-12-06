#!/usr/bin/env python3
"""BioForge x HeroCraft Naver Blog (blog.naver.com/bioforgedev) 5-Gate Daily Publisher Tool.

Implements CEO Directive 0748 (2026-12-04) 5 mandatory gates for the daily 08:30 KST
Naver Blog auto-publishing pipeline:
  Gate 1: Aside `bioforge_main` (04e0e5e8-9a80-404a-812e-a019bc6f6020) connected +
          `bioforge_lab` (`bioforgedev`) owner session verified READ-ONLY
          (immediately blocks `wjdgur2531` or logged-out state) +
          strict 1-post/day deduplication via `COMMUNITY_PR_PLAYBOOK.md` §4 & live RSS.
  Gate 2: Target date draft parsed from `docs/marketing/BLOG_DEVLOG_DRAFTS.md` with
          `Humanizer 2-Pass PASS` (score >= 85 when scored).
  Gate 3: Public safety scan == 0 hits (retired brand standalone `EMPED` == 0,
          third-party IP names == 0, PII / secrets == 0).
  Gate 4: 2~3 real existing images resolved, verified, converted to PNG/JPG in external
          bundle directory (NEVER inside repo), and representative thumbnail designated.
  Gate 5: Official Naver Blog category auto-mapped (`HeroCraft 개발일지` /
          `AI 직원 사고 모음` / `바이오인포매틱스 잡담`) + 5~10 valid `#` tags verified.

Compliance:
  - Python 3 standard library (+ optional Pillow for .webp -> .png bundle conversion).
  - Zero password storage, zero login/CAPTCHA/2FA bypass.
  - External third-party cafes are completely out of scope (0% auto-publish).

Usage:
  py tools/publish_naver_blog_daily.py --self-test
  py tools/publish_naver_blog_daily.py --check-gates --date 2026-12-04
  py tools/publish_naver_blog_daily.py --prepare-bundle --date 2026-12-04 --out-dir C:\\temp\\bundle
"""

from __future__ import annotations

import argparse
from dataclasses import asdict, dataclass, field
from datetime import datetime, timedelta, timezone
from email.utils import parsedate_to_datetime
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from typing import Any, Callable
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET


TOOLS_DIR = Path(__file__).resolve().parent
REPO_ROOT_DEFAULT = TOOLS_DIR.parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import aside_session_healthcheck as ash  # noqa: E402


KST = timezone(timedelta(hours=9))
BIOFORGE_PROFILE_KEY = "bioforge_main"
BIOFORGE_PROFILE_ID = "04e0e5e8-9a80-404a-812e-a019bc6f6020"
BIOFORGE_BLOG_ID = "bioforgedev"
BIOFORGE_BLOG_URL = f"https://blog.naver.com/{BIOFORGE_BLOG_ID}"
BIOFORGE_RSS_URL = f"https://rss.blog.naver.com/{BIOFORGE_BLOG_ID}.xml"

OFFICIAL_NAVER_CATEGORIES = (
    "HeroCraft 개발일지",
    "AI 직원 사고 모음",
    "바이오인포매틱스 잡담",
)

# Standalone retired brand regex (matches doc_guardian.py)
RETIRED_BRAND_RE = re.compile(r"(?i)(?<![A-Za-z0-9_/-])EMPED(?![A-Za-z0-9_/-])")

# Third-party IP prohibition patterns (word-boundary safe against Korean false positives like '스크롤'/'컨트롤')
THIRD_PARTY_IP_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "ONEPIECE_IP",
        re.compile(
            r"(?<![가-힣A-Za-z])(?:원피스|루피|조로|에이스|카이도우|샹크스|아카이누|아오키지|키자루|트라팔가|오니가시마|밀짚모자|보로브레스|팔재계)(?![가-힣A-Za-z])"
        ),
    ),
    (
        "NARUTO_IP",
        re.compile(
            r"(?<![가-힣A-Za-z])(?:나루토|사스케|이타치|나선환|스사노오|아카츠키|구미호|사륜안)(?![가-힣A-Za-z])"
        ),
    ),
    (
        "LOL_IP",
        re.compile(
            r"(?i)(?<![가-힣A-Za-z])(?:리그\s*오브\s*레전드|League\s+of\s+Legends|LoL|야스오|리\s*신|제드|럭스|최후의\s*숨결|용의\s*분노|소환사의\s*협곡)(?![가-힣A-Za-z])"
        ),
    ),
    (
        "LOL_SHORT_KO",
        re.compile(r"(?<![가-힣A-Za-z])롤(?=\s*(?:챔피언|균열|스킬|캐릭|콜라보|오마주|세계관|올스타))"),
    ),
    (
        "OTHER_GAME_TITLE_IP",
        re.compile(r"(?<![가-힣A-Za-z])(?:겟앰프드|로스트사가)(?![가-힣A-Za-z])"),
    ),
)

PII_SECRET_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("EMAIL_PII", re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")),
    ("PHONE_PII", re.compile(r"(?<!\d)01[016789]-?\d{3,4}-?\d{4}(?!\d)")),
    ("PERSONAL_ID_PII", re.compile(r"(?i)\b(?:wjdgur2531|wjdgur2255|wjdgu)\b")),
    ("WINDOWS_USER_PATH_PII", re.compile(r"(?i)C:\\Users\\[A-Za-z0-9._-]+")),
    ("API_TOKEN_SECRET", re.compile(r"\b(?:sk-[A-Za-z0-9]{16,}|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|AIza[0-9A-Za-z\-_]{20,})\b")),
)

# Default upgraded real-play capture overrides for specific dates when available on workstation
DATE_IMAGE_OVERRIDES: dict[str, dict[str, Path]] = {
    "2026-12-04": {
        "showcase_balanced_bodyhook.webp": Path(
            r"C:\dev\emped_videos\deliveries\2026-12-04-0730\media\filmstrip_balanced_ccc.png"
        ),
    },
    "2026-12-06": {
        "vfx_anime_after.webp": Path(
            r"C:\dev\emped\site\assets\v4_shot_01_cel_duel.jpg"
        ),
        "showcase_balanced_bodyhook.webp": Path(
            r"C:\dev\emped\site\assets\v4_shot_03_xray_lockon.jpg"
        ),
    },
}


def _configure_stdio() -> None:
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if callable(reconfigure):
            try:
                reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def today_kst_date() -> str:
    return datetime.now(KST).strftime("%Y-%m-%d")


@dataclass
class ImageSlot:
    marker_name: str
    caption: str
    source_path: str
    exists: bool
    size_bytes: int
    is_representative: bool = False
    bundle_path: str = ""
    width: int = 0
    height: int = 0


@dataclass
class BlogDraft:
    day_heading: str
    day_id: str
    recommended_date: str
    is_backlog: bool
    publish_status: str
    humanizer_raw: str
    humanizer_pass: bool
    humanizer_score: int | None
    internal_category: str
    explicit_naver_category: str
    rep_image_hint: str
    title: str
    body: str
    tags: list[str] = field(default_factory=list)
    image_markers: list[tuple[str, str]] = field(default_factory=list)


@dataclass
class GateResult:
    gate: int
    name: str
    status: str  # PASS | FAIL | SKIP_ALREADY_PUBLISHED
    summary: str
    details: dict[str, Any] = field(default_factory=dict)


@dataclass
class PipelineReport:
    checked_at_kst: str
    target_date: str
    decision: str  # READY_TO_PUBLISH | SKIP_ALREADY_PUBLISHED_TODAY | BLOCKED_GATE_FAILED
    all_content_gates_pass: bool
    already_published_today: bool
    already_published_url: str
    session_status: str
    draft_day_id: str
    draft_title: str
    mapped_category: str
    tags: list[str]
    bundle_dir: str
    gates: list[GateResult] = field(default_factory=list)


def parse_blog_drafts(drafts_path: Path) -> list[BlogDraft]:
    """Parse `docs/marketing/BLOG_DEVLOG_DRAFTS.md` into structured BlogDraft objects."""
    if not drafts_path.exists():
        return []
    text = drafts_path.read_text(encoding="utf-8", errors="replace")
    sections = re.split(r"(?m)^(?=## \[DAY\s+)", text)
    drafts: list[BlogDraft] = []

    for sec in sections:
        if not sec.startswith("## [DAY"):
            continue
        lines = sec.splitlines()
        heading = lines[0].strip()

        day_match = re.match(r"^## \[([^\]]+)\]", heading)
        bracket = day_match.group(1).strip() if day_match else heading
        day_id_m = re.match(r"^(DAY\s+\d+(?:-[A-Z])?)", bracket, re.IGNORECASE)
        day_id = day_id_m.group(1).upper() if day_id_m else bracket

        is_backlog = bool("백로그" in bracket or re.search(r"DAY\s+\d+-[A-Z]", day_id))

        publish_status = ""
        humanizer_raw = ""
        internal_category = ""
        explicit_naver_category = ""
        recommended_date = ""
        rep_image_hint = ""
        meta_tags: list[str] = []

        for line in lines[1:]:
            if line.startswith("### "):
                break
            m_pub = re.search(r"\*\*발행 상태:\*\*\s*`([^`]+)`", line)
            if m_pub:
                publish_status = m_pub.group(1).strip()

            m_hum = re.search(r"\*\*Humanizer\s+2-Pass\s+검수:\*\*\s*`([^`]+)`", line)
            if m_hum:
                humanizer_raw = m_hum.group(1).strip()

            m_ncat = re.search(r"\*\*네이버\s*블로그\s*카테고리:\*\*\s*`([^`]+)`", line)
            if m_ncat:
                explicit_naver_category = m_ncat.group(1).strip()

            m_cat = re.search(r"\*\*카테고리\s*/\s*권장일:\*\*\s*`([^`]+)`\s*·\s*`(\d{4}-\d{2}-\d{2})`", line)
            if m_cat:
                internal_category = m_cat.group(1).strip()
                recommended_date = m_cat.group(2).strip()

            m_rep = re.search(r"\*\*대표\s*이미지\s*위치:\*\*\s*`([^`]+)`", line)
            if m_rep:
                rep_image_hint = m_rep.group(1).strip()

            m_tags = re.search(r"\*\*네이버\s*태그[^:]*:\*\*\s*`([^`]+)`", line)
            if m_tags:
                meta_tags = [t.strip() for t in re.findall(r"#[^\s#]+", m_tags.group(1))]

        if not recommended_date:
            m_hd = re.search(r"(\d{4}-\d{2}-\d{2})", bracket)
            if m_hd:
                recommended_date = m_hd.group(1)

        # Extract fenced ```text ... ``` block
        fence_m = re.search(r"```text\s*\r?\n(.*?)\r?\n```", sec, re.DOTALL)
        raw_block = fence_m.group(1) if fence_m else ""
        block_lines = raw_block.splitlines()

        title = ""
        body_lines: list[str] = []
        block_tags: list[str] = []
        for idx, bl in enumerate(block_lines):
            stripped = bl.strip()
            if idx == 0 and stripped.startswith("제목:"):
                title = stripped[len("제목:") :].strip()
                continue
            if idx == len(block_lines) - 1 and stripped.startswith("#") and len(re.findall(r"#[^\s#]+", stripped)) >= 3:
                block_tags = [t.strip() for t in re.findall(r"#[^\s#]+", stripped)]
                continue
            body_lines.append(bl)

        body = "\n".join(body_lines).strip()
        tags = meta_tags if meta_tags else block_tags

        # Parse [이미지: filename — caption] or [이미지: filename (caption)]
        image_markers: list[tuple[str, str]] = []
        for im in re.finditer(r"\[이미지:\s*([^\s\]—\-()]+)\s*(?:[—\-–]\s*(.+?)|\((.+?)\))?\]", body):
            fname = im.group(1).strip()
            cap = (im.group(2) or im.group(3) or "").strip()
            image_markers.append((fname, cap))

        hum_upper = humanizer_raw.upper()
        hum_pass = "PASS" in hum_upper and "FAIL" not in hum_upper
        score_m = re.search(r"(\d{1,3})\s*(?:/\s*100|점)", humanizer_raw)
        hum_score = int(score_m.group(1)) if score_m else None

        drafts.append(
            BlogDraft(
                day_heading=heading,
                day_id=day_id,
                recommended_date=recommended_date,
                is_backlog=is_backlog,
                publish_status=publish_status,
                humanizer_raw=humanizer_raw,
                humanizer_pass=hum_pass,
                humanizer_score=hum_score,
                internal_category=internal_category,
                explicit_naver_category=explicit_naver_category,
                rep_image_hint=rep_image_hint,
                title=title,
                body=body,
                tags=tags,
                image_markers=image_markers,
            )
        )

    return drafts


def select_draft_for_date(drafts: list[BlogDraft], target_date: str) -> BlogDraft | None:
    matches = [d for d in drafts if d.recommended_date == target_date]
    if not matches:
        return None
    primary = [d for d in matches if not d.is_backlog]
    return primary[0] if primary else matches[0]


def check_playbook_published_on_date(playbook_path: Path, target_date: str) -> list[dict[str, str]]:
    """Inspect `COMMUNITY_PR_PLAYBOOK.md` §4 for already published bioforgedev blog rows."""
    found: list[dict[str, str]] = []
    if not playbook_path.exists():
        return found
    text = playbook_path.read_text(encoding="utf-8", errors="replace")
    sec4_idx = text.find("## 4.")
    if sec4_idx == -1:
        return found
    sec4 = text[sec4_idx:]
    next_sec = re.search(r"(?m)^## \d+\.", sec4[5:])
    if next_sec:
        sec4 = sec4[: 5 + next_sec.start()]

    for line in sec4.splitlines():
        s = line.strip()
        if not s.startswith("|") or target_date not in s:
            continue
        url_m = re.search(r"https://blog\.naver\.com/bioforgedev/\d+", s)
        if url_m:
            found.append({"source": "COMMUNITY_PR_PLAYBOOK_S4", "date": target_date, "url": url_m.group(0)})
    return found


def fetch_rss_published_on_date(
    target_date: str,
    rss_url: str = BIOFORGE_RSS_URL,
    timeout_sec: int = 12,
    fetcher: Callable[[str, int], str] | None = None,
) -> tuple[list[dict[str, str]], str | None]:
    """Fetch live Naver Blog RSS and find items published on `target_date` (KST)."""
    try:
        if fetcher is not None:
            xml_text = fetcher(rss_url, timeout_sec)
        else:
            req = urllib.request.Request(
                rss_url,
                headers={"User-Agent": "BioForge-Blog-Gate/1.0 (+https://blog.naver.com/bioforgedev)"},
            )
            with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
                xml_text = resp.read().decode("utf-8", errors="replace")
        root = ET.fromstring(xml_text)
    except (OSError, urllib.error.URLError, ET.ParseError, ValueError) as exc:
        return [], f"RSS_FETCH_ERROR: {exc}"

    matches: list[dict[str, str]] = []
    for item in root.findall(".//item"):
        title = (item.findtext("title") or "").strip()
        raw_link = (item.findtext("link") or "").strip()
        pub_raw = (item.findtext("pubDate") or "").strip()
        if not pub_raw:
            continue
        try:
            dt = parsedate_to_datetime(pub_raw)
            if dt.tzinfo is None:
                dt = dt.replace(tzinfo=KST)
            pub_date_kst = dt.astimezone(KST).strftime("%Y-%m-%d")
        except (TypeError, ValueError):
            continue
        if pub_date_kst == target_date:
            clean_link = raw_link.split("?", 1)[0]
            matches.append(
                {
                    "source": "NAVER_BLOG_RSS_LIVE",
                    "date": pub_date_kst,
                    "title": title,
                    "url": clean_link,
                    "pub_date_raw": pub_raw,
                }
            )
    return matches, None


def run_gate_1(
    repo_root: Path,
    target_date: str,
    registry_path: Path,
    skip_live_aside: bool = False,
    skip_rss: bool = False,
    aside_bin: str | None = None,
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
    rss_fetcher: Callable[[str, int], str] | None = None,
) -> tuple[GateResult, str, bool, str]:
    """Gate 1: Aside bioforge_main + bioforge_lab login + 1/day duplicate prevention."""
    playbook_path = repo_root / "docs" / "marketing" / "COMMUNITY_PR_PLAYBOOK.md"
    playbook_hits = check_playbook_published_on_date(playbook_path, target_date)

    rss_hits: list[dict[str, str]] = []
    rss_err: str | None = None
    if not skip_rss:
        rss_hits, rss_err = fetch_rss_published_on_date(target_date, fetcher=rss_fetcher)

    all_pub_hits = playbook_hits + rss_hits
    already_published = len(all_pub_hits) > 0
    already_url = all_pub_hits[0]["url"] if all_pub_hits else ""

    session_status = "SKIPPED_OFFLINE"
    session_reason = "OFFLINE_MODE"
    profile_connected = False
    detected_account = ""

    if not skip_live_aside:
        hc = ash.run_healthcheck(
            registry_path=registry_path,
            live=True,
            profile_filter={BIOFORGE_PROFILE_KEY},
            service_filter=["blog.naver.com/bioforgedev"],
            timeout_sec=45,
            aside_bin=aside_bin,
            runner=runner,
        )
        bio_prof = next((p for p in hc.profiles if p.profile_key == BIOFORGE_PROFILE_KEY), None)
        if bio_prof is None:
            session_status = "PROFILE_MISSING"
            session_reason = f"Profile '{BIOFORGE_PROFILE_KEY}' not found in registry"
        elif bio_prof.profile_id != BIOFORGE_PROFILE_ID:
            session_status = "PROFILE_ID_MISMATCH"
            session_reason = f"Expected {BIOFORGE_PROFILE_ID}, got {bio_prof.profile_id}"
        elif not bio_prof.connected:
            session_status = "PROFILE_DISCONNECTED"
            session_reason = f"Aside profile {BIOFORGE_PROFILE_ID} is not connected"
        else:
            profile_connected = True
            blog_svc = bio_prof.services[0] if bio_prof.services else None
            if blog_svc is None:
                session_status = "SERVICE_MISSING"
                session_reason = "blog.naver.com/bioforgedev not configured in bioforge_main"
            else:
                session_status = blog_svc.status
                session_reason = blog_svc.reason
                detected_account = blog_svc.detected_account
    else:
        profile_connected = True

    details: dict[str, Any] = {
        "profile_key": BIOFORGE_PROFILE_KEY,
        "profile_id": BIOFORGE_PROFILE_ID,
        "profile_connected": profile_connected,
        "session_status": session_status,
        "session_reason": session_reason,
        "detected_account": detected_account,
        "playbook_published_hits": playbook_hits,
        "rss_published_hits": rss_hits,
        "rss_error": rss_err,
    }

    if not skip_live_aside and session_status != "SESSION_OK":
        return (
            GateResult(
                gate=1,
                name="Aside bioforge_main Session & 1/Day Dedup",
                status="FAIL",
                summary=f"BLOCKED: {session_status} ({session_reason}) — wjdgur2531/로그아웃/미연결 상태 실행 금지",
                details=details,
            ),
            session_status,
            already_published,
            already_url,
        )

    if already_published:
        sources = sorted({h["source"] for h in all_pub_hits})
        return (
            GateResult(
                gate=1,
                name="Aside bioforge_main Session & 1/Day Dedup",
                status="SKIP_ALREADY_PUBLISHED",
                summary=(
                    f"SESSION_OK ({detected_account or 'offline'}) · "
                    f"{target_date} 기발행 확인 ({', '.join(sources)}: {already_url}) — 1일 1편 중복 발행 차단"
                ),
                details=details,
            ),
            session_status,
            True,
            already_url,
        )

    return (
        GateResult(
            gate=1,
            name="Aside bioforge_main Session & 1/Day Dedup",
            status="PASS",
            summary=f"SESSION_OK ({detected_account or 'offline'}) · {target_date} 미발행 확인 (1일 1편 발행 가능)",
            details=details,
        ),
        session_status,
        False,
        "",
    )


def run_gate_2(draft: BlogDraft | None, target_date: str) -> GateResult:
    """Gate 2: Verify target date draft exists and passed Humanizer 2-Pass (>=85)."""
    if draft is None:
        return GateResult(
            gate=2,
            name="Draft Parse & Humanizer 2-Pass (>=85)",
            status="FAIL",
            summary=f"No draft found in BLOG_DEVLOG_DRAFTS.md for date {target_date}.",
            details={"target_date": target_date},
        )
    if not draft.title or len(draft.body) < 300:
        return GateResult(
            gate=2,
            name="Draft Parse & Humanizer 2-Pass (>=85)",
            status="FAIL",
            summary=f"Draft {draft.day_id} is missing title or body is too short ({len(draft.body)} chars).",
            details={"day_id": draft.day_id, "body_chars": len(draft.body)},
        )

    score_ok = draft.humanizer_score is None or draft.humanizer_score >= 85
    passed = draft.humanizer_pass and score_ok
    score_str = f"{draft.humanizer_score}/100" if draft.humanizer_score is not None else "PASS(unscored)"
    return GateResult(
        gate=2,
        name="Draft Parse & Humanizer 2-Pass (>=85)",
        status="PASS" if passed else "FAIL",
        summary=(
            f"{draft.day_id} ({draft.recommended_date}) · Humanizer={score_str} · "
            f"본문 {len(draft.body)}자"
            if passed
            else f"{draft.day_id} Humanizer Gate failed: raw='{draft.humanizer_raw}'"
        ),
        details={
            "day_id": draft.day_id,
            "recommended_date": draft.recommended_date,
            "humanizer_raw": draft.humanizer_raw,
            "humanizer_pass": draft.humanizer_pass,
            "humanizer_score": draft.humanizer_score,
            "body_chars": len(draft.body),
        },
    )


def run_gate_3(draft: BlogDraft | None) -> GateResult:
    """Gate 3: Public safety scan == 0 hits (EMPED, 3rd-party IP, PII/secrets)."""
    if draft is None:
        return GateResult(
            gate=3,
            name="Public Safety Scan (Brand / 3rd-Party IP / PII == 0)",
            status="FAIL",
            summary="No draft available to scan.",
        )

    captions_text = "\n".join(cap for _, cap in draft.image_markers)
    tags_text = " ".join(draft.tags)
    full_text = f"{draft.title}\n{draft.body}\n{captions_text}\n{tags_text}"

    emped_hits = [m.group(0) for m in RETIRED_BRAND_RE.finditer(full_text)]
    ip_hits: list[str] = []
    for label, pat in THIRD_PARTY_IP_PATTERNS:
        for m in pat.finditer(full_text):
            ip_hits.append(f"{label}:{m.group(0)}")

    pii_hits: list[str] = []
    for label, pat in PII_SECRET_PATTERNS:
        for m in pat.finditer(full_text):
            pii_hits.append(f"{label}:{m.group(0)[:24]}")

    total_hits = len(emped_hits) + len(ip_hits) + len(pii_hits)
    passed = total_hits == 0
    return GateResult(
        gate=3,
        name="Public Safety Scan (Brand / 3rd-Party IP / PII == 0)",
        status="PASS" if passed else "FAIL",
        summary=(
            "EMPED=0 · 3rd-Party IP=0 · PII/Secrets=0"
            if passed
            else f"SAFETY_VIOLATIONS={total_hits} (EMPED={len(emped_hits)}, IP={len(ip_hits)}, PII={len(pii_hits)})"
        ),
        details={
            "emped_hits": emped_hits,
            "third_party_ip_hits": ip_hits,
            "pii_secret_hits": pii_hits,
            "total_hits": total_hits,
        },
    )


def _resolve_draft_images(repo_root: Path, draft: BlogDraft) -> list[ImageSlot]:
    assets_dir = repo_root / "site" / "blog" / "assets"
    overrides = DATE_IMAGE_OVERRIDES.get(draft.recommended_date, {})
    slots: list[ImageSlot] = []

    markers = list(draft.image_markers)
    if not markers and draft.rep_image_hint:
        markers.append((Path(draft.rep_image_hint).name, "대표 이미지"))

    # Resolve each marker (up to 3)
    for marker_name, caption in markers[:3]:
        src: Path | None = None
        if marker_name in overrides and overrides[marker_name].exists():
            src = overrides[marker_name]
        else:
            cand = assets_dir / marker_name
            if cand.exists():
                src = cand
            elif Path(marker_name).exists():
                src = Path(marker_name)
            else:
                src = cand

        exists = src.is_file() and src.stat().st_size > 0
        size_b = src.stat().st_size if exists else 0
        slots.append(
            ImageSlot(
                marker_name=marker_name,
                caption=caption,
                source_path=str(src),
                exists=exists,
                size_bytes=size_b,
                is_representative=False,
            )
        )

    # Designate representative thumbnail (prefer rep_image_hint match, else middle/first image)
    rep_chosen = False
    rep_hint_name = Path(draft.rep_image_hint).name.lower() if draft.rep_image_hint else ""
    if rep_hint_name:
        for slot in slots:
            if Path(slot.source_path).name.lower() == rep_hint_name or slot.marker_name.lower() == rep_hint_name:
                slot.is_representative = True
                rep_chosen = True
                break
    if not rep_chosen and slots:
        # Prefer upgraded PNG capture if present, else first existing image
        png_idx = next((i for i, s in enumerate(slots) if s.source_path.lower().endswith(".png") and s.exists), 0)
        slots[png_idx].is_representative = True

    return slots


def run_gate_4(
    repo_root: Path,
    draft: BlogDraft | None,
    prepare_bundle_dir: Path | None = None,
) -> tuple[GateResult, list[ImageSlot]]:
    """Gate 4: Verify 2~3 real existing images, convert/export PNG/JPG if bundling, mark thumbnail."""
    if draft is None:
        return (
            GateResult(
                gate=4,
                name="Real Images (2~3 PNG/JPG) & Representative Thumbnail",
                status="FAIL",
                summary="No draft available to resolve images.",
            ),
            [],
        )

    slots = _resolve_draft_images(repo_root, draft)
    existing = [s for s in slots if s.exists]
    rep_count = sum(1 for s in existing if s.is_representative)
    conversion_errors: list[str] = []

    if prepare_bundle_dir is not None and existing:
        # Guard: NEVER write temporary bundle PNGs inside the Git repository!
        resolved_out = prepare_bundle_dir.resolve()
        resolved_repo = repo_root.resolve()
        if resolved_repo == resolved_out or resolved_repo in resolved_out.parents:
            return (
                GateResult(
                    gate=4,
                    name="Real Images (2~3 PNG/JPG) & Representative Thumbnail",
                    status="FAIL",
                    summary=f"REPO_CLEANLINESS_VIOLATION: --out-dir ({resolved_out}) must be outside repository ({resolved_repo}).",
                ),
                slots,
            )

        images_out = resolved_out / "images"
        images_out.mkdir(parents=True, exist_ok=True)
        try:
            from PIL import Image  # type: ignore
        except ImportError:
            Image = None  # type: ignore

        for idx, slot in enumerate(existing, 1):
            src_p = Path(slot.source_path)
            stem = re.sub(r"[^A-Za-z0-9_-]+", "_", src_p.stem).strip("_") or f"img{idx}"
            rep_suffix = "_REP" if slot.is_representative else ""
            if src_p.suffix.lower() in (".png", ".jpg", ".jpeg"):
                dst_p = images_out / f"{idx:02d}_{stem}{rep_suffix}{src_p.suffix.lower()}"
                shutil.copy2(src_p, dst_p)
                if Image is not None:
                    try:
                        with Image.open(dst_p) as im:
                            slot.width, slot.height = im.size
                    except OSError as exc:
                        conversion_errors.append(f"{src_p.name}: {exc}")
                slot.bundle_path = str(dst_p)
            else:
                dst_p = images_out / f"{idx:02d}_{stem}{rep_suffix}.png"
                if Image is None:
                    conversion_errors.append(
                        f"Pillow (PIL) is required to convert {src_p.name} to PNG."
                    )
                else:
                    try:
                        with Image.open(src_p) as im:
                            rgb_im = im.convert("RGB")
                            slot.width, slot.height = rgb_im.size
                            rgb_im.save(dst_p, format="PNG")
                        slot.bundle_path = str(dst_p)
                    except OSError as exc:
                        conversion_errors.append(f"Failed converting {src_p.name}: {exc}")

    passed = (2 <= len(existing) <= 3) and rep_count == 1 and not conversion_errors
    rep_name = next((Path(s.source_path).name for s in existing if s.is_representative), "NONE")
    return (
        GateResult(
            gate=4,
            name="Real Images (2~3 PNG/JPG) & Representative Thumbnail",
            status="PASS" if passed else "FAIL",
            summary=(
                f"실존 이미지 {len(existing)}장 확인 (대표사진: {rep_name})"
                + (f" · 번들 PNG 준비 완료" if prepare_bundle_dir else "")
                if passed
                else f"IMAGE_GATE_FAIL: existing={len(existing)}/expected 2~3, rep={rep_count}, errors={conversion_errors}"
            ),
            details={
                "image_count": len(existing),
                "representative_count": rep_count,
                "conversion_errors": conversion_errors,
                "images": [asdict(s) for s in slots],
            },
        ),
        slots,
    )


def map_naver_category(draft: BlogDraft) -> str:
    """Map draft metadata deterministically to one of the 3 official bioforgedev categories."""
    if draft.explicit_naver_category in OFFICIAL_NAVER_CATEGORIES:
        return draft.explicit_naver_category

    ic = draft.internal_category
    title = draft.title
    if "바이오인포매틱스 잡담" in ic or ("바이오인포매틱스" in title and "HeroCraft" not in title and "격투게임" not in title):
        return "바이오인포매틱스 잡담"
    if "감사관" in ic or "사고" in title or "현행범" in title or "볼링공" in title or "허공에 무릎" in title:
        return "AI 직원 사고 모음"
    return "HeroCraft 개발일지"


def run_gate_5(draft: BlogDraft | None) -> tuple[GateResult, str, list[str]]:
    """Gate 5: Verify official Naver Blog category mapping & 5~10 clean tags."""
    if draft is None:
        return (
            GateResult(
                gate=5,
                name="Category Mapping & Tags (5~10)",
                status="FAIL",
                summary="No draft available for category/tag validation.",
            ),
            "",
            [],
        )

    mapped_cat = map_naver_category(draft)
    cat_valid = mapped_cat in OFFICIAL_NAVER_CATEGORIES

    dedup_tags: list[str] = []
    seen_l: set[str] = set()
    invalid_tags: list[str] = []
    for raw_tag in draft.tags:
        t = raw_tag.strip()
        if not t.startswith("#") or len(t) < 2 or any(ch.isspace() for ch in t):
            invalid_tags.append(t)
            continue
        if t.lower() not in seen_l:
            seen_l.add(t.lower())
            dedup_tags.append(t)

    tag_count_ok = 5 <= len(dedup_tags) <= 10
    passed = cat_valid and tag_count_ok and not invalid_tags
    return (
        GateResult(
            gate=5,
            name="Category Mapping & Tags (5~10)",
            status="PASS" if passed else "FAIL",
            summary=(
                f"카테고리=`{mapped_cat}` · 태그 {len(dedup_tags)}개 ({' '.join(dedup_tags)})"
                if passed
                else f"CATEGORY_OR_TAG_FAIL: cat='{mapped_cat}'(ok={cat_valid}), tags={len(dedup_tags)}(5~10), invalid={invalid_tags}"
            ),
            details={
                "internal_category": draft.internal_category,
                "mapped_category": mapped_cat,
                "official_categories": list(OFFICIAL_NAVER_CATEGORIES),
                "tag_count": len(dedup_tags),
                "tags": dedup_tags,
                "invalid_tags": invalid_tags,
            },
        ),
        mapped_cat,
        dedup_tags,
    )


def write_upload_bundle(
    out_dir: Path,
    report: PipelineReport,
    draft: BlogDraft,
    image_slots: list[ImageSlot],
) -> None:
    out_dir = out_dir.resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    bundle_meta = {
        "generated_at_kst": report.checked_at_kst,
        "target_date": report.target_date,
        "decision": report.decision,
        "blog_url": BIOFORGE_BLOG_URL,
        "aside_profile_id": BIOFORGE_PROFILE_ID,
        "day_id": draft.day_id,
        "title": draft.title,
        "naver_category": report.mapped_category,
        "tags": report.tags,
        "images": [asdict(s) for s in image_slots if s.exists],
        "gates": [asdict(g) for g in report.gates],
    }
    (out_dir / "bundle.json").write_text(
        json.dumps(bundle_meta, ensure_ascii=False, indent=2), encoding="utf-8"
    )
    (out_dir / "post_body.txt").write_text(
        f"제목: {draft.title}\n\n{draft.body}\n\n{' '.join(report.tags)}\n",
        encoding="utf-8",
    )


def evaluate_all_gates(
    repo_root: Path,
    target_date: str,
    registry_path: Path = ash.DEFAULT_REGISTRY_PATH,
    skip_live_aside: bool = False,
    skip_rss: bool = False,
    prepare_bundle_dir: Path | None = None,
    aside_bin: str | None = None,
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
    rss_fetcher: Callable[[str, int], str] | None = None,
) -> PipelineReport:
    drafts_path = repo_root / "docs" / "marketing" / "BLOG_DEVLOG_DRAFTS.md"
    drafts = parse_blog_drafts(drafts_path)
    draft = select_draft_for_date(drafts, target_date)

    g1, session_status, already_pub, already_url = run_gate_1(
        repo_root=repo_root,
        target_date=target_date,
        registry_path=registry_path,
        skip_live_aside=skip_live_aside,
        skip_rss=skip_rss,
        aside_bin=aside_bin,
        runner=runner,
        rss_fetcher=rss_fetcher,
    )
    g2 = run_gate_2(draft, target_date)
    g3 = run_gate_3(draft)
    g4, image_slots = run_gate_4(repo_root, draft, prepare_bundle_dir=prepare_bundle_dir)
    g5, mapped_cat, clean_tags = run_gate_5(draft)

    gates = [g1, g2, g3, g4, g5]
    content_gates_pass = all(g.status == "PASS" for g in (g2, g3, g4, g5))

    if g1.status == "FAIL" or not content_gates_pass:
        decision = "BLOCKED_GATE_FAILED"
    elif g1.status == "SKIP_ALREADY_PUBLISHED":
        decision = "SKIP_ALREADY_PUBLISHED_TODAY"
    else:
        decision = "READY_TO_PUBLISH"

    report = PipelineReport(
        checked_at_kst=ash.now_kst_str(),
        target_date=target_date,
        decision=decision,
        all_content_gates_pass=content_gates_pass,
        already_published_today=already_pub,
        already_published_url=already_url,
        session_status=session_status,
        draft_day_id=draft.day_id if draft else "",
        draft_title=draft.title if draft else "",
        mapped_category=mapped_cat,
        tags=clean_tags,
        bundle_dir=str(prepare_bundle_dir.resolve()) if prepare_bundle_dir else "",
        gates=gates,
    )

    if prepare_bundle_dir is not None and draft is not None and content_gates_pass:
        write_upload_bundle(prepare_bundle_dir, report, draft, image_slots)

    return report


def run_self_test() -> int:
    print("[SELF-TEST] publish_naver_blog_daily.py starting...")

    with tempfile.TemporaryDirectory() as tmp_root_s, tempfile.TemporaryDirectory() as tmp_bundle_s:
        tmp_repo = Path(tmp_root_s) / "fake_repo"
        (tmp_repo / "docs" / "marketing").mkdir(parents=True, exist_ok=True)
        (tmp_repo / "site" / "blog" / "assets").mkdir(parents=True, exist_ok=True)

        # Create 2 tiny valid PNG assets
        from PIL import Image  # type: ignore

        for fname in ("img_a.webp", "img_b.webp"):
            im = Image.new("RGB", (640, 360), color=(40, 80, 140))
            im.save(tmp_repo / "site" / "blog" / "assets" / fname, format="WEBP")

        reg_path = Path(tmp_root_s) / "profiles.json"
        reg_path.write_text(
            json.dumps(
                {
                    "policy": {"no_passwords_stored": True, "never_bypass_auth_or_captcha": True},
                    "profiles": {
                        BIOFORGE_PROFILE_KEY: {
                            "aside_profile_id": BIOFORGE_PROFILE_ID,
                            "label": "bioforge",
                            "services": [
                                {
                                    "name": "Naver Blog (BioForge)",
                                    "url": BIOFORGE_BLOG_URL,
                                    "expected_account": "bioforge_lab@naver.com",
                                    "auto_publish": True,
                                }
                            ],
                        }
                    },
                }
            ),
            encoding="utf-8",
        )

        # Playbook with NO entry for 2026-12-09
        (tmp_repo / "docs" / "marketing" / "COMMUNITY_PR_PLAYBOOK.md").write_text(
            "## 4. 실전 게시 반응 트래커\n| # | 게시일 | 채널 | URL |\n| 1 | `2026-12-03` | 블로그 | `https://blog.naver.com/bioforgedev/100` |\n",
            encoding="utf-8",
        )

        # Clean passing draft for 2026-12-09 + dirty failing draft for 2026-12-10
        good_body = (
            "제목: HeroCraft 테스트 개발기\n\n"
            + ("바이오인포매틱스 랩실에서 격투게임 모션을 깎는 중입니다.\n\n" * 12)
            + "[이미지: img_a.webp (첫 번째 실플레이 화면)]\n\n"
            + "[이미지: img_b.webp (두 번째 실플레이 화면)]\n\n"
            + "#BioForge #HeroCraft #인디게임개발 #바이오인포매틱스 #Godot #개발일지\n"
        )
        bad_body = (
            "제목: EMPED 루피 테스트 wjdgur2531@naver.com\n\n"
            + ("테스트 본문입니다.\n\n" * 20)
            + "#BioForge #HeroCraft\n"
        )
        (tmp_repo / "docs" / "marketing" / "BLOG_DEVLOG_DRAFTS.md").write_text(
            f"## [DAY 09] HeroCraft 테스트 개발기\n"
            f"- **Humanizer 2-Pass 검수:** `PASS (96/100)`\n"
            f"- **카테고리 / 권장일:** `QA·모션·디버깅` · `2026-12-09` · 본문 `500자`\n"
            f"- **대표 이미지 위치:** `site/blog/assets/img_b.webp`\n"
            f"- **네이버 태그 (6개):** `#BioForge #HeroCraft #인디게임개발 #바이오인포매틱스 #Godot #개발일지`\n\n"
            f"### 네이버 블로그 10초 복붙 완본\n\n```text\n{good_body}```\n\n---\n\n"
            f"## [DAY 10] 실패 케이스\n"
            f"- **Humanizer 2-Pass 검수:** `PASS (72/100)`\n"
            f"- **카테고리 / 권장일:** `QA·모션·디버깅` · `2026-12-10` · 본문 `400자`\n"
            f"- **네이버 태그 (2개):** `#BioForge #HeroCraft`\n\n"
            f"### 네이버 블로그 10초 복붙 완본\n\n```text\n{bad_body}```\n",
            encoding="utf-8",
        )

        def _make_fake_runner(account_tree: str) -> Callable[..., subprocess.CompletedProcess[str]]:
            def _run(cmd: list[str], **_kwargs: Any) -> subprocess.CompletedProcess[str]:
                if cmd[1:3] == ["host", "profiles"]:
                    out = json.dumps(
                        {
                            "host": "local",
                            "profiles": [
                                {"profileId": BIOFORGE_PROFILE_ID, "label": "bioforge", "connected": True}
                            ],
                        }
                    )
                    return subprocess.CompletedProcess(cmd, 0, out, "")
                inner = json.dumps(
                    {
                        "reused": True,
                        "finalUrl": BIOFORGE_BLOG_URL,
                        "title": "BioForge : 네이버 블로그",
                        "tree": account_tree,
                    }
                )
                return subprocess.CompletedProcess(
                    cmd,
                    0,
                    json.dumps({"run": {"content": [{"type": "text", "text": inner}]}, "error": None}),
                    "",
                )
            return _run

        rss_empty_day = (
            '<?xml version="1.0" encoding="UTF-8"?><rss><channel>'
            '<item><title>Day 1</title><link>https://blog.naver.com/bioforgedev/100</link>'
            '<pubDate>Thu, 03 Dec 2026 16:48:06 +0900</pubDate></item>'
            '</channel></rss>'
        )
        rss_already_pub = (
            '<?xml version="1.0" encoding="UTF-8"?><rss><channel>'
            '<item><title>Day 9</title><link>https://blog.naver.com/bioforgedev/999</link>'
            '<pubDate>Wed, 09 Dec 2026 08:30:10 +0900</pubDate></item>'
            '</channel></rss>'
        )

        # Case 1: ALL 5 GATES PASS + bundle generation (WEBP -> PNG verified!)
        rep_ok = evaluate_all_gates(
            repo_root=tmp_repo,
            target_date="2026-12-09",
            registry_path=reg_path,
            prepare_bundle_dir=Path(tmp_bundle_s) / "out_ok",
            aside_bin="aside",
            runner=_make_fake_runner('link "bio 내정보 보기"\nlink "글쓰기"\nBioForge bioforgedev'),
            rss_fetcher=lambda _u, _t: rss_empty_day,
        )
        assert rep_ok.decision == "READY_TO_PUBLISH", f"Expected READY_TO_PUBLISH, got {rep_ok}"
        assert all(g.status == "PASS" for g in rep_ok.gates)
        assert (Path(tmp_bundle_s) / "out_ok" / "bundle.json").exists()
        assert (Path(tmp_bundle_s) / "out_ok" / "images" / "02_img_b_REP.png").exists()

        # Case 2: Duplicate publish prevented via live RSS
        rep_dup = evaluate_all_gates(
            repo_root=tmp_repo,
            target_date="2026-12-09",
            registry_path=reg_path,
            aside_bin="aside",
            runner=_make_fake_runner('link "bio 내정보 보기"\nlink "글쓰기"\nBioForge bioforgedev'),
            rss_fetcher=lambda _u, _t: rss_already_pub,
        )
        assert rep_dup.decision == "SKIP_ALREADY_PUBLISHED_TODAY", f"Expected SKIP, got {rep_dup.decision}"
        assert rep_dup.already_published_url == "https://blog.naver.com/bioforgedev/999"

        # Case 3: Wrong account (wjdgur2531) immediately blocked at Gate 1!
        rep_wrong_acct = evaluate_all_gates(
            repo_root=tmp_repo,
            target_date="2026-12-09",
            registry_path=reg_path,
            aside_bin="aside",
            runner=_make_fake_runner('link "글쓰기"\nwjdgur2531'),
            rss_fetcher=lambda _u, _t: rss_empty_day,
        )
        assert rep_wrong_acct.decision == "BLOCKED_GATE_FAILED"
        assert rep_wrong_acct.gates[0].status == "FAIL"
        assert rep_wrong_acct.session_status == "WRONG_ACCOUNT"

        # Case 4: Failing content gates (Humanizer <85, EMPED + 3rd-party IP + PII, missing images, <5 tags)
        rep_bad = evaluate_all_gates(
            repo_root=tmp_repo,
            target_date="2026-12-10",
            registry_path=reg_path,
            skip_live_aside=True,
            skip_rss=True,
        )
        assert rep_bad.decision == "BLOCKED_GATE_FAILED"
        assert rep_bad.gates[1].status == "FAIL"  # Gate 2: 72 < 85
        assert rep_bad.gates[2].status == "FAIL"  # Gate 3: EMPED + 루피 + email PII
        assert rep_bad.gates[3].status == "FAIL"  # Gate 4: 0 images
        assert rep_bad.gates[4].status == "FAIL"  # Gate 5: only 2 tags

    print("[SELF-TEST] PUBLISH_NAVER_BLOG_DAILY_SELF_TEST_PASS (all 4 scenarios & 5 gates verified)")
    return 0


def _print_report(report: PipelineReport) -> None:
    print(f"=== BioForge Naver Blog 5-Gate Verification ({report.checked_at_kst}) ===")
    print(f"Target Date : {report.target_date}")
    print(f"Draft       : {report.draft_day_id} — {report.draft_title}")
    print(f"Category    : {report.mapped_category}")
    print(f"Session     : {report.session_status}")
    print(f"Decision    : {report.decision}")
    if report.already_published_today:
        print(f"Live Post   : {report.already_published_url}")
    if report.bundle_dir:
        print(f"Bundle Dir  : {report.bundle_dir}")
    print("")
    for g in report.gates:
        print(f"  [Gate {g.gate}] {g.status:22s} | {g.name}")
        print(f"           -> {g.summary}")


def main(argv: list[str] | None = None) -> int:
    _configure_stdio()
    parser = argparse.ArgumentParser(
        description="BioForge Naver Blog (bioforgedev) 5-gate daily verification & bundle prep."
    )
    parser.add_argument("--repo-root", type=Path, default=REPO_ROOT_DEFAULT)
    parser.add_argument("--registry", type=Path, default=ash.DEFAULT_REGISTRY_PATH)
    parser.add_argument("--date", default=today_kst_date(), help="Target KST date (YYYY-MM-DD).")
    parser.add_argument("--self-test", action="store_true", help="Run offline unit tests.")
    parser.add_argument("--check-gates", action="store_true", help="Evaluate all 5 mandatory gates.")
    parser.add_argument("--prepare-bundle", action="store_true", help="Evaluate all 5 gates and build PNG upload bundle.")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=None,
        help="External directory (MUST be outside repo) for --prepare-bundle artifacts.",
    )
    parser.add_argument("--skip-live-aside", action="store_true", help="Skip live Aside REPL check (offline dry check).")
    parser.add_argument("--skip-rss", action="store_true", help="Skip live Naver RSS fetch.")
    parser.add_argument(
        "--strict-unpublished",
        action="store_true",
        help="Return exit code 3 if today's post is already published (default returns 0 for clean cron skip).",
    )
    parser.add_argument("--json", action="store_true", help="Output JSON report.")
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    if not args.check_gates and not args.prepare_bundle:
        args.check_gates = True

    out_dir: Path | None = None
    if args.prepare_bundle:
        out_dir = args.out_dir or (Path(tempfile.gettempdir()) / f"bioforge_blog_bundle_{args.date}")

    report = evaluate_all_gates(
        repo_root=args.repo_root,
        target_date=args.date,
        registry_path=args.registry,
        skip_live_aside=args.skip_live_aside,
        skip_rss=args.skip_rss,
        prepare_bundle_dir=out_dir,
    )

    if args.json:
        print(json.dumps(asdict(report), ensure_ascii=False, indent=2))
    else:
        _print_report(report)

    if report.decision == "BLOCKED_GATE_FAILED":
        return 1
    if report.decision == "SKIP_ALREADY_PUBLISHED_TODAY" and args.strict_unpublished:
        return 3
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
