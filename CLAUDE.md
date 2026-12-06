# HeroCraft (`BioForge`) — Agent Engineering Manual (`CLAUDE.md`)

Windows PC Native (`Godot 4.7.2-stable`, `Forward+` / Vulkan, Jolt 3D Physics) 3D quarter-view brawler (`C:\dev\emped`).

## 1. Core Architecture & Non-Negotiable Constitutions
- **Single-Fighter Pure Action (`1100_P0`):** Players assemble 1 fighter in Lobby/MyPage (**3-Body** `body_agile` / `body_balanced` / `body_heavy` × **Modular 3D Avatar v3** × **Shared Weapon** `bare_fist` / `boxing_gloves` / `blade_sword` × Skill Tomes) and play pure `Z·X·C·V` + Arrow Keys combat. NEVER reintroduce in-match character/squad tag-swap (`F1~F4` / `1~4`).
- **Zero 3rd-Party IP:** Never introduce external anime/game character, move, or prop names into new code, assets, or docs.
- **Explicit `Z` Lock-On & 75° Aim Cone:** Normal attacks obey manual facing (`MICRO_LOCK_COS_LIMIT = 0.793353`); only holding `Z` locks on.
- **Windows PC Native First:** Polygon budget `15k–45k` tris (cap `65k`), GLB `<= 15 MB`, `2K` textures allowed. No neon/over-bloom VFX; hit sparks stay contact-localized (`0.18–0.34m`).

## 2. Phase C Thin-Router & 12-Module Ownership
Keep monoliths (`scripts/fighter_base.gd`, `scripts/sd_character_rig.gd`, `scripts/ui.gd`) as **Thin Forwarders**. Put new logic in `scripts/modules/` leaf modules (**NO `class_name`**, **NO mutable `static var`**, zero cyclic references):
- `scripts/modules/combat/` — `combat_aim_targeting.gd`, `fighter_emote_controller.gd`, `combat_hitbox_xray.gd`
- `scripts/modules/moves/` — `mypage_skill_executor.gd` *(Co-founder Jungwon priority zone)*
- `scripts/modules/hit_reaction/` — `combat_projectile_spawner.gd`
- `scripts/modules/vfx/` — `combat_reach_vfx.gd`
- `scripts/modules/avatar/` — `shared_weapon_mesh_builder.gd`, `rig_leg_ik_solver.gd` *(Co-founder Jungwon priority zone)*
- `scripts/modules/ui_panels/` — `command_guide_builder.gd`, `combo_lab_hud_panel.gd`

See [docs/jungwon/MODULE_OWNERSHIP_GUIDE.md](docs/jungwon/MODULE_OWNERSHIP_GUIDE.md) for the complete 0-conflict ownership matrix and protected co-founder paths. Never merge or base work on `test-unified-strinova-rebuild`.

## 3. Essential Tooling & Guardrails
- **0-Token Godot ACI Inspector (`tools/gd_aci_inspector.py`):** Never read huge `.gd` files in full. Use:
  ```powershell
  $env:PYTHONDONTWRITEBYTECODE='1'
  py tools/gd_aci_inspector.py outline scripts/fighter_base.gd --filter <keyword>
  py tools/gd_aci_inspector.py view scripts/fighter_base.gd <line> --window 100
  py tools/gd_aci_inspector.py check <modified_file.gd>
  ```
- **Documentation Integrity (`tools/doc_guardian.py`):** NEVER create unregistered `.md` files under `docs/`. Update existing registered docs or register in `docs/DOCS_REGISTRY.md` and pass `py tools/doc_guardian.py` (`DOC_GUARDIAN_PASS`).
- **PowerShell 5.1 Syntax:** Never chain commands with `&&`. Use `;` and check `$LASTEXITCODE`. Always set `$env:PYTHONDONTWRITEBYTECODE='1'` before running `py`.
- **`override.cfg` `user://` Isolation Rule:** Any automated Godot test/harness that boots `main.tscn` MUST isolate `user://` by writing a temporary **UTF-8 BOM-free** `override.cfg` (`config/use_custom_user_dir=true`, `config/custom_user_dir_name="HeroCraft_<tool>_iso_<PID>"`), seeding `emped_tutorial_done.flag` in `%APPDATA%\<dir>`, and ALWAYS deleting `override.cfg` + the isolated directory in `try { ... } finally { ... }`. Store heavy captures/renders outside the repo under `C:\dev\emped_videos\`.

## 4. Registered Agent Skills (`.agents/skills/`)
- **`herocraft-combat-xray`** ([.agents/skills/herocraft-combat-xray/SKILL.md](.agents/skills/herocraft-combat-xray/SKILL.md)) — **Skill #1:** 2-stage 3D Combat Hitbox & Reach X-Ray (`tools/combat_xray/run_combat_xray.ps1`: Stage 1 headless `audit.gd` → `all_moves.tsv` & `ranked.tsv`, Stage 2 Vulkan Forward+ `overlay.gd` 2-cut PNGs only for moves exceeding `phantom_m > 0.30m` or `|dt_ms| > 150ms`).
- **Godot 4.7 Core Skills (7):** `godot-gdscript`, `godot-gdscript-patterns`, `godot-3d-essentials`, `godot-shaders`, `godot-animation`, `godot-physics`, `godot-gdscript-headless-testing`.
- **Combat Motion Review Contract:** Always follow [docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md](docs/COMBAT_MOTION_HIT_REACTION_REVIEW.md) when modifying or auditing attacks, hit reactions, or animation sync.

## 5. Verification Gates
- Fast per-file syntax check: `py tools/gd_aci_inspector.py check <file.gd>`
- Combat X-Ray slice: `powershell -ExecutionPolicy Bypass -File tools/combat_xray/run_combat_xray.ps1 -FilterBody body_balanced -FilterWeapon bare_fist`
- Full QA suite: `powershell -ExecutionPolicy Bypass -File tools/run_qa_parallel.ps1` + `py tools/doc_guardian.py`
