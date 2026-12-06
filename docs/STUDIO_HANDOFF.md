# EMPED Studio Handoff & Architecture Master State (Sessions 1 → 39)

> **2026-12-03 후속 사용자 지시 — 최우선 전투 품질 인수인계:** [공격 모션·피격 반응 계약 및 감사 결과](COMBAT_MOTION_HIT_REACTION_REVIEW.md)를 먼저 읽는다. 사용자를 대신해 공격자/피해자의 실제 접촉·반응·회복을 전수 검수하고 증거를 남긴다. 현재 `bbfcad0`에서 일부 테스트 PASS와 별개로 공중 kneel·발/소켓·니킥 의미 불일치 및 시각 검수 gate 공백을 재현했다. **문서 기록 완료 / 런타임 수정·전수 검수 미완료.** 아래 역사적 baseline 수치를 현재 품질 완료 증거로 재사용하지 않는다.

> **Purpose:** Complete workstation migration & Director handoff document so any new Antigravity session (e.g., on an office PC with Remote Control enabled) resumes with 100% of our accumulated project history, architectural decisions, asset inventory, QA benchmarks, and next-step priorities.
> **Baseline Commit (`origin/main`):** `ecd51e2` (WebGL2 Deploy `3660fcf`)
> **Engine:** Godot `4.7.2-stable` (`Forward+` on PC D3D12/Vulkan, `gl_compatibility` on WebGL2)

---

## 1. Strategic Decision Log
- **Engine Direction (Locked):** Stay on **Godot 4.7.2 (Route A Studio Pipeline)** rather than restarting from zero in Unity.
  - *Why:* Proven via locked-camera Before/After showcase (`c60c9cd` → `ecd51e2`) that Godot 4.7 runs 4P awakened combat at `6.799 ms` with instant WebGL2 browser play and fast 3-second headless AI QA iteration.
  - *Honest Visual Assessment (Current Limit vs Next Leap):* In quarter-view combat, arenas, lighting, BladeTrail3D ribbons, and awakenings read well; however, in close-up gallery views, the code-resculpted `base_fighter.glb` + 2D face sticker overlay still shows procedural 3D limits (cylindrical limb proportions, identical idle silhouette, `#03 Gravity Hammer` overlapping `#19 Kaido` color/silhouette). **The next true visual leap requires real external 3D character meshes (`VRoid Studio` `.vrm`/`.glb` — `J_Bip_C_*` bones are already mapped in `sd_character_rig.gd` — or `Blender`/`Tripo3D`/`Meshy` rigged GLBs) rather than further Python primitive sculpting.**
- **Game Vision & IP Roadmap (User & Co-founder Alignment):**
  - Core feel: GetAmped × Lost Saga hybrid combat + high-impact crossover brawler roster.
  - Long-term retention focus: **PVE Division** (Story Chapters, Endless Tower, Roguelite 3-choice buffs, Boss Stagger/Phase 2) + **Progression/Enhancement/BM Division** (`+0→+10` no-destroy pity upgrade that applies in PVE while remaining **1.0× Fair Play neutralized in PVP**).
  - **IP Risk Notice:** Current roster uses anime/LoL homage names and designs suitable only for private/friends prototype testing. Before any public marketing, Steam/mobile release, or real monetization (BM), replace characters/names/assets with original EMPED IP designs.

---

## 2. Completed Production Milestones (Sessions 1 → 39)

| Phase | Sessions | Key Deliverables |
|---|---|---|
| **Foundation & Core** | `1`–`13` | 53-bone humanoid base rig + 46 clips (`docs/BASE_MODEL_SPEC.md`), 13 CC0 audio assets (`docs/AUDIO_ASSET_SPEC.md`, `bgm_manager.gd`), Shonen HUD/Lobby (`ui_shonen_theme.gd`), 3-Wave Boss AI (`enemy_ai.gd`), Online Relay Multiplayer (`relay_server/server.mjs`, `net_manager.gd`, `remote_player.gd`), GetAmped 13 P0 combat/MP/Z-aim/guard/ukemi fixes (`docs/GETAMPED_COMBAT_AUDIT.md`), `docs/character_bible/` & `docs/refs/`. |
| **PVE & Economy Divisions** | `14`–`16` | `pve_manager.gd` + `tests/verify_pve.gd` (17/17 PASS: 4 story chapters, Endless Tower, 18 roguelite buff cards, S/A/B/C rank) and `progression_manager.gd` + `tests/verify_progression.gd` (82/82 PASS: persistent `user://emped_profile.json`, `+0→+10` pity upgrade, PVP Fair Play, 4 daily missions). |
| **Playtest Polish & Perf** | `17`–`24` | 60-screen UI layout QA (`test_ui_layout.gd`), 19-accessory combo buffer fix, authentic Lee Sin `Q1→mark→Q2` / `E slow` / `R knockback`, anti-glare translucent Susanoo shader, dash 180° reversal & 0.10s grace window fix, dedicated Optimization Team (`verify_performance.gd`, arena/VFX/awakening pooling & WebGL2 warmup). |
| **Full-Body Motion & Living Awakenings** | `25`–`28` | `combat_motion_choreographer.gd` (14 martial arts procedural overlays, 6 directional hit reactions, limb/weapon-tip VFX sockets), Kurama rebuilt into articulated 4-leg 3-joint quadruped gallop + 3-segment spine + opening jaw + mouth Bijuu-dama, all 20 awakenings state-animated, 247 basic move slots audited with 0 consecutive repeats. |
| **Studio Visual Overhaul — Pilot + Pipeline** | `29`–`33` | 25 painterly textures (`assets/textures/{vfx,arena,char}/`), first 5 sculpted `.glb` weapons, **CC0 Quaternius UAL2 43-clip MoCap pack** (`assets/models/animations/combat_ual2.glb`, 53/53 bone match → 89 total clips!), Cel-Shading v2 (`toon_character.gdshader` + `toon_outline.gdshader`), Sky Colosseum travertine overhaul, PC `Forward+` unlock (4× MSAA, SSAO, HDR bloom), `BladeTrail3D` spline weapon ribbons, anime impact frames, directional camera punch & FOV kick (`docs/VISUAL_ASSET_PACK_SPEC.md`). |
| **Full 19-Hero Studio Completion** | `34`–`39` | **`base_fighter.glb` resculpted** (removed 84 robotic dummy shells → continuous smooth `7,480 tris` shonen anime body, V-line jaw, continuous full-body UVs, 100% 53-bone/89-clip compatible), **all 19/19 bespoke 512×512 anime faces** (`20` PNGs), **all 18 beveled 3D `.glb` weapons/helmets/pauldrons** (`docs/FULL_19_ROSTER_ASSET_SPEC.md`), **Neon Tower Rooftop** cyberpunk skyline overhaul + fluttering wind banners (`arena_banner_wind.gdshader`) + Lobby 3D podium lighting, **all 20 awakenings** upgraded with swirling flame/spirit noise shaders, full 19-hero + 2-arena + 6-awakening GPU eye-audit & polish, refreshed `docs/images/` & `README.md`. |

---

## 3. Verified Baseline Metrics (`ecd51e2`, 8 / 8 QA Suites `EXIT=0`)
- `tests/compile_shaders.gd` — **24 shaders**, 0 errors (`gl_compatibility`)
- `tests/verify_rig_and_basics.gd` — `accs=19`, `acc_meshes=986`, `awk_meshes=1676`, `basic_vfx_checks=114`, `motion_slots=247`, `hit_react_types=6`
- `tests/verify_combat.gd` — **55 passed, 0 failed**
- `tests/test_ui_layout.gd` — **60 screens checked, 0 violations**
- `tests/verify_multiplayer.gd` — **23 passed, 0 failed**
- `tests/verify_pve.gd` — **17 passed, 0 failed**
- `tests/verify_progression.gd` — **82 passed, 0 failed**
- `tests/verify_performance.gd` — `boot_ms=1234.38`, `ffa4p_awakened_120f_avg_ms=6.799`, `p95=9.783ms`, `ui_process_60f_ms=0.146`, `obj_delta=0`, `omni=0`

---

## 4. Live URLs & Infrastructure
- **Primary GitHub Repo:** `https://github.com/emped-team/emped` (`origin/main`)
- **Official Portal & Web Preview (Sole Deploy Target):** https://emped-team.github.io/emped/ (`emped-team/emped:gh-pages`) · Studio Board: https://emped-team.github.io/emped/studio/
- **Windows PC Native Releases:** https://github.com/emped-team/emped/releases/latest
- **Public Online Relay Server:** `wss://emped-relay.onrender.com` (`relay_server/server.mjs`)

---

## 5. Office PC Migration & Antigravity Remote Control Checklist
1. Install **Antigravity 2.0**, **Git** (authenticated to `emped-team/emped`), **Godot `4.7.2-stable`** (+ Web Export Templates), **Node.js LTS**, and **Python 3.12** (`pip install pillow numpy`).
2. Clone outside OneDrive:
   ```powershell
   mkdir C:\dev
   cd C:\dev
   git clone https://github.com/emped-team/emped.git
   ```
3. Open **`C:\dev\emped`** directly as the Antigravity project root (auto-loads `.agents/rules/emped_design_context.md` and `.agents/rules/emped_studio_director.md`!).
4. Enable **Antigravity Settings → App Settings**: `Enable Remote Control = ON`, `Keep computer awake = ON`, `Run in background = ON`, plus Windows Power Plan `Sleep = Never`.
5. Control remotely anytime from mobile or laptop browser at **https://antigravity.google.com**.

---

## 6. Recommended Next Production Roadmap (When Ready)
1. **PVE Expansion & Replayability:** Dedicated 3rd/4th PVE Raid Arenas (Onigashima Roof / Valley of the End), named multi-phase Raid Boss encounters with telegraphed AoE patterns & co-op 2P–4P online PVE mode.
2. **Combat Feel & Audio Impact:** Per-character iconic attack SFX layers & dramatic awakening cut-in portraits using the new 19-hero GPU renders.
3. **Multiplayer & Social Polish:** Online ranked/ELO leaderboard, quick-match queue, spectator mode, and WebRTC/low-latency relay interpolation tuning.
4. **Live-Ops & Progression Depth:** Weapon skin unlocks, title/emblem cosmetics, weekly Endless Tower challenges, and cloud profile export/import code.

---

## 7. Official P1 Post-Release Backlog (`2026-12-06` Claude Cross-Check)

> **Synced With:** `site/data/roadmap.json` (`/studio/#roadmap` 공식 P1 백로그 보드). 배포 직후 최우선 착수 대상으로 등록된 Claude 크로스체크 실결함 4건입니다.

| ID | 우선순위 | 모듈 / 영역 | 공식 백로그 항목 | 상태 |
| :---: | :---: | :--- | :--- | :---: |
| `P1-01` | **P1** | 넷코드 · 마이페이지 (`scripts/main.gd`, `scripts/ui/my_page_panel.gd`) | **온라인 상대 화면 마이페이지 외형 미동기화** — 멀티플레이 상대 클라이언트에서 마이페이지 커스텀 외형(체형·파츠·가발·컬러)이 실시간 동기화되지 않는 현상 | `OPEN` |
| `P1-02` | **P1** | 전투코어 · 모션 (`scripts/fighter_base.gd`, `scripts/rig/combat_motion_choreographer.gd`) | **공격 첫 프레임 `0.3~0.68m` 순간이동 / 발미끄러짐** — 지상 공격 시동 첫 프레임에서 루트 위치가 `0.3~0.68m` 급격히 점프하거나 지지발이 미끄러지는 현상 | `OPEN` |
| `P1-03` | **P1** | 기술/콤보 · 리깅 (`scripts/modules/moves/`, `scripts/rig/combat_motion_choreographer.gd`) | **글러브 `X`홀드 손/발 불일치** — 글러브 무기 장착 상태에서 강공격(`X`) 차지 홀드 시 모션/히트 판정의 손·발 부위가 일치하지 않는 현상 | `OPEN` |
| `P1-04` | **P1** | 기술/콤보 · 체형 모션 (`scripts/jungwon_combo_profile.gd`, `scripts/rig/combat_motion_choreographer.gd`) | **날렵이 `C2→CX` / 뚱이 `VXC·X1·XH` 모션 이음새** — 날렵이 `C2→CX` 파생과 뚱이 `VXC·X1·XH` 전이 구간에서 포즈 연결 끊김·스냅이 발생하는 현상 | `OPEN` |
