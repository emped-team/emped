# HeroCraft RFC-006 VFX Trials — Provenance, License Audit & Staging Ledger

> **Audit Date:** 2026-12-06  
> **Scope:** RFC-006 Tasks 1 & 2.1 — Commercial-friendly Godot 4 free VFX pilot evaluation (`Burnt Fish Lite` + `Obssidian Free`) & `CC0 1.0` motion audit on `avatar_v3`.  
> **Repository Visibility Gate:** `https://github.com/emped-team/emped` is currently **PUBLIC** (`private: false`).

## Public-Repository License Compliance Decision (CRITICAL)

Both evaluated itch.io packs grant **free commercial and non-commercial game use**, free modification, and shipping inside **compiled/exported builds** (`.pck` / `.exe`), **without** requiring attribution. However, **BOTH internal `LICENSE.txt` files explicitly prohibit publishing their source/asset files (original or modified) in a public repository**:

| Pack | Author | Source Page | Archive Filename | Zip Size | Zip SHA-256 | Commercial Game / Exported Build | Public Git Repo Inclusion | Staging Path (Outside Repo) |
| :--- | :--- | :--- | :--- | ---: | :--- | :---: | :---: | :--- |
| **Anime Slash & Impact VFX Lite (v1.3.3)** | Burnt Fish Games | https://burnt-fish.itch.io/anime-hit-impact-vfx-lite | `anime_slash_impact_vfx_lite_v1.3.3.zip` (`upload_id=21139915`) | 340,206 B | `f0aa0d55637b6d471c3767a4b23890de819c2c640801359866a9883ca4ff9486` | **ALLOWED** (unlimited projects, compiled builds, video/stills) | **PROHIBITED** (`LICENSE.txt` L24–27: *"Publish the Assets in a public repository..."*) | `C:\dev\emped_videos\rfc006_staging\sanitized\burnt_fish_lite\` |
| **Obssidian — Free Combat VFX (v1.0.0)** | Obssidian Art | https://obssidian-art.itch.io/five-original-3d-attacks-free-for-your-next-godot-game | `Obssidian_FreeCombatVFX_Godot_3D.zip` (`upload_id=19604312`) | 21,195 B | `2946f546f7e04b735681e75e3b89fa45121a1e8f827bf3f4687091b3d13367ad` | **ALLOWED** (unlimited personal/commercial end products, private team sharing) | **PROHIBITED** (`LICENSE.txt` L17: *"Do not publish their source in a public repository."*) | `C:\dev\emped_videos\rfc006_staging\sanitized\obssidian_free\` |

### Policy Action Taken
1. **Zero restricted files committed or copied into `C:\dev\emped\assets\vfx_trials\`:** All raw archives and sanitized staging assets reside strictly outside the Git repository under `C:\dev\emped_videos\rfc006_staging\`.
2. **Runtime Pilot Bridge (`scripts/modules/vfx/vfx_rfc006_pilot.gd`):** Opt-in only (`VfxQualityFlags.ENABLE_RFC006_TRIAL_VFX = false` by default). Loads sanitized staging assets dynamically from `C:/dev/emped_videos/rfc006_staging/sanitized/` (or from a private/gitignored local overlay if present) without bundling restricted third-party source files in the public repository.
3. **Production Path Options for CEO:**
   - **Option 1 (Recommended before shipping paid/itch.io VFX):** Convert `emped-team/emped` to a **private** repository (both licenses allow private team/contractor sharing and compiled `.exe`/`.pck` shipping).
   - **Option 2 (Keep repo public):** Add `assets/vfx_trials/burnt_fish_lite/` and `assets/vfx_trials/obssidian_free/` to `.gitignore` and fetch/unpack them during local Windows PC build packaging only (never committed to Git).
   - **Option 3 (Public-safe clean-room):** Keep only clean-room HeroCraft shaders/meshes in the public repo and never track non-CC0 third-party source packs.

## Excluded Sources Confirmed Absent (`0` Files)
- `Bandai-Namco` — NOT downloaded, NOT imported.
- `Ubisoft LaFAN1` — NOT downloaded, NOT imported.
- `Kevin Iglesias Free` — NOT downloaded, NOT imported.

## Guard A & Guard B Audit Summary (Sanitized Staging)
- **Guard A (Non-Neon 3-Band Cel Palette):**
  - Replaced Obssidian's raw `#ae57fc` (neon violet) and `#55baff`–`#c4f1ff` (neon cyan) tones and clamped raw `EMISSION` multipliers (previously up to `6.24x` in `filament.gdshader` and `3.10x` in `flame.gdshader`) down to `<= 1.35x` with crisp 3-band cel quantization (`#FAF8F4` Warm Ivory, `#F59E0B` Warm Gold, `#E5392D` Vermilion, `#60A5FA` Crisp Steel-Blue).
  - Parameterized Burnt Fish Lite's 3-band cel colors (`core_color`, `mid_color`, `edge_color`) and clamped `emission_energy <= 1.45`.
  - Replaced Obssidian `sprite.gdshader` raw `POSITION` clip-space override with portable `skip_vertex_transform` view-space billboarding for parity across Vulkan, D3D12, and OpenGL3 (`gl_compatibility`).
- **Guard B (VRAM BC7 Compression & Zero `RGB8` Warnings):**
  - Burnt Fish Lite's 4 RGBA8 PNGs (`slash_arc_mask.png`, `slash_erosion_noise.png`, `vfx_erosion_noise.png`, `vfx_hit_star_4x4.png`) re-imported under Godot 4.7.2 with `compress/mode=2` (`VRAM Compressed` -> `BC7` `.bptc.ctex`) and `compress/high_quality=true` (`2.00 MB` total BC7 VRAM vs `~10.67 MB` uncompressed mipmapped RGBA8; `0` `RGB8 -> RGBA8` warnings).
  - Obssidian Free uses `0` image textures (`100%` procedural `SurfaceTool` meshes + procedural GLSL shaders).
