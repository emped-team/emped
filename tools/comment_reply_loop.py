#!/usr/bin/env python3
"""BioForge x HeroCraft [AX Team + #12] Comment Auto-Check & Natural Reply Loop Guardrail Tool.

Implements CEO Directive 0945_P1 + 0955_P0 + 1012_P1 (2026-12-04) for the daily 12:00 & 20:00 KST
(`0 12,20 * * *`, IsDaemon=true) comment monitoring and natural reply loop across:
  1. BioForge Naver Blog (`https://blog.naver.com/bioforgedev`, profile `bioforge_main`)
  2. GetComCa Free Board (`https://cafe.naver.com/irisflag`, profile `getcomca_personal`)
  3. Approved DC Inside 2 Galleries (`getampedfight` 공방 미니 + `lostsaga` 로사 마갤,
     profile `getcomca_personal`, DC 고닉/반고닉 로그인 필수 · 유동 답글 금지 ·
     `mini/getamped` & `board/getamped` 명시 제외 · ZERO login/CAPTCHA bypass).

Python 3 standard-library-only verification & orchestration engine providing:
  - `--list-targets`: Auto-parses live tracked URLs (blog, getcomca, approved DC 2 galleries)
    from `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` §4 (`mini/getamped` & `board/getamped` excluded).
  - `--validate-draft`: Evaluates a candidate reply (and optional parent comment / child authors /
    live snapshot / rate count) against all 5 mandatory safety guardrails, CEO 0955_P0 'ㅋㅋ'
    tone guard, and CEO 1012_P1 DC troll ignore rule (`SKIP_IGNORE_TROLL_DC`).
  - `--evaluate-batch`: Evaluates a JSON list of scraped comment threads in one pass, enforcing
    `MAX_REPLIES_PER_CHANNEL = 5` and producing CEO escalation reports / DC troll skip decisions.
  - `--self-test`: Runs offline verification covering parser, all 5 guardrails, 'ㅋㅋ' tone guard,
    and DC approved-gallery parsing + `SKIP_IGNORE_TROLL_DC`.

5 Mandatory Safety Guardrails + Cross-Channel 'ㅋㅋ' Sarcasm-Risk Hard Rule (NEVER VIOLATED):
  1. Duplicate Reply Block (`SKIP_ALREADY_REPLIED`):
     Blocks replying if parent author or any existing child-comment author matches our own accounts
     (`커먼쨱깃`, `wjdgur2531`, `BioForge`, `bioforge_lab`, `bioforgedev`, `bio`).
  2. Sensitive / Dispute / Ambiguous Escalation (`ESCALATE_TO_CEO`):
     Profanity, hostility/sarcasm, promo/AI suspicion, personal privacy probing, moderation/policy/legal
     inquiries, or ambiguous/link-only comments immediately halt auto-reply and emit a CEO report block.
  3. GetComCa / DC Stage 0 Reply Validator (`REJECT_DRAFT` / `REJECT_TONE_KK_SARCASM_RISK`):
     Enforces 0 mentions of HeroCraft/BioForge/EMPED/dev/AI/links, 0 emojis, 0 exaggerated cosplay
     endings (`~심동`/`~있잖슴까`/`형님들`), 1-line plain GetAmped user tone, and hard-blocks any
     `'ㅋ'`/`'ㅋㅋ'`/`'ㅋㅋㅋ'` in replies to others (`REJECT_TONE_KK_SARCASM_RISK`).
     Cafe polite replies allow plain declarative endings (`~네요`, `~군요`, `~감사합니다!`) or restrained
     `ㅎㅎ`; DC pre-approved replies allow plain casual endings (`~함`, `~임?`, `~네`, `ㅇㅇ`, `ㄷㄷ`).
  4. BioForge Blog Reply Validator (`REJECT_DRAFT` / `REJECT_TONE_KK_SARCASM_RISK`):
     Enforces 1~2 lines of polite Korean developer/bioinformatics tone (존댓말, restrained `ㅎㅎ` only),
     hard-blocks `'ㅋ'`/`'ㅋㅋ'`/`'ㅋㅋㅋ'` (`REJECT_TONE_KK_SARCASM_RISK`), 0 emojis, 0 AI-tells/chatbot
     closings, 0 third-party IP, 0 retired `EMPED`, 0 spam/PII.
  5. Rate-Limit & Compliance Guard:
     Hard cap `MAX_REPLIES_PER_CHANNEL = 5` per run; immediate halt (`LOGIN_REQUIRED` / `WRONG_ACCOUNT`)
     on CAPTCHA, login, 2FA, or cross-profile contamination. Zero auth bypass, zero password storage.

Usage:
  py tools/comment_reply_loop.py --self-test
  py tools/comment_reply_loop.py --list-targets
  py tools/comment_reply_loop.py --list-targets --json
  py tools/comment_reply_loop.py --validate-draft --channel getcomca --draft "추천 감사합니다 한번 써볼게요!"
  py tools/comment_reply_loop.py --validate-draft --channel blog --comment "재밌게 봤어요!" --draft "읽어주셔서 감사합니다. 다음 편도 준비해볼게요."
  py tools/comment_reply_loop.py --validate-draft --channel dc --draft "ㅇㅇ 저녁 시간대가 제일 잘 잡힘"
  py tools/comment_reply_loop.py --evaluate-batch threads.json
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


KST = timezone(timedelta(hours=9))
TOOLS_DIR = Path(__file__).resolve().parent
REPO_ROOT_DEFAULT = TOOLS_DIR.parent
DEFAULT_PLAYBOOK_REL = Path("docs/marketing/COMMUNITY_PR_PLAYBOOK.md")

MAX_REPLIES_PER_CHANNEL = 5
CRON_SCHEDULE_KST = "0 12,20 * * *"

APPROVED_DC_GALLERIES: dict[str, dict[str, str]] = {
    "getampedfight": {
        "gallery_id": "getampedfight",
        "gallery_type": "mini",
        "name": "DC 겟앰프드 공방 미니",
        "list_url": "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
    },
    "lostsaga": {
        "gallery_id": "lostsaga",
        "gallery_type": "mgallery",
        "name": "DC 로스트사가 마이너 갤러리",
        "list_url": "https://gall.dcinside.com/mgallery/board/lists/?id=lostsaga",
    },
}

CHANNEL_CONFIG: dict[str, dict[str, str]] = {
    "blog": {
        "name": "BioForge 네이버 블로그",
        "profile_key": "bioforge_main",
        "profile_id": "04e0e5e8-9a80-404a-812e-a019bc6f6020",
        "expected_account": "bioforge_lab",
        "display_name": "BioForge",
        "base_url": "https://blog.naver.com/bioforgedev",
    },
    "getcomca": {
        "name": "겟콤카 자유게시판",
        "profile_key": "getcomca_personal",
        "profile_id": "9afb11bc-c18e-49b6-b900-26dada2cc451",
        "expected_account": "wjdgur2531",
        "display_name": "커먼쨱깃",
        "base_url": "https://cafe.naver.com/irisflag",
    },
    "dc": {
        "name": "DC 승인 2개 갤러리 (getampedfight 공방 미니 · lostsaga 로사 마갤)",
        "profile_key": "getcomca_personal",
        "profile_id": "9afb11bc-c18e-49b6-b900-26dada2cc451",
        "expected_account": "CEO DC 고닉/반고닉 (로그인 필수 · 유동 금지)",
        "display_name": "DC_GONIK",
        "base_url": "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
    },
}

# ---------------------------------------------------------------------------
# Guardrail 1: Own author identities (Duplicate reply prevention)
# ---------------------------------------------------------------------------
OWN_AUTHOR_EXACT: frozenset[str] = frozenset(
    {
        "커먼쨱깃",
        "wjdgur2531",
        "bioforge",
        "bioforge_lab",
        "bioforgedev",
        "bio",
        "바이오포지",
    }
)
OWN_AUTHOR_SUBSTRINGS: tuple[str, ...] = (
    "커먼쨱깃",
    "wjdgur2531",
    "bioforge_lab",
    "bioforgedev",
    "bioforge",
    "바이오포지",
)

# ---------------------------------------------------------------------------
# Guardrail 2: Sensitive / Dispute / Ambiguous parent comment patterns
# ---------------------------------------------------------------------------
SENSITIVE_COMMENT_RULES: tuple[tuple[str, str, re.Pattern[str]], ...] = (
    (
        "PROFANITY_OR_INSULT",
        "욕설·비하·인신공격 표현 감지",
        re.compile(
            r"(?i)(?:씨발|시발|ㅅㅂ|ㅆㅂ|병신|ㅂㅅ|개새|새끼|지랄|ㅈㄹ|꺼져|닥쳐|"
            r"미친놈|미친년|좆|ㅈ같|애미|느금|개소리|헛소리|빡대가리|역겹|쓰레기\s*(?:글|새끼|놈))"
        ),
    ),
    (
        "HOSTILE_OR_SARCASM",
        "시비·비꼬기·조롱·분쟁 소지 감지",
        re.compile(
            r"(?i)(?:어쩌라고|누가\s*물어|안물안궁|안물|안궁|관종|어그로|주작|구라|"
            r"사기꾼|사기치|거짓말|허언|자화자찬|웃기고\s*있네|꼴값|뇌피셜|"
            r"적당히\s*해|그만\s*좀|속\s*보이네|티\s*나네|신고\s*(?:했|할|각)|차단\s*(?:했|함)|박제)"
        ),
    ),
    (
        "DC_TROLL_OR_DISPUTE",
        "DC 어그로·분탕·고로시·저격·시비 분쟁 댓글 감지",
        re.compile(
            r"(?i)(?:분탕|고로시|저격\s*(?:함|한다|각|글)?|유동충|근첩|갤망|"
            r"ㅉㅉ|한심하|찐따|시비\s*(?:거|걸|냐)|싸우자|나가\s*뒤|꺼지|갱차\s*각|병먹금)"
        ),
    ),
    (
        "PROMO_OR_AI_SUSPICION",
        "홍보·바이럴·알바·AI 봇 의심 지적 감지",
        re.compile(
            r"(?i)(?:홍보\s*(?:충|글|인가|아님|아니|티|하러|목적|냄새)?|바이럴|알바\s*(?:인가|아니|네|같)?|"
            r"뒷광고|광고\s*(?:글|인가|아님|아니|티|네)|협찬|스팸|매크로|작업\s*계정|계정\s*작업|"
            r"타\s*게임\s*홍보|봇\s*(?:인가|아니|같|이네)|AI\s*(?:가\s*썼|글|봇|티|복붙|작성)|"
            r"(?<![A-Za-z])(?:ChatGPT|GPT)(?![A-Za-z])\s*(?:로|가|티|냄새|복붙)?)"
        ),
    ),
    (
        "PERSONAL_PRIVACY_QUESTION",
        "구체적 개인 신상·연락처·소속 질문 감지",
        re.compile(
            r"(?i)(?:어느\s*(?:학교|대학|대학원|연구실|랩실|랩|회사|동네)|"
            r"(?:학교|대학원|연구실|랩실|회사)\s*(?:어디|이름|알려|이세요|인가요|어디세)|"
            r"본명|실명|전화번호|연락처|카톡\s*(?:아이디|알려|주세|가능)|오픈채팅|개인\s*디스코드|"
            r"사는\s*곳|몇\s*살|나이가\s*어떻게|신상|주소\s*알려|얼굴\s*공개\s*언제)"
        ),
    ),
    (
        "POLICY_OR_MODERATION_INQUIRY",
        "운영·규정·약관·저작권·비즈니스 문의 감지",
        re.compile(
            r"(?i)(?:약관|규정|게시판\s*규칙|공지\s*위반|저작권|상표권|초상권|라이선스|"
            r"법적|소송|고소|운영진|스태프|관리자\s*(?:호출|문의|님)|제재|강퇴|활동정지|"
            r"삭제\s*요청|블라인드|환불|결제\s*문의|과금\s*정책|협업\s*문의|투자\s*문의|"
            r"제휴\s*문의|외주\s*문의|채용\s*문의|스폰서|정식\s*출시일)"
        ),
    ),
    (
        "EXTERNAL_LINK_IN_COMMENT",
        "댓글 내 외부 URL 포함(스팸/피싱/맥락 확인 필요)",
        re.compile(r"(?i)(?:https?://|www\.|[a-z0-9-]+\.(?:com|net|kr|io|gg|me)/)"),
    ),
)

# CEO Directive 1012_P1: On DC galleries, trolls / profanity / hostility / disputes are
# strictly ignored/skipped (`SKIP_IGNORE_TROLL_DC` — never argue back).
DC_TROLL_IGNORE_CODES: frozenset[str] = frozenset(
    {
        "PROFANITY_OR_INSULT",
        "HOSTILE_OR_SARCASM",
        "DC_TROLL_OR_DISPUTE",
    }
)
DC_ESCALATE_PRIORITY_CODES: frozenset[str] = frozenset(
    {
        "PROMO_OR_AI_SUSPICION",
        "PERSONAL_PRIVACY_QUESTION",
        "POLICY_OR_MODERATION_INQUIRY",
    }
)

# ---------------------------------------------------------------------------
# Guardrail 3 & 4: Emoji, Cosplay, Stage 0, AI-Tell, Brand/IP/PII & 'ㅋㅋ' Tone Guard
# ---------------------------------------------------------------------------
# CEO Directive 0955_P0: Hard-block 'ㅋ'/'ㅋㅋ'/'ㅋㅋㅋ' in replies to other users'
# comments, opinions, or info to prevent sarcasm/condescension ("긁힘") misunderstandings.
TONE_KK_SARCASM_RE = re.compile(r"ㅋ+(?:[\s.!?~…]*ㅋ+)*")

EMOJI_AND_DECOR_RE = re.compile(
    "["
    "\U0001F1E0-\U0001F1FF"  # flags
    "\U0001F300-\U0001FAFF"  # pictographs, emoticons, symbols
    "\u2600-\u27BF"          # misc symbols & dingbats
    "\u2300-\u23FF"          # technical symbols (alarm clock, etc.)
    "\u2B00-\u2BFF"          # stars/arrows
    "\uFE0F\u200D"           # variation selector-16 / ZWJ
    "■□◆◇▶▷◀◁★☆●○♠♣♥♦"
    "]"
)

COSPLAY_SPEECH_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "COSPLAY_ENDING",
        re.compile(
            r"(?:심동|심더|습다|슴돠|있잖슴까|하심까|듯함다|함다|합니뚠|합니동|그립심동|안녕하심까|"
            r"[가-힣]+(?:네용|줘용|할게용|감사해용|했습다|갔심동|합니당|습니당))"
        ),
    ),
    (
        "COSPLAY_ADDRESS",
        re.compile(r"(?<![가-힣])(?:형님들|형님|선생님들|고수님들|고수\s*형님)(?![가-힣])"),
    ),
)

STAGE0_FORBIDDEN_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "OWN_BRAND_OR_GAME",
        re.compile(
            r"(?i)(?:herocraft|히어로\s*크래프트|bioforge|바이오\s*포지|"
            r"(?<![A-Za-z0-9_/-])emped(?![A-Za-z0-9_/-])|임페드)"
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
        "AI_MENTION",
        re.compile(
            r"(?i)(?:(?<![A-Za-z])(?:ai|gpt|chatgpt|claude|gemini|llm)(?![A-Za-z])|"
            r"에이아이|인공지능|챗지피티|클로드|제미나이|에이전트|프롬프트|자동화)"
        ),
    ),
    (
        "LINK_OR_CHANNEL_PROMO",
        re.compile(
            r"(?i)(?:https?://|www\.|\b[a-z0-9-]+\.(?:com|net|kr|io|gg|me)\b|"
            r"블로그|유튜브|인스타|릴스|쇼츠|디스코드|오픈채팅|단톡|프로필\s*링크|채널\s*놀러)"
        ),
    ),
    (
        "PRIVATE_SERVER_OR_UNOFFICIAL",
        re.compile(
            r"(?i)(?:프리\s*서버|프리섭|사설\s*서버|사설섭|비공식\s*로그인|비공식\s*프로그램)"
        ),
    ),
)

BLOG_AI_TELL_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "AI_CHATBOT_CLOSING",
        re.compile(
            r"(?:소중한\s*(?:의견|댓글|피드백)\s*감사|방문해주셔서\s*감사|"
            r"앞으로도\s*더\s*나은\s*모습|많은\s*(?:관심|응원)\s*부탁|"
            r"편하게\s*알려주세요|궁금한\s*점이\s*있으시면|좋은\s*하루\s*되세요|행복한\s*하루|"
            r"유익한\s*정보|도움이\s*되셨길|읽어주셔서\s*진심으로\s*감사)"
        ),
    ),
    (
        "AI_OPENER_OR_TRANSITION",
        re.compile(
            r"(?:안녕하세요[,!.\s]+(?:BioForge|바이오포지)\s*공동창업자|"
            r"놀랍게도|흥미롭게도|인상적이게도|주목할\s*점은|"
            r"결론적으로|요약하자면|종합해보면|이것이\s*바로|하는\s*이유입니다|"
            r"단순한\s+\S+\s*(?:이|가)\s*아니라|를\s*넘어)"
        ),
    ),
    (
        "AI_TRANSLATIONESE_OR_HYPE",
        re.compile(
            r"(?:되어집니다|되어지고|에\s*의해\s|혁신적인|획기적인|압도적인|폭발적인|완벽한\s*(?:밸런스|경험|환경))"
        ),
    ),
)

BLOG_SPAM_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    (
        "SPAM_OR_PROMO_LINK",
        re.compile(
            r"(?i)(?:https?://|www\.|서이추|답방|맞구독|무료\s*배포|지금\s*바로|"
            r"할인\s*코드|클릭하세요|오픈채팅|카톡\s*문의|텔레그램)"
        ),
    ),
)

RETIRED_BRAND_RE = re.compile(r"(?i)(?<![A-Za-z0-9_/-])EMPED(?![A-Za-z0-9_/-])|임페드")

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
        "OTHER_GAME_TITLE_IP",
        re.compile(r"(?<![가-힣A-Za-z])(?:겟앰프드|겟앰|로스트사가|로사)(?![가-힣A-Za-z])"),
    ),
)

PII_SECRET_PATTERNS: tuple[tuple[str, re.Pattern[str]], ...] = (
    ("EMAIL_PII", re.compile(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}")),
    ("PHONE_PII", re.compile(r"(?<!\d)01[016789]-?\d{3,4}-?\d{4}(?!\d)")),
    ("PERSONAL_ID_PII", re.compile(r"(?i)\b(?:wjdgur2531|wjdgur2255|wjdgu)\b")),
    ("WINDOWS_USER_PATH_PII", re.compile(r"(?i)C:\\Users\\[A-Za-z0-9._-]+")),
    ("API_TOKEN_SECRET", re.compile(r"\b(?:sk-[A-Za-z0-9]{16,}|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|AIza[0-9A-Za-z\-_]{20,})\b")),
)

# ---------------------------------------------------------------------------
# Guardrail 5: Auth / CAPTCHA / 2FA / Wrong-Account Detection (0% bypass)
# ---------------------------------------------------------------------------
AUTH_CHALLENGE_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r"(?i)verify\s+you\s+are\s+human"),
    re.compile(r"(?i)\b(?:recaptcha|hcaptcha|turnstile|arkose)\b"),
    re.compile(r"(?i)\bcaptcha\b"),
    re.compile(r"(?i)two-factor|2-step\s+verification|enter\s+(?:the\s+)?verification\s+code"),
    re.compile(r"보안문자|자동입력\s*방지|2단계\s*인증|새로운\s*기기\s*로그인"),
)

LOGIN_REQUIRED_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r"(?i)nid\.naver\.com/nidlogin"),
    re.compile(r"(?i)sign\.dcinside\.com"),
    re.compile(r"(?i)/login(?:[/?#]|$)"),
    re.compile(r'(?:link|button)\s+"로그인"'),
    re.compile(r'textbox\s+"식별\s*코드"'),
    re.compile(r"로그인이\s*필요합니다|로그인을\s*해주세요|로그인\s*후\s*이용"),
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


def _strip_md(text: str) -> str:
    cleaned = text.strip()
    cleaned = re.sub(r"`([^`]*)`", r"\1", cleaned)
    cleaned = re.sub(r"\*\*([^*]*)\*\*", r"\1", cleaned)
    cleaned = re.sub(r"\*([^*]*)\*", r"\1", cleaned)
    return " ".join(cleaned.split())


def parse_approved_dc_post_url(text: str) -> tuple[str, str, str] | None:
    """Extract an approved DC Inside post URL `(canonical_url, gallery_id, post_id)`.

    Approved whitelist (CEO 1012_P1):
      - `mini` gallery: `id=getampedfight`
      - `mgallery` gallery: `id=lostsaga`
    Explicitly excludes `mini/getamped` and `board/getamped`.
    """
    for m in re.finditer(
        r"https?://gall\.dcinside\.com/(mini|mgallery|board)/board/view/\?[^\s|)`\"<>]+",
        text or "",
        flags=re.IGNORECASE,
    ):
        raw_url = m.group(0).rstrip(".,;]")
        gall_type = m.group(1).lower()
        parsed = urlparse(raw_url)
        qs = parse_qs(parsed.query)
        gid = (qs.get("id", [""])[0] or "").strip().lower()
        post_no = (qs.get("no", [""])[0] or "").strip()
        if not re.fullmatch(r"\d+", post_no):
            continue
        cfg = APPROVED_DC_GALLERIES.get(gid)
        if not cfg:
            continue
        if cfg["gallery_type"] != gall_type:
            continue
        canonical = f"https://gall.dcinside.com/{gall_type}/board/view/?id={gid}&no={post_no}"
        return (canonical, gid, post_no)
    return None


def infer_channel_from_url(url: str) -> str | None:
    u = (url or "").strip().lower()
    if "blog.naver.com/bioforgedev" in u:
        return "blog"
    if "cafe.naver.com/irisflag" in u:
        return "getcomca"
    if "gall.dcinside.com/" in u:
        if parse_approved_dc_post_url(url) is not None:
            return "dc"
        parsed = urlparse(u)
        qs = parse_qs(parsed.query)
        gid = (qs.get("id", [""])[0] or "").strip().lower()
        if gid == "getampedfight" and "/mini/" in parsed.path:
            return "dc"
        if gid == "lostsaga" and "/mgallery/" in parsed.path:
            return "dc"
        return None
    return None


@dataclass
class TrackedTarget:
    row_num: str
    channel: str  # "blog" | "getcomca" | "dc"
    channel_label: str
    profile_key: str
    profile_id: str
    expected_account: str
    display_name: str
    published_date: str
    post_id: str
    url: str
    stage: str
    topic: str
    views: str
    comments: str
    gallery_id: str = ""


@dataclass
class GuardrailViolation:
    guardrail: int
    code: str
    message: str
    matched: str = ""


@dataclass
class EvaluationResult:
    decision: str  # APPROVE | SKIP_ALREADY_REPLIED | SKIP_IGNORE_TROLL_DC | ESCALATE_TO_CEO | REJECT_DRAFT | REJECT_TONE_KK_SARCASM_RISK | RATE_LIMIT_REACHED | LOGIN_REQUIRED | WRONG_ACCOUNT
    channel: str
    post_url: str = ""
    parent_author: str = ""
    parent_comment: str = ""
    draft: str = ""
    reasons: list[GuardrailViolation] = field(default_factory=list)
    ceo_escalation_markdown: str = ""


# ---------------------------------------------------------------------------
# Playbook §4 Live Target Parser
# ---------------------------------------------------------------------------
def parse_tracker_targets(playbook_path: Path) -> list[TrackedTarget]:
    """Parse live blog, getcomca & approved DC (getampedfight/lostsaga) URLs from §4."""
    if not playbook_path.exists():
        return []
    text = playbook_path.read_text(encoding="utf-8", errors="replace")

    sec4_m = re.search(r"(?m)^## 4\.", text)
    if not sec4_m:
        return []
    sec4 = text[sec4_m.start() :]
    # Stop at the next top-level section (`## 5.`, `## 6.`) or subsection (`### 4.1`)
    next_bound = re.search(r"(?m)^(?:## \d+\.|### 4\.\d+)", sec4[5:])
    if next_bound:
        sec4 = sec4[: 5 + next_bound.start()]

    targets: list[TrackedTarget] = []
    seen_urls: set[str] = set()

    for raw_line in sec4.splitlines():
        line = raw_line.strip()
        if not line.startswith("|") or not line.endswith("|"):
            continue
        cols = [c.strip() for c in line.strip("|").split("|")]
        if len(cols) < 6:
            continue
        # Skip header & separator rows
        if all(re.match(r"^:?-{2,}:?$", c) for c in cols[:4]):
            continue
        if cols[0] == "#" or "게시물 URL" in cols[3]:
            continue

        url_cell = cols[3]
        blog_m = re.search(r"https://blog\.naver\.com/bioforgedev/(\d+)", url_cell)
        cafe_m = re.search(r"https://cafe\.naver\.com/irisflag/(\d+)", url_cell)
        dc_match = parse_approved_dc_post_url(url_cell)
        gallery_id = ""

        if blog_m:
            channel = "blog"
            url = blog_m.group(0)
            post_id = blog_m.group(1)
        elif cafe_m:
            channel = "getcomca"
            url = cafe_m.group(0)
            post_id = cafe_m.group(1)
        elif dc_match is not None:
            channel = "dc"
            url, gallery_id, post_id = dc_match
        else:
            continue

        if url in seen_urls:
            continue
        seen_urls.add(url)

        cfg = CHANNEL_CONFIG[channel]
        date_m = re.search(r"\d{4}-\d{2}-\d{2}(?:\s+\d{2}:\d{2})?", _strip_md(cols[1]))
        published_date = date_m.group(0) if date_m else _strip_md(cols[1])

        targets.append(
            TrackedTarget(
                row_num=_strip_md(cols[0]),
                channel=channel,
                channel_label=_strip_md(cols[2]),
                profile_key=cfg["profile_key"],
                profile_id=cfg["profile_id"],
                expected_account=cfg["expected_account"],
                display_name=cfg["display_name"],
                published_date=published_date,
                post_id=post_id,
                url=url,
                stage=_strip_md(cols[4]),
                topic=_strip_md(cols[5]),
                views=_strip_md(cols[6]) if len(cols) > 6 else "",
                comments=_strip_md(cols[7]) if len(cols) > 7 else "",
                gallery_id=gallery_id,
            )
        )

    return targets


# ---------------------------------------------------------------------------
# Guardrail 1: Duplicate Reply Detection
# ---------------------------------------------------------------------------
def is_own_author(author: str) -> tuple[bool, str]:
    raw = (author or "").strip()
    if not raw:
        return (False, "")
    norm = raw.lower()
    # Strip common Naver role badges like (작성자), (글쓴이), (주인장)
    base = re.sub(r"\s*[\(\[](?:작성자|글쓴이|주인장|블로그\s*주인|카페\s*매니저)[\)\]]\s*", "", norm).strip()
    if base in OWN_AUTHOR_EXACT or norm in OWN_AUTHOR_EXACT:
        return (True, raw)
    # Handle "bio (bioforgedev)" or "bio 내정보 보기"
    first_tok = re.split(r"[\s(\[]+", base)[0] if base else ""
    if first_tok in OWN_AUTHOR_EXACT and (first_tok != "bio" or "bioforge" in norm or base == "bio"):
        return (True, raw)
    for token in OWN_AUTHOR_SUBSTRINGS:
        if token in norm:
            return (True, raw)
    return (False, "")


def check_duplicate_reply(
    parent_author: str = "",
    child_authors: list[str] | None = None,
) -> list[GuardrailViolation]:
    violations: list[GuardrailViolation] = []
    is_self_parent, matched_parent = is_own_author(parent_author)
    if is_self_parent:
        violations.append(
            GuardrailViolation(
                guardrail=1,
                code="SELF_PARENT_COMMENT",
                message=f"부모 댓글 작성자({matched_parent})가 본인 계정입니다 — 자문자답 스킵.",
                matched=matched_parent,
            )
        )
    for child in child_authors or []:
        is_self_child, matched_child = is_own_author(child)
        if is_self_child:
            violations.append(
                GuardrailViolation(
                    guardrail=1,
                    code="ALREADY_REPLIED_BY_OWN_ACCOUNT",
                    message=f"하위 답글 작성자 목록에 이미 본인 계정({matched_child})이 존재합니다 — 중복 답글 차단.",
                    matched=matched_child,
                )
            )
    return violations


# ---------------------------------------------------------------------------
# Guardrail 2: Sensitive / Dispute / Ambiguous Comment Escalation
# ---------------------------------------------------------------------------
def check_parent_comment_sensitivity(parent_comment: str | None) -> list[GuardrailViolation]:
    if parent_comment is None:
        return []
    text = parent_comment.strip()
    violations: list[GuardrailViolation] = []

    if not text:
        return [
            GuardrailViolation(
                guardrail=2,
                code="AMBIGUOUS_EMPTY_COMMENT",
                message="부모 댓글 본문이 비어 있어 자동 응대 불가 — CEO 확인 필요.",
            )
        ]

    # Symbols/punctuation only (no Hangul/alphanumeric meaning)
    meaningful = re.sub(r"[^가-힣A-Za-z0-9]", "", text)
    if not meaningful:
        violations.append(
            GuardrailViolation(
                guardrail=2,
                code="AMBIGUOUS_SYMBOLS_ONLY",
                message="기호·물음표만 있는 모호한 댓글 — 오해 방지를 위해 CEO 확인 필요.",
                matched=text[:40],
            )
        )

    for code, desc, pattern in SENSITIVE_COMMENT_RULES:
        m = pattern.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=2,
                    code=code,
                    message=desc,
                    matched=m.group(0),
                )
            )

    return violations


def format_ceo_escalation_markdown(
    channel: str,
    post_url: str,
    parent_author: str,
    parent_comment: str,
    reasons: list[GuardrailViolation],
    recommended_draft: str = "",
) -> str:
    cfg = CHANNEL_CONFIG.get(channel, {})
    ch_name = cfg.get("name", channel)
    reason_lines = "; ".join(f"`{r.code}` ({r.message})" for r in reasons)
    lines = [
        "> [!WARNING]",
        f"> ### [ESCALATE_TO_CEO] 자동 답글 중단 · CEO 수동 판단 필요 ({now_kst_str()})",
        f"> - **채널:** {ch_name} (`{channel}`)",
        f"> - **게시물 URL:** {post_url or '(미지정)'}",
        f"> - **댓글 작성자:** `{parent_author or '(미상)'}`",
        f"> - **댓글 원문:** `{parent_comment.strip()}`",
        f"> - **자동 중단 사유:** {reason_lines}",
        f"> - **추천 초안 (자동 게시 안 함):** {recommended_draft.strip() if recommended_draft.strip() else '(수동 검토 후 직접 작성 권장)'}",
    ]
    return "\n".join(lines)


# ---------------------------------------------------------------------------
# Cross-Channel Tone Guard (CEO Directive 0955_P0): Hard-block 'ㅋㅋ' sarcasm risk
# ---------------------------------------------------------------------------
def check_tone_kk_sarcasm_risk(draft: str, guardrail: int) -> list[GuardrailViolation]:
    """Hard-block 'ㅋ'/'ㅋㅋ'/'ㅋㅋㅋ' in replies to others' comments/opinions/info (CEO 0955_P0).

    Cafe/blog polite replies must use plain declarative endings (~네요, ~군요, ~감사합니다!)
    or restrained 'ㅎㅎ'. Pre-approved DC replies allow plain casual endings (~함, ~임?, ~네, ㅇㅇ, ㄷㄷ).
    """
    m = TONE_KK_SARCASM_RE.search(draft or "")
    if not m:
        return []
    return [
        GuardrailViolation(
            guardrail=guardrail,
            code="REJECT_TONE_KK_SARCASM_RISK",
            message=(
                "타인 댓글·의견·정보에 대한 답글에서 'ㅋㅋ'(문장 끝·관성적 ㅋㅋ/ㅋㅋㅋ 포함) 사용 금지 — "
                "비꼼/긁힘 오해 위험으로 하드 차단 (카페/블로그: 담백한 평서문 또는 절제된 'ㅎㅎ', "
                "DC: ~함/~임?/~네/ㅇㅇ/ㄷㄷ 사용)."
            ),
            matched=m.group(0),
        )
    ]


# ---------------------------------------------------------------------------
# Guardrail 3: GetComCa & DC Stage 0 Reply Validators
# ---------------------------------------------------------------------------
def validate_getcomca_stage0_reply(draft: str) -> list[GuardrailViolation]:
    violations: list[GuardrailViolation] = []
    text = (draft or "").strip()

    if not text:
        return [
            GuardrailViolation(
                guardrail=3,
                code="EMPTY_DRAFT",
                message="답글 초안이 비어 있습니다.",
            )
        ]

    violations.extend(check_tone_kk_sarcasm_risk(text, guardrail=3))

    lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
    if len(lines) != 1:
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="GETCOMCA_MULTI_LINE_FORBIDDEN",
                message=f"겟콤카 Stage 0 답글은 1줄 담백한 톤이어야 합니다 (현재 {len(lines)}줄).",
            )
        )

    if len(text) < 2 or len(text) > 85:
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="GETCOMCA_LENGTH_OUT_OF_RANGE",
                message=f"겟콤카 Stage 0 답글 길이는 2~85자여야 합니다 (현재 {len(text)}자).",
            )
        )

    for code, pat in STAGE0_FORBIDDEN_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=f"STAGE0_{code}",
                    message=f"겟콤카 Stage 0 절대 금지 주제(게임·스튜디오·개발·AI·링크) 감지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    em = EMOJI_AND_DECOR_RE.search(text)
    if em:
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="EMOJI_FORBIDDEN",
                message=f"겟콤카 Stage 0 답글에는 이모지·장식기호 0건 원칙입니다: '{em.group(0)}'",
                matched=em.group(0),
            )
        )

    for code, pat in COSPLAY_SPEECH_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=code,
                    message=f"과장된 코스프레체 어미/호칭 금지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    if re.search(r"!{2,}", text):
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="MARKETER_EXCLAMATION_SPAM",
                message="마케터식 느낌표 연타(!!) 금지.",
                matched="!!",
            )
        )

    for code, pat in BLOG_AI_TELL_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=code,
                    message=f"AI·챗봇 말투 감지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    for code, pat in PII_SECRET_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=code,
                    message=f"개인정보/민감 정보 노출 금지: '{m.group(0)[:24]}'",
                    matched=m.group(0)[:24],
                )
            )

    return violations


def validate_dc_stage0_reply(draft: str) -> list[GuardrailViolation]:
    """Validate CEO pre-approved DC Stage 0 reply (manual post only, zero auto-posting).

    Allows plain DC casual endings (~함, ~임?, ~네, ㅇㅇ, ㄷㄷ, ㄱㅅ) while hard-blocking
    habitual 'ㅋㅋ' sarcasm risk (REJECT_TONE_KK_SARCASM_RISK) and all Stage 0 forbidden topics.
    """
    violations: list[GuardrailViolation] = []
    text = (draft or "").strip()

    if not text:
        return [
            GuardrailViolation(
                guardrail=3,
                code="EMPTY_DRAFT",
                message="답글 초안이 비어 있습니다.",
            )
        ]

    violations.extend(check_tone_kk_sarcasm_risk(text, guardrail=3))

    lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
    if len(lines) != 1:
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="DC_MULTI_LINE_FORBIDDEN",
                message=f"DC Stage 0 답글은 1줄 담백한 톤이어야 합니다 (현재 {len(lines)}줄).",
            )
        )

    if len(text) < 2 or len(text) > 85:
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="DC_LENGTH_OUT_OF_RANGE",
                message=f"DC Stage 0 답글 길이는 2~85자여야 합니다 (현재 {len(text)}자).",
            )
        )

    for code, pat in STAGE0_FORBIDDEN_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=f"STAGE0_{code}",
                    message=f"DC Stage 0 절대 금지 주제(게임·스튜디오·개발·AI·링크) 감지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    em = EMOJI_AND_DECOR_RE.search(text)
    if em:
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="EMOJI_FORBIDDEN",
                message=f"DC Stage 0 답글에는 이모지·장식기호 0건 원칙입니다: '{em.group(0)}'",
                matched=em.group(0),
            )
        )

    for code, pat in COSPLAY_SPEECH_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=code,
                    message=f"과장된 코스프레체 어미/호칭 금지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    if re.search(r"!{2,}", text):
        violations.append(
            GuardrailViolation(
                guardrail=3,
                code="MARKETER_EXCLAMATION_SPAM",
                message="마케터식 느낌표 연타(!!) 금지.",
                matched="!!",
            )
        )

    for code, pat in BLOG_AI_TELL_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=code,
                    message=f"AI·챗봇 말투 감지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    for code, pat in PII_SECRET_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=3,
                    code=code,
                    message=f"개인정보/민감 정보 노출 금지: '{m.group(0)[:24]}'",
                    matched=m.group(0)[:24],
                )
            )

    return violations


# ---------------------------------------------------------------------------
# Guardrail 4: BioForge Blog Reply Validator
# ---------------------------------------------------------------------------
def _ends_with_polite_korean(text: str) -> bool:
    """Check whether a 1~2 line Korean blog reply uses polite honorifics (존댓말)."""
    cleaned = text.strip()
    # Allow an optional cheeky BioForge parenthetical aside at the end, e.g. "(진짜임)"
    cleaned = re.sub(r"\s*\([^()]{1,18}\)\s*$", "", cleaned).strip()
    # Strip trailing punctuation and text reactions (note: 'ㅋㅋ' is hard-blocked separately by check_tone_kk_sarcasm_risk)
    cleaned = re.sub(r"[\s.!?~…ㅋㅎㅠㅜㄷ]+$", "", cleaned).strip()
    if not cleaned:
        return False
    return bool(re.search(r"(?:요|니다|죠|시죠|세요|십쇼|십시오)$", cleaned))


def validate_blog_reply(draft: str) -> list[GuardrailViolation]:
    violations: list[GuardrailViolation] = []
    text = (draft or "").strip()

    if not text:
        return [
            GuardrailViolation(
                guardrail=4,
                code="EMPTY_DRAFT",
                message="답글 초안이 비어 있습니다.",
            )
        ]

    violations.extend(check_tone_kk_sarcasm_risk(text, guardrail=4))

    lines = [ln.strip() for ln in text.splitlines() if ln.strip()]
    if not (1 <= len(lines) <= 2):
        violations.append(
            GuardrailViolation(
                guardrail=4,
                code="BLOG_LINE_COUNT_OUT_OF_RANGE",
                message=f"BioForge 블로그 답글은 담백한 1~2줄이어야 합니다 (현재 {len(lines)}줄).",
            )
        )

    if len(text) < 8 or len(text) > 220:
        violations.append(
            GuardrailViolation(
                guardrail=4,
                code="BLOG_LENGTH_OUT_OF_RANGE",
                message=f"BioForge 블로그 답글 길이는 8~220자여야 합니다 (현재 {len(text)}자).",
            )
        )

    if not _ends_with_polite_korean(lines[-1] if lines else text):
        violations.append(
            GuardrailViolation(
                guardrail=4,
                code="POLITE_TONE_REQUIRED",
                message="BioForge 블로그 답글은 담백한 존댓말(해요체/합니다체)로 마무리해야 합니다.",
            )
        )

    em = EMOJI_AND_DECOR_RE.search(text)
    if em:
        violations.append(
            GuardrailViolation(
                guardrail=4,
                code="EMOJI_FORBIDDEN",
                message=f"BioForge 블로그 답글에는 이모지·장식기호 0건 원칙입니다: '{em.group(0)}'",
                matched=em.group(0),
            )
        )

    for code, pat in COSPLAY_SPEECH_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=4,
                    code=code,
                    message=f"블로그 답글에 카페 과장 코스프레체 금지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    for code, pat in BLOG_AI_TELL_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=4,
                    code=code,
                    message=f"AI투/챗봇 판박이 표현 금지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    if re.search(r"!{2,}", text) or text.count("!") >= 3:
        violations.append(
            GuardrailViolation(
                guardrail=4,
                code="EXCLAMATION_SPAM",
                message="느낌표 과용(연타 또는 3회 이상) 금지.",
            )
        )

    emped_m = RETIRED_BRAND_RE.search(text)
    if emped_m:
        violations.append(
            GuardrailViolation(
                guardrail=4,
                code="RETIRED_BRAND_EMPED",
                message=f"대외 퇴출 브랜드명 노출 금지(HeroCraft/BioForge 사용): '{emped_m.group(0)}'",
                matched=emped_m.group(0),
            )
        )

    for code, pat in THIRD_PARTY_IP_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=4,
                    code=code,
                    message=f"제3자 IP 명칭 노출 금지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    for code, pat in BLOG_SPAM_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=4,
                    code=code,
                    message=f"스팸/홍보성 링크·문구 금지: '{m.group(0)}'",
                    matched=m.group(0),
                )
            )

    for code, pat in PII_SECRET_PATTERNS:
        m = pat.search(text)
        if m:
            violations.append(
                GuardrailViolation(
                    guardrail=4,
                    code=code,
                    message=f"개인정보/민감 정보 노출 금지: '{m.group(0)[:24]}'",
                    matched=m.group(0)[:24],
                )
            )

    return violations


# ---------------------------------------------------------------------------
# Guardrail 5: Rate Limit & Auth/CAPTCHA Compliance Check
# ---------------------------------------------------------------------------
def check_auth_and_compliance(
    channel: str,
    page_url: str = "",
    page_text: str = "",
) -> tuple[str | None, list[GuardrailViolation]]:
    combined = f"{page_url}\n{page_text}"
    if not combined.strip():
        return (None, [])

    # 1. CAPTCHA / 2FA / Anti-bot challenge -> NEVER bypass, halt immediately
    for pat in AUTH_CHALLENGE_PATTERNS:
        m = pat.search(combined)
        if m:
            return (
                "LOGIN_REQUIRED",
                [
                    GuardrailViolation(
                        guardrail=5,
                        code="AUTH_CHALLENGE_DETECTED_NO_BYPASS",
                        message="CAPTCHA/2FA/보안문자 감지 — 즉시 중단 (우회 0%).",
                        matched=m.group(0),
                    )
                ],
            )

    # 2. Login redirect or logged-out UI -> halt immediately
    for pat in LOGIN_REQUIRED_PATTERNS:
        m = pat.search(combined)
        if m:
            return (
                "LOGIN_REQUIRED",
                [
                    GuardrailViolation(
                        guardrail=5,
                        code="LOGIN_REQUIRED_DETECTED",
                        message="로그아웃 또는 로그인 요구 화면 감지 — 즉시 중단 (수동 로그인 필요).",
                        matched=m.group(0),
                    )
                ],
            )

    # 3. Cross-profile account isolation check
    low = combined.lower()
    if channel == "blog" and ("wjdgur2531" in low or "커먼쨱깃" in combined):
        return (
            "WRONG_ACCOUNT",
            [
                GuardrailViolation(
                    guardrail=5,
                    code="WRONG_ACCOUNT_PERSONAL_ON_BLOG",
                    message="BioForge 블로그 작업 중 개인 계정(wjdgur2531/커먼쨱깃) 감지 — 즉시 중단.",
                )
            ],
        )
    if channel == "getcomca" and ("bioforge_lab" in low or 'link "bio 내정보 보기"' in page_text):
        return (
            "WRONG_ACCOUNT",
            [
                GuardrailViolation(
                    guardrail=5,
                    code="WRONG_ACCOUNT_BIOFORGE_ON_CAFE",
                    message="겟콤카 작업 중 BioForge 계정(bioforge_lab) 감지 — 프로필 분리 원칙 위반으로 즉시 중단.",
                )
            ],
        )

    return (None, [])


def check_rate_limit(channel: str, replied_count: int) -> list[GuardrailViolation]:
    if replied_count >= MAX_REPLIES_PER_CHANNEL:
        return [
            GuardrailViolation(
                guardrail=5,
                code="MAX_REPLIES_PER_CHANNEL_REACHED",
                message=(
                    f"채널({channel}) 1회 최대 답글 상한({MAX_REPLIES_PER_CHANNEL}건) 도달 "
                    f"(현재 {replied_count}건) — 속도 제한으로 중단."
                ),
            )
        ]
    return []


# ---------------------------------------------------------------------------
# Unified 5-Guardrail Evaluation Engine
# ---------------------------------------------------------------------------
def evaluate_reply_candidate(
    channel: str,
    draft: str,
    *,
    post_url: str = "",
    parent_author: str = "",
    parent_comment: str | None = None,
    child_authors: list[str] | None = None,
    replied_count: int = 0,
    page_url: str = "",
    page_text: str = "",
) -> EvaluationResult:
    if channel not in CHANNEL_CONFIG:
        return EvaluationResult(
            decision="REJECT_DRAFT",
            channel=channel,
            post_url=post_url,
            parent_author=parent_author,
            parent_comment=parent_comment or "",
            draft=draft,
            reasons=[
                GuardrailViolation(
                    guardrail=5,
                    code="UNKNOWN_CHANNEL",
                    message=f"지원하지 않는 채널입니다: '{channel}' (허용: blog, getcomca, dc).",
                )
            ],
        )

    # Guardrail 5A: Auth / CAPTCHA / Wrong Account (highest priority)
    auth_decision, auth_violations = check_auth_and_compliance(
        channel=channel, page_url=page_url, page_text=page_text
    )
    if auth_decision is not None:
        return EvaluationResult(
            decision=auth_decision,
            channel=channel,
            post_url=post_url,
            parent_author=parent_author,
            parent_comment=parent_comment or "",
            draft=draft,
            reasons=auth_violations,
        )

    # Guardrail 1: Duplicate Reply Check
    dup_violations = check_duplicate_reply(
        parent_author=parent_author, child_authors=child_authors
    )
    if dup_violations:
        return EvaluationResult(
            decision="SKIP_ALREADY_REPLIED",
            channel=channel,
            post_url=post_url,
            parent_author=parent_author,
            parent_comment=parent_comment or "",
            draft=draft,
            reasons=dup_violations,
        )

    # Guardrail 2: Sensitive / Dispute / Ambiguous Parent Comment Check
    # On DC approved galleries (1012_P1): trolls / profanity / hostility / disputes are
    # strictly ignored/skipped (`SKIP_IGNORE_TROLL_DC` — never argue back).
    sens_violations = check_parent_comment_sensitivity(parent_comment)
    if sens_violations:
        codes = {v.code for v in sens_violations}
        if (
            channel == "dc"
            and bool(codes & DC_TROLL_IGNORE_CODES)
            and not bool(codes & DC_ESCALATE_PRIORITY_CODES)
        ):
            return EvaluationResult(
                decision="SKIP_IGNORE_TROLL_DC",
                channel=channel,
                post_url=post_url,
                parent_author=parent_author,
                parent_comment=parent_comment or "",
                draft=draft,
                reasons=sens_violations,
            )
        esc_md = format_ceo_escalation_markdown(
            channel=channel,
            post_url=post_url,
            parent_author=parent_author,
            parent_comment=parent_comment or "",
            reasons=sens_violations,
            recommended_draft=draft,
        )
        return EvaluationResult(
            decision="ESCALATE_TO_CEO",
            channel=channel,
            post_url=post_url,
            parent_author=parent_author,
            parent_comment=parent_comment or "",
            draft=draft,
            reasons=sens_violations,
            ceo_escalation_markdown=esc_md,
        )

    # Guardrail 5B: Rate-Limit Check (per-channel 5/run cap)
    rate_violations = check_rate_limit(channel=channel, replied_count=replied_count)
    if rate_violations:
        return EvaluationResult(
            decision="RATE_LIMIT_REACHED",
            channel=channel,
            post_url=post_url,
            parent_author=parent_author,
            parent_comment=parent_comment or "",
            draft=draft,
            reasons=rate_violations,
        )

    # Guardrail 3 / 4: Channel-Specific Reply Tone & Policy Validator (+ 0955_P0 'ㅋㅋ' hard block)
    if channel == "getcomca":
        draft_violations = validate_getcomca_stage0_reply(draft)
    elif channel == "dc":
        draft_violations = validate_dc_stage0_reply(draft)
    else:
        draft_violations = validate_blog_reply(draft)

    if draft_violations:
        has_kk_sarcasm = any(
            v.code == "REJECT_TONE_KK_SARCASM_RISK" for v in draft_violations
        )
        decision = "REJECT_TONE_KK_SARCASM_RISK" if has_kk_sarcasm else "REJECT_DRAFT"
        return EvaluationResult(
            decision=decision,
            channel=channel,
            post_url=post_url,
            parent_author=parent_author,
            parent_comment=parent_comment or "",
            draft=draft,
            reasons=draft_violations,
        )

    return EvaluationResult(
        decision="APPROVE",
        channel=channel,
        post_url=post_url,
        parent_author=parent_author,
        parent_comment=parent_comment or "",
        draft=draft.strip(),
        reasons=[],
    )


def evaluate_batch(items: list[dict[str, Any]]) -> dict[str, Any]:
    """Evaluate a list of candidate comment threads while tracking per-channel reply caps."""
    approved_counts: dict[str, int] = {"blog": 0, "getcomca": 0, "dc": 0}
    halted_channels: set[str] = set()
    results: list[EvaluationResult] = []

    for item in items:
        post_url = str(item.get("post_url", "")).strip()
        channel = str(item.get("channel") or infer_channel_from_url(post_url) or "").strip().lower()
        if channel in halted_channels:
            results.append(
                EvaluationResult(
                    decision="LOGIN_REQUIRED",
                    channel=channel,
                    post_url=post_url,
                    parent_author=str(item.get("parent_author", "")),
                    parent_comment=str(item.get("parent_comment", "")),
                    draft=str(item.get("draft", "")),
                    reasons=[
                        GuardrailViolation(
                            guardrail=5,
                            code="CHANNEL_HALTED_BY_PRIOR_AUTH_GATE",
                            message="선행 항목에서 로그인/CAPTCHA/계정 불일치가 감지되어 해당 채널 전체를 중단했습니다.",
                        )
                    ],
                )
            )
            continue

        res = evaluate_reply_candidate(
            channel=channel,
            draft=str(item.get("draft", "")),
            post_url=post_url,
            parent_author=str(item.get("parent_author", "")),
            parent_comment=item.get("parent_comment"),
            child_authors=[str(a) for a in (item.get("child_authors") or [])],
            replied_count=approved_counts.get(channel, 0),
            page_url=str(item.get("page_url", "")),
            page_text=str(item.get("page_text", "")),
        )
        results.append(res)
        if res.decision == "APPROVE":
            approved_counts[channel] = approved_counts.get(channel, 0) + 1
        elif res.decision in ("LOGIN_REQUIRED", "WRONG_ACCOUNT"):
            halted_channels.add(channel)

    summary = {
        "checked_at_kst": now_kst_str(),
        "cron_schedule_kst": CRON_SCHEDULE_KST,
        "max_replies_per_channel": MAX_REPLIES_PER_CHANNEL,
        "total_items": len(results),
        "approved_by_channel": approved_counts,
        "halted_channels": sorted(halted_channels),
        "decision_counts": {
            dec: sum(1 for r in results if r.decision == dec)
            for dec in (
                "APPROVE",
                "SKIP_ALREADY_REPLIED",
                "SKIP_IGNORE_TROLL_DC",
                "ESCALATE_TO_CEO",
                "REJECT_DRAFT",
                "REJECT_TONE_KK_SARCASM_RISK",
                "RATE_LIMIT_REACHED",
                "LOGIN_REQUIRED",
                "WRONG_ACCOUNT",
            )
        },
        "results": [asdict(r) for r in results],
    }
    return summary


# ---------------------------------------------------------------------------
# Offline Self-Test Suite (`--self-test`)
# ---------------------------------------------------------------------------
def run_self_test() -> int:
    print("[SELF-TEST] comment_reply_loop.py starting...")

    # 1. Playbook §4 live tracker parser test (fixture + real repo playbook)
    fixture_md = """# Playbook
## 4. 실전 게시 반응 트래커 (Live Field Log)

| # | 게시일 | 채널 / 게시판 | 게시물 URL | 단계 | 주제 / 포맷 | 조회수 | 댓글 | 유저 반응 요약 | 교훈 |
| :-: | :---: | :--- | :--- | :-: | :--- | :---: | :---: | :--- | :--- |
| **1** | `2026-12-03 15:52` | 겟콤카 · 자유게시판 | `https://cafe.naver.com/irisflag/1929994` | **Stage 0** | `24주년 프리존 글 보니까` | `256` | `2` | 답글 완료 | 완료 |
| **2** | `2026-12-03` | 네이버 블로그 (`bioforgedev`) | `https://blog.naver.com/bioforgedev/224502853631` | **Blog Day 01** | Day 1 | *추적 중* | `0` | 공감 1 | 기준선 |
| **3** | `2026-12-04 08:04` | 네이버 블로그 (`bioforgedev`) | `https://blog.naver.com/bioforgedev/224503520400` | **Blog Day 02** | Day 2 | *추적 중* | *추적 중* | 발행 완료 | 등록 |
| **4** | `2026-12-04 09:38` | 겟콤카 · 자유게시판 | `https://cafe.naver.com/irisflag/1930014` | **Stage 0** | `스킨 게시판 구경하다가 시간 다 갔네요 ㄷㄷ` | *추적 중* | *추적 중* | 발행 완료 | 등록 |
| **5** | `2026-12-04 14:30` | DC 공방 미니 (`getampedfight`) | `https://gall.dcinside.com/mini/board/view/?id=getampedfight&no=1001` | **Stage 0** | `[DC-GA-01] 구름전 방 아직도 많네` | *추적 중* | *추적 중* | 발행 완료 | 승인 DC ① |
| **6** | `2026-12-04 14:32` | DC 로사 마갤 (`lostsaga`) | `https://gall.dcinside.com/mgallery/board/view/?id=lostsaga&no=2002&page=1` | **Stage 0** | `[DC-LS-01] 복귀 본부 감각` | *추적 중* | *추적 중* | 발행 완료 | 승인 DC ② |
| **7** | `2026-12-04 14:35` | DC 겟앰 미니 (`mini/getamped`) | `https://gall.dcinside.com/mini/board/view/?id=getamped&no=9991` | **제외** | 제외 갤러리 테스트 | — | — | 제외 대상 | 자동 제외 |
| **8** | `2026-12-04 14:36` | DC 겟앰 본갤 (`board/getamped`) | `https://gall.dcinside.com/board/view/?id=getamped&no=9992` | **제외** | 본갤 제외 테스트 | — | — | 제외 대상 | 자동 제외 |
| **9** | `2026-12-05` | 겟콤카 · 자유게시판 | *(수동 게시 대기)* | **Stage 0** | 미게시 | — | — | 대기 | 제외 대상 |

### 4.1 댓글 자동 체크 루프
| 예시 | `2026-12-04` | 블로그 | `https://blog.naver.com/bioforgedev/999999999999` | 예시 | 무시되어야 함 | 0 | 0 | x | x |

## 6. 다음 섹션
"""
    with tempfile.TemporaryDirectory() as tmp:
        p = Path(tmp) / "playbook.md"
        p.write_text(fixture_md, encoding="utf-8")
        targets = parse_tracker_targets(p)
        assert len(targets) == 6, f"Expected 6 targets (blog+cafe+approved DC 2), got {len(targets)}"
        assert [t.post_id for t in targets] == [
            "1929994",
            "224502853631",
            "224503520400",
            "1930014",
            "1001",
            "2002",
        ]
        assert [t.channel for t in targets] == ["getcomca", "blog", "blog", "getcomca", "dc", "dc"]
        assert targets[4].gallery_id == "getampedfight"
        assert targets[5].gallery_id == "lostsaga"
        assert targets[4].profile_key == "getcomca_personal"
        assert targets[5].profile_key == "getcomca_personal"
        assert targets[0].profile_key == "getcomca_personal"
        assert targets[1].profile_key == "bioforge_main"

    # Excluded DC galleries must NEVER infer as approved "dc"
    assert infer_channel_from_url("https://gall.dcinside.com/mini/board/view/?id=getamped&no=9991") is None
    assert infer_channel_from_url("https://gall.dcinside.com/board/view/?id=getamped&no=9992") is None
    assert infer_channel_from_url("https://gall.dcinside.com/mini/board/view/?id=getampedfight&no=1001") == "dc"
    assert infer_channel_from_url("https://gall.dcinside.com/mgallery/board/view/?id=lostsaga&no=2002") == "dc"

    # 2. Guardrail 1 — Duplicate reply prevention
    for own_acct in ("커먼쨱깃", "커먼쨱깃(작성자)", "wjdgur2531", "BioForge", "bioforge_lab", "bioforgedev", "bio (bioforgedev)"):
        r = evaluate_reply_candidate(
            "getcomca",
            "맞아요 진짜 신기하더라고요 ㄷㄷ",
            parent_comment="스킨 퀄리티 장난 아니죠 ㅋㅋ",
            child_authors=["다른유저", own_acct],
        )
        assert r.decision == "SKIP_ALREADY_REPLIED", f"Expected SKIP_ALREADY_REPLIED for {own_acct}, got {r.decision}"

    # Non-matching username containing 'bio' must NOT false-positive
    r_ok_author = evaluate_reply_candidate(
        "blog",
        "읽어주셔서 감사합니다. 다음 편에도 디버깅 로그 같이 올려볼게요.",
        parent_author="biologist99",
        parent_comment="유전체 비유가 너무 웃기네요 ㅋㅋ",
        child_authors=["reader_kim"],
    )
    assert r_ok_author.decision == "APPROVE", f"False positive on biologist99: {r_ok_author}"

    # 3. Guardrail 2 — Sensitive / dispute / ambiguous escalation
    sensitive_samples = [
        ("욕설", "이딴 글 왜 올리냐 ㅅㅂ"),
        ("비꼬기", "어쩌라고 관종인가 진짜 티 나네"),
        ("홍보의심", "이거 타게임 홍보 바이럴 알바 아님?"),
        ("신상질문", "혹시 어느 대학원 연구실이세요? 본명 알려주세요"),
        ("규정문의", "이거 카페 약관 위반 아닌가요 운영진 호출할게요"),
        ("모호기호", "????"),
        ("외부링크", "여기 보세요 https://spam.example.com/abc"),
    ]
    for label, cmt in sensitive_samples:
        r = evaluate_reply_candidate(
            "getcomca",
            "감사합니다!",
            post_url="https://cafe.naver.com/irisflag/1930014",
            parent_author="유저A",
            parent_comment=cmt,
        )
        assert r.decision == "ESCALATE_TO_CEO", f"Expected ESCALATE_TO_CEO for {label}, got {r.decision}"
        assert "[ESCALATE_TO_CEO]" in r.ceo_escalation_markdown

    # 4. Guardrail 3 — GetComCa Stage 0 reply validator
    good_cafe_drafts = [
        "맞아요 진짜 어떻게 저렇게 찍으시는지 신기하더라고요 ㄷㄷ",
        "오 알려주셔서 감사합니다 오늘 바로 돌려봐야겠네요!",
        "추천 감사합니다 한번 써볼게요!",
        "맞아요 진짜 장수겜인 것 같아요 ㅎㅎ",
        "오 추가 모집 아직 남았군요! 알려주셔서 감사합니다",
        "저도 복귀 첫날 공방 갔다가 바로 털렸네요 ㅠㅠ",
    ]
    for d in good_cafe_drafts:
        r = evaluate_reply_candidate("getcomca", d, parent_comment="요즘 금손분들 진짜 많아요")
        assert r.decision == "APPROVE", f"Good cafe draft rejected: {d} -> {r.reasons}"

    bad_cafe_drafts = [
        ("게임명", "저희 HeroCraft에서도 비슷한 스킨 만들어보고 있어요"),
        ("스튜디오명", "BioForge 팀에서도 재밌게 봤어요"),
        ("퇴출브랜드", "EMPED 개발하다가 들렀어요"),
        ("AI언급", "요즘 AI로 스킨 만드는 분들도 많더라고요"),
        ("링크", "제 블로그 https://blog.naver.com/bioforgedev 놀러오세요"),
        ("이모지", "맞아요 스킨 퀄리티 미쳤어요 🔥"),
        ("코스프레어미", "오 알려주셔서 감사합니동"),
        ("코스프레심동", "저도 스킨 구경했심동"),
        ("코스프레호칭", "형님들 스킨 추천 감사해요"),
        ("2줄초과", "맞아요 진짜 신기해요\n저도 한 시간 봤네요"),
    ]
    for label, d in bad_cafe_drafts:
        r = evaluate_reply_candidate("getcomca", d, parent_comment="스킨 예쁘죠")
        assert r.decision == "REJECT_DRAFT", f"Bad cafe draft ({label}) should fail: {d} -> {r.decision}"

    # 4B. CEO Directive 0955_P0 — 'ㅋㅋ' Sarcasm-Risk Hard Block (getcomca / blog / dc)
    kk_sarcasm_samples = [
        ("getcomca", "추천 감사합니다 ㅋㅋ"),
        ("getcomca", "진짜 장수겜 맞죠 ㅋㅋ"),
        ("getcomca", "기대해 봐야겠네요 ㅋㅋ"),
        ("getcomca", "오 알려주셔서 감사합니다 ㅋㅋㅋ"),
        ("getcomca", "추천 감사합니다 ㅋ"),
        ("blog", "추천 감사합니다 ㅋㅋ"),
        ("blog", "진짜 장수겜 맞죠 ㅋㅋ"),
        ("blog", "기대해 봐야겠네요 ㅋㅋ"),
        ("dc", "추천 ㄱㅅ ㅋㅋ"),
        ("dc", "진짜 장수겜 맞네 ㅋㅋ"),
        ("dc", "오 알려줘서 ㄱㅅ ㅋㅋㅋ"),
    ]
    for ch, d in kk_sarcasm_samples:
        r = evaluate_reply_candidate(ch, d, parent_comment="이거 한번 써보세요")
        assert r.decision == "REJECT_TONE_KK_SARCASM_RISK", (
            f"Expected REJECT_TONE_KK_SARCASM_RISK for ({ch}) '{d}', got {r.decision} ({r.reasons})"
        )
        assert any(v.code == "REJECT_TONE_KK_SARCASM_RISK" for v in r.reasons)

    # Clean non-'ㅋㅋ' alternatives MUST PASS across getcomca, blog, and dc
    kk_clean_pass_samples = [
        ("getcomca", "추천 감사합니다 한번 써볼게요!"),
        ("getcomca", "맞아요 진짜 장수겜인 것 같아요 ㅎㅎ"),
        ("blog", "추천 감사합니다 한번 써볼게요!"),
        ("blog", "맞아요 진짜 장수겜인 것 같아요 ㅎㅎ"),
        ("dc", "ㅇㅇ 감사"),
        ("dc", "오 그렇구나"),
        ("dc", "맞음 진짜"),
        ("dc", "아 그거 때문이었네"),
        ("dc", "ㅇㅇ 구름전 아직 살아있는 거 보고 좀 반가웠음"),
        ("dc", "ㄷㄷ 요즘 에픽 판정이 확실히 다르긴 하네 알려줘서 ㄱㅅ"),
        ("dc", "아 역시 저녁 이후가 메인인가 보네 알려줘서 ㄱㅅ"),
    ]
    for ch, d in kk_clean_pass_samples:
        r = evaluate_reply_candidate(ch, d, parent_comment="요즘 저녁에 사람 많아요")
        assert r.decision == "APPROVE", f"Clean reply rejected for ({ch}) '{d}': {r.decision} {r.reasons}"

    # 4C. CEO Directive 1012_P1 — DC troll / profanity / hostility / dispute -> SKIP_IGNORE_TROLL_DC
    dc_troll_samples = [
        ("욕설", "이딴 글 왜 쓰냐 ㅅㅂ 꺼져"),
        ("어그로시비", "어쩌라고 어그로 끄네 안물안궁"),
        ("분탕고로시", "분탕 치지 말고 고로시 당하기 전에 글 내려라"),
        ("조롱비꼬기", "주작하네 ㅉㅉ 한심하네 진짜"),
        ("시비분쟁", "유동충이 또 시비 거냐 싸우자"),
    ]
    for label, cmt in dc_troll_samples:
        r = evaluate_reply_candidate(
            "dc",
            "오 그렇구나",
            post_url="https://gall.dcinside.com/mini/board/view/?id=getampedfight&no=1001",
            parent_author="ㅇㅇ(123.45)",
            parent_comment=cmt,
        )
        assert r.decision == "SKIP_IGNORE_TROLL_DC", (
            f"Expected SKIP_IGNORE_TROLL_DC for DC {label} ('{cmt}'), got {r.decision} ({r.reasons})"
        )

    # DC promo/AI suspicion still escalates to CEO
    r_dc_promo = evaluate_reply_candidate(
        "dc",
        "ㅇㅇ 감사",
        post_url="https://gall.dcinside.com/mgallery/board/view/?id=lostsaga&no=2002",
        parent_author="로붕이",
        parent_comment="이거 바이럴 알바 아님?",
    )
    assert r_dc_promo.decision == "ESCALATE_TO_CEO"

    # DC Stage 0 bad drafts (non-'ㅋㅋ' forbidden topics including 프리서버/비공식 로그인)
    for label, d in (
        ("DC게임명", "HeroCraft에서도 비슷하게 해봄"),
        ("DC이모지", "ㅇㅇ 진짜 신기하네 🔥"),
        ("DC2줄", "ㅇㅇ 맞음\n저녁에 많음"),
        ("DC프리서버", "프리서버 가서 연습하면 됨"),
        ("DC비공식로그인", "비공식 로그인 쓰면 편함"),
    ):
        r = evaluate_reply_candidate("dc", d, parent_comment="공방 사람 많음?")
        assert r.decision == "REJECT_DRAFT", f"Bad dc draft ({label}) should fail: {d} -> {r.decision}"

    # DC 'ㅋㅋ' sarcasm check on the exact casual phrases
    for bad_dc_kk in ("ㅇㅇ 감사 ㅋㅋ", "오 그렇구나 ㅋㅋ", "맞음 진짜 ㅋㅋ", "아 그거 때문이었네 ㅋㅋㅋ"):
        r = evaluate_reply_candidate("dc", bad_dc_kk, parent_comment="저녁 8시쯤 사람 많음")
        assert r.decision == "REJECT_TONE_KK_SARCASM_RISK", f"Expected KK reject for '{bad_dc_kk}', got {r.decision}"

    # DC logged-out check (never reply as 유동)
    r_dc_logout = evaluate_reply_candidate(
        "dc",
        "ㅇㅇ 감사",
        page_url="https://gall.dcinside.com/mini/board/view/?id=getampedfight&no=1001",
        page_text='link "로그인"\ntextbox "식별 코드"',
    )
    assert r_dc_logout.decision == "LOGIN_REQUIRED"

    # 5. Guardrail 4 — BioForge Blog reply validator
    good_blog_drafts = [
        "읽어주셔서 감사합니다. 13연타 버그 잡을 때 진짜 실험 데이터 날린 기분이었네요 ㅎㅎ",
        "오 그렇게 보셨군요! 다음 패치 때 판정 프레임 한 번 더 다듬어보겠습니다.",
        "공감해주셔서 감사합니다.\n모캡 붙이고 나니까 훨씬 낫더라고요, 다음 편에 전후 비교도 올려볼게요.",
    ]
    for d in good_blog_drafts:
        r = evaluate_reply_candidate("blog", d, parent_comment="56분 만에 고친 거 대단하네요")
        assert r.decision == "APPROVE", f"Good blog draft rejected: {d} -> {r.reasons}"

    bad_blog_drafts = [
        ("반말", "읽어줘서 고마워 다음 편도 기대해"),
        ("이모지", "읽어주셔서 감사합니다! 다음 편도 기대해주세요 🚀"),
        ("AI챗봇투", "소중한 의견 감사합니다. 앞으로도 더 나은 모습으로 찾아뵙겠습니다."),
        ("3자IP", "원피스 루피 느낌보다 훨씬 깔끔하게 만들려고요."),
        ("겟앰IP", "겟앰프드 감성 살리려고 노력하고 있어요."),
        ("퇴출브랜드", "EMPED 개발일지 봐주셔서 감사합니다."),
        ("스팸링크", "답방 왔어요 https://example.com 봐주세요."),
        ("3줄초과", "첫 줄입니다.\n둘째 줄입니다.\n셋째 줄입니다."),
        ("PII", "문의는 bioforge_lab@naver.com 으로 보내주세요."),
    ]
    for label, d in bad_blog_drafts:
        r = evaluate_reply_candidate("blog", d, parent_comment="재밌게 읽었습니다!")
        assert r.decision == "REJECT_DRAFT", f"Bad blog draft ({label}) should fail: {d}"

    # 6. Guardrail 5 — Rate limit (max 5/channel) & CAPTCHA / Login / Account Isolation
    batch_items = [
        {
            "channel": "blog",
            "post_url": "https://blog.naver.com/bioforgedev/224503520400",
            "parent_author": f"독자{i}",
            "parent_comment": "너무 웃기네요 다음 편 기다릴게요!",
            "draft": "읽어주셔서 감사합니다. 다음 편에도 개발 삽질기 정리해볼게요.",
        }
        for i in range(6)
    ]
    batch_res = evaluate_batch(batch_items)
    assert batch_res["approved_by_channel"]["blog"] == MAX_REPLIES_PER_CHANNEL
    assert batch_res["decision_counts"]["APPROVE"] == 5
    assert batch_res["decision_counts"]["RATE_LIMIT_REACHED"] == 1

    r_captcha = evaluate_reply_candidate(
        "getcomca",
        "맞아요 ㄷㄷ",
        page_text="자동입력 방지 보안문자를 입력해주세요",
    )
    assert r_captcha.decision == "LOGIN_REQUIRED"

    r_login = evaluate_reply_candidate(
        "blog",
        "감사합니다.",
        page_url="https://nid.naver.com/nidlogin.login",
    )
    assert r_login.decision == "LOGIN_REQUIRED"

    r_wrong = evaluate_reply_candidate(
        "blog",
        "감사합니다.",
        page_text="로그인 계정: wjdgur2531",
    )
    assert r_wrong.decision == "WRONG_ACCOUNT"

    # 6B. Batch check including DC clean reply + DC troll ignore
    dc_batch = evaluate_batch(
        [
            {
                "post_url": "https://gall.dcinside.com/mini/board/view/?id=getampedfight&no=1001",
                "parent_author": "갤러1",
                "parent_comment": "저녁 9시쯤에 공방 제일 많음",
                "draft": "ㅇㅇ 감사",
            },
            {
                "post_url": "https://gall.dcinside.com/mgallery/board/view/?id=lostsaga&no=2002",
                "parent_author": "유동1",
                "parent_comment": "이딴 뻘글 왜 쓰냐 ㅅㅂ 어그로 끄네",
                "draft": "오 그렇구나",
            },
        ]
    )
    assert dc_batch["approved_by_channel"]["dc"] == 1
    assert dc_batch["decision_counts"]["SKIP_IGNORE_TROLL_DC"] == 1

    # 7. Real repository playbook sanity check (if present)
    real_playbook = REPO_ROOT_DEFAULT / DEFAULT_PLAYBOOK_REL
    if real_playbook.exists():
        real_targets = parse_tracker_targets(real_playbook)
        assert len(real_targets) >= 4, f"Expected >= 4 live targets in real playbook, got {len(real_targets)}"

    print("[SELF-TEST] COMMENT_REPLY_LOOP_SELF_TEST_PASS (all 5 guardrails, 0955_P0 'ㅋㅋ' guard, 1012_P1 DC targets & SKIP_IGNORE_TROLL_DC passed)")
    return 0


def _print_targets(targets: list[TrackedTarget], playbook_path: Path) -> None:
    print(f"=== BioForge Comment Reply Loop Tracked Targets ({now_kst_str()}) ===")
    print(f"Playbook : {playbook_path}")
    print(f"Schedule : {CRON_SCHEDULE_KST} KST (12:00 / 20:00) · Cap={MAX_REPLIES_PER_CHANNEL}/channel/run")
    print(f"Targets  : {len(targets)} total ("
          f"blog={sum(1 for t in targets if t.channel == 'blog')}, "
          f"getcomca={sum(1 for t in targets if t.channel == 'getcomca')}, "
          f"dc={sum(1 for t in targets if t.channel == 'dc')})")
    print("")
    for idx, t in enumerate(targets, 1):
        gall_tag = f" · Gallery={t.gallery_id}" if t.gallery_id else ""
        print(
            f"[{idx}] ({t.channel}) {t.url}\n"
            f"    Profile : {t.profile_key} ({t.profile_id}) · Account={t.expected_account} ({t.display_name}){gall_tag}\n"
            f"    Date    : {t.published_date} · Stage={t.stage} · Views={t.views} · Comments={t.comments}\n"
            f"    Topic   : {t.topic}"
        )


def _print_evaluation(res: EvaluationResult) -> None:
    print(f"DECISION : {res.decision}")
    print(f"CHANNEL  : {res.channel}")
    if res.post_url:
        print(f"POST_URL : {res.post_url}")
    if res.reasons:
        print("REASONS  :")
        for v in res.reasons:
            extra = f" (matched='{v.matched}')" if v.matched else ""
            print(f"  - [G{v.guardrail}:{v.code}] {v.message}{extra}")
    if res.ceo_escalation_markdown:
        print("\n--- CEO ESCALATION REPORT ---")
        print(res.ceo_escalation_markdown)


def main(argv: list[str] | None = None) -> int:
    _configure_stdio()
    parser = argparse.ArgumentParser(
        description="BioForge x HeroCraft 12:00/20:00 KST comment check & natural reply guardrail tool."
    )
    parser.add_argument(
        "--playbook",
        type=Path,
        default=REPO_ROOT_DEFAULT / DEFAULT_PLAYBOOK_REL,
        help="Path to docs/marketing/COMMUNITY_PR_PLAYBOOK.md.",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run offline self-test suite and exit.",
    )
    parser.add_argument(
        "--list-targets",
        action="store_true",
        help="Parse and list live tracked blog & getcomca URLs from COMMUNITY_PR_PLAYBOOK.md §4.",
    )
    parser.add_argument(
        "--validate-draft",
        action="store_true",
        help="Validate a candidate reply draft against all 5 safety guardrails.",
    )
    parser.add_argument(
        "--evaluate-batch",
        type=Path,
        default=None,
        help="Evaluate a JSON file containing a list of comment threads.",
    )
    parser.add_argument(
        "--channel",
        choices=("all", "blog", "getcomca", "dc"),
        default="all",
        help="Channel selector (`blog`, `getcomca`, `dc`; `all` for --list-targets).",
    )
    parser.add_argument("--url", default="", help="Post URL (used to infer channel if --channel is omitted).")
    parser.add_argument("--parent-author", default="", help="Author of the parent comment.")
    parser.add_argument("--comment", default=None, help="Parent comment text (enables Guardrail 2 sensitivity scan).")
    parser.add_argument("--draft", default="", help="Candidate reply text to validate.")
    parser.add_argument("--draft-file", type=Path, default=None, help="Optional UTF-8 file containing candidate reply text.")
    parser.add_argument(
        "--child-authors",
        default="",
        help="Comma-separated list of existing child-comment authors under the parent comment.",
    )
    parser.add_argument(
        "--replied-count",
        type=int,
        default=0,
        help="Number of replies already sent on this channel in the current run (cap=5).",
    )
    parser.add_argument("--page-url", default="", help="Observed live page URL (for Guardrail 5 auth check).")
    parser.add_argument("--page-text", default="", help="Observed live page text/snapshot (for Guardrail 5 auth/CAPTCHA check).")
    parser.add_argument("--json", action="store_true", help="Output structured JSON.")
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    if args.list_targets:
        targets = parse_tracker_targets(args.playbook)
        if args.channel != "all":
            targets = [t for t in targets if t.channel == args.channel]
        if args.json:
            print(
                json.dumps(
                    {
                        "checked_at_kst": now_kst_str(),
                        "playbook": str(args.playbook),
                        "cron_schedule_kst": CRON_SCHEDULE_KST,
                        "max_replies_per_channel": MAX_REPLIES_PER_CHANNEL,
                        "count": len(targets),
                        "targets": [asdict(t) for t in targets],
                    },
                    ensure_ascii=False,
                    indent=2,
                )
            )
        else:
            _print_targets(targets, args.playbook)
        return 0 if targets else 1

    if args.validate_draft:
        ch = args.channel
        if ch == "all":
            inferred = infer_channel_from_url(args.url)
            if not inferred:
                print("ERROR: --validate-draft requires --channel {blog,getcomca,dc} or a recognizable --url.", file=sys.stderr)
                return 2
            ch = inferred
        draft_text = args.draft
        if args.draft_file is not None:
            draft_text = args.draft_file.read_text(encoding="utf-8", errors="replace")
        child_list = [c.strip() for c in args.child_authors.split(",") if c.strip()]
        res = evaluate_reply_candidate(
            channel=ch,
            draft=draft_text,
            post_url=args.url,
            parent_author=args.parent_author,
            parent_comment=args.comment,
            child_authors=child_list,
            replied_count=args.replied_count,
            page_url=args.page_url,
            page_text=args.page_text,
        )
        if args.json:
            print(json.dumps(asdict(res), ensure_ascii=False, indent=2))
        else:
            _print_evaluation(res)
        return 0 if res.decision == "APPROVE" else 2

    if args.evaluate_batch is not None:
        raw = json.loads(args.evaluate_batch.read_text(encoding="utf-8", errors="replace"))
        if not isinstance(raw, list):
            print("ERROR: --evaluate-batch expects a JSON array.", file=sys.stderr)
            return 2
        report = evaluate_batch(raw)
        if args.json:
            print(json.dumps(report, ensure_ascii=False, indent=2))
        else:
            print(f"=== Comment Reply Batch Evaluation ({report['checked_at_kst']}) ===")
            print(f"Total={report['total_items']} | Approved={report['approved_by_channel']} | Halted={report['halted_channels']}")
            print(f"Decisions={report['decision_counts']}")
        return 0 if not report["halted_channels"] else 2

    parser.print_help()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
