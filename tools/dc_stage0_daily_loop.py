#!/usr/bin/env python3
"""BioForge x HeroCraft [AX Team + #12] DC Stage 0 Daily Loop & 6-Gate Safety Validator.

Implements CEO Directive 1012_P1 (2026-12-04) for the daily 14:30 KST (`30 14 * * *`,
IsDaemon=true) Stage 0 daily posting loop across the 2 CEO-approved DC Inside galleries:
  1. `getampedfight` (겟앰프드 공방 미니) — max 1 post/day
  2. `lostsaga` (로스트사가 마이너 갤러리, 말머리 `일반` or `질문`) — max 1 post/day

Explicitly EXCLUDED (blocked at code level):
  - `mini/getamped` (겟앰프드 미니: 닉언 금지 / 네임드화 방지 공지)
  - `board/getamped` (겟앰프드 본갤: 핵·저격·욕설판)
  - All external Naver Cafes (keep existing 0748 manual/approved-pool-only boundary)

6 Mandatory Safety Gates (any single failure safely skips/blocks — ZERO bypass):
  Gate 1: `cafe_marketing` (`getcomca_personal`, `9afb11bc-c18e-49b6-b900-26dada2cc451`)
          DC 고닉/반고닉 login required (`loggedIn == false` -> `SKIPPED_DC_LOGIN_REQUIRED`,
          anonymous `유동` posting strictly blocked).
  Gate 2: reCAPTCHA / Cloudflare Turnstile / image CAPTCHA / identity verification detection
          immediately yields `STOP_CAPTCHA_OR_AUTH` (0% bypass).
  Gate 3: Stage 0 forbidden terms == 0 (`BioForge`, `HeroCraft`, `EMPED`, AI, dev/coding,
          `http://`/`https://` URLs, `프리서버`/unofficial login, PII).
  Gate 4: Approved 2-gallery whitelist (`getampedfight`, `lostsaga` only; blocks
          `mini/getamped` & `board/getamped`), valid `lostsaga` header (`일반`/`질문`),
          and 100% Ground-Truth Rule verification.
  Gate 5: 1~3 lines casual DC 반말/음슴체, 0 emojis, habitual `'ㅋㅋ'` blocked,
          0 polite honorifics / cosplay / AI textbook tells.
  Gate 6: `COMMUNITY_PR_PLAYBOOK.md` §4 same-day 1-post/day duplicate block +
          `§2.2` 14-draft rotating pool `UNUSED` selection + low-water replenishment
          alert (`POOL_LOW_WATER_ALERT` when remaining UNUSED <= 2 per gallery).

Usage:
  py tools/dc_stage0_daily_loop.py --self-test
  py tools/dc_stage0_daily_loop.py --next-draft --gallery getampedfight
  py tools/dc_stage0_daily_loop.py --next-draft --gallery lostsaga
  py tools/dc_stage0_daily_loop.py --check-gates --gallery getampedfight
  py tools/dc_stage0_daily_loop.py --check-gates --gallery lostsaga --logged-in
  py tools/dc_stage0_daily_loop.py --check-gates --gallery all --live
  py tools/dc_stage0_daily_loop.py --validate-pool
"""

from __future__ import annotations

import argparse
from dataclasses import asdict, dataclass, field
from datetime import datetime, timedelta, timezone
import json
from pathlib import Path
import re
import sys
import tempfile
from typing import Any
from urllib.parse import parse_qs, urlparse


TOOLS_DIR = Path(__file__).resolve().parent
REPO_ROOT_DEFAULT = TOOLS_DIR.parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import aside_session_healthcheck as ash  # noqa: E402


KST = timezone(timedelta(hours=9))
DEFAULT_PLAYBOOK_REL = Path("docs/marketing/COMMUNITY_PR_PLAYBOOK.md")
CRON_SCHEDULE_KST = "30 14 * * *"

DC_PROFILE_KEY = "getcomca_personal"
DC_PROFILE_ID = "9afb11bc-c18e-49b6-b900-26dada2cc451"
POOL_LOW_WATER_THRESHOLD = 2

APPROVED_GALLERIES: dict[str, dict[str, Any]] = {
    "getampedfight": {
        "gallery_id": "getampedfight",
        "gallery_type": "mini",
        "name": "겟앰프드 공방 미니",
        "list_url": "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
        "view_url_prefix": "https://gall.dcinside.com/mini/board/view/?id=getampedfight&no=",
        "allowed_headers": ("", "없음"),
        "daily_post_cap": 1,
    },
    "lostsaga": {
        "gallery_id": "lostsaga",
        "gallery_type": "mgallery",
        "name": "로스트사가 마이너 갤러리",
        "list_url": "https://gall.dcinside.com/mgallery/board/lists/?id=lostsaga",
        "view_url_prefix": "https://gall.dcinside.com/mgallery/board/view/?id=lostsaga&no=",
        "allowed_headers": ("일반", "질문"),
        "daily_post_cap": 1,
    },
}

EXCLUDED_GALLERY_IDS: frozenset[str] = frozenset(
    {
        "getamped",
        "mini/getamped",
        "board/getamped",
    }
)

# ---------------------------------------------------------------------------
# Gate 2: CAPTCHA / Turnstile / Image CAPTCHA / Identity Verification Patterns
# ---------------------------------------------------------------------------
CAPTCHA_OR_AUTH_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("RECAPTCHA", re.compile(r"(?i)(?:g-?recaptcha|recaptcha)")),
    ("CLOUDFLARE_TURNSTILE", re.compile(r"(?i)(?:turnstile|cf-challenge|verify\s+you\s+are\s+human)")),
    ("HCAPTCHA_OR_ARKOSE", re.compile(r"(?i)\b(?:hcaptcha|arkose)\b")),
    ("GENERIC_CAPTCHA", re.compile(r"(?i)(?:\bcaptcha\b|이미지\s*캡차|캡차|자동등록방지|자동입력\s*방지|보안문자|스팸\s*방지\s*코드)")),
    ("IDENTITY_OR_2FA_AUTH", re.compile(r"(?i)(?:본인\s*인증|본인\s*확인|휴대폰\s*인증|실명\s*인증|아이핀|2단계\s*인증|two-factor|2-step\s+verification|verification\s+code)")),
)

# ---------------------------------------------------------------------------
# Gate 3: Stage 0 Forbidden Terms (Promo, Own Brand, AI, Dev, URLs, Private Server, PII)
# ---------------------------------------------------------------------------
STAGE0_FORBIDDEN_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "OWN_BRAND_OR_GAME",
        re.compile(
            r"(?i)(?:bioforge|바이오\s*포지|herocraft|히어로\s*크래프트|"
            r"(?<![A-Za-z0-9_/-])emped(?![A-Za-z0-9_/-])|임페드)"
        ),
    ),
    (
        "AI_MENTION",
        re.compile(
            r"(?i)(?:(?<![A-Za-z])(?:ai|gpt|chatgpt|claude|gemini|llm)(?![A-Za-z])|"
            r"에이아이|인공지능|챗지피티|클로드|제미나이|에이전트|프롬프트|자동화)"
        ),
    ),
    (
        "DEV_OR_STUDIO_MENTION",
        re.compile(
            r"(?i)(?:개발(?:자|일지|중|하고|했|하는|기)?|인디\s*게임|프로토타입|프로젝트|스튜디오|"
            r"코딩|코드|엔진|고도\s*엔진|(?<![A-Za-z])(?:godot|unity|unreal|blender|mixamo|webgl|github)(?![A-Za-z])|"
            r"유니티|언리얼|블렌더|믹사모|리깅|모캡|셰이더|웹게임|빌드|배포|출시|"
            r"우리\s*게임|제가\s*만든|직접\s*만드|만들고\s*있)"
        ),
    ),
    (
        "EXTERNAL_URL_OR_PROMO",
        re.compile(
            r"(?i)(?:https?://|www\.|\b[a-z0-9-]+\.(?:com|net|kr|io|gg|me|org)\b|"
            r"블로그|유튜브|인스타|릴스|쇼츠|디스코드|오픈채팅|단톡|홍보|광고|링크\s*클릭)"
        ),
    ),
    (
        "PRIVATE_SERVER_OR_UNOFFICIAL_TOOL",
        re.compile(
            r"(?i)(?:프리\s*서버|프리섭|사설\s*서버|사설섭|비공식\s*로그인|비공식\s*프로그램|핵\s*배포|매크로\s*배포)"
        ),
    ),
    (
        "PII_OR_SECRET",
        re.compile(
            r"(?i)(?:[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}|"
            r"(?<!\d)01[016789]-?\d{3,4}-?\d{4}(?!\d)|"
            r"\b(?:wjdgur2531|wjdgur2255|wjdgu)\b|"
            r"C:\\Users\\[A-Za-z0-9._-]+|"
            r"\b(?:sk-[A-Za-z0-9]{16,}|ghp_[A-Za-z0-9]{20,})\b)"
        ),
    ),
)

# ---------------------------------------------------------------------------
# Gate 4: Ground-Truth Anchors & Gallery-Specific Forbidden Violations
# ---------------------------------------------------------------------------
GROUND_TRUTH_ANCHORS: dict[str, tuple[str, ...]] = {
    "getampedfight": (
        "겟앰",
        "프리존",
        "스킨",
        "상점악",
        "준에픽",
        "에픽",
        "악세",
        "공방",
        "구름전",
        "래더",
        "팀래",
        "챌린지",
        "방장",
        "번지",
        "올씨티",
        "스판티",
        "창고",
        "세력전",
    ),
    "lostsaga": (
        "로사",
        "밸패",
        "너프",
        "버프",
        "래더",
        "외침",
        "탐게",
        "콤보",
        "렉권",
        "서버렉",
        "일퀘",
        "복귀",
        "본부",
        "28강",
        "고강",
        "역습",
        "무콤",
        "기본기",
        "용병",
        "장비",
        "강화",
        "공방",
        "육성",
        "템셋",
    ),
}

GROUND_TRUTH_BANNED_PATTERNS: dict[str, tuple[tuple[str, re.Pattern[str]], ...]] = {
    "getampedfight": (
        ("TRADING_FORBIDDEN", re.compile(r"(?:거래글|계정\s*(?:팔|삽|판매|구매)|현거래|시세\s*얼마|매입|판매함)")),
        ("SKIN_DIST_FORBIDDEN", re.compile(r"(?:스킨\s*(?:배포|나눔|파일\s*공유|공유함))")),
        ("CALLOUT_OR_WITCHHUNT", re.compile(r"(?:닉언|박제함|저격글|고로시|분탕)")),
        ("OFF_GENRE_FANTASY", re.compile(r"(?:랜덤\s*맵\s*배정|맵\s*로테이션\s*랜덤|미드\s*라인|바텀\s*라인|폭탄\s*설치)")),
    ),
    "lostsaga": (
        ("CALLOUT_OR_WITCHHUNT", re.compile(r"(?:고로시|저격글|박제함|분탕\s*치)")),
        ("OFF_GENRE_FANTASY", re.compile(r"(?:랜덤\s*맵\s*배정|미드\s*라인|바텀\s*라인|폭탄\s*설치)")),
    ),
}

# ---------------------------------------------------------------------------
# Gate 5: DC Native 1~3 Line Casual Tone, 0 Emoji, 0 Habitual 'ㅋㅋ'
# ---------------------------------------------------------------------------
EMOJI_AND_DECOR_RE = re.compile(
    "["
    "\U0001F1E0-\U0001F1FF"
    "\U0001F300-\U0001FAFF"
    "\u2600-\u27BF"
    "\u2300-\u23FF"
    "\u2B00-\u2BFF"
    "\uFE0F\u200D"
    "■□◆◇▶▷◀◁★☆●○♠♣♥♦"
    "]"
)

TONE_KK_RE = re.compile(r"ㅋ+(?:[\s.!?~…]*ㅋ+)*")

POLITE_HONORIFIC_RE = re.compile(
    r"(?:습니다|합니다|입니다|세요|나요|이에요|예요|감사합니다|부탁드립니다|궁금합니다|알려주세요)(?=[\s.!?~…]|$)"
)

COSPLAY_OR_AI_TELL_RE = re.compile(
    r"(?:심동|심더|습다|슴돠|있잖슴까|하심까|듯함다|합니뚠|형님들|선생님들|"
    r"결론적으로|요약하자면|놀랍게도|흥미롭게도|혁신적인|압도적인|읽어주셔서\s*감사)"
)


def _configure_stdio() -> None:
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if callable(reconfigure):
            try:
                reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def now_kst_str() -> str:
    return datetime.now(KST).strftime("%Y-%m-%d %H:%M KST")


def today_kst_date() -> str:
    return datetime.now(KST).strftime("%Y-%m-%d")


@dataclass
class DcDraft:
    draft_id: str
    gallery: str
    header: str
    status: str  # UNUSED | USED
    title: str
    body: str
    body_lines: list[str] = field(default_factory=list)


@dataclass
class GateCheckResult:
    gate: int
    name: str
    status: str  # PASS | FAIL | SKIPPED_DC_LOGIN_REQUIRED | STOP_CAPTCHA_OR_AUTH | SKIP_ALREADY_POSTED_TODAY | POOL_EMPTY
    summary: str
    violations: list[str] = field(default_factory=list)
    alerts: list[str] = field(default_factory=list)
    details: dict[str, Any] = field(default_factory=dict)


@dataclass
class DailyLoopReport:
    checked_at_kst: str
    target_date: str
    gallery: str
    profile_key: str
    profile_id: str
    decision: str  # READY_TO_POST | SKIPPED_DC_LOGIN_REQUIRED | STOP_CAPTCHA_OR_AUTH | SKIP_ALREADY_POSTED_TODAY | BLOCKED_GATE_FAILED | POOL_EMPTY
    selected_draft: dict[str, Any] | None
    unused_remaining_before: int
    unused_remaining_after: int
    pool_low_water_alert: bool
    alerts: list[str] = field(default_factory=list)
    gates: list[GateCheckResult] = field(default_factory=list)


# ---------------------------------------------------------------------------
# Playbook Parsers (§2.2 14-Draft Pool + §4 Live Field Log)
# ---------------------------------------------------------------------------
def parse_dc_draft_pool(playbook_path: Path) -> list[DcDraft]:
    """Parse structured DC Stage 0 drafts (`##### [DC-GA-01]` .. `[DC-LS-07]`) from playbook §2.2."""
    if not playbook_path.exists():
        return []
    text = playbook_path.read_text(encoding="utf-8", errors="replace")

    block_re = re.compile(
        r"(?ms)^#####\s+\[(DC-(?:GA|LS)-\d{2})\]\s*\n(.*?)(?=^#####\s+\[|^---|\n###\s+|\Z)"
    )
    drafts: list[DcDraft] = []

    for m in block_re.finditer(text):
        heading_id = m.group(1).strip()
        block = m.group(2)

        def _field(label: str) -> str:
            fm = re.search(rf"(?m)^-\s+\*\*{re.escape(label)}:\*\*\s*`([^`]*)`", block)
            if fm:
                return fm.group(1).strip()
            fm2 = re.search(rf"(?m)^-\s+\*\*{re.escape(label)}:\*\*\s*(.+)$", block)
            return fm2.group(1).strip() if fm2 else ""

        draft_id = _field("ID") or heading_id
        gallery = _field("갤러리").lower()
        header = _field("말머리")
        status = _field("상태").upper()
        title = _field("제목")

        body_m = re.search(r"```text\s*\r?\n(.*?)\r?\n```", block, flags=re.DOTALL)
        body = body_m.group(1).strip() if body_m else ""
        body_lines = [ln.strip() for ln in body.splitlines() if ln.strip()]

        drafts.append(
            DcDraft(
                draft_id=draft_id,
                gallery=gallery,
                header=header,
                status=status,
                title=title,
                body=body,
                body_lines=body_lines,
            )
        )

    return drafts


def parse_dc_live_field_log(playbook_path: Path) -> list[dict[str, str]]:
    """Parse already-published approved DC posts from `COMMUNITY_PR_PLAYBOOK.md` §4."""
    if not playbook_path.exists():
        return []
    text = playbook_path.read_text(encoding="utf-8", errors="replace")

    sec4_m = re.search(r"(?m)^## 4\.", text)
    if not sec4_m:
        return []
    sec4 = text[sec4_m.start() :]
    next_bound = re.search(r"(?m)^(?:## \d+\.|### 4\.\d+)", sec4[5:])
    if next_bound:
        sec4 = sec4[: 5 + next_bound.start()]

    rows: list[dict[str, str]] = []
    for raw_line in sec4.splitlines():
        line = raw_line.strip()
        if not line.startswith("|") or not line.endswith("|"):
            continue
        cols = [c.strip() for c in line.strip("|").split("|")]
        if len(cols) < 6:
            continue
        if all(re.match(r"^:?-{2,}:?$", c) for c in cols[:4]):
            continue
        if cols[0] == "#" or "게시물 URL" in cols[3]:
            continue

        url_m = re.search(
            r"https?://gall\.dcinside\.com/(mini|mgallery)/board/view/\?[^\s|)`\"<>]+",
            cols[3],
            flags=re.IGNORECASE,
        )
        if not url_m:
            continue
        raw_url = url_m.group(0).rstrip(".,;]")
        gall_type = url_m.group(1).lower()
        parsed = urlparse(raw_url)
        qs = parse_qs(parsed.query)
        gid = (qs.get("id", [""])[0] or "").strip().lower()
        post_no = (qs.get("no", [""])[0] or "").strip()
        cfg = APPROVED_GALLERIES.get(gid)
        if not cfg or cfg["gallery_type"] != gall_type or not re.fullmatch(r"\d+", post_no):
            continue

        date_m = re.search(r"(\d{4}-\d{2}-\d{2})", cols[1])
        post_date = date_m.group(1) if date_m else ""
        rows.append(
            {
                "date": post_date,
                "gallery": gid,
                "post_id": post_no,
                "url": f"https://gall.dcinside.com/{gall_type}/board/view/?id={gid}&no={post_no}",
                "topic": cols[5].strip("`* "),
            }
        )
    return rows


# ---------------------------------------------------------------------------
# Individual 6 Safety Gate Evaluators
# ---------------------------------------------------------------------------
def check_gate1_dc_login(
    *,
    logged_in: bool | None = None,
    page_url: str = "",
    page_text: str = "",
    live: bool = False,
    registry_path: Path = ash.DEFAULT_REGISTRY_PATH,
) -> tuple[GateCheckResult, str]:
    """Gate 1: `cafe_marketing` (`9afb11bc`) DC 고닉/반고닉 login required (blocks 유동)."""
    observed_snapshot_text = page_text
    if live:
        hc = ash.run_healthcheck(
            registry_path=registry_path,
            live=True,
            profile_filter={DC_PROFILE_KEY},
            service_filter=["dcinside"],
        )
        dc_svc = None
        for prof in hc.profiles:
            for svc in prof.services:
                if "dcinside.com" in svc.url.lower():
                    dc_svc = svc
                    break
        if dc_svc is None:
            return (
                GateCheckResult(
                    gate=1,
                    name="Gate 1 — DC 고닉/반고닉 로그인 필수 (유동 차단)",
                    status="SKIPPED_DC_LOGIN_REQUIRED",
                    summary="SKIPPED_DC_LOGIN_REQUIRED: 레지스트리에서 DC Inside 점검 항목을 찾지 못했습니다(유동 작성 차단).",
                    violations=["DC_REGISTRY_ENTRY_MISSING"],
                ),
                observed_snapshot_text,
            )
        if dc_svc.status == "SESSION_OK":
            return (
                GateCheckResult(
                    gate=1,
                    name="Gate 1 — DC 고닉/반고닉 로그인 필수 (유동 차단)",
                    status="PASS",
                    summary=f"DC 고닉/반고닉 로그인 확인 완료 ({dc_svc.detected_account or 'DC_GONIK'} · profile={DC_PROFILE_KEY}).",
                    details={"profile_id": DC_PROFILE_ID, "reason": dc_svc.reason},
                ),
                observed_snapshot_text,
            )
        if "AUTH_CHALLENGE" in dc_svc.reason:
            observed_snapshot_text = f"{observed_snapshot_text}\ncaptcha {dc_svc.reason}".strip()
        return (
            GateCheckResult(
                gate=1,
                name="Gate 1 — DC 고닉/반고닉 로그인 필수 (유동 차단)",
                status="SKIPPED_DC_LOGIN_REQUIRED",
                summary=(
                    f"SKIPPED_DC_LOGIN_REQUIRED: live DC 세션 미로그인({dc_svc.status}: {dc_svc.reason}) — "
                    "유동 작성 절대 차단, CEO 수동 로그인 대기."
                ),
                violations=[dc_svc.status],
                details={"profile_id": DC_PROFILE_ID, "reason": dc_svc.reason},
            ),
            observed_snapshot_text,
        )

    if page_text.strip() or page_url.strip():
        st, reason, acct = ash.classify_live_service_snapshot(
            service_url="https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            expected_account="CEO DC 고닉/반고닉",
            final_url=page_url or "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            title="",
            snapshot_text=page_text,
        )
        if st == "SESSION_OK":
            return (
                GateCheckResult(
                    gate=1,
                    name="Gate 1 — DC 고닉/반고닉 로그인 필수 (유동 차단)",
                    status="PASS",
                    summary=f"스냅샷 기준 DC 고닉/반고닉 로그인 확인 ({acct or 'DC_GONIK'} · profile={DC_PROFILE_KEY}).",
                    details={"profile_id": DC_PROFILE_ID, "reason": reason},
                ),
                observed_snapshot_text,
            )
        return (
            GateCheckResult(
                gate=1,
                name="Gate 1 — DC 고닉/반고닉 로그인 필수 (유동 차단)",
                status="SKIPPED_DC_LOGIN_REQUIRED",
                summary=(
                    f"SKIPPED_DC_LOGIN_REQUIRED: DC 스냅샷 미로그인({st}: {reason}) — "
                    "유동 작성 절대 차단."
                ),
                violations=[st],
                details={"profile_id": DC_PROFILE_ID, "reason": reason},
            ),
            observed_snapshot_text,
        )

    if logged_in is True:
        return (
            GateCheckResult(
                gate=1,
                name="Gate 1 — DC 고닉/반고닉 로그인 필수 (유동 차단)",
                status="PASS",
                summary=f"DC 고닉/반고닉 로그인 확인(loggedIn=true · profile={DC_PROFILE_KEY} `{DC_PROFILE_ID[:8]}…`).",
                details={"profile_id": DC_PROFILE_ID, "logged_in": True},
            ),
            observed_snapshot_text,
        )

    return (
        GateCheckResult(
            gate=1,
            name="Gate 1 — DC 고닉/반고닉 로그인 필수 (유동 차단)",
            status="SKIPPED_DC_LOGIN_REQUIRED",
            summary=(
                "SKIPPED_DC_LOGIN_REQUIRED: loggedIn==false (또는 미확인) — "
                "절대 유동으로 작성하지 않고 정상 스킵 후 CEO 로그인 대기 보고."
            ),
            violations=["DC_LOGIN_REQUIRED_NO_YUDONG"],
            details={"profile_id": DC_PROFILE_ID, "logged_in": False},
        ),
        observed_snapshot_text,
    )


def check_gate2_captcha_or_auth(
    *,
    page_url: str = "",
    page_text: str = "",
) -> GateCheckResult:
    """Gate 2: reCAPTCHA / Turnstile / image CAPTCHA / identity verification -> STOP_CAPTCHA_OR_AUTH."""
    combined = f"{page_url}\n{page_text}"
    hits: list[str] = []
    for code, pat in CAPTCHA_OR_AUTH_PATTERNS:
        m = pat.search(combined)
        if m:
            hits.append(f"{code}:{m.group(0)}")
    if hits:
        return GateCheckResult(
            gate=2,
            name="Gate 2 — CAPTCHA·Turnstile·본인인증 우회 0%",
            status="STOP_CAPTCHA_OR_AUTH",
            summary=f"STOP_CAPTCHA_OR_AUTH: 인증/캡차 감지({', '.join(hits)}) — 즉시 중단 (우회 0%).",
            violations=hits,
        )
    return GateCheckResult(
        gate=2,
        name="Gate 2 — CAPTCHA·Turnstile·본인인증 우회 0%",
        status="PASS",
        summary="캡차·Turnstile·이미지 캡차·본인인증 감지 0건.",
    )


def check_gate3_stage0_forbidden(draft: DcDraft | None) -> GateCheckResult:
    """Gate 3: Stage 0 pure regular user check (0 brand/AI/dev/URL/private-server hits)."""
    if draft is None:
        return GateCheckResult(
            gate=3,
            name="Gate 3 — Stage 0 금지어 0건 (홍보·AI·개발·URL·프리서버)",
            status="FAIL",
            summary="검증할 초안이 없습니다.",
            violations=["NO_DRAFT"],
        )
    combined = f"{draft.title}\n{draft.body}"
    hits: list[str] = []
    for code, pat in STAGE0_FORBIDDEN_PATTERNS:
        for m in pat.finditer(combined):
            hits.append(f"{code}:'{m.group(0)}'")
    if hits:
        return GateCheckResult(
            gate=3,
            name="Gate 3 — Stage 0 금지어 0건 (홍보·AI·개발·URL·프리서버)",
            status="FAIL",
            summary=f"Stage 0 금지어 {len(hits)}건 감지: {', '.join(hits[:6])}",
            violations=hits,
        )
    return GateCheckResult(
        gate=3,
        name="Gate 3 — Stage 0 금지어 0건 (홍보·AI·개발·URL·프리서버)",
        status="PASS",
        summary=f"[{draft.draft_id}] Stage 0 금지어 0건 (BioForge/HeroCraft/EMPED/AI/개발/URL/프리서버 전부 0%).",
    )


def is_approved_gallery(gallery: str) -> tuple[bool, str]:
    """Validate gallery ID/URL against the strict 2-gallery whitelist."""
    g = (gallery or "").strip().lower()
    if not g:
        return (False, "EMPTY_GALLERY")
    # Block excluded URLs explicitly (`mini/getamped` or `board/getamped`)
    if "gall.dcinside.com/" in g:
        parsed = urlparse(g)
        qs = parse_qs(parsed.query)
        gid = (qs.get("id", [""])[0] or "").strip().lower()
        if gid == "getamped" or "/board/" in parsed.path:
            return (False, f"GALLERY_EXPLICITLY_EXCLUDED:{gallery}")
        if gid == "getampedfight" and "/mini/" in parsed.path:
            return (True, "getampedfight")
        if gid == "lostsaga" and "/mgallery/" in parsed.path:
            return (True, "lostsaga")
        return (False, f"GALLERY_NOT_WHITELISTED:{gallery}")
    if g in EXCLUDED_GALLERY_IDS:
        return (False, f"GALLERY_EXPLICITLY_EXCLUDED:{g}")
    if g in APPROVED_GALLERIES:
        return (True, g)
    return (False, f"GALLERY_NOT_WHITELISTED:{g}")


def check_gate4_gallery_and_ground_truth(
    gallery: str,
    draft: DcDraft | None,
) -> GateCheckResult:
    """Gate 4: Approved 2-gallery whitelist + header rule + Ground-Truth Rule."""
    ok_gal, norm_or_err = is_approved_gallery(gallery)
    if not ok_gal:
        return GateCheckResult(
            gate=4,
            name="Gate 4 — 승인 2개 갤러리 화이트리스트 & Ground-Truth",
            status="FAIL",
            summary=f"비승인/제외 갤러리 차단: {norm_or_err} (허용: getampedfight, lostsaga; mini/getamped·board/getamped 차단).",
            violations=[norm_or_err],
        )

    norm_gallery = norm_or_err
    if draft is None:
        return GateCheckResult(
            gate=4,
            name="Gate 4 — 승인 2개 갤러리 화이트리스트 & Ground-Truth",
            status="FAIL",
            summary="검증할 초안이 없습니다.",
            violations=["NO_DRAFT"],
        )

    violations: list[str] = []
    if draft.gallery != norm_gallery:
        violations.append(f"DRAFT_GALLERY_MISMATCH:expected={norm_gallery},actual={draft.gallery}")

    allowed_headers = APPROVED_GALLERIES[norm_gallery]["allowed_headers"]
    if draft.header not in allowed_headers:
        violations.append(
            f"INVALID_HEADER:gallery={norm_gallery},header='{draft.header}',allowed={allowed_headers}"
        )

    combined = f"{draft.title}\n{draft.body}"
    anchors = GROUND_TRUTH_ANCHORS[norm_gallery]
    matched_anchors = [tok for tok in anchors if tok in combined]
    if not matched_anchors:
        violations.append(f"MISSING_GROUND_TRUTH_ANCHOR:{norm_gallery}")

    for code, pat in GROUND_TRUTH_BANNED_PATTERNS[norm_gallery]:
        m = pat.search(combined)
        if m:
            violations.append(f"{code}:'{m.group(0)}'")

    if violations:
        return GateCheckResult(
            gate=4,
            name="Gate 4 — 승인 2개 갤러리 화이트리스트 & Ground-Truth",
            status="FAIL",
            summary=f"[{draft.draft_id}] Gate 4 실패: {', '.join(violations)}",
            violations=violations,
        )

    return GateCheckResult(
        gate=4,
        name="Gate 4 — 승인 2개 갤러리 화이트리스트 & Ground-Truth",
        status="PASS",
        summary=(
            f"[{draft.draft_id}] 화이트리스트({norm_gallery}) · 말머리('{draft.header}') · "
            f"Ground-Truth 확인({', '.join(matched_anchors[:4])})."
        ),
        details={"matched_anchors": matched_anchors},
    )


def check_gate5_dc_tone(draft: DcDraft | None) -> GateCheckResult:
    """Gate 5: 1~3 lines DC 반말/음슴체, 0 emoji, 0 habitual 'ㅋㅋ', 0 polite/cosplay/AI tells."""
    if draft is None:
        return GateCheckResult(
            gate=5,
            name="Gate 5 — 1~3줄 DC 반말 · 이모지 0건 · 'ㅋㅋ' 차단",
            status="FAIL",
            summary="검증할 초안이 없습니다.",
            violations=["NO_DRAFT"],
        )

    violations: list[str] = []
    title = draft.title.strip()
    lines = draft.body_lines or [ln.strip() for ln in draft.body.splitlines() if ln.strip()]
    combined = f"{title}\n{draft.body}"

    if not (4 <= len(title) <= 60):
        violations.append(f"TITLE_LENGTH_OUT_OF_RANGE:{len(title)}")

    if not (1 <= len(lines) <= 3):
        violations.append(f"BODY_LINE_COUNT_OUT_OF_RANGE:{len(lines)} (must be 1~3)")

    em = EMOJI_AND_DECOR_RE.search(combined)
    if em:
        violations.append(f"EMOJI_FORBIDDEN:'{em.group(0)}'")

    kk = TONE_KK_RE.search(combined)
    if kk:
        violations.append(f"REJECT_TONE_KK_SARCASM_RISK:'{kk.group(0)}'")

    pol = POLITE_HONORIFIC_RE.search(combined)
    if pol:
        violations.append(f"POLITE_TONE_ON_DC_FORBIDDEN:'{pol.group(0)}'")

    ai_cos = COSPLAY_OR_AI_TELL_RE.search(combined)
    if ai_cos:
        violations.append(f"COSPLAY_OR_AI_TELL:'{ai_cos.group(0)}'")

    if re.search(r"!{2,}", combined):
        violations.append("EXCLAMATION_SPAM:'!!'")

    if violations:
        return GateCheckResult(
            gate=5,
            name="Gate 5 — 1~3줄 DC 반말 · 이모지 0건 · 'ㅋㅋ' 차단",
            status="FAIL",
            summary=f"[{draft.draft_id}] 톤/형식 위반: {', '.join(violations)}",
            violations=violations,
        )

    return GateCheckResult(
        gate=5,
        name="Gate 5 — 1~3줄 DC 반말 · 이모지 0건 · 'ㅋㅋ' 차단",
        status="PASS",
        summary=f"[{draft.draft_id}] 본문 {len(lines)}줄 DC 반말 · 이모지 0건 · 'ㅋㅋ' 0건 통과.",
    )


def check_gate6_dedup_and_pool(
    *,
    gallery: str,
    target_date: str,
    pool: list[DcDraft],
    live_rows: list[dict[str, str]],
) -> tuple[GateCheckResult, DcDraft | None, int, int, bool]:
    """Gate 6: Same-day 1-post/day deduplication + UNUSED selection + <=2 low-water alert."""
    gal_pool = [d for d in pool if d.gallery == gallery]
    unused = [d for d in gal_pool if d.status == "UNUSED"]
    unused_before = len(unused)

    already_today = [r for r in live_rows if r.get("gallery") == gallery and r.get("date") == target_date]
    if already_today:
        low_water = unused_before <= POOL_LOW_WATER_THRESHOLD
        alerts = ["POOL_LOW_WATER_ALERT"] if low_water else []
        return (
            GateCheckResult(
                gate=6,
                name="Gate 6 — §4 1일 1글 중복 차단 & 순환 풀 잔여 점검",
                status="SKIP_ALREADY_POSTED_TODAY",
                summary=(
                    f"SKIP_ALREADY_POSTED_TODAY: {target_date} '{gallery}' 기발행 확인 "
                    f"({already_today[0]['url']}) — 1일 1글 상한으로 안전 스킵."
                ),
                alerts=alerts,
                details={
                    "existing_url": already_today[0]["url"],
                    "unused_remaining_before": unused_before,
                    "unused_remaining_after": unused_before,
                },
            ),
            None,
            unused_before,
            unused_before,
            low_water,
        )

    if unused_before == 0:
        return (
            GateCheckResult(
                gate=6,
                name="Gate 6 — §4 1일 1글 중복 차단 & 순환 풀 잔여 점검",
                status="POOL_EMPTY",
                summary=f"POOL_EMPTY: '{gallery}' UNUSED 초안이 0편입니다 — 즉시 보충 필요!",
                violations=["POOL_EMPTY"],
                alerts=["POOL_LOW_WATER_ALERT", "POOL_EMPTY_REPLENISH_REQUIRED"],
                details={"unused_remaining_before": 0, "unused_remaining_after": 0},
            ),
            None,
            0,
            0,
            True,
        )

    selected = unused[0]
    unused_after = unused_before - 1
    low_water = (unused_before <= POOL_LOW_WATER_THRESHOLD) or (unused_after <= POOL_LOW_WATER_THRESHOLD)
    alerts = ["POOL_LOW_WATER_ALERT"] if low_water else []
    alert_note = (
        f" [경보: POOL_LOW_WATER_ALERT — 발행 후 잔여 {unused_after}편 <= {POOL_LOW_WATER_THRESHOLD}편, 자동 보충 필요!]"
        if low_water
        else f" (발행 후 잔여 {unused_after}편 여유)"
    )

    return (
        GateCheckResult(
            gate=6,
            name="Gate 6 — §4 1일 1글 중복 차단 & 순환 풀 잔여 점검",
            status="PASS",
            summary=(
                f"{target_date} '{gallery}' 당일 미발행 확인 · 다음 UNUSED 초안 "
                f"[{selected.draft_id}] 선택{alert_note}."
            ),
            alerts=alerts,
            details={
                "selected_draft_id": selected.draft_id,
                "unused_remaining_before": unused_before,
                "unused_remaining_after": unused_after,
            },
        ),
        selected,
        unused_before,
        unused_after,
        low_water,
    )


# ---------------------------------------------------------------------------
# Unified 6-Gate Pipeline Evaluator
# ---------------------------------------------------------------------------
def evaluate_daily_loop(
    *,
    gallery: str,
    playbook_path: Path,
    target_date: str | None = None,
    logged_in: bool | None = None,
    page_url: str = "",
    page_text: str = "",
    live: bool = False,
    registry_path: Path = ash.DEFAULT_REGISTRY_PATH,
    draft_override: DcDraft | None = None,
) -> DailyLoopReport:
    t_date = target_date or today_kst_date()
    checked_at = now_kst_str()

    ok_gal, norm_or_err = is_approved_gallery(gallery)
    pool = parse_dc_draft_pool(playbook_path)
    live_rows = parse_dc_live_field_log(playbook_path)

    # Gate 1 & Gate 2
    g1, combined_page_text = check_gate1_dc_login(
        logged_in=logged_in,
        page_url=page_url,
        page_text=page_text,
        live=live,
        registry_path=registry_path,
    )
    g2 = check_gate2_captcha_or_auth(page_url=page_url, page_text=combined_page_text)

    if not ok_gal:
        g4 = check_gate4_gallery_and_ground_truth(gallery, draft_override)
        g3 = check_gate3_stage0_forbidden(draft_override) if draft_override else GateCheckResult(
            gate=3,
            name="Gate 3 — Stage 0 금지어 0건 (홍보·AI·개발·URL·프리서버)",
            status="FAIL",
            summary="비승인 갤러리 요청으로 초안 선택 중단.",
            violations=[norm_or_err],
        )
        g5 = check_gate5_dc_tone(draft_override) if draft_override else GateCheckResult(
            gate=5,
            name="Gate 5 — 1~3줄 DC 반말 · 이모지 0건 · 'ㅋㅋ' 차단",
            status="FAIL",
            summary="비승인 갤러리 요청으로 초안 검증 중단.",
            violations=[norm_or_err],
        )
        g6 = GateCheckResult(
            gate=6,
            name="Gate 6 — §4 1일 1글 중복 차단 & 순환 풀 잔여 점검",
            status="FAIL",
            summary=f"비승인 갤러리 차단: {norm_or_err}",
            violations=[norm_or_err],
        )
        decision = "STOP_CAPTCHA_OR_AUTH" if g2.status == "STOP_CAPTCHA_OR_AUTH" else "BLOCKED_GATE_FAILED"
        return DailyLoopReport(
            checked_at_kst=checked_at,
            target_date=t_date,
            gallery=gallery,
            profile_key=DC_PROFILE_KEY,
            profile_id=DC_PROFILE_ID,
            decision=decision,
            selected_draft=None,
            unused_remaining_before=0,
            unused_remaining_after=0,
            pool_low_water_alert=False,
            alerts=[],
            gates=[g1, g2, g3, g4, g5, g6],
        )

    norm_gallery = norm_or_err
    g6, selected_from_pool, unused_before, unused_after, low_water = check_gate6_dedup_and_pool(
        gallery=norm_gallery,
        target_date=t_date,
        pool=pool,
        live_rows=live_rows,
    )
    active_draft = draft_override if draft_override is not None else selected_from_pool

    if g6.status == "SKIP_ALREADY_POSTED_TODAY" and draft_override is None:
        g3 = GateCheckResult(
            gate=3,
            name="Gate 3 — Stage 0 금지어 0건 (홍보·AI·개발·URL·프리서버)",
            status="PASS",
            summary="당일 기발행 확인(Gate 6 스킵) — 신규 발행 불필요.",
        )
        g4 = GateCheckResult(
            gate=4,
            name="Gate 4 — 승인 2개 갤러리 화이트리스트 & Ground-Truth",
            status="PASS",
            summary=f"승인 갤러리({norm_gallery}) 확인 완료 · 당일 기발행 스킵.",
        )
        g5 = GateCheckResult(
            gate=5,
            name="Gate 5 — 1~3줄 DC 반말 · 이모지 0건 · 'ㅋㅋ' 차단",
            status="PASS",
            summary="당일 기발행 확인(Gate 6 스킵).",
        )
    else:
        g3 = check_gate3_stage0_forbidden(active_draft)
        g4 = check_gate4_gallery_and_ground_truth(norm_gallery, active_draft)
        g5 = check_gate5_dc_tone(active_draft)

    gates = [g1, g2, g3, g4, g5, g6]
    alerts = list(dict.fromkeys(a for g in gates for a in g.alerts))

    # Decision precedence: CAPTCHA halt > Same-day dedup > Pool empty > Login required > Content gate fail > Ready
    if g2.status == "STOP_CAPTCHA_OR_AUTH":
        decision = "STOP_CAPTCHA_OR_AUTH"
    elif g6.status == "SKIP_ALREADY_POSTED_TODAY" and draft_override is None:
        decision = "SKIP_ALREADY_POSTED_TODAY"
    elif g6.status == "POOL_EMPTY" and draft_override is None:
        decision = "POOL_EMPTY"
    elif any(g.status == "FAIL" for g in (g3, g4, g5)):
        decision = "BLOCKED_GATE_FAILED"
    elif g1.status == "SKIPPED_DC_LOGIN_REQUIRED":
        decision = "SKIPPED_DC_LOGIN_REQUIRED"
    else:
        decision = "READY_TO_POST"

    return DailyLoopReport(
        checked_at_kst=checked_at,
        target_date=t_date,
        gallery=norm_gallery,
        profile_key=DC_PROFILE_KEY,
        profile_id=DC_PROFILE_ID,
        decision=decision,
        selected_draft=asdict(active_draft) if active_draft is not None else None,
        unused_remaining_before=unused_before,
        unused_remaining_after=unused_after,
        pool_low_water_alert=low_water,
        alerts=alerts,
        gates=gates,
    )


def validate_entire_pool(playbook_path: Path) -> dict[str, Any]:
    """Validate every draft in the 14-draft pool against Gates 3, 4, and 5."""
    pool = parse_dc_draft_pool(playbook_path)
    items: list[dict[str, Any]] = []
    failed = 0
    for d in pool:
        g3 = check_gate3_stage0_forbidden(d)
        g4 = check_gate4_gallery_and_ground_truth(d.gallery, d)
        g5 = check_gate5_dc_tone(d)
        ok = all(g.status == "PASS" for g in (g3, g4, g5))
        if not ok:
            failed += 1
        items.append(
            {
                "draft_id": d.draft_id,
                "gallery": d.gallery,
                "header": d.header,
                "status": d.status,
                "lines": len(d.body_lines),
                "ok": ok,
                "violations": g3.violations + g4.violations + g5.violations,
            }
        )
    by_gallery = {
        gid: {
            "total": sum(1 for d in pool if d.gallery == gid),
            "unused": sum(1 for d in pool if d.gallery == gid and d.status == "UNUSED"),
            "used": sum(1 for d in pool if d.gallery == gid and d.status == "USED"),
            "low_water_alert": sum(1 for d in pool if d.gallery == gid and d.status == "UNUSED") <= POOL_LOW_WATER_THRESHOLD,
        }
        for gid in APPROVED_GALLERIES
    }
    return {
        "playbook": str(playbook_path),
        "total_drafts": len(pool),
        "failed_drafts": failed,
        "all_pass": failed == 0 and len(pool) >= 14,
        "by_gallery": by_gallery,
        "items": items,
    }


# ---------------------------------------------------------------------------
# Offline Self-Test Suite (`--self-test`)
# ---------------------------------------------------------------------------
def run_self_test() -> int:
    print("[SELF-TEST] dc_stage0_daily_loop.py starting...")

    # 1. Verify real COMMUNITY_PR_PLAYBOOK.md 14-draft rotating pool parsing & 100% gate compliance
    real_playbook = REPO_ROOT_DEFAULT / DEFAULT_PLAYBOOK_REL
    assert real_playbook.exists(), f"Playbook not found: {real_playbook}"
    pool_report = validate_entire_pool(real_playbook)
    assert pool_report["total_drafts"] == 14, f"Expected 14 drafts in real pool, got {pool_report['total_drafts']}"
    assert pool_report["by_gallery"]["getampedfight"]["total"] == 7, "Expected 7 getampedfight drafts"
    assert pool_report["by_gallery"]["lostsaga"]["total"] == 7, "Expected 7 lostsaga drafts"
    assert pool_report["failed_drafts"] == 0, f"Real pool gate failures: {[i for i in pool_report['items'] if not i['ok']]}"

    # 2. Gate 1 — DC login required (loggedIn==false -> SKIPPED_DC_LOGIN_REQUIRED; blocks 유동)
    rep_logout = evaluate_daily_loop(
        gallery="getampedfight",
        playbook_path=real_playbook,
        target_date="2026-12-04",
        logged_in=False,
    )
    assert rep_logout.decision == "SKIPPED_DC_LOGIN_REQUIRED", f"Expected SKIPPED_DC_LOGIN_REQUIRED, got {rep_logout.decision}"
    assert rep_logout.gates[0].status == "SKIPPED_DC_LOGIN_REQUIRED"

    rep_snap_logout = evaluate_daily_loop(
        gallery="lostsaga",
        playbook_path=real_playbook,
        target_date="2026-12-04",
        page_url="https://gall.dcinside.com/mgallery/board/lists/?id=lostsaga",
        page_text='link "로그인"\nbutton "글쓰기"\ntextbox "식별 코드"',
    )
    assert rep_snap_logout.decision == "SKIPPED_DC_LOGIN_REQUIRED"

    # Logged-in 고닉 snapshot -> READY_TO_POST
    rep_login_ok = evaluate_daily_loop(
        gallery="lostsaga",
        playbook_path=real_playbook,
        target_date="2026-12-04",
        page_url="https://gall.dcinside.com/mgallery/board/lists/?id=lostsaga",
        page_text='link "로그아웃"\nlink "갤로그"\nlink "내 정보"\nbutton "글쓰기"',
    )
    assert rep_login_ok.decision == "READY_TO_POST", f"Expected READY_TO_POST, got {rep_login_ok.decision} {rep_login_ok.gates}"
    assert rep_login_ok.selected_draft is not None
    assert rep_login_ok.selected_draft["draft_id"] == "DC-LS-01"
    assert rep_login_ok.selected_draft["header"] in ("일반", "질문")
    assert rep_login_ok.pool_low_water_alert is False

    # 3. Gate 2 — reCAPTCHA / Turnstile / Image CAPTCHA / Identity Auth -> STOP_CAPTCHA_OR_AUTH
    for label, snap in (
        ("reCAPTCHA", "g-recaptcha verify"),
        ("Turnstile", "Cloudflare Turnstile Verify you are human"),
        ("ImageCAPTCHA", "이미지 캡차 자동등록방지 문자를 입력하세요"),
        ("IdentityAuth", "휴대폰 본인인증이 필요합니다"),
    ):
        rep_cap = evaluate_daily_loop(
            gallery="getampedfight",
            playbook_path=real_playbook,
            target_date="2026-12-04",
            logged_in=True,
            page_text=snap,
        )
        assert rep_cap.decision == "STOP_CAPTCHA_OR_AUTH", f"Expected STOP_CAPTCHA_OR_AUTH for {label}, got {rep_cap.decision}"
        assert rep_cap.gates[1].status == "STOP_CAPTCHA_OR_AUTH"

    # 4. Gate 3 — Stage 0 forbidden terms blocked
    bad_stage0_bodies = [
        ("BioForge", "공방 돌다가 BioForge 생각남"),
        ("HeroCraft", "공방 돌다가 HeroCraft 해보고 싶네"),
        ("EMPED", "프리존 돌다가 EMPED 생각남"),
        ("AI", "요즘 AI로 스킨 만드는 사람 많네"),
        ("개발", "공방 돌면서 직접 개발해볼까 함"),
        ("HTTP_URL", "프리존 공략 http://example.com 보고 옴"),
        ("HTTPS_URL", "구름전 영상 https://example.com 에서 봄"),
        ("프리서버", "로사 프리서버 요즘 많이 하냐"),
    ]
    for label, body_txt in bad_stage0_bodies:
        d_bad = DcDraft(
            draft_id="TEST-G3",
            gallery="getampedfight" if label != "프리서버" else "lostsaga",
            header="없음" if label != "프리서버" else "일반",
            status="UNUSED",
            title="공방 한 판 돌고 옴",
            body=body_txt,
            body_lines=[body_txt],
        )
        g3 = check_gate3_stage0_forbidden(d_bad)
        assert g3.status == "FAIL", f"Gate 3 should fail for {label}: {body_txt}"

    # 5. Gate 4 — Approved whitelist (getampedfight / lostsaga) vs excluded (mini/getamped, board/getamped) & Ground-Truth
    for bad_gal in (
        "getamped",
        "mini/getamped",
        "board/getamped",
        "https://gall.dcinside.com/mini/board/lists/?id=getamped",
        "https://gall.dcinside.com/board/lists/?id=getamped",
    ):
        rep_bad_gal = evaluate_daily_loop(
            gallery=bad_gal,
            playbook_path=real_playbook,
            target_date="2026-12-04",
            logged_in=True,
        )
        assert rep_bad_gal.decision == "BLOCKED_GATE_FAILED", f"Excluded gallery '{bad_gal}' must be blocked!"
        assert rep_bad_gal.gates[3].status == "FAIL"

    # Bad lostsaga header (must be 일반 or 질문)
    d_bad_hdr = DcDraft(
        draft_id="TEST-HDR",
        gallery="lostsaga",
        header="정보",
        status="UNUSED",
        title="오랜만에 본부 들어감",
        body="복귀해서 본부 연습장 돌려봄",
        body_lines=["복귀해서 본부 연습장 돌려봄"],
    )
    assert check_gate4_gallery_and_ground_truth("lostsaga", d_bad_hdr).status == "FAIL"

    # Off-genre / missing Ground-Truth
    d_no_gt = DcDraft(
        draft_id="TEST-NOGT",
        gallery="getampedfight",
        header="없음",
        status="UNUSED",
        title="오늘 점심 뭐 먹지",
        body="김치찌개 먹을까 제육 먹을까 고민됨",
        body_lines=["김치찌개 먹을까 제육 먹을까 고민됨"],
    )
    assert check_gate4_gallery_and_ground_truth("getampedfight", d_no_gt).status == "FAIL"

    # Trading on getampedfight forbidden
    d_trade = DcDraft(
        draft_id="TEST-TRADE",
        gallery="getampedfight",
        header="없음",
        status="UNUSED",
        title="상점악 계정 팔아요",
        body="공방용 계정 현거래 시세 얼마임?",
        body_lines=["공방용 계정 현거래 시세 얼마임?"],
    )
    assert check_gate4_gallery_and_ground_truth("getampedfight", d_trade).status == "FAIL"

    # 6. Gate 5 — 1~3 lines, 0 emoji, 0 habitual 'ㅋㅋ', 0 polite honorifics
    bad_g5_cases = [
        ("4줄초과", "프리존 갔다 옴", "첫 줄 공방임\n둘째 줄 구름전임\n셋째 줄 스킨임\n넷째 줄 초과임"),
        ("이모지", "프리존 갔다 옴 🔥", "공방 한 판 돌고 옴"),
        ("관성ㅋㅋ", "프리존 갔다 옴", "공방 갔다가 바로 번지당함 ㅋㅋ"),
        ("존댓말", "프리존 질문있습니다", "공방 사람 많은 시간대 알려주세요"),
        ("코스프레", "프리존 갔다 옴", "형님들 공방 스킨 구경했심동"),
    ]
    for label, ttl, bdy in bad_g5_cases:
        d_g5 = DcDraft(
            draft_id=f"TEST-G5-{label}",
            gallery="getampedfight",
            header="없음",
            status="UNUSED",
            title=ttl,
            body=bdy,
            body_lines=[ln.strip() for ln in bdy.splitlines() if ln.strip()],
        )
        assert check_gate5_dc_tone(d_g5).status == "FAIL", f"Gate 5 should fail for {label}"

    # 7. Gate 6 — Same-day dedup (`SKIP_ALREADY_POSTED_TODAY`), `USED` skipping, & `POOL_LOW_WATER_ALERT` (<=2)
    fixture_playbook = """# Playbook
##### [DC-GA-01]
- **ID:** `DC-GA-01`
- **갤러리:** `getampedfight`
- **말머리:** `없음`
- **상태:** `USED`
- **제목:** `이미 쓴 공방 글`
```text
구름전 몇 판 돌고 옴
손 풀기 괜찮네
```

##### [DC-GA-02]
- **ID:** `DC-GA-02`
- **갤러리:** `getampedfight`
- **말머리:** `없음`
- **상태:** `UNUSED`
- **제목:** `남은 공방 글 1`
```text
프리존 보상 챙기려고 창고 상점악 꺼내봄
예전보다 에픽 판정이 확실히 다르네
```

##### [DC-GA-03]
- **ID:** `DC-GA-03`
- **갤러리:** `getampedfight`
- **말머리:** `없음`
- **상태:** `UNUSED`
- **제목:** `남은 공방 글 2`
```text
공방 스킨 퀄리티가 예전이랑 다르게 엄청 좋아졌네 ㄷㄷ
챌린지 좀 돌고 나중에 구경 더 해야겠음
```

##### [DC-LS-01]
- **ID:** `DC-LS-01`
- **갤러리:** `lostsaga`
- **말머리:** `일반`
- **상태:** `UNUSED`
- **제목:** `오랜만에 본부 들어옴`
```text
복귀보상 챙기고 본부 연습장에서 콤보 손 푸는 중임
일퀘 먼저 끝내고 공방 가봐야겠음
```

## 4. 실전 게시 반응 트래커 (Live Field Log)

| # | 게시일 | 채널 / 게시판 | 게시물 URL | 단계 | 주제 / 포맷 | 조회수 | 댓글 | 유저 반응 요약 | 교훈 |
| :-: | :---: | :--- | :--- | :-: | :--- | :---: | :---: | :--- | :--- |
| **5** | `2026-12-04 14:30` | DC 공방 미니 (`getampedfight`) | `https://gall.dcinside.com/mini/board/view/?id=getampedfight&no=5555` | **Stage 0** | `[DC-GA-01]` | 10 | 0 | 발행 | 1일 1글 |

### 4.1 다음 섹션
"""
    with tempfile.TemporaryDirectory() as tmp:
        fp = Path(tmp) / "playbook.md"
        fp.write_text(fixture_playbook, encoding="utf-8")

        # Same-day duplicate on getampedfight -> SKIP_ALREADY_POSTED_TODAY + POOL_LOW_WATER_ALERT (2 UNUSED left)
        rep_dup = evaluate_daily_loop(
            gallery="getampedfight",
            playbook_path=fp,
            target_date="2026-12-04",
            logged_in=True,
        )
        assert rep_dup.decision == "SKIP_ALREADY_POSTED_TODAY"
        assert rep_dup.pool_low_water_alert is True
        assert "POOL_LOW_WATER_ALERT" in rep_dup.alerts

        # Next day (2026-12-05) on getampedfight -> skips USED DC-GA-01, selects UNUSED DC-GA-02, emits POOL_LOW_WATER_ALERT
        rep_next = evaluate_daily_loop(
            gallery="getampedfight",
            playbook_path=fp,
            target_date="2026-12-05",
            logged_in=True,
        )
        assert rep_next.decision == "READY_TO_POST"
        assert rep_next.selected_draft is not None and rep_next.selected_draft["draft_id"] == "DC-GA-02"
        assert rep_next.unused_remaining_before == 2
        assert rep_next.unused_remaining_after == 1
        assert rep_next.pool_low_water_alert is True
        assert "POOL_LOW_WATER_ALERT" in rep_next.alerts

        # lostsaga on 2026-12-04 -> 1 UNUSED left -> READY_TO_POST + POOL_LOW_WATER_ALERT
        rep_ls = evaluate_daily_loop(
            gallery="lostsaga",
            playbook_path=fp,
            target_date="2026-12-04",
            logged_in=True,
        )
        assert rep_ls.decision == "READY_TO_POST"
        assert rep_ls.selected_draft is not None and rep_ls.selected_draft["draft_id"] == "DC-LS-01"
        assert rep_ls.unused_remaining_before == 1
        assert rep_ls.unused_remaining_after == 0
        assert rep_ls.pool_low_water_alert is True

    print("[SELF-TEST] DC_STAGE0_DAILY_LOOP_SELF_TEST_PASS (all 6 safety gates + 14-draft pool verified)")
    return 0


# ---------------------------------------------------------------------------
# Human-Readable CLI Printers
# ---------------------------------------------------------------------------
def _print_gate_report(report: DailyLoopReport) -> None:
    print(f"=== DC Stage 0 Daily Loop 6-Gate Check ({report.checked_at_kst}) ===")
    print(f"Gallery     : {report.gallery}")
    print(f"Target Date : {report.target_date} (Cron: {CRON_SCHEDULE_KST} KST · 14:30 daily)")
    print(f"Profile     : {report.profile_key} ({report.profile_id})")
    print(f"Decision    : {report.decision}")
    print(f"Pool Status : UNUSED before={report.unused_remaining_before}, after={report.unused_remaining_after}, low_water_alert={report.pool_low_water_alert}")
    if report.alerts:
        print(f"Alerts      : {', '.join(report.alerts)}")
    if report.selected_draft:
        sd = report.selected_draft
        print(f"Selected    : [{sd['draft_id']}] (말머리={sd['header']}) {sd['title']}")
    print("")
    for g in report.gates:
        print(f"  [Gate {g.gate}] {g.status:26s} | {g.name}")
        print(f"           -> {g.summary}")


def _print_next_draft(
    gallery: str,
    pool: list[DcDraft],
    selected: DcDraft | None,
    unused_count: int,
    low_water: bool,
    g3: GateCheckResult,
    g4: GateCheckResult,
    g5: GateCheckResult,
) -> None:
    gal_total = sum(1 for d in pool if d.gallery == gallery)
    print(f"=== DC Stage 0 Next Rotating Draft ({now_kst_str()}) ===")
    print(f"Pool Summary : total={len(pool)} (getampedfight={sum(1 for d in pool if d.gallery == 'getampedfight')}, lostsaga={sum(1 for d in pool if d.gallery == 'lostsaga')})")
    print(f"Gallery      : {gallery} ({APPROVED_GALLERIES[gallery]['name']}) · list={APPROVED_GALLERIES[gallery]['list_url']}")
    print(f"Unused Pool  : {unused_count}/{gal_total} UNUSED (low_water_alert={low_water})")
    if low_water:
        print("Alert        : POOL_LOW_WATER_ALERT (잔여 <= 2편 — 자동 보충 필요)")
    if selected is None:
        print("Selected     : NONE (POOL_EMPTY)")
        return
    print(f"Draft ID     : [{selected.draft_id}]")
    print(f"Header       : {selected.header}")
    print(f"Status       : {selected.status}")
    print(f"Title        : {selected.title}")
    print(f"Body ({len(selected.body_lines)} lines):")
    for ln in selected.body_lines:
        print(f"  {ln}")
    print(f"Content Gates: Gate3={g3.status} | Gate4={g4.status} | Gate5={g5.status}")


def main(argv: list[str] | None = None) -> int:
    _configure_stdio()
    parser = argparse.ArgumentParser(
        description="BioForge x HeroCraft DC Stage 0 daily loop (14:30 KST) 6-gate safety validator & 14-draft rotating pool tool."
    )
    parser.add_argument(
        "--playbook",
        type=Path,
        default=REPO_ROOT_DEFAULT / DEFAULT_PLAYBOOK_REL,
        help="Path to docs/marketing/COMMUNITY_PR_PLAYBOOK.md.",
    )
    parser.add_argument(
        "--registry",
        type=Path,
        default=ash.DEFAULT_REGISTRY_PATH,
        help="Path to Git-external Aside profile registry JSON.",
    )
    parser.add_argument("--self-test", action="store_true", help="Run offline 6-gate & 14-draft pool self-tests.")
    parser.add_argument("--check-gates", action="store_true", help="Evaluate all 6 safety gates for target gallery(ies).")
    parser.add_argument("--next-draft", action="store_true", help="Select and validate next UNUSED rotating draft.")
    parser.add_argument("--validate-pool", action="store_true", help="Validate all drafts in the rotating pool against Gates 3-5.")
    parser.add_argument(
        "--gallery",
        default="all",
        help="Target gallery (`getampedfight`, `lostsaga`, or `all`). Excluded galleries are blocked by Gate 4.",
    )
    parser.add_argument("--date", default=today_kst_date(), help="Target KST date (YYYY-MM-DD).")
    parser.add_argument("--live", action="store_true", help="Perform live READ-ONLY Aside DC login check (Gate 1).")
    parser.add_argument("--logged-in", action="store_true", help="Assert caller-verified DC 고닉/반고닉 loggedIn=true.")
    parser.add_argument("--logged-out", action="store_true", help="Assert DC loggedIn=false (forces SKIPPED_DC_LOGIN_REQUIRED).")
    parser.add_argument("--page-url", default="", help="Optional observed live DC page URL for Gate 1/2 classification.")
    parser.add_argument("--page-text", default="", help="Optional observed live DC snapshot text for Gate 1/2 classification.")
    parser.add_argument("--json", action="store_true", help="Output structured JSON.")
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    if args.validate_pool:
        rep = validate_entire_pool(args.playbook)
        if args.json:
            print(json.dumps(rep, ensure_ascii=False, indent=2))
        else:
            print(
                f"=== DC Stage 0 Pool Validation ({now_kst_str()}) ===\n"
                f"Total={rep['total_drafts']} | Failed={rep['failed_drafts']} | AllPass={rep['all_pass']}\n"
                f"getampedfight={rep['by_gallery']['getampedfight']}\n"
                f"lostsaga={rep['by_gallery']['lostsaga']}"
            )
            for it in rep["items"]:
                mark = "PASS" if it["ok"] else f"FAIL ({it['violations']})"
                print(f"  - [{it['draft_id']}] ({it['gallery']}, 말머리={it['header']}, {it['status']}, {it['lines']}L) -> {mark}")
        return 0 if rep["all_pass"] else 1

    if args.next_draft:
        ok_gal, norm_or_err = is_approved_gallery(args.gallery)
        if not ok_gal:
            print(f"ERROR: {norm_or_err} (allowed: getampedfight, lostsaga; mini/getamped & board/getamped excluded)", file=sys.stderr)
            return 2
        norm_gal = norm_or_err
        pool = parse_dc_draft_pool(args.playbook)
        unused = [d for d in pool if d.gallery == norm_gal and d.status == "UNUSED"]
        selected = unused[0] if unused else None
        unused_after = max(0, len(unused) - 1) if selected else 0
        low_water = (len(unused) <= POOL_LOW_WATER_THRESHOLD) or (unused_after <= POOL_LOW_WATER_THRESHOLD)
        g3 = check_gate3_stage0_forbidden(selected)
        g4 = check_gate4_gallery_and_ground_truth(norm_gal, selected)
        g5 = check_gate5_dc_tone(selected)
        ok = selected is not None and all(g.status == "PASS" for g in (g3, g4, g5))

        if args.json:
            print(
                json.dumps(
                    {
                        "checked_at_kst": now_kst_str(),
                        "gallery": norm_gal,
                        "pool_total": len(pool),
                        "gallery_total": sum(1 for d in pool if d.gallery == norm_gal),
                        "unused_remaining": len(unused),
                        "unused_after_select": unused_after,
                        "pool_low_water_alert": low_water,
                        "selected_draft": asdict(selected) if selected else None,
                        "content_gates_pass": ok,
                        "gates": [asdict(g3), asdict(g4), asdict(g5)],
                    },
                    ensure_ascii=False,
                    indent=2,
                )
            )
        else:
            _print_next_draft(norm_gal, pool, selected, len(unused), low_water, g3, g4, g5)
        return 0 if ok else 1

    if args.check_gates or True:
        galleries = list(APPROVED_GALLERIES.keys()) if args.gallery.strip().lower() == "all" else [args.gallery]
        logged_in_opt: bool | None = None
        if args.logged_in:
            logged_in_opt = True
        elif args.logged_out:
            logged_in_opt = False

        reports = [
            evaluate_daily_loop(
                gallery=gal,
                playbook_path=args.playbook,
                target_date=args.date,
                logged_in=logged_in_opt,
                page_url=args.page_url,
                page_text=args.page_text,
                live=args.live,
                registry_path=args.registry,
            )
            for gal in galleries
        ]
        if args.json:
            payload = asdict(reports[0]) if len(reports) == 1 else {"reports": [asdict(r) for r in reports]}
            print(json.dumps(payload, ensure_ascii=False, indent=2))
        else:
            for idx, rep in enumerate(reports):
                if idx > 0:
                    print("")
                _print_gate_report(rep)

        if any(r.decision == "STOP_CAPTCHA_OR_AUTH" for r in reports):
            return 2
        if any(r.decision in ("BLOCKED_GATE_FAILED", "POOL_EMPTY") for r in reports):
            return 1
        return 0


if __name__ == "__main__":
    raise SystemExit(main())
