#!/usr/bin/env python3
"""Batch-optimize Godot texture .import files under assets/models/ for BC7/BC5 VRAM compression.

Rules applied strictly inside the [params] section of every importer="texture" .import file
under assets/models/ (all [remap], [deps], UID, path, and metadata lines are preserved untouched):
  - compress/mode=2               (VRAM Compressed: BC7/S3TC/BC5)
  - compress/high_quality=true
  - mipmaps/generate=true
  - process/size_limit=2048       for body textures (01_bodies, mannequin, body_, tripo_cartoon_v3 bodies)
  - process/size_limit=1024       for heads, wigs, props, accessories, modular parts
  - compress/normal_map=1         when filename contains "normal" or "_nrm" (case-insensitive)
  - compress/normal_map=0         for all non-normal textures

Also verifies:
  - 0 remaining compress/mode=0 texture .import files under assets/models/
  - Audits .glb.import / .gltf.import files for gltf/embedded_image_handling != 1
"""

from __future__ import annotations

import argparse
import pathlib
import sys
from typing import Dict, List, Tuple


REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
DEFAULT_MODELS_ROOT = REPO_ROOT / "assets" / "models"


def is_body_texture(rel_posix: str) -> bool:
    """Return True if the texture belongs to a fighter body/mannequin (2048px limit)."""
    low = rel_posix.lower()
    parts = low.split("/")
    filename = parts[-1]
    if "01_bodies" in parts:
        return True
    if "mannequin" in low:
        return True
    if "body_" in filename:
        return True
    if "tripo_cartoon_v3" in parts and ("body" in filename or "01_bodies" in parts):
        return True
    return False


def is_normal_map(filename: str) -> bool:
    """Return True if the texture filename denotes a normal map (BC5 RG encoding)."""
    low = filename.lower()
    return "normal" in low or "_nrm" in low


def get_importer(text: str) -> str:
    """Extract the importer="..." value from [remap]."""
    in_remap = False
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            in_remap = (s == "[remap]")
            continue
        if in_remap and s.startswith("importer="):
            return s.split("=", 1)[1].strip().strip('"')
    return ""


def update_params_section(text: str, updates: Dict[str, str]) -> Tuple[str, bool]:
    """Update or insert key=value entries strictly within [params], preserving all other sections."""
    newline = "\r\n" if "\r\n" in text else "\n"
    ends_with_newline = text.endswith("\n")
    lines = text.splitlines()

    params_start = None
    params_end = len(lines)
    for idx, line in enumerate(lines):
        s = line.strip()
        if s == "[params]":
            params_start = idx
            continue
        if params_start is not None and s.startswith("[") and s.endswith("]"):
            params_end = idx
            break

    if params_start is None:
        # Append a new [params] section only if absent
        new_lines = list(lines)
        if new_lines and new_lines[-1].strip() != "":
            new_lines.append("")
        new_lines.append("[params]")
        new_lines.append("")
        for k, v in updates.items():
            new_lines.append(f"{k}={v}")
        result = newline.join(new_lines) + (newline if ends_with_newline else "")
        return result, result != text

    new_lines = list(lines[: params_start + 1])
    seen_keys = set()
    section_body = lines[params_start + 1 : params_end]

    for line in section_body:
        stripped = line.strip()
        if "=" in stripped and not stripped.startswith(";"):
            key = stripped.split("=", 1)[0].strip()
            if key in updates:
                new_lines.append(f"{key}={updates[key]}")
                seen_keys.add(key)
                continue
        new_lines.append(line)

    # Insert any keys from updates that did not already exist in [params]
    missing_keys = [k for k in updates if k not in seen_keys]
    if missing_keys:
        # Insert before trailing blank lines of the [params] section
        insert_at = len(new_lines)
        while insert_at > params_start + 1 and new_lines[insert_at - 1].strip() == "":
            insert_at -= 1
        for offset, k in enumerate(missing_keys):
            new_lines.insert(insert_at + offset, f"{k}={updates[k]}")

    new_lines.extend(lines[params_end:])
    result = newline.join(new_lines) + (newline if ends_with_newline else "")
    return result, result != text


def extract_params(text: str) -> Dict[str, str]:
    """Read key=value entries from the [params] section."""
    params: Dict[str, str] = {}
    in_params = False
    for line in text.splitlines():
        s = line.strip()
        if s.startswith("[") and s.endswith("]"):
            in_params = (s == "[params]")
            continue
        if in_params and "=" in s and not s.startswith(";"):
            k, v = s.split("=", 1)
            params[k.strip()] = v.strip()
    return params


def audit_glb_imports(models_root: pathlib.Path) -> Tuple[int, Dict[str, int], List[Tuple[str, str]]]:
    """Audit .glb.import / .gltf.import files for gltf/embedded_image_handling != 1."""
    glb_files = sorted(
        p for p in models_root.rglob("*.import")
        if p.name.lower().endswith(".glb.import") or p.name.lower().endswith(".gltf.import")
    )
    breakdown: Dict[str, int] = {}
    non_extract: List[Tuple[str, str]] = []
    for p in glb_files:
        text = p.read_text(encoding="utf-8")
        params = extract_params(text)
        val = params.get("gltf/embedded_image_handling", "<missing>")
        breakdown[val] = breakdown.get(val, 0) + 1
        if val != "1":
            non_extract.append((p.relative_to(models_root).as_posix(), val))
    return len(glb_files), breakdown, non_extract


def main() -> int:
    parser = argparse.ArgumentParser(description="Optimize texture .import files under assets/models/ for BC7/BC5 VRAM compression.")
    parser.add_argument("--root", type=pathlib.Path, default=DEFAULT_MODELS_ROOT, help="Models root directory (default: assets/models)")
    parser.add_argument("--dry-run", action="store_true", help="Inspect and report without writing files")
    parser.add_argument("--check", action="store_true", help="Verify all texture .import files are already optimized (exit non-zero if not)")
    args = parser.parse_args()

    models_root: pathlib.Path = args.root.resolve()
    if not models_root.is_dir():
        print(f"ERROR: models root does not exist: {models_root}", file=sys.stderr)
        return 2

    all_imports = sorted(models_root.rglob("*.import"))
    total_tex = 0
    updated_count = 0
    unchanged_count = 0
    count_2048 = 0
    count_1024 = 0
    count_normal_1 = 0
    count_normal_0 = 0
    needs_update_paths: List[str] = []

    for imp_path in all_imports:
        text = imp_path.read_text(encoding="utf-8")
        if get_importer(text) != "texture":
            continue

        total_tex += 1
        rel_posix = imp_path.relative_to(models_root).as_posix()
        body_tex = is_body_texture(rel_posix)
        normal_tex = is_normal_map(imp_path.name)

        size_limit = "2048" if body_tex else "1024"
        normal_mode = "1" if normal_tex else "0"

        if body_tex:
            count_2048 += 1
        else:
            count_1024 += 1

        if normal_tex:
            count_normal_1 += 1
        else:
            count_normal_0 += 1

        updates = {
            "compress/mode": "2",
            "compress/high_quality": "true",
            "compress/normal_map": normal_mode,
            "mipmaps/generate": "true",
            "process/size_limit": size_limit,
        }

        new_text, changed = update_params_section(text, updates)
        if changed:
            updated_count += 1
            needs_update_paths.append(rel_posix)
            if not args.dry_run and not args.check:
                # Preserve original line endings verbatim via binary write
                imp_path.write_bytes(new_text.encode("utf-8"))
        else:
            unchanged_count += 1

    # Post-pass verification across all texture .import files
    remaining_mode_0: List[str] = []
    for imp_path in all_imports:
        text = imp_path.read_text(encoding="utf-8")
        if get_importer(text) != "texture":
            continue
        params = extract_params(text)
        if params.get("compress/mode") == "0":
            remaining_mode_0.append(imp_path.relative_to(models_root).as_posix())

    glb_total, glb_breakdown, glb_non_extract = audit_glb_imports(models_root)

    mode_label = "CHECK" if args.check else ("DRY_RUN" if args.dry_run else "APPLIED")
    print(f"TEXTURE_IMPORT_OPT mode={mode_label} root={models_root}")
    print(
        f"TEXTURE_SUMMARY total={total_tex} updated={updated_count} unchanged={unchanged_count} "
        f"size_2048={count_2048} size_1024={count_1024} normal_map_1={count_normal_1} normal_map_0={count_normal_0}"
    )
    print(f"REMAINING_COMPRESS_MODE_0={len(remaining_mode_0)}")
    for rel in remaining_mode_0:
        print(f"  MODE0: {rel}")

    print(
        f"GLB_AUDIT total={glb_total} embedded_image_handling_not_1={len(glb_non_extract)} "
        f"breakdown={glb_breakdown}"
    )
    for rel, val in glb_non_extract:
        print(f"  GLB_NON_EXTRACT: {rel} (gltf/embedded_image_handling={val})")

    if args.check and (updated_count > 0 or remaining_mode_0):
        print(f"CHECK_FAILED: {updated_count} file(s) need optimization", file=sys.stderr)
        return 1
    if not args.dry_run and not args.check and remaining_mode_0:
        print(f"VERIFY_FAILED: {len(remaining_mode_0)} texture .import file(s) still have compress/mode=0", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
