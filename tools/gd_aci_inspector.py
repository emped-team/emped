#!/usr/bin/env python3
"""Zero-token Godot 4.7 Agent-Computer Interface (ACI) inspector for HeroCraft.

Implements RFC-002 Measure 2 (inspired by SWE-agent ACI, NeurIPS 2024):
  1. `outline <file.gd> [--filter KW]`
     Summarizes class header, signals, enums, top-level constants/vars, and
     function signatures with exact 1-based line numbers in one compact view.
  2. `view <file.gd> <center_line> [--window 100]`
     Returns a bounded line window (default 100, hard cap 200) with explicit
     `(N lines above / M lines below)` counters instead of full-file dumps.
  3. `check <file.gd>`
     Runs `godot --headless --path . --check-only --script <res://...>` and
     compresses parse/compile diagnostics to <= 5 crisp coordinate lines.
  4. `--self-test`
     Verifies outline, bounded view, clean check, and deliberate syntax-error
     compression on the workspace.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import List, Tuple

REPO_ROOT = Path(__file__).resolve().parent.parent
MAX_WINDOW = 200
MAX_ERROR_LINES = 5

RE_CLASS = re.compile(r"^(class_name|extends)\s+(.+)$")
RE_SIGNAL = re.compile(r"^signal\s+([A-Za-z_][A-Za-z0-9_]*.*)$")
RE_ENUM = re.compile(r"^enum(?:\s+([A-Za-z_][A-Za-z0-9_]*))?\s*\{(.*)$")
RE_CONST = re.compile(r"^const\s+([A-Za-z_][A-Za-z0-9_]*)")
RE_VAR = re.compile(r"^(?:@(?:export[^\s]*|onready)\s+)*var\s+([A-Za-z_][A-Za-z0-9_]*)")
RE_FUNC = re.compile(r"^((?:static\s+)?func\s+[A-Za-z_][A-Za-z0-9_]*\s*\([^)]*\)(?:\s*->\s*[^\s:]+)?)\s*:")
RE_INNER_CLASS = re.compile(r"^class\s+([A-Za-z_][A-Za-z0-9_]*)\s*(?:extends\s+[A-Za-z0-9_]+)?\s*:")


def _configure_stdio() -> None:
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            try:
                stream.reconfigure(encoding="utf-8", errors="replace")
            except OSError:
                pass


def _resolve_file(file_arg: str) -> Path:
    raw = file_arg.strip()
    if raw.startswith("res://"):
        raw = raw[len("res://") :]
    p = Path(raw)
    if not p.is_absolute():
        p = (REPO_ROOT / p).resolve()
    else:
        p = p.resolve()
    if not p.exists() or not p.is_file():
        raise FileNotFoundError(f"File not found: {file_arg}")
    return p


def _rel_display(path: Path) -> str:
    try:
        return path.relative_to(REPO_ROOT).as_posix()
    except ValueError:
        return str(path)


def _find_godot_binary(explicit: str | None = None) -> str:
    candidates = []
    if explicit:
        candidates.append(explicit)
    env_bin = os.environ.get("GODOT_BIN") or os.environ.get("GODOT_PATH")
    if env_bin:
        candidates.append(env_bin)
    local_app = os.environ.get("LOCALAPPDATA", "")
    if local_app:
        candidates.append(
            str(Path(local_app) / "Programs" / "Godot" / "Godot_v4.7.2-stable_win64_console.exe")
        )
        candidates.append(
            str(Path(local_app) / "Programs" / "Godot" / "Godot_v4.7.2-stable_win64.exe")
        )
    for name in ("godot", "godot4", "Godot_v4.7.2-stable_win64_console.exe"):
        found = shutil.which(name)
        if found:
            candidates.append(found)
    for cand in candidates:
        if cand and Path(cand).exists():
            return cand
    raise FileNotFoundError(
        "Godot 4.7.2 binary not found. Pass --godot <path> or set GODOT_BIN."
    )


def cmd_outline(file_arg: str, filt: str = "", max_funcs: int = 120) -> int:
    path = _resolve_file(file_arg)
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    total = len(lines)
    q = filt.strip().lower()

    headers: List[Tuple[int, str]] = []
    signals: List[Tuple[int, str]] = []
    enums: List[Tuple[int, str]] = []
    consts: List[Tuple[int, str]] = []
    vars_list: List[Tuple[int, str]] = []
    inner_classes: List[Tuple[int, str]] = []
    funcs: List[Tuple[int, str]] = []

    for idx, line in enumerate(lines, start=1):
        if not line or line[0] in (" ", "\t", "#"):
            continue
        s = line.strip()
        m = RE_CLASS.match(s)
        if m:
            headers.append((idx, s))
            continue
        m = RE_SIGNAL.match(s)
        if m:
            signals.append((idx, m.group(1)))
            continue
        m = RE_ENUM.match(s)
        if m:
            name = m.group(1) or "<anon>"
            preview = m.group(2).split("}")[0].strip()
            if len(preview) > 64:
                preview = preview[:61] + "..."
            enums.append((idx, f"{name} {{ {preview} }}" if preview else name))
            continue
        m = RE_INNER_CLASS.match(s)
        if m:
            inner_classes.append((idx, m.group(1)))
            continue
        m = RE_FUNC.match(s)
        if m:
            funcs.append((idx, m.group(1)))
            continue
        m = RE_CONST.match(s)
        if m:
            consts.append((idx, m.group(1)))
            continue
        m = RE_VAR.match(s)
        if m:
            vars_list.append((idx, m.group(1)))

    def _keep(item: Tuple[int, str]) -> bool:
        return not q or q in item[1].lower()

    f_signals = [x for x in signals if _keep(x)]
    f_enums = [x for x in enums if _keep(x)]
    f_consts = [x for x in consts if _keep(x)]
    f_vars = [x for x in vars_list if _keep(x)]
    f_funcs = [x for x in funcs if _keep(x)]

    rel = _rel_display(path)
    filt_note = f" | filter='{filt}'" if q else ""
    print(f"=== OUTLINE: {rel} ({total} lines){filt_note} ===")
    if headers:
        print("HEADER  : " + " ; ".join(f"L{ln} {txt}" for ln, txt in headers))
    print(
        f"COUNTS  : signals={len(signals)} enums={len(enums)} consts={len(consts)} "
        f"vars={len(vars_list)} inner_classes={len(inner_classes)} funcs={len(funcs)}"
    )

    if f_signals:
        print("\n[SIGNALS]")
        for ln, txt in f_signals[:25]:
            print(f"  L{ln:<5d} {txt}")
        if len(f_signals) > 25:
            print(f"  ... (+{len(f_signals) - 25} more signals; use --filter)")

    if f_enums:
        print("\n[ENUMS]")
        for ln, txt in f_enums[:25]:
            print(f"  L{ln:<5d} {txt}")

    if inner_classes:
        print("\n[INNER CLASSES]")
        for ln, name in inner_classes[:15]:
            print(f"  L{ln:<5d} class {name}")

    if f_consts:
        sample = ", ".join(f"{name}(L{ln})" for ln, name in f_consts[:24])
        more = f" ... (+{len(f_consts) - 24})" if len(f_consts) > 24 else ""
        print(f"\n[CONSTS] {sample}{more}")

    if f_vars:
        sample = ", ".join(f"{name}(L{ln})" for ln, name in f_vars[:28])
        more = f" ... (+{len(f_vars) - 28})" if len(f_vars) > 28 else ""
        print(f"[VARS]   {sample}{more}")

    if f_funcs:
        shown = f_funcs[:max_funcs]
        print(f"\n[FUNCTIONS ({len(shown)}/{len(f_funcs)})]")
        for ln, sig in shown:
            print(f"  L{ln:<5d} {sig}")
        if len(f_funcs) > max_funcs:
            print(
                f"  ... (+{len(f_funcs) - max_funcs} more funcs; rerun with --filter <keyword> or --max-funcs N)"
            )
    else:
        print("\n[FUNCTIONS] (0 matching)")

    return 0


def cmd_view(file_arg: str, center_line: int, window: int = 100) -> int:
    path = _resolve_file(file_arg)
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    total = len(lines)
    if total == 0:
        print(f"=== VIEW: {_rel_display(path)} (empty file) ===")
        return 0

    clamped_win = max(10, min(MAX_WINDOW, int(window)))
    center = max(1, min(total, int(center_line)))
    half = clamped_win // 2
    start = max(1, center - half)
    end = min(total, start + clamped_win - 1)
    if end - start + 1 < clamped_win:
        start = max(1, end - clamped_win + 1)

    above = start - 1
    below = total - end
    rel = _rel_display(path)
    print(f"=== VIEW: {rel} (lines {start}-{end} / {total}) | {above} lines above / {below} lines below ===")
    for ln in range(start, end + 1):
        mark = ">" if ln == center else " "
        print(f"{mark}{ln:5d} | {lines[ln - 1]}")
    print(
        f"--- ({above} lines above | {below} lines below | pan: py tools/gd_aci_inspector.py view {rel} <line> --window {clamped_win}) ---"
    )
    return 0


def _compress_godot_errors(stdout: str, stderr: str) -> List[str]:
    combined = (stdout or "") + "\n" + (stderr or "")
    raw_lines = [ln.strip() for ln in combined.splitlines() if ln.strip()]
    hits: List[str] = []
    seen = set()

    for ln in raw_lines:
        low = ln.lower()
        if any(
            tok in low
            for tok in (
                "script error",
                "parse error",
                "compile error",
                "error:",
                "failed to load script",
                "cannot load script",
                "unexpected",
            )
        ):
            # Drop noisy engine footer lines if we already have specific coordinates
            if ln.startswith("at:") and len(ln) < 8:
                continue
            if ln not in seen:
                seen.add(ln)
                hits.append(ln)
        if len(hits) >= MAX_ERROR_LINES:
            break

    if not hits and raw_lines:
        for ln in raw_lines[:MAX_ERROR_LINES]:
            hits.append(ln)
    return hits[:MAX_ERROR_LINES]


def cmd_check(file_arg: str, godot_override: str | None = None, timeout_sec: int = 25) -> int:
    path = _resolve_file(file_arg)
    godot_bin = _find_godot_binary(godot_override)
    try:
        res_path = "res://" + path.relative_to(REPO_ROOT).as_posix()
    except ValueError:
        res_path = str(path)

    t0 = time.perf_counter()
    cmd = [godot_bin, "--headless", "--path", str(REPO_ROOT), "--check-only", "--script", res_path]
    try:
        proc = subprocess.run(
            cmd,
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout_sec,
        )
    except subprocess.TimeoutExpired:
        print(f"ACI_CHECK_FAIL {_rel_display(path)} (timeout>{timeout_sec}s)")
        return 1

    elapsed_ms = int((time.perf_counter() - t0) * 1000)
    errors = _compress_godot_errors(proc.stdout, proc.stderr)
    has_script_err = any(
        k in "\n".join(errors).lower()
        for k in ("script error", "parse error", "compile error", "failed to load script")
    )

    if proc.returncode == 0 and not has_script_err:
        print(f"ACI_CHECK_PASS {_rel_display(path)} ({elapsed_ms}ms)")
        return 0

    print(f"ACI_CHECK_FAIL {_rel_display(path)} (exit={proc.returncode}, {elapsed_ms}ms):")
    for idx, err in enumerate(errors[:MAX_ERROR_LINES], start=1):
        print(f"  {idx}. {err}")
    return 1


def run_self_test(godot_override: str | None = None) -> int:
    target = "scripts/fighter_base.gd"
    print("=== [gd_aci_inspector --self-test] ===")

    rc1 = cmd_outline(target, filt="lock_on", max_funcs=15)
    if rc1 != 0:
        print("SELF_TEST_FAIL outline")
        return 1

    rc2 = cmd_view(target, center_line=60, window=20)
    if rc2 != 0:
        print("SELF_TEST_FAIL view")
        return 1

    rc3 = cmd_check(target, godot_override=godot_override)
    if rc3 != 0:
        print("SELF_TEST_FAIL clean_check")
        return 1

    # Verify syntax error detection & <=5 line compression on a temporary script
    bad_file = REPO_ROOT / "tests" / "_tmp_gd_aci_bad_syntax.gd"
    try:
        bad_file.write_text(
            "extends Node\nfunc broken_syntax(\n\tvar x = 1 + \n",
            encoding="utf-8",
        )
        rc4 = cmd_check(str(bad_file), godot_override=godot_override)
        if rc4 == 0:
            print("SELF_TEST_FAIL expected syntax error to fail check")
            return 1
    finally:
        if bad_file.exists():
            bad_file.unlink()
        uid_file = Path(str(bad_file) + ".uid")
        if uid_file.exists():
            uid_file.unlink()

    print("GD_ACI_INSPECTOR_SELF_TEST_PASS")
    return 0


def main() -> int:
    _configure_stdio()
    parser = argparse.ArgumentParser(
        description="Zero-token Godot 4.7 ACI Inspector (outline / bounded view / check-only lint)"
    )
    parser.add_argument("--self-test", action="store_true", help="Run built-in verification suite")
    parser.add_argument("--godot", default=None, help="Explicit Godot binary path")
    sub = parser.add_subparsers(dest="command")

    p_out = sub.add_parser("outline", help="Print compact symbol & function outline with line numbers")
    p_out.add_argument("file", help="Path to .gd script")
    p_out.add_argument("--filter", default="", help="Optional case-insensitive symbol substring filter")
    p_out.add_argument("--max-funcs", type=int, default=120, help="Max functions to list (default 120)")

    p_view = sub.add_parser("view", help="Print bounded window of lines around center_line")
    p_view.add_argument("file", help="Path to .gd/.tscn file")
    p_view.add_argument("center_line", type=int, help="1-based target center line")
    p_view.add_argument("--window", type=int, default=100, help="Bounded window size (default 100, max 200)")

    p_chk = sub.add_parser("check", help="Run Godot --headless --check-only --script and compress errors <= 5 lines")
    p_chk.add_argument("file", help="Path to .gd script")
    p_chk.add_argument("--godot", default=None, help="Explicit Godot binary path")
    p_chk.add_argument("--timeout", type=int, default=25, help="Timeout seconds (default 25)")

    args = parser.parse_args()
    if args.self_test:
        return run_self_test(godot_override=args.godot)
    if args.command == "outline":
        return cmd_outline(args.file, filt=args.filter, max_funcs=args.max_funcs)
    if args.command == "view":
        return cmd_view(args.file, center_line=args.center_line, window=args.window)
    if args.command == "check":
        return cmd_check(args.file, godot_override=args.godot or getattr(args, "godot", None), timeout_sec=args.timeout)

    parser.print_help()
    return 0


if __name__ == "__main__":
    sys.exit(main())
