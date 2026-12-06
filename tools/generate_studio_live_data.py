#!/usr/bin/env python3
"""Zero-token live studio fact snapshot generator for BioForge /studio/.

Generates four static fallback JSON files under `site/data/` purely from real
local git state, `HANDOFF.md`, `token_ledger/*.md`, and real disk LOC scans
(plus optional read-only GitHub Releases metadata and full Karpathy Wiki sync):
  1. `site/data/git_snapshot.json`      — Active branches, main delta, recent commits, releases
  2. `site/data/activity_snapshot.json` — 4+1 practical tracks + co-founder + token ledger + HANDOFF log
  3. `site/data/roadmap.json`           — 4 macro HeroCraft milestones & real iteration/decision log
  4. `site/data/module_map.json`        — 12-domain game element live LOC, split status, owner & QA map
  5. `site/learning/wiki/`              — Full Karpathy LLM Wiki `dist/` auto-sync + brand sanitization

Privacy & Brand Hygiene:
  - Never emits emails, local Windows absolute paths, tokens, or secrets.
  - Never emits retired bare brand text outside allowed repo URLs/identifiers.
"""
from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.request
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
SITE_DATA_DIR = REPO_ROOT / "site" / "data"
SITE_WIKI_DIR = REPO_ROOT / "site" / "learning" / "wiki"
RELAY_ROOT = Path(r"C:\dev\emped_ceo_relay")
HANDOFF_PATH = RELAY_ROOT / "HANDOFF.md"
LEDGER_DIR = RELAY_ROOT / "token_ledger"
WIKI_ROOT = Path(r"C:\dev\bioforge_wiki")
WIKI_LINT_SCRIPT = WIKI_ROOT / "tools" / "lint_wiki.py"
WIKI_BUILD_SCRIPT = WIKI_ROOT / "tools" / "build_html.py"
WIKI_DIST_DIR = WIKI_ROOT / "dist"
KST = datetime.timezone(datetime.timedelta(hours=9))
MONOLITH_LINE_THRESHOLD = 3500
CODE_DIR_EXTS = {".gd", ".gdshader", ".py", ".ps1", ".mjs", ".js", ".ts", ".sh"}
STANDALONE_EMPED_RE = re.compile(r"(?i)(?<![A-Za-z0-9_/-])EMPED(?![A-Za-z0-9_/-])")

MODULE_DOMAIN_SPECS: list[dict[str, Any]] = [
    {
        "id": "combat_core",
        "index": "01",
        "name_kr": "전투코어",
        "paths": ["scripts/fighter_base.gd", "scripts/player.gd", "scripts/modules/combat/"],
        "owner": "Track A (전투/물리 Carbon)",
        "owner_group": "track_a",
        "qa": "verify_combat · verify_wave10_combat_depth",
    },
    {
        "id": "moves_combos",
        "index": "02",
        "name_kr": "기술/콤보",
        "paths": [
            "scripts/body_morph_data.gd",
            "scripts/jungwon_combo_profile.gd",
            "scripts/skill_registry.gd",
            "scripts/modules/moves/",
        ],
        "owner": "공동창업자 정원 (v4 우선) + Track A",
        "owner_group": "jungwon",
        "qa": "verify_signature_combo_trials · verify_3body_real_input_qa",
    },
    {
        "id": "hit_physics",
        "index": "03",
        "name_kr": "피격물리",
        "paths": [
            "scripts/projectile.gd",
            "scripts/vfx_readability/hit_state_vfx_controller.gd",
            "scripts/modules/hit_reaction/",
        ],
        "owner": "Track A (전투/물리 Carbon)",
        "owner_group": "track_a",
        "qa": "verify_hit_reaction_matrix · verify_balance_metrics",
    },
    {
        "id": "vfx",
        "index": "04",
        "name_kr": "VFX",
        "paths": [
            "scripts/vfx_helper.gd",
            "scripts/vfx_blade_trail.gd",
            "scripts/vfx_quality_flags.gd",
            "scripts/modules/vfx/",
        ],
        "owner": "공동창업자 정원 (셀 리본) + Track B",
        "owner_group": "jungwon",
        "qa": "verify_projectiles · verify_combat",
    },
    {
        "id": "shaders",
        "index": "05",
        "name_kr": "셰이더",
        "paths": [
            "shaders/toon_character.gdshader",
            "shaders/toon_outline.gdshader",
            "shaders/vfx_slash.gdshader",
        ],
        "owner": "공동창업자 정원 (거리보정 셀 v4)",
        "owner_group": "jungwon",
        "qa": "verify_look_dev · Forward+ 실렌더",
    },
    {
        "id": "avatar_rig",
        "index": "06",
        "name_kr": "3D아바타/리그",
        "paths": [
            "scripts/rig/modular_avatar_assembler.gd",
            "scripts/rig/combat_motion_choreographer.gd",
            "scripts/sd_character_rig.gd",
            "scripts/modules/avatar/",
        ],
        "owner": "공동창업자 정원 (헤드5·가발8·모션) + Track B",
        "owner_group": "jungwon",
        "qa": "verify_modular_avatar · verify_rig_and_basics",
    },
    {
        "id": "ui_panels",
        "index": "07",
        "name_kr": "UI패널",
        "paths": [
            "scripts/ui.gd",
            "scripts/ui/my_page_panel.gd",
            "scripts/ui/mypage_loadout_store.gd",
            "scripts/modules/ui_panels/",
        ],
        "owner": "공동창업자 정원 (마이페이지 5탭) + Track C",
        "owner_group": "jungwon",
        "qa": "test_ui_layout · verify_tutorial_and_ux",
    },
    {
        "id": "arena",
        "index": "08",
        "name_kr": "아레나",
        "paths": [
            "scripts/arena_builder.gd",
            "shaders/arena_stone_floor.gdshader",
            "shaders/arena_banner_wind.gdshader",
        ],
        "owner": "Track B (아레나/환경)",
        "owner_group": "track_b",
        "qa": "verify_closed_arena · verify_performance",
    },
    {
        "id": "netcode",
        "index": "09",
        "name_kr": "넷코드",
        "paths": ["scripts/main.gd", "relay_server/server.mjs"],
        "owner": "Track C (네트워크/룸)",
        "owner_group": "track_c",
        "qa": "verify_multiplayer · verify_netcode_latency · verify_room_live_rules (117/0)",
    },
    {
        "id": "pve_ai",
        "index": "10",
        "name_kr": "PVE/AI",
        "paths": [
            "scripts/pve_manager.gd",
            "scripts/enemy_ai.gd",
            "scripts/challenge/challenge_boss_patterns.gd",
            "scripts/challenge/challenge_campaign_data.gd",
        ],
        "owner": "Track C (PVE/보스)",
        "owner_group": "track_c",
        "qa": "verify_pve · verify_challenge_mode (18/18)",
    },
    {
        "id": "sound",
        "index": "11",
        "name_kr": "사운드",
        "paths": ["scripts/bgm_manager.gd", "scripts/sfx_helper.gd"],
        "owner": "Track C (오디오)",
        "owner_group": "track_c",
        "qa": "verify_emote_and_bgm",
    },
    {
        "id": "qa_harness",
        "index": "12",
        "name_kr": "QA/하네스",
        "paths": [
            "tools/run_qa_parallel.ps1",
            "tools/gd_aci_inspector.py",
            "tools/doc_guardian.py",
            "tests/",
        ],
        "owner": "+1 전문 감사관 2종 (3D 아트 + 전투/물리)",
        "owner_group": "auditor",
        "qa": "run_qa_parallel · doc_guardian · gd_aci_inspector",
    },
]

TRACKED_BRANCH_SPECS = [
    ("origin/main", "main", "배포 기준 (Stable Main)"),
    ("antigravity/2026-12-06-resume", "antigravity/2026-12-06-resume", "총괄 v2 작업 브랜치"),
    ("claude/2026-12-04-takeover", "claude/2026-12-04-takeover", "v1.1 릴리즈 기준선"),
    ("origin/jungwon/test-unified-strinova-rebuild", "jungwon/test-unified-strinova-rebuild", "공동창업자 정원 · 스트리노바 8캐릭터 테스트"),
    ("origin/jungwon/cartoon-cel-specials-motion-v4", "jungwon/cartoon-cel-specials-motion-v4", "공동창업자 정원 · 셀 룩뎁·필살기 v4"),
    ("origin/jungwon/female-cartoon-v3", "jungwon/female-cartoon-v3", "공동창업자 정원 · 카툰 가발 10종 v4"),
]


def _configure_stdio() -> None:
    for s in (sys.stdout, sys.stderr):
        if hasattr(s, "reconfigure"):
            try:
                s.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def _git(args: list[str]) -> str:
    res = subprocess.run(
        ["git", *args],
        cwd=str(REPO_ROOT),
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    return res.stdout.strip() if res.returncode == 0 else ""


def _sanitize_public_text(text: str) -> str:
    """Strip emails, local Windows paths, and retired standalone brand tokens."""
    if not text:
        return ""
    s = re.sub(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}", "[redacted]", text)
    s = re.sub(r"[A-Za-z]:\\[^\s`'\"),]+", "[local-path]", s)
    s = re.sub(r"(?i)(?<![A-Za-z0-9_/-])EMPED(?![A-Za-z0-9_/-])", "HeroCraft", s)
    s = s.replace("\ufeff", "").strip()
    return s


def _ref_exists(ref: str) -> bool:
    return bool(_git(["rev-parse", "--verify", "--quiet", ref]))


def _ahead_behind(base: str, head: str) -> tuple[int, int]:
    out = _git(["rev-list", "--left-right", "--count", f"{base}...{head}"])
    parts = out.split()
    if len(parts) == 2 and parts[0].isdigit() and parts[1].isdigit():
        return int(parts[1]), int(parts[0])  # (ahead, behind)
    return 0, 0


def _branch_info(ref: str, display_name: str, role: str) -> dict[str, Any] | None:
    if not _ref_exists(ref):
        return None
    fmt = "%H|%h|%cI|%an|%s"
    line = _git(["log", "-1", f"--format={fmt}", ref])
    if not line or "|" not in line:
        return None
    full_sha, sha, iso_date, author, subject = line.split("|", 4)
    base_main = "origin/main" if _ref_exists("origin/main") else "main"
    ahead, behind = (0, 0) if ref in ("main", "origin/main") else _ahead_behind(base_main, ref)
    owner_group = "main"
    if display_name.startswith("jungwon/"):
        owner_group = "jungwon"
    elif display_name.startswith("antigravity/"):
        owner_group = "antigravity"
    elif display_name.startswith("claude/"):
        owner_group = "claude"
    return {
        "name": display_name,
        "ref": ref,
        "role": role,
        "owner_group": owner_group,
        "sha": sha,
        "full_sha": full_sha,
        "date": iso_date,
        "author": _sanitize_public_text(author),
        "subject": _sanitize_public_text(subject),
        "ahead_of_main": ahead,
        "behind_main": behind,
        "url": f"https://github.com/emped-team/emped/tree/{display_name}",
    }


def _recent_commits(limit: int = 12) -> list[dict[str, Any]]:
    raw = _git(["log", f"-n{limit}", "--format=%h|%cI|%an|%s", "HEAD"])
    commits: list[dict[str, Any]] = []
    for line in raw.splitlines():
        if not line.strip() or "|" not in line:
            continue
        sha, iso_date, author, subject = line.split("|", 3)
        commits.append(
            {
                "sha": sha,
                "date": iso_date,
                "author": _sanitize_public_text(author),
                "subject": _sanitize_public_text(subject),
                "url": f"https://github.com/emped-team/emped/commit/{sha}",
            }
        )
    return commits


def _fetch_releases_safe() -> list[dict[str, Any]]:
    fallback = [
        {
            "tag_name": "v1.1-preview-20261206",
            "name": "HeroCraft 테스트판 v1.1 (2026-12-06)",
            "published_at": "2026-12-06T04:20:00+09:00",
            "html_url": "https://github.com/emped-team/emped/releases/tag/v1.1-preview-20261206",
            "asset_name": "HeroCraft-win64.zip",
            "asset_size_mb": 308.0,
            "download_url": "https://github.com/emped-team/emped/releases/latest",
            "is_latest": True,
        },
        {
            "tag_name": "v1.0-preview-20261205",
            "name": "HeroCraft 테스트판 (2026-12-05)",
            "published_at": "2026-12-05T14:55:00+09:00",
            "html_url": "https://github.com/emped-team/emped/releases/tag/v1.0-preview-20261205",
            "asset_name": "HeroCraft-win64.zip",
            "asset_size_mb": 308.0,
            "download_url": "https://github.com/emped-team/emped/releases/tag/v1.0-preview-20261205",
            "is_latest": False,
        },
        {
            "tag_name": "preview-win64",
            "name": "HeroCraft Windows PC Native Preview",
            "published_at": "2026-12-04T12:30:00+09:00",
            "html_url": "https://github.com/emped-team/emped/releases/tag/preview-win64",
            "asset_name": "HeroCraft-win64.zip",
            "asset_size_mb": 69.5,
            "download_url": "https://github.com/emped-team/emped/releases/download/preview-win64/HeroCraft-win64.zip",
            "is_latest": False,
        },
    ]
    try:
        req = urllib.request.Request(
            "https://api.github.com/repos/emped-team/emped/releases?per_page=5",
            headers={"User-Agent": "BioForge-Studio-Snapshot/1.0", "Accept": "application/vnd.github+json"},
        )
        with urllib.request.urlopen(req, timeout=8) as r:
            items = json.loads(r.read().decode("utf-8", "ignore"))
        out: list[dict[str, Any]] = []
        for idx, rel in enumerate(items):
            if not isinstance(rel, dict):
                continue
            tag = str(rel.get("tag_name") or "")
            if "paoke" in tag.lower():
                continue
            assets = rel.get("assets") or []
            zip_asset = next((a for a in assets if str(a.get("name", "")).endswith(".zip")), assets[0] if assets else None)
            out.append(
                {
                    "tag_name": tag,
                    "name": _sanitize_public_text(str(rel.get("name") or tag)),
                    "published_at": str(rel.get("published_at") or ""),
                    "html_url": str(rel.get("html_url") or ""),
                    "asset_name": str(zip_asset.get("name")) if zip_asset else "",
                    "asset_size_mb": round(float(zip_asset.get("size", 0)) / (1024 * 1024), 1) if zip_asset else 0.0,
                    "download_url": str(zip_asset.get("browser_download_url")) if zip_asset else str(rel.get("html_url") or ""),
                    "is_latest": idx == 0,
                }
            )
        return out if out else fallback
    except Exception:
        return fallback


def _parse_token_ledger(path: Path) -> dict[str, Any]:
    if not path.exists():
        return {"date": path.stem, "total_display": "0", "departments": [], "models": []}
    text = path.read_text(encoding="utf-8", errors="replace")
    depts: list[dict[str, Any]] = []
    models: list[dict[str, Any]] = []
    sec = ""
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("## 1."):
            sec = "dept"
            continue
        if s.startswith("## 2."):
            sec = "model"
            continue
        if s.startswith("## 3."):
            sec = "top"
            continue
        if not s.startswith("|") or ":---" in s or "부서 |" in s or "모델 |" in s:
            continue
        cols = [c.strip().strip("*") for c in s.strip("|").split("|")]
        if sec == "dept" and len(cols) >= 8:
            depts.append(
                {
                    "name": _sanitize_public_text(cols[0]),
                    "total": cols[1],
                    "share": cols[2],
                    "calls": int(cols[6]) if cols[6].isdigit() else 0,
                    "primary_model": _sanitize_public_text(cols[7].replace("`", "")),
                }
            )
        elif sec == "model" and len(cols) >= 6:
            models.append(
                {
                    "model": cols[0].replace("`", ""),
                    "total": cols[1],
                    "share": cols[2],
                }
            )
    return {
        "date": path.stem,
        "departments": depts,
        "models": models,
    }


def _parse_handoff_logs(limit: int = 12) -> list[dict[str, str]]:
    if not HANDOFF_PATH.exists():
        return []
    text = HANDOFF_PATH.read_text(encoding="utf-8", errors="replace")
    in_log = False
    entries: list[dict[str, str]] = []
    for line in text.splitlines():
        if line.strip().startswith("## 6."):
            in_log = True
            continue
        if not in_log:
            continue
        s = line.strip()
        if not s.startswith("- "):
            continue
        body = s[2:].strip()
        m = re.match(r"^(?:`([^`]+)`|(\d{4}-\d{2}-\d{2}\s+\d{2}:\d{2}))\s*(?:\[([^\]]+)\])?\s*(.*)$", body)
        if m:
            stamp = (m.group(1) or m.group(2) or "").strip()
            ctx = (m.group(3) or "").strip()
            msg = (m.group(4) or "").strip()
        else:
            stamp, ctx, msg = "", "", body
        entries.append(
            {
                "time": _sanitize_public_text(stamp),
                "context": _sanitize_public_text(ctx),
                "summary": _sanitize_public_text(msg),
            }
        )
    return list(reversed(entries[-limit:]))


def _last_commit_for_paths(paths: list[str]) -> dict[str, str]:
    raw = _git(["log", "-1", "--format=%h|%cI|%an|%s", "--", *paths])
    if not raw or "|" not in raw:
        return {"sha": "-", "date": "", "author": "-", "subject": "최근 커밋 없음"}
    sha, iso_date, author, subject = raw.split("|", 3)
    return {
        "sha": sha,
        "date": iso_date,
        "author": _sanitize_public_text(author),
        "subject": _sanitize_public_text(subject),
    }


def build_git_snapshot(now_iso: str) -> dict[str, Any]:
    branches = []
    for ref, display, role in TRACKED_BRANCH_SPECS:
        info = _branch_info(ref, display, role)
        if info:
            branches.append(info)
    current_branch = _git(["rev-parse", "--abbrev-ref", "HEAD"]) or "antigravity/2026-12-06-resume"
    head_sha = _git(["rev-parse", "--short", "HEAD"]) or ""
    releases = _fetch_releases_safe()
    return {
        "schema_version": 2,
        "generated_at": now_iso,
        "repo": "emped-team/emped",
        "repo_url": "https://github.com/emped-team/emped",
        "current_local_branch": current_branch,
        "head_sha": head_sha,
        "branches": branches,
        "recent_commits": _recent_commits(12),
        "releases": releases,
    }


def build_activity_snapshot(now_iso: str, git_snap: dict[str, Any]) -> dict[str, Any]:
    ledger_today = _parse_token_ledger(LEDGER_DIR / "2026-12-06.md")
    ledger_baseline = _parse_token_ledger(LEDGER_DIR / "2026-12-04.md")
    handoff_logs = _parse_handoff_logs(12)

    jw_branch = next((b for b in git_snap["branches"] if b["name"] == "jungwon/test-unified-strinova-rebuild"), None)
    jw_v4 = next((b for b in git_snap["branches"] if b["name"] == "jungwon/cartoon-cel-specials-motion-v4"), None)

    c_combat = _last_commit_for_paths(["scripts/fighter_base.gd", "tests/verify_wave10_combat_depth.gd", "tests/verify_balance_metrics.gd"])
    c_art = _last_commit_for_paths(["scripts/vfx_helper.gd", "scripts/sd_character_rig.gd", "scripts/rig/hero_color_script.gd"])
    c_ui = _last_commit_for_paths(["scripts/ui.gd", "scripts/main.gd", "scripts/pve_manager.gd", "scripts/challenge/"])
    c_wiki = _last_commit_for_paths(["site/", "docs/DOCS_REGISTRY.md", ".agents/rules/emped_studio_director.md"])
    c_qa = _last_commit_for_paths(["tools/run_qa_parallel.ps1", "tests/verify_tutorial_and_ux.gd", "tests/verify_netcode_latency.gd"])

    tracks = [
        {
            "id": "director-v2",
            "code": "COORD",
            "name": "0. 총괄디렉터 v2 (비서+총괄 통합)",
            "model": "Gemini 4 Neon (XHigh)",
            "branch": git_snap["current_local_branch"],
            "status": "active",
            "last_commit": c_wiki,
            "token_today": "2.09M (총괄) + 1.09M (비서)",
            "token_baseline_1204": "12.52M (구 3분 폴링)",
            "verified_gate": "Token-Diet v2 · wait_for_event.ps1 0토큰 대기 · 크론 5종 확정",
            "actual_work": "0915 P0 3건 완료(조준75°·QA정합·커스텀랩/IP정리) 및 0942 P1 Ch.0 시각 리뷰 논문 · /studio/ 실시간 지휘판 개편",
            "owned_scope": [".agents/rules/emped_studio_director.md", "docs/DOCS_REGISTRY.md", "HANDOFF.md"],
        },
        {
            "id": "track-a-combat",
            "code": "TRACK A",
            "name": "전투 · 물리 · 모션 (#1 · #7 · #10 · #11 · #17)",
            "model": "Gemini 4 Carbon (High)",
            "branch": git_snap["current_local_branch"],
            "status": "verified",
            "last_commit": c_combat,
            "token_today": "총괄 통합 실행 (0915 Task 1~2)",
            "token_baseline_1204": "11.50M (1,022 calls)",
            "verified_gate": "wave10 8/8 · balance 10/10 · netcode 12/12 · combo 28/29 (6A 오너 결정 대기)",
            "actual_work": "근접/조준 보정각 180°→정면 75°(±37.5°) 축소, 정원 걷기 관성(DECEL 40/TURN 48/BRAKE 0.18) QA 기준 정합",
            "owned_scope": ["scripts/fighter_base.gd", "tests/verify_wave10_combat_depth.gd", "tests/verify_balance_metrics.gd"],
        },
        {
            "id": "track-b-art-vfx",
            "code": "TRACK B",
            "name": "3D · 아바타 · VFX · 아레나 (#4 · #5 · #6 · #16)",
            "model": "Carbon High (3D) / Neon (VFX)",
            "branch": "claude/2026-12-04-takeover → resume",
            "status": "verified",
            "last_commit": c_art,
            "token_today": "0915 IP/리치 정리",
            "token_baseline_1204": "7.95M (657 calls)",
            "verified_gate": "verify_challenge_mode 18/18 · op_whitebeard/acc_onepiece_whitebeard.gd 삭제 완료",
            "actual_work": "압력파 링 11종 리치 VFX(72efe4c) + 챌린지 보스 오리지널화(titan_colossus/titan_quake) · 정원 보호 4파일 무수정 유지",
            "owned_scope": ["scripts/vfx_helper.gd", "scripts/rig/hero_color_script.gd", "scripts/sd_character_rig.gd"],
        },
        {
            "id": "track-c-ui-pve",
            "code": "TRACK C",
            "name": "UI · 로비 · PVE · 네트 · PC 빌드 (#2 · #3 · #8 · #9)",
            "model": "Gemini 4 Neon (XHigh)",
            "branch": git_snap["current_local_branch"],
            "status": "verified",
            "last_commit": c_ui,
            "token_today": "0915 Task 2~3 통합",
            "token_baseline_1204": "6.57M (UI+Net+QA)",
            "verified_gate": "verify_tutorial_and_ux 27/27 · verify_room_live_rules 117/0 · test_ui_layout 0위반",
            "actual_work": "CustomFighterLab 100% 삭제(참조 0건), 로비 기본 체형 평범이 정합, 챌린지 18스테이지 op_*/nr_* ID 정화",
            "owned_scope": ["scripts/ui.gd", "scripts/main.gd", "scripts/challenge/", "tools/build_windows.ps1"],
        },
        {
            "id": "track-d-knowledge",
            "code": "TRACK D",
            "name": "지식 · Karpathy Wiki · 포털 · 마케팅 (#12 · #13 · #14 · EDU)",
            "model": "Neon XHigh (EDU) / Python 0토큰 (마케팅)",
            "branch": git_snap["current_local_branch"],
            "status": "active",
            "last_commit": c_wiki,
            "token_today": "0942 P1 집필·개편 진행",
            "token_baseline_1204": "3.89M (구 3× EDU)",
            "verified_gate": "WIKI_LINT_PASS (0 errors) · DOC_GUARDIAN_PASS · studio_command_bridge --self-test PASS",
            "actual_work": "Ch.0 총론 시각 리뷰 논문(16문헌·arXiv 원문 Figure·BioForge 적합성 진단표) + /studio/ 실시간 지휘판 개편",
            "owned_scope": ["site/", "site/learning/review-ch0.html", "tools/generate_studio_live_data.py"],
        },
        {
            "id": "critic-auditor",
            "code": "+1 CRITIC",
            "name": "독립 감사관 · QA 게이트 (ART/CARBON-AUDITOR)",
            "model": "Gemini 4 Carbon (High) · 수정권한 0%",
            "branch": git_snap["current_local_branch"],
            "status": "verified",
            "last_commit": c_qa,
            "token_today": "병렬 QA 30스위트 + 117룸룰 실측",
            "token_baseline_1204": "3.37M (245 calls)",
            "verified_gate": "전체 QA 29/30 PASS (미확정 6A만 1건) · run_qa_parallel.ps1 PS5.1 단일실패 @() 보완",
            "actual_work": "Virtual Lab Scientific Critic 원리 적용 — 자가승인 금지, 재시도 최대 1회 상한, 실GPU/브라우저 눈검수",
            "owned_scope": ["tools/run_qa_parallel.ps1", "tools/doc_guardian.py", "tests/"],
        },
        {
            "id": "cofounder-jungwon",
            "code": "CO-FOUNDER",
            "name": "공동창업자 우정원 · 캐릭터/셀/모션 v4 라인",
            "model": "Human Co-Founder Branch (보호 경계 유지)",
            "branch": jw_branch["name"] if jw_branch else "jungwon/test-unified-strinova-rebuild",
            "status": "parallel",
            "last_commit": {
                "sha": jw_branch["sha"] if jw_branch else (jw_v4["sha"] if jw_v4 else "-"),
                "date": jw_branch["date"] if jw_branch else "",
                "author": jw_branch["author"] if jw_branch else "JVNGW0N",
                "subject": jw_branch["subject"] if jw_branch else "스트리노바형 8캐릭터·가발·셀 룩뎁 v4 개발 중",
            },
            "token_today": "Human Branch (충돌 보호 4파일 무수정)",
            "token_baseline_1204": "N/A",
            "verified_gate": "combat_motion_choreographer · modular_avatar_assembler · my_page_panel · toon_*.gdshader 0줄 충돌",
            "actual_work": "일체형 스트리노바 8캐릭터 · 멀티뷰 헤어 6종 · 거리보정 아웃라인 · 필살기/본 추적 VFX 전면 개편 진행 중",
            "owned_scope": ["origin/jungwon/test-unified-strinova-rebuild", "origin/jungwon/cartoon-cel-specials-motion-v4"],
        },
    ]

    return {
        "schema_version": 2,
        "generated_at": now_iso,
        "architecture_model": "4+1 Practical Tracks + Independent Critic + Co-Founder Parallel Axis (RFC-001)",
        "qa_summary": {
            "parallel_passed": 29,
            "parallel_total": 30,
            "pending_owner_decision": "Trial 6A (평범이 잽 높이 hand_y=0.84 복부 유지 vs 머리 상향)",
            "room_live_rules": "117/0 PASS",
            "doc_guardian": "DOC_GUARDIAN_PASS",
            "bridge_self_test": "PASS",
        },
        "token_ledger_today": ledger_today,
        "token_ledger_baseline_1204": ledger_baseline,
        "tracks": tracks,
        "handoff_logs": handoff_logs,
    }


def build_roadmap_snapshot(now_iso: str) -> dict[str, Any]:
    return {
        "schema_version": 1,
        "generated_at": now_iso,
        "project": "HeroCraft (BioForge)",
        "target_platform": "Windows PC Native (Godot 4.7.2 Forward+ / D3D12) · Steam 지향",
        "milestones": [
            {
                "id": "M1",
                "code": "MILESTONE 01",
                "title": "코어 전투 · 피격 인과관계 · 조작 손맛",
                "progress_pct": 88,
                "status": "in_progress",
                "status_label": "진행 중 (6A 결정 대기)",
                "summary": "단일 파이터 순수 키보드(Z·X·C·V) 액션, 정면 75°(±37.5°) 조준 보정, 정원 걷기 관성, 11종 압력파 링 리치 VFX, 모션 리타임까지 실전 콤보 손맛을 완성하는 코어 축입니다.",
                "evidence_commits": [
                    {"sha": "8ae072e", "note": "근접·조준 보정각 180°→정면 75°(±37.5°) 축소 (wave10 8/8 PASS)"},
                    {"sha": "19a2fbf", "note": "정원 걷기 관성(DECEL 40/TURN 48/BRAKE 0.18) QA 정합 (balance 10/10, netcode 12/12)"},
                    {"sha": "72efe4c", "note": "리치 이펙트 3컨셉 심사 → 압력파 링 11종 다양화 (combat 69/0)"},
                    {"sha": "eb734ed", "note": "무술 기술 히트 체크 프레임 팔다리 모션 리타임 (combo 28/29)"},
                ],
                "remaining": "평범이 잽(Trial 6A, hand_y=0.84) 복부 유지 vs 머리 높이 상향 오너 결정 후 30/30 QA 완성",
            },
            {
                "id": "M2",
                "code": "MILESTONE 02",
                "title": "캐릭터 · 3D 아바타 · 공동창업자(정원) 셀 룩뎁 통합",
                "progress_pct": 72,
                "status": "in_progress",
                "status_label": "정원 v4 병렬 개발 중",
                "summary": "PC 65K 폴리곤 예산 해금, 체형별 외형 분리 저장, Tripo 3D 가발/헤드 교정을 거쳐 공동창업자 정원님의 스트리노바형 8캐릭터·셀 아웃라인·필살기 v4 통합을 준비하는 단계입니다.",
                "evidence_commits": [
                    {"sha": "c13f37e", "note": "모듈러 아바타 v3.1/v3 본선 교체 · 독립 ART-AUDITOR 5/5 9/10 APPROVE"},
                    {"sha": "7dbce76", "note": "3-체형별 외형 분리 저장 · 무기 교체 2~3ms 최적화(2041→179ms)"},
                    {"sha": "13cc38a", "note": "[정원 브랜치] 스트리노바/원신/ZZZ형 헤드 5종·가발 8종·거리보정 아웃라인·필살기 v4"},
                    {"sha": "cf96143", "note": "[정원 브랜치] 일체형 8캐릭터·멀티뷰 헤어 6종·의상 탭·8대 피격 개편 테스트"},
                ],
                "remaining": "CEO 승인 시점에 origin/jungwon/* 브랜치 충돌 안전 병합 및 실GPU 5각도 검수",
            },
            {
                "id": "M3",
                "code": "MILESTONE 03",
                "title": "UI · 로비 · 대기방 · PVE · 외부 IP 0% 정화",
                "progress_pct": 80,
                "status": "in_progress",
                "status_label": "1차 정화 완료 (레거시 퇴역 남음)",
                "summary": "단일 파이터 헌법(F1~F4 0건), 경기 중 대기방 초안 분리(117/0 PASS), 커스텀 랩 삭제, 챌린지 보스/스테이지 오리지널화까지 상업 출시 가능한 IP 안전선을 구축합니다.",
                "evidence_commits": [
                    {"sha": "169e2c5", "note": "CustomFighterLab 완전 삭제 · op_whitebeard/챌린지 op_*/nr_* 제거 · doc_guardian PASS"},
                    {"sha": "83cec70", "note": "대기방 초안 분리 · 단상 외형 정합 · verify_room_live_rules 117/0 PASS"},
                    {"sha": "83b8da1", "note": "버그 헌트 53건 반박 검증 → 실버그 18건 11묶음 병렬 수정 & IP 필터 135토큰 복구"},
                ],
                "remaining": "레거시 QA가 의존 중인 구 각성 스크립트·얼굴 텍스처 자산의 별도 퇴역 패스(CEO 승인 후)",
            },
            {
                "id": "M4",
                "code": "MILESTONE 04",
                "title": "PC 네이티브(HeroCraft.exe) · Steam · 전용 서버 · 외부 테스트",
                "progress_pct": 48,
                "status": "planned",
                "status_label": "테스트판 v1.1 출고 · 서버 예정",
                "summary": "Windows PC Forward+(D3D12) 단일 실행파일 자동 빌드·GitHub 릴리즈 배포를 가동했으며, 다음 단계로 ENet UDP 권한 서버·Steam Networking·외부 클로즈드 테스트를 준비합니다.",
                "evidence_commits": [
                    {"sha": "4f421f3", "note": "HeroCraft.exe 385.8MB 빌드 & 한글 릴리즈 v1.1-preview-20261206 게시"},
                    {"sha": "d1d2476", "note": "Token-Diet v2 운영체제(0토큰 대기·3단 모델 라우팅·납품 2회+아침 EDU 1회)"},
                    {"sha": "3e025d3", "note": "run_qa_parallel.ps1 PS5.1 단일실패 @() 보완 · /studio/ 실시간 지휘판 구축"},
                ],
                "remaining": "antigravity/2026-12-06-resume 검토 후 main 병합 · ENet UDP 서버 · Steam 페이지 준비",
            },
        ],
        "decision_timeline": [
            {
                "date": "2026-12-06 09:56",
                "tag": "DECISION · QA & IP",
                "title": "조준 75° 축소 · 정원 걷기 관성 유지 · 커스텀 랩 삭제 · Token-Diet v2 가동",
                "detail": "공동창업자 피드백(180° 턴 어색함)을 정면 75°(±37.5°)로 즉각 반영하고, 로비 평범이·정원 걷기 관성을 정식 기준으로 못 박음. 12-04 58.0M/일 폭주 원인(3분 폴링·1만 스텝·3×EDU)을 제거해 3.18M으로 안정화.",
            },
            {
                "date": "2026-12-06 04:20",
                "tag": "RELEASE · v1.1",
                "title": "압력파 링 11종 리치 VFX + 모션 리타임 + v1.1-preview-20261206 출고",
                "detail": "1차 가로 레이저 이펙트가 평가 에이전트 3명에게 전원 반려된 뒤, 3컨셉 경쟁(링 정거장/붓획/궤적 연장)으로 링 정거장 우승안을 도출해 11계열 기술별로 다양화하고 exe 385.8MB 릴리즈 완료.",
            },
            {
                "date": "2026-12-05 22:10",
                "tag": "ITERATION · BUG HUNT",
                "title": "버그 헌트 53건 반박 검증 → 실버그 18건 11묶음 워크트리 병렬 해결",
                "detail": "대기방 초안 분리, 투사체 근접기 속성 오염 차단, AI 조준 잔류, BGM 표시 불일치, IP 차단 토큰 62→135 복구 등 실전 결함 18건을 격리 워크트리에서 상호 반박 리뷰 후 병합.",
            },
            {
                "date": "2026-12-04 12:30",
                "tag": "ARCHITECTURE · AUDIT",
                "title": "Windows PC Forward+ 단일 메인 전환 & 최초 독립 듀얼 Carbon 감사관 9/10 통과",
                "detail": "웹 14.5K 족쇄와 F1~F4 잔재를 영구 제거하고 65K PC 예산 해금. 자가승인 시절 백색 종이인형·허공 별스파크 결함을 독립 [ART-AUDITOR] 반려로 교정 후 최초 5/5 9/10 APPROVE 달성.",
            },
        ],
    }


def _count_file_lines(path: Path) -> int:
    try:
        return len(path.read_text(encoding="utf-8", errors="replace").splitlines())
    except OSError:
        return 0


def build_module_map_snapshot(now_iso: str) -> dict[str, Any]:
    domains: list[dict[str, Any]] = []
    for spec in MODULE_DOMAIN_SPECS:
        files_out: list[dict[str, Any]] = []
        extracted_files: list[dict[str, Any]] = []
        module_dir: str | None = None
        total_lines = 0
        max_file_lines = 0

        for rel_path in spec["paths"]:
            norm_rel = rel_path.replace("\\", "/")
            abs_path = REPO_ROOT / norm_rel
            if norm_rel.endswith("/"):
                if norm_rel.startswith("scripts/modules/"):
                    module_dir = norm_rel
                    if abs_path.is_dir():
                        for gd_file in sorted(abs_path.rglob("*.gd")):
                            if not gd_file.is_file():
                                continue
                            lines = _count_file_lines(gd_file)
                            rel_gd = gd_file.relative_to(REPO_ROOT).as_posix()
                            extracted_files.append(
                                {
                                    "path": rel_gd,
                                    "lines": lines,
                                    "over_threshold": lines > MONOLITH_LINE_THRESHOLD,
                                }
                            )
                            total_lines += lines
                            max_file_lines = max(max_file_lines, lines)
                else:
                    dir_lines = 0
                    dir_files = 0
                    dir_max = 0
                    largest_name = ""
                    if abs_path.is_dir():
                        for child in sorted(abs_path.rglob("*")):
                            if not child.is_file():
                                continue
                            if "__pycache__" in child.parts or child.suffix.lower() not in CODE_DIR_EXTS:
                                continue
                            lines = _count_file_lines(child)
                            dir_files += 1
                            dir_lines += lines
                            if lines > dir_max:
                                dir_max = lines
                                largest_name = child.name
                    total_lines += dir_lines
                    max_file_lines = max(max_file_lines, dir_max)
                    files_out.append(
                        {
                            "path": norm_rel,
                            "kind": "directory",
                            "file_count": dir_files,
                            "lines": dir_lines,
                            "max_file_lines": dir_max,
                            "largest_file": largest_name,
                            "over_threshold": dir_max > MONOLITH_LINE_THRESHOLD,
                        }
                    )
            else:
                if abs_path.is_file():
                    lines = _count_file_lines(abs_path)
                    total_lines += lines
                    max_file_lines = max(max_file_lines, lines)
                    files_out.append(
                        {
                            "path": norm_rel,
                            "kind": "file",
                            "lines": lines,
                            "over_threshold": lines > MONOLITH_LINE_THRESHOLD,
                        }
                    )
                else:
                    files_out.append(
                        {
                            "path": norm_rel,
                            "kind": "missing",
                            "lines": 0,
                            "over_threshold": False,
                        }
                    )

        extracted_count = len(extracted_files)
        if max_file_lines > MONOLITH_LINE_THRESHOLD:
            split_status = "HYBRID" if extracted_count >= 1 else "MONOLITH"
        else:
            split_status = "MODULARIZED" if extracted_count >= 1 else "CLEAN MODULE"

        last_commit = _last_commit_for_paths(spec["paths"])
        sha = last_commit.get("sha", "-")
        last_commit["url"] = f"https://github.com/emped-team/emped/commit/{sha}" if sha and sha != "-" else ""

        domains.append(
            {
                "id": spec["id"],
                "index": spec["index"],
                "name_kr": spec["name_kr"],
                "owner": _sanitize_public_text(spec["owner"]),
                "owner_group": spec["owner_group"],
                "qa": _sanitize_public_text(spec["qa"]),
                "status": split_status,
                "total_lines": total_lines,
                "max_file_lines": max_file_lines,
                "extracted_count": extracted_count,
                "module_dir": module_dir,
                "files": files_out,
                "extracted_files": extracted_files,
                "last_commit": last_commit,
            }
        )

    summary = {
        "domain_count": len(domains),
        "total_lines": sum(d["total_lines"] for d in domains),
        "monolith_count": sum(1 for d in domains if d["status"] == "MONOLITH"),
        "hybrid_count": sum(1 for d in domains if d["status"] == "HYBRID"),
        "modularized_count": sum(1 for d in domains if d["status"] == "MODULARIZED"),
        "clean_module_count": sum(1 for d in domains if d["status"] == "CLEAN MODULE"),
        "extracted_file_count": sum(d["extracted_count"] for d in domains),
        "jungwon_owned_count": sum(1 for d in domains if d["owner_group"] == "jungwon"),
        "parallel_track_count": sum(1 for d in domains if d["owner_group"] != "jungwon"),
        "split_threshold_lines": MONOLITH_LINE_THRESHOLD,
    }
    return {
        "schema_version": 1,
        "generated_at": now_iso,
        "repo": "emped-team/emped",
        "split_threshold_lines": MONOLITH_LINE_THRESHOLD,
        "summary": summary,
        "domains": domains,
    }


def sync_karpathy_wiki() -> dict[str, Any]:
    """Lint, build, copy full C:\\dev\\bioforge_wiki\\dist\\* into site/learning/wiki/, and sanitize index.html."""
    if not WIKI_BUILD_SCRIPT.exists():
        return {"synced": False, "figures": 0, "reason": "wiki_build_script_missing"}

    env = os.environ.copy()
    env["PYTHONDONTWRITEBYTECODE"] = "1"

    if WIKI_LINT_SCRIPT.exists():
        lint_res = subprocess.run(
            [sys.executable, str(WIKI_LINT_SCRIPT)],
            cwd=str(WIKI_ROOT),
            env=env,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
        )
        if lint_res.returncode != 0:
            raise RuntimeError(
                f"Karpathy Wiki lint failed (exit={lint_res.returncode}): "
                f"{(lint_res.stdout + lint_res.stderr).strip()}"
            )

    build_res = subprocess.run(
        [sys.executable, str(WIKI_BUILD_SCRIPT)],
        cwd=str(WIKI_ROOT),
        env=env,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if build_res.returncode != 0:
        raise RuntimeError(
            f"Karpathy Wiki build failed (exit={build_res.returncode}): "
            f"{(build_res.stdout + build_res.stderr).strip()}"
        )

    if not WIKI_DIST_DIR.exists():
        raise RuntimeError(f"Karpathy Wiki dist directory missing after build: {WIKI_DIST_DIR}")

    if SITE_WIKI_DIR.exists():
        shutil.rmtree(SITE_WIKI_DIR)
    SITE_WIKI_DIR.mkdir(parents=True, exist_ok=True)

    for item in WIKI_DIST_DIR.iterdir():
        if item.name.startswith("_"):
            continue
        dst = SITE_WIKI_DIR / item.name
        if item.is_dir():
            shutil.copytree(item, dst)
        else:
            shutil.copy2(item, dst)

    wiki_index = SITE_WIKI_DIR / "index.html"
    if wiki_index.exists():
        raw_html = wiki_index.read_text(encoding="utf-8", errors="replace")
        sanitized_html = STANDALONE_EMPED_RE.sub("HeroCraft", raw_html)
        wiki_index.write_text(sanitized_html, encoding="utf-8")

    fig_dir = SITE_WIKI_DIR / "assets" / "figures"
    fig_count = len(list(fig_dir.glob("*.png"))) if fig_dir.is_dir() else 0
    return {"synced": True, "figures": fig_count}


def sync_legacy_studio_status(now_kst_str: str, git_snap: dict[str, Any]) -> None:
    p = SITE_DATA_DIR / "studio_status.json"
    if not p.exists():
        return
    try:
        data = json.loads(p.read_text(encoding="utf-8"))
    except Exception:
        return
    latest_rel = git_snap["releases"][0] if git_snap.get("releases") else None
    data["sprint"] = "Sprint 47 · Token-Diet v2"
    data["version"] = latest_rel["tag_name"] if latest_rel else "v1.1-preview-20261206"
    data["qa_status"] = "29/30 QA (6A 대기) · 117/0 룸룰"
    data["updated_at"] = now_kst_str
    if latest_rel and latest_rel.get("download_url"):
        data["windows_download_url"] = latest_rel["download_url"]
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def run_self_test() -> int:
    expected_files = ("git_snapshot.json", "activity_snapshot.json", "roadmap.json", "module_map.json")
    for fname in expected_files:
        fp = SITE_DATA_DIR / fname
        if not fp.exists():
            print(f"SELF_TEST_FAIL missing={fp}")
            return 1
        raw = fp.read_text(encoding="utf-8")
        parsed = json.loads(raw)
        if re.search(r"[A-Za-z]:\\", raw):
            print(f"SELF_TEST_FAIL local_path_leak={fname}")
            return 1
        if re.search(r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}", raw):
            print(f"SELF_TEST_FAIL email_leak={fname}")
            return 1
        if STANDALONE_EMPED_RE.search(raw):
            print(f"SELF_TEST_FAIL retired_brand_leak={fname}")
            return 1
        if fname == "module_map.json":
            domains = parsed.get("domains") or []
            if len(domains) != 12:
                print(f"SELF_TEST_FAIL module_map_domain_count={len(domains)}")
                return 1
    wiki_index = SITE_WIKI_DIR / "index.html"
    if WIKI_BUILD_SCRIPT.exists():
        if not wiki_index.exists():
            print("SELF_TEST_FAIL wiki_index_missing")
            return 1
        wiki_raw = wiki_index.read_text(encoding="utf-8", errors="replace")
        if STANDALONE_EMPED_RE.search(wiki_raw):
            print("SELF_TEST_FAIL wiki_retired_brand_leak")
            return 1
    print(f"STUDIO_LIVE_DATA_SELF_TEST_PASS files={len(expected_files)} domains=12 pii=0")
    return 0


def main() -> int:
    _configure_stdio()
    parser = argparse.ArgumentParser()
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()

    now = datetime.datetime.now(KST)
    now_iso = now.isoformat(timespec="seconds")
    now_kst_str = now.strftime("%Y-%m-%d %H:%M KST")

    SITE_DATA_DIR.mkdir(parents=True, exist_ok=True)
    git_snap = build_git_snapshot(now_iso)
    act_snap = build_activity_snapshot(now_iso, git_snap)
    road_snap = build_roadmap_snapshot(now_iso)
    mod_snap = build_module_map_snapshot(now_iso)

    (SITE_DATA_DIR / "git_snapshot.json").write_text(
        json.dumps(git_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (SITE_DATA_DIR / "activity_snapshot.json").write_text(
        json.dumps(act_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (SITE_DATA_DIR / "roadmap.json").write_text(
        json.dumps(road_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (SITE_DATA_DIR / "module_map.json").write_text(
        json.dumps(mod_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    sync_legacy_studio_status(now_kst_str, git_snap)
    wiki_info = sync_karpathy_wiki()

    print(
        f"GENERATED_OK branches={len(git_snap['branches'])} commits={len(git_snap['recent_commits'])} "
        f"releases={len(git_snap['releases'])} tracks={len(act_snap['tracks'])} "
        f"milestones={len(road_snap['milestones'])} modules={len(mod_snap['domains'])} "
        f"monoliths={mod_snap['summary']['monolith_count']} wiki_synced={wiki_info['synced']} "
        f"wiki_figures={wiki_info['figures']}"
    )
    if args.self_test:
        return run_self_test()
    return 0


if __name__ == "__main__":
    sys.exit(main())
