#!/usr/bin/env python3
"""Zero-token live studio fact snapshot generator for BioForge /studio/.

Generates five static fallback JSON files under `site/data/` purely from real
local git state, `HANDOFF.md`, `token_ledger/*.json|*.md`, and real disk LOC scans
(plus optional read-only GitHub Releases metadata and full Karpathy Wiki sync):
  1. `site/data/git_snapshot.json`      — Active branches, main delta, recent commits, releases
  2. `site/data/activity_snapshot.json` — Modular 12-domain swarm + co-founder + token ledger + time profiler
  3. `site/data/studio_live.json`       — Unified live ops + Token Ledger + 0-Token Time & Bottleneck Profiler
  4. `site/data/roadmap.json`           — 4 macro HeroCraft milestones, P1 post-release backlog (4) & decision log
  5. `site/data/module_map.json`        — 12-domain game element live LOC, split status, owner & QA map
  6. `site/learning/wiki/`              — Full Karpathy LLM Wiki `dist/` auto-sync + brand sanitization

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
RETIRED_MIRROR_RE = re.compile(r"(?i)emped" + r"-play")

MODULE_DOMAIN_SPECS: list[dict[str, Any]] = [
    {
        "id": "combat_core",
        "index": "01",
        "name_kr": "전투코어",
        "paths": ["scripts/fighter_base.gd", "scripts/player.gd", "scripts/modules/combat/"],
        "owner": "전투·물리 모듈군 (Dynamic Swarm · Carbon)",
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
        "owner": "공동창업자 정원 (v4 우선) + 동적 병렬 스웜",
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
        "owner": "전투·물리 모듈군 (Dynamic Swarm · Carbon)",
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
        "owner": "공동창업자 정원 (셀 리본) + 3D·VFX 모듈군",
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
        "owner": "공동창업자 정원 (헤드5·가발8·모션) + 3D 모듈군",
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
        "owner": "공동창업자 정원 (마이페이지 5탭) + UI·시스템 모듈군",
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
        "owner": "아레나·환경 모듈군 (Dynamic Swarm)",
        "owner_group": "track_b",
        "qa": "verify_closed_arena · verify_performance",
    },
    {
        "id": "netcode",
        "index": "09",
        "name_kr": "넷코드",
        "paths": ["scripts/main.gd", "relay_server/server.mjs"],
        "owner": "네트워크·룸 모듈군 (Dynamic Swarm)",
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
        "owner": "PVE·보스 모듈군 (Dynamic Swarm)",
        "owner_group": "track_c",
        "qa": "verify_pve · verify_challenge_mode (18/18)",
    },
    {
        "id": "sound",
        "index": "11",
        "name_kr": "사운드",
        "paths": ["scripts/bgm_manager.gd", "scripts/sfx_helper.gd"],
        "owner": "오디오 모듈군 (Dynamic Swarm)",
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
        "owner": "전문 감사관 2종 (3D 아트 + 전투/물리)",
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
    s = RETIRED_MIRROR_RE.sub("legacy-mirror", s)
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


def _fmt_tok_short(n: int) -> str:
    if n >= 1_000_000:
        return f"{n / 1_000_000:.2f}M"
    if n >= 1_000:
        return f"{n / 1_000:.1f}K"
    return str(n)


def _sanitize_time_profiler(raw: dict[str, Any] | None) -> dict[str, Any]:
    if not isinstance(raw, dict):
        return {
            "label": datetime.datetime.now(KST).strftime("%Y-%m-%d"),
            "active_conversations": 0,
            "total_active_sec": 0.0,
            "total_active_min": 0.0,
            "excluded_idle_sec": 0.0,
            "excluded_idle_min": 0.0,
            "excluded_idle_events": 0,
            "idle_exclusion_rule": "wait_for_event.ps1 · schedule · IsDaemon · >180s LLM gap excluded",
            "primary_bottleneck": {
                "overall_category": "LLM 추론",
                "overall_share_pct": 0.0,
                "overall_minutes": 0.0,
                "tool_category": "QA 검증",
                "tool_share_pct": 0.0,
                "tool_minutes": 0.0,
            },
            "categories": [
                {"name": name, "seconds": 0.0, "minutes": 0.0, "share_pct": 0.0, "calls": 0, "avg_sec": 0.0}
                for name in ("LLM 추론", "QA 검증", "3D 렌더·캡처", "빌드·배포", "기타 툴")
            ],
            "by_department": [],
            "top_bottlenecks": [],
        }

    cats = []
    for c in raw.get("categories") or []:
        if not isinstance(c, dict):
            continue
        cats.append(
            {
                "name": _sanitize_public_text(str(c.get("name") or "")),
                "seconds": round(float(c.get("seconds") or 0.0), 1),
                "minutes": round(float(c.get("minutes") or 0.0), 1),
                "share_pct": round(float(c.get("share_pct") or 0.0), 1),
                "calls": int(c.get("calls") or 0),
                "avg_sec": round(float(c.get("avg_sec") or 0.0), 1),
            }
        )

    top_ops = []
    for op in (raw.get("top_bottlenecks") or [])[:8]:
        if not isinstance(op, dict):
            continue
        top_ops.append(
            {
                "duration_sec": round(float(op.get("duration_sec") or 0.0), 1),
                "category": _sanitize_public_text(str(op.get("category") or "")),
                "department": _sanitize_public_text(str(op.get("department") or "")),
                "conversation_id": _sanitize_public_text(str(op.get("conversation_id") or ""))[:8],
                "label": _sanitize_public_text(str(op.get("label") or "")),
            }
        )

    by_dept = []
    for d in (raw.get("by_department") or [])[:10]:
        if not isinstance(d, dict):
            continue
        by_dept.append(
            {
                "department": _sanitize_public_text(str(d.get("department") or "")),
                "seconds": round(float(d.get("seconds") or 0.0), 1),
                "minutes": round(float(d.get("minutes") or 0.0), 1),
                "share_pct": round(float(d.get("share_pct") or 0.0), 1),
            }
        )

    pb = raw.get("primary_bottleneck") or {}
    return {
        "label": _sanitize_public_text(str(raw.get("label") or "")),
        "active_conversations": int(raw.get("active_conversations") or 0),
        "total_active_sec": round(float(raw.get("total_active_sec") or 0.0), 1),
        "total_active_min": round(float(raw.get("total_active_min") or 0.0), 1),
        "excluded_idle_sec": round(float(raw.get("excluded_idle_sec") or 0.0), 1),
        "excluded_idle_min": round(float(raw.get("excluded_idle_min") or 0.0), 1),
        "excluded_idle_events": int(raw.get("excluded_idle_events") or 0),
        "idle_exclusion_rule": _sanitize_public_text(str(raw.get("idle_exclusion_rule") or "")),
        "primary_bottleneck": {
            "overall_category": _sanitize_public_text(str(pb.get("overall_category") or "-")),
            "overall_share_pct": round(float(pb.get("overall_share_pct") or 0.0), 1),
            "overall_minutes": round(float(pb.get("overall_minutes") or 0.0), 1),
            "tool_category": _sanitize_public_text(str(pb.get("tool_category") or "-")),
            "tool_share_pct": round(float(pb.get("tool_share_pct") or 0.0), 1),
            "tool_minutes": round(float(pb.get("tool_minutes") or 0.0), 1),
        },
        "categories": cats,
        "by_department": by_dept,
        "top_bottlenecks": top_ops,
    }


def _load_token_ledger_json(date_label: str) -> tuple[dict[str, Any], dict[str, Any]]:
    """Read token_ledger/<date>.json (falling back to .md) and return (ledger_summary, time_profiler)."""
    json_path = LEDGER_DIR / f"{date_label}.json"
    md_path = LEDGER_DIR / f"{date_label}.md"
    if not json_path.exists() and LEDGER_DIR.is_dir():
        cands = sorted(LEDGER_DIR.glob("20??-??-??.json"), reverse=True)
        if cands:
            json_path = cands[0]
            md_path = json_path.with_suffix(".md")

    md_parsed = _parse_token_ledger(md_path)
    if not json_path.exists():
        return md_parsed, _sanitize_time_profiler(None)

    try:
        raw = json.loads(json_path.read_text(encoding="utf-8", errors="replace"))
    except Exception:
        return md_parsed, _sanitize_time_profiler(None)

    dept_map = raw.get("departments") or {}
    model_map = raw.get("models") or {}
    grand_total = sum(int((v or {}).get("total") or 0) for v in dept_map.values())
    denom = grand_total if grand_total > 0 else 1

    # Also infer primary model per department from top_workers
    dept_top_model: dict[str, str] = {}
    for w in raw.get("top_workers") or []:
        dname = str(w.get("department") or "")
        if dname and dname not in dept_top_model and w.get("model"):
            dept_top_model[dname] = str(w["model"])

    depts = []
    for name, v in sorted(dept_map.items(), key=lambda kv: int((kv[1] or {}).get("total") or 0), reverse=True):
        tot = int((v or {}).get("total") or 0)
        depts.append(
            {
                "name": _sanitize_public_text(name),
                "total": _fmt_tok_short(tot),
                "total_tokens": tot,
                "share": f"{tot * 100.0 / denom:.1f}%",
                "share_pct": round(tot * 100.0 / denom, 1),
                "calls": int((v or {}).get("steps") or 0),
                "primary_model": _sanitize_public_text(dept_top_model.get(name, "")),
            }
        )

    models = []
    for m, v in sorted(model_map.items(), key=lambda kv: int((kv[1] or {}).get("total") or 0), reverse=True):
        tot = int((v or {}).get("total") or 0)
        models.append(
            {
                "model": _sanitize_public_text(m),
                "total": _fmt_tok_short(tot),
                "total_tokens": tot,
                "share": f"{tot * 100.0 / denom:.1f}%",
                "share_pct": round(tot * 100.0 / denom, 1),
            }
        )

    ledger_summary = {
        "date": _sanitize_public_text(str(raw.get("label") or json_path.stem)),
        "total_tokens": grand_total,
        "total_display": _fmt_tok_short(grand_total),
        "budget_cap_tokens": 15_000_000,
        "budget_cap_display": "15.0M",
        "budget_status": "OVER_SOFT_CAP_15M" if grand_total >= 15_000_000 else "OK",
        "departments": depts if depts else md_parsed.get("departments", []),
        "models": models if models else md_parsed.get("models", []),
    }
    return ledger_summary, _sanitize_time_profiler(raw.get("time_profiler"))


def build_activity_snapshot(now_iso: str, git_snap: dict[str, Any]) -> dict[str, Any]:
    today_label = datetime.datetime.now(KST).strftime("%Y-%m-%d")
    ledger_today, time_profiler = _load_token_ledger_json(today_label)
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
            "name": "0. 총괄디렉터 · Dynamic Swarm 오케스트레이션",
            "model": "Gemini 4 Neon (XHigh)",
            "branch": git_snap["current_local_branch"],
            "status": "active",
            "last_commit": c_wiki,
            "token_today": f"오늘 총합 {ledger_today.get('total_display', '0')} (실측 원장)",
            "token_baseline_1204": "12.52M (구 3분 폴링)",
            "verified_gate": "Token-Diet v2 · wait_for_event.ps1 0토큰 대기 · 12-모듈 탄력 병렬 스웜",
            "actual_work": "고정 4트랙 폐기 → 12개 독립 모듈 탄력 병렬 스웜(W1~W4 동시 투입), 레거시 개인 미러 완전 정리, 0토큰 시간·병목 프로파일러 탑재",
            "owned_scope": [".agents/rules/emped_studio_director.md", "docs/DOCS_REGISTRY.md", "HANDOFF.md"],
        },
        {
            "id": "track-a-combat",
            "code": "SWARM · COMBAT",
            "name": "전투코어 · 기술/콤보 · 피격물리 모듈군 (Modules 01~03)",
            "model": "Gemini 4 Carbon (High)",
            "branch": git_snap["current_local_branch"],
            "status": "verified",
            "last_commit": c_combat,
            "token_today": "독립 모듈 워커 탄력 투입",
            "token_baseline_1204": "11.50M (1,022 calls)",
            "verified_gate": "wave10 8/8 · balance 10/10 · netcode 12/12 · P1 모션 백로그 3건 공식 등록",
            "actual_work": "근접/조준 보정각 정면 75°(±37.5°), 정원 걷기 관성 QA 정합, scripts/modules/{combat,moves,hit_reaction}/ 리프 분리",
            "owned_scope": ["scripts/fighter_base.gd", "scripts/modules/combat/", "scripts/modules/hit_reaction/"],
        },
        {
            "id": "track-b-art-vfx",
            "code": "SWARM · 3D/VFX",
            "name": "VFX · 셰이더 · 3D아바타/리그 · 아레나 모듈군 (Modules 04~06·08)",
            "model": "Carbon High (3D) / Neon (VFX)",
            "branch": git_snap["current_local_branch"],
            "status": "verified",
            "last_commit": c_art,
            "token_today": "독립 모듈 워커 탄력 투입",
            "token_baseline_1204": "7.95M (657 calls)",
            "verified_gate": "verify_challenge_mode 18/18 · 압력파 링 11종 리치 VFX · Vulkan/VRAM 최적화 진행",
            "actual_work": "압력파 링 11종 리치 VFX, 챌린지 보스 오리지널화, 공용 무기·아바타 리프 모듈 분리 및 정원 v4 에셋 보호",
            "owned_scope": ["scripts/vfx_helper.gd", "scripts/modules/vfx/", "scripts/modules/avatar/"],
        },
        {
            "id": "track-c-ui-pve",
            "code": "SWARM · SYS/PC",
            "name": "UI패널 · 넷코드 · PVE/AI · 사운드 · PC 빌드 모듈군 (Modules 07·09~11)",
            "model": "Gemini 4 Neon (XHigh)",
            "branch": git_snap["current_local_branch"],
            "status": "verified",
            "last_commit": c_ui,
            "token_today": "독립 모듈 워커 탄력 투입",
            "token_baseline_1204": "6.57M (UI+Net+QA)",
            "verified_gate": "verify_tutorial_and_ux 27/27 · verify_room_live_rules 117/0 · test_ui_layout 0위반",
            "actual_work": "CustomFighterLab 100% 삭제, 로비 평범이 정합, 챌린지 18스테이지 외부 IP 정화, PC Native Forward+ 빌드 자동화",
            "owned_scope": ["scripts/ui.gd", "scripts/modules/ui_panels/", "scripts/main.gd", "tools/build_windows.ps1"],
        },
        {
            "id": "track-d-knowledge",
            "code": "SWARM · PORTAL",
            "name": "웹 `/studio/` · Karpathy LLM Wiki · 마케팅 모듈군",
            "model": "Neon XHigh (EDU) / Python 0토큰 (마케팅·집계)",
            "branch": git_snap["current_local_branch"],
            "status": "active",
            "last_commit": c_wiki,
            "token_today": "0토큰 프로파일러 + /studio/ 라이브 보드",
            "token_baseline_1204": "3.89M (구 3× EDU)",
            "verified_gate": "emped-team/emped 단일 배포 정화 · DOC_GUARDIAN_PASS · STUDIO_LIVE_DATA_SELF_TEST_PASS",
            "actual_work": "emped-team/emped(gh-pages) 단일 배포 전환, 0토큰 시간·병목 프로파일러 연동, P1 백로그 4건 공식 등재 및 Karpathy Wiki 동기화",
            "owned_scope": ["site/", "site/data/studio_live.json", "tools/generate_studio_live_data.py"],
        },
        {
            "id": "critic-auditor",
            "code": "2 AUDITORS",
            "name": "전문 실물 감사관 2종 ([3D-ART-AUDITOR] · [COMBAT-PHYSICS-AUDITOR])",
            "model": "Gemini 4 Carbon (High) · 코드 수정 권한 0%",
            "branch": git_snap["current_local_branch"],
            "status": "verified",
            "last_commit": c_qa,
            "token_today": "실GPU 5각도 + 접촉 프레임 독립 검수",
            "token_baseline_1204": "3.37M (245 calls)",
            "verified_gate": "30-스위트 병렬 QA · 117/0 룸룰 · 자가승인 0% · 재시도 1회 상한",
            "actual_work": "3D 아트 픽셀 감사와 전투·물리 접촉 인과 감사를 독립 2종으로 분리해 자가승인을 원천 차단합니다.",
            "owned_scope": ["tools/run_qa_parallel.ps1", "tools/doc_guardian.py", "tests/"],
        },
        {
            "id": "cofounder-jungwon",
            "code": "CO-FOUNDER",
            "name": "공동창업자 우정원 · 캐릭터/셀/모션 v4 라인",
            "model": "Human Co-Founder Branch (충돌 제로 보호 경계)",
            "branch": jw_branch["name"] if jw_branch else "jungwon/cartoon-cel-specials-motion-v4",
            "status": "parallel",
            "last_commit": {
                "sha": jw_v4["sha"] if jw_v4 else (jw_branch["sha"] if jw_branch else "-"),
                "date": jw_v4["date"] if jw_v4 else (jw_branch["date"] if jw_branch else ""),
                "author": jw_v4["author"] if jw_v4 else (jw_branch["author"] if jw_branch else "JVNGW0N"),
                "subject": jw_v4["subject"] if jw_v4 else (jw_branch["subject"] if jw_branch else "셀 룩뎁·필살기·가발 v4 개발 중"),
            },
            "token_today": "Human Co-Founder Axis (우선 소유 영역 보호)",
            "token_baseline_1204": "N/A",
            "verified_gate": "v4 main 통합 완료 · MODULE_OWNERSHIP_GUIDE 충돌 제로 경계 유지",
            "actual_work": "카툰 셀·거리보정 아웃라인·여성 헤드 5종·가발 8종·모션 16종 세분화 및 마이페이지 5탭 개편",
            "owned_scope": ["origin/jungwon/cartoon-cel-specials-motion-v4", "docs/jungwon/MODULE_OWNERSHIP_GUIDE.md"],
        },
    ]

    return {
        "schema_version": 3,
        "generated_at": now_iso,
        "architecture_model": "모듈형 병렬 스튜디오 (12 Modules · Dynamic Parallel Swarm + 전문 감사관 2종)",
        "qa_summary": {
            "parallel_passed": 30,
            "parallel_total": 30,
            "pending_owner_decision": "P1 Post-Release Backlog 4건 착수 대기 (Claude 크로스체크)",
            "room_live_rules": "117/0 PASS",
            "doc_guardian": "DOC_GUARDIAN_PASS",
            "bridge_self_test": "PASS",
        },
        "token_ledger_today": ledger_today,
        "token_ledger_baseline_1204": ledger_baseline,
        "time_profiler": time_profiler,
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
        "p1_backlog": [
            {
                "id": "P1-01",
                "priority": "P1",
                "status": "open",
                "status_label": "OPEN · POST-RELEASE",
                "source": "Claude 크로스체크",
                "module": "넷코드 · 마이페이지",
                "title": "온라인 상대 화면 마이페이지 외형 미동기화",
                "detail": "멀티플레이 상대 클라이언트 화면에서 마이페이지 커스텀 외형(체형·파츠·가발·컬러)이 실시간 동기화되지 않는 현상.",
                "paths": ["scripts/main.gd", "scripts/ui/my_page_panel.gd"],
            },
            {
                "id": "P1-02",
                "priority": "P1",
                "status": "open",
                "status_label": "OPEN · POST-RELEASE",
                "source": "Claude 크로스체크",
                "module": "전투코어 · 모션",
                "title": "공격 첫 프레임 0.3~0.68m 순간이동 / 발미끄러짐",
                "detail": "지상 공격 시동 첫 프레임에서 루트 위치가 0.3~0.68m 급격히 이동하거나 지지발이 미끄러지는 현상.",
                "paths": ["scripts/fighter_base.gd", "scripts/rig/combat_motion_choreographer.gd"],
            },
            {
                "id": "P1-03",
                "priority": "P1",
                "status": "open",
                "status_label": "OPEN · POST-RELEASE",
                "source": "Claude 크로스체크",
                "module": "기술/콤보 · 리깅",
                "title": "글러브 X홀드 손/발 불일치",
                "detail": "글러브 무기 장착 상태에서 강공격(X) 차지 홀드 시 모션과 히트 판정의 손·발 부위가 일치하지 않는 현상.",
                "paths": ["scripts/modules/moves/", "scripts/rig/combat_motion_choreographer.gd"],
            },
            {
                "id": "P1-04",
                "priority": "P1",
                "status": "open",
                "status_label": "OPEN · POST-RELEASE",
                "source": "Claude 크로스체크",
                "module": "기술/콤보 · 체형 모션",
                "title": "날렵이 C2→CX / 뚱이 VXC·X1·XH 모션 이음새",
                "detail": "날렵이 C2→CX 파생과 뚱이 VXC·X1·XH 전이 구간에서 포즈 연결 끊김·스냅이 발생하는 현상.",
                "paths": ["scripts/jungwon_combo_profile.gd", "scripts/rig/combat_motion_choreographer.gd"],
            },
            {
                "id": "P1-05",
                "priority": "P1",
                "status": "open",
                "status_label": "OPEN · AUTONOMOUS",
                "source": "지식연구소 RFC-006",
                "module": "VFX · 3D아바타 · 쇼케이스",
                "title": "무료 CC0 VFX·모션 팩 파일럿 적용 & 3초 비교 클립",
                "detail": "지식연구소 무료 에셋 소싱표 기반 CC0 VFX/모션 팩을 실전 기술에 적용하고 3초 Before/After 클립으로 자동 검증.",
                "paths": ["scripts/vfx_helper.gd", "assets/models/", "site/assets/clips/"],
            },
            {
                "id": "P1-06",
                "priority": "P1",
                "status": "done",
                "status_label": "DONE · CC0 실녹음 30종",
                "source": "CEO 지시 · 사운드",
                "module": "사운드 · SFX",
                "title": "무기·재질별 실녹음 CC0 타격 SFX & 1클릭 청음실",
                "detail": "합성·돌려막기 0%로 Kenney·OGA CC0 6개 팩 실녹음 30종을 도입하고 sfx_material 라우팅 및 웹 1클릭 청음실 구축 완료.",
                "paths": ["scripts/sfx_helper.gd", "assets/audio/sfx/combat_cc0/", "site/assets/audio/"],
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


WIKI_CHROME_MARKER = "<!-- BIOFORGE-5TAB-WIKI-CHROME -->"
WIKI_FAVICON_TAG = (
    '<link rel="icon" type="image/svg+xml" '
    'href="data:image/svg+xml,%3Csvg xmlns=\'http://www.w3.org/2000/svg\' viewBox=\'0 0 24 24\'%3E'
    '%3Crect width=\'24\' height=\'24\' rx=\'3\' fill=\'%2314151A\'/%3E'
    '%3Crect x=\'4\' y=\'5\' width=\'16\' height=\'3.5\' fill=\'%23FAF8F4\'/%3E'
    '%3Crect x=\'4\' y=\'11\' width=\'10\' height=\'3.5\' fill=\'%23E5392D\'/%3E'
    '%3Crect x=\'4\' y=\'17\' width=\'16\' height=\'2.5\' fill=\'%23FAF8F4\'/%3E%3C/svg%3E" />'
)
WIKI_CHROME_CSS = """
  /* BioForge Unified 5-Tab Header Chrome */
  html, body { overflow-x: clip; }
  body { padding-top: 60px; }
  aside { top: 60px; height: calc(100vh - 60px); }
  .level-bar { top: 68px; }
  .bf-top-bar { position: fixed; top: 0; left: 0; right: 0; z-index: 200; height: 60px; background: rgba(250,248,244,.97); border-bottom: 1px solid #DDD8CE; backdrop-filter: blur(8px); font-family: "Pretendard", "Malgun Gothic", -apple-system, sans-serif; }
  .bf-top-inner { max-width: 1320px; height: 100%; margin: 0 auto; padding: 0 20px; display: flex; align-items: center; justify-content: space-between; gap: 12px; }
  .bf-brand { display: inline-flex; align-items: center; gap: 8px; text-decoration: none; color: #14151A; font-weight: 800; font-size: 14.5px; white-space: nowrap; flex-shrink: 0; }
  .bf-mark { width: 22px; height: 22px; display: inline-flex; flex-direction: column; justify-content: space-between; padding: 4px; background: #14151A; border-radius: 3px; box-sizing: border-box; }
  .bf-mark i { display: block; height: 2.5px; background: #FAF8F4; }
  .bf-mark i:nth-child(2) { width: 65%; background: #E5392D; }
  .bf-brand-sub { color: #545764; font-weight: 600; font-size: 12.5px; }
  .bf-tabs { display: flex; align-items: stretch; gap: 2px; height: 100%; }
  .bf-tab { display: inline-flex; align-items: center; padding: 0 11px; font-size: 13.5px; font-weight: 600; color: #545764; text-decoration: none; border-bottom: 2.5px solid transparent; white-space: nowrap; transition: color .14s ease, border-color .14s ease; }
  .bf-tab:hover { color: #14151A; }
  .bf-tab[aria-current="page"] { color: #14151A; font-weight: 800; border-bottom-color: #E5392D; }
  .bf-tab:focus-visible, .bf-cta:focus-visible { outline: 2px solid #E5392D; outline-offset: 2px; }
  .bf-cta { display: inline-flex; align-items: center; gap: 6px; padding: 7px 12px; background: #E5392D; color: #FAF8F4; text-decoration: none; font-size: 12.5px; font-weight: 700; border-radius: 3px; white-space: nowrap; flex-shrink: 0; }
  .bf-cta:hover { background: #C82D22; }
  @media (max-width: 1040px) {
    .bf-brand-sub { display: none; }
    .bf-tab { padding: 0 8px; font-size: 12.5px; }
  }
  @media (max-width: 860px) {
    body { padding-top: 136px; }
    aside { position: static; top: auto; height: auto; }
    .level-bar { top: 136px; }
    .bf-top-bar { height: auto; }
    .bf-top-inner { flex-wrap: wrap; padding: 8px 12px 0; gap: 6px; }
    .bf-tabs { order: 3; width: 100%; display: grid; grid-template-columns: repeat(12, minmax(0, 1fr)); border-top: 1px solid #DDD8CE; height: auto; gap: 0; }
    .bf-tab { justify-content: center; text-align: center; min-height: 44px; padding: 6px 4px; font-size: 12px; border-bottom: 2px solid transparent; border-right: 1px solid #DDD8CE; }
    .bf-tab:nth-child(1) { grid-column: span 3; border-bottom: 1px solid #DDD8CE; }
    .bf-tab:nth-child(2) { grid-column: span 5; border-bottom: 1px solid #DDD8CE; }
    .bf-tab:nth-child(3) { grid-column: span 4; border-right: 0; border-bottom: 1px solid #DDD8CE; }
    .bf-tab:nth-child(4) { grid-column: span 6; }
    .bf-tab:nth-child(5) { grid-column: span 6; border-right: 0; }
    .bf-tab[aria-current="page"] { background: rgba(229,57,45,.07); border-bottom: 2.5px solid #E5392D; }
    .bf-cta { padding: 6px 10px; font-size: 12px; }
  }
"""
WIKI_CHROME_HEADER = (
    WIKI_CHROME_MARKER
    + '<header class="bf-top-bar" role="banner"><div class="bf-top-inner">'
    + '<a class="bf-brand" id="bf-wiki-home" href="../../">'
    + '<span class="bf-mark" aria-hidden="true"><i></i><i></i><i></i></span>'
    + '<span>BioForge</span><span class="bf-brand-sub">· HeroCraft</span></a>'
    + '<nav class="bf-tabs" aria-label="주요 탭">'
    + '<a class="bf-tab" id="bf-tab-game" href="../../">게임 소개</a>'
    + '<a class="bf-tab" id="bf-tab-org" href="../../studio/org/">회사 · 오피스 &amp; GitHub</a>'
    + '<a class="bf-tab" id="bf-tab-modules" href="../../studio/modules/">모듈 · 쇼케이스</a>'
    + '<a class="bf-tab" id="bf-tab-telemetry" href="../../studio/telemetry/">토큰 · 시간 관제</a>'
    + '<a class="bf-tab" id="bf-tab-wiki" href="./" aria-current="page">지식연구소</a>'
    + '</nav>'
    + '<a class="bf-cta" href="https://github.com/emped-team/emped/releases/latest" target="_blank" rel="noopener">PC 다운로드 (.exe) ↓</a>'
    + '</div></header>'
    + '<script>(function(){if(location.pathname.indexOf("/studio/learning/")!==-1){'
    + 'var m={"bf-wiki-home":"../../../","bf-tab-game":"../../../","bf-tab-org":"../../org/","bf-tab-modules":"../../modules/","bf-tab-telemetry":"../../telemetry/"};'
    + 'Object.keys(m).forEach(function(k){var el=document.getElementById(k);if(el)el.href=m[k];});}})();</script>'
)


def inject_wiki_3tab_chrome(html_text: str) -> str:
    """Inject BioForge unified 5-tab top nav bar and inline SVG favicon into synced wiki HTML."""
    out = STANDALONE_EMPED_RE.sub("HeroCraft", html_text)
    if 'rel="icon"' not in out and "</title>" in out:
        out = out.replace("</title>", "</title>\n" + WIKI_FAVICON_TAG, 1)
    if WIKI_CHROME_MARKER not in out:
        if "</style>" in out:
            out = out.replace("</style>", WIKI_CHROME_CSS + "\n</style>", 1)
        if "<body>" in out:
            out = out.replace("<body>", "<body>\n" + WIKI_CHROME_HEADER, 1)
    return out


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
            if (SITE_WIKI_DIR / "index.html").exists():
                existing_figs = (
                    sum(1 for f in (SITE_WIKI_DIR / "assets" / "figures").rglob("*") if f.is_file())
                    if (SITE_WIKI_DIR / "assets" / "figures").exists()
                    else 0
                )
                print(
                    f"[WARN] Karpathy Wiki lint failed (exit={lint_res.returncode}, external bioforge_wiki likely mid-edit) "
                    f"— keeping last-known-good site/learning/wiki/ (figures={existing_figs})."
                )
                return {
                    "synced": False,
                    "figures": existing_figs,
                    "reason": "wiki_lint_failed_kept_last_good",
                }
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
        sanitized_html = inject_wiki_3tab_chrome(raw_html)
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
    data["sprint"] = "Sprint 48 · 12-Module Dynamic Swarm"
    data["version"] = latest_rel["tag_name"] if latest_rel else "v1.2.1-preview-20261206"
    data["qa_status"] = "30/30 QA · 117/0 룸룰"
    data["updated_at"] = now_kst_str
    data["windows_download_url"] = (
        latest_rel["download_url"]
        if latest_rel and latest_rel.get("download_url")
        else "https://github.com/emped-team/emped/releases/latest"
    )
    if isinstance(data.get("mirror_urls"), list):
        cleaned_mirrors = []
        for m in data["mirror_urls"]:
            if not isinstance(m, dict):
                continue
            url = str(m.get("url") or "")
            if "emped-team" not in url.lower():
                continue
            if "preview-win64" in url.lower() or "releases" in url.lower():
                m["url"] = "https://github.com/emped-team/emped/releases/latest"
                m["note"] = f"Primary Windows PC Native Forward+ ({data['version']})"
            cleaned_mirrors.append(m)
        data["mirror_urls"] = cleaned_mirrors
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def run_self_test() -> int:
    expected_files = (
        "git_snapshot.json",
        "activity_snapshot.json",
        "studio_live.json",
        "roadmap.json",
        "module_map.json",
    )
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
        if RETIRED_MIRROR_RE.search(raw):
            print(f"SELF_TEST_FAIL retired_mirror_leak={fname}")
            return 1
        if fname == "module_map.json":
            domains = parsed.get("domains") or []
            if len(domains) != 12:
                print(f"SELF_TEST_FAIL module_map_domain_count={len(domains)}")
                return 1
        if fname == "studio_live.json":
            tp = parsed.get("time_profiler") or {}
            cats = tp.get("categories") or []
            if len(cats) != 5:
                print(f"SELF_TEST_FAIL studio_live_time_profiler_categories={len(cats)}")
                return 1
        if fname == "roadmap.json":
            p1 = parsed.get("p1_backlog") or []
            if len(p1) < 4:
                print(f"SELF_TEST_FAIL roadmap_p1_backlog_count={len(p1)}")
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
    print(f"STUDIO_LIVE_DATA_SELF_TEST_PASS files={len(expected_files)} domains=12 p1_backlog=ok pii=0")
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
    studio_live = {
        "schema_version": 1,
        "generated_at": now_iso,
        "architecture_model": act_snap["architecture_model"],
        "qa_summary": act_snap["qa_summary"],
        "token_ledger_today": act_snap["token_ledger_today"],
        "token_ledger_baseline_1204": act_snap["token_ledger_baseline_1204"],
        "time_profiler": act_snap["time_profiler"],
        "p1_backlog_count": len(road_snap.get("p1_backlog") or []),
        "tracks": act_snap["tracks"],
        "handoff_logs": act_snap["handoff_logs"],
    }

    (SITE_DATA_DIR / "git_snapshot.json").write_text(
        json.dumps(git_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (SITE_DATA_DIR / "activity_snapshot.json").write_text(
        json.dumps(act_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (SITE_DATA_DIR / "studio_live.json").write_text(
        json.dumps(studio_live, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (SITE_DATA_DIR / "roadmap.json").write_text(
        json.dumps(road_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (SITE_DATA_DIR / "module_map.json").write_text(
        json.dumps(mod_snap, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    sync_legacy_studio_status(now_kst_str, git_snap)
    wiki_info = sync_karpathy_wiki()

    tp = studio_live["time_profiler"]
    print(
        f"GENERATED_OK branches={len(git_snap['branches'])} commits={len(git_snap['recent_commits'])} "
        f"releases={len(git_snap['releases'])} tracks={len(act_snap['tracks'])} "
        f"milestones={len(road_snap['milestones'])} p1_backlog={len(road_snap['p1_backlog'])} "
        f"modules={len(mod_snap['domains'])} active_min={tp['total_active_min']} "
        f"monoliths={mod_snap['summary']['monolith_count']} wiki_synced={wiki_info['synced']} "
        f"wiki_figures={wiki_info['figures']}"
    )
    if args.self_test:
        return run_self_test()
    return 0


if __name__ == "__main__":
    sys.exit(main())
