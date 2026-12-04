#!/usr/bin/env python3
"""
BioForge x HeroCraft — 100% Commercial-Legal Motion Retargeting Pipeline (Wave 3.3B)
Retargets:
  Source A: KayKit Character Animations (CC0-1.0, sketchpunklabs/kaykit_char) -> 90 clips
            (Preserved untouched by default unless --rebuild-kaykit is passed)
  Source B: CMU Motion Capture BVH (Tier B Commercial-Unlimited, una-dinosauria/cmu-mocap)
            -> 65 martial/taekwondo/karate/brawler/hit-reaction clips (30 legacy preserved + 35 new)
  Source C: External Commercial-Legal Combat & Hit-Reaction Mocap -> 45 clips:
            - C1: Mesh2Motion Human Library (Tier A CC0-1.0, Mesh2Motion/mesh2motion-app) -> 27 clips
            - C2: ACCAD Open Motion Vicon Mocap (Tier B CC BY 3.0, Ohio State Univ.) -> 18 clips
Onto:
  assets/models/base_fighter.glb (53-bone Rig/Skeleton3D:DEF-* hierarchy)
Guarantees:
  - Strict In-Place Horizontal Lock: max_xz_drift == 0.0000m across all frames
  - Algebraic FK Foot Grounding Calibration (planted feet stay grounded; jump/kneel/fall Y preserved)
Outputs:
  assets/models/animations/emped_cmu_martial.tres
  assets/models/animations/emped_external_cc0_combat.tres
  (optional --rebuild-kaykit: assets/models/animations/emped_kaykit_cc0.tres)
"""

from __future__ import annotations

import argparse
import json
import math
import os
import shutil
import struct
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path
from typing import Callable, Dict, List, Optional, Tuple

import numpy as np

# ---------------------------------------------------------------------------
# Paths & Remote Sources (100% Commercial-Legal: CC0, CMU Public, ACCAD CC BY 3.0)
# All raw downloads & intermediate caches stay strictly in %TEMP% outside repo!
# ---------------------------------------------------------------------------
REPO_ROOT = Path(__file__).resolve().parent.parent
BASE_GLB_PATH = REPO_ROOT / "assets" / "models" / "base_fighter.glb"
ANIM_OUT_DIR = REPO_ROOT / "assets" / "models" / "animations"
KAYKIT_OUT_PATH = ANIM_OUT_DIR / "emped_kaykit_cc0.tres"
CMU_OUT_PATH = ANIM_OUT_DIR / "emped_cmu_martial.tres"
EXTERNAL_OUT_PATH = ANIM_OUT_DIR / "emped_external_cc0_combat.tres"

TEMP_BASE = Path(os.environ.get("TEMP", tempfile.gettempdir()))
KAYKIT_CACHE_DIR = TEMP_BASE / "emped_motion_audit" / "kaykit_raw"
CMU_CACHE_DIR = TEMP_BASE / "emped_w12_motion" / "cmu_raw"
EXTERNAL_CACHE_DIR = TEMP_BASE / "emped_w33b_external"
M2M_RAW_DIR = EXTERNAL_CACHE_DIR / "m2m_raw"
M2M_UNPACKED_DIR = EXTERNAL_CACHE_DIR / "m2m_unpacked"
ACCAD_CACHE_DIR = EXTERNAL_CACHE_DIR / "accad"

KAYKIT_BASE_URL = "https://raw.githubusercontent.com/sketchpunklabs/kaykit_char/main/res/anim/"
KAYKIT_FILES = [
    "Med_CombatMelee.glb",
    "Med_CombatRanged.glb",
    "Med_MovementAdvanced.glb",
    "Med_MovementBasic.glb",
    "Med_General.glb",
    "Med_Special.glb",
]

KAYKIT_LOOP_CLIPS = {
    "Crawling",
    "Crouching",
    "Idle_A",
    "Idle_B",
    "Jump_Idle",
    "Melee_2H_Idle",
    "Melee_Blocking",
    "Melee_Unarmed_Idle",
    "Ranged_1H_Aiming",
    "Ranged_2H_Aiming",
    "Ranged_Bow_Aiming_Idle",
    "Ranged_Bow_Idle",
    "Running_A",
    "Running_B",
    "Running_HoldingBow",
    "Running_HoldingRifle",
    "Running_Strafe_Left",
    "Running_Strafe_Right",
    "Skeletons_Idle",
    "Skeletons_Walking",
    "Sneaking",
    "Walking_A",
    "Walking_B",
    "Walking_Backwards",
    "Walking_C",
}

CMU_BASE_URL = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/"

# Curated commercial-legal CMU combat, Taekwondo, Karate, Brawler, Boxing & Hit-Reaction clips (65 total)
# Format: (subject, filename, clip_name, mode, window_sec, yaw_mode, search_bounds_sec)
# mode: "kick" | "combat" | "acro" | "fall"
# yaw_mode: "kick_dir" | "torso_avg" | "torso_start"
CMUClipSpec = Tuple[str, str, str, str, float, str, Optional[Tuple[float, float]]]

CMU_CURATED_CLIPS: List[CMUClipSpec] = [
    # --- Legacy 30 clips (100% preserved names & behavior for zero regression) ---
    ("135", "135_04.bvh", "karate_front_kick", "kick", 1.25, "kick_dir", None),
    ("135", "135_07.bvh", "karate_roundhouse_kick", "kick", 1.30, "kick_dir", None),
    ("135", "135_11.bvh", "karate_side_kick", "kick", 1.30, "kick_dir", None),
    ("135", "135_09.bvh", "karate_lunge_punch", "combat", 1.35, "torso_avg", None),
    ("135", "135_10.bvh", "karate_knifehand_strike", "combat", 1.35, "torso_avg", None),
    ("135", "135_05.bvh", "karate_low_block", "combat", 1.35, "torso_avg", None),
    ("135", "135_02.bvh", "karate_elbow_combo", "combat", 1.45, "torso_avg", None),
    ("135", "135_01.bvh", "karate_kata_finisher", "combat", 1.50, "torso_avg", None),
    ("135", "135_06.bvh", "karate_heian_combo", "combat", 1.45, "torso_avg", None),
    ("144", "144_05.bvh", "kick_front_right", "kick", 1.25, "kick_dir", None),
    ("144", "144_09.bvh", "kick_front_left", "kick", 1.25, "kick_dir", None),
    ("143", "143_24.bvh", "brawler_heavy_kick", "kick", 1.25, "kick_dir", None),
    ("141", "141_14.bvh", "combo_punch_and_kick", "kick", 1.40, "kick_dir", None),
    ("002", "02_05.bvh", "martial_punch_strike", "combat", 1.25, "torso_avg", None),
    ("002", "02_07.bvh", "swordplay_slash_a", "combat", 1.40, "torso_avg", None),
    ("002", "02_08.bvh", "swordplay_slash_b", "combat", 1.40, "torso_avg", None),
    ("002", "02_09.bvh", "swordplay_slash_c", "combat", 1.40, "torso_avg", None),
    ("013", "13_17.bvh", "boxing_combo_a", "combat", 1.40, "torso_avg", None),
    ("013", "13_18.bvh", "boxing_combo_b", "combat", 1.40, "torso_avg", None),
    ("014", "14_01.bvh", "boxing_sparring_a", "combat", 1.45, "torso_avg", None),
    ("014", "14_02.bvh", "boxing_sparring_b", "combat", 1.45, "torso_avg", None),
    ("014", "14_03.bvh", "boxing_sparring_c", "combat", 1.45, "torso_avg", None),
    ("015", "15_13.bvh", "boxing_jab_cross", "combat", 1.40, "torso_avg", None),
    ("017", "17_10.bvh", "boxing_hook_upper", "combat", 1.40, "torso_avg", None),
    ("144", "144_13.bvh", "punch_left_combo", "combat", 1.35, "torso_avg", None),
    ("144", "144_20.bvh", "punch_heavy_combo", "combat", 1.35, "torso_avg", None),
    ("143", "143_23.bvh", "brawler_punching", "combat", 1.35, "torso_avg", None),
    ("144", "144_01.bvh", "acro_cartwheel", "acro", 1.55, "torso_start", None),
    ("005", "05_06.bvh", "acro_pirouette_spin", "acro", 1.55, "torso_start", None),
    ("127", "127_23.bvh", "acro_dive_roll", "acro", 1.50, "torso_start", None),
    # --- Wave 3.3B Expansion (+35 clips -> 65 total) ---
    # Subject 088 / 089: Taekwondo spin kicks, jump kicks, aerial ukemi & knockdown fall (11)
    ("088", "88_01.bvh", "tkd_backflip_escape", "acro", 1.45, "torso_start", None),
    ("088", "88_02.bvh", "tkd_high_backflip", "acro", 1.50, "torso_start", (5.4, 7.6)),
    ("088", "88_04.bvh", "tkd_spin_kick_combo", "kick", 1.35, "kick_dir", (6.5, 7.7)),
    ("088", "88_04.bvh", "tkd_sweep_knockdown_fall", "fall", 1.65, "torso_start", (7.8, 9.6)),
    ("088", "88_05.bvh", "tkd_cartwheel_backflip", "acro", 1.22, "torso_start", None),
    ("088", "88_06.bvh", "tkd_jump_spin_kick", "kick", 1.50, "kick_dir", None),
    ("088", "88_08.bvh", "tkd_crouch_back_handspring", "acro", 1.55, "torso_start", (0.5, 2.3)),
    ("088", "88_10.bvh", "tkd_tornado_feint_spin", "acro", 1.40, "torso_start", (1.8, 3.5)),
    ("089", "89_03.bvh", "tkd_onehand_flip_kick", "acro", 1.55, "torso_start", (0.2, 2.0)),
    ("089", "89_04.bvh", "tkd_whirlwind_flip_combo", "kick", 1.50, "kick_dir", (5.0, 6.6)),
    ("089", "89_05.bvh", "tkd_inverted_whip_kick", "acro", 1.45, "torso_start", (5.8, 7.2)),
    # Subject 135: Remaining Karate kata strikes, double blocks, Empi flying strike & rising knee (6)
    ("135", "135_01.bvh", "karate_bassai_side_kick", "kick", 1.40, "kick_dir", (30.2, 32.6)),
    ("135", "135_01.bvh", "karate_bassai_double_block", "combat", 1.40, "torso_avg", (8.0, 14.0)),
    ("135", "135_02.bvh", "karate_empi_low_drop_strike", "fall", 1.45, "torso_avg", (4.0, 6.5)),
    ("135", "135_02.bvh", "karate_empi_flying_jump_strike", "acro", 1.50, "torso_start", (36.0, 38.2)),
    ("135", "135_03.bvh", "karate_empi_rising_knee_punch", "kick", 1.45, "kick_dir", (13.8, 16.0)),
    ("135", "135_06.bvh", "karate_heian_age_uke_counter", "combat", 1.40, "torso_avg", (9.0, 12.5)),
    # Subject 143 / 144: Brawler kicks, heavy swings, guard blocks/recoils & air-hit/backstep reactions (12)
    ("143", "143_07.bvh", "brawler_sidestep_evade", "acro", 1.30, "torso_start", (2.3, 3.8)),
    ("143", "143_08.bvh", "brawler_air_hit_twist", "acro", 1.35, "torso_start", (1.0, 2.5)),
    ("143", "143_39.bvh", "brawler_knockback_backstep", "combat", 1.30, "torso_start", (2.0, 3.6)),
    ("144", "144_06.bvh", "brawler_high_front_kick", "kick", 1.30, "kick_dir", (24.0, 26.2)),
    ("144", "144_07.bvh", "brawler_guard_block_left", "combat", 1.25, "torso_avg", None),
    ("144", "144_08.bvh", "brawler_guard_recoil_left", "combat", 1.25, "torso_avg", None),
    ("144", "144_10.bvh", "brawler_high_left_kick", "kick", 1.30, "kick_dir", (22.5, 24.8)),
    ("144", "144_14.bvh", "brawler_left_jab_flurry", "combat", 1.35, "torso_avg", None),
    ("144", "144_15.bvh", "brawler_spin_backfist_left", "combat", 1.40, "torso_start", None),
    ("144", "144_21.bvh", "brawler_heavy_overhand_combo", "combat", 1.40, "torso_avg", None),
    ("144", "144_26.bvh", "brawler_guard_block_right", "combat", 1.25, "torso_avg", None),
    ("144", "144_28.bvh", "brawler_spin_strike_right", "combat", 1.40, "torso_start", None),
    # Additional CMU Martial Knee, Jump Kick, Duck Evade & Aerial Spiral Knockdown (6)
    ("075", "75_16.bvh", "martial_flying_jump_kick", "kick", 1.40, "kick_dir", (1.2, 2.7)),
    ("076", "76_01.bvh", "evade_retreat_counter_punch", "combat", 1.45, "torso_avg", None),
    ("077", "77_09.bvh", "react_duck_crouch_evade", "fall", 1.40, "torso_start", (5.8, 7.5)),
    ("086", "86_06.bvh", "martial_knee_strike_combo", "kick", 1.35, "kick_dir", (28.2, 30.2)),
    ("087", "87_01.bvh", "tkd_jump_spin_hook_kick", "kick", 1.45, "kick_dir", (1.4, 3.1)),
    ("090", "90_12.bvh", "react_air_spiral_knockdown", "fall", 1.65, "torso_start", (3.6, 5.5)),
]

# Source C1: Mesh2Motion Human Library (Tier A: CC0-1.0 Public Domain)
M2M_BASE_URL = "https://raw.githubusercontent.com/Mesh2Motion/mesh2motion-app/main/static/assets/human/animations/"
# Format: (glb_filename, clip_name, loop_mode)
M2M_CURATED_CLIPS: List[Tuple[str, str, int]] = [
    # Hit / Kneel / Crumple / Air / Knockdown / Ukemi reactions (12)
    ("kneel.glb", "m2m_hit_kneel", 0),
    ("tired-kneeling.glb", "m2m_hit_kneel_groggy", 1),
    ("tired-hunched.glb", "m2m_hit_body_crumple", 0),
    ("idle-hurt.glb", "m2m_hit_hurt_stagger", 0),
    ("dizzy.glb", "m2m_hit_dizzy_stun", 1),
    ("tumbling.glb", "m2m_hit_air_tumble", 0),
    ("freefall.glb", "m2m_hit_air_freefall", 1),
    ("death-spin-rm.glb", "m2m_hit_spin_knockdown", 0),
    ("death-b.glb", "m2m_hit_fall_heavy_b", 0),
    ("death-c.glb", "m2m_hit_fall_crumple_c", 0),
    ("death-d.glb", "m2m_hit_fall_flat_d", 0),
    ("backflip.glb", "m2m_escape_backflip", 0),
    # Unarmed Martial Kicks, Punches, Slams & Heavy Strikes (15)
    ("fighting-idle.glb", "m2m_fighting_stance", 1),
    ("fighting-left-jab.glb", "m2m_fighting_jab_left", 0),
    ("fighting-right-jab.glb", "m2m_fighting_jab_right", 0),
    ("kick-front.glb", "m2m_kick_front", 0),
    ("kick-roundhouse.glb", "m2m_kick_roundhouse", 0),
    ("kick-side.glb", "m2m_kick_side", 0),
    ("kick-spin.glb", "m2m_kick_spin", 0),
    ("kick-breach.glb", "m2m_kick_breach", 0),
    ("attack-ground-pound.glb", "m2m_attack_ground_pound", 0),
    ("jump-attack.glb", "m2m_jump_attack_slam", 0),
    ("land-three-point.glb", "m2m_land_three_point", 0),
    ("defend.glb", "m2m_defend_guard", 0),
    ("two-handed-overhead-slam.glb", "m2m_two_hand_overhead_slam", 0),
    ("two-handed-horizontal-swing.glb", "m2m_two_hand_horiz_swing", 0),
    ("power-burst.glb", "m2m_power_burst_awaken", 0),
]

# Source C2: ACCAD Open Motion Project (Tier B: CC BY 3.0 — Credit: Open Motion Project by ACCAD/OSU)
ACCAD_MALE2_ZIP_URL = "https://accad.osu.edu/sites/accad.osu.edu/files/Male2_bvh.zip"
# Format: (bvh_entry_name, clip_name, mode, window_sec, align_limb)
# align_limb: "left_hand" | "right_hand" | "kick_foot" | "hips_fwd"
ACCAD_CURATED_CLIPS: List[Tuple[str, str, str, float, str]] = [
    ("Male2_E1_JabLeft.bvh", "accad_jab_left", "combat", 1.20, "left_hand"),
    ("Male2_E4_CrossRight.bvh", "accad_cross_right", "combat", 1.25, "right_hand"),
    ("Male2_E5_HookLeft.bvh", "accad_hook_left", "combat", 1.25, "left_hand"),
    ("Male2_E6_HookRight.bvh", "accad_hook_right", "combat", 1.25, "right_hand"),
    ("Male2_E7_UppercutLeft.bvh", "accad_uppercut_left", "combat", 1.30, "left_hand"),
    ("Male2_E8_UppercutRight.bvh", "accad_uppercut_right", "combat", 1.30, "right_hand"),
    ("Male2_E9_BodyHookLeft.bvh", "accad_body_hook_left", "combat", 1.30, "left_hand"),
    ("Male2_E10_BodyHookRight.bvh", "accad_body_hook_right", "combat", 1.30, "right_hand"),
    ("Male2_E16_BodyJabLeft.bvh", "accad_body_jab_left", "combat", 1.20, "left_hand"),
    ("Male2_E12_BackfistRight.bvh", "accad_backfist_right", "combat", 1.25, "right_hand"),
    ("Male2_G2_FrontKick.bvh", "accad_front_kick", "kick", 1.30, "kick_foot"),
    ("Male2_G4_SpinningBackKick.bvh", "accad_spinning_back_kick", "kick", 1.50, "kick_foot"),
    ("Male2_G6_AxeKick.bvh", "accad_axe_kick", "kick", 1.45, "kick_foot"),
    ("Male2_G9_RoundhouseRight.bvh", "accad_roundhouse_right", "kick", 1.35, "kick_foot"),
    ("Male2_G16_DoubleKick.bvh", "accad_double_kick", "kick", 1.65, "kick_foot"),
    ("Male2_G18_PushKickRight.bvh", "accad_push_kick_right", "kick", 1.35, "kick_foot"),
    ("Male2_E21_DuckLeft.bvh", "accad_duck_evade_left", "fall", 1.30, "hips_fwd"),
    ("Male2_E20_DodgeRight.bvh", "accad_dodge_sidestep_right", "combat", 1.25, "hips_fwd"),
]

# Ordered target DEF-* bones (topological parent-before-child)
TARGET_BONES_ORDERED = [
    "DEF-hips",
    "DEF-spine.001",
    "DEF-spine.002",
    "DEF-spine.003",
    "DEF-neck",
    "DEF-head",
    "DEF-shoulder.L",
    "DEF-upper_arm.L",
    "DEF-forearm.L",
    "DEF-hand.L",
    "DEF-shoulder.R",
    "DEF-upper_arm.R",
    "DEF-forearm.R",
    "DEF-hand.R",
    "DEF-thigh.L",
    "DEF-shin.L",
    "DEF-foot.L",
    "DEF-toe.L",
    "DEF-thigh.R",
    "DEF-shin.R",
    "DEF-foot.R",
    "DEF-toe.R",
]

SAMPLE_FPS = 24.0
TRACK_PREFIX = "Rig/Skeleton3D:"


# ---------------------------------------------------------------------------
# Quaternion Math Utilities (xyzw convention matching glTF & Godot)
# ---------------------------------------------------------------------------
def qnorm(q: np.ndarray) -> np.ndarray:
    n = float(np.linalg.norm(q))
    if n < 1e-12:
        return np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
    return q / n


def qinv(q: np.ndarray) -> np.ndarray:
    return np.array([-q[0], -q[1], -q[2], q[3]], dtype=np.float64)


def qmul(q1: np.ndarray, q2: np.ndarray) -> np.ndarray:
    x1, y1, z1, w1 = q1
    x2, y2, z2, w2 = q2
    return np.array(
        [
            w1 * x2 + x1 * w2 + y1 * z2 - z1 * y2,
            w1 * y2 - x1 * z2 + y1 * w2 + z1 * x2,
            w1 * z2 + x1 * y2 - y1 * x2 + z1 * w2,
            w1 * w2 - x1 * x2 - y1 * y2 - z1 * z2,
        ],
        dtype=np.float64,
    )


def qrot(q: np.ndarray, v: np.ndarray) -> np.ndarray:
    qv = q[:3]
    t = 2.0 * np.cross(qv, v)
    return v + q[3] * t + np.cross(qv, t)


def qslerp(q0: np.ndarray, q1: np.ndarray, t: float) -> np.ndarray:
    q0 = qnorm(q0)
    q1 = qnorm(q1)
    dot = float(np.dot(q0, q1))
    if dot < 0.0:
        q1 = -q1
        dot = -dot
    if dot > 0.9995:
        return qnorm(q0 + t * (q1 - q0))
    theta_0 = math.acos(min(1.0, max(-1.0, dot)))
    sin_0 = math.sin(theta_0)
    theta = theta_0 * t
    s0 = math.cos(theta) - dot * math.sin(theta) / sin_0
    s1 = math.sin(theta) / sin_0
    return qnorm(s0 * q0 + s1 * q1)


def q_from_axis_y(rad: float) -> np.ndarray:
    h = rad * 0.5
    return np.array([0.0, math.sin(h), 0.0, math.cos(h)], dtype=np.float64)


def q_from_two_vecs(u: np.ndarray, v: np.ndarray) -> np.ndarray:
    u_n = u / max(1e-12, float(np.linalg.norm(u)))
    v_n = v / max(1e-12, float(np.linalg.norm(v)))
    dot = float(np.dot(u_n, v_n))
    if dot > 0.999999:
        return np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
    if dot < -0.999999:
        ortho = np.array([0.0, 1.0, 0.0], dtype=np.float64)
        if abs(u_n[1]) > 0.9:
            ortho = np.array([0.0, 0.0, 1.0], dtype=np.float64)
        ax = np.cross(u_n, ortho)
        ax /= max(1e-12, float(np.linalg.norm(ax)))
        return np.array([ax[0], ax[1], ax[2], 0.0], dtype=np.float64)
    c = np.cross(u_n, v_n)
    return qnorm(np.array([c[0], c[1], c[2], 1.0 + dot], dtype=np.float64))


def quat_angle_diff(q1: np.ndarray, q2: np.ndarray) -> float:
    dot = min(1.0, abs(float(np.dot(q1, q2))))
    return 2.0 * math.acos(dot)


def http_download(url: str, dst: Path, timeout: int = 45) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    req = urllib.request.Request(
        url,
        headers={"User-Agent": "Mozilla/5.0 (compatible; BioForgeHeroCraftMocap/1.0)"},
    )
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        data = resp.read()
    tmp = dst.with_suffix(dst.suffix + ".part")
    tmp.write_bytes(data)
    tmp.replace(dst)


# ---------------------------------------------------------------------------
# GLB Binary / JSON Parsing
# ---------------------------------------------------------------------------
def read_glb(path: Path) -> Tuple[dict, bytes]:
    with open(path, "rb") as f:
        magic, _ver, _length = struct.unpack("<III", f.read(12))
        if magic != 0x46546C67:
            raise ValueError(f"Not a valid GLB file: {path}")
        clen, _ctype = struct.unpack("<II", f.read(8))
        jdata = json.loads(f.read(clen).decode("utf-8"))
        blen, _btype = struct.unpack("<II", f.read(8))
        bdata = f.read(blen)
    return jdata, bdata


def read_accessor(j: dict, b: bytes, idx: int) -> np.ndarray:
    acc = j["accessors"][idx]
    bv = j["bufferViews"][acc["bufferView"]]
    off = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    cnt = acc["count"]
    fmt_map = {5126: "f", 5123: "H", 5125: "I", 5121: "B", 5122: "h", 5120: "b"}
    cnt_map = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    dt = np.dtype(fmt_map[acc["componentType"]])
    nc = cnt_map[acc["type"]]
    st = bv.get("byteStride", dt.itemsize * nc)
    if st == dt.itemsize * nc:
        arr = np.frombuffer(b, dtype=dt, count=cnt * nc, offset=off).reshape(cnt, nc)
    else:
        arr = np.zeros((cnt, nc), dtype=dt)
        for i in range(cnt):
            arr[i] = np.frombuffer(b, dtype=dt, count=nc, offset=off + i * st)
    return arr.astype(np.float64)


def compute_node_globals(
    nodes: List[dict],
    local_t: Optional[List[np.ndarray]] = None,
    local_r: Optional[List[np.ndarray]] = None,
) -> Tuple[List[np.ndarray], List[np.ndarray], Dict[int, int]]:
    parent: Dict[int, int] = {}
    for i, n in enumerate(nodes):
        for c in n.get("children", []):
            parent[c] = i
    n_cnt = len(nodes)
    if local_t is None:
        local_t = [np.array(n.get("translation", [0.0, 0.0, 0.0]), dtype=np.float64) for n in nodes]
    if local_r is None:
        local_r = [qnorm(np.array(n.get("rotation", [0.0, 0.0, 0.0, 1.0]), dtype=np.float64)) for n in nodes]

    gpos: List[Optional[np.ndarray]] = [None] * n_cnt
    grot: List[Optional[np.ndarray]] = [None] * n_cnt

    def resolve(idx: int) -> Tuple[np.ndarray, np.ndarray]:
        if grot[idx] is not None:
            return gpos[idx], grot[idx]  # type: ignore[return-value]
        if idx in parent:
            pp, pr = resolve(parent[idx])
            gp = pp + qrot(pr, local_t[idx])
            gr = qnorm(qmul(pr, local_r[idx]))
        else:
            gp = local_t[idx].copy()
            gr = local_r[idx].copy()
        gpos[idx] = gp
        grot[idx] = gr
        return gp, gr

    for i in range(n_cnt):
        resolve(i)
    return gpos, grot, parent  # type: ignore[return-value]


class BaseRigInfo:
    """Exact rest pose metadata extracted from assets/models/base_fighter.glb."""

    def __init__(self, glb_path: Path) -> None:
        j, _ = read_glb(glb_path)
        self.nodes = j["nodes"]
        self.name_to_idx = {n.get("name", f"node_{i}"): i for i, n in enumerate(self.nodes)}
        self.gpos, self.grot, self.parent = compute_node_globals(self.nodes)
        self.local_pos = [
            np.array(n.get("translation", [0.0, 0.0, 0.0]), dtype=np.float64) for n in self.nodes
        ]
        self.local_rot = [
            qnorm(np.array(n.get("rotation", [0.0, 0.0, 0.0, 1.0]), dtype=np.float64)) for n in self.nodes
        ]
        self.root_idx = self.name_to_idx["root"]
        self.hips_idx = self.name_to_idx["DEF-hips"]
        self.root_rest_grot = self.grot[self.root_idx]
        self.root_rest_grot_inv = qinv(self.root_rest_grot)
        self.hips_rest_pos_in_root = self.local_pos[self.hips_idx].copy()
        self.hips_rest_world_y = float(self.gpos[self.hips_idx][1])
        self.foot_rest_world_y = float(
            min(self.gpos[self.name_to_idx["DEF-foot.L"]][1], self.gpos[self.name_to_idx["DEF-foot.R"]][1])
        )
        self.toe_rest_world_y = float(
            min(self.gpos[self.name_to_idx["DEF-toe.L"]][1], self.gpos[self.name_to_idx["DEF-toe.R"]][1])
        )
        self.leg_height = self.hips_rest_world_y - self.foot_rest_world_y


# ---------------------------------------------------------------------------
# Target Animation Builder (Global Delta + Strict XZ=0 + Foot Grounding)
# ---------------------------------------------------------------------------
def build_retargeted_clip(
    base: BaseRigInfo,
    times: np.ndarray,
    delta_world_fn: Callable[[int], Dict[str, np.ndarray]],
    hips_world_offset_fn: Callable[[int], np.ndarray],
    loop_mode: int = 0,
    src_min_foot_h_fn: Optional[Callable[[int], float]] = None,
    lock_xz_zero: bool = True,
) -> dict:
    """
    Reconstructs exact DEF-* local rotations & DEF-hips position_3d for all keyframes
    using global rest-pose delta projection:
        G_tgt(b, t) = delta_world(b, t) * G_tgt_rest(b)
        L_tgt(b, t) = G_tgt(parent(b), t)^-1 * G_tgt(b, t)
    When lock_xz_zero=True and src_min_foot_h_fn is supplied, enforces:
      - Exact horizontal lock: dx = 0.0, dz = 0.0 (max_xz_drift == 0.0000m)
      - Median grounded sole calibration + anti-sink / anti-float foot grounding
    """
    n_keys = len(times)
    rot_tracks: Dict[str, List[np.ndarray]] = {bn: [] for bn in TARGET_BONES_ORDERED}
    raw_world_offs: List[np.ndarray] = []
    tgt_min_foot_rels: List[float] = []
    peak_reach_z = -999.0

    for ti in range(n_keys):
        deltas: Dict[str, np.ndarray] = delta_world_fn(ti)
        tgt_grot: Dict[str, np.ndarray] = {"root": base.grot[base.root_idx]}
        rel_pos: Dict[str, np.ndarray] = {"DEF-hips": np.zeros(3, dtype=np.float64)}

        for bn in TARGET_BONES_ORDERED:
            bi = base.name_to_idx[bn]
            pi = base.parent[bi]
            p_name = base.nodes[pi]["name"]
            p_grot = tgt_grot.get(p_name, base.grot[pi])
            dq = deltas.get(bn, np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64))
            g_des = qnorm(qmul(dq, base.grot[bi]))
            tgt_grot[bn] = g_des
            l_des = qnorm(qmul(qinv(p_grot), g_des))
            if rot_tracks[bn]:
                if float(np.dot(rot_tracks[bn][-1], l_des)) < 0.0:
                    l_des = -l_des
            else:
                if float(np.dot(base.local_rot[bi], l_des)) < 0.0:
                    l_des = -l_des
            rot_tracks[bn].append(l_des)

            if bn != "DEF-hips":
                p_rel = rel_pos.get(p_name, np.zeros(3, dtype=np.float64))
                rel_pos[bn] = p_rel + qrot(p_grot, base.local_pos[bi])

        foot_rel_y = min(
            float(rel_pos[fb][1]) for fb in ("DEF-foot.L", "DEF-toe.L", "DEF-foot.R", "DEF-toe.R")
        )
        tgt_min_foot_rels.append(foot_rel_y)
        for strike_bn in ("DEF-hand.L", "DEF-hand.R", "DEF-foot.L", "DEF-foot.R"):
            peak_reach_z = max(peak_reach_z, float(rel_pos[strike_bn][2]))

        raw_world_offs.append(hips_world_offset_fn(ti).copy())

    # Calibrate vertical Y trajectory & enforce strict XZ=0.0 lock
    calib_dy = 0.0
    src_foot_hs: List[float] = []
    if src_min_foot_h_fn is not None:
        src_foot_hs = [max(0.0, float(src_min_foot_h_fn(ti))) for ti in range(n_keys)]
        grounded_diffs = [
            (base.toe_rest_world_y + src_foot_hs[i])
            - (base.hips_rest_world_y + float(raw_world_offs[i][1]) + tgt_min_foot_rels[i])
            for i in range(n_keys)
            if src_foot_hs[i] < 0.055 and (base.hips_rest_world_y + float(raw_world_offs[i][1])) > 0.42
        ]
        if grounded_diffs:
            grounded_diffs.sort()
            calib_dy = max(-0.16, min(0.16, grounded_diffs[len(grounded_diffs) // 2]))

    hips_positions: List[np.ndarray] = []
    world_xz_drifts: List[float] = []
    min_sole_world_y = 999.0

    for ti in range(n_keys):
        w_off = raw_world_offs[ti].copy()
        if lock_xz_zero:
            w_off[0] = 0.0
            w_off[2] = 0.0
        if src_min_foot_h_fn is not None:
            naive_hy = base.hips_rest_world_y + float(w_off[1])
            hy = max(0.14, min(base.hips_rest_world_y + 0.72, naive_hy + calib_dy))
            # Anti-sink sole guard on standing/crouching frames
            if naive_hy > 0.45 and (hy + tgt_min_foot_rels[ti]) < 0.008:
                hy = 0.008 - tgt_min_foot_rels[ti]
            # Anti-float guard when support foot is planted in source mocap
            if src_foot_hs[ti] < 0.045 and naive_hy > 0.55 and (hy + tgt_min_foot_rels[ti]) > 0.055:
                hy = 0.055 - tgt_min_foot_rels[ti]
            w_off[1] = hy - base.hips_rest_world_y
            min_sole_world_y = min(min_sole_world_y, hy + tgt_min_foot_rels[ti])
        else:
            min_sole_world_y = min(
                min_sole_world_y, base.hips_rest_world_y + float(w_off[1]) + tgt_min_foot_rels[ti]
            )

        world_xz_drifts.append(math.hypot(float(w_off[0]), float(w_off[2])))
        local_off = qrot(base.root_rest_grot_inv, w_off)
        hips_positions.append(base.hips_rest_pos_in_root + local_off)

    return {
        "length": float(times[-1]),
        "loop_mode": loop_mode,
        "times": times,
        "hips_positions": hips_positions,
        "rot_tracks": rot_tracks,
        "max_xz_drift": max(world_xz_drifts) if world_xz_drifts else 0.0,
        "min_sole_y": min_sole_world_y,
        "peak_reach_z": peak_reach_z,
    }


def clip_to_tres_subresource(sub_id: str, clip: dict) -> str:
    times: np.ndarray = clip["times"]
    dur = max(0.05, float(clip["length"]))
    loop_mode = int(clip["loop_mode"])
    hips_pos: List[np.ndarray] = clip["hips_positions"]
    rot_tracks: Dict[str, List[np.ndarray]] = clip["rot_tracks"]

    lines = [
        f'[sub_resource type="Animation" id="{sub_id}"]',
        f"length = {dur:.4f}",
    ]
    if loop_mode != 0:
        lines.append(f"loop_mode = {loop_mode}")

    tr_idx = 0

    # Track 0: static root position (matches base_fighter.glb / combat_ual2.glb convention)
    lines.append(f'tracks/{tr_idx}/type = "position_3d"')
    lines.append(f"tracks/{tr_idx}/imported = false")
    lines.append(f"tracks/{tr_idx}/enabled = true")
    lines.append(f'tracks/{tr_idx}/path = NodePath("{TRACK_PREFIX}root")')
    lines.append(f"tracks/{tr_idx}/interp = 1")
    lines.append(f"tracks/{tr_idx}/loop_wrap = true")
    lines.append(f"tracks/{tr_idx}/keys = PackedFloat32Array(0, 1, 0, 0, 0)")
    tr_idx += 1

    # Track 1: DEF-hips position_3d (prune if constant)
    p0 = hips_pos[0]
    p_max_dev = max(float(np.linalg.norm(p - p0)) for p in hips_pos)
    p_vals: List[str] = []
    if p_max_dev < 0.0015 and len(times) > 2:
        for idx in (0, len(times) - 1):
            p = hips_pos[idx]
            p_vals.append(f"{times[idx]:.3f}, 1, {p[0]:.4f}, {p[1]:.4f}, {p[2]:.4f}")
    else:
        for t, p in zip(times, hips_pos):
            p_vals.append(f"{t:.3f}, 1, {p[0]:.4f}, {p[1]:.4f}, {p[2]:.4f}")

    lines.append(f'tracks/{tr_idx}/type = "position_3d"')
    lines.append(f"tracks/{tr_idx}/imported = false")
    lines.append(f"tracks/{tr_idx}/enabled = true")
    lines.append(f'tracks/{tr_idx}/path = NodePath("{TRACK_PREFIX}DEF-hips")')
    lines.append(f"tracks/{tr_idx}/interp = 1")
    lines.append(f"tracks/{tr_idx}/loop_wrap = true")
    lines.append(f"tracks/{tr_idx}/keys = PackedFloat32Array({', '.join(p_vals)})")
    tr_idx += 1

    # Rotation tracks for all mapped DEF-* bones
    for bn in TARGET_BONES_ORDERED:
        quats = rot_tracks[bn]
        q0 = quats[0]
        q_max_dev = max(quat_angle_diff(q, q0) for q in quats)
        q_vals: List[str] = []
        if q_max_dev < 0.002 and len(times) > 2:
            for idx in (0, len(times) - 1):
                q = quats[idx]
                q_vals.append(f"{times[idx]:.3f}, 1, {q[0]:.4f}, {q[1]:.4f}, {q[2]:.4f}, {q[3]:.4f}")
        else:
            for t, q in zip(times, quats):
                q_vals.append(f"{t:.3f}, 1, {q[0]:.4f}, {q[1]:.4f}, {q[2]:.4f}, {q[3]:.4f}")

        lines.append(f'tracks/{tr_idx}/type = "rotation_3d"')
        lines.append(f"tracks/{tr_idx}/imported = false")
        lines.append(f"tracks/{tr_idx}/enabled = true")
        lines.append(f'tracks/{tr_idx}/path = NodePath("{TRACK_PREFIX}{bn}")')
        lines.append(f"tracks/{tr_idx}/interp = 1")
        lines.append(f"tracks/{tr_idx}/loop_wrap = true")
        lines.append(f"tracks/{tr_idx}/keys = PackedFloat32Array({', '.join(q_vals)})")
        tr_idx += 1

    return "\n".join(lines)


def write_animation_library_tres(out_path: Path, clips: Dict[str, dict]) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sub_blocks: List[str] = []
    data_entries: List[str] = []
    for idx, (cname, clip) in enumerate(sorted(clips.items())):
        sub_id = f"Anim_{idx:03d}_{cname}"
        sub_blocks.append(clip_to_tres_subresource(sub_id, clip))
        data_entries.append(f'&"{cname}": SubResource("{sub_id}")')

    content = (
        '[gd_resource type="AnimationLibrary" format=3]\n\n'
        + "\n\n".join(sub_blocks)
        + "\n\n[resource]\n_data = {\n"
        + ",\n".join(data_entries)
        + "\n}\n"
    )
    out_path.write_text(content, encoding="utf-8")


# ---------------------------------------------------------------------------
# Source A: KayKit Character Animations (CC0-1.0)
# ---------------------------------------------------------------------------
def ensure_kaykit_downloads() -> None:
    KAYKIT_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    for fn in KAYKIT_FILES:
        dst = KAYKIT_CACHE_DIR / fn
        if not dst.exists() or dst.stat().st_size < 1024:
            url = KAYKIT_BASE_URL + fn
            print(f"[KayKit] Downloading {url} -> {dst}")
            http_download(url, dst)


def sample_channel_vec3(ts: np.ndarray, vals: np.ndarray, t: float) -> np.ndarray:
    if len(ts) == 1 or t <= ts[0]:
        return vals[0].copy()
    if t >= ts[-1]:
        return vals[-1].copy()
    hi = int(np.searchsorted(ts, t, side="right"))
    lo = max(0, hi - 1)
    dt = ts[hi] - ts[lo]
    alpha = (t - ts[lo]) / dt if dt > 1e-8 else 0.0
    return (1.0 - alpha) * vals[lo] + alpha * vals[hi]


def sample_channel_quat(ts: np.ndarray, vals: np.ndarray, t: float) -> np.ndarray:
    if len(ts) == 1 or t <= ts[0]:
        return qnorm(vals[0])
    if t >= ts[-1]:
        return qnorm(vals[-1])
    hi = int(np.searchsorted(ts, t, side="right"))
    lo = max(0, hi - 1)
    dt = ts[hi] - ts[lo]
    alpha = (t - ts[lo]) / dt if dt > 1e-8 else 0.0
    return qslerp(vals[lo], vals[hi], alpha)


def eval_kaykit_pose(
    nodes: List[dict],
    chan_map: Dict[Tuple[int, str], Tuple[np.ndarray, np.ndarray]],
    t: float,
) -> Tuple[List[np.ndarray], List[np.ndarray]]:
    lt = [np.array(n.get("translation", [0.0, 0.0, 0.0]), dtype=np.float64) for n in nodes]
    lr = [qnorm(np.array(n.get("rotation", [0.0, 0.0, 0.0, 1.0]), dtype=np.float64)) for n in nodes]
    for (ni, path), (ts, vals) in chan_map.items():
        if path == "translation":
            lt[ni] = sample_channel_vec3(ts, vals, t)
        elif path == "rotation":
            lr[ni] = sample_channel_quat(ts, vals, t)
    gp, gr, _ = compute_node_globals(nodes, lt, lr)
    return gp, gr


def extract_kaykit_clips(base: BaseRigInfo) -> Dict[str, dict]:
    ensure_kaykit_downloads()
    clips: Dict[str, dict] = {}

    for fn in KAYKIT_FILES:
        j, b = read_glb(KAYKIT_CACHE_DIR / fn)
        nodes = j["nodes"]
        nm = {n.get("name", f"n_{i}"): i for i, n in enumerate(nodes)}

        tpose_anim = next((a for a in j["animations"] if a["name"].split("|")[-1] == "T-Pose"), None)
        if tpose_anim is not None:
            tpose_chans = {}
            for ch in tpose_anim["channels"]:
                samp = tpose_anim["samplers"][ch["sampler"]]
                ts = read_accessor(j, b, samp["input"]).flatten()
                vals = read_accessor(j, b, samp["output"])
                tpose_chans[(ch["target"]["node"], ch["target"]["path"])] = (ts, vals)
            gp_rest, gr_rest = eval_kaykit_pose(nodes, tpose_chans, 0.0)
        else:
            gp_rest, gr_rest, _ = compute_node_globals(nodes)

        kk_hips_idx = nm["hips"]
        kk_rest_hips_pos = gp_rest[kk_hips_idx].copy()
        kk_foot_y = float(min(gp_rest[nm["foot.l"]][1], gp_rest[nm["foot.r"]][1]))
        kk_leg_h = max(0.2, float(kk_rest_hips_pos[1]) - kk_foot_y)
        height_scale = base.leg_height / kk_leg_h

        for a in j["animations"]:
            clip_name = a["name"].split("|")[-1]
            if clip_name == "T-Pose":
                continue

            chan_map: Dict[Tuple[int, str], Tuple[np.ndarray, np.ndarray]] = {}
            max_dur = 0.0
            for ch in a["channels"]:
                p = ch["target"]["path"]
                if p not in ("translation", "rotation"):
                    continue
                samp = a["samplers"][ch["sampler"]]
                ts = read_accessor(j, b, samp["input"]).flatten()
                vals = read_accessor(j, b, samp["output"])
                if len(ts) > 0:
                    max_dur = max(max_dur, float(ts[-1]))
                chan_map[(ch["target"]["node"], p)] = (ts, vals)

            max_dur = max(0.08, max_dur)
            n_samples = max(2, int(round(max_dur * SAMPLE_FPS)) + 1)
            times = np.linspace(0.0, max_dur, n_samples)

            frame_deltas: List[Dict[str, np.ndarray]] = []
            frame_hip_offs: List[np.ndarray] = []
            frame_foot_hs: List[float] = []

            for t in times:
                gp, gr = eval_kaykit_pose(nodes, chan_map, float(t))

                def gdelta(kname: str) -> np.ndarray:
                    ki = nm[kname]
                    return qnorm(qmul(gr[ki], qinv(gr_rest[ki])))

                d_hips = gdelta("hips")
                d_spine = gdelta("spine")
                d_chest = gdelta("chest")
                d_head = gdelta("head")
                d_ua_l = gdelta("upperarm.l")
                d_ua_r = gdelta("upperarm.r")

                deltas = {
                    "DEF-hips": d_hips,
                    "DEF-spine.001": qslerp(d_hips, d_spine, 0.45),
                    "DEF-spine.002": d_spine,
                    "DEF-spine.003": d_chest,
                    "DEF-neck": qslerp(d_chest, d_head, 0.40),
                    "DEF-head": d_head,
                    "DEF-shoulder.L": qslerp(d_chest, d_ua_l, 0.16),
                    "DEF-upper_arm.L": d_ua_l,
                    "DEF-forearm.L": gdelta("lowerarm.l"),
                    "DEF-hand.L": gdelta("hand.l"),
                    "DEF-shoulder.R": qslerp(d_chest, d_ua_r, 0.16),
                    "DEF-upper_arm.R": d_ua_r,
                    "DEF-forearm.R": gdelta("lowerarm.r"),
                    "DEF-hand.R": gdelta("hand.r"),
                    "DEF-thigh.L": gdelta("upperleg.l"),
                    "DEF-shin.L": gdelta("lowerleg.l"),
                    "DEF-foot.L": gdelta("foot.l"),
                    "DEF-toe.L": gdelta("toes.l"),
                    "DEF-thigh.R": gdelta("upperleg.r"),
                    "DEF-shin.R": gdelta("lowerleg.r"),
                    "DEF-foot.R": gdelta("foot.r"),
                    "DEF-toe.R": gdelta("toes.r"),
                }
                frame_deltas.append(deltas)

                raw_off = (gp[kk_hips_idx] - kk_rest_hips_pos) * height_scale
                min_fy = min(float(gp[nm["foot.l"]][1]), float(gp[nm["foot.r"]][1]))
                frame_foot_hs.append(max(0.0, (min_fy - kk_foot_y) * height_scale))
                frame_hip_offs.append(np.array([0.0, float(raw_off[1]), 0.0], dtype=np.float64))

            loop_mode = 1 if clip_name in KAYKIT_LOOP_CLIPS else 0
            clips[clip_name] = build_retargeted_clip(
                base,
                times,
                lambda ti, fd=frame_deltas: fd[ti],
                lambda ti, ho=frame_hip_offs: ho[ti],
                loop_mode=loop_mode,
                src_min_foot_h_fn=lambda ti, fh=frame_foot_hs: fh[ti],
                lock_xz_zero=True,
            )

    return clips


# ---------------------------------------------------------------------------
# BVH Parser & Forward Kinematics (Shared by CMU & ACCAD Vicon BVH)
# ---------------------------------------------------------------------------
def parse_bvh(path: Path) -> Tuple[List[dict], float, np.ndarray]:
    lines = path.read_text(encoding="utf-8", errors="replace").splitlines()
    joints: List[dict] = []
    stack: List[int] = []
    cur = -1
    i = 0
    in_end = False
    ftime = 1.0 / 120.0
    data = np.zeros((0, 0), dtype=np.float64)

    while i < len(lines):
        raw_ln = lines[i].strip()
        if not raw_ln:
            i += 1
            continue
        tok = raw_ln.split()
        if tok[0] in ("ROOT", "JOINT"):
            joints.append(
                {
                    "name": tok[1],
                    "parent": stack[-1] if stack else -1,
                    "offset": (0.0, 0.0, 0.0),
                    "channels": [],
                    "ch_start": 0,
                }
            )
            cur = len(joints) - 1
            in_end = False
        elif tok[0] == "End":
            in_end = True
        elif tok[0] == "{":
            stack.append(-1 if in_end else cur)
        elif tok[0] == "}":
            stack.pop()
            in_end = False
        elif tok[0] == "OFFSET" and not in_end and cur >= 0:
            joints[cur]["offset"] = (float(tok[1]), float(tok[2]), float(tok[3]))
        elif tok[0] == "CHANNELS" and not in_end and cur >= 0:
            joints[cur]["channels"] = tok[2 : 2 + int(tok[1])]
        elif tok[0] == "MOTION":
            i += 1
            while i < len(lines):
                mln = lines[i].strip()
                if not mln:
                    i += 1
                    continue
                if mln.lower().startswith("frames:"):
                    i += 1
                    continue
                if mln.lower().startswith("frame time:"):
                    ftime = float(mln.split(":", 1)[1].strip())
                    i += 1
                    break
                break
            numeric_lines = [ln for ln in lines[i:] if ln.strip()]
            data = np.loadtxt(numeric_lines, dtype=np.float64)
            if data.ndim == 1:
                data = data.reshape(1, -1)
            break
        i += 1

    off = 0
    for j in joints:
        j["ch_start"] = off
        off += len(j["channels"])
    return joints, ftime, data


def bvh_euler_to_quat(angles_deg: List[float], order: List[str]) -> np.ndarray:
    q = np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
    for a, ch in zip(angles_deg, order):
        r = math.radians(a) * 0.5
        s, c = math.sin(r), math.cos(r)
        ax = ch[0]
        if ax == "X":
            qa = np.array([s, 0.0, 0.0, c], dtype=np.float64)
        elif ax == "Y":
            qa = np.array([0.0, s, 0.0, c], dtype=np.float64)
        else:
            qa = np.array([0.0, 0.0, s, c], dtype=np.float64)
        q = qmul(q, qa)
    return qnorm(q)


def bvh_fk(joints: List[dict], row: np.ndarray) -> Tuple[List[np.ndarray], List[np.ndarray]]:
    gp: List[np.ndarray] = []
    gr: List[np.ndarray] = []
    for j in joints:
        s = j["ch_start"]
        pos = np.array(j["offset"], dtype=np.float64)
        rcs: List[str] = []
        rvs: List[float] = []
        for k, ch in enumerate(j["channels"]):
            v = float(row[s + k])
            if ch == "Xposition":
                pos[0] += v
            elif ch == "Yposition":
                pos[1] += v
            elif ch == "Zposition":
                pos[2] += v
            else:
                rcs.append(ch)
                rvs.append(v)
        lq = bvh_euler_to_quat(rvs, rcs) if rcs else np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
        pr = j["parent"]
        if pr < 0:
            gp.append(pos)
            gr.append(lq)
        else:
            gp.append(gp[pr] + qrot(gr[pr], pos))
            gr.append(qnorm(qmul(gr[pr], lq)))
    return gp, gr


# ---------------------------------------------------------------------------
# Source B: CMU Motion Capture BVH (Commercial-Unlimited, 65 Clips)
# ---------------------------------------------------------------------------
def ensure_cmu_downloads() -> None:
    CMU_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    seen = set()
    for subj, fn, _cname, _mode, _win, _ym, _bounds in CMU_CURATED_CLIPS:
        if fn in seen:
            continue
        seen.add(fn)
        dst = CMU_CACHE_DIR / fn
        if not dst.exists() or dst.stat().st_size < 1024:
            url = f"{CMU_BASE_URL}{subj}/{fn}"
            print(f"[CMU] Downloading {url} -> {dst}")
            http_download(url, dst)


def detect_cmu_highlight_window(
    joints: List[dict],
    nm: Dict[str, int],
    ft: float,
    data: np.ndarray,
    leg_h: float,
    foot_y0: float,
    mode: str,
    win_sec: float,
    search_bounds: Optional[Tuple[float, float]] = None,
) -> Tuple[int, int, int]:
    """Finds (start_frame, peak_frame, end_frame) in 1..N-1 (or bounded slice) for peak combat energy."""
    f_lo = 1
    f_hi = len(data) - 1
    if search_bounds is not None:
        f_lo = max(1, min(f_hi - 2, int(round(search_bounds[0] / ft))))
        f_hi = max(f_lo + 2, min(len(data) - 1, int(round(search_bounds[1] / ft))))

    step = max(1, int(round((1.0 / 18.0) / ft)))
    idxs = list(range(f_lo, f_hi + 1, step))
    if len(idxs) < 4:
        mid = (f_lo + f_hi) // 2
        return f_lo, max(f_lo, mid), f_hi

    hi_idx = nm["Hips"]
    lh_idx = nm["LeftHand"]
    rh_idx = nm["RightHand"]
    lf_idx = nm["LeftFoot"]
    rf_idx = nm["RightFoot"]

    pts = []
    for fi in idxs:
        gp, _ = bvh_fk(joints, data[fi])
        hp = gp[hi_idx]
        lh = gp[lh_idx] - hp
        rh = gp[rh_idx] - hp
        lf = gp[lf_idx] - hp
        rf = gp[rf_idx] - hp
        lf_y = gp[lf_idx][1] - foot_y0
        rf_y = gp[rf_idx][1] - foot_y0
        hip_h = (hp[1] - foot_y0) / leg_h
        pts.append(
            [lf_y, rf_y, lh[0], lh[1], lh[2], rh[0], rh[1], rh[2], lf[0], lf[1], lf[2], rf[0], rf[1], rf[2], hip_h]
        )

    arr = np.array(pts, dtype=np.float64)
    dt = step * ft
    v_lh = np.linalg.norm(np.diff(arr[:, 2:5], axis=0, prepend=arr[:1, 2:5]), axis=1) / (dt * leg_h)
    v_rh = np.linalg.norm(np.diff(arr[:, 5:8], axis=0, prepend=arr[:1, 5:8]), axis=1) / (dt * leg_h)
    v_lf = np.linalg.norm(np.diff(arr[:, 8:11], axis=0, prepend=arr[:1, 8:11]), axis=1) / (dt * leg_h)
    v_rf = np.linalg.norm(np.diff(arr[:, 11:14], axis=0, prepend=arr[:1, 11:14]), axis=1) / (dt * leg_h)
    foot_lift = np.maximum(arr[:, 0], arr[:, 1]) / leg_h
    hip_drop = np.maximum(0.0, 0.92 - arr[:, 14])

    if mode == "kick":
        score = 8.0 * np.maximum(0.0, foot_lift - 0.18) + 1.5 * (v_lf + v_rf) + 0.3 * (v_lh + v_rh)
    elif mode == "acro":
        score = 4.0 * np.maximum(0.0, foot_lift - 0.15) + v_lh + v_rh + v_lf + v_rf
    elif mode == "fall":
        score = 9.0 * hip_drop + 1.2 * (v_lh + v_rh + v_lf + v_rf)
    else:
        hand_spd = v_lh + v_rh + 0.4 * (v_lf + v_rf)
        k_w = max(3, int(round(0.25 / dt)))
        kernel = np.ones(k_w, dtype=np.float64) / float(k_w)
        score = np.convolve(hand_spd, kernel, mode="same")

    pk_grid_i = int(np.argmax(score))
    pk_f = idxs[pk_grid_i]
    pre_ratio = 0.55 if mode == "fall" else 0.42
    pre_frames = int(round(win_sec * pre_ratio / ft))
    total_frames = int(round(win_sec / ft))
    sf = max(f_lo, pk_f - pre_frames)
    ef = min(f_hi, sf + total_frames)
    if ef - sf < int(0.6 * total_frames):
        sf = max(1, ef - total_frames)
    return sf, pk_f, ef


def extract_cmu_clips(base: BaseRigInfo) -> Tuple[Dict[str, dict], List[dict]]:
    ensure_cmu_downloads()
    clips: Dict[str, dict] = {}
    meta_rows: List[dict] = []

    for subj, fn, clip_name, mode, win_sec, yaw_mode, search_bounds in CMU_CURATED_CLIPS:
        joints, ft, data = parse_bvh(CMU_CACHE_DIR / fn)
        nm = {j["name"]: i for i, j in enumerate(joints)}

        # Frame 0 in 2010 CMU BVH release is the explicit MotionBuilder-compatible T-Pose
        gp_rest, gr_rest = bvh_fk(joints, data[0])
        hip_idx = nm["Hips"]
        cmu_rest_hip_y = float(gp_rest[hip_idx][1])
        cmu_foot_y0 = float(min(gp_rest[nm["LeftFoot"]][1], gp_rest[nm["RightFoot"]][1]))
        cmu_leg_h = max(1.0, cmu_rest_hip_y - cmu_foot_y0)
        height_scale = base.leg_height / cmu_leg_h

        sf, pk_f, ef = detect_cmu_highlight_window(
            joints, nm, ft, data, cmu_leg_h, cmu_foot_y0, mode, win_sec, search_bounds
        )

        gp_st, gr_st = bvh_fk(joints, data[sf])
        gp_pk, _gr_pk = bvh_fk(joints, data[pk_f])

        spine_j = nm.get("Spine1", nm.get("Spine", hip_idx))
        if yaw_mode == "kick_dir":
            lf_d = gp_pk[nm["LeftFoot"]] - gp_pk[hip_idx]
            rf_d = gp_pk[nm["RightFoot"]] - gp_pk[hip_idx]
            k_vec = lf_d if lf_d[1] > rf_d[1] else rf_d
            yaw_src = math.atan2(float(k_vec[0]), float(k_vec[2]))
        elif yaw_mode == "torso_start":
            fwd = qrot(gr_st[spine_j], np.array([0.0, 0.0, 1.0]))
            yaw_src = math.atan2(float(fwd[0]), float(fwd[2]))
        else:
            fwd_sum = np.zeros(3, dtype=np.float64)
            step_y = max(1, (pk_f - sf) // 6)
            for fi in range(sf, pk_f + 1, step_y):
                _, gr_tmp = bvh_fk(joints, data[fi])
                fwd_sum += qrot(gr_tmp[spine_j], np.array([0.0, 0.0, 1.0]))
            yaw_src = math.atan2(float(fwd_sum[0]), float(fwd_sum[2]))

        q_yaw_align = q_from_axis_y(-yaw_src)

        dur = max(0.20, (ef - sf) * ft)
        n_samples = max(2, int(round(dur * SAMPLE_FPS)) + 1)
        times = np.linspace(0.0, dur, n_samples)

        frame_deltas: List[Dict[str, np.ndarray]] = []
        frame_hip_offs: List[np.ndarray] = []
        frame_foot_hs: List[float] = []

        for t in times:
            f_float = sf + t / ft
            f0 = min(ef, max(sf, int(math.floor(f_float))))
            f1 = min(ef, f0 + 1)
            alpha = f_float - f0
            gp0, gr0 = bvh_fk(joints, data[f0])
            if f1 == f0 or alpha < 1e-6:
                gp, gr = gp0, gr0
            else:
                gp1, gr1 = bvh_fk(joints, data[f1])
                gp = [(1.0 - alpha) * a + alpha * b_ for a, b_ in zip(gp0, gp1)]
                gr = [qslerp(a, b_, alpha) for a, b_ in zip(gr0, gr1)]

            def cdelta(bname: str, fallback: Optional[str] = None) -> np.ndarray:
                ji = nm.get(bname, nm.get(fallback, -1) if fallback else -1)
                if ji < 0:
                    return np.array([0.0, 0.0, 0.0, 1.0], dtype=np.float64)
                g_aligned = qnorm(qmul(q_yaw_align, gr[ji]))
                return qnorm(qmul(g_aligned, qinv(gr_rest[ji])))

            d_hips = cdelta("Hips")
            d_lb = cdelta("LowerBack", "Spine")
            d_sp = cdelta("Spine")
            d_sp1 = cdelta("Spine1", "Spine")
            d_neck = cdelta("Neck1", "Neck")
            d_head = cdelta("Head")
            d_ua_l = cdelta("LeftArm")
            d_ua_r = cdelta("RightArm")

            deltas = {
                "DEF-hips": d_hips,
                "DEF-spine.001": qslerp(d_hips, d_lb, 0.55),
                "DEF-spine.002": d_sp,
                "DEF-spine.003": d_sp1,
                "DEF-neck": d_neck,
                "DEF-head": d_head,
                "DEF-shoulder.L": qslerp(d_sp1, d_ua_l, 0.16),
                "DEF-upper_arm.L": d_ua_l,
                "DEF-forearm.L": cdelta("LeftForeArm"),
                "DEF-hand.L": cdelta("LeftHand"),
                "DEF-shoulder.R": qslerp(d_sp1, d_ua_r, 0.16),
                "DEF-upper_arm.R": d_ua_r,
                "DEF-forearm.R": cdelta("RightForeArm"),
                "DEF-hand.R": cdelta("RightHand"),
                "DEF-thigh.L": cdelta("LeftUpLeg"),
                "DEF-shin.L": cdelta("LeftLeg"),
                "DEF-foot.L": cdelta("LeftFoot"),
                "DEF-toe.L": cdelta("LeftToeBase", "LeftFoot"),
                "DEF-thigh.R": cdelta("RightUpLeg"),
                "DEF-shin.R": cdelta("RightLeg"),
                "DEF-foot.R": cdelta("RightFoot"),
                "DEF-toe.R": cdelta("RightToeBase", "RightFoot"),
            }
            frame_deltas.append(deltas)

            raw_y = (float(gp[hip_idx][1]) - cmu_rest_hip_y) * height_scale
            min_fy = min(float(gp[nm["LeftFoot"]][1]), float(gp[nm["RightFoot"]][1]))
            frame_foot_hs.append(max(0.0, (min_fy - cmu_foot_y0) * height_scale))
            frame_hip_offs.append(np.array([0.0, raw_y, 0.0], dtype=np.float64))

        built = build_retargeted_clip(
            base,
            times,
            lambda ti, fd=frame_deltas: fd[ti],
            lambda ti, ho=frame_hip_offs: ho[ti],
            loop_mode=0,
            src_min_foot_h_fn=lambda ti, fh=frame_foot_hs: fh[ti],
            lock_xz_zero=True,
        )
        clips[clip_name] = built
        meta_rows.append(
            {
                "clip_name": clip_name,
                "source": f"CMU {subj}/{fn}",
                "license": "CMU Public Free (Tier B Commercial Unlimited)",
                "duration_sec": round(built["length"], 3),
                "max_xz_drift_m": round(built["max_xz_drift"], 5),
                "peak_reach_z_m": round(built["peak_reach_z"], 3),
            }
        )

    return clips, meta_rows


# ---------------------------------------------------------------------------
# Source C1: Mesh2Motion Human Library (Tier A: CC0-1.0 Public Domain, 27 Clips)
# ---------------------------------------------------------------------------
def _find_blender_exe() -> Optional[Path]:
    exe = shutil.which("blender")
    if exe:
        return Path(exe)
    pf = Path(os.environ.get("ProgramFiles", r"C:\Program Files")) / "Blender Foundation"
    if pf.exists():
        found = sorted(pf.rglob("blender.exe"), reverse=True)
        if found:
            return found[0]
    return None


def ensure_m2m_unpacked() -> None:
    M2M_RAW_DIR.mkdir(parents=True, exist_ok=True)
    M2M_UNPACKED_DIR.mkdir(parents=True, exist_ok=True)
    req_files = ["rest-pose.glb"] + [fn for fn, _cn, _lm in M2M_CURATED_CLIPS]
    for fn in req_files:
        dst = M2M_RAW_DIR / fn
        if not dst.exists() or dst.stat().st_size < 512:
            url = M2M_BASE_URL + fn
            print(f"[Mesh2Motion CC0] Downloading {url} -> {dst}")
            http_download(url, dst)

    missing_unpacked = [
        fn for fn in req_files if not (M2M_UNPACKED_DIR / fn).exists() or (M2M_UNPACKED_DIR / fn).stat().st_size < 512
    ]
    if not missing_unpacked:
        return

    blender_exe = _find_blender_exe()
    if blender_exe is None:
        raise RuntimeError("Blender 5.3+ required to unpack EXT_meshopt_compression Mesh2Motion GLBs.")

    unpack_script = EXTERNAL_CACHE_DIR / "_blender_unpack_m2m.py"
    unpack_script.write_text(
        """import bpy, sys
from pathlib import Path
src_dir = Path(sys.argv[-2])
dst_dir = Path(sys.argv[-1])
for p in sorted(src_dir.glob("*.glb")):
    out_p = dst_dir / p.name
    if out_p.exists() and out_p.stat().st_size > 512:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(p))
    bpy.ops.export_scene.gltf(
        filepath=str(out_p),
        export_format='GLB',
        export_yup=True,
        export_animations=True,
        export_force_sampling=True,
        export_def_bones=False,
        export_optimize_animation_size=False,
    )
""",
        encoding="utf-8",
    )
    print(f"[Mesh2Motion CC0] Unpacking {len(missing_unpacked)} meshopt GLBs via {blender_exe.name}...")
    subprocess.run(
        [
            str(blender_exe),
            "-b",
            "--factory-startup",
            "--python-exit-code",
            "1",
            "-P",
            str(unpack_script),
            "--",
            str(M2M_RAW_DIR),
            str(M2M_UNPACKED_DIR),
        ],
        check=True,
        capture_output=True,
        text=True,
    )


M2M_TO_DEF_BONES: Dict[str, str] = {
    "DEF-hips": "pelvis",
    "DEF-spine.001": "spine_01",
    "DEF-spine.002": "spine_02",
    "DEF-spine.003": "spine_03",
    "DEF-neck": "neck_01",
    "DEF-head": "head",
    "DEF-shoulder.L": "clavicle_l",
    "DEF-upper_arm.L": "upperarm_l",
    "DEF-forearm.L": "lowerarm_l",
    "DEF-hand.L": "hand_l",
    "DEF-shoulder.R": "clavicle_r",
    "DEF-upper_arm.R": "upperarm_r",
    "DEF-forearm.R": "lowerarm_r",
    "DEF-hand.R": "hand_r",
    "DEF-thigh.L": "thigh_l",
    "DEF-shin.L": "calf_l",
    "DEF-foot.L": "foot_l",
    "DEF-toe.L": "ball_l",
    "DEF-thigh.R": "thigh_r",
    "DEF-shin.R": "calf_r",
    "DEF-foot.R": "foot_r",
    "DEF-toe.R": "ball_r",
}


def extract_m2m_clips(base: BaseRigInfo) -> Tuple[Dict[str, dict], List[dict]]:
    ensure_m2m_unpacked()
    clips: Dict[str, dict] = {}
    meta_rows: List[dict] = []

    j_rest, _b_rest = read_glb(M2M_UNPACKED_DIR / "rest-pose.glb")
    nodes_r = j_rest["nodes"]
    nm_r = {n.get("name", f"n_{i}"): i for i, n in enumerate(nodes_r)}
    gp_rest_ref, gr_rest_ref, _ = compute_node_globals(nodes_r)
    rest_rot_by_name = {name: gr_rest_ref[idx] for name, idx in nm_r.items()}
    m2m_rest_hip_y = float(gp_rest_ref[nm_r["pelvis"]][1])
    m2m_foot_y0 = float(min(gp_rest_ref[nm_r["foot_l"]][1], gp_rest_ref[nm_r["foot_r"]][1]))
    m2m_leg_h = max(0.2, m2m_rest_hip_y - m2m_foot_y0)
    height_scale = base.leg_height / m2m_leg_h

    for fn, clip_name, loop_mode in M2M_CURATED_CLIPS:
        j, b = read_glb(M2M_UNPACKED_DIR / fn)
        nodes = j["nodes"]
        nm = {n.get("name", f"n_{i}"): i for i, n in enumerate(nodes)}
        anim = j["animations"][0]

        chan_map: Dict[Tuple[int, str], Tuple[np.ndarray, np.ndarray]] = {}
        max_dur = 0.0
        for ch in anim["channels"]:
            p = ch["target"]["path"]
            if p not in ("translation", "rotation"):
                continue
            samp = anim["samplers"][ch["sampler"]]
            ts = read_accessor(j, b, samp["input"]).flatten()
            vals = read_accessor(j, b, samp["output"])
            if len(ts) > 0:
                max_dur = max(max_dur, float(ts[-1]))
            chan_map[(ch["target"]["node"], p)] = (ts, vals)

        max_dur = max(0.10, max_dur)
        n_samples = max(2, int(round(max_dur * SAMPLE_FPS)) + 1)
        times = np.linspace(0.0, max_dur, n_samples)

        frame_deltas: List[Dict[str, np.ndarray]] = []
        frame_hip_offs: List[np.ndarray] = []
        frame_foot_hs: List[float] = []

        for t in times:
            gp, gr = eval_kaykit_pose(nodes, chan_map, float(t))
            deltas: Dict[str, np.ndarray] = {}
            for def_bn, m2m_bn in M2M_TO_DEF_BONES.items():
                mi = nm[m2m_bn]
                deltas[def_bn] = qnorm(qmul(gr[mi], qinv(rest_rot_by_name[m2m_bn])))
            frame_deltas.append(deltas)

            raw_dy = (float(gp[nm["pelvis"]][1]) - m2m_rest_hip_y) * height_scale
            min_fy = min(float(gp[nm["foot_l"]][1]), float(gp[nm["foot_r"]][1]))
            frame_foot_hs.append(max(0.0, (min_fy - m2m_foot_y0) * height_scale))
            frame_hip_offs.append(np.array([0.0, raw_dy, 0.0], dtype=np.float64))

        built = build_retargeted_clip(
            base,
            times,
            lambda ti, fd=frame_deltas: fd[ti],
            lambda ti, ho=frame_hip_offs: ho[ti],
            loop_mode=loop_mode,
            src_min_foot_h_fn=lambda ti, fh=frame_foot_hs: fh[ti],
            lock_xz_zero=True,
        )
        clips[clip_name] = built
        meta_rows.append(
            {
                "clip_name": clip_name,
                "source": f"Mesh2Motion {fn}",
                "license": "CC0-1.0 Public Domain (Tier A)",
                "duration_sec": round(built["length"], 3),
                "max_xz_drift_m": round(built["max_xz_drift"], 5),
                "peak_reach_z_m": round(built["peak_reach_z"], 3),
            }
        )

    return clips, meta_rows


# ---------------------------------------------------------------------------
# Source C2: ACCAD Open Motion Vicon BVH (Tier B: CC BY 3.0, 18 Clips)
# Credit: Open Motion Project by ACCAD / The Ohio State University (CC BY 3.0)
# ---------------------------------------------------------------------------
ACCAD_TO_DEF_BONES: Dict[str, str] = {
    "DEF-hips": "Hips",
    "DEF-spine.001": "ToSpine",
    "DEF-spine.002": "Spine",
    "DEF-spine.003": "Spine1",
    "DEF-neck": "Neck",
    "DEF-head": "Head",
    "DEF-shoulder.L": "LeftShoulder",
    "DEF-upper_arm.L": "LeftArm",
    "DEF-forearm.L": "LeftForeArm",
    "DEF-hand.L": "LeftHand",
    "DEF-shoulder.R": "RightShoulder",
    "DEF-upper_arm.R": "RightArm",
    "DEF-forearm.R": "RightForeArm",
    "DEF-hand.R": "RightHand",
    "DEF-thigh.L": "LeftUpLeg",
    "DEF-shin.L": "LeftLeg",
    "DEF-foot.L": "LeftFoot",
    "DEF-toe.L": "LeftToeBase",
    "DEF-thigh.R": "RightUpLeg",
    "DEF-shin.R": "RightLeg",
    "DEF-foot.R": "RightFoot",
    "DEF-toe.R": "RightToeBase",
}


def ensure_accad_extracted() -> Path:
    ACCAD_CACHE_DIR.mkdir(parents=True, exist_ok=True)
    zip_path = ACCAD_CACHE_DIR / "Male2_bvh.zip"
    if not zip_path.exists() or zip_path.stat().st_size < 100_000:
        print(f"[ACCAD CC BY 3.0] Downloading {ACCAD_MALE2_ZIP_URL} -> {zip_path}")
        http_download(ACCAD_MALE2_ZIP_URL, zip_path, timeout=60)
    needed = {"Male2_A1_Stand.bvh"} | {fn for fn, _cn, _md, _ws, _al in ACCAD_CURATED_CLIPS}
    with zipfile.ZipFile(zip_path, "r") as zf:
        for fn in needed:
            dst = ACCAD_CACHE_DIR / fn
            if not dst.exists() or dst.stat().st_size < 512:
                dst.write_bytes(zf.read(fn))
    return ACCAD_CACHE_DIR


def build_accad_male2_tpose_rest(accad_dir: Path) -> Tuple[Dict[str, np.ndarray], float, float, float]:
    """
    Constructs exact anatomical +Z-facing T-Pose reference orientations for ACCAD's Male2 Vicon actor
    from Male2_A1_Stand.bvh Frame 0 (upright symmetric stand), lifting hanging arms along +X/-X
    (preserving natural palm-down & thumb-forward twist).
    """
    joints, _ft, data = parse_bvh(accad_dir / "Male2_A1_Stand.bvh")
    nm = {j["name"]: i for i, j in enumerate(joints)}
    gp_s, gr_s = bvh_fk(joints, data[0])

    lr_vec = gp_s[nm["LeftUpLeg"]] - gp_s[nm["RightUpLeg"]]
    stand_yaw = math.atan2(-float(lr_vec[2]), float(lr_vec[0]))
    q_stand_yaw = q_from_axis_y(-stand_yaw)

    gp_sa = [qrot(q_stand_yaw, p - gp_s[nm["Hips"]]) for p in gp_s]
    gr_sa = [qnorm(qmul(q_stand_yaw, q)) for q in gr_s]
    gr_tpose = list(gr_sa)

    # Lift left arm (+X) and right arm (-X) from natural stand hang into exact horizontal T-pose
    for side_sign, ua_k, fa_k, hd_k in (
        (1.0, "LeftArm", "LeftForeArm", "LeftHand"),
        (-1.0, "RightArm", "RightForeArm", "RightHand"),
    ):
        axis_x = np.array([side_sign, 0.0, 0.0], dtype=np.float64)
        q_ua = q_from_two_vecs(gp_sa[nm[fa_k]] - gp_sa[nm[ua_k]], axis_x)
        q_fa = q_from_two_vecs(gp_sa[nm[hd_k]] - gp_sa[nm[fa_k]], axis_x)
        gr_tpose[nm[ua_k]] = qnorm(qmul(q_ua, gr_sa[nm[ua_k]]))
        gr_tpose[nm[fa_k]] = qnorm(qmul(q_fa, gr_sa[nm[fa_k]]))
        gr_tpose[nm[hd_k]] = qnorm(qmul(q_fa, gr_sa[nm[hd_k]]))

    rest_hip_y = float(gp_s[nm["Hips"]][1])
    rest_foot_y = float(min(gp_s[nm["LeftFoot"]][1], gp_s[nm["RightFoot"]][1]))
    leg_h = max(10.0, rest_hip_y - rest_foot_y)
    rest_map = {j["name"]: gr_tpose[i] for i, j in enumerate(joints)}
    return rest_map, rest_hip_y, rest_foot_y, leg_h


def extract_accad_clips(base: BaseRigInfo) -> Tuple[Dict[str, dict], List[dict]]:
    accad_dir = ensure_accad_extracted()
    rest_rot_map, std_hip_y, std_foot_y, std_leg_h = build_accad_male2_tpose_rest(accad_dir)
    height_scale = base.leg_height / std_leg_h

    clips: Dict[str, dict] = {}
    meta_rows: List[dict] = []

    for fn, clip_name, mode, win_sec, align_limb in ACCAD_CURATED_CLIPS:
        joints, ft, data = parse_bvh(accad_dir / fn)
        nm = {j["name"]: i for i, j in enumerate(joints)}
        hip_idx = nm["Hips"]

        gp0, _ = bvh_fk(joints, data[0])
        clip_foot_y0 = float(min(gp0[nm["LeftFoot"]][1], gp0[nm["RightFoot"]][1]))
        clip_hip_y0 = float(gp0[hip_idx][1])

        sf, pk_f, ef = detect_cmu_highlight_window(
            joints, nm, ft, data, std_leg_h, clip_foot_y0, mode, win_sec, None
        )
        gp_st, _ = bvh_fk(joints, data[sf])
        gp_pk, _ = bvh_fk(joints, data[pk_f])

        # Align strike vector cleanly along +Z so jabs/hooks/kicks fire straight forward
        chest_p = gp_pk[nm["Spine1"]]
        if align_limb == "left_hand":
            aim_v = gp_pk[nm["LeftHand"]] - chest_p
            yaw_src = math.atan2(float(aim_v[0]), float(aim_v[2]))
        elif align_limb == "right_hand":
            aim_v = gp_pk[nm["RightHand"]] - chest_p
            yaw_src = math.atan2(float(aim_v[0]), float(aim_v[2]))
        elif align_limb == "kick_foot":
            lf_d = gp_pk[nm["LeftFoot"]] - gp_pk[hip_idx]
            rf_d = gp_pk[nm["RightFoot"]] - gp_pk[hip_idx]
            aim_v = lf_d if lf_d[1] > rf_d[1] else rf_d
            yaw_src = math.atan2(float(aim_v[0]), float(aim_v[2]))
        else:
            lr_v = gp_st[nm["LeftUpLeg"]] - gp_st[nm["RightUpLeg"]]
            yaw_src = math.atan2(-float(lr_v[2]), float(lr_v[0]))

        q_yaw_align = q_from_axis_y(-yaw_src)

        dur = max(0.20, (ef - sf) * ft)
        n_samples = max(2, int(round(dur * SAMPLE_FPS)) + 1)
        times = np.linspace(0.0, dur, n_samples)

        frame_deltas: List[Dict[str, np.ndarray]] = []
        frame_hip_offs: List[np.ndarray] = []
        frame_foot_hs: List[float] = []

        for t in times:
            f_float = sf + t / ft
            f0 = min(ef, max(sf, int(math.floor(f_float))))
            f1 = min(ef, f0 + 1)
            alpha = f_float - f0
            gp0_f, gr0_f = bvh_fk(joints, data[f0])
            if f1 == f0 or alpha < 1e-6:
                gp, gr = gp0_f, gr0_f
            else:
                gp1_f, gr1_f = bvh_fk(joints, data[f1])
                gp = [(1.0 - alpha) * a + alpha * b_ for a, b_ in zip(gp0_f, gp1_f)]
                gr = [qslerp(a, b_, alpha) for a, b_ in zip(gr0_f, gr1_f)]

            deltas: Dict[str, np.ndarray] = {}
            for def_bn, acc_bn in ACCAD_TO_DEF_BONES.items():
                ji = nm[acc_bn]
                g_aligned = qnorm(qmul(q_yaw_align, gr[ji]))
                deltas[def_bn] = qnorm(qmul(g_aligned, qinv(rest_rot_map[acc_bn])))
            frame_deltas.append(deltas)

            raw_dy = (float(gp[hip_idx][1]) - clip_hip_y0) * height_scale
            min_fy = min(float(gp[nm["LeftFoot"]][1]), float(gp[nm["RightFoot"]][1]))
            frame_foot_hs.append(max(0.0, (min_fy - clip_foot_y0) * height_scale))
            frame_hip_offs.append(np.array([0.0, raw_dy, 0.0], dtype=np.float64))

        built = build_retargeted_clip(
            base,
            times,
            lambda ti, fd=frame_deltas: fd[ti],
            lambda ti, ho=frame_hip_offs: ho[ti],
            loop_mode=0,
            src_min_foot_h_fn=lambda ti, fh=frame_foot_hs: fh[ti],
            lock_xz_zero=True,
        )
        clips[clip_name] = built
        meta_rows.append(
            {
                "clip_name": clip_name,
                "source": f"ACCAD Male2/{fn}",
                "license": "CC BY 3.0 (Open Motion Project by ACCAD/OSU)",
                "duration_sec": round(built["length"], 3),
                "max_xz_drift_m": round(built["max_xz_drift"], 5),
                "peak_reach_z_m": round(built["peak_reach_z"], 3),
            }
        )

    return clips, meta_rows


# ---------------------------------------------------------------------------
# Mathematical Self-Verification Gate
# ---------------------------------------------------------------------------
def verify_retargeted_clips(base: BaseRigInfo, label: str, clips: Dict[str, dict]) -> None:
    worst_xz = 0.0
    for cname, clip in clips.items():
        xz_d = float(clip.get("max_xz_drift", 0.0))
        worst_xz = max(worst_xz, xz_d)
        if xz_d > 1e-6:
            raise AssertionError(f"[{label}] Clip {cname} violated max_xz_drift == 0.0: {xz_d}")
        hips_pos: List[np.ndarray] = clip["hips_positions"]
        p0 = hips_pos[0]
        for p in hips_pos:
            if not np.all(np.isfinite(p)):
                raise AssertionError(f"[{label}] Non-finite hips position in {cname}")
            w_delta = qrot(base.root_rest_grot, p - p0)
            if math.hypot(float(w_delta[0]), float(w_delta[2])) > 1e-5:
                raise AssertionError(f"[{label}] World XZ hip drift detected in {cname}: {w_delta}")
        max_pose_ang = 0.0
        for bn, quats in clip["rot_tracks"].items():
            rest_q = base.local_rot[base.name_to_idx[bn]]
            for q in quats:
                if not np.all(np.isfinite(q)) or abs(float(np.linalg.norm(q)) - 1.0) > 1e-3:
                    raise AssertionError(f"[{label}] Unnormalized/non-finite quat in {cname} bone {bn}")
                max_pose_ang += quat_angle_diff(q, rest_q)
        if max_pose_ang < 0.20:
            raise AssertionError(f"[{label}] Clip {cname} appears nearly static vs T-Pose ({max_pose_ang:.3f})")
    print(f"  [VERIFY PASS] {label}: {len(clips)} clips, max_xz_drift={worst_xz:.6f}m (== 0.0)")


def main() -> int:
    parser = argparse.ArgumentParser(description="BioForge x HeroCraft Commercial-Legal Mocap Retargeter")
    parser.add_argument(
        "--rebuild-kaykit",
        action="store_true",
        help="Also rebuild assets/models/animations/emped_kaykit_cc0.tres (skipped by default if present).",
    )
    parser.add_argument(
        "--dump-manifest",
        type=str,
        default="",
        help="Optional path (e.g. in %TEMP%/scratch) to write JSON summary of newly retargeted clips.",
    )
    args = parser.parse_args()

    if not BASE_GLB_PATH.exists():
        print(f"ERROR: Missing base skeleton GLB at {BASE_GLB_PATH}", file=sys.stderr)
        return 1

    base = BaseRigInfo(BASE_GLB_PATH)
    print(
        f"[BaseRig] DEF-hips rest_pos={np.round(base.hips_rest_pos_in_root, 4)} "
        f"leg_h={base.leg_height:.4f}m toe_y={base.toe_rest_world_y:.4f}m"
    )

    if args.rebuild_kaykit or not KAYKIT_OUT_PATH.exists():
        print("[Step 1/3] Retargeting KayKit Character Animations (CC0-1.0)...")
        kk_clips = extract_kaykit_clips(base)
        verify_retargeted_clips(base, "KayKit CC0", kk_clips)
        write_animation_library_tres(KAYKIT_OUT_PATH, kk_clips)
        kk_kb = KAYKIT_OUT_PATH.stat().st_size / 1024.0
        print(f"  -> Wrote {len(kk_clips)} clips to {KAYKIT_OUT_PATH} ({kk_kb:.1f} KB)")
    else:
        print(f"[Step 1/3] Skipping KayKit rebuild ({KAYKIT_OUT_PATH.name} preserved untouched).")

    print("[Step 2/3] Retargeting CMU Martial/Taekwondo/Karate/Brawler Mocap (65 clips)...")
    cmu_clips, cmu_meta = extract_cmu_clips(base)
    verify_retargeted_clips(base, "CMU Martial", cmu_clips)
    write_animation_library_tres(CMU_OUT_PATH, cmu_clips)
    cmu_kb = CMU_OUT_PATH.stat().st_size / 1024.0
    print(f"  -> Wrote {len(cmu_clips)} clips to {CMU_OUT_PATH} ({cmu_kb:.1f} KB)")

    print("[Step 3/3] Retargeting External Commercial-Legal Combat & Hit-Reaction Mocap (45 clips)...")
    m2m_clips, m2m_meta = extract_m2m_clips(base)
    accad_clips, accad_meta = extract_accad_clips(base)
    ext_clips: Dict[str, dict] = {}
    ext_clips.update(m2m_clips)
    ext_clips.update(accad_clips)
    verify_retargeted_clips(base, "External CC0+ACCAD", ext_clips)
    write_animation_library_tres(EXTERNAL_OUT_PATH, ext_clips)
    ext_kb = EXTERNAL_OUT_PATH.stat().st_size / 1024.0
    print(f"  -> Wrote {len(ext_clips)} clips to {EXTERNAL_OUT_PATH} ({ext_kb:.1f} KB)")

    if args.dump_manifest:
        manifest_p = Path(args.dump_manifest)
        manifest_p.parent.mkdir(parents=True, exist_ok=True)
        manifest_p.write_text(
            json.dumps(
                {
                    "cmu_count": len(cmu_clips),
                    "external_count": len(ext_clips),
                    "cmu": cmu_meta,
                    "external": m2m_meta + accad_meta,
                },
                indent=2,
            ),
            encoding="utf-8",
        )
        print(f"  -> Wrote manifest summary to {manifest_p}")

    print(
        f"[DONE] Retargeting complete: CMU={len(cmu_clips)} clips, "
        f"External={len(ext_clips)} clips (M2M CC0={len(m2m_clips)} + ACCAD CC-BY={len(accad_clips)})"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
