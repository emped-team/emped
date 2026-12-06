---
name: emped-agent-team
description: >-
  EMPED 5-specialist multi-agent team playbook (Researcher, VFX/Shader Artist,
  Lobby/HUD UI Engineer, Combat/Rig/Net Engineer, QA/Release Engineer). Use
  whenever planning or executing multi-file EMPED sprints (Lobby overhaul,
  anime/MOBA VFX upgrades, new accessories/stages, or release verification) to
  define strict file ownership and run parallel subagents cleanly.
---

# EMPED Studio 5-Agent Team Architecture

When working on medium-to-large EMPED features, split work across **5 specialist roles** with **strict non-overlapping file ownership** so parallel agents never clobber each other's edits.

## 1. Team Roster & File Ownership Matrix

| Role (`TypeName`) | Korean Title | Owned Files (Exclusive Write Scope) | Core Mandate |
| :--- | :--- | :--- | :--- |
| **`emped-researcher`** | 자료조사 · 레퍼런스 팀 | *(Read-only + MCP/Aside)* | Inspect GetAmped, LoL, One Piece, Naruto Ultimate Ninja Storm references via Aside/Web; audit codebase and output exact line-level handoff specs. |
| **`emped-vfx-artist`** | VFX · 쉐이더 · 배경 팀 | `shaders/*.gdshader`, `scripts/vfx_helper.gd`, `scripts/arena_builder.gd`, `scripts/camera_rig.gd`, `tests/compile_shaders.gd` | Author WebGL2-safe custom `.gdshader`s, Storm Impact Frames, Haki ink lightning, LoL polar ground telegraphs, cel smoke, and arena lighting/atmosphere. |
| **`emped-lobby-ui`** | 로비 · 대기방 · HUD 팀 | `scripts/ui.gd`, `scripts/lobby_*.gd`, `tests/test_ui_layout.gd` | Build full-screen GetAmped Lobby, RED/BLUE Waiting Room, 3D My Room turnaround (`SubViewport`), Storm-style angled HUD, and verify 0 off-screen overflows. |
| **`emped-combat-eng`** | 전투 · 캐릭터 · 넷코드 팀 | `scripts/character_style_data.gd`, `scripts/sd_character_rig.gd`, `scripts/fighter_base.gd`, `scripts/player.gd`, `scripts/remote_player.gd`, `scripts/enemy_ai.gd`, `scripts/main.gd`, `scripts/net_manager.gd`, `tests/verify_combat.gd` | Maintain authentic GetAmped/Lost Saga combat feel, accessories (`1~0`), Freeze/status mechanics, AI, and host-authoritative netcode. |
| **`emped-qa-release`** | QA 검증 · 빌드 배포 팀 | `build/*`, `export_presets.cfg` *(verification & export)* | Run all 4 headless test suites, export Web HTML5 + Windows release, push `emped-team/emped:gh-pages`, and launch desktop EXE visibly. |

## 2. Standard 3-Stage Sprint Pipeline

1. **Stage 1 — Research & Spec (`emped-researcher`)**:
   - Read [Visual & VFX Reference Bible](./references/visual_bible.md).
   - Inspect live visuals (via Aside Browser when available) + target EMPED scripts.
   - Output exact integration hooks (function signatures, signal contracts, line ranges) before anyone edits code.
2. **Stage 2 — Parallel Implementation (`emped-vfx-artist` + `emped-lobby-ui` + `emped-combat-eng`)**:
   - Launch independent specialists **in parallel** using `invoke_subagent` (or `/teamwork` swarm when the user invokes `/teamwork`).
   - Respect file ownership strictly: e.g., `emped-vfx-artist` builds `shaders/` + `vfx_helper.gd` APIs while `emped-lobby-ui` builds `ui.gd` screens simultaneously; `emped-combat-eng` wires triggers cleanly afterward (or on agreed signatures).
3. **Stage 3 — Verification & Deployment (`emped-qa-release`)**:
   - All 4 suites MUST exit `0`:
     1. `tests/compile_shaders.gd`
     2. `tests/verify_combat.gd`
     3. `tests/test_ui_layout.gd`
     4. `tests/verify_multiplayer.gd` (with temporary `node relay_server/server.mjs`)
   - Commit to `main`, export Web HTML5 (`build/.gdignore` preserved!), deploy to `emped-team/emped:gh-pages` (sole deployment target), and launch `실행_EMPED.bat` via `explorer.exe`.

## 3. Non-Negotiable Technical Guardrails
- **WebGL2 Compatibility**: Every shader must work under `gl_compatibility` (no Vulkan-only features; never write `ALPHA =` in opaque character shaders — use screen-door `discard`).
- **PowerShell 5.1**: Never chain commands with `&&`; use `;` and verify `$LASTEXITCODE`.
- **Clean-Room Rule**: Extract design principles, shaders, and layouts from references; never copy third-party copyrighted assets or binaries.

