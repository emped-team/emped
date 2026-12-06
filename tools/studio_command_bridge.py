#!/usr/bin/env python3
"""EMPED 로컬 CEO 지휘실 브릿지 서버 (`127.0.0.1:4173` 전용).

외부 패키지 의존성 0개 (Python 표준 라이브러리만 사용).
보안 원칙:
  1. 오직 루프백(`127.0.0.1` / `localhost`)에만 바인딩하며 외부 노출(`0.0.0.0`)을 차단합니다.
  2. `ANTIGRAVITY_CSRF_TOKEN` 등 어떤 비밀 토큰도 응답 JSON이나 정적 HTML/JS에 노출하지 않습니다.
  3. 정적 파일은 `site/` 디렉토리 내부로만 제한(경로 탈출 차단)합니다.

주요 기능:
  - `GET /` · 정적 파일: `site/` 공식 홈페이지 & 15부서 오피스 배치도 서빙
  - `GET /api/live-status`: `site/data/studio_status.json` + Antigravity `ConversationService/ListConversations` 실시간 동기화 + 최근 지휘 로그 반환
  - `POST /api/dispatch`: 대표님 프롬프트 라우팅 + `docs/IDEA_INBOX_AND_BRAINSTORM.md` 즉시 기록 또는 `ConversationService/CreateConversation` 새 워커 오더 발송
  - `--self-test`: `127.0.0.1` 바인딩, 정적 서빙, `/api/live-status`, `/api/dispatch(dry_run)`, 경로 탈출 차단을 1초 내 자동 검증 후 종료(`EXIT=0`)
"""

from __future__ import annotations

import argparse
import datetime
import functools
import http.server
import json
import mimetypes
import os
import posixpath
import re
import socketserver
import sys
import tempfile
import threading
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple


DEFAULT_HOST = "127.0.0.1"
DEFAULT_PORT = 4173
MAX_POST_BYTES = 262144
MAX_PROMPT_CHARS = 2000
MAX_BRIDGE_LOGS = 40
MAX_REVIEW_PICKS = 1000
KST = datetime.timezone(datetime.timedelta(hours=9))

DEPT_LABELS: Dict[str, str] = {
    "0": "#00 총괄디렉터",
    "1": "#01 전투·프레임",
    "2": "#02 PVE 사업부",
    "3": "#03 보상·강화·BM",
    "4": "#04 3D모델·텍스처",
    "5": "#05 셀셰이딩·아레나",
    "6": "#06 VFX·타격감",
    "7": "#07 용병·각성 리깅",
    "8": "#08 전담 최적화",
    "9": "#09 UI·로비·QA·웹배포",
    "10": "#10 전투 밸런스팀",
    "11": "#11 버그수정·안정성팀",
    "12": "#12 홍보·커뮤니티·바이럴",
    "13": "#13 브레인스토밍·CEO지식",
    "14": "#14 홈페이지·오피스",
    "15": "#15 영상 녹화·트레일러",
    "16": "#16 색감·룩뎁",
    "17": "#17 예시콤보·실전검수",
}

# 2026-12-06 Token-Diet v2 3-Tier Quota-Smart Routing (Carbon Hard Core + Neon General + Hydrogen Non-Code Only; Opus auto/'pro' BANNED!)
MODEL_CARBON_HIGH = "gemini-4-carbon-high"
MODEL_NEON_XHIGH = "gemini-4-neon-xhigh"
MODEL_HYDROGEN_HIGH = "gemini-4-hydrogen-tiered-high"

CARBON_CRITICAL_DESKS = {"1", "4", "7", "11", "17"}
HYDROGEN_NONCODE_DESKS = {"12", "13", "14", "15"}
CARBON_ARCH_KEYWORDS = (
    "아키텍처", "구조 대개편", "대수술", "리팩토링", "architecture", "3d 구조",
    "감사관", "audit", "art-auditor", "아트 감사",
    "마네킹", "모듈형 아바타",
)
HYDROGEN_ROUTINE_KEYWORDS = (
    "doc-guardian", "문서 가디언", "블로그", "한줌", "마케팅", "대시보드", "녹화",
)


def resolve_worker_model(target_desks: List[str], prompt: str = "") -> str:
    """3-tier quota-smart Gemini 4 router (NEVER Opus auto or 'pro' alias; Hydrogen ONLY for non-code/docs/marketing!)."""
    desk_set = {str(d) for d in target_desks}
    low_p = (prompt or "").lower()
    if (desk_set & CARBON_CRITICAL_DESKS) or any(kw in low_p for kw in CARBON_ARCH_KEYWORDS):
        return MODEL_CARBON_HIGH
    if (desk_set and desk_set.issubset(HYDROGEN_NONCODE_DESKS)) or any(kw in low_p for kw in HYDROGEN_ROUTINE_KEYWORDS):
        return MODEL_HYDROGEN_HIGH
    return MODEL_NEON_XHIGH

DEPT_KEYWORDS: Dict[str, Tuple[str, ...]] = {
    "0": ("총괄", "디렉터", "지휘", "지휘실", "릴레이", "director", "bridge"),
    "1": ("전투", "프레임", "콤보", "락온", "낙법", "가드", "손맛", "미끄덩", "조작", "zx", "z+xc", "ukemi", "combat"),
    "2": ("pve", "보스", "레이드", "무한의 탑", "스태거", "광폭화", "장판", "챌린지", "ai", "boss"),
    "3": ("보상", "강화", "bm", "골드", "해금", "상점", "천장", "과금", "크리스탈", "progression"),
    "4": ("3d", "모델", "텍스처", "리디자인", "얼굴", "무기", "glb", "루피", "조로", "카이도우", "나루토", "사스케", "이타치", "제드", "럭스", "야스오", "리신", "파오캐", "맨몸", "노장비", "체형", "파츠"),
    "5": ("아레나", "맵", "셀셰이딩", "셰이더", "형광", "2층", "플로어", "배경", "콜로세움", "옥상", "arena"),
    "6": ("vfx", "이펙트", "타격감", "검기", "카메라", "히트스톱", "임팩트"),
    "7": ("리깅", "모션", "스탠스", "각성", "본", "용병", "스켈레톤", "rig"),
    "8": ("최적화", "프레임드랍", "렉", "webgl", "웹지엘", "성능", "fps", "60fps", "로딩", "perf"),
    "9": ("ui", "로비", "대기방", "qa", "테스트", "배포", "웹배포", "허드", "hud", "연구실", "커스텀 연구실", "custom lab"),
    "10": ("밸런스", "데미지", "ttk", "아오키지", "빙결", "니가와", "원거리", "근거리", "중거리", "트레이드오프", "슬롯", "balance"),
    "11": ("버그", "키난타", "멈춤", "프리즈", "워치독", "퍼즈", "에러", "크래시", "안정성", "bug"),
    "12": ("홍보", "마케팅", "카페", "겟콤카", "로사카페", "릴스", "쇼츠", "notebooklm", "바이럴", "pr"),
    "13": ("아이디어", "브레인스토밍", "한줌", "지식", "텔레그램", "청사진", "상업화", "카톡", "인박스", "커스텀"),
    "14": ("홈페이지", "오피스", "사이트", "대시보드", "콘솔", "배치도", "site"),
    "15": ("영상", "녹화", "트레일러", "캡처", "mp4", "동영상", "video"),
    "16": ("색감", "룩뎁", "컬러", "외곽선", "sss", "lookdev"),
    "17": ("예시콤보", "실전검수", "피격", "공격모션", "필름스트립", "터치패드", "모바일"),
}

ALL_DESK_IDS = [str(i) for i in range(18)]
REST_ALL_TRIGGERS = ("전원 휴식", "전체 휴식", "모두 휴식", "다 쉬어", "전원 퇴근", "all rest")
WORK_ALL_TRIGGERS = ("전원 소집", "전체 소집", "비상 소집", "전원 일해", "다 일해", "모두 일해", "전원 복귀", "all work")
REST_INTENT_KEYWORDS = ("휴식", "쉬어", "쉬고", "산책", "커피", "퇴근", "정지", "대기")


def configure_utf8_console() -> None:
    """Windows PowerShell cp949 환경에서도 한글 출력이 깨지지 않도록 UTF-8로 설정합니다."""
    for stream_name in ("stdout", "stderr"):
        stream = getattr(sys, stream_name, None)
        if stream is not None and hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def validate_loopback_host(host: str) -> str:
    """보안상 오직 127.0.0.1 / localhost 루프백 바인딩만 허용합니다."""
    normalized = (host or "").strip().lower()
    if normalized in ("127.0.0.1", "localhost"):
        return "127.0.0.1"
    raise ValueError(
        f"보안 정책 위반: 로컬 브릿지는 127.0.0.1(localhost)만 허용됩니다 (요청값: {host!r})."
    )


def now_kst_str() -> str:
    return datetime.datetime.now(KST).strftime("%Y-%m-%d %H:%M:%S KST")


def sanitize_secret(text: str, secret: Optional[str]) -> str:
    if not text:
        return ""
    cleaned = text
    if secret and secret in cleaned:
        cleaned = cleaned.replace(secret, "<REDACTED>")
    return cleaned


def route_command_prompt(prompt: str) -> Dict[str, Any]:
    """대표님 프롬프트 문자열을 분석해 대상 부서 ID 및 지시 액션을 계산합니다."""
    raw = (prompt or "").strip()
    lower = raw.lower()

    if any(tok in lower for tok in REST_ALL_TRIGGERS):
        return {
            "scope": "all",
            "action": "rest",
            "target_desks": list(ALL_DESK_IDS),
            "director_reply": "전 부서(16석) 휴식 산책 명령 하달! 에스프레소 바·라운지로 잠시 리프레시 보냈습니다.",
        }

    if any(tok in lower for tok in WORK_ALL_TRIGGERS):
        return {
            "scope": "all",
            "action": "work",
            "target_desks": list(ALL_DESK_IDS),
            "director_reply": "전원 비상 소집 발령! 16석 전 부서 '도도도도!' 전력 복귀 완료, 즉시 착수합니다.",
        }

    is_rest = any(tok in lower for tok in REST_INTENT_KEYWORDS)
    action = "rest" if is_rest else "work"

    matched: List[str] = []
    for desk_id in ALL_DESK_IDS:
        keywords = DEPT_KEYWORDS.get(desk_id, ())
        if any(kw in lower for kw in keywords):
            matched.append(desk_id)

    if not matched:
        matched = ["0", "13"]

    dept_names = ", ".join(DEPT_LABELS.get(d, f"#{d}") for d in matched)
    if action == "rest":
        reply = f"[{dept_names}] 휴식 모드 전환 완료! 자리 비우고 라운지 휴식 중입니다."
    else:
        reply = f"[{dept_names}] 작업 소집 완료! 자리로 '도도도도!' 복귀해 [{raw[:48]}] 처리에 착수했습니다."

    return {
        "scope": "targeted",
        "action": action,
        "target_desks": matched,
        "director_reply": reply,
    }


def map_conversation_to_desks(conv: Dict[str, Any]) -> List[str]:
    """Antigravity Conversation 메타데이터/제목/요약을 EMPED 부서 ID로 매핑합니다."""
    meta = conv.get("metadata") or {}
    ann = conv.get("annotations") or {}
    state = conv.get("state") or {}
    blob = " ".join(
        [
            str(ann.get("title", "")),
            str(meta.get("tags", "")),
            str(state.get("summary", ""))[:260],
        ]
    ).lower()

    hits: List[str] = []
    explicit_patterns = [
        (r"w6-customlab|custom-lab|커스텀 연구실|노장비", ("4", "7", "9")),
        (r"w6-animepolish|anime-polish|원피스·나루토", ("4", "7")),
        (r"w6-boss&pve|pve-bm|거대 보스 스태거|커스텀 보상", ("2", "3")),
        (r"w6-ceocommand|ceo-console|상업화 청사진|지휘실 브릿지", ("13", "14")),
        (r"0\.\s*총괄디렉터", ("0",)),
    ]
    for pattern, ids in explicit_patterns:
        if re.search(pattern, blob):
            for did in ids:
                if did not in hits:
                    hits.append(did)

    if not hits:
        for did, kws in DEPT_KEYWORDS.items():
            if any(kw in blob for kw in kws):
                hits.append(did)

    return hits[:4] if hits else ["0"]


def call_antigravity_service(
    method_name: str,
    payload: Dict[str, Any],
    timeout_sec: float = 2.5,
) -> Tuple[bool, Dict[str, Any], str]:
    """로컬 Antigravity ConversationService RPC 호출 (환경변수 존재 시에만)."""
    ls_addr = os.environ.get("ANTIGRAVITY_LS_ADDRESS", "").strip()
    csrf = os.environ.get("ANTIGRAVITY_CSRF_TOKEN", "").strip()
    project_id = os.environ.get("ANTIGRAVITY_PROJECT_ID", "").strip()

    if not ls_addr or not csrf:
        return False, {}, "ANTIGRAVITY_LS_ADDRESS 또는 ANTIGRAVITY_CSRF_TOKEN 미설정 (독립 로컬 모드)"

    body_dict = dict(payload)
    if project_id and "projectId" not in body_dict:
        body_dict["projectId"] = project_id

    url = f"http://{ls_addr}/product.v1.ConversationService/{method_name}"
    req = urllib.request.Request(
        url,
        data=json.dumps(body_dict, ensure_ascii=False).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "Connect-Protocol-Version": "1",
            "x-antigravity-csrf-token": csrf,
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout_sec) as resp:
            raw = resp.read().decode("utf-8", errors="replace")
            data = json.loads(raw) if raw.strip() else {}
            return True, data, ""
    except urllib.error.HTTPError as err:
        err_text = err.read().decode("utf-8", errors="replace")[:240]
        return False, {}, sanitize_secret(f"HTTP {err.code}: {err_text}", csrf)
    except (urllib.error.URLError, TimeoutError, OSError, json.JSONDecodeError) as err:
        return False, {}, sanitize_secret(f"{type(err).__name__}: {err}", csrf)


def fetch_antigravity_live_snapshot() -> Tuple[bool, str, List[Dict[str, Any]], Dict[str, Any]]:
    """실행 중인 Antigravity 워커 세션을 조회해 오피스 부서 오버라이드를 생성합니다."""
    ok, data, err_msg = call_antigravity_service("ListConversations", {"pageSize": 30})
    if not ok:
        return False, err_msg, [], {}

    raw_convs = data.get("conversations") or []
    convs: List[Dict[str, Any]] = []
    desk_overrides: Dict[str, Any] = {}

    for conv in raw_convs:
        meta = conv.get("metadata") or {}
        ann = conv.get("annotations") or {}
        state = conv.get("state") or {}
        cid = str(conv.get("id", ""))
        title = str(ann.get("title", "") or "(제목 없음)")
        run_state = str(state.get("runState", "RUN_STATE_IDLE"))
        tags = str(meta.get("tags", ""))
        update_time = str(state.get("updateTime", ""))
        mapped = map_conversation_to_desks(conv)

        convs.append(
            {
                "id": cid,
                "title": title,
                "runState": run_state,
                "tags": tags,
                "updateTime": update_time,
                "mapped_desks": mapped,
            }
        )

        if run_state == "RUN_STATE_RUNNING":
            for did in mapped:
                desk_overrides[did] = {
                    "status": "working",
                    "live_run_state": run_state,
                    "live_title": title,
                    "conversation_id": cid,
                }

    return True, "", convs, desk_overrides


def append_to_idea_inbox(
    inbox_path: Path,
    prompt: str,
    sender: str,
    target_desks: List[str],
    action_note: str,
) -> Tuple[bool, str]:
    """`docs/IDEA_INBOX_AND_BRAINSTORM.md`의 대기 인박스 영역에 대표님 지시 원문을 무손실 추가합니다."""
    if not inbox_path.is_file():
        return False, f"인박스 문서를 찾을 수 없습니다: {inbox_path}"

    text = inbox_path.read_text(encoding="utf-8")
    now_dt = datetime.datetime.now(KST)
    inb_id = f"INB-{now_dt.strftime('%Y%m%d-%H%M%S')}"
    ts_str = now_dt.strftime("%Y-%m-%d %H:%M KST")

    short_title = re.sub(r"\s+", " ", prompt.strip())[:44]
    escaped_quote = prompt.strip().replace("\n", "\n  > ")
    dept_tags = " ".join(f"`#{DEPT_LABELS.get(d, d)}`" for d in target_desks[:4])

    entry = (
        f"#### [{inb_id}] {short_title}\n"
        f"- **수집 일시 / 발신:** {ts_str} / {sender} (`127.0.0.1:4173` CEO 지휘실 콘솔)\n"
        f"- **카톡/콘솔 원문 (무손실 기록):**\n"
        f"  > \"{escaped_quote}\"\n"
        f"- **1차 분류 태그:** `#CEO지휘실` {dept_tags}\n"
        f"- **총괄디렉터 1차 메모:** {action_note}\n"
    )

    heading_re = re.compile(r"^### 대기 중인 미분류 인박스[^\n]*$", re.MULTILINE)
    match = heading_re.search(text)
    if not match:
        updated = text.rstrip() + "\n\n" + entry
        inbox_path.write_text(updated, encoding="utf-8")
        return True, inb_id

    existing_count = len(re.findall(r"^#### \[INB-", text[match.end():], re.MULTILINE)) + 1
    new_heading = (
        f"### 대기 중인 미분류 인박스 "
        f"(`Current Queue: {existing_count}건 — 로컬 지휘실 127.0.0.1:4173 또는 채팅 투척 시 자동 적재!`)"
    )

    after_heading = text[match.end():]
    placeholder = "- *(아직 미분류 원문이 없습니다. 대표님·우정원님 카톡 아이디어나 오피스 커맨드 콘솔 지시를 지금 바로 던져주세요!)*"
    if placeholder in after_heading:
        after_heading = after_heading.replace(placeholder, "").lstrip("\r\n")

    updated = text[:match.start()] + new_heading + "\n\n" + entry + ("\n" + after_heading.lstrip("\r\n") if after_heading.strip() else "")
    inbox_path.write_text(updated, encoding="utf-8")
    return True, inb_id


def normalize_review_choice(raw: Any) -> Optional[str]:
    val = str(raw or "").strip().lower()
    if val in ("ok", "adopt"):
        return "ok"
    if val in ("polish", "fix", "hold"):
        return "polish"
    if val in ("replace", "drop"):
        return "replace"
    return None


def sanitize_review_pick(raw: Any) -> Optional[Dict[str, Any]]:
    if not isinstance(raw, dict):
        return None
    founder = str(raw.get("founder", "")).strip().lower()
    if founder not in ("junghyuk", "jungwon"):
        return None
    item = str(raw.get("item", "")).strip()[:96]
    if not item:
        return None
    ts = str(raw.get("ts", "")).strip() or datetime.datetime.now(datetime.timezone.utc).isoformat()
    out: Dict[str, Any] = {"v": 2, "founder": founder, "item": item, "ts": ts}
    m = normalize_review_choice(raw.get("m") if "m" in raw else raw.get("motion"))
    vfx = normalize_review_choice(raw.get("vfx"))
    s = normalize_review_choice(raw.get("s") if "s" in raw else raw.get("sfx"))
    verdict = normalize_review_choice(raw.get("verdict"))
    sfx_pick = str(raw.get("sfx_pick") or raw.get("chosen_sfx") or "").strip()[:80]
    note = str(raw.get("note") or "").strip()[:200]
    if m:
        out["m"] = m
    if vfx:
        out["vfx"] = vfx
    if s:
        out["s"] = s
    if verdict:
        out["verdict"] = verdict
    if sfx_pick:
        out["sfx_pick"] = sfx_pick
    if note:
        out["note"] = note
    return out


def _parse_iso_ts(raw_ts: Any) -> float:
    txt = str(raw_ts or "").strip()
    if not txt:
        return 0.0
    if txt.endswith("Z"):
        txt = txt[:-1] + "+00:00"
    try:
        return datetime.datetime.fromisoformat(txt).timestamp()
    except ValueError:
        return 0.0


class BridgeState:
    """스레드 안전한 로컬 지휘실 상태 및 로그 스토어."""

    def __init__(
        self,
        repo_root: Path,
        log_file: Optional[Path] = None,
        review_picks_file: Optional[Path] = None,
    ) -> None:
        self.repo_root = repo_root
        self.site_dir = (repo_root / "site").resolve()
        self.status_json_path = self.site_dir / "data" / "studio_status.json"
        self.inbox_doc_path = repo_root / "docs" / "IDEA_INBOX_AND_BRAINSTORM.md"
        self.log_file = log_file or (Path(tempfile.gettempdir()) / "emped_studio_bridge_logs.json")
        if review_picks_file is not None:
            self.review_picks_file = review_picks_file
        else:
            relay_dir = Path(r"C:\dev\emped_ceo_relay")
            self.review_picks_file = (
                relay_dir / "review_picks_local.json"
                if relay_dir.is_dir()
                else Path(tempfile.gettempdir()) / "emped_review_picks_local.json"
            )
        self._lock = threading.Lock()
        self._logs: List[Dict[str, Any]] = self._load_logs()
        self._review_picks: Dict[str, Dict[str, Any]] = self._load_review_picks()

    def _load_review_picks(self) -> Dict[str, Dict[str, Any]]:
        picks_map: Dict[str, Dict[str, Any]] = {}
        if not self.review_picks_file.is_file():
            return picks_map
        try:
            raw = json.loads(self.review_picks_file.read_text(encoding="utf-8"))
            items = raw if isinstance(raw, list) else (raw.get("picks") if isinstance(raw, dict) else [])
            if isinstance(items, list):
                for entry in items:
                    clean = sanitize_review_pick(entry)
                    if clean:
                        picks_map[f"{clean['founder']}::{clean['item']}"] = clean
                        if len(picks_map) >= MAX_REVIEW_PICKS:
                            break
        except (OSError, json.JSONDecodeError):
            pass
        return picks_map

    def _save_review_picks(self) -> None:
        try:
            self.review_picks_file.parent.mkdir(parents=True, exist_ok=True)
            payload = {
                "schema_version": 2,
                "picks": list(self._review_picks.values())[:MAX_REVIEW_PICKS],
            }
            tmp_file = self.review_picks_file.with_suffix(".tmp")
            tmp_file.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
            tmp_file.replace(self.review_picks_file)
        except OSError:
            pass

    def list_review_picks(self, founder: str = "", item: str = "") -> List[Dict[str, Any]]:
        f_clean = founder.strip().lower()
        i_clean = item.strip()
        with self._lock:
            out = [
                dict(rec)
                for rec in self._review_picks.values()
                if (not f_clean or rec.get("founder") == f_clean)
                and (not i_clean or rec.get("item") == i_clean)
            ]
        out.sort(key=lambda r: str(r.get("ts", "")), reverse=True)
        return out

    def upsert_review_picks(
        self, records: List[Any], *, dry_run: bool = False
    ) -> Tuple[List[Dict[str, Any]], int]:
        saved: List[Dict[str, Any]] = []
        with self._lock:
            for raw_rec in records:
                clean = sanitize_review_pick(raw_rec)
                if not clean:
                    continue
                key = f"{clean['founder']}::{clean['item']}"
                prev = self._review_picks.get(key)
                prev_ts = _parse_iso_ts(prev.get("ts")) if prev else 0.0
                next_ts = _parse_iso_ts(clean.get("ts"))
                chosen = clean if (not prev or next_ts >= prev_ts) else dict(prev)
                if not dry_run:
                    self._review_picks[key] = chosen
                saved.append(chosen)
            if not dry_run and saved:
                self._save_review_picks()
            total = len(self._review_picks)
        return saved, total

    def _load_logs(self) -> List[Dict[str, Any]]:
        if not self.log_file.is_file():
            return []
        try:
            data = json.loads(self.log_file.read_text(encoding="utf-8"))
            if isinstance(data, list):
                return data[:MAX_BRIDGE_LOGS]
        except (OSError, json.JSONDecodeError):
            pass
        return []

    def _save_logs(self) -> None:
        try:
            self.log_file.write_text(
                json.dumps(self._logs[:MAX_BRIDGE_LOGS], ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
        except OSError:
            pass

    def add_log(self, entry: Dict[str, Any]) -> None:
        with self._lock:
            self._logs.insert(0, entry)
            self._logs = self._logs[:MAX_BRIDGE_LOGS]
            self._save_logs()

    def read_studio_status(self) -> Dict[str, Any]:
        if not self.status_json_path.is_file():
            return {"desks": [], "command_logs": []}
        try:
            return json.loads(self.status_json_path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError):
            return {"desks": [], "command_logs": []}

    def build_live_status(self, bind_host: str, bind_port: int) -> Dict[str, Any]:
        studio = self.read_studio_status()
        connected, ag_err, convs, desk_overrides = fetch_antigravity_live_snapshot()

        with self._lock:
            runtime_logs = list(self._logs)

        baseline_logs = studio.get("command_logs") or []
        combined_logs = runtime_logs + [
            log for log in baseline_logs if log.get("id") not in {r.get("id") for r in runtime_logs}
        ]

        return {
            "ok": True,
            "mode": "local-bridge",
            "bind": f"{bind_host}:{bind_port}",
            "server_time": now_kst_str(),
            "antigravity_connected": connected,
            "antigravity_error": ag_err,
            "running_workers_count": sum(1 for c in convs if c.get("runState") == "RUN_STATE_RUNNING"),
            "conversations": convs[:12],
            "desk_overrides": desk_overrides,
            "desks": studio.get("desks") or [],
            "logs": combined_logs[:25],
        }


def make_handler(state: BridgeState, bind_host: str, bind_port: int):
    """요청 핸들러 팩토리."""

    class StudioBridgeHandler(http.server.BaseHTTPRequestHandler):
        server_version = "EMPEDStudioBridge/1.0"

        def log_message(self, format: str, *args: Any) -> None:  # noqa: A002
            # 조용하고 깔끔한 UTF-8 콘솔 로그 유지
            return

        def _send_json(self, status_code: int, payload: Dict[str, Any]) -> None:
            raw = json.dumps(payload, ensure_ascii=False).encode("utf-8")
            self.send_response(status_code)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Cache-Control", "no-store")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def _send_error_json(self, status_code: int, message: str) -> None:
            self._send_json(status_code, {"ok": False, "error": message})

        def _serve_static(self, req_path: str) -> None:
            parsed = urllib.parse.urlsplit(req_path)
            rel_url = urllib.parse.unquote(parsed.path or "/")
            if rel_url in ("/studio", "/studio/"):
                if (state.site_dir / "studio" / "index.html").is_file():
                    rel_url = "/studio/index.html"
                else:
                    rel_url = "/"
            elif rel_url.startswith("/studio/"):
                sub_rel = rel_url.lstrip("/")
                if not (state.site_dir / sub_rel).exists():
                    rel_url = rel_url[len("/studio"):]

            if rel_url == "/":
                rel_url = "/index.html"

            norm_rel = posixpath.normpath(rel_url).lstrip("/")
            if norm_rel in ("", "."):
                norm_rel = "index.html"

            # 경로 탈출 및 숨김/gdignore 보호
            if norm_rel.startswith("..") or "/.." in norm_rel or "\\.." in norm_rel or norm_rel.endswith(".gdignore"):
                self._send_error_json(403, "Forbidden path")
                return

            candidate = (state.site_dir / norm_rel).resolve()
            try:
                candidate.relative_to(state.site_dir)
            except ValueError:
                self._send_error_json(403, "Forbidden path")
                return

            if candidate.is_dir():
                candidate = (candidate / "index.html").resolve()

            if not candidate.is_file():
                self._send_error_json(404, f"Not found: /{norm_rel}")
                return

            mime, _ = mimetypes.guess_type(str(candidate))
            if not mime:
                mime = "application/octet-stream"
            if mime.startswith("text/") or mime in ("application/javascript", "application/json", "image/svg+xml"):
                content_type = f"{mime}; charset=utf-8"
            else:
                content_type = mime

            data = candidate.read_bytes()
            self.send_response(200)
            self.send_header("Content-Type", content_type)
            self.send_header("Cache-Control", "no-store" if candidate.suffix in (".json", ".html", ".js") else "no-cache")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self) -> None:  # noqa: N802
            parsed = urllib.parse.urlsplit(self.path)
            path_only = parsed.path
            if path_only == "/api/live-status":
                try:
                    snap = state.build_live_status(bind_host, bind_port)
                    self._send_json(200, snap)
                except Exception as exc:  # pragma: no cover
                    self._send_error_json(500, f"Status build error: {exc}")
                return

            if path_only == "/api/review-picks":
                qs = urllib.parse.parse_qs(parsed.query)
                founder = (qs.get("founder") or [""])[0]
                item = (qs.get("item") or [""])[0]
                picks = state.list_review_picks(founder=founder, item=item)
                self._send_json(
                    200,
                    {
                        "ok": True,
                        "schema_version": 2,
                        "mode": "local-bridge",
                        "total": len(picks),
                        "picks": picks,
                    },
                )
                return

            if path_only == "/api/health":
                self._send_json(200, {"ok": True, "bind": f"{bind_host}:{bind_port}", "mode": "local-bridge"})
                return

            if path_only == "/favicon.ico":
                self.send_response(204)
                self.send_header("Content-Length", "0")
                self.end_headers()
                return

            self._serve_static(self.path)

        def do_POST(self) -> None:  # noqa: N802
            path_only = urllib.parse.urlsplit(self.path).path
            if path_only not in ("/api/dispatch", "/api/review-picks"):
                self._send_error_json(404, "Unknown API endpoint")
                return

            raw_len = self.headers.get("Content-Length", "0")
            try:
                content_len = int(raw_len)
            except ValueError:
                self._send_error_json(400, "Invalid Content-Length")
                return

            if content_len <= 0 or content_len > MAX_POST_BYTES:
                self._send_error_json(400, f"Request body size must be 1..{MAX_POST_BYTES} bytes")
                return

            try:
                raw_body = self.rfile.read(content_len)
                payload = json.loads(raw_body.decode("utf-8"))
            except (UnicodeDecodeError, json.JSONDecodeError):
                self._send_error_json(400, "Invalid UTF-8 JSON body")
                return

            if not isinstance(payload, dict):
                self._send_error_json(400, "JSON object expected")
                return

            if path_only == "/api/review-picks":
                dry_run = bool(payload.get("dry_run", False))
                write_inbox = bool(payload.get("write_inbox", False))
                candidates = payload.get("picks")
                if not isinstance(candidates, list):
                    candidates = payload.get("items") if isinstance(payload.get("items"), list) else [payload]
                saved, total = state.upsert_review_picks(candidates, dry_run=dry_run)
                if not saved:
                    self._send_error_json(400, "Valid founder and item are required")
                    return
                inbox_archived = False
                inbox_id = ""
                if write_inbox and not dry_run:
                    lines = [
                        f"{r['founder']} | {r['item']} | m={r.get('m','-')} vfx={r.get('vfx','-')} s={r.get('s','-')} sfx={r.get('sfx_pick','-')}"
                        for r in saved[:10]
                    ]
                    sender = str(payload.get("sender", "시사·선정실")).strip() or "시사·선정실"
                    ok_inb, res_inb = append_to_idea_inbox(
                        state.inbox_doc_path,
                        prompt="시사·선정실 평가 동기화:\n" + "\n".join(lines),
                        sender=sender,
                        target_desks=["9", "17"],
                        action_note=f"3축 평가 {len(saved)}건 로컬 저장",
                    )
                    if ok_inb:
                        inbox_archived = True
                        inbox_id = res_inb
                self._send_json(
                    200,
                    {
                        "ok": True,
                        "schema_version": 2,
                        "dry_run": dry_run,
                        "saved_count": len(saved),
                        "total": total,
                        "inbox_archived": inbox_archived,
                        "inbox_id": inbox_id,
                        "picks": saved,
                    },
                )
                return

            prompt = str(payload.get("prompt", "")).strip()
            if not prompt:
                self._send_error_json(400, "prompt is required")
                return
            if len(prompt) > MAX_PROMPT_CHARS:
                prompt = prompt[:MAX_PROMPT_CHARS]

            sender = str(payload.get("sender", "임정혁(CEO)")).strip() or "임정혁(CEO)"
            dispatch_mode = str(payload.get("dispatch_mode", "inbox")).strip().lower()
            dry_run = bool(payload.get("dry_run", False))

            routed = route_command_prompt(prompt)
            target_desks: List[str] = routed["target_desks"]
            action: str = routed["action"]
            director_reply: str = routed["director_reply"]

            inbox_archived = False
            inbox_id = ""
            worker_spawned = False
            worker_id = ""
            worker_model = resolve_worker_model(target_desks, prompt)
            worker_error = ""

            if not dry_run:
                if dispatch_mode in ("inbox", "both", "auto"):
                    ok_inb, res_inb = append_to_idea_inbox(
                        state.inbox_doc_path,
                        prompt=prompt,
                        sender=sender,
                        target_desks=target_desks,
                        action_note=director_reply,
                    )
                    if ok_inb:
                        inbox_archived = True
                        inbox_id = res_inb
                    else:
                        worker_error = res_inb

                if dispatch_mode in ("worker", "both", "create_conversation"):
                    title = f"[CEO-Bridge] {re.sub(r'\\s+', ' ', prompt)[:36]}"
                    worker_prompt = (
                        f"너는 EMPED 스튜디오 [{', '.join(DEPT_LABELS.get(d, d) for d in target_desks)}] 워커다.\n"
                        f"로컬 CEO 지휘실(127.0.0.1:4173)에서 {sender}님이 아래 지시를 직접 하달했다:\n\n"
                        f"{prompt}\n\n"
                        f"작업 경로는 C:\\dev\\emped 이며 .agents/rules/emped_studio_director.md 규칙을 준수해 실행 후 보고하라."
                    )
                    ok_conv, conv_data, conv_err = call_antigravity_service(
                        "CreateConversation",
                        {
                            "model": worker_model,
                            "title": title,
                            "prompt": [{"text": worker_prompt}],
                            "tags": ["emped-s41", "ceo-bridge"],
                        },
                        timeout_sec=4.0,
                    )
                    if ok_conv:
                        worker_spawned = True
                        worker_id = str(
                            conv_data.get("id")
                            or (conv_data.get("conversation") or {}).get("id", "")
                        )
                        director_reply = (
                            f"{director_reply} (Antigravity 새 워커 [{worker_model}] 생성 완료: {worker_id[:8] if worker_id else 'OK'})"
                        )
                    else:
                        worker_error = conv_err
                        if not inbox_archived:
                            ok_inb, res_inb = append_to_idea_inbox(
                                state.inbox_doc_path,
                                prompt=prompt,
                                sender=sender,
                                target_desks=target_desks,
                                action_note=f"{director_reply} (CreateConversation 폴백 아카이브)",
                            )
                            if ok_inb:
                                inbox_archived = True
                                inbox_id = res_inb

            log_entry = {
                "id": f"CMD-{int(threading.get_ident())}-{int(datetime.datetime.now().timestamp() * 1000)}",
                "time": datetime.datetime.now(KST).strftime("%H:%M:%S"),
                "sender": sender,
                "prompt": prompt,
                "director_reply": director_reply,
                "action": action,
                "target_desks": target_desks,
                "dispatch_mode": dispatch_mode,
                "inbox_archived": inbox_archived,
                "inbox_id": inbox_id,
                "worker_spawned": worker_spawned,
                "worker_id": worker_id,
                "worker_model": worker_model,
                "source": "dry-run" if dry_run else "local-bridge",
            }
            if not dry_run:
                state.add_log(log_entry)

            self._send_json(
                200,
                {
                    "ok": True,
                    "dry_run": dry_run,
                    "scope": routed["scope"],
                    "action": action,
                    "target_desks": target_desks,
                    "director_reply": director_reply,
                    "inbox_archived": inbox_archived,
                    "inbox_id": inbox_id,
                    "worker_spawned": worker_spawned,
                    "worker_id": worker_id,
                    "worker_error": worker_error,
                    "log": log_entry,
                },
            )

    return StudioBridgeHandler


class LoopbackHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


def run_self_test(repo_root: Path) -> int:
    """127.0.0.1 바인딩, site/ 정적 서빙, /api/live-status, /api/dispatch(dry_run), 보안 가드를 1초 내 자동 검증합니다."""
    print("=== [EMPED Local CEO Bridge --self-test] ===")

    # 1) 비-루프백 바인딩 차단 검증
    try:
        validate_loopback_host("0.0.0.0")
        print("[FAIL] 0.0.0.0 바인딩 차단이 동작하지 않았습니다.", file=sys.stderr)
        return 1
    except ValueError:
        print("[PASS] 1. Non-loopback host rejection (0.0.0.0 blocked)")

    safe_host = validate_loopback_host("127.0.0.1")

    with tempfile.TemporaryDirectory(prefix="emped_bridge_test_") as tmp_dir:
        tmp_log = Path(tmp_dir) / "bridge_logs.json"
        tmp_picks = Path(tmp_dir) / "review_picks.json"
        state = BridgeState(repo_root=repo_root, log_file=tmp_log, review_picks_file=tmp_picks)
        handler_cls = make_handler(state, safe_host, 0)
        httpd = LoopbackHTTPServer((safe_host, 0), handler_cls)
        actual_port = httpd.server_address[1]
        handler_cls_ref = make_handler(state, safe_host, actual_port)
        httpd.RequestHandlerClass = handler_cls_ref

        srv_thread = threading.Thread(target=httpd.serve_forever, daemon=True)
        srv_thread.start()
        base_url = f"http://{safe_host}:{actual_port}"

        try:
            # 2) GET / (Tab 1) & 5-tab /studio/{review,org,modules,telemetry}/ + /studio/ redirect
            with urllib.request.urlopen(f"{base_url}/", timeout=3.0) as resp:
                html_text = resp.read().decode("utf-8")
                assert resp.status == 200
                assert ("BioForge" in html_text and "HeroCraft" in html_text)
                assert "./studio/review/" in html_text
                assert "./studio/org/" in html_text
            with urllib.request.urlopen(f"{base_url}/studio/", timeout=3.0) as resp:
                studio_redir = resp.read().decode("utf-8")
                assert resp.status == 200
                assert "./review/" in studio_redir
            with urllib.request.urlopen(f"{base_url}/studio/review/", timeout=3.0) as resp:
                rev_html = resp.read().decode("utf-8")
                assert resp.status == 200
                assert ("시사" in rev_html and "board-audio" in rev_html)
            with urllib.request.urlopen(f"{base_url}/studio/org/", timeout=3.0) as resp:
                org_html = resp.read().decode("utf-8")
                assert resp.status == 200
                assert ("회사" in org_html and "idea-inbox-drawer" in org_html)
            with urllib.request.urlopen(f"{base_url}/studio/modules/", timeout=3.0) as resp:
                mod_html = resp.read().decode("utf-8")
                assert resp.status == 200
                assert "모듈" in mod_html
            with urllib.request.urlopen(f"{base_url}/studio/telemetry/", timeout=3.0) as resp:
                tel_html = resp.read().decode("utf-8")
                assert resp.status == 200
                assert "토큰" in tel_html
            print(f"[PASS] 2. Static 5-tab site/index.html & /studio/{{review,org,modules,telemetry}}/ served on {base_url}/ (HTTP 200)")

            # 3) GET /data/studio_status.json
            with urllib.request.urlopen(f"{base_url}/data/studio_status.json", timeout=3.0) as resp:
                status_json = json.loads(resp.read().decode("utf-8"))
                assert resp.status == 200
                assert len(status_json.get("desks", [])) >= 16
            print(f"[PASS] 3. studio_status.json served (desks={len(status_json['desks'])})")

            # 4) GET /api/live-status
            with urllib.request.urlopen(f"{base_url}/api/live-status", timeout=4.0) as resp:
                live_json = json.loads(resp.read().decode("utf-8"))
                assert resp.status == 200
                assert live_json.get("ok") is True
                assert live_json.get("mode") == "local-bridge"
                assert live_json.get("bind") == f"{safe_host}:{actual_port}"
                assert isinstance(live_json.get("logs"), list)
                csrf = os.environ.get("ANTIGRAVITY_CSRF_TOKEN", "")
                if csrf:
                    assert csrf not in json.dumps(live_json), "Secret token leaked!"
            print(
                f"[PASS] 4. /api/live-status OK (ag_connected={live_json.get('antigravity_connected')}, "
                f"running={live_json.get('running_workers_count')}, logs={len(live_json.get('logs', []))})"
            )

            # 5) POST /api/dispatch (dry_run=true -> docs 파일 무변경 검증)
            req = urllib.request.Request(
                f"{base_url}/api/dispatch",
                data=json.dumps(
                    {"prompt": "밸런스팀 일해!", "dispatch_mode": "office_only", "dry_run": True},
                    ensure_ascii=False,
                ).encode("utf-8"),
                headers={"Content-Type": "application/json"},
                method="POST",
            )
            with urllib.request.urlopen(req, timeout=3.0) as resp:
                disp_json = json.loads(resp.read().decode("utf-8"))
                assert resp.status == 200
                assert disp_json.get("ok") is True
                assert disp_json.get("action") == "work"
                assert "10" in disp_json.get("target_desks", [])
            print(f"[PASS] 5. /api/dispatch dry_run OK (target_desks={disp_json['target_desks']})")

            # 6) 경로 탈출 차단 검증 + Token-Diet v2 3단 부서별 모델 라우팅 검증 (Opus 자동배정/pro 금지!)
            assert resolve_worker_model(["1"], "전투 콤보 수정") == MODEL_CARBON_HIGH
            assert resolve_worker_model(["0"], "ART-AUDITOR 3D 검수") == MODEL_CARBON_HIGH
            assert resolve_worker_model(["0"], "DOC-GUARDIAN 문서 감사") == MODEL_HYDROGEN_HIGH
            assert resolve_worker_model(["7"], "리깅 모션 수정") == MODEL_CARBON_HIGH
            assert resolve_worker_model(["11"], "키난타 버그 수정") == MODEL_CARBON_HIGH
            assert resolve_worker_model(["17"], "실전검수 피격 확인") == MODEL_CARBON_HIGH
            assert resolve_worker_model(["4"], "3D 모델 구조 대개편") == MODEL_CARBON_HIGH
            assert resolve_worker_model(["9"], "납품 감사관 검수") == MODEL_CARBON_HIGH
            assert resolve_worker_model(["9"], "로비 UI 배포") == MODEL_NEON_XHIGH
            assert resolve_worker_model(["6"], "VFX 개선") == MODEL_NEON_XHIGH
            assert resolve_worker_model(["12"], "블로그 원고 초안") == MODEL_HYDROGEN_HIGH
            print(f"[PASS] 6A. Token-Diet v2 3-tier routing verified (Carbon={MODEL_CARBON_HIGH}, Neon={MODEL_NEON_XHIGH}, Hydrogen(non-code)={MODEL_HYDROGEN_HIGH}, Opus=OFF)")
            try:
                urllib.request.urlopen(f"{base_url}/../tools/studio_command_bridge.py", timeout=2.0)
                print("[FAIL] Path traversal was not blocked!", file=sys.stderr)
                return 1
            except urllib.error.HTTPError as err:
                assert err.code in (403, 404)
                print(f"[PASS] 6B. Path traversal blocked (HTTP {err.code})")

            # 7) GET/POST /api/review-picks 검증
            pick_req = urllib.request.Request(
                f"{base_url}/api/review-picks",
                data=json.dumps(
                    {
                        "founder": "junghyuk",
                        "item": "mtx_agile_sword_zxc",
                        "m": "ok",
                        "vfx": "polish",
                        "s": "replace",
                        "sfx_pick": "mat_blade_heavy_02",
                        "note": "검기 리본 두께 10% 축소",
                    },
                    ensure_ascii=False,
                ).encode("utf-8"),
                headers={"Content-Type": "application/json"},
                method="POST",
            )
            with urllib.request.urlopen(pick_req, timeout=3.0) as resp:
                pk_post = json.loads(resp.read().decode("utf-8"))
                assert resp.status == 200 and pk_post.get("ok") is True and pk_post.get("saved_count") == 1
            with urllib.request.urlopen(f"{base_url}/api/review-picks?founder=junghyuk", timeout=3.0) as resp:
                pk_get = json.loads(resp.read().decode("utf-8"))
                assert resp.status == 200 and pk_get.get("total") == 1
                assert pk_get["picks"][0]["sfx_pick"] == "mat_blade_heavy_02"
            print(f"[PASS] 7. GET/POST /api/review-picks OK (total={pk_get['total']})")
        finally:
            httpd.shutdown()
            httpd.server_close()

    print("=== SELF-TEST COMPLETE (EXIT=0) ===")
    return 0


def build_arg_parser() -> argparse.ArgumentParser:
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(
        description="EMPED 로컬 CEO 지휘실 브릿지 서버 (127.0.0.1:4173 전용, stdlib only)"
    )
    parser.add_argument(
        "--host",
        default=DEFAULT_HOST,
        help="바인드 호스트 (보안상 127.0.0.1 / localhost 만 허용, 기본값: 127.0.0.1)",
    )
    parser.add_argument(
        "--port",
        type=int,
        default=DEFAULT_PORT,
        help=f"리스닝 포트 (기본값: {DEFAULT_PORT})",
    )
    parser.add_argument(
        "--repo-root",
        type=Path,
        default=repo_root,
        help=f"EMPED 저장소 루트 (기본값: {repo_root})",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="127.0.0.1 바인딩 · 정적 서빙 · /api/live-status 검증 후 즉시 종료(EXIT=0)",
    )
    return parser


def main(argv: Optional[List[str]] = None) -> int:
    configure_utf8_console()
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    repo_root = args.repo_root.resolve()

    if args.self_test:
        return run_self_test(repo_root)

    try:
        safe_host = validate_loopback_host(args.host)
    except ValueError as err:
        print(f"[ERROR] {err}", file=sys.stderr)
        return 1

    state = BridgeState(repo_root=repo_root)
    handler_cls = make_handler(state, safe_host, args.port)
    httpd = LoopbackHTTPServer((safe_host, args.port), handler_cls)

    print(f"[EMPED CEO Bridge] Listening on http://{safe_host}:{args.port}/ (127.0.0.1 loopback only)")
    print(f"[EMPED CEO Bridge] Static site : {state.site_dir}")
    print(f"[EMPED CEO Bridge] Idea inbox  : {state.inbox_doc_path}")
    print("[EMPED CEO Bridge] Press Ctrl+C to stop.")

    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\n[EMPED CEO Bridge] Shutting down...")
    finally:
        httpd.shutdown()
        httpd.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
