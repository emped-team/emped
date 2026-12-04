#!/usr/bin/env python3
"""BioForge x HeroCraft [DOC-GUARDIAN] automated documentation integrity linter.

Python 3 standard-library-only verification gate for:
  1. Unregistered orphan `.md` files under `docs/` & `BANNED` path detection.
  2. Same-directory duplicate / fragmentation filename detection.
  3. Retired brand (`EMPED`) in public surfaces & `DEPRECATED` top-25 banner check.
  4. Broken relative Markdown links (`](...)`) in `DOCS_REGISTRY.md` & `CANONICAL_MASTER` docs.
  5. Documentation inventory summary & `git status --short docs/` change report.

Usage:
  py tools/doc_guardian.py
  py tools/doc_guardian.py --json
  py tools/doc_guardian.py --self-test
"""

from __future__ import annotations

import argparse
from dataclasses import asdict, dataclass, field
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from typing import Iterable
import xml.etree.ElementTree as ET


VALID_STATUSES = {
    "CANONICAL_MASTER",
    "SUPPORTING_SPEC",
    "DEPRECATED",
    "BANNED",
}

FRAGMENTATION_KEYWORDS = (
    "PLAYBOOK",
    "ORGANIC_DRAFTS",
    "MASTER",
    "BIBLE",
    "PROTOCOL",
    "REGISTRY",
)

IGNORED_LINK_PREFIXES = (
    "http://",
    "https://",
    "mailto:",
    "#",
    "tel:",
    "javascript:",
    "file://",
    "res://",
    "user://",
    "conversation://",
    "sidecar://",
)

ALLOWED_PUBLIC_EMPED_RE = re.compile(
    r"(?i)"
    r"(?:https?://)?(?:emped-team\.github\.io/emped[^\s\"'<>)*]*|"
    r"github\.com/emped-team/emped[^\s\"'<>)*]*|"
    r"ljh-9809\.github\.io/emped-play[^\s\"'<>)*]*|"
    r"jvngw0n\.github\.io/emped[^\s\"'<>)*]*|"
    r"#emped-[A-Za-z0-9_-]+|"
    r"__emped[A-Za-z0-9_-]*|"
    r"\bemped_[A-Za-z0-9_.-]+|"
    r"\bemped-[A-Za-z0-9_.-]+)"
)

RETIRED_BRAND_RE = re.compile(r"(?i)(?<![A-Za-z0-9_/-])EMPED(?![A-Za-z0-9_/-])")

DEPRECATED_BANNER_RE = re.compile(
    r"(?i)\b(?:DEPRECATED|SUPERSEDED)\b|영구\s*폐기"
)

DEPRECATED_POLICY_RESIDUE_PATTERNS = (
    re.compile(r"상점\s*장비\s*강화\s*판매"),
    re.compile(r"강화석\s*유료\s*판매"),
    re.compile(r"강화\s*보호권\s*판매"),
)

# Permanent 1100_P0 regression gate: HeroCraft is a single-fighter pure action game.
# Legacy F1~F4 squad tag / 4-mercenary deck swap and the retired WebGL2 14,500 tris cap
# must NEVER silently return in public surfaces, canonical masters, or scripts/.
FORBIDDEN_TAG_SWAP_PATTERNS = (
    re.compile(r"4인\s*스쿼드"),
    re.compile(r"4인\s*용병\s*덱"),
    re.compile(r"4인\s*용병"),
    re.compile(r"F1\s*[~-]\s*F4\s*스쿼드"),
    re.compile(r"실시간\s*태그\s*교체"),
    re.compile(r"용병\s*교체"),
    re.compile(r"스쿼드\s*태그"),
    re.compile(r"스쿼드\s*조작"),
)

FORBIDDEN_SCRIPT_REGRESSION_PATTERNS = (
    ("FORBIDDEN_TAG_SWAP_CODE", re.compile(r"\btry_tag_switch_mercenary\b")),
    ("FORBIDDEN_TAG_SWAP_CODE", re.compile(r"\bset_mercenary_squad\b")),
    (
        "LEGACY_POLY_CAP_14500",
        re.compile(r"\bMAX_ASSEMBLED_TRIS\s*:\s*int\s*=\s*14500\b"),
    ),
)

TAG_SWAP_PUBLIC_TARGETS = (
    "site/index.html",
    "site/app.js",
    "site/data/glossary.json",
    "site/data/studio_status.json",
    "README.md",
)

MD_LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
INLINE_CODE_RE = re.compile(r"`[^`]*`")
FENCE_RE = re.compile(r"^\s*(```+|~~~+)")

# Explicitly documented exemption: historical hold-delivery archive snapshots
# that preserve verbatim Carbon Auditor findings / pre-rebranding records for
# audit trail integrity. All newer reports (e.g. 2026-12-04+) are strictly scanned.
HISTORICAL_HOLD_ARCHIVE_PREFIXES = (
    "site/reports/2026-12-03-1230/",
    "site/reports/2026-12-03-1930/",
)

# Public studio/blog/learning JSON feeds checked for retired brand residue.
# (site/data/deliveries.json intentionally mirrors historical auditor verdicts.)
PUBLIC_DATA_JSON_PATHS = (
    "site/data/blog.json",
    "site/data/learning.json",
    "site/data/glossary.json",
    "site/data/studio_status.json",
)


def _configure_stdio() -> None:
    for stream in (sys.stdout, sys.stderr):
        reconfigure = getattr(stream, "reconfigure", None)
        if callable(reconfigure):
            try:
                reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


@dataclass
class RegistryEntry:
    path: str
    status: str
    owner: str
    notes: str
    line: int


@dataclass
class Issue:
    severity: str  # "ERROR" or "WARNING"
    code: str
    path: str
    message: str
    line: int | None = None


@dataclass
class AuditReport:
    ok: bool
    root: str
    registry_path: str
    counts: dict[str, int] = field(default_factory=dict)
    errors: list[Issue] = field(default_factory=list)
    warnings: list[Issue] = field(default_factory=list)
    git_docs_changes: list[str] = field(default_factory=list)
    checked_public_files: int = 0
    skipped_archive_files: list[str] = field(default_factory=list)
    checked_link_docs: int = 0
    checked_tag_swap_files: int = 0
    checked_script_files: int = 0


class VisibleTextHTMLParser(HTMLParser):
    """Extract visible text and human-facing attributes while skipping scripts/styles/URLs."""

    SKIP_TAGS = {"script", "style", "noscript", "template"}
    HUMAN_ATTRS = {"title", "alt", "aria-label", "placeholder"}
    HUMAN_META_NAMES = {
        "description",
        "og:title",
        "og:description",
        "twitter:title",
        "twitter:description",
        "application-name",
    }

    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self._skip_depth = 0
        self.snippets: list[tuple[int, str]] = []

    def handle_starttag(self, tag: str, attrs: list[tuple[str, str | None]]) -> None:
        tag_l = tag.lower()
        if tag_l in self.SKIP_TAGS:
            self._skip_depth += 1
            return
        if self._skip_depth > 0:
            return
        line_no = self.getpos()[0]
        attr_map = {k.lower(): (v or "") for k, v in attrs}
        if tag_l == "meta":
            meta_key = (attr_map.get("name") or attr_map.get("property") or "").lower()
            content = attr_map.get("content", "")
            if meta_key in self.HUMAN_META_NAMES and content.strip():
                self.snippets.append((line_no, content))
            return
        for attr_name in self.HUMAN_ATTRS:
            val = attr_map.get(attr_name, "")
            if val.strip():
                self.snippets.append((line_no, val))

    def handle_endtag(self, tag: str) -> None:
        if tag.lower() in self.SKIP_TAGS and self._skip_depth > 0:
            self._skip_depth -= 1

    def handle_data(self, data: str) -> None:
        if self._skip_depth > 0:
            return
        if data and data.strip():
            self.snippets.append((self.getpos()[0], data))


def _normalize_doc_path(raw_cell: str) -> str:
    cell = raw_cell.strip()
    link_match = re.match(r"^\[([^\]]+)\]\(([^)]+)\)$", cell)
    if link_match:
        cell = link_match.group(1).strip()
    cell = cell.strip("`").strip("*").strip()
    cell = cell.replace("\\", "/")
    while cell.startswith("./"):
        cell = cell[2:]
    return cell


def _normalize_status(raw_cell: str) -> str:
    return raw_cell.strip().strip("`").strip("*").strip().upper()


def parse_registry(registry_file: Path) -> tuple[dict[str, RegistryEntry], list[Issue]]:
    entries: dict[str, RegistryEntry] = {}
    issues: list[Issue] = []

    if not registry_file.exists():
        issues.append(
            Issue(
                severity="ERROR",
                code="MISSING_REGISTRY",
                path="docs/DOCS_REGISTRY.md",
                message="Single source of truth registry file docs/DOCS_REGISTRY.md does not exist.",
            )
        )
        return entries, issues

    lines = registry_file.read_text(encoding="utf-8", errors="replace").splitlines()
    in_fence = False
    in_registry_table = False

    for line_no, raw_line in enumerate(lines, 1):
        stripped = raw_line.strip()
        if FENCE_RE.match(stripped):
            in_fence = not in_fence
            continue
        if in_fence:
            continue

        if not stripped.startswith("|") or not stripped.endswith("|"):
            in_registry_table = False
            continue

        cols = [c.strip() for c in stripped.strip("|").split("|")]
        if len(cols) < 4:
            in_registry_table = False
            continue

        # Detect separator row `| :--- | :--- | ... |`
        if all(re.match(r"^:?-{3,}:?$", c) for c in cols[:4]):
            continue

        # Detect table header row
        header_0 = cols[0].replace(" ", "")
        header_1 = cols[1].replace(" ", "")
        if ("경로" in header_0 or "path" in header_0.lower()) and (
            "상태" in header_1 or "status" in header_1.lower()
        ):
            in_registry_table = True
            continue

        if not in_registry_table:
            continue

        doc_path = _normalize_doc_path(cols[0])
        status = _normalize_status(cols[1])
        owner = cols[2].strip()
        notes = cols[3].strip()

        if not doc_path:
            continue

        if status not in VALID_STATUSES:
            issues.append(
                Issue(
                    severity="ERROR",
                    code="INVALID_REGISTRY_STATUS",
                    path="docs/DOCS_REGISTRY.md",
                    line=line_no,
                    message=f"Invalid status '{status}' for '{doc_path}'. Expected one of {sorted(VALID_STATUSES)}.",
                )
            )
            continue

        if doc_path in entries:
            issues.append(
                Issue(
                    severity="ERROR",
                    code="DUPLICATE_REGISTRY_ENTRY",
                    path="docs/DOCS_REGISTRY.md",
                    line=line_no,
                    message=f"Duplicate registry entry for '{doc_path}' (first defined at line {entries[doc_path].line}).",
                )
            )
            continue

        entries[doc_path] = RegistryEntry(
            path=doc_path,
            status=status,
            owner=owner,
            notes=notes,
            line=line_no,
        )

    if not entries:
        issues.append(
            Issue(
                severity="ERROR",
                code="EMPTY_REGISTRY",
                path="docs/DOCS_REGISTRY.md",
                message="No registry rows parsed from docs/DOCS_REGISTRY.md.",
            )
        )

    return entries, issues


def _find_retired_brand_hits(text: str) -> list[str]:
    cleaned = ALLOWED_PUBLIC_EMPED_RE.sub(" ", text)
    return [m.group(0) for m in RETIRED_BRAND_RE.finditer(cleaned)]


def _is_historical_hold_archive(rel_path: str) -> bool:
    return any(rel_path.startswith(prefix) for prefix in HISTORICAL_HOLD_ARCHIVE_PREFIXES)


def _check_public_html_file(file_path: Path, rel_path: str) -> list[Issue]:
    issues: list[Issue] = []
    parser = VisibleTextHTMLParser()
    parser.feed(file_path.read_text(encoding="utf-8", errors="replace"))
    parser.close()

    for line_no, snippet in parser.snippets:
        hits = _find_retired_brand_hits(snippet)
        if hits:
            preview = " ".join(snippet.split())[:100]
            issues.append(
                Issue(
                    severity="ERROR",
                    code="RETIRED_BRAND_EMPED",
                    path=rel_path,
                    line=line_no,
                    message=f"Retired brand 'EMPED' found in public visible HTML text: \"{preview}\"",
                )
            )
    return issues


def _check_public_svg_file(file_path: Path, rel_path: str) -> list[Issue]:
    issues: list[Issue] = []
    raw = file_path.read_text(encoding="utf-8", errors="replace")

    # 1. Verify well-formed SVG XML and inspect decoded element text / aria-label / title
    parsed_hits: list[str] = []
    try:
        root = ET.fromstring(raw)
        for elem in root.iter():
            for attr_key in ("aria-label", "title"):
                attr_val = elem.attrib.get(attr_key, "")
                if attr_val and _find_retired_brand_hits(attr_val):
                    parsed_hits.append(" ".join(attr_val.split())[:100])
            if elem.text and _find_retired_brand_hits(elem.text):
                parsed_hits.append(" ".join(elem.text.split())[:100])
            if elem.tail and _find_retired_brand_hits(elem.tail):
                parsed_hits.append(" ".join(elem.tail.split())[:100])
    except ET.ParseError as exc:
        issues.append(
            Issue(
                severity="ERROR",
                code="INVALID_SVG_XML",
                path=rel_path,
                line=exc.position[0] if getattr(exc, "position", None) else 1,
                message=f"Malformed SVG XML: {exc}",
            )
        )

    # 2. Line-by-line scan (catches <text>, aria-label, title, desc, and XML comments with line numbers)
    line_hit_found = False
    for line_no, raw_line in enumerate(raw.splitlines(), 1):
        if _find_retired_brand_hits(raw_line):
            line_hit_found = True
            preview = " ".join(raw_line.strip().split())[:100]
            issues.append(
                Issue(
                    severity="ERROR",
                    code="RETIRED_BRAND_EMPED",
                    path=rel_path,
                    line=line_no,
                    message=f"Retired brand 'EMPED' found in public SVG: \"{preview}\"",
                )
            )

    # Fallback if XML-entity-encoded text was decoded only by ElementTree
    if not line_hit_found and parsed_hits:
        issues.append(
            Issue(
                severity="ERROR",
                code="RETIRED_BRAND_EMPED",
                path=rel_path,
                line=1,
                message=f"Retired brand 'EMPED' found in decoded public SVG text: \"{parsed_hits[0]}\"",
            )
        )
    return issues


def _check_public_css_file(file_path: Path, rel_path: str) -> list[Issue]:
    issues: list[Issue] = []
    lines = file_path.read_text(encoding="utf-8", errors="replace").splitlines()
    for line_no, raw_line in enumerate(lines, 1):
        if _find_retired_brand_hits(raw_line):
            preview = " ".join(raw_line.strip().split())[:100]
            issues.append(
                Issue(
                    severity="ERROR",
                    code="RETIRED_BRAND_EMPED",
                    path=rel_path,
                    line=line_no,
                    message=f"Retired brand 'EMPED' found in public CSS: \"{preview}\"",
                )
            )
    return issues


def _iter_json_strings(obj: object) -> Iterable[str]:
    if isinstance(obj, str):
        yield obj
    elif isinstance(obj, list):
        for item in obj:
            yield from _iter_json_strings(item)
    elif isinstance(obj, dict):
        for val in obj.values():
            yield from _iter_json_strings(val)


def _check_public_json_file(file_path: Path, rel_path: str) -> list[Issue]:
    issues: list[Issue] = []
    raw = file_path.read_text(encoding="utf-8", errors="replace")

    parsed_hits: list[str] = []
    try:
        data = json.loads(raw)
        for text_val in _iter_json_strings(data):
            if _find_retired_brand_hits(text_val):
                parsed_hits.append(" ".join(text_val.split())[:100])
    except json.JSONDecodeError as exc:
        issues.append(
            Issue(
                severity="ERROR",
                code="INVALID_JSON",
                path=rel_path,
                line=exc.lineno,
                message=f"Malformed public JSON file: {exc.msg}",
            )
        )
        return issues

    line_hit_found = False
    for line_no, raw_line in enumerate(raw.splitlines(), 1):
        if _find_retired_brand_hits(raw_line):
            line_hit_found = True
            preview = " ".join(raw_line.strip().split())[:100]
            issues.append(
                Issue(
                    severity="ERROR",
                    code="RETIRED_BRAND_EMPED",
                    path=rel_path,
                    line=line_no,
                    message=f"Retired brand 'EMPED' found in public JSON data: \"{preview}\"",
                )
            )

    # Catch \u-escaped JSON string occurrences if raw line scan missed them
    if not line_hit_found and parsed_hits:
        issues.append(
            Issue(
                severity="ERROR",
                code="RETIRED_BRAND_EMPED",
                path=rel_path,
                line=1,
                message=f"Retired brand 'EMPED' found in decoded public JSON string: \"{parsed_hits[0]}\"",
            )
        )
    return issues


def _check_public_marketing_md(file_path: Path, rel_path: str) -> list[Issue]:
    issues: list[Issue] = []
    lines = file_path.read_text(encoding="utf-8", errors="replace").splitlines()
    in_fence = False

    for line_no, raw_line in enumerate(lines, 1):
        if FENCE_RE.match(raw_line.strip()):
            in_fence = not in_fence
            continue
        if in_fence:
            continue

        cleaned = INLINE_CODE_RE.sub(" ", raw_line)
        if _find_retired_brand_hits(cleaned):
            issues.append(
                Issue(
                    severity="ERROR",
                    code="RETIRED_BRAND_EMPED",
                    path=rel_path,
                    line=line_no,
                    message=f"Retired brand 'EMPED' found in public marketing copy: \"{raw_line.strip()[:100]}\"",
                )
            )

        for pat in DEPRECATED_POLICY_RESIDUE_PATTERNS:
            if pat.search(cleaned):
                issues.append(
                    Issue(
                        severity="ERROR",
                        code="DEPRECATED_POLICY_RESIDUE",
                        path=rel_path,
                        line=line_no,
                        message=f"Deprecated shop upgrade policy text detected: \"{raw_line.strip()[:100]}\"",
                    )
                )
    return issues


def _check_forbidden_tag_swap_file(file_path: Path, rel_path: str) -> list[Issue]:
    issues: list[Issue] = []
    lines = file_path.read_text(encoding="utf-8", errors="replace").splitlines()
    for line_no, raw_line in enumerate(lines, 1):
        for pat in FORBIDDEN_TAG_SWAP_PATTERNS:
            match = pat.search(raw_line)
            if match:
                preview = " ".join(raw_line.strip().split())[:100]
                issues.append(
                    Issue(
                        severity="ERROR",
                        code="FORBIDDEN_TAG_SWAP_RESIDUE",
                        path=rel_path,
                        line=line_no,
                        message=(
                            f"Forbidden legacy tag/squad swap phrase '{match.group(0)}' "
                            f"detected (1100_P0 single-fighter rule): \"{preview}\""
                        ),
                    )
                )
                break
    return issues


def _check_scripts_regressions(repo_root: Path) -> tuple[int, list[Issue]]:
    scripts_dir = repo_root / "scripts"
    if not scripts_dir.exists():
        return 0, []
    checked = 0
    issues: list[Issue] = []
    for gd_file in sorted(scripts_dir.rglob("*.gd")):
        if not gd_file.is_file():
            continue
        checked += 1
        rel_path = gd_file.relative_to(repo_root).as_posix()
        lines = gd_file.read_text(encoding="utf-8", errors="replace").splitlines()
        for line_no, raw_line in enumerate(lines, 1):
            for code, pat in FORBIDDEN_SCRIPT_REGRESSION_PATTERNS:
                match = pat.search(raw_line)
                if match:
                    preview = " ".join(raw_line.strip().split())[:100]
                    issues.append(
                        Issue(
                            severity="ERROR",
                            code=code,
                            path=rel_path,
                            line=line_no,
                            message=(
                                f"Forbidden 1100_P0 script regression '{match.group(0)}' "
                                f"detected: \"{preview}\""
                            ),
                        )
                    )
    return checked, issues


def _extract_clean_target(raw_target: str) -> str:
    target = raw_target.strip()
    if target.startswith("<") and ">" in target:
        target = target[1 : target.index(">")].strip()
    else:
        # Strip optional markdown link title: path/to/file.md "Title"
        target = re.split(r"\s+[\"']", target, maxsplit=1)[0].strip()
    return target


def _check_relative_links(repo_root: Path, doc_file: Path, rel_path: str) -> list[Issue]:
    issues: list[Issue] = []
    lines = doc_file.read_text(encoding="utf-8", errors="replace").splitlines()
    in_fence = False

    for line_no, raw_line in enumerate(lines, 1):
        if FENCE_RE.match(raw_line.strip()):
            in_fence = not in_fence
            continue
        if in_fence:
            continue

        cleaned = INLINE_CODE_RE.sub("", raw_line)
        for match in MD_LINK_RE.finditer(cleaned):
            raw_target = _extract_clean_target(match.group(1))
            if not raw_target:
                continue
            if raw_target.lower().startswith(IGNORED_LINK_PREFIXES):
                continue

            path_part = raw_target.split("#", 1)[0].split("?", 1)[0].strip()
            if not path_part:
                continue

            if path_part.startswith("/studio/"):
                resolved = (repo_root / "site" / path_part[len("/studio/") :]).resolve()
            elif path_part.startswith("/"):
                resolved = (repo_root / path_part.lstrip("/")).resolve()
            else:
                resolved = (doc_file.parent / path_part).resolve()

            if not resolved.exists():
                issues.append(
                    Issue(
                        severity="ERROR",
                        code="BROKEN_RELATIVE_LINK",
                        path=rel_path,
                        line=line_no,
                        message=f"Broken relative link '{raw_target}' (target does not exist).",
                    )
                )
    return issues


def _get_git_docs_changes(repo_root: Path) -> list[str]:
    if not (repo_root / ".git").exists():
        return []
    try:
        proc = subprocess.run(
            ["git", "status", "--short", "docs/"],
            cwd=str(repo_root),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=10,
            check=False,
        )
    except (OSError, subprocess.SubprocessError):
        return []
    if proc.returncode != 0:
        return []
    return [line.rstrip() for line in proc.stdout.splitlines() if line.strip()]


def audit_repository(repo_root: Path) -> AuditReport:
    repo_root = repo_root.resolve()
    registry_file = repo_root / "docs" / "DOCS_REGISTRY.md"
    docs_dir = repo_root / "docs"

    entries, reg_issues = parse_registry(registry_file)
    errors: list[Issue] = [i for i in reg_issues if i.severity == "ERROR"]
    warnings: list[Issue] = [i for i in reg_issues if i.severity == "WARNING"]

    counts = {
        "CANONICAL_MASTER": 0,
        "SUPPORTING_SPEC": 0,
        "DEPRECATED": 0,
        "BANNED": 0,
        "DISK_DOCS_MD": 0,
    }
    for entry in entries.values():
        if entry.status in counts:
            counts[entry.status] += 1

    # Index canonical masters by parent directory for fragmentation checks
    masters_by_dir: dict[str, list[str]] = {}
    for entry in entries.values():
        if entry.status == "CANONICAL_MASTER":
            parent_rel = Path(entry.path).parent.as_posix()
            masters_by_dir.setdefault(parent_rel, []).append(entry.path)

    # 1. Scan all docs/**/*.md on disk: banned paths, orphan docs, fragmentation
    disk_docs: list[Path] = sorted(docs_dir.rglob("*.md")) if docs_dir.exists() else []
    counts["DISK_DOCS_MD"] = len(disk_docs)
    disk_rel_set: set[str] = set()

    for md_file in disk_docs:
        rel_path = md_file.relative_to(repo_root).as_posix()
        disk_rel_set.add(rel_path)

        entry = entries.get(rel_path)
        if entry is not None:
            if entry.status == "BANNED":
                errors.append(
                    Issue(
                        severity="ERROR",
                        code="BANNED_FILE_EXISTS",
                        path=rel_path,
                        message=f"Banned fragmented document exists on disk! Policy: {entry.notes}",
                    )
                )
            continue

        # Unregistered orphan `.md`
        errors.append(
            Issue(
                severity="ERROR",
                code="UNREGISTERED_DOC",
                path=rel_path,
                message="Unregistered orphan .md file under docs/. Merge into an existing CANONICAL_MASTER or register in docs/DOCS_REGISTRY.md.",
            )
        )

        # 2. Same-directory duplicate / fragmentation detection
        stem_upper = md_file.stem.upper()
        parent_rel = Path(rel_path).parent.as_posix()
        dir_masters = masters_by_dir.get(parent_rel, [])
        matched_kw = [kw for kw in FRAGMENTATION_KEYWORDS if kw in stem_upper]
        if matched_kw or dir_masters:
            target_hint = (
                f"Existing master(s) in '{parent_rel}': {', '.join(dir_masters)}"
                if dir_masters
                else f"Suspicious master/draft filename keyword(s): {', '.join(matched_kw)}"
            )
            errors.append(
                Issue(
                    severity="ERROR",
                    code="DUPLICATE_FRAGMENT",
                    path=rel_path,
                    message=f"Potential duplicate/fragmented document detected. {target_hint}",
                )
            )

    # Also verify BANNED paths explicitly and warn on missing non-banned registered docs
    for rel_path, entry in sorted(entries.items()):
        abs_path = repo_root / rel_path
        if entry.status == "BANNED":
            if abs_path.exists() and rel_path not in disk_rel_set:
                errors.append(
                    Issue(
                        severity="ERROR",
                        code="BANNED_FILE_EXISTS",
                        path=rel_path,
                        message=f"Banned document exists on disk! Policy: {entry.notes}",
                    )
                )
        elif not abs_path.exists():
            warnings.append(
                Issue(
                    severity="WARNING",
                    code="REGISTERED_FILE_MISSING",
                    path=rel_path,
                    message=f"Registered {entry.status} document not found on disk yet.",
                )
            )

    # 3A. Retired brand (`EMPED`) check on ALL public web surfaces:
    #     site/**/*.html, site/**/*.svg, site/**/*.css, and
    #     site/data/{blog,learning,glossary,studio_status}.json
    #     (excluding explicitly documented historical hold-delivery archive snapshots)
    site_dir = repo_root / "site"
    seen_public: set[Path] = set()
    checked_public_files = 0
    skipped_archive_files: list[str] = []

    if site_dir.exists():
        for ext, checker in (
            ("*.html", _check_public_html_file),
            ("*.svg", _check_public_svg_file),
            ("*.css", _check_public_css_file),
        ):
            for web_file in sorted(site_dir.rglob(ext)):
                if web_file in seen_public or not web_file.is_file():
                    continue
                seen_public.add(web_file)
                rel_path = web_file.relative_to(repo_root).as_posix()
                if _is_historical_hold_archive(rel_path):
                    skipped_archive_files.append(rel_path)
                    continue
                checked_public_files += 1
                errors.extend(checker(web_file, rel_path))

    for rel_json in PUBLIC_DATA_JSON_PATHS:
        json_file = repo_root / rel_json
        if json_file in seen_public or not json_file.is_file():
            continue
        seen_public.add(json_file)
        checked_public_files += 1
        errors.extend(_check_public_json_file(json_file, rel_json))

    # 3B. Public marketing draft banks (`BLOG_*.md`, `INSTA_*.md`) brand/policy residue check
    for pattern in ("docs/marketing/BLOG_*.md", "docs/marketing/INSTA_*.md"):
        for md_file in sorted(repo_root.glob(pattern)):
            if not md_file.is_file():
                continue
            checked_public_files += 1
            rel_path = md_file.relative_to(repo_root).as_posix()
            errors.extend(_check_public_marketing_md(md_file, rel_path))

    # 3C. DEPRECATED document top-25-line marker check
    for rel_path, entry in sorted(entries.items()):
        if entry.status != "DEPRECATED":
            continue
        abs_path = repo_root / rel_path
        if not abs_path.exists():
            continue
        top_25 = "\n".join(
            abs_path.read_text(encoding="utf-8", errors="replace").splitlines()[:25]
        )
        if not DEPRECATED_BANNER_RE.search(top_25):
            errors.append(
                Issue(
                    severity="ERROR",
                    code="MISSING_DEPRECATED_BANNER",
                    path=rel_path,
                    line=1,
                    message="Document is registered as DEPRECATED but lacks a DEPRECATED / SUPERSEDED marker within its top 25 lines.",
                )
            )

    # 3D. Permanent 1100_P0 regression gate: forbidden legacy tag/squad swap phrasing
    #     across public site surfaces, README.md, and all CANONICAL_MASTER docs.
    tag_swap_targets: list[tuple[Path, str]] = []
    seen_tag_swap: set[Path] = set()
    for rel_target in TAG_SWAP_PUBLIC_TARGETS:
        candidate = (repo_root / rel_target).resolve()
        if candidate.is_file() and candidate not in seen_tag_swap:
            seen_tag_swap.add(candidate)
            tag_swap_targets.append((candidate, rel_target))
    for rel_path, entry in sorted(entries.items()):
        if entry.status == "CANONICAL_MASTER":
            candidate = (repo_root / rel_path).resolve()
            if candidate.is_file() and candidate not in seen_tag_swap:
                seen_tag_swap.add(candidate)
                tag_swap_targets.append((candidate, rel_path))

    for target_file, rel_path in tag_swap_targets:
        errors.extend(_check_forbidden_tag_swap_file(target_file, rel_path))

    # 3E. Permanent 1100_P0 script regression gate: legacy tag-swap functions & retired 14,500 tris cap
    checked_script_files, script_issues = _check_scripts_regressions(repo_root)
    errors.extend(script_issues)

    # 4. Broken relative Markdown links in DOCS_REGISTRY.md & all CANONICAL_MASTER docs
    link_check_targets: list[Path] = []
    if registry_file.exists():
        link_check_targets.append(registry_file)
    for rel_path, entry in sorted(entries.items()):
        if entry.status == "CANONICAL_MASTER":
            candidate = repo_root / rel_path
            if candidate.exists() and candidate not in link_check_targets:
                link_check_targets.append(candidate)

    for doc_file in link_check_targets:
        rel_path = doc_file.relative_to(repo_root).as_posix()
        errors.extend(_check_relative_links(repo_root, doc_file, rel_path))

    # 5. Git docs change summary
    git_docs_changes = _get_git_docs_changes(repo_root)

    return AuditReport(
        ok=len(errors) == 0,
        root=str(repo_root),
        registry_path="docs/DOCS_REGISTRY.md",
        counts=counts,
        errors=errors,
        warnings=warnings,
        git_docs_changes=git_docs_changes,
        checked_public_files=checked_public_files,
        skipped_archive_files=skipped_archive_files,
        checked_link_docs=len(link_check_targets),
        checked_tag_swap_files=len(tag_swap_targets),
        checked_script_files=checked_script_files,
    )


def _write_fixture(base: Path, files: dict[str, str]) -> None:
    for rel, content in files.items():
        target = base / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8")


def _base_clean_fixture() -> dict[str, str]:
    return {
        "docs/DOCS_REGISTRY.md": (
            "# Registry\n\n"
            "| 경로 (상대경로) | 상태 | 소유 부서 | 상위 정본 / 비고 |\n"
            "| :--- | :--- | :--- | :--- |\n"
            "| `docs/DOCS_REGISTRY.md` | `CANONICAL_MASTER` | `[DOC-GUARDIAN]` | Registry |\n"
            "| `docs/marketing/COMMUNITY_PR_PLAYBOOK.md` | `CANONICAL_MASTER` | `#12` | PR Master |\n"
            "| `docs/marketing/BLOG_DEVLOG_DRAFTS.md` | `CANONICAL_MASTER` | `#12` | Blog Master |\n"
            "| `docs/marketing/CAFE_ORGANIC_DRAFTS.md` | `BANNED` | `[DOC-GUARDIAN]` | Merged into playbook |\n"
            "| `docs/economy/OLD_SHOP.md` | `DEPRECATED` | `#3` | Superseded |\n"
        ),
        "docs/marketing/COMMUNITY_PR_PLAYBOOK.md": (
            "# HeroCraft Community PR Playbook\n\n"
            "See [Registry](../DOCS_REGISTRY.md) and [Deck](/studio/learning/deck.html?id=step1).\n"
        ),
        "docs/marketing/BLOG_DEVLOG_DRAFTS.md": (
            "# BioForge HeroCraft Lab Dispatch\n\n"
            "Live mirror: https://emped-team.github.io/emped/ (internal repo slug only).\n"
            "Zero P2W victory emote random box focus.\n"
        ),
        "docs/economy/OLD_SHOP.md": (
            "> [!WARNING] DEPRECATED / SUPERSEDED\n\n"
            "# Old Shop Spec\n"
        ),
        "site/index.html": (
            "<!doctype html><html><head><title>BioForge — HeroCraft</title></head>"
            "<body><nav id=\"emped-nav\">"
            "<a href=\"https://emped-team.github.io/emped/\">Play HeroCraft</a>"
            "<video poster=\"./assets/emped_trailer_poster.jpg\">"
            "<source src=\"./assets/emped_trailer_web.mp4\" type=\"video/mp4\"/></video>"
            "<script>const __empedState = { emped_flag: true };</script>"
            "</nav></body></html>"
        ),
        "site/learning/deck.html": "<!doctype html><html><body><h1>HeroCraft Deck</h1></body></html>",
        "site/learning/assets/sample.svg": (
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 40" aria-label="BioForge HeroCraft diagram">'
            '<text x="10" y="20">BioForge · emped-team.github.io/emped/</text></svg>\n'
        ),
        "site/reports/report.css": "/* BioForge x HeroCraft Report Deck */\n#emped-loader { display: block; }\n",
        "site/data/learning.json": '{"brand": "BioForge", "src": "./assets/h1_05_emped_compact.svg"}\n',
        "site/reports/2026-12-03-1930/index.html": (
            "<!doctype html><html><body><p>감사관 원문 인용: SVG EMPED 잔존 적발</p></body></html>"
        ),
        "README.md": "# HeroCraft — Single-Fighter Pure Action Arena\n",
        "scripts/rig/modular_avatar_assembler.gd": (
            "extends Node\nconst MAX_ASSEMBLED_TRIS: int = 65000\n"
        ),
    }


def _codes(issues: Iterable[Issue]) -> set[str]:
    return {i.code for i in issues}


def run_self_test() -> int:
    scenarios_passed = 0

    # Scenario 1: Clean repository (including SVG, CSS, JSON, and exempted historical hold archive) -> PASS
    with tempfile.TemporaryDirectory(prefix="doc_guardian_s1_") as tmp:
        root = Path(tmp)
        _write_fixture(root, _base_clean_fixture())
        rep = audit_repository(root)
        assert rep.ok and not rep.errors, f"Scenario 1 failed: {rep.errors}"
        assert rep.checked_public_files >= 6, f"Expected >=6 checked public files, got {rep.checked_public_files}"
        assert "site/reports/2026-12-03-1930/index.html" in rep.skipped_archive_files
        scenarios_passed += 1
        print("[SELF-TEST 1/7] Clean repo (HTML/SVG/CSS/JSON + historical archive exemption): PASS")

    # Scenario 2: Orphan .md & duplicate fragmentation -> FAIL
    with tempfile.TemporaryDirectory(prefix="doc_guardian_s2_") as tmp:
        root = Path(tmp)
        files = _base_clean_fixture()
        files["docs/marketing/EXTRA_PLAYBOOK.md"] = "# Duplicate playbook\n"
        files["docs/ORPHAN_MEMO.md"] = "# Unregistered memo\n"
        _write_fixture(root, files)
        rep = audit_repository(root)
        err_codes = _codes(rep.errors)
        assert not rep.ok, "Scenario 2 should fail"
        assert "UNREGISTERED_DOC" in err_codes, f"Expected UNREGISTERED_DOC, got {err_codes}"
        assert "DUPLICATE_FRAGMENT" in err_codes, f"Expected DUPLICATE_FRAGMENT, got {err_codes}"
        scenarios_passed += 1
        print("[SELF-TEST 2/7] Orphan .md & duplicate fragmentation detection: PASS")

    # Scenario 3: Banned file resurrection -> FAIL
    with tempfile.TemporaryDirectory(prefix="doc_guardian_s3_") as tmp:
        root = Path(tmp)
        files = _base_clean_fixture()
        files["docs/marketing/CAFE_ORGANIC_DRAFTS.md"] = "# Resurrected banned draft\n"
        _write_fixture(root, files)
        rep = audit_repository(root)
        err_codes = _codes(rep.errors)
        assert not rep.ok, "Scenario 3 should fail"
        assert "BANNED_FILE_EXISTS" in err_codes, f"Expected BANNED_FILE_EXISTS, got {err_codes}"
        scenarios_passed += 1
        print("[SELF-TEST 3/7] Banned file resurrection detection: PASS")

    # Scenario 4: Retired brand EMPED + deprecated policy residue + missing DEPRECATED banner -> FAIL
    with tempfile.TemporaryDirectory(prefix="doc_guardian_s4_") as tmp:
        root = Path(tmp)
        files = _base_clean_fixture()
        files["site/index.html"] = (
            "<!doctype html><html><body><h1>EMPED 액션 신작</h1></body></html>"
        )
        files["docs/marketing/BLOG_DEVLOG_DRAFTS.md"] = (
            "# Blog Draft\n\nEMPED 상점 장비 강화 판매 오픈!\n"
        )
        files["docs/economy/OLD_SHOP.md"] = "# Old Shop Spec Without Banner\n\nNo marker here.\n"
        _write_fixture(root, files)
        rep = audit_repository(root)
        err_codes = _codes(rep.errors)
        assert not rep.ok, "Scenario 4 should fail"
        assert "RETIRED_BRAND_EMPED" in err_codes, f"Expected RETIRED_BRAND_EMPED, got {err_codes}"
        assert "DEPRECATED_POLICY_RESIDUE" in err_codes, (
            f"Expected DEPRECATED_POLICY_RESIDUE, got {err_codes}"
        )
        assert "MISSING_DEPRECATED_BANNER" in err_codes, (
            f"Expected MISSING_DEPRECATED_BANNER, got {err_codes}"
        )
        scenarios_passed += 1
        print("[SELF-TEST 4/7] Retired brand EMPED / policy residue / DEPRECATED banner: PASS")

    # Scenario 5: Broken relative link outside code fences (while ignoring fenced examples) -> FAIL
    with tempfile.TemporaryDirectory(prefix="doc_guardian_s5_") as tmp:
        root = Path(tmp)
        files = _base_clean_fixture()
        files["docs/marketing/COMMUNITY_PR_PLAYBOOK.md"] = (
            "# Playbook\n\n"
            "```markdown\n"
            "[ignored inside fence](./fenced_missing.md)\n"
            "```\n\n"
            "Real broken link: [missing](./does_not_exist_target.md)\n"
        )
        _write_fixture(root, files)
        rep = audit_repository(root)
        broken = [e for e in rep.errors if e.code == "BROKEN_RELATIVE_LINK"]
        assert not rep.ok and len(broken) == 1, f"Expected exactly 1 broken link, got {broken}"
        assert "does_not_exist_target.md" in broken[0].message
        scenarios_passed += 1
        print("[SELF-TEST 5/7] Broken relative link detection (fence-aware): PASS")

    # Scenario 6: Deep public brand audit catches EMPED in SVG, CSS, site/data JSON & non-archive report HTML -> FAIL
    with tempfile.TemporaryDirectory(prefix="doc_guardian_s6_") as tmp:
        root = Path(tmp)
        files = _base_clean_fixture()
        files["site/learning/assets/leak.svg"] = (
            '<svg xmlns="http://www.w3.org/2000/svg" aria-label="EMPED 스튜디오 도식">'
            '<text x="10" y="20">EMPED 17부서</text></svg>\n'
        )
        files["site/reports/report.css"] = "/* EMPED STUDIO — Deck */\n"
        files["site/data/learning.json"] = '{"title": "EMPED 교과서"}\n'
        files["site/reports/2026-12-04-0730/index.html"] = (
            "<!doctype html><html><body><h1>EMPED 신작 보고서</h1></body></html>"
        )
        _write_fixture(root, files)
        rep = audit_repository(root)
        brand_paths = {e.path for e in rep.errors if e.code == "RETIRED_BRAND_EMPED"}
        assert not rep.ok, "Scenario 6 should fail"
        for expected_path in (
            "site/learning/assets/leak.svg",
            "site/reports/report.css",
            "site/data/learning.json",
            "site/reports/2026-12-04-0730/index.html",
        ):
            assert expected_path in brand_paths, f"Expected {expected_path} in {brand_paths}"
        scenarios_passed += 1
        print("[SELF-TEST 6/7] Deep public brand scan (SVG/CSS/JSON/new report HTML): PASS")

    # Scenario 7: 1100_P0 regression gate catches forbidden tag/squad swap & legacy 14,500 tris cap -> FAIL
    with tempfile.TemporaryDirectory(prefix="doc_guardian_s7_") as tmp:
        root = Path(tmp)
        files = _base_clean_fixture()
        files["site/index.html"] = (
            "<!doctype html><html><body><h3>4인 스쿼드 태그 [F1~F4]</h3></body></html>"
        )
        files["README.md"] = "# HeroCraft\n4인 용병 덱 실시간 태그 교체 지원\n"
        files["docs/marketing/COMMUNITY_PR_PLAYBOOK.md"] = (
            "# HeroCraft Playbook\n용병 교체 테스트 가이드\n"
        )
        files["scripts/player.gd"] = "func _input(): try_tag_switch_mercenary(0)\n"
        files["scripts/main.gd"] = "func init(): player.set_mercenary_squad([])\n"
        files["scripts/rig/modular_avatar_assembler.gd"] = (
            "const MAX_ASSEMBLED_TRIS: int = 14500\n"
        )
        _write_fixture(root, files)
        rep = audit_repository(root)
        err_codes = _codes(rep.errors)
        err_paths = {e.path for e in rep.errors}
        assert not rep.ok, "Scenario 7 should fail"
        assert "FORBIDDEN_TAG_SWAP_RESIDUE" in err_codes, f"Expected FORBIDDEN_TAG_SWAP_RESIDUE, got {err_codes}"
        assert "FORBIDDEN_TAG_SWAP_CODE" in err_codes, f"Expected FORBIDDEN_TAG_SWAP_CODE, got {err_codes}"
        assert "LEGACY_POLY_CAP_14500" in err_codes, f"Expected LEGACY_POLY_CAP_14500, got {err_codes}"
        for expected_path in (
            "site/index.html",
            "README.md",
            "docs/marketing/COMMUNITY_PR_PLAYBOOK.md",
            "scripts/player.gd",
            "scripts/main.gd",
            "scripts/rig/modular_avatar_assembler.gd",
        ):
            assert expected_path in err_paths, f"Expected {expected_path} in {err_paths}"
        scenarios_passed += 1
        print("[SELF-TEST 7/7] 1100_P0 tag-swap & legacy 14500 poly cap regression gate: PASS")

    assert scenarios_passed == 7
    print("DOC_GUARDIAN_SELF_TEST_PASS")
    return 0


def _print_human_report(report: AuditReport) -> None:
    print("=== [DOC-GUARDIAN] Documentation Integrity Audit ===")
    print(f"Repository Root : {report.root}")
    print(
        "Registry Counts : "
        f"CANONICAL_MASTER={report.counts.get('CANONICAL_MASTER', 0)}, "
        f"SUPPORTING_SPEC={report.counts.get('SUPPORTING_SPEC', 0)}, "
        f"DEPRECATED={report.counts.get('DEPRECATED', 0)}, "
        f"BANNED={report.counts.get('BANNED', 0)}, "
        f"DISK_DOCS_MD={report.counts.get('DISK_DOCS_MD', 0)}"
    )
    print(
        f"Checked Scope   : public_files={report.checked_public_files}, "
        f"historical_archives_exempt={len(report.skipped_archive_files)}, "
        f"link_checked_masters={report.checked_link_docs}, "
        f"tag_swap_checked={report.checked_tag_swap_files}, "
        f"script_checked={report.checked_script_files}"
    )

    if report.git_docs_changes:
        print(f"Git docs/ delta : {len(report.git_docs_changes)} changed path(s)")
        for item in report.git_docs_changes[:20]:
            print(f"  {item}")
        if len(report.git_docs_changes) > 20:
            print(f"  ... (+{len(report.git_docs_changes) - 20} more)")
    else:
        print("Git docs/ delta : clean (0 pending changes or non-git workspace)")

    if report.warnings:
        print(f"\nWarnings ({len(report.warnings)}):")
        for warn in report.warnings:
            loc = f"{warn.path}:{warn.line}" if warn.line else warn.path
            print(f"  [WARN] {warn.code} | {loc} | {warn.message}")

    if report.errors:
        print(f"\nErrors ({len(report.errors)}):")
        for err in report.errors:
            loc = f"{err.path}:{err.line}" if err.line else err.path
            print(f"  [ERROR] {err.code} | {loc} | {err.message}")
        print("\nDOC_GUARDIAN_FAIL")
    else:
        print("\nDOC_GUARDIAN_PASS")


def main(argv: list[str] | None = None) -> int:
    _configure_stdio()
    parser = argparse.ArgumentParser(
        description="BioForge x HeroCraft [DOC-GUARDIAN] automated documentation linter."
    )
    parser.add_argument(
        "--root",
        type=Path,
        default=Path(__file__).resolve().parent.parent,
        help="Repository root path (default: parent of tools/).",
    )
    parser.add_argument(
        "--json",
        action="store_true",
        help="Output machine-readable JSON audit report.",
    )
    parser.add_argument(
        "--self-test",
        action="store_true",
        help="Run 7-scenario isolated self-test suite.",
    )
    parser.add_argument(
        "--strict-warnings",
        action="store_true",
        help="Treat warnings as failures (EXIT=1).",
    )
    args = parser.parse_args(argv)

    if args.self_test:
        return run_self_test()

    report = audit_repository(args.root)
    if args.strict_warnings and report.warnings:
        report.ok = False

    if args.json:
        payload = {
            "status": "DOC_GUARDIAN_PASS" if report.ok else "DOC_GUARDIAN_FAIL",
            "ok": report.ok,
            "root": report.root,
            "registry_path": report.registry_path,
            "counts": report.counts,
            "checked_public_files": report.checked_public_files,
            "skipped_archive_files": report.skipped_archive_files,
            "checked_link_docs": report.checked_link_docs,
            "checked_tag_swap_files": report.checked_tag_swap_files,
            "checked_script_files": report.checked_script_files,
            "error_count": len(report.errors),
            "warning_count": len(report.warnings),
            "errors": [asdict(e) for e in report.errors],
            "warnings": [asdict(w) for w in report.warnings],
            "git_docs_changes": report.git_docs_changes,
        }
        print(json.dumps(payload, ensure_ascii=False, indent=2))
    else:
        _print_human_report(report)

    return 0 if report.ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
