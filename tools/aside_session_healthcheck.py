#!/usr/bin/env python3
"""BioForge x HeroCraft [AX Team] Aside Multi-Profile READ-ONLY Session Healthcheck.

Python 3 standard-library-only tool integrated into the 05:30 / 18:00 KST AX Pre-Flight Hook.
Reads the Git-external profile registry (`C:\\Users\\wjdgu\\.bioforge_aside_profiles.json`),
checks `aside host profiles` connection status, and in `--live` mode performs strictly
READ-ONLY login verification via `aside repl --profile <id> --json`.

Compliance invariants (NEVER VIOLATED):
  - Zero passwords, cookies, or auth tokens stored or read.
  - Zero login attempts, zero form fills, zero clicks on auth UI.
  - Zero CAPTCHA / 2FA / anti-bot bypass. Any auth gate immediately yields `LOGIN_REQUIRED`
    and prints a top-of-report Markdown alert banner for 1-time manual user re-login.

Usage:
  py tools/aside_session_healthcheck.py --self-test
  py tools/aside_session_healthcheck.py
  py tools/aside_session_healthcheck.py --live
  py tools/aside_session_healthcheck.py --live --json
  py tools/aside_session_healthcheck.py --live --profile-key bioforge_main
"""

from __future__ import annotations

import argparse
from dataclasses import asdict, dataclass, field
from datetime import datetime, timedelta, timezone
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
from typing import Any, Callable
from urllib.parse import urlparse


KST = timezone(timedelta(hours=9))
DEFAULT_REGISTRY_PATH = Path(r"C:\Users\wjdgu\.bioforge_aside_profiles.json")

FORBIDDEN_SECRET_KEYS = {
    "password",
    "passwd",
    "pwd",
    "secret",
    "api_key",
    "apikey",
    "access_token",
    "refresh_token",
    "auth_token",
    "token",
    "cookie",
    "cookies",
    "session_cookie",
    "csrf",
}

AUTH_CHALLENGE_PATTERNS = (
    re.compile(r"(?i)verify\s+you\s+are\s+human"),
    re.compile(r"(?i)\b(?:recaptcha|hcaptcha|turnstile|arkose)\b"),
    re.compile(r"(?i)\bcaptcha\b"),
    re.compile(r"(?i)two-factor|2-step\s+verification|enter\s+(?:the\s+)?verification\s+code"),
    re.compile(r"보안문자|자동입력\s*방지|2단계\s*인증|새로운\s*기기\s*로그인"),
)

LOGIN_URL_PATTERNS = (
    re.compile(r"(?i)nid\.naver\.com/nidlogin"),
    re.compile(r"(?i)sign\.dcinside\.com"),
    re.compile(r"(?i)auth\.services\.adobe\.com"),
    re.compile(r"(?i)ims-na1\.adobelogin\.com"),
    re.compile(r"(?i)accounts\.google\.com/(?:signin|v3/signin|o/oauth2)"),
    re.compile(r"(?i)github\.com/login"),
    re.compile(r"(?i)/login(?:[/?#]|$)"),
    re.compile(r"(?i)/signin(?:[/?#]|$)"),
    re.compile(r"(?i)/sign-in(?:[/?#]|$)"),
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


def _redact_email(text: str) -> str:
    """Mask email local-parts in Markdown alert banners to prevent PII leakage."""
    def _mask(match: re.Match[str]) -> str:
        local = match.group(1)
        domain = match.group(2)
        if len(local) <= 3:
            return f"{local[:1]}***@{domain}"
        return f"{local[:3]}***@{domain}"

    return re.sub(r"([A-Za-z0-9._%+-]+)@([A-Za-z0-9.-]+\.[A-Za-z]{2,})", _mask, text)


@dataclass
class ServiceCheckResult:
    profile_key: str
    profile_id: str
    service_name: str
    url: str
    expected_account: str
    auto_publish: Any
    status: str  # SESSION_OK | LOGIN_REQUIRED | DC_LOGIN_PENDING | WRONG_ACCOUNT | PROFILE_DISCONNECTED | CHECK_ERROR | SKIPPED_OFFLINE
    reason: str
    detected_account: str = ""
    observed_url: str = ""
    reused_existing_tab: bool = False


@dataclass
class ProfileCheckResult:
    profile_key: str
    profile_id: str
    expected_label: str
    connected: bool
    live_label: str = ""
    status: str = "DISCONNECTED"  # CONNECTED | DISCONNECTED | MISSING_PROFILE
    services: list[ServiceCheckResult] = field(default_factory=list)


@dataclass
class HealthcheckReport:
    checked_at_kst: str
    registry_path: str
    live_mode: bool
    aside_cli_available: bool
    all_profiles_connected: bool
    all_sessions_ok: bool
    needs_attention_count: int
    profiles: list[ProfileCheckResult] = field(default_factory=list)
    errors: list[str] = field(default_factory=list)
    banner_markdown: str = ""


def _scan_forbidden_secret_keys(obj: Any, path: str = "$") -> list[str]:
    hits: list[str] = []
    if isinstance(obj, dict):
        for key, val in obj.items():
            key_l = str(key).strip().lower()
            child_path = f"{path}.{key}"
            if key_l in FORBIDDEN_SECRET_KEYS:
                hits.append(child_path)
            hits.extend(_scan_forbidden_secret_keys(val, child_path))
    elif isinstance(obj, list):
        for idx, item in enumerate(obj):
            hits.extend(_scan_forbidden_secret_keys(item, f"{path}[{idx}]"))
    return hits


def load_registry(registry_path: Path) -> tuple[dict[str, Any], list[str]]:
    errors: list[str] = []
    if not registry_path.exists():
        return {}, [f"Registry file not found: {registry_path}"]
    try:
        raw = registry_path.read_text(encoding="utf-8", errors="replace")
        data = json.loads(raw)
    except (OSError, json.JSONDecodeError) as exc:
        return {}, [f"Failed to load registry JSON ({registry_path}): {exc}"]

    if not isinstance(data, dict) or not isinstance(data.get("profiles"), dict):
        return {}, [f"Invalid registry format: missing top-level 'profiles' object in {registry_path}"]

    secret_hits = _scan_forbidden_secret_keys(data)
    if secret_hits:
        errors.append(
            f"SECURITY_POLICY_VIOLATION: Forbidden secret/password key(s) in registry: {', '.join(secret_hits)}"
        )

    policy = data.get("policy", {})
    if not isinstance(policy, dict) or not policy.get("no_passwords_stored", False):
        errors.append("SECURITY_POLICY_VIOLATION: policy.no_passwords_stored must be true.")
    if not isinstance(policy, dict) or not policy.get("never_bypass_auth_or_captcha", False):
        errors.append("SECURITY_POLICY_VIOLATION: policy.never_bypass_auth_or_captcha must be true.")

    return data, errors


def resolve_aside_executable() -> str | None:
    for candidate in ("aside", "aside.cmd", "aside.exe"):
        found = shutil.which(candidate)
        if found:
            return found
    return None


def parse_aside_profiles_output(stdout: str) -> dict[str, dict[str, Any]]:
    """Parse output from `aside host profiles --json` or tab-separated `aside host profiles`."""
    text = stdout.strip()
    profiles: dict[str, dict[str, Any]] = {}
    if not text:
        return profiles

    # 1. JSON format: {"host":"local","profiles":[{"profileId":"...","label":"...","connected":true}]}
    if text.startswith("{") or text.startswith("["):
        try:
            payload = json.loads(text)
            rows = payload.get("profiles", []) if isinstance(payload, dict) else payload
            if isinstance(rows, list):
                for row in rows:
                    if not isinstance(row, dict):
                        continue
                    pid = str(row.get("profileId") or row.get("id") or "").strip()
                    if not pid:
                        continue
                    connected = row.get("connected")
                    if connected is None:
                        status_str = str(row.get("status", "")).strip().lower()
                        connected = status_str == "connected"
                    profiles[pid] = {
                        "profileId": pid,
                        "label": str(row.get("label", "")).strip(),
                        "connected": bool(connected),
                    }
                return profiles
        except json.JSONDecodeError:
            pass

    # 2. TSV fallback: PROFILE\tLABEL\tSTATUS
    for line in text.splitlines():
        raw_line = line.strip()
        if not raw_line or raw_line.upper().startswith("PROFILE"):
            continue
        parts = [p.strip() for p in re.split(r"\t+|\s{2,}", raw_line) if p.strip()]
        if len(parts) < 2:
            continue
        pid = parts[0]
        status_str = parts[-1].lower()
        label = " ".join(parts[1:-1]) if len(parts) >= 3 else ""
        profiles[pid] = {
            "profileId": pid,
            "label": label,
            "connected": status_str == "connected",
        }
    return profiles


def fetch_aside_host_profiles(
    aside_bin: str,
    timeout_sec: int = 20,
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> tuple[dict[str, dict[str, Any]], str | None]:
    for cmd in ([aside_bin, "host", "profiles", "--json"], [aside_bin, "host", "profiles"]):
        try:
            proc = runner(
                cmd,
                capture_output=True,
                text=True,
                encoding="utf-8",
                errors="replace",
                timeout=timeout_sec,
                check=False,
            )
        except (OSError, subprocess.SubprocessError) as exc:
            return {}, f"Failed to run {' '.join(cmd)}: {exc}"
        if proc.returncode == 0 and proc.stdout.strip():
            parsed = parse_aside_profiles_output(proc.stdout)
            if parsed:
                return parsed, None
    return {}, "aside host profiles returned no parseable profiles."


def classify_live_service_snapshot(
    service_url: str,
    expected_account: str,
    final_url: str,
    title: str,
    snapshot_text: str,
) -> tuple[str, str, str]:
    """Classify READ-ONLY browser snapshot into (status, reason, detected_account).

    Returns status in: SESSION_OK | LOGIN_REQUIRED | DC_LOGIN_PENDING | WRONG_ACCOUNT.
    """
    combined = f"{title}\n{snapshot_text}"
    final_url_l = (final_url or "").lower()
    service_url_l = (service_url or "").lower()

    # 1. CAPTCHA / 2FA / Anti-bot gate -> NEVER bypass, immediately LOGIN_REQUIRED
    for pat in AUTH_CHALLENGE_PATTERNS:
        if pat.search(combined):
            return ("LOGIN_REQUIRED", "AUTH_CHALLENGE_DETECTED_NO_BYPASS", "")

    # 2. DC Inside (gall.dcinside.com) — READ-ONLY check; logged-out yields DC_LOGIN_PENDING
    #    (NEVER treat '글쓰기' alone as logged-in because anonymous '유동' sees '글쓰기' too!)
    if "dcinside.com" in service_url_l:
        for pat in LOGIN_URL_PATTERNS:
            if pat.search(final_url_l):
                return (
                    "DC_LOGIN_PENDING",
                    f"DC_LOGIN_PENDING_REDIRECTED_TO_LOGIN ({final_url})",
                    "",
                )
        has_logout_control = bool(
            re.search(r'(?:link|button)\s+"로그아웃"', snapshot_text)
        )
        has_dc_profile_controls = any(
            marker in snapshot_text
            for marker in (
                'link "갤로그"',
                'link "내 정보"',
                'link "마이갤"',
                'link "고정닉"',
                'link "반고닉"',
            )
        )
        has_dc_login_prompt = bool(
            re.search(
                r'(?:link|button)\s+"(?:로그인|로그인해\s*주세요|DC\s*로그인)"|'
                r'textbox\s+"(?:식별\s*코드|아이디|비밀번호)"|'
                r'로그인을\s*해주세요|로그인\s*후\s*이용',
                snapshot_text,
            )
        )
        if has_dc_login_prompt and not has_logout_control:
            return (
                "DC_LOGIN_PENDING",
                "DC_LOGIN_PENDING_NOT_SIGNED_IN_GONIK_REQUIRED_NO_YUDONG",
                "",
            )
        if has_logout_control or (has_dc_profile_controls and not has_dc_login_prompt):
            nick_m = re.search(r'([가-힣A-Za-z0-9_]{2,20})님\s*(?:로그아웃|갤로그)?', snapshot_text)
            detected = nick_m.group(1) if nick_m else "DC 고닉/반고닉"
            return ("SESSION_OK", "DC_GONIK_SESSION_CONFIRMED", detected)
        return (
            "DC_LOGIN_PENDING",
            "DC_LOGIN_PENDING_SESSION_UNCONFIRMED_NO_YUDONG",
            "",
        )

    # 3. Explicit login redirect URL -> LOGIN_REQUIRED
    for pat in LOGIN_URL_PATTERNS:
        if pat.search(final_url_l):
            return ("LOGIN_REQUIRED", f"REDIRECTED_TO_LOGIN ({final_url})", "")

    # 3. Naver Blog (blog.naver.com/bioforgedev)
    if "blog.naver.com" in service_url_l:
        if "wjdgur2531" in combined.lower() or "blogid=wjdgur2531" in final_url_l:
            return (
                "WRONG_ACCOUNT",
                "PERSONAL_ACCOUNT_WJDUGUR2531_DETECTED_ON_BIOFORGE_BLOG",
                "wjdgur2531",
            )
        # Check Naver top-bar explicit login link
        has_login_link = bool(re.search(r'link\s+"로그인"', snapshot_text))
        has_bio_user = bool(
            re.search(r'link\s+"bio(?:\s+내정보\s+보기)?"', snapshot_text)
            or "bioforge_lab" in combined.lower()
        )
        has_owner_controls = any(
            marker in snapshot_text
            for marker in ('link "글쓰기"', 'link "관리"', 'link "태그수정"', 'link "수정"')
        )
        is_bioforgedev_blog = (
            "bioforgedev" in final_url_l
            or "bioforgedev" in combined.lower()
            or "BioForge" in combined
        )
        if has_login_link:
            return ("LOGIN_REQUIRED", "NAVER_BLOG_LOGGED_OUT_LOGIN_LINK_VISIBLE", "")
        if is_bioforgedev_blog and has_owner_controls and has_bio_user:
            return ("SESSION_OK", "BIOFORGE_LAB_OWNER_CONTROLS_CONFIRMED", "bio (bioforgedev)")
        if is_bioforgedev_blog and has_owner_controls:
            return ("SESSION_OK", "BLOG_OWNER_CONTROLS_CONFIRMED", "bioforgedev owner")
        return (
            "LOGIN_REQUIRED",
            "BLOG_OWNER_CONTROLS_MISSING_VIEWER_OR_WRONG_ACCOUNT",
            "",
        )

    # 4. Naver Cafe (cafe.naver.com/irisflag)
    if "cafe.naver.com" in service_url_l:
        if "bioforge_lab" in combined.lower() or 'link "bio 내정보 보기"' in snapshot_text:
            return (
                "WRONG_ACCOUNT",
                "BIOFORGE_LAB_ACCOUNT_DETECTED_ON_PERSONAL_CAFE_PROFILE",
                "bioforge_lab",
            )
        has_login_link = bool(re.search(r'link\s+"로그인"', snapshot_text))
        has_join_cta = 'link "카페 가입하기"' in snapshot_text
        has_member_controls = any(
            marker in snapshot_text
            for marker in (
                'link "카페 글쓰기"',
                'button "카페 글쓰기"',
                'link "로그아웃"',
                "커먼쨱깃",
                "wjdgur2531",
            )
        )
        if has_login_link:
            return ("LOGIN_REQUIRED", "NAVER_CAFE_LOGGED_OUT_LOGIN_LINK_VISIBLE", "")
        if has_member_controls:
            acct = "커먼쨱깃" if "커먼쨱깃" in snapshot_text else expected_account
            return ("SESSION_OK", "NAVER_CAFE_MEMBER_SESSION_CONFIRMED", acct)
        if has_join_cta:
            return ("LOGIN_REQUIRED", "NAVER_CAFE_NOT_SIGNED_IN_JOIN_CTA_VISIBLE", "")
        return ("LOGIN_REQUIRED", "NAVER_CAFE_SESSION_UNCONFIRMED", "")

    # 5. Adobe Mixamo (mixamo.com)
    if "mixamo.com" in service_url_l:
        if re.search(r'(?i)(?:button|link)\s+"(?:Log\s*In|Sign\s*In|Sign\s*Up\s*Free)"', snapshot_text):
            return ("LOGIN_REQUIRED", "MIXAMO_LOGIN_BUTTON_VISIBLE", "")
        if any(
            token in snapshot_text
            for token in ("Upload Character", "My Assets", "Characters", "Animations")
        ):
            return ("SESSION_OK", "MIXAMO_AUTHENTICATED_WORKSPACE_CONFIRMED", expected_account)
        return ("LOGIN_REQUIRED", "MIXAMO_WORKSPACE_NOT_DETECTED", "")

    # 6. fal.ai (fal.ai/dashboard/build)
    if "fal.ai" in service_url_l:
        if re.search(
            r'(?i)(?:button|link)\s+"(?:Sign\s*in|Log\s*in|Continue\s+with\s+(?:GitHub|Google))"',
            snapshot_text,
        ):
            return ("LOGIN_REQUIRED", "FAL_LOGIN_PROMPT_VISIBLE", "")
        if "fal.ai/dashboard" in final_url_l and any(
            token in combined
            for token in ("Dashboard", "Keys", "Billing", "Playground", "Queue", "Build", "ljh-9809")
        ):
            acct = "ljh-9809" if "ljh-9809" in combined else expected_account
            return ("SESSION_OK", "FAL_DASHBOARD_SESSION_CONFIRMED", acct)
        return ("LOGIN_REQUIRED", "FAL_DASHBOARD_NOT_ACCESSIBLE", "")

    # 7. Tripo3D (studio.tripo3d.ai)
    if "tripo3d.ai" in service_url_l:
        if re.search(
            r'(?i)(?:button|link)\s+"(?:Sign\s*in|Log\s*in|Sign\s*up|로그인|회원가입)"',
            snapshot_text,
        ):
            return ("LOGIN_REQUIRED", "TRIPO3D_LOGIN_PROMPT_VISIBLE", "")
        if any(
            token in combined
            for token in ("Generate", "My Assets", "Workspace", "Credits", "Text to 3D", "생성", "크레딧", "에셋")
        ):
            return ("SESSION_OK", "TRIPO3D_STUDIO_SESSION_CONFIRMED", expected_account)
        return ("LOGIN_REQUIRED", "TRIPO3D_STUDIO_SESSION_UNCONFIRMED", "")

    # Generic fallback
    if re.search(r'(?i)(?:button|link)\s+"(?:Sign\s*in|Log\s*in|로그인)"', snapshot_text):
        return ("LOGIN_REQUIRED", "GENERIC_LOGIN_BUTTON_VISIBLE", "")
    return ("SESSION_OK", "GENERIC_PAGE_REACHABLE_NO_LOGIN_PROMPT", expected_account)


def _build_readonly_repl_script(service_url: str) -> str:
    """Build strictly READ-ONLY Aside REPL JS that never clicks, types, or leaves temp tabs."""
    url_json = json.dumps(service_url)
    parsed = urlparse(service_url)
    host = parsed.netloc.lower()
    path = parsed.path.lower().rstrip("/")
    host_json = json.dumps(host)
    path_json = json.dumps(path)
    extra_filter = ""
    if host == "blog.naver.com" and "bioforgedev" in path:
        extra_filter = (
            '  if (!u.includes("bioforgedev") || u.includes("wjdgur2531")) continue;\n'
        )
    elif "dcinside.com" in host and parsed.query:
        q_lower = parsed.query.lower()
        q_json = json.dumps(q_lower)
        extra_filter = (
            f'  if (u.includes({q_json})) {{ matched = tab; break; }}\n'
        )
    return f"""
const targetUrl = {url_json};
const targetHost = {host_json};
const targetPath = {path_json};
const openTabs = await listBrowserTabs();
let matched = null;
for (const tab of openTabs) {{
  const u = (tab.url || "").toLowerCase();
  if (!u.includes(targetHost)) continue;
{extra_filter}  if (targetPath && targetPath !== "/" && u.includes(targetPath)) {{
    matched = tab;
    break;
  }}
  if (!matched) matched = tab;
}}
let p = null;
let openedTemp = false;
try {{
  if (matched) {{
    p = await attachBrowserTab(matched.targetId);
  }} else {{
    p = await openTab(targetUrl);
    openedTemp = true;
  }}
  const snap = await snapshot(p, {{ interactive: true }});
  const result = {{
    reused: !openedTemp,
    finalUrl: p.url(),
    title: await p.title(),
    tree: (snap && snap.tree ? snap.tree : "").slice(0, 14000)
  }};
  console.log(JSON.stringify(result));
}} finally {{
  if (openedTemp && p) {{
    try {{ await closeTab(p); }} catch (_e) {{}}
  }}
}}
""".strip()


def _extract_repl_json_payload(stdout: str) -> dict[str, Any] | None:
    text = stdout.strip()
    if not text:
        return None
    try:
        outer = json.loads(text)
    except json.JSONDecodeError:
        return None
    if isinstance(outer, dict) and isinstance(outer.get("run"), dict):
        content = outer["run"].get("content", [])
        for item in content:
            if isinstance(item, dict) and item.get("type") == "text":
                inner_text = str(item.get("text", "")).strip()
                if not inner_text:
                    continue
                for candidate in reversed(inner_text.splitlines()):
                    candidate = candidate.strip()
                    if candidate.startswith("{") and candidate.endswith("}"):
                        try:
                            return json.loads(candidate)
                        except json.JSONDecodeError:
                            continue
                try:
                    return json.loads(inner_text)
                except json.JSONDecodeError:
                    continue
    return None


def inspect_live_service_via_aside(
    aside_bin: str,
    profile_key: str,
    profile_id: str,
    service: dict[str, Any],
    timeout_sec: int = 45,
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> ServiceCheckResult:
    name = str(service.get("name", "Unknown Service"))
    url = str(service.get("url", ""))
    expected_account = str(service.get("expected_account", ""))
    auto_publish = service.get("auto_publish", False)

    js_code = _build_readonly_repl_script(url)
    try:
        proc = runner(
            [aside_bin, "repl", "--profile", profile_id, "--json", js_code],
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout_sec,
            check=False,
        )
    except (OSError, subprocess.SubprocessError) as exc:
        return ServiceCheckResult(
            profile_key=profile_key,
            profile_id=profile_id,
            service_name=name,
            url=url,
            expected_account=expected_account,
            auto_publish=auto_publish,
            status="CHECK_ERROR",
            reason=f"ASIDE_REPL_EXEC_ERROR: {exc}",
        )

    payload = _extract_repl_json_payload(proc.stdout)
    if proc.returncode != 0 or not isinstance(payload, dict):
        err_snip = (proc.stderr or proc.stdout or "").strip().splitlines()[:2]
        return ServiceCheckResult(
            profile_key=profile_key,
            profile_id=profile_id,
            service_name=name,
            url=url,
            expected_account=expected_account,
            auto_publish=auto_publish,
            status="CHECK_ERROR",
            reason=f"ASIDE_REPL_FAILED (rc={proc.returncode}): {' '.join(err_snip)[:200]}",
        )

    final_url = str(payload.get("finalUrl", url))
    title = str(payload.get("title", ""))
    tree = str(payload.get("tree", ""))
    reused = bool(payload.get("reused", False))

    status, reason, detected_account = classify_live_service_snapshot(
        service_url=url,
        expected_account=expected_account,
        final_url=final_url,
        title=title,
        snapshot_text=tree,
    )
    return ServiceCheckResult(
        profile_key=profile_key,
        profile_id=profile_id,
        service_name=name,
        url=url,
        expected_account=expected_account,
        auto_publish=auto_publish,
        status=status,
        reason=reason,
        detected_account=detected_account,
        observed_url=final_url,
        reused_existing_tab=reused,
    )


def format_expired_banner(report: HealthcheckReport) -> str:
    alerts: list[str] = []
    for prof in report.profiles:
        if not prof.connected:
            alerts.append(
                f"- 프로필 **`{prof.profile_key}`** (`{prof.profile_id[:8]}…`) — "
                f"`{prof.status}`: Aside 브라우저에서 해당 Chrome 프로필 연결 필요"
            )
            continue
        for svc in prof.services:
            if svc.status == "DC_LOGIN_PENDING":
                safe_acct = _redact_email(svc.expected_account)
                alerts.append(
                    f"- **`{prof.profile_key}`** · **{svc.service_name}** (`{svc.url}`) — "
                    f"**`DC_LOGIN_PENDING`** (`{svc.reason}`) · 기대 계정: `{safe_acct}` · "
                    "경고: DC 미로그인 상태(유동 작성 절대 금지 · 자동 로그인/캡차 우회 `0%` · "
                    "CEO `cafe_marketing` 프로필에서 1회 수동 고닉/반고닉 로그인 필요)"
                )
            elif svc.status in ("LOGIN_REQUIRED", "WRONG_ACCOUNT", "CHECK_ERROR"):
                safe_acct = _redact_email(svc.expected_account)
                alerts.append(
                    f"- **`{prof.profile_key}`** · **{svc.service_name}** (`{svc.url}`) — "
                    f"**`{svc.status}`** (`{svc.reason}`) · 기대 계정: `{safe_acct}` · "
                    "조치: 해당 Chrome 프로필에서 1회 수동 로그인(`로그인 상태 유지` 체크)"
                )

    if not alerts and not report.errors:
        return (
            f"> [!NOTE]\n"
            f"> **Aside 세션 헬스체크 정상 (`{report.checked_at_kst}`)** — "
            f"등록 프로필 {len(report.profiles)}/2 연결 유지 · 만료 세션 `0건` (READ-ONLY 점검)."
        )

    lines = [
        "> [!WARNING]",
        "> ### 세션 만료 알림 (재로그인 1회 필요)",
        f"> - **점검 시각:** `{report.checked_at_kst}` *(READ-ONLY · 로그인 시도/CAPTCHA/2FA 우회 `0%`)*",
        f"> - **조치 필요 항목 (`{len(alerts) + len(report.errors)}`건):**",
    ]
    for item in alerts:
        lines.append(f">   {item}")
    for err in report.errors:
        lines.append(f">   - **시스템 오류:** `{err}`")
    lines.append(
        "> - **운영 원칙:** 만료/계정 불일치 감지 즉시 해당 서비스 자동화 작업을 중단합니다. "
        "대표님께서 해당 프로필에서 1회 수동 재로그인 후 재실행하면 즉시 복구됩니다."
    )
    return "\n".join(lines)


def run_healthcheck(
    registry_path: Path,
    live: bool = False,
    profile_filter: set[str] | None = None,
    service_filter: list[str] | None = None,
    timeout_sec: int = 45,
    aside_bin: str | None = None,
    runner: Callable[..., subprocess.CompletedProcess[str]] = subprocess.run,
) -> HealthcheckReport:
    registry, reg_errors = load_registry(registry_path)
    checked_at = now_kst_str()

    if aside_bin is None:
        aside_bin = resolve_aside_executable()
    aside_available = aside_bin is not None

    errors = list(reg_errors)
    live_profiles: dict[str, dict[str, Any]] = {}
    if aside_available and aside_bin is not None:
        live_profiles, prof_err = fetch_aside_host_profiles(
            aside_bin, timeout_sec=min(timeout_sec, 25), runner=runner
        )
        if prof_err:
            errors.append(prof_err)
    else:
        errors.append("Aside CLI (`aside`) not found on PATH.")

    profile_results: list[ProfileCheckResult] = []
    profiles_cfg = registry.get("profiles", {}) if isinstance(registry, dict) else {}

    for profile_key, p_cfg in profiles_cfg.items():
        if profile_filter and profile_key not in profile_filter:
            continue
        pid = str(p_cfg.get("aside_profile_id", "")).strip()
        expected_label = str(p_cfg.get("label", "")).strip()
        live_info = live_profiles.get(pid)
        connected = bool(live_info and live_info.get("connected"))
        live_label = str(live_info.get("label", "")) if live_info else ""
        if live_info is None:
            p_status = "MISSING_PROFILE"
        elif connected:
            p_status = "CONNECTED"
        else:
            p_status = "DISCONNECTED"

        svc_results: list[ServiceCheckResult] = []
        for svc in p_cfg.get("services", []):
            svc_name = str(svc.get("name", ""))
            svc_url = str(svc.get("url", ""))
            if service_filter:
                hay = f"{svc_name} {svc_url}".lower()
                if not any(tok.lower() in hay for tok in service_filter):
                    continue

            if not connected:
                svc_results.append(
                    ServiceCheckResult(
                        profile_key=profile_key,
                        profile_id=pid,
                        service_name=svc_name,
                        url=svc_url,
                        expected_account=str(svc.get("expected_account", "")),
                        auto_publish=svc.get("auto_publish", False),
                        status="PROFILE_DISCONNECTED",
                        reason=f"PROFILE_{p_status}",
                    )
                )
            elif not live:
                svc_results.append(
                    ServiceCheckResult(
                        profile_key=profile_key,
                        profile_id=pid,
                        service_name=svc_name,
                        url=svc_url,
                        expected_account=str(svc.get("expected_account", "")),
                        auto_publish=svc.get("auto_publish", False),
                        status="SKIPPED_OFFLINE",
                        reason="PROFILE_CONNECTED_PASS_LIVE_FLAG_FOR_WEB_SESSION_CHECK",
                    )
                )
            else:
                assert aside_bin is not None
                svc_results.append(
                    inspect_live_service_via_aside(
                        aside_bin=aside_bin,
                        profile_key=profile_key,
                        profile_id=pid,
                        service=svc,
                        timeout_sec=timeout_sec,
                        runner=runner,
                    )
                )

        profile_results.append(
            ProfileCheckResult(
                profile_key=profile_key,
                profile_id=pid,
                expected_label=expected_label,
                connected=connected,
                live_label=live_label,
                status=p_status,
                services=svc_results,
            )
        )

    all_connected = bool(profile_results) and all(p.connected for p in profile_results)
    attention = 0
    for prof in profile_results:
        if not prof.connected:
            attention += 1
        for svc in prof.services:
            if svc.status in ("LOGIN_REQUIRED", "DC_LOGIN_PENDING", "WRONG_ACCOUNT", "CHECK_ERROR"):
                attention += 1
    attention += len(errors)

    all_sessions_ok = all_connected and attention == 0

    report = HealthcheckReport(
        checked_at_kst=checked_at,
        registry_path=str(registry_path),
        live_mode=live,
        aside_cli_available=aside_available,
        all_profiles_connected=all_connected,
        all_sessions_ok=all_sessions_ok,
        needs_attention_count=attention,
        profiles=profile_results,
        errors=errors,
    )
    report.banner_markdown = format_expired_banner(report)
    return report


def run_self_test() -> int:
    print("[SELF-TEST] aside_session_healthcheck.py starting...")

    # 1. Registry security guard (rejects password keys)
    with tempfile.TemporaryDirectory() as tmp:
        bad_reg = Path(tmp) / "bad.json"
        bad_reg.write_text(
            json.dumps(
                {
                    "policy": {"no_passwords_stored": True, "never_bypass_auth_or_captcha": True},
                    "profiles": {"p1": {"aside_profile_id": "id1", "password": "nope", "services": []}},
                }
            ),
            encoding="utf-8",
        )
        _, errs = load_registry(bad_reg)
        assert any("SECURITY_POLICY_VIOLATION" in e for e in errs), f"Expected secret rejection, got {errs}"

        good_reg = Path(tmp) / "good.json"
        good_reg.write_text(
            json.dumps(
                {
                    "policy": {
                        "no_passwords_stored": True,
                        "keep_signed_in_required": True,
                        "never_bypass_auth_or_captcha": True,
                    },
                    "profiles": {
                        "bioforge_main": {
                            "aside_profile_id": "04e0e5e8-9a80-404a-812e-a019bc6f6020",
                            "label": "bioforge",
                            "services": [
                                {
                                    "name": "Naver Blog (BioForge)",
                                    "url": "https://blog.naver.com/bioforgedev",
                                    "expected_account": "bioforge_lab@naver.com",
                                    "auto_publish": True,
                                },
                                {
                                    "name": "Adobe Mixamo",
                                    "url": "https://www.mixamo.com/#/",
                                    "expected_account": "Adobe/Google",
                                    "auto_publish": False,
                                },
                            ],
                        },
                        "getcomca_personal": {
                            "aside_profile_id": "9afb11bc-c18e-49b6-b900-26dada2cc451",
                            "label": "cafe",
                            "services": [
                                {
                                    "name": "Naver Cafe GetComCa",
                                    "url": "https://cafe.naver.com/irisflag",
                                    "expected_account": "wjdgur2531 (커먼쨱깃)",
                                    "auto_publish": "pre_approved_pool_only",
                                },
                                {
                                    "name": "DC Inside (겟앰 공방 미니 + 로사 마갤)",
                                    "url": "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
                                    "expected_account": "CEO DC 고닉/반고닉",
                                    "auto_publish": "stage0_daily_1_per_gallery_when_logged_in",
                                },
                            ],
                        },
                    },
                }
            ),
            encoding="utf-8",
        )

        # 2. Profile parser (JSON + TSV)
        parsed_json = parse_aside_profiles_output(
            '{"host":"local","profiles":[{"profileId":"04e0e5e8-9a80-404a-812e-a019bc6f6020","label":"A","connected":true}]}'
        )
        assert parsed_json["04e0e5e8-9a80-404a-812e-a019bc6f6020"]["connected"] is True

        parsed_tsv = parse_aside_profiles_output(
            "PROFILE\tLABEL\tSTATUS\n9afb11bc-c18e-49b6-b900-26dada2cc451\tcafe\tconnected\n"
        )
        assert parsed_tsv["9afb11bc-c18e-49b6-b900-26dada2cc451"]["connected"] is True

        # 3. Classification unit tests (Blog OK, Blog Wrong Account, Cafe Logged Out, Mixamo OK, CAPTCHA, DC Inside)
        st, _, _ = classify_live_service_snapshot(
            "https://blog.naver.com/bioforgedev",
            "bioforge_lab@naver.com",
            "https://blog.naver.com/bioforgedev",
            "BioForge : 네이버 블로그",
            'link "bio 내정보 보기"\nlink "글쓰기"\nlink "관리"\ntext: "BioForge bioforgedev"',
        )
        assert st == "SESSION_OK", f"Expected SESSION_OK, got {st}"

        st, _, _ = classify_live_service_snapshot(
            "https://blog.naver.com/bioforgedev",
            "bioforge_lab@naver.com",
            "https://blog.naver.com/PostView.naver?blogId=wjdgur2531",
            "Personal Blog",
            'link "글쓰기" wjdgur2531',
        )
        assert st == "WRONG_ACCOUNT", f"Expected WRONG_ACCOUNT, got {st}"

        st, _, _ = classify_live_service_snapshot(
            "https://cafe.naver.com/irisflag",
            "wjdgur2531 (커먼쨱깃)",
            "https://cafe.naver.com/irisflag",
            "겟콤카",
            'text: "사용자 링크"\nlink "로그인"\nlink "카페 가입하기"',
        )
        assert st == "LOGIN_REQUIRED", f"Expected LOGIN_REQUIRED, got {st}"

        st, reason, _ = classify_live_service_snapshot(
            "https://www.mixamo.com/#/",
            "Adobe/Google",
            "https://www.mixamo.com/#/",
            "Verify you are human",
            "Cloudflare Turnstile captcha challenge",
        )
        assert st == "LOGIN_REQUIRED" and "AUTH_CHALLENGE" in reason

        # 3B. DC Inside READ-ONLY classification tests (1012_P1 §4-2)
        # Logged-out DC page (even with '글쓰기' button visible for anonymous 유동) -> DC_LOGIN_PENDING
        st, reason, _ = classify_live_service_snapshot(
            "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            "CEO DC 고닉/반고닉",
            "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            "겟앰프드 공방 미니 갤러리",
            'link "로그인"\nbutton "글쓰기"\ntextbox "식별 코드"\n로그인을 해주세요',
        )
        assert st == "DC_LOGIN_PENDING" and "DC_LOGIN_PENDING" in reason, (
            f"Expected DC_LOGIN_PENDING for logged-out DC, got {st} ({reason})"
        )

        # Redirect to sign.dcinside.com -> DC_LOGIN_PENDING
        st, reason, _ = classify_live_service_snapshot(
            "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            "CEO DC 고닉/반고닉",
            "https://sign.dcinside.com/login",
            "디시인사이드 로그인",
            'textbox "식별 코드"\nbutton "로그인"',
        )
        assert st == "DC_LOGIN_PENDING" and "REDIRECTED_TO_LOGIN" in reason

        # Logged-in DC 고닉/반고닉 -> SESSION_OK
        st, reason, _ = classify_live_service_snapshot(
            "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            "CEO DC 고닉/반고닉",
            "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            "겟앰프드 공방 미니 갤러리",
            'link "로그아웃"\nlink "갤로그"\nlink "내 정보"\nbutton "글쓰기"',
        )
        assert st == "SESSION_OK" and "DC_GONIK_SESSION_CONFIRMED" in reason, (
            f"Expected SESSION_OK for logged-in DC, got {st} ({reason})"
        )

        # DC CAPTCHA / Turnstile -> LOGIN_REQUIRED (AUTH_CHALLENGE, zero bypass)
        st, reason, _ = classify_live_service_snapshot(
            "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            "CEO DC 고닉/반고닉",
            "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
            "Cloudflare",
            "Cloudflare Turnstile Verify you are human",
        )
        assert st == "LOGIN_REQUIRED" and "AUTH_CHALLENGE" in reason

        # 4. End-to-end mocked live healthcheck & expired banner generation (including DC_LOGIN_PENDING)
        def _fake_runner(cmd: list[str], **_kwargs: Any) -> subprocess.CompletedProcess[str]:
            if cmd[1:3] == ["host", "profiles"]:
                out = json.dumps(
                    {
                        "host": "local",
                        "profiles": [
                            {
                                "profileId": "04e0e5e8-9a80-404a-812e-a019bc6f6020",
                                "label": "bioforge",
                                "connected": True,
                            },
                            {
                                "profileId": "9afb11bc-c18e-49b6-b900-26dada2cc451",
                                "label": "cafe",
                                "connected": True,
                            },
                        ],
                    }
                )
                return subprocess.CompletedProcess(cmd, 0, out, "")
            js = cmd[-1]
            if "bioforgedev" in js:
                inner = json.dumps(
                    {
                        "reused": True,
                        "finalUrl": "https://blog.naver.com/bioforgedev",
                        "title": "BioForge",
                        "tree": 'link "bio 내정보 보기"\nlink "글쓰기"\nBioForge bioforgedev',
                    }
                )
            elif "mixamo" in js:
                inner = json.dumps(
                    {
                        "reused": False,
                        "finalUrl": "https://www.mixamo.com/#/",
                        "title": "Mixamo",
                        "tree": 'button "Upload Character"\nlink "Animations"',
                    }
                )
            elif "dcinside.com" in js:
                inner = json.dumps(
                    {
                        "reused": False,
                        "finalUrl": "https://gall.dcinside.com/mini/board/lists/?id=getampedfight",
                        "title": "겟앰프드 공방 미니",
                        "tree": 'link "로그인"\nbutton "글쓰기"\n로그인을 해주세요',
                    }
                )
            else:
                inner = json.dumps(
                    {
                        "reused": True,
                        "finalUrl": "https://cafe.naver.com/irisflag",
                        "title": "겟콤카",
                        "tree": 'link "로그인"\nlink "카페 가입하기"',
                    }
                )
            out = json.dumps({"run": {"content": [{"type": "text", "text": inner}]}, "error": None})
            return subprocess.CompletedProcess(cmd, 0, out, "")

        rep = run_healthcheck(good_reg, live=True, aside_bin="aside", runner=_fake_runner)
        assert rep.all_profiles_connected is True
        assert rep.all_sessions_ok is False
        assert rep.needs_attention_count == 2, f"Expected 2 attention items (cafe + DC), got {rep.needs_attention_count}"
        assert "세션 만료 알림 (재로그인 1회 필요)" in rep.banner_markdown
        assert "cafe.naver.com/irisflag" in rep.banner_markdown
        assert "DC_LOGIN_PENDING" in rep.banner_markdown
        assert "getampedfight" in rep.banner_markdown

    # 5. Real external profile registry sanity verification (if present on workstation)
    if DEFAULT_REGISTRY_PATH.exists():
        real_reg, real_errs = load_registry(DEFAULT_REGISTRY_PATH)
        assert not real_errs, f"Real registry security/policy errors: {real_errs}"
        cafe_svcs = real_reg.get("profiles", {}).get("getcomca_personal", {}).get("services", [])
        assert any(
            "gall.dcinside.com/mini/board/lists/?id=getampedfight" in str(s.get("url", ""))
            for s in cafe_svcs
        ), "Expected DC Inside getampedfight entry in getcomca_personal registry services"

    print("[SELF-TEST] ASIDE_SESSION_HEALTHCHECK_SELF_TEST_PASS (all assertions + DC_LOGIN_PENDING checks passed)")
    return 0


def _print_human_report(report: HealthcheckReport) -> None:
    print(f"=== BioForge Aside Session Healthcheck ({report.checked_at_kst}) ===")
    print(f"Registry : {report.registry_path}")
    print(f"Mode     : {'LIVE_READ_ONLY' if report.live_mode else 'PROFILES_ONLY'}")
    print(f"Status   : {'ALL_OK' if report.all_sessions_ok else f'ATTENTION_NEEDED ({report.needs_attention_count})'}")
    print("")
    for prof in report.profiles:
        print(f"[Profile] {prof.profile_key} ({prof.profile_id}) -> {prof.status} ({prof.live_label or prof.expected_label})")
        for svc in prof.services:
            extra = f" | acct={_redact_email(svc.detected_account)}" if svc.detected_account else ""
            tab_tag = " [existing-tab]" if svc.reused_existing_tab else ""
            print(f"  - {svc.service_name} ({svc.url}): {svc.status} ({svc.reason}){extra}{tab_tag}")
            if svc.status == "DC_LOGIN_PENDING":
                print(
                    "    [WARNING] DC_LOGIN_PENDING: DC 미로그인 상태 — 유동 작성 차단 · "
                    "자동 로그인/캡차 우회 0% · CEO 수동 고닉/반고닉 로그인 대기"
                )
    if report.errors:
        print("\n[Errors]")
        for err in report.errors:
            print(f"  - {err}")
    print("\n--- TOP-OF-REPORT MARKDOWN BANNER ---")
    print(report.banner_markdown)


def main(argv: list[str] | None = None) -> int:
    _configure_stdio()
    parser = argparse.ArgumentParser(
        description="BioForge Aside multi-profile READ-ONLY session healthcheck."
    )
    parser.add_argument(
        "--registry",
        type=Path,
        default=DEFAULT_REGISTRY_PATH,
        help="Path to Git-external Aside profile registry JSON.",
    )
    parser.add_argument(
        "--live",
        action="store_true",
        help="Perform READ-ONLY live login checks on each configured service.",
    )
    parser.add_argument(
        "--profile-key",
        action="append",
        dest="profile_keys",
        help="Restrict check to one or more registry profile keys (e.g. bioforge_main).",
    )
    parser.add_argument(
        "--services",
        default="",
        help="Comma-separated substring filter for service names/URLs (e.g. blog,cafe).",
    )
    parser.add_argument(
        "--timeout",
        type=int,
        default=45,
        help="Per-service Aside REPL timeout in seconds (default: 45).",
    )
    parser.add_argument("--json", action="store_true", help="Output JSON report.")
    parser.add_argument(
        "--banner-only",
        action="store_true",
        help="Print only the Markdown alert banner.",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run offline self-tests and exit.",
    )
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    profile_filter = set(args.profile_keys) if args.profile_keys else None
    service_filter = [s.strip() for s in args.services.split(",") if s.strip()] or None

    report = run_healthcheck(
        registry_path=args.registry,
        live=args.live,
        profile_filter=profile_filter,
        service_filter=service_filter,
        timeout_sec=args.timeout,
    )

    if args.json:
        print(json.dumps(asdict(report), ensure_ascii=False, indent=2))
    elif args.banner_only:
        print(report.banner_markdown)
    else:
        _print_human_report(report)

    if report.errors and not report.aside_cli_available:
        return 1
    if not report.all_sessions_ok:
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
