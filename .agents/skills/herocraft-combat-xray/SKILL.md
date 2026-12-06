---
name: herocraft-combat-xray
description: 2-stage 3D combat hitbox and reach X-Ray verification skill for HeroCraft (Godot 4.7.2). Runs headless Stage 1 numeric audit (all_moves.tsv + ranked.tsv) and Vulkan Forward+ Stage 2 orthographic 2-cut X-Ray overlays (A_hitcheck + B_limb_apex) exclusively for threshold-exceeding moves, reading Single-Source-of-Truth hitbox geometry directly from scripts/modules/combat/combat_hitbox_xray.gd.
---

# HeroCraft Combat X-Ray (Skill #1)

2-stage automated verification pipeline for 3D melee hitbox alignment (`phantom_m`) and hit-check timing synchronization (`dt_ms`).

## 1. Single-Source-of-Truth Contract
- **Authoritative module:** `scripts/modules/combat/combat_hitbox_xray.gd` (no `class_name`, no mutable `static var`).
- `scripts/fighter_base.gd` records the **actual executed hitbox shape** directly during `_perform_melee_check_origin`, `_perform_line_pierce`, `_perform_aoe_at`, and `jw_heavy_charge_homerun`, exposing `get_hitbox_xray_spec(mv, sp_mode)` and `get_last_executed_hitbox_spec()`.
- **Zero duplicated hitbox tables:** `tools/combat_xray/audit.gd` and `tools/combat_xray/overlay.gd` NEVER maintain private `_model()` or `SPHERE_MODES` copies.
- **4 native rendered shapes:** `capsule`, `sphere` (melee & AoE), `line`, and `disk`.
- **Fail-fast invariants (non-zero exit `1`):**
  - Missing/null required private field on player or `sd_rig` → `XRAY_FATAL_MISSING_PRIVATE: <field>` on `stderr`.
  - Unrecognized `_special_mode` or invalid spec → `XRAY_FATAL_INVALID_SPEC: ...` on `stderr`.

## 2. 2-Stage Workflow
1. **Stage 1 — Headless Numeric Audit (`tools/combat_xray/audit.gd`):**
   - Runs under `Godot --headless` across `3 bodies × 3 weapons × 9 input scenarios` (or filtered slice).
   - Outputs `all_moves.tsv` (full telemetry) and `ranked.tsv` (sorted worst-first by `phantom_m`, tie-break `|dt_ms|`).
2. **Threshold Filter (`exceeding_moves.tsv`):**
   - Selects ONLY moves where `phantom_m > $MaxPhantomM` (default `0.30m`) **OR** `|dt_ms| > $MaxDtMs` (default `150ms`).
3. **Stage 2 — Vulkan Forward+ 2-Cut X-Ray Overlay (`tools/combat_xray/overlay.gd`):**
   - Runs ONLY when `exceeding_moves.tsv` has `>= 1` row (and `-SkipStage2` is not set).
   - Uses `PROJECTION_ORTHOGONAL` + `physics_interpolation = false` + 2-pass deterministic replay to capture:
     - `A_hitcheck.png` — exact physics tick where the hit check executes.
     - `B_limb_apex.png` — tick where the striking limb/weapon reaches farthest forward.
   - Overlay legend: **Red volume** = actual combat hitbox, **Red vertical line** = `max hit dist` (target root limit), **Green dot** = striking limb now, **Cyan dot** = most-forward limb now, **Yellow dot + pole** = striking limb apex, **White ticks** = `0.5m` floor ruler.

## 3. CLI Usage (PowerShell 5.1)
```powershell
# Full 2-stage slice (recommended quick check on 1 body x weapon)
powershell -ExecutionPolicy Bypass -File tools/combat_xray/run_combat_xray.ps1 `
  -FilterBody body_balanced -FilterWeapon bare_fist

# Full 3x3 sweep with custom thresholds & output dir
powershell -ExecutionPolicy Bypass -File tools/combat_xray/run_combat_xray.ps1 `
  -FilterBody all -FilterWeapon all -MaxPhantomM 0.30 -MaxDtMs 150 `
  -OutDir C:\dev\emped_videos\combat_xray\manual_run

# Stage 1 numeric audit only (skip Vulkan Forward+ PNG capture)
powershell -ExecutionPolicy Bypass -File tools/combat_xray/run_combat_xray.ps1 `
  -FilterBody body_agile -FilterWeapon blade_sword -SkipStage2

# Fail-fast guard self-test (MUST exit 1 with XRAY_FATAL_MISSING_PRIVATE)
& "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe" `
  --headless --path C:\dev\emped --script tools/combat_xray/audit.gd -- --selftest-missing-private
```
Stage 2 can also be invoked directly with `--moves-tsv <path>` or `HEROCRAFT_XRAY_MOVES_FILTER` (TSV path or newline-separated `body\tweapon\tmove` rows).

## 4. `override.cfg` Isolation & Output Hygiene
- `run_combat_xray.ps1` ALWAYS isolates `user://` via a temporary **UTF-8 BOM-free** `override.cfg`:
  ```ini
  [application]
  config/use_custom_user_dir=true
  config/custom_user_dir_name="HeroCraft_xray_iso_<PID>"
  ```
- Seeds `%APPDATA%\HeroCraft_xray_iso_<PID>\emped_tutorial_done.flag` so the game boots directly into Lobby instead of the first-launch tutorial.
- Restores/removes `override.cfg` and deletes the temporary `%APPDATA%` directory inside `try { ... } finally { ... }` even on error or timeout.
- All outputs default to `C:\dev\emped_videos\combat_xray\<timestamp>` (NEVER inside `C:\dev\emped`).

## 5. Verification Checklist
- Inspect `ranked.tsv` and `exceeding_moves.tsv` before editing move reach or `impact_progress`.
- Visually inspect at least 1 generated `A_hitcheck.png` / `B_limb_apex.png` pair with `read_file` to verify shape, contact alignment, and limb timing before declaring a fix complete.
- Confirm `Test-Path C:\dev\emped\override.cfg` is `False` after any run.
