class_name ModularAvatarAssembler
extends Node3D

## HeroCraft (BioForge Studio) — Runtime Modular 3D Avatar Assembler (1812 P0 Standard)
## Shared Mannequin (Skeleton3D) + 2-Stage Lego Head & Crown Wig Socket + Bone-Shared Garment Layering
## with Body Sub-Mesh Occlusion Masking (0% skin-through-cloth clipping under extreme joint bends).

enum BodyRegionMask {
	NONE = 0,
	UPPER_ARMS = 1,
	FOREARMS = 2,
	TORSO_INNER = 4,
	THIGHS = 8,
	CALVES = 16,
	FEET = 32,
}

enum GarmentSlot {
	TOP,
	BOTTOM,
	COAT,
	GLOVES,
	SHOES,
	BACK_PROP,
}

enum BodyPreset {
	AGILE,
	BALANCED,
	HEAVY,
}

const MAX_ASSEMBLED_TRIS: int = 65000
const RECOMMENDED_PC_MIN_TRIS: int = 15000
const RECOMMENDED_PC_MAX_TRIS: int = 45000
const TARGET_MIN_TRIS: int = 8500
const MIN_LOWPOLY_REJECT_TRIS: int = 1500
const MANNEQUIN_MIN_TRIS: int = 4000
const MANNEQUIN_MAX_TRIS: int = 4900
const UPPER_ARMS_MIN_TRIS: int = 450
const FOREARMS_MIN_TRIS: int = 350
const NECK_SEAM_STANDARD_Y: float = 1.38
const HEAD_WIG_SOCKET_LOCAL_OFFSET := Vector3(0.0, 0.165, 0.0)
const HEAD_WIG_SOCKET_NAME := "Head_Wig_Socket"
const MODULAR_SOCKET_CALIBRATION_PATH := "res://assets/models/avatar_v3/avatar_v3_manifest.json"
const UNIFIED_CHARS_MANIFEST_PATH := "res://assets/models/avatar_v3/avatar_v3_manifest.json"
const UNIFIED_FACE_TEX_FMT := "res://assets/textures/avatar_v3_faces/%s.png"
const AVATAR_V3_FACE_PRESETS: Array[String] = [
	"face_01_default",
	"face_02_bright_smile",
	"face_03_fierce_combat",
	"face_04_cool_calm",
	"face_05_playful",
]
const UNIFIED_WIG_REF_CR_W := 0.2175
const UNIFIED_WIG_REF_CR_D := 0.1485

# Constitutional 5-Law Clean-Quad Avatar v3 (CC0 VRoid + Parametric 6-Body + Head Socket Lock)
const UNIFIED_BASE_CHARS := {
	"body_female_agile": "res://assets/models/avatar_v3/01_bodies/body_female_agile.glb",
	"body_female_balanced": "res://assets/models/avatar_v3/01_bodies/body_female_balanced.glb",
	"body_female_heavy": "res://assets/models/avatar_v3/01_bodies/body_female_heavy.glb",
	"body_male_agile": "res://assets/models/avatar_v3/01_bodies/body_male_agile.glb",
	"body_male_balanced": "res://assets/models/avatar_v3/01_bodies/body_male_balanced.glb",
	"body_male_heavy": "res://assets/models/avatar_v3/01_bodies/body_male_heavy.glb",
}
const UNIFIED_TECHWEAR_CHARS := {
	"female": "res://assets/models/avatar_v3/01_bodies/body_female_balanced.glb",
	"male": "res://assets/models/avatar_v3/01_bodies/body_male_balanced.glb",
}
const UNIFIED_HAIRS := {
	"hair_01_spiky_short": "res://assets/models/avatar_v3/02_hairs/hair_01_spiky_short.glb",
	"hair_02_bob_cut": "res://assets/models/avatar_v3/02_hairs/hair_02_bob_cut.glb",
	"hair_03_high_ponytail": "res://assets/models/avatar_v3/02_hairs/hair_03_high_ponytail.glb",
	"hair_04_long_straight": "res://assets/models/avatar_v3/02_hairs/hair_04_long_straight.glb",
	"hair_05_wolf_cut": "res://assets/models/avatar_v3/02_hairs/hair_05_wolf_cut.glb",
	"hair_06_twin_tails": "res://assets/models/avatar_v3/02_hairs/hair_06_twin_tails.glb",
}

# Backwards-compatible legacy ID -> Avatar v3 Tapered Hair mapping (zero broken player saves!)
const LEGACY_WIG_TO_UNIFIED_HAIR := {
	"wig_01_spiky_short": "hair_01_spiky_short",
	"wig_02_bob_cut": "hair_02_bob_cut",
	"wig_03_high_ponytail": "hair_03_high_ponytail",
	"wig_04_long_straight": "hair_04_long_straight",
	"wig_05_wavy_medium": "hair_04_long_straight",
	"wig_06_wolf_cut": "hair_05_wolf_cut",
	"wig_07_undercut_slick": "hair_01_spiky_short",
	"wig_08_curly_afro": "hair_05_wolf_cut",
	"wig_09_twin_tails": "hair_06_twin_tails",
	"wig_10_messy_bun": "hair_03_high_ponytail",
}

# Clean-Quad Avatar v3 Character & Hair Catalogs (all legacy broken models quarantined!)
const MODULAR_V2_BODIES := {
	"body_male_agile": "res://assets/models/avatar_v3/01_bodies/body_male_agile.glb",
	"body_male_balanced": "res://assets/models/avatar_v3/01_bodies/body_male_balanced.glb",
	"body_male_heavy": "res://assets/models/avatar_v3/01_bodies/body_male_heavy.glb",
	"body_female_agile": "res://assets/models/avatar_v3/01_bodies/body_female_agile.glb",
	"body_female_balanced": "res://assets/models/avatar_v3/01_bodies/body_female_balanced.glb",
	"body_female_heavy": "res://assets/models/avatar_v3/01_bodies/body_female_heavy.glb",
}

const MODULAR_V2_HEADS := {
	"head_male_01_standard": "res://assets/models/avatar_v3/01_bodies/body_male_balanced.glb",
	"head_male_02_sharp": "res://assets/models/avatar_v3/01_bodies/body_male_agile.glb",
	"head_male_03_broad": "res://assets/models/avatar_v3/01_bodies/body_male_heavy.glb",
	"head_male_04_mature": "res://assets/models/avatar_v3/01_bodies/body_male_balanced.glb",
	"head_male_05_youth": "res://assets/models/avatar_v3/01_bodies/body_male_agile.glb",
	"head_female_01_standard": "res://assets/models/avatar_v3/01_bodies/body_female_balanced.glb",
	"head_female_02_soft": "res://assets/models/avatar_v3/01_bodies/body_female_heavy.glb",
	"head_female_03_sharp": "res://assets/models/avatar_v3/01_bodies/body_female_agile.glb",
	"head_female_04_mature": "res://assets/models/avatar_v3/01_bodies/body_female_balanced.glb",
	"head_female_05_cute": "res://assets/models/avatar_v3/01_bodies/body_female_agile.glb",
}

const MODULAR_V2_WIGS := {
	"wig_01_spiky_short": "res://assets/models/avatar_v3/02_hairs/hair_01_spiky_short.glb",
	"wig_02_bob_cut": "res://assets/models/avatar_v3/02_hairs/hair_02_bob_cut.glb",
	"wig_03_high_ponytail": "res://assets/models/avatar_v3/02_hairs/hair_03_high_ponytail.glb",
	"wig_04_long_straight": "res://assets/models/avatar_v3/02_hairs/hair_04_long_straight.glb",
	"wig_05_wavy_medium": "res://assets/models/avatar_v3/02_hairs/hair_04_long_straight.glb",
	"wig_06_wolf_cut": "res://assets/models/avatar_v3/02_hairs/hair_05_wolf_cut.glb",
	"wig_07_undercut_slick": "res://assets/models/avatar_v3/02_hairs/hair_01_spiky_short.glb",
	"wig_08_curly_afro": "res://assets/models/avatar_v3/02_hairs/hair_05_wolf_cut.glb",
	"wig_09_twin_tails": "res://assets/models/avatar_v3/02_hairs/hair_06_twin_tails.glb",
	"wig_10_messy_bun": "res://assets/models/avatar_v3/02_hairs/hair_03_high_ponytail.glb",
}

# Clean-Quad Avatar v3 default aliases
const MODULAR_FEMALE_MANNEQUIN_GLB := "res://assets/models/avatar_v3/01_bodies/body_female_balanced.glb"
const MODULAR_FEMALE_HEAD_01_GLB := ""
const MODULAR_WIG_02_BOB_GLB := "res://assets/models/avatar_v3/02_hairs/hair_02_bob_cut.glb"
const MODULAR_FEMALE_OUTFIT_01_GLB := ""

const MODULAR_MALE_MANNEQUIN_GLB := "res://assets/models/avatar_v3/01_bodies/body_male_balanced.glb"
const MODULAR_MALE_HEAD_01_GLB := ""
const MODULAR_MALE_WIG_01_GLB := "res://assets/models/avatar_v3/02_hairs/hair_01_spiky_short.glb"
const MODULAR_MALE_OUTFIT_01_GLB := ""

const BASE_FIGHTER_GLB_PATH := "res://assets/models/base_fighter.glb"
const UAL2_COMBAT_GLB_PATH := "res://assets/models/animations/combat_ual2.glb"
const MIXAMO_CORE_COMBAT_GLB := "res://assets/models/animations/mixamo/mixamo_core_combat.glb"
const MIXAMO_CAPOEIRA_GLB := "res://assets/models/animations/mixamo/mixamo_capoeira.glb"
const MIXAMO_ACTION_ADVENTURE_GLB := "res://assets/models/animations/mixamo/mixamo_action_adventure.glb"
const CMU_MARTIAL_TRES := "res://assets/models/animations/emped_cmu_martial.tres"
const EXTERNAL_CC0_COMBAT_TRES := "res://assets/models/animations/emped_external_cc0_combat.tres"
const BONEMAP_JBIP_HUMANOID_PATH := "res://assets/models/animations/mixamo/bonemap_jbip_humanoid.tres"

const BASE_LOCOMOTION_CLIPS: PackedStringArray = [
	"Idle", "Sword_Idle", "Jog_Fwd", "Walk", "Sprint", "Jump", "Jump_Start", "Jump_Land",
	"Crouch_Idle", "Crouch_Fwd", "Roll", "Hit_Chest", "Hit_Head", "Death01",
	"Punch_Jab", "Punch_Cross", "Sword_Attack", "Spell_Simple_Idle", "Spell_Simple_Enter",
	"Spell_Simple_Shoot", "PickUp_Table",
]
const BASE_LOOPING_CLIPS: PackedStringArray = [
	"Idle", "Sword_Idle", "Jog_Fwd", "Walk", "Sprint", "Jump", "Crouch_Idle", "Spell_Simple_Idle",
]
const UAL2_ESSENTIAL_CLIPS: PackedStringArray = [
	"NinjaJump_Idle", "NinjaJump_Start", "NinjaJump_Land", "Sword_Block", "LayToIdle",
	"OverhandThrow", "Hit_Knockback", "Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C",
	"Sword_Dash", "Sword_Heavy_Combo", "Melee_Hook",
]
const UAL2_LOOPING_CLIPS: PackedStringArray = [
	"NinjaJump_Idle", "Sword_Block",
]
const MIXAMO_CORE_LOOP_CLIPS: PackedStringArray = [
	"Fighting_Idle", "Bouncing_Fight_Idle",
]
const CAPOEIRA_ESSENTIAL_CLIPS: PackedStringArray = [
	"martelo_2", "chapa_2", "bencao", "armada", "meia_lua_de_compasso",
	"chapa_giratoria_2", "ginga_forward", "ginga_backward", "au_to_role", "macaco_side", "au",
]
const CAPOEIRA_LOOP_CLIPS: PackedStringArray = [
	"ginga_variation_1", "ginga_variation_2", "ginga_variation_3",
	"ginga_forward", "ginga_backward", "ginga_sideways_1", "ginga_sideways_2",
]
const ACTION_ADVENTURE_ESSENTIAL_CLIPS: PackedStringArray = [
	"idle", "idle_2", "idle_3", "walking", "running", "run_to_stop",
	"jumping_up", "falling_idle", "hard_landing", "falling_to_roll", "cover_to_stand",
]
const ACTION_ADVENTURE_LOOP_CLIPS: PackedStringArray = [
	"idle", "idle_2", "idle_3", "idle_4", "idle_5", "walking", "running", "falling_idle",
	"crouched_sneaking_left", "crouched_sneaking_right", "left_cover_sneak", "right_cover_sneak",
]
const EXTERNAL_CC0_LOOP_CLIPS: PackedStringArray = [
	"m2m_fighting_stance",
]

const TOON_SHADER := preload("res://shaders/toon_character.gdshader")
const ANIME_CEL_SHADER := preload("res://shaders/anime_cel_avatar.gdshader")
const OUTLINE_SHADER := preload("res://shaders/toon_outline.gdshader")
const HERO_COLOR_SCRIPT := preload("res://scripts/rig/hero_color_script.gd")
const CLOTH_PAINTERLY_AO_PATH := "res://assets/textures/char/cloth_painterly_ao.png"

# 52-bone 1:1 mapping from HeroCraft DEF-* / SkeletonProfileHumanoid -> VRoid J_Bip_*
const DEF_TO_JBIP_MAP := {
	"DEF-hips": "J_Bip_C_Hips",
	"DEF-spine.001": "J_Bip_C_Spine",
	"DEF-spine.002": "J_Bip_C_Chest",
	"DEF-spine.003": "J_Bip_C_UpperChest",
	"DEF-neck": "J_Bip_C_Neck",
	"DEF-head": "J_Bip_C_Head",
	"DEF-shoulder.L": "J_Bip_L_Shoulder",
	"DEF-upper_arm.L": "J_Bip_L_UpperArm",
	"DEF-forearm.L": "J_Bip_L_LowerArm",
	"DEF-hand.L": "J_Bip_L_Hand",
	"DEF-thumb.01.L": "J_Bip_L_Thumb1",
	"DEF-thumb.02.L": "J_Bip_L_Thumb2",
	"DEF-thumb.03.L": "J_Bip_L_Thumb3",
	"DEF-f_index.01.L": "J_Bip_L_Index1",
	"DEF-f_index.02.L": "J_Bip_L_Index2",
	"DEF-f_index.03.L": "J_Bip_L_Index3",
	"DEF-f_middle.01.L": "J_Bip_L_Middle1",
	"DEF-f_middle.02.L": "J_Bip_L_Middle2",
	"DEF-f_middle.03.L": "J_Bip_L_Middle3",
	"DEF-f_ring.01.L": "J_Bip_L_Ring1",
	"DEF-f_ring.02.L": "J_Bip_L_Ring2",
	"DEF-f_ring.03.L": "J_Bip_L_Ring3",
	"DEF-f_pinky.01.L": "J_Bip_L_Little1",
	"DEF-f_pinky.02.L": "J_Bip_L_Little2",
	"DEF-f_pinky.03.L": "J_Bip_L_Little3",
	"DEF-shoulder.R": "J_Bip_R_Shoulder",
	"DEF-upper_arm.R": "J_Bip_R_UpperArm",
	"DEF-forearm.R": "J_Bip_R_LowerArm",
	"DEF-hand.R": "J_Bip_R_Hand",
	"DEF-thumb.01.R": "J_Bip_R_Thumb1",
	"DEF-thumb.02.R": "J_Bip_R_Thumb2",
	"DEF-thumb.03.R": "J_Bip_R_Thumb3",
	"DEF-f_index.01.R": "J_Bip_R_Index1",
	"DEF-f_index.02.R": "J_Bip_R_Index2",
	"DEF-f_index.03.R": "J_Bip_R_Index3",
	"DEF-f_middle.01.R": "J_Bip_R_Middle1",
	"DEF-f_middle.02.R": "J_Bip_R_Middle2",
	"DEF-f_middle.03.R": "J_Bip_R_Middle3",
	"DEF-f_ring.01.R": "J_Bip_R_Ring1",
	"DEF-f_ring.02.R": "J_Bip_R_Ring2",
	"DEF-f_ring.03.R": "J_Bip_R_Ring3",
	"DEF-f_pinky.01.R": "J_Bip_R_Little1",
	"DEF-f_pinky.02.R": "J_Bip_R_Little2",
	"DEF-f_pinky.03.R": "J_Bip_R_Little3",
	"DEF-thigh.L": "J_Bip_L_UpperLeg",
	"DEF-shin.L": "J_Bip_L_LowerLeg",
	"DEF-foot.L": "J_Bip_L_Foot",
	"DEF-toe.L": "J_Bip_L_ToeBase",
	"DEF-thigh.R": "J_Bip_R_UpperLeg",
	"DEF-shin.R": "J_Bip_R_LowerLeg",
	"DEF-foot.R": "J_Bip_R_Foot",
	"DEF-toe.R": "J_Bip_R_ToeBase",
}

# 52-bone 1:1 mapping from HeroCraft DEF-* -> Mixamo (Godot imports `mixamorig:` as `mixamorig_`)
const DEF_TO_MIXAMO_MAP := {
	"DEF-hips": "mixamorig_Hips",
	"DEF-spine.001": "mixamorig_Spine",
	"DEF-spine.002": "mixamorig_Spine1",
	"DEF-spine.003": "mixamorig_Spine2",
	"DEF-neck": "mixamorig_Neck",
	"DEF-head": "mixamorig_Head",
	"DEF-shoulder.L": "mixamorig_LeftShoulder",
	"DEF-upper_arm.L": "mixamorig_LeftArm",
	"DEF-forearm.L": "mixamorig_LeftForeArm",
	"DEF-hand.L": "mixamorig_LeftHand",
	"DEF-thumb.01.L": "mixamorig_LeftHandThumb1",
	"DEF-thumb.02.L": "mixamorig_LeftHandThumb2",
	"DEF-thumb.03.L": "mixamorig_LeftHandThumb3",
	"DEF-f_index.01.L": "mixamorig_LeftHandIndex1",
	"DEF-f_index.02.L": "mixamorig_LeftHandIndex2",
	"DEF-f_index.03.L": "mixamorig_LeftHandIndex3",
	"DEF-f_middle.01.L": "mixamorig_LeftHandMiddle1",
	"DEF-f_middle.02.L": "mixamorig_LeftHandMiddle2",
	"DEF-f_middle.03.L": "mixamorig_LeftHandMiddle3",
	"DEF-f_ring.01.L": "mixamorig_LeftHandRing1",
	"DEF-f_ring.02.L": "mixamorig_LeftHandRing2",
	"DEF-f_ring.03.L": "mixamorig_LeftHandRing3",
	"DEF-f_pinky.01.L": "mixamorig_LeftHandPinky1",
	"DEF-f_pinky.02.L": "mixamorig_LeftHandPinky2",
	"DEF-f_pinky.03.L": "mixamorig_LeftHandPinky3",
	"DEF-shoulder.R": "mixamorig_RightShoulder",
	"DEF-upper_arm.R": "mixamorig_RightArm",
	"DEF-forearm.R": "mixamorig_RightForeArm",
	"DEF-hand.R": "mixamorig_RightHand",
	"DEF-thumb.01.R": "mixamorig_RightHandThumb1",
	"DEF-thumb.02.R": "mixamorig_RightHandThumb2",
	"DEF-thumb.03.R": "mixamorig_RightHandThumb3",
	"DEF-f_index.01.R": "mixamorig_RightHandIndex1",
	"DEF-f_index.02.R": "mixamorig_RightHandIndex2",
	"DEF-f_index.03.R": "mixamorig_RightHandIndex3",
	"DEF-f_middle.01.R": "mixamorig_RightHandMiddle1",
	"DEF-f_middle.02.R": "mixamorig_RightHandMiddle2",
	"DEF-f_middle.03.R": "mixamorig_RightHandMiddle3",
	"DEF-f_ring.01.R": "mixamorig_RightHandRing1",
	"DEF-f_ring.02.R": "mixamorig_RightHandRing2",
	"DEF-f_ring.03.R": "mixamorig_RightHandRing3",
	"DEF-f_pinky.01.R": "mixamorig_RightHandPinky1",
	"DEF-f_pinky.02.R": "mixamorig_RightHandPinky2",
	"DEF-f_pinky.03.R": "mixamorig_RightHandPinky3",
	"DEF-thigh.L": "mixamorig_LeftUpLeg",
	"DEF-shin.L": "mixamorig_LeftLeg",
	"DEF-foot.L": "mixamorig_LeftFoot",
	"DEF-toe.L": "mixamorig_LeftToeBase",
	"DEF-thigh.R": "mixamorig_RightUpLeg",
	"DEF-shin.R": "mixamorig_RightLeg",
	"DEF-foot.R": "mixamorig_RightFoot",
	"DEF-toe.R": "mixamorig_RightToeBase",
}

const HEAD_BONE_CANDIDATES: PackedStringArray = [
	"mixamorig_Head",
	"mixamorig:Head",
	"J_Bip_C_Head",
	"Head",
	"DEF-spine.006",
	"DEF-head",
	"head",
]

const NECK_BONE_CANDIDATES: PackedStringArray = [
	"mixamorig_Neck",
	"mixamorig:Neck",
	"J_Bip_C_Neck",
	"Neck",
	"DEF-spine.005",
	"DEF-neck",
	"neck",
]

const HIPS_BONE_CANDIDATES: PackedStringArray = [
	"mixamorig_Hips",
	"mixamorig:Hips",
	"J_Bip_C_Hips",
	"Hips",
	"DEF-spine",
	"DEF-hips",
]

const UPPER_CHEST_CANDIDATES: PackedStringArray = [
	"mixamorig_Spine2",
	"mixamorig:Spine2",
	"J_Bip_C_UpperChest",
	"UpperChest",
	"J_Bip_C_Chest",
	"Chest",
	"DEF-spine.003",
	"DEF-spine.002",
]

const LEFT_UPPER_ARM_CANDIDATES: PackedStringArray = ["mixamorig_LeftArm", "mixamorig:LeftArm", "J_Bip_L_UpperArm", "LeftUpperArm", "DEF-upper_arm.L"]
const RIGHT_UPPER_ARM_CANDIDATES: PackedStringArray = ["mixamorig_RightArm", "mixamorig:RightArm", "J_Bip_R_UpperArm", "RightUpperArm", "DEF-upper_arm.R"]
const LEFT_LOWER_ARM_CANDIDATES: PackedStringArray = ["mixamorig_LeftForeArm", "mixamorig:LeftForeArm", "J_Bip_L_LowerArm", "LeftLowerArm", "DEF-forearm.L"]
const RIGHT_LOWER_ARM_CANDIDATES: PackedStringArray = ["mixamorig_RightForeArm", "mixamorig:RightForeArm", "J_Bip_R_LowerArm", "RightLowerArm", "DEF-forearm.R"]
const LEFT_UPPER_LEG_CANDIDATES: PackedStringArray = ["mixamorig_LeftUpLeg", "mixamorig:LeftUpLeg", "J_Bip_L_UpperLeg", "LeftUpperLeg", "DEF-thigh.L"]
const RIGHT_UPPER_LEG_CANDIDATES: PackedStringArray = ["mixamorig_RightUpLeg", "mixamorig:RightUpLeg", "J_Bip_R_UpperLeg", "RightUpperLeg", "DEF-thigh.R"]
const LEFT_LOWER_LEG_CANDIDATES: PackedStringArray = ["mixamorig_LeftLeg", "mixamorig:LeftLeg", "J_Bip_L_LowerLeg", "LeftLowerLeg", "DEF-shin.L"]
const RIGHT_LOWER_LEG_CANDIDATES: PackedStringArray = ["mixamorig_RightLeg", "mixamorig:RightLeg", "J_Bip_R_LowerLeg", "RightLowerLeg", "DEF-shin.R"]

const REGION_KEYWORDS := {
	BodyRegionMask.UPPER_ARMS: ["mannequin_upper_arm", "mannequin_upper_arms", "body_upper_arm", "upper_arms", "upperarm"],
	BodyRegionMask.FOREARMS: ["mannequin_forearm", "mannequin_forearms", "body_forearm", "forearms", "lowerarm"],
	BodyRegionMask.TORSO_INNER: ["mannequin_torso", "body_torso", "torso_inner", "mannequin_chest"],
	BodyRegionMask.THIGHS: ["mannequin_thigh", "mannequin_thighs", "body_thigh", "thighs", "upperleg"],
	BodyRegionMask.CALVES: ["mannequin_calf", "mannequin_calves", "body_calf", "calves", "shin", "lowerleg"],
	BodyRegionMask.FEET: ["mannequin_foot", "mannequin_feet", "body_feet", "feet"],
}

var _mannequin_root: Node3D = null
var _skeleton: Skeleton3D = null
var _head_bone_idx: int = -1
var _neck_bone_idx: int = -1
var _head_wig_socket: BoneAttachment3D = null
var _wig_mount_pivot: Node3D = null
var _rigid_head_mount: Node3D = null

var _calibrated_neck_seam_y: float = NECK_SEAM_STANDARD_Y
var _avatar_scale_ratio: float = 1.0
var _active_body_preset: BodyPreset = BodyPreset.BALANCED
var _active_body_mask: int = BodyRegionMask.NONE

# BodyRegionMask bit -> Array[MeshInstance3D]
var _body_region_meshes: Dictionary = {}
# Array[MeshInstance3D] for always-visible mannequin parts (neck collar, 5-finger hands)
var _always_visible_mannequin_meshes: Array[MeshInstance3D] = []
# Active swapped head nodes (either skinned children of _skeleton or rigid children of _rigid_head_mount)
var _active_head_nodes: Array[Node3D] = []
var _active_head_mode: String = ""
# Active wig node inside _wig_mount_pivot
var _active_wig_node: Node3D = null
# GarmentSlot -> { "meshes": Array[MeshInstance3D], "props": Array[Node3D], "mask": int }
var _equipped_garments: Dictionary = {}

# Cached rest transforms for clean pose / preset resets
var _base_bone_rests: Dictionary = {}
var _anim_player: AnimationPlayer = null
var _is_def_remapped: bool = false
var _loaded_gender: String = ""
var _loaded_from_glb: bool = false
var _cached_preset_root_scale: Vector3 = Vector3.ONE
var _cached_preset_bone_scales: Dictionary = {}
var _active_toon_mats: Array[ShaderMaterial] = []
var _loaded_v2_body_id: String = ""
var _loaded_v2_head_id: String = ""
var _loaded_v2_wig_id: String = ""
var _picked_tints: Dictionary = {}  # My Page skin/hair tint, re-applied on every palette pass over this body
var _head_skin_tint: Color = Color.WHITE
var _use_neck_socket_for_head: bool = false
var _active_head_cal_xform: Transform3D = Transform3D.IDENTITY
var _active_wig_cal_xform: Transform3D = Transform3D.IDENTITY
var _is_unified_char: bool = false
var _loaded_unified_char_id: String = ""
var _active_outfit_id: String = "base"
var _active_face_preset_idx: int = 0
var _active_face_mat: ShaderMaterial = null
var _active_unified_cfg: Dictionary = {}

static var _jbip_to_def_cache: Dictionary = {}
static var _mixamo_to_def_cache: Dictionary = {}
static var _socket_calibration_cache: Dictionary = {}
static var _unified_manifest_cache: Dictionary = {}
static var _unified_face_tex_cache: Dictionary = {}
static var _shared_fighter_libs_by_gender: Dictionary = {}
static var _shared_fighter_partial_libs: Dictionary = {}
static var _shared_anim_tres_cache: Dictionary = {}
static var _shared_glb_packed_cache: Dictionary = {}
static var _fully_warmed_bodies: Dictionary = {}

const FIGHTER_ANIM_LIB_KEYS: PackedStringArray = [
	"",
	"ual2",
	"mixamo",
	"mixamo_capoeira",
	"mixamo_action_adventure",
	"cmu",
	"ext",
	"cr",
]


func is_unified_character() -> bool:
	return _is_unified_char


static func load_unified_chars_manifest(force_reload: bool = false) -> Dictionary:
	if not force_reload and not _unified_manifest_cache.is_empty():
		return _unified_manifest_cache
	var abs_path := ProjectSettings.globalize_path(UNIFIED_CHARS_MANIFEST_PATH)
	if not FileAccess.file_exists(abs_path):
		return {}
	var txt := FileAccess.get_file_as_string(abs_path)
	if txt.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		_unified_manifest_cache = parsed as Dictionary
		return _unified_manifest_cache
	return {}


static func _load_unified_face_texture(_gender: String, preset_idx: int) -> Texture2D:
	var idx := clampi(preset_idx, 0, AVATAR_V3_FACE_PRESETS.size() - 1)
	var preset_name := AVATAR_V3_FACE_PRESETS[idx]
	if _unified_face_tex_cache.has(preset_name):
		return _unified_face_tex_cache[preset_name] as Texture2D
	var res_path := UNIFIED_FACE_TEX_FMT % preset_name
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = ResourceLoader.load(res_path) as Texture2D
	if tex == null:
		var abs_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			var img := Image.load_from_file(abs_p)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_unified_face_tex_cache[preset_name] = tex
	return tex


static func _resolve_unified_char_path(body_id: String, outfit_id: String) -> String:
	var o := outfit_id.strip_edges().to_lower()
	var g := "female" if body_id.contains("_female_") else "male"
	if o == "techwear":
		var tp := String(UNIFIED_TECHWEAR_CHARS.get(g, ""))
		if not tp.is_empty() and _asset_exists(tp):
			return tp
	var bp := String(UNIFIED_BASE_CHARS.get(body_id, ""))
	if not bp.is_empty() and _asset_exists(bp):
		return bp
	return ""


func _apply_vrm_face_expression(preset_idx: int) -> void:
	if _mannequin_root == null:
		return
	var targets := {
		0: {},
		1: {"Fcl_ALL_Joy": 0.62, "Fcl_MTH_Joy": 0.55, "Fcl_BRW_Joy": 0.45},
		2: {"Fcl_ALL_Angry": 0.68, "Fcl_BRW_Angry": 0.85, "Fcl_MTH_Angry": 0.35},
		3: {"Fcl_BRW_Sorrow": 0.22, "Fcl_EYE_Close": 0.14},
		4: {"Fcl_ALL_Fun": 0.68, "Fcl_MTH_Fun": 0.60, "Fcl_BRW_Fun": 0.45},
	}
	var weights: Dictionary = targets.get(clampi(preset_idx, 0, 4), {}) as Dictionary
	for mi in _collect_mesh_instances(_mannequin_root):
		if mi.mesh == null or mi.get_blend_shape_count() <= 0:
			continue
		for bi in range(mi.get_blend_shape_count()):
			var bname := String(mi.mesh.get_blend_shape_name(bi))
			mi.set_blend_shape_value(bi, float(weights.get(bname, 0.0)))


func set_face_preset(idx: int) -> bool:
	_active_face_preset_idx = clampi(idx, 0, 4)
	_apply_vrm_face_expression(_active_face_preset_idx)
	if not _is_unified_char or not is_instance_valid(_active_face_mat):
		return false
	var tex := _load_unified_face_texture(_loaded_gender, _active_face_preset_idx)
	if tex == null:
		return false
	_active_face_mat.set_shader_parameter("albedo_tex", tex)
	_active_face_mat.set_shader_parameter("use_albedo_tex", 1.0)
	return true


func set_face_uv_transform(eye_xf: Dictionary) -> bool:
	if not _is_unified_char or not is_instance_valid(_active_face_mat):
		return false
	var sc := clampf(float(eye_xf.get("scale", 1.0)), 0.80, 1.25)
	var oy := clampf(float(eye_xf.get("offset_y", 0.0)), -0.15, 0.15)
	var inv_s := 1.0 / sc
	# Keep face centered around (0.5, 0.48) when scaling/shifting vertically
	var u_min := 0.5 - 0.5 * inv_s
	var v_min := 0.48 - 0.48 * inv_s - oy * 0.45
	_active_face_mat.set_shader_parameter("face_uv_rect", Vector4(u_min, v_min, inv_s, inv_s))
	return true


func set_unified_outfit(outfit_id: String) -> bool:
	var norm_o := outfit_id.strip_edges().to_lower()
	if norm_o.is_empty():
		norm_o = "base"
	if norm_o == _active_outfit_id and _is_unified_char:
		return true
	_active_outfit_id = norm_o
	if _loaded_v2_body_id.is_empty():
		return false
	var target_path := _resolve_unified_char_path(_loaded_v2_body_id, norm_o)
	if target_path.is_empty():
		return false
	var target_cid := target_path.get_file().get_basename()
	if target_cid == _loaded_unified_char_id and _is_unified_char:
		return true
	var cfg := _active_unified_cfg.duplicate(true)
	cfg["body_id"] = _loaded_v2_body_id
	cfg["outfit_id"] = norm_o
	cfg["face_preset_idx"] = _active_face_preset_idx
	if not cfg.has("wig_id"):
		cfg["wig_id"] = _loaded_v2_wig_id
	var res := assemble_modular_v2(cfg)
	return bool(res.get("ok", false))


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_animation_player() -> AnimationPlayer:
	return _anim_player


func get_head_wig_socket() -> BoneAttachment3D:
	return _head_wig_socket


func get_wig_mount_pivot() -> Node3D:
	return _wig_mount_pivot


func get_calibrated_neck_seam_y() -> float:
	return _calibrated_neck_seam_y


func get_active_body_preset() -> BodyPreset:
	return _active_body_preset


func get_loaded_gender() -> String:
	return _loaded_gender


func is_def_remapped() -> bool:
	return _is_def_remapped


func get_active_toon_materials() -> Array[ShaderMaterial]:
	return _active_toon_mats


func sync_sockets() -> void:
	if is_instance_valid(_head_wig_socket) and _head_wig_socket.get_parent() == _skeleton:
		_head_wig_socket.on_skeleton_update()


func reapply_active_body_preset_scales() -> void:
	if _mannequin_root != null:
		_mannequin_root.scale = _cached_preset_root_scale
	if _skeleton == null or _cached_preset_bone_scales.is_empty():
		return
	var b_cnt := _skeleton.get_bone_count()
	for b_idx_v in _cached_preset_bone_scales.keys():
		var bi := int(b_idx_v)
		if bi >= 0 and bi < b_cnt:
			_skeleton.set_bone_pose_scale(bi, _cached_preset_bone_scales[b_idx_v] as Vector3)


static func _get_jbip_to_def_map() -> Dictionary:
	if not _jbip_to_def_cache.is_empty():
		return _jbip_to_def_cache
	for def_k in DEF_TO_JBIP_MAP.keys():
		var jbip_v: String = DEF_TO_JBIP_MAP[def_k]
		_jbip_to_def_cache[jbip_v] = def_k
	return _jbip_to_def_cache


static func _get_mixamo_to_def_map() -> Dictionary:
	if not _mixamo_to_def_cache.is_empty():
		return _mixamo_to_def_cache
	for def_k in DEF_TO_MIXAMO_MAP.keys():
		var mx_v: String = DEF_TO_MIXAMO_MAP[def_k]
		_mixamo_to_def_cache[mx_v] = def_k
		_mixamo_to_def_cache[mx_v.replace("mixamorig_", "mixamorig:")] = def_k
	return _mixamo_to_def_cache


static func load_socket_calibration(force_reload: bool = false) -> Dictionary:
	if not force_reload and not _socket_calibration_cache.is_empty():
		return _socket_calibration_cache
	var abs_path := ProjectSettings.globalize_path(MODULAR_SOCKET_CALIBRATION_PATH)
	if not FileAccess.file_exists(abs_path):
		return {}
	var txt := FileAccess.get_file_as_string(abs_path)
	if txt.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		_socket_calibration_cache = parsed as Dictionary
		return _socket_calibration_cache
	return {}


static func get_modular_v2_catalog() -> Dictionary:
	return {
		"version": "2.0.0",
		"calibration_path": MODULAR_SOCKET_CALIBRATION_PATH,
		"bodies": MODULAR_V2_BODIES.keys(),
		"heads": MODULAR_V2_HEADS.keys(),
		"wigs": MODULAR_V2_WIGS.keys(),
		"body_paths": MODULAR_V2_BODIES.duplicate(),
		"head_paths": MODULAR_V2_HEADS.duplicate(),
		"wig_paths": MODULAR_V2_WIGS.duplicate(),
	}


func get_active_modular_v2_config() -> Dictionary:
	var arch := "agile" if _loaded_v2_body_id.contains("agile") else ("heavy" if _loaded_v2_body_id.contains("heavy") else "balanced")
	return {
		"body_id": _loaded_v2_body_id,
		"head_id": _loaded_v2_head_id,
		"wig_id": _loaded_v2_wig_id,
		"gender": _loaded_gender,
		"archetype": arch,
		"head_skin_tint": _head_skin_tint,
		"socket_bone": _head_wig_socket.bone_name if is_instance_valid(_head_wig_socket) else "",
	}


static func _infer_v2_id_from_path(path_str: String, catalog: Dictionary) -> String:
	if catalog.has(path_str):
		return path_str
	for k in catalog.keys():
		if String(catalog[k]) == path_str:
			return String(k)
	var fname := path_str.get_file().get_basename()
	if catalog.has(fname):
		return fname
	return ""


static func _vec3_from_json_arr(arr: Variant, fallback: Vector3) -> Vector3:
	if arr is Array and (arr as Array).size() >= 3:
		var a := arr as Array
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return fallback


static func _color_from_json_arr(arr: Variant, fallback: Color) -> Color:
	if arr is Array and (arr as Array).size() >= 3:
		var a := arr as Array
		return Color(float(a[0]), float(a[1]), float(a[2]), 1.0)
	return fallback


static func _asset_exists(res_path: String) -> bool:
	if res_path.is_empty():
		return false
	if ResourceLoader.exists(res_path):
		return true
	var abs_p := ProjectSettings.globalize_path(res_path) if res_path.begins_with("res://") else res_path
	return FileAccess.file_exists(abs_p)


static func has_male_v3_assets() -> bool:
	return _asset_exists(MODULAR_MALE_MANNEQUIN_GLB)


func load_mannequin_from_glb(glb_path: String) -> bool:
	var resolved_path := String(MODULAR_V2_BODIES.get(glb_path, glb_path))
	var loaded_root := _instantiate_from_glb_or_scene(resolved_path)
	if loaded_root == null:
		push_error("ModularAvatarAssembler: Failed to load mannequin GLB at '%s'" % resolved_path)
		return false
	var ok := setup_mannequin_from_node(loaded_root)
	if ok:
		_loaded_from_glb = true
		var inferred_body := _infer_v2_id_from_path(resolved_path, MODULAR_V2_BODIES)
		if not inferred_body.is_empty():
			_loaded_v2_body_id = inferred_body
			_loaded_gender = "female" if inferred_body.contains("_female_") else "male"
			_use_neck_socket_for_head = true
			_ensure_head_and_wig_sockets()
	return ok


func setup_mannequin_from_node(root_node: Node3D) -> bool:
	if root_node == null:
		return false

	_clear_all_state()
	_mannequin_root = root_node
	if _mannequin_root.get_parent() != self:
		add_child(_mannequin_root)

	_skeleton = _find_first_skeleton(_mannequin_root)
	if _skeleton == null:
		push_error("ModularAvatarAssembler: No Skeleton3D found inside mannequin root.")
		return false

	_cache_skeleton_rest_poses()
	_head_bone_idx = _find_bone_by_candidates(_skeleton, HEAD_BONE_CANDIDATES)
	_neck_bone_idx = _find_bone_by_candidates(_skeleton, NECK_BONE_CANDIDATES)
	_calibrate_neck_and_scale()
	_register_mannequin_region_meshes()
	_ensure_head_and_wig_sockets()
	_recompute_body_mask()
	return true


func _world_scale_to_bone_local(b_idx: int, world_scl: Vector3) -> Vector3:
	if _skeleton == null or b_idx < 0:
		return world_scl
	var gb := _skeleton.get_bone_global_rest(b_idx).basis.orthonormalized()
	var ax_x := Vector3(absf(gb.x.x), absf(gb.x.y), absf(gb.x.z))
	var ax_y := Vector3(absf(gb.y.x), absf(gb.y.y), absf(gb.y.z))
	var ax_z := Vector3(absf(gb.z.x), absf(gb.z.y), absf(gb.z.z))
	return Vector3(ax_x.dot(world_scl), ax_y.dot(world_scl), ax_z.dot(world_scl))


func apply_body_preset(preset: BodyPreset) -> Dictionary:
	_active_body_preset = preset
	if _skeleton == null:
		return {"ok": false, "error": "NO_SKELETON"}

	_cached_preset_bone_scales.clear()
	for b_idx in range(_skeleton.get_bone_count()):
		_skeleton.set_bone_pose_scale(b_idx, Vector3.ONE)

	# Modular v2 sculpted 6-body meshes already carry authentic agile/balanced/heavy anatomy;
	# preserve 1:1 sculpted proportions & neck-seam integrity instead of bone-stretching.
	if not _loaded_v2_body_id.is_empty():
		_cached_preset_root_scale = Vector3.ONE
		if _mannequin_root != null:
			_mannequin_root.scale = Vector3.ONE
		_refresh_wig_socket_alignment()
		return {
			"ok": true,
			"preset": preset,
			"root_scale": Vector3.ONE,
			"chest_scale": Vector3.ONE,
			"sculpted_v2_body": _loaded_v2_body_id,
			"head_wig_socket_valid": is_instance_valid(_head_wig_socket),
		}

	var root_scale := Vector3.ONE
	var chest_world := Vector3.ONE
	var arm_world := Vector3.ONE
	var leg_world := Vector3.ONE
	var desired_head_world := Vector3.ONE
	var slim_weight := 0.0
	var bulk_weight := 0.0

	match preset:
		BodyPreset.AGILE:
			root_scale = Vector3(0.92, 1.03, 0.92)
			chest_world = Vector3(0.95, 1.0, 0.94)
			arm_world = Vector3(0.94, 1.02, 0.94)
			leg_world = Vector3(0.95, 1.02, 0.95)
			desired_head_world = Vector3(0.99, 0.99, 0.99)
			slim_weight = 1.0
		BodyPreset.BALANCED:
			root_scale = Vector3.ONE
			chest_world = Vector3.ONE
			arm_world = Vector3.ONE
			leg_world = Vector3.ONE
			desired_head_world = Vector3.ONE
		BodyPreset.HEAVY:
			root_scale = Vector3(1.16, 1.04, 1.16)
			chest_world = Vector3(1.13, 1.02, 1.15)
			arm_world = Vector3(1.12, 1.0, 1.12)
			leg_world = Vector3(1.11, 1.0, 1.11)
			desired_head_world = Vector3(1.03, 1.02, 1.03)
			bulk_weight = 1.0

	_cached_preset_root_scale = root_scale
	if _mannequin_root != null:
		_mannequin_root.scale = root_scale

	for pair in [
		[UPPER_CHEST_CANDIDATES, chest_world],
		[LEFT_UPPER_ARM_CANDIDATES, arm_world],
		[RIGHT_UPPER_ARM_CANDIDATES, arm_world],
		[LEFT_UPPER_LEG_CANDIDATES, leg_world],
		[RIGHT_UPPER_LEG_CANDIDATES, leg_world],
	]:
		var idx := _find_bone_by_candidates(_skeleton, pair[0] as PackedStringArray)
		if idx >= 0:
			var local_s := _world_scale_to_bone_local(idx, pair[1] as Vector3)
			_skeleton.set_bone_pose_scale(idx, local_s)
			_cached_preset_bone_scales[idx] = local_s

	# Keep neck & head crisp and un-pancaked in world space (axis-permutation safe across J_Bip_C_Neck & J_Bip_C_Head)
	var cum_torso := Vector3(
		maxf(root_scale.x * chest_world.x, 0.001),
		maxf(root_scale.y * chest_world.y, 0.001),
		maxf(root_scale.z * chest_world.z, 0.001)
	)
	var comp_world := Vector3(
		desired_head_world.x / cum_torso.x,
		desired_head_world.y / cum_torso.y,
		desired_head_world.z / cum_torso.z
	)
	var head_comp_target := _neck_bone_idx if _neck_bone_idx >= 0 else _head_bone_idx
	if head_comp_target >= 0 and preset != BodyPreset.BALANCED:
		var comp_local := _world_scale_to_bone_local(head_comp_target, comp_world)
		_skeleton.set_bone_pose_scale(head_comp_target, comp_local)
		_cached_preset_bone_scales[head_comp_target] = comp_local

	# Optional BlendShape / ShapeKey synchronization across all shared meshes
	for mi in _collect_all_avatar_meshes():
		_apply_optional_blend_shape(mi, "body_slim", slim_weight)
		_apply_optional_blend_shape(mi, "body_bulk", bulk_weight)

	_refresh_wig_socket_alignment()
	return {
		"ok": true,
		"preset": preset,
		"root_scale": root_scale,
		"chest_scale": chest_world,
		"head_wig_socket_valid": is_instance_valid(_head_wig_socket),
	}


func swap_head(head_source: Variant, skin_mode: String = "skinned", neck_seam_y: float = -1.0) -> bool:
	if _skeleton == null:
		return false
	_ensure_head_and_wig_sockets()

	var resolved_head_src: Variant = MODULAR_V2_HEADS.get(String(head_source), head_source) if head_source is String else head_source
	if resolved_head_src is String and (String(resolved_head_src).is_empty() or _is_unified_char):
		for old_node in _active_head_nodes:
			if is_instance_valid(old_node):
				old_node.free()
		_active_head_nodes.clear()
		if head_source is String and MODULAR_V2_HEADS.has(String(head_source)):
			_loaded_v2_head_id = String(head_source)
		return true
	var incoming := _resolve_source_node(resolved_head_src)
	if incoming == null:
		return false

	# Clear swap_head owner warning as well
	for old_node in _active_head_nodes:
		if is_instance_valid(old_node):
			old_node.free()
	_active_head_nodes.clear()

	var target_seam_y := _calibrated_neck_seam_y if neck_seam_y < 0.0 else neck_seam_y
	var mode_lower := skin_mode.strip_edges().to_lower()
	var head_id := _infer_v2_id_from_path(String(head_source), MODULAR_V2_HEADS) if head_source is String else ""
	_loaded_v2_head_id = head_id

	# Auto-select rigid neck-socket mounting when a static Modular v2 head GLB (no Skeleton3D/Skin) is passed
	if mode_lower == "skinned":
		var check_skel := _find_first_skeleton(incoming)
		var check_meshes := _collect_mesh_instances(incoming)
		if check_skel == null and not _has_skinned_mesh(check_meshes):
			mode_lower = "rigid"

	if mode_lower == "skinned":
		var src_skel := _find_first_skeleton(incoming)
		var meshes := _collect_mesh_instances(incoming)
		if meshes.is_empty():
			if incoming.get_parent() == null:
				incoming.free()
			return false
		var min_y := INF
		for m in meshes:
			var aabb := m.get_aabb()
			if aabb.size.length_squared() > 0.000001:
				min_y = minf(min_y, aabb.position.y)
		var seam_delta_y := 0.0
		if neck_seam_y >= 0.0 and is_finite(min_y):
			seam_delta_y = target_seam_y - min_y

		for m in meshes:
			var rebound := _rebind_mesh_to_mannequin_skeleton(m, src_skel)
			if seam_delta_y != 0.0 and rebound.skin == null:
				rebound.position.y += seam_delta_y
			_active_head_nodes.append(rebound)
		_active_head_mode = "skinned"
		_active_head_cal_xform = Transform3D.IDENTITY
		if incoming.get_parent() == null and not _active_head_nodes.has(incoming):
			incoming.free()
	else:
		# Rigid Modular v2 Head / helmet mounted onto upright neck-aligned BoneAttachment3D socket
		if incoming.get_parent() != null:
			incoming.get_parent().remove_child(incoming)
		_rigid_head_mount.add_child(incoming)
		incoming.transform = Transform3D.IDENTITY
		_head_skin_tint = Color.WHITE
		_active_head_cal_xform = Transform3D.IDENTITY

		var applied_cal := false
		if not _loaded_v2_body_id.is_empty() and not head_id.is_empty():
			var cal := load_socket_calibration()
			var pairs: Dictionary = cal.get("body_head_pairs", {}) as Dictionary
			var pair_key := "%s__%s" % [_loaded_v2_body_id, head_id]
			if pairs.has(pair_key):
				var entry: Dictionary = pairs[pair_key] as Dictionary
				var pos := _vec3_from_json_arr(entry.get("position"), Vector3.ZERO)
				var rot_deg := _vec3_from_json_arr(entry.get("rotation_deg"), Vector3.ZERO)
				var scl := _vec3_from_json_arr(entry.get("scale"), Vector3.ONE)
				incoming.position = pos
				incoming.rotation_degrees = rot_deg
				incoming.scale = scl
				_active_head_cal_xform = incoming.transform
				_head_skin_tint = _color_from_json_arr(entry.get("head_skin_tint"), Color.WHITE)
				_apply_pbr_skin_tint(incoming, _head_skin_tint)
				applied_cal = true

		if not applied_cal and neck_seam_y >= 0.0 and _head_bone_idx >= 0:
			var head_y := _skeleton.get_bone_global_rest(_head_bone_idx).origin.y
			incoming.position.y += (target_seam_y - head_y)
			_active_head_cal_xform = incoming.transform
		_active_head_nodes.append(incoming)
		_active_head_mode = "rigid"

	_refresh_wig_socket_alignment()
	return not _active_head_nodes.is_empty()


func swap_wig(wig_source: Variant, local_offset: Vector3 = Vector3.ZERO) -> bool:
	if _skeleton == null:
		return false
	_ensure_head_and_wig_sockets()

	if is_instance_valid(_active_wig_node):
		if _active_wig_node.get_parent() != null:
			_active_wig_node.get_parent().remove_child(_active_wig_node)
		_active_wig_node.queue_free()
		_active_wig_node = null

	if wig_source == null or (wig_source is String and String(wig_source).is_empty()):
		_loaded_v2_wig_id = ""
		return true

	var wig_id := _infer_v2_id_from_path(String(wig_source), UNIFIED_HAIRS) if wig_source is String else ""
	if wig_id.is_empty() and wig_source is String:
		wig_id = _infer_v2_id_from_path(String(wig_source), MODULAR_V2_WIGS)
	var canonical_hair_id := String(LEGACY_WIG_TO_UNIFIED_HAIR.get(wig_id, wig_id))
	var resolved_wig: Variant = wig_source
	if wig_source is String:
		var ws := String(wig_source)
		var mapped_h := String(LEGACY_WIG_TO_UNIFIED_HAIR.get(ws, ws))
		if UNIFIED_HAIRS.has(mapped_h) and _asset_exists(String(UNIFIED_HAIRS[mapped_h])):
			resolved_wig = String(UNIFIED_HAIRS[mapped_h])
			canonical_hair_id = mapped_h
			wig_id = mapped_h
		elif MODULAR_V2_WIGS.has(ws):
			resolved_wig = String(MODULAR_V2_WIGS[ws])
	_loaded_v2_wig_id = wig_id

	var incoming := _resolve_source_node(resolved_wig)
	if incoming == null:
		return false

	# Strip any Skins from magnetic socket wigs so they ride cleanly on Head_Wig_Socket
	# and guarantee double-sided hair rendering (0% backface-culling holes at 360° grazing angles)
	for mi in _collect_mesh_instances(incoming):
		mi.skin = null
		mi.skeleton = NodePath("")
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var smat := mi.mesh.surface_get_material(s_idx)
				if smat is BaseMaterial3D:
					var bm := (smat as BaseMaterial3D).duplicate() as BaseMaterial3D
					bm.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(s_idx, bm)

	if incoming.get_parent() != null:
		incoming.get_parent().remove_child(incoming)
	_wig_mount_pivot.add_child(incoming)
	incoming.position = local_offset
	incoming.rotation = Vector3.ZERO
	incoming.scale = Vector3.ONE
	_active_wig_cal_xform = Transform3D.IDENTITY

	if _is_unified_char:
		# Mount Multi-View 3D Hair cleanly on unified character cranium in upright mixamorig_Head bone space
		# using exact pre-calibrated 48 `char_hair_pairs` from unified_chars_manifest.json!
		var u_man := load_unified_chars_manifest()
		var ch_pairs: Dictionary = u_man.get("char_hair_pairs", {}) as Dictionary
		var pair_key := "%s__%s" % [_loaded_unified_char_id, canonical_hair_id]
		if ch_pairs.has(pair_key):
			var p_ent: Dictionary = ch_pairs[pair_key] as Dictionary
			var h_pos := _vec3_from_json_arr(p_ent.get("position"), Vector3.ZERO)
			var h_rot := _vec3_from_json_arr(p_ent.get("rotation_deg"), Vector3.ZERO)
			var h_scl := _vec3_from_json_arr(p_ent.get("scale"), Vector3.ONE)
			var h_basis := Basis.from_euler(Vector3(deg_to_rad(h_rot.x), deg_to_rad(h_rot.y), deg_to_rad(h_rot.z))).scaled(h_scl)
			_active_wig_cal_xform = Transform3D(h_basis, h_pos)
			_refresh_wig_socket_alignment()
		else:
			var u_chars: Dictionary = u_man.get("characters", {}) as Dictionary
			var u_info: Dictionary = u_chars.get(_loaded_unified_char_id, {}) as Dictionary
			if not u_info.is_empty():
				var hb_org := _vec3_from_json_arr(u_info.get("head_bone_origin_gltf"), Vector3(0.0, 1.45, 0.0))
				var cr_ctr := _vec3_from_json_arr(u_info.get("cranium_center_gltf"), Vector3(0.0, 1.66, 0.0))
				var cr_w := float(u_info.get("cranium_width_x", UNIFIED_WIG_REF_CR_W))
				var cr_d := float(u_info.get("cranium_depth_z", UNIFIED_WIG_REF_CR_D))
				var rel_pos := (cr_ctr - hb_org) + Vector3(0.0, 0.004, 0.002)
				var sx := clampf((cr_w / UNIFIED_WIG_REF_CR_W) * 1.02, 0.84, 1.15)
				var sz := clampf((cr_d / UNIFIED_WIG_REF_CR_D) * 1.02, 0.84, 1.15)
				var sy := clampf((sx + sz) * 0.5, 0.84, 1.15)
				_active_wig_cal_xform = Transform3D(Basis.from_scale(Vector3(sx, sy, sz)), rel_pos)
				_refresh_wig_socket_alignment()
	elif not _loaded_v2_head_id.is_empty() and not wig_id.is_empty():
		var cal := load_socket_calibration()
		var hw_pairs: Dictionary = cal.get("head_wig_pairs", {}) as Dictionary
		var hw_key := "%s__%s" % [_loaded_v2_head_id, wig_id]
		if hw_pairs.has(hw_key):
			var entry: Dictionary = hw_pairs[hw_key] as Dictionary
			var w_pos := _vec3_from_json_arr(entry.get("position"), Vector3.ZERO)
			var w_rot_deg := _vec3_from_json_arr(entry.get("rotation_deg"), Vector3.ZERO)
			var w_scl := _vec3_from_json_arr(entry.get("scale"), Vector3.ONE)
			var w_basis := Basis.from_euler(Vector3(
				deg_to_rad(w_rot_deg.x),
				deg_to_rad(w_rot_deg.y),
				deg_to_rad(w_rot_deg.z)
			)).scaled(w_scl)
			_active_wig_cal_xform = Transform3D(w_basis, w_pos)
			_refresh_wig_socket_alignment()

	_active_wig_node = incoming
	return true


func equip_garment(slot: GarmentSlot, garment_source: Variant, occluded_regions: int = 0) -> Dictionary:
	if _skeleton == null:
		return {"ok": false, "error": "NO_SKELETON"}

	var incoming := _resolve_source_node(garment_source)
	if incoming == null:
		return {"ok": false, "error": "INVALID_GARMENT_SOURCE"}

	unequip_garment(slot)

	var src_skel := _find_first_skeleton(incoming)
	var raw_meshes := _collect_mesh_instances(incoming)
	if raw_meshes.is_empty():
		if incoming.get_parent() == null:
			incoming.free()
		return {"ok": false, "error": "NO_MESH_IN_GARMENT"}

	var compatibility := _check_bone_compatibility(src_skel, raw_meshes)
	var attached_meshes: Array[MeshInstance3D] = []
	var attached_props: Array[Node3D] = []

	if slot == GarmentSlot.BACK_PROP and src_skel == null and not _has_skinned_mesh(raw_meshes):
		var back_bone := _find_bone_by_candidates(_skeleton, UPPER_CHEST_CANDIDATES)
		var back_attach := BoneAttachment3D.new()
		back_attach.name = "BackPropSocket"
		if back_bone >= 0:
			back_attach.bone_name = _skeleton.get_bone_name(back_bone)
		_skeleton.add_child(back_attach)
		if incoming.get_parent() != null:
			incoming.get_parent().remove_child(incoming)
		back_attach.add_child(incoming)
		attached_props.append(back_attach)
		for m in _collect_mesh_instances(incoming):
			attached_meshes.append(m)
	else:
		for m in raw_meshes:
			var rebound := _rebind_mesh_to_mannequin_skeleton(m, src_skel)
			attached_meshes.append(rebound)
		if incoming.get_parent() == null and not (incoming is MeshInstance3D and attached_meshes.has(incoming as MeshInstance3D)):
			incoming.free()

	_equipped_garments[slot] = {
		"meshes": attached_meshes,
		"props": attached_props,
		"mask": occluded_regions,
		"compatible_bones": compatibility.get("matched_bones", 0),
	}
	_recompute_body_mask()

	return {
		"ok": true,
		"slot": slot,
		"mesh_count": attached_meshes.size(),
		"occluded_regions": occluded_regions,
		"active_body_mask": _active_body_mask,
		"matched_bones": compatibility.get("matched_bones", 0),
	}


func unequip_garment(slot: GarmentSlot) -> void:
	if not _equipped_garments.has(slot):
		return
	var entry: Dictionary = _equipped_garments[slot]
	var meshes: Array = entry.get("meshes", [])
	for m in meshes:
		if is_instance_valid(m):
			if m.get_parent() != null:
				m.get_parent().remove_child(m)
			m.free()
	var props: Array = entry.get("props", [])
	for p in props:
		if is_instance_valid(p):
			if p.get_parent() != null:
				p.get_parent().remove_child(p)
			p.free()
	_equipped_garments.erase(slot)
	_recompute_body_mask()


func get_active_body_mask() -> int:
	return _active_body_mask


func is_body_region_visible(region: int) -> bool:
	if not _body_region_meshes.has(region):
		return (_active_body_mask & region) == 0
	var list: Array = _body_region_meshes[region]
	if list.is_empty():
		return (_active_body_mask & region) == 0
	for m in list:
		if is_instance_valid(m) and m.visible:
			return true
	return false


func get_registered_body_region_count() -> int:
	var count := 0
	for region_bit in [
		BodyRegionMask.UPPER_ARMS,
		BodyRegionMask.FOREARMS,
		BodyRegionMask.TORSO_INNER,
		BodyRegionMask.THIGHS,
		BodyRegionMask.CALVES,
		BodyRegionMask.FEET,
	]:
		if _body_region_meshes.has(region_bit) and (_body_region_meshes[region_bit] as Array).size() > 0:
			count += 1
	return count


func get_visible_triangle_count() -> int:
	var total := 0
	for mi in _collect_all_avatar_meshes():
		if is_instance_valid(mi) and mi.is_visible_in_tree():
			total += _count_mesh_triangles(mi.mesh)
		elif is_instance_valid(mi) and not is_inside_tree() and _is_node_chain_visible(mi):
			total += _count_mesh_triangles(mi.mesh)
	return total


func get_total_loaded_triangle_count() -> int:
	var total := 0
	for mi in _collect_all_avatar_meshes():
		if is_instance_valid(mi):
			total += _count_mesh_triangles(mi.mesh)
	return total


func validate_assembly(enforce_lowpoly_floor: bool = false) -> Dictionary:
	var errors: Array[String] = []
	var all_garments_shared := true
	var garment_mesh_total := 0

	if _skeleton == null:
		errors.append("MISSING_SKELETON")
	if not is_instance_valid(_head_wig_socket) or _head_wig_socket.get_parent() != _skeleton:
		errors.append("MISSING_HEAD_WIG_SOCKET")

	for slot in _equipped_garments.keys():
		var entry: Dictionary = _equipped_garments[slot]
		if int(slot) == GarmentSlot.BACK_PROP and (entry.get("props", []) as Array).size() > 0:
			continue
		for m in entry.get("meshes", []):
			var mi := m as MeshInstance3D
			if not is_instance_valid(mi):
				all_garments_shared = false
				errors.append("INVALID_GARMENT_MESH")
				continue
			garment_mesh_total += 1
			if mi.get_parent() != _skeleton or mi.skeleton != NodePath(".."):
				all_garments_shared = false
				errors.append("GARMENT_SKELETON_MISMATCH:%s" % mi.name)

	var mask_ocult_ok := true
	for region_bit in _body_region_meshes.keys():
		var should_hide := (_active_body_mask & int(region_bit)) != 0
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi) and mi.visible == should_hide:
				mask_ocult_ok = false
				errors.append("MASK_VISIBILITY_MISMATCH:%d" % int(region_bit))

	var vis_tris := get_visible_triangle_count()
	var check_lowpoly := enforce_lowpoly_floor or _loaded_from_glb
	if check_lowpoly and vis_tris < MIN_LOWPOLY_REJECT_TRIS:
		errors.append("LOWPOLY_PRIMITIVE_REJECTED:%d<%d" % [vis_tris, MIN_LOWPOLY_REJECT_TRIS])
	var budget_ok := vis_tris <= MAX_ASSEMBLED_TRIS and (not check_lowpoly or vis_tris >= MIN_LOWPOLY_REJECT_TRIS)
	if vis_tris > MAX_ASSEMBLED_TRIS:
		errors.append("TRIANGLE_BUDGET_EXCEEDED:%d>%d" % [vis_tris, MAX_ASSEMBLED_TRIS])

	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"skeleton_valid": _skeleton != null,
		"head_wig_socket_valid": is_instance_valid(_head_wig_socket),
		"all_garments_shared_skeleton": all_garments_shared,
		"garment_mesh_count": garment_mesh_total,
		"mask_occlusion_consistent": mask_ocult_ok,
		"active_body_mask": _active_body_mask,
		"registered_regions": get_registered_body_region_count(),
		"visible_triangles": vis_tris,
		"total_loaded_triangles": get_total_loaded_triangle_count(),
		"budget_ok": budget_ok,
		"within_max_budget": budget_ok,
		"within_target_band": vis_tris >= TARGET_MIN_TRIS and vis_tris <= MAX_ASSEMBLED_TRIS,
		"within_recommended_pc_band": vis_tris >= RECOMMENDED_PC_MIN_TRIS and vis_tris <= RECOMMENDED_PC_MAX_TRIS,
	}


func apply_test_bend_pose(elbow_deg: float = 115.0, knee_deg: float = 95.0) -> void:
	if _skeleton == null:
		return
	reset_pose()

	var fwd_z := _detect_character_forward_z()
	# Lower upper arms DOWNWARD (-Y) 36 deg from T-pose + bring slightly forward so both elbows sit beside the chest,
	# then bend forearms 115 deg FORWARD & UPWARD into a clean separated martial high-guard (0% hand overlap, 5 fingers clear!).
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, -fwd_z), 36.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, fwd_z), 36.0)
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, -1.0, 0.0), 16.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 1.0, 0.0), 16.0)
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), 38.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 38.0)

	# Forward-chest 115-deg elbow flexion keeping Left & Right hands cleanly separated (~34cm apart) in front of chest!
	_rotate_bone_model_space(LEFT_LOWER_ARM_CANDIDATES, Vector3(0.0, -0.92, -0.38 * fwd_z).normalized(), elbow_deg)
	_rotate_bone_model_space(RIGHT_LOWER_ARM_CANDIDATES, Vector3(0.0, 0.92, -0.38 * fwd_z).normalized(), elbow_deg)

	# Fan all 5 fingers naturally & supinate wrists so open 5-finger palms face the camera clearly!
	if _skeleton.find_bone("J_Bip_L_Thumb1") >= 0 and fwd_z < 0.0:
		_rotate_bone_local_euler("J_Bip_L_LowerArm", Vector3(-34.0, -elbow_deg * 0.88, 22.0))
		_rotate_bone_local_euler("J_Bip_R_LowerArm", Vector3(-34.0, elbow_deg * 0.88, -22.0))
		_apply_open_five_finger_fan()
		_rotate_bone_local_euler("J_Bip_L_Hand", Vector3(-24.0, 28.0, -20.0))
		_rotate_bone_local_euler("J_Bip_R_Hand", Vector3(-24.0, -28.0, 20.0))

	# Fighting stance hip + knee bend (95 deg)
	_rotate_bone_model_space(LEFT_UPPER_LEG_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 32.0)
	_rotate_bone_model_space(RIGHT_UPPER_LEG_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 20.0)
	_rotate_bone_model_space(LEFT_LOWER_LEG_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), knee_deg)
	_rotate_bone_model_space(RIGHT_LOWER_LEG_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), knee_deg * 0.65)


func apply_relaxed_apose() -> void:
	if _skeleton == null:
		return
	reset_pose()
	var fwd_z := _detect_character_forward_z()
	# Lower arms DOWNWARD (-Y) 40 deg from horizontal T-pose + slight supination so all 10 spread fingers read cleanly!
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, -fwd_z), 40.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 0.0, fwd_z), 40.0)
	_rotate_bone_model_space(LEFT_UPPER_ARM_CANDIDATES, Vector3(0.0, -1.0, 0.0), 10.0)
	_rotate_bone_model_space(RIGHT_UPPER_ARM_CANDIDATES, Vector3(0.0, 1.0, 0.0), 10.0)
	_rotate_bone_model_space(LEFT_LOWER_ARM_CANDIDATES, Vector3(-fwd_z, 0.0, 0.0), 24.0)
	_rotate_bone_model_space(RIGHT_LOWER_ARM_CANDIDATES, Vector3(fwd_z, 0.0, 0.0), 24.0)
	_rotate_bone_model_space(LEFT_LOWER_ARM_CANDIDATES, Vector3(0.0, -1.0, 0.0), 12.0)
	_rotate_bone_model_space(RIGHT_LOWER_ARM_CANDIDATES, Vector3(0.0, 1.0, 0.0), 12.0)
	_apply_open_five_finger_fan()


func _detect_character_forward_z() -> float:
	# Returns -1.0 when character nose/left-arm follows glTF -Z forward (left arm at -X), +1.0 when +Z forward.
	var l_idx := _find_bone_by_candidates(_skeleton, LEFT_UPPER_ARM_CANDIDATES)
	if l_idx >= 0:
		var lx := _skeleton.get_bone_global_rest(l_idx).origin.x
		if lx < -0.01:
			return -1.0
		if lx > 0.01:
			return 1.0
	return -1.0


func _rotate_bone_local_euler(bone_name: String, euler_deg: Vector3) -> void:
	if _skeleton == null:
		return
	var idx := _skeleton.find_bone(bone_name)
	if idx < 0:
		return
	var base_rot := _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
	var dq := Quaternion.from_euler(Vector3(
		deg_to_rad(euler_deg.x),
		deg_to_rad(euler_deg.y),
		deg_to_rad(euler_deg.z)
	))
	_skeleton.set_bone_pose_rotation(idx, base_rot * dq)


func _apply_open_five_finger_fan() -> void:
	if _skeleton == null:
		return
	var fwd_z := _detect_character_forward_z()
	_rotate_bone_model_space(["mixamorig_LeftHandThumb1", "J_Bip_L_Thumb1", "DEF-thumb.01.L"], Vector3(0.0, 1.0, 0.0), 16.0 * fwd_z)
	_rotate_bone_model_space(["mixamorig_RightHandThumb1", "J_Bip_R_Thumb1", "DEF-thumb.01.R"], Vector3(0.0, -1.0, 0.0), 16.0 * fwd_z)
	_rotate_bone_model_space(["mixamorig_LeftHandIndex1", "J_Bip_L_Index1", "DEF-f_index.01.L"], Vector3(0.0, 1.0, 0.0), 8.0 * fwd_z)
	_rotate_bone_model_space(["mixamorig_LeftHandRing1", "J_Bip_L_Ring1", "DEF-f_ring.01.L"], Vector3(0.0, -1.0, 0.0), 7.0 * fwd_z)
	_rotate_bone_model_space(["mixamorig_LeftHandPinky1", "J_Bip_L_Little1", "DEF-f_pinky.01.L"], Vector3(0.0, -1.0, 0.0), 14.0 * fwd_z)
	_rotate_bone_model_space(["mixamorig_RightHandIndex1", "J_Bip_R_Index1", "DEF-f_index.01.R"], Vector3(0.0, -1.0, 0.0), 8.0 * fwd_z)
	_rotate_bone_model_space(["mixamorig_RightHandRing1", "J_Bip_R_Ring1", "DEF-f_ring.01.R"], Vector3(0.0, 1.0, 0.0), 7.0 * fwd_z)
	_rotate_bone_model_space(["mixamorig_RightHandPinky1", "J_Bip_R_Little1", "DEF-f_pinky.01.R"], Vector3(0.0, 1.0, 0.0), 14.0 * fwd_z)


func reset_pose() -> void:
	if _skeleton == null:
		return
	for b_idx in range(_skeleton.get_bone_count()):
		var rest_t: Transform3D = _base_bone_rests.get(b_idx, _skeleton.get_bone_rest(b_idx))
		_skeleton.set_bone_pose_position(b_idx, rest_t.origin)
		_skeleton.set_bone_pose_rotation(b_idx, rest_t.basis.get_rotation_quaternion())


# -----------------------------------------------------------------------------
# Internal Implementation
# -----------------------------------------------------------------------------

func _clear_all_state() -> void:
	_equipped_garments.clear()
	_active_head_nodes.clear()
	_active_wig_node = null
	_body_region_meshes.clear()
	_always_visible_mannequin_meshes.clear()
	_base_bone_rests.clear()
	_cached_preset_bone_scales.clear()
	_cached_preset_root_scale = Vector3.ONE
	_active_toon_mats.clear()
	_active_body_mask = BodyRegionMask.NONE
	_active_body_preset = BodyPreset.BALANCED
	_is_def_remapped = false
	_loaded_gender = ""
	_loaded_from_glb = false
	_loaded_v2_body_id = ""
	_loaded_v2_head_id = ""
	_loaded_v2_wig_id = ""
	_head_skin_tint = Color.WHITE
	_use_neck_socket_for_head = false
	_active_head_cal_xform = Transform3D.IDENTITY
	_active_wig_cal_xform = Transform3D.IDENTITY
	_is_unified_char = false
	_loaded_unified_char_id = ""
	_active_face_mat = null
	_head_bone_idx = -1
	_neck_bone_idx = -1
	if is_instance_valid(_skeleton):
		for ch in _skeleton.get_children().duplicate():
			if ch is BoneAttachment3D and ch != _head_wig_socket:
				_skeleton.remove_child(ch)
	_head_wig_socket = null
	_wig_mount_pivot = null
	_rigid_head_mount = null
	_anim_player = null
	_skeleton = null

	if is_instance_valid(_mannequin_root):
		for mi in _collect_mesh_instances(_mannequin_root):
			if mi.mesh != null:
				for si in range(mi.mesh.get_surface_count()):
					mi.set_surface_override_material(si, null)
			mi.material_override = null
		if _mannequin_root.get_parent() != null:
			_mannequin_root.get_parent().remove_child(_mannequin_root)
		_mannequin_root.free()
		_mannequin_root = null


func _cache_skeleton_rest_poses() -> void:
	_base_bone_rests.clear()
	if _skeleton == null:
		return
	for b_idx in range(_skeleton.get_bone_count()):
		_base_bone_rests[b_idx] = _skeleton.get_bone_rest(b_idx)


func _calibrate_neck_and_scale() -> void:
	_calibrated_neck_seam_y = NECK_SEAM_STANDARD_Y
	_avatar_scale_ratio = 1.0
	if _skeleton == null:
		return
	if _head_bone_idx >= 0:
		var head_origin := _skeleton.get_bone_global_rest(_head_bone_idx).origin
		if head_origin.y > 0.25:
			_calibrated_neck_seam_y = head_origin.y
			_avatar_scale_ratio = clampf(head_origin.y / NECK_SEAM_STANDARD_Y, 0.5, 2.0)
	elif _neck_bone_idx >= 0:
		var neck_origin := _skeleton.get_bone_global_rest(_neck_bone_idx).origin
		if neck_origin.y > 0.25:
			_calibrated_neck_seam_y = neck_origin.y
			_avatar_scale_ratio = clampf(neck_origin.y / NECK_SEAM_STANDARD_Y, 0.5, 2.0)


func _register_mannequin_region_meshes() -> void:
	_body_region_meshes.clear()
	_always_visible_mannequin_meshes.clear()
	for region_bit in REGION_KEYWORDS.keys():
		_body_region_meshes[region_bit] = []

	for mi in _collect_mesh_instances(_mannequin_root):
		var lower_name := mi.name.to_lower()
		var matched_region := BodyRegionMask.NONE
		for region_bit in REGION_KEYWORDS.keys():
			var keywords: Array = REGION_KEYWORDS[region_bit]
			for kw in keywords:
				if lower_name.contains(String(kw)):
					matched_region = int(region_bit)
					break
			if matched_region != BodyRegionMask.NONE:
				break
		if matched_region != BodyRegionMask.NONE:
			(_body_region_meshes[matched_region] as Array).append(mi)
		else:
			_always_visible_mannequin_meshes.append(mi)


func _get_active_socket_bone_idx() -> int:
	if _use_neck_socket_for_head and _neck_bone_idx >= 0:
		return _neck_bone_idx
	if _head_bone_idx >= 0:
		return _head_bone_idx
	return _neck_bone_idx


func _ensure_head_and_wig_sockets() -> void:
	if _skeleton == null:
		return
	var target_sock_idx := _get_active_socket_bone_idx()
	if is_instance_valid(_head_wig_socket) and _head_wig_socket.get_parent() == _skeleton:
		if target_sock_idx >= 0:
			_head_wig_socket.bone_name = _skeleton.get_bone_name(target_sock_idx)
			_head_wig_socket.bone_idx = target_sock_idx
		_refresh_wig_socket_alignment()
		return

	_head_wig_socket = BoneAttachment3D.new()
	_head_wig_socket.name = HEAD_WIG_SOCKET_NAME
	if target_sock_idx >= 0:
		_head_wig_socket.bone_name = _skeleton.get_bone_name(target_sock_idx)
		_head_wig_socket.bone_idx = target_sock_idx
	_skeleton.add_child(_head_wig_socket)

	_rigid_head_mount = Node3D.new()
	_rigid_head_mount.name = "RigidHeadMount"
	_head_wig_socket.add_child(_rigid_head_mount)

	_wig_mount_pivot = Node3D.new()
	_wig_mount_pivot.name = "WigCrownPivot"
	_head_wig_socket.add_child(_wig_mount_pivot)

	_refresh_wig_socket_alignment()


func _refresh_wig_socket_alignment() -> void:
	if _skeleton == null or not is_instance_valid(_wig_mount_pivot) or not is_instance_valid(_rigid_head_mount):
		return
	var sock_idx := _get_active_socket_bone_idx()
	var inv_sock_basis := Basis.IDENTITY
	if sock_idx >= 0:
		inv_sock_basis = _skeleton.get_bone_global_rest(sock_idx).basis.orthonormalized().inverse()
	_rigid_head_mount.transform = Transform3D(inv_sock_basis, Vector3.ZERO)
	if _is_unified_char:
		_wig_mount_pivot.transform = Transform3D(inv_sock_basis, Vector3.ZERO) * _active_wig_cal_xform
	elif not _loaded_v2_head_id.is_empty():
		# Place WigCrownPivot at the exact calibrated head cranium crown inside upright neck-socket space
		var upright_wig_xf := _active_head_cal_xform * _active_wig_cal_xform
		_wig_mount_pivot.transform = Transform3D(inv_sock_basis, Vector3.ZERO) * upright_wig_xf
	else:
		var crown_offset := HEAD_WIG_SOCKET_LOCAL_OFFSET
		_wig_mount_pivot.transform = Transform3D(inv_sock_basis, inv_sock_basis * crown_offset)


func _apply_pbr_skin_tint(head_root: Node3D, tint: Color) -> void:
	if head_root == null:
		return
	for mi in _collect_mesh_instances(head_root):
		if mi.mesh == null:
			continue
		for s_idx in range(mi.mesh.get_surface_count()):
			var base_mat := mi.mesh.surface_get_material(s_idx)
			if base_mat is BaseMaterial3D:
				var dup := (base_mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				var bc := dup.albedo_color
				dup.albedo_color = Color(
					clampf(bc.r * tint.r, 0.0, 1.25),
					clampf(bc.g * tint.g, 0.0, 1.25),
					clampf(bc.b * tint.b, 0.0, 1.25),
					bc.a
				)
				mi.set_surface_override_material(s_idx, dup)


func _rebind_mesh_to_mannequin_skeleton(mesh_inst: MeshInstance3D, src_skel: Skeleton3D) -> MeshInstance3D:
	var old_skin := mesh_inst.skin
	if old_skin != null and _skeleton != null:
		var jbip_to_def := _get_jbip_to_def_map()
		var mixamo_to_def := _get_mixamo_to_def_map()
		var remapped := Skin.new()
		for b_i in range(old_skin.get_bind_count()):
			var b_name := String(old_skin.get_bind_name(b_i))
			if b_name.is_empty() and src_skel != null:
				var sb := old_skin.get_bind_bone(b_i)
				if sb >= 0 and sb < src_skel.get_bone_count():
					b_name = src_skel.get_bone_name(sb)
			if not b_name.is_empty() and _skeleton.find_bone(b_name) < 0:
				if jbip_to_def.has(b_name) and _skeleton.find_bone(String(jbip_to_def[b_name])) >= 0:
					b_name = String(jbip_to_def[b_name])
				elif mixamo_to_def.has(b_name) and _skeleton.find_bone(String(mixamo_to_def[b_name])) >= 0:
					b_name = String(mixamo_to_def[b_name])
				elif DEF_TO_JBIP_MAP.has(b_name) and _skeleton.find_bone(String(DEF_TO_JBIP_MAP[b_name])) >= 0:
					b_name = String(DEF_TO_JBIP_MAP[b_name])
				elif DEF_TO_MIXAMO_MAP.has(b_name) and _skeleton.find_bone(String(DEF_TO_MIXAMO_MAP[b_name])) >= 0:
					b_name = String(DEF_TO_MIXAMO_MAP[b_name])
			var b_pose := old_skin.get_bind_pose(b_i)
			if not b_name.is_empty():
				remapped.add_named_bind(b_name, b_pose)
			else:
				remapped.add_bind(old_skin.get_bind_bone(b_i), b_pose)
		mesh_inst.skin = remapped

	var keep_local := mesh_inst.transform
	mesh_inst.owner = null
	if mesh_inst.get_parent() != null:
		mesh_inst.get_parent().remove_child(mesh_inst)
	_skeleton.add_child(mesh_inst)
	mesh_inst.transform = Transform3D.IDENTITY if mesh_inst.skin != null else keep_local
	mesh_inst.skeleton = NodePath("..")
	return mesh_inst


func _recompute_body_mask() -> void:
	var combined: int = BodyRegionMask.NONE
	for slot in _equipped_garments.keys():
		var entry: Dictionary = _equipped_garments[slot]
		combined |= int(entry.get("mask", 0))
	_active_body_mask = combined

	for region_bit in _body_region_meshes.keys():
		var hide_region := (_active_body_mask & int(region_bit)) != 0
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi):
				mi.visible = not hide_region


func _check_bone_compatibility(src_skel: Skeleton3D, meshes: Array[MeshInstance3D]) -> Dictionary:
	var matched := 0
	var checked := 0
	if _skeleton == null:
		return {"matched_bones": 0, "checked_bones": 0}
	if src_skel != null:
		for i in range(src_skel.get_bone_count()):
			checked += 1
			if _skeleton.find_bone(src_skel.get_bone_name(i)) >= 0:
				matched += 1
	else:
		for m in meshes:
			if m.skin == null:
				continue
			for i in range(m.skin.get_bind_count()):
				var bn := String(m.skin.get_bind_name(i))
				if not bn.is_empty():
					checked += 1
					if _skeleton.find_bone(bn) >= 0:
						matched += 1
	return {"matched_bones": matched, "checked_bones": checked}


func _resolve_source_node(source: Variant) -> Node3D:
	if source is String:
		return _instantiate_from_glb_or_scene(String(source))
	if source is PackedScene:
		var inst := (source as PackedScene).instantiate()
		return inst as Node3D
	if source is Node3D:
		return source as Node3D
	return null


func _instantiate_from_glb_or_scene(path: String) -> Node3D:
	return _instantiate_cached_glb_or_scene(path)


static func _ensure_cached_glb_packed(path: String) -> PackedScene:
	if path.is_empty():
		return null
	if _shared_glb_packed_cache.has(path):
		var cached_ps := _shared_glb_packed_cache[path] as PackedScene
		if cached_ps != null:
			return cached_ps

	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is PackedScene:
			_shared_glb_packed_cache[path] = res
			return res as PackedScene

	var abs_path := ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	if not FileAccess.file_exists(abs_path):
		return null

	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(abs_path, state)
	if err != OK:
		push_error("ModularAvatarAssembler: GLTFDocument failed (%d) for '%s'" % [err, abs_path])
		return null
	var scene_root := doc.generate_scene(state) as Node3D
	if scene_root == null:
		return null
	var ps := PackedScene.new()
	var pack_err := ps.pack(scene_root)
	scene_root.free()
	if pack_err == OK:
		_shared_glb_packed_cache[path] = ps
		return ps
	return null


static func _instantiate_cached_glb_or_scene(path: String) -> Node3D:
	var ps := _ensure_cached_glb_packed(path)
	if ps != null:
		return ps.instantiate() as Node3D
	if path.is_empty():
		return null
	var abs_path := ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	if not FileAccess.file_exists(abs_path):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(abs_path, state) != OK:
		return null
	return doc.generate_scene(state) as Node3D


static func _resolve_prewarm_body_id(body_id: String) -> String:
	if MODULAR_V2_BODIES.has(body_id):
		return body_id
	match body_id:
		"body_agile":
			return "body_female_agile"
		"body_heavy":
			return "body_male_heavy"
		"body_balanced":
			return "body_male_balanced"
	return ""


static func _default_head_and_wig_paths_for_body(v2_body_id: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var is_female := v2_body_id.contains("_female_")
	var is_male_heavy := v2_body_id == "body_male_heavy"
	var head_id := "head_female_01_standard" if is_female else ("head_male_03_broad" if is_male_heavy else "head_male_01_standard")
	var wig_id := "wig_02_bob_cut" if is_female else ("wig_07_undercut_slick" if is_male_heavy else "wig_01_spiky_short")
	if MODULAR_V2_HEADS.has(head_id):
		out.append(String(MODULAR_V2_HEADS[head_id]))
	if MODULAR_V2_WIGS.has(wig_id):
		out.append(String(MODULAR_V2_WIGS[wig_id]))
	return out


static func _remap_skeleton_bone_names_static(skel: Skeleton3D) -> void:
	if skel == null:
		return
	for def_b in DEF_TO_JBIP_MAP.keys():
		var jbip_b: String = DEF_TO_JBIP_MAP[def_b]
		var bi := skel.find_bone(jbip_b)
		if bi < 0 and DEF_TO_MIXAMO_MAP.has(def_b):
			var mx_b: String = DEF_TO_MIXAMO_MAP[def_b]
			bi = skel.find_bone(mx_b)
			if bi < 0:
				bi = skel.find_bone(mx_b.replace("mixamorig_", "mixamorig:"))
		if bi >= 0:
			skel.set_bone_name(bi, def_b)


static func is_body_fully_prewarmed(body_id: String) -> bool:
	var v2_id := _resolve_prewarm_body_id(body_id)
	if v2_id.is_empty():
		return false
	var glb_path := String(MODULAR_V2_BODIES.get(v2_id, ""))
	if glb_path.is_empty() or not _shared_glb_packed_cache.has(glb_path):
		return false
	return _fully_warmed_bodies.has(v2_id)


static func prewarm_body_glb(body_id: String, warm_animations: bool = true) -> bool:
	var v2_id := _resolve_prewarm_body_id(body_id)
	var glb_path := String(MODULAR_V2_BODIES.get(v2_id, "")) if not v2_id.is_empty() else (body_id if body_id.begins_with("res://") else "")
	if glb_path.is_empty() or not _asset_exists(glb_path):
		return false
	var ps := _ensure_cached_glb_packed(glb_path)
	if ps == null:
		return false
	if not v2_id.is_empty():
		for aux_path in _default_head_and_wig_paths_for_body(v2_id):
			if _asset_exists(aux_path):
				_ensure_cached_glb_packed(aux_path)
	if warm_animations and not v2_id.is_empty() and not _fully_warmed_bodies.has(v2_id):
		var temp_root := ps.instantiate() as Node3D
		if temp_root != null:
			var temp_skel := _find_first_skeleton_static(temp_root)
			if temp_skel != null:
				_remap_skeleton_bone_names_static(temp_skel)
				var skel_rel_path := String(temp_root.get_path_to(temp_skel))
				var cache_key := "%s|%s" % [v2_id, skel_rel_path]
				if not _shared_fighter_libs_by_gender.has(cache_key):
					var partial: Dictionary = _shared_fighter_partial_libs.get(cache_key, {}) as Dictionary
					for lib_key in FIGHTER_ANIM_LIB_KEYS:
						if not partial.has(lib_key):
							partial[lib_key] = _build_single_fighter_anim_lib(lib_key, temp_skel, skel_rel_path)
					partial["kk"] = AnimationLibrary.new()
					_shared_fighter_libs_by_gender[cache_key] = partial
					_shared_fighter_partial_libs.erase(cache_key)
				_fully_warmed_bodies[v2_id] = true
			temp_root.free()
	return true


static func prewarm_body_anim_lib_step(body_id: String, lib_key: String) -> bool:
	var v2_id := _resolve_prewarm_body_id(body_id)
	if v2_id.is_empty():
		return false
	if _fully_warmed_bodies.has(v2_id):
		return true
	var glb_path := String(MODULAR_V2_BODIES.get(v2_id, ""))
	if glb_path.is_empty() or not _asset_exists(glb_path):
		return false
	var ps := _ensure_cached_glb_packed(glb_path)
	if ps == null:
		return false
	var temp_root := ps.instantiate() as Node3D
	if temp_root == null:
		return false
	var temp_skel := _find_first_skeleton_static(temp_root)
	if temp_skel == null:
		temp_root.free()
		return false
	var skel_rel_path := String(temp_root.get_path_to(temp_skel))
	var cache_key := "%s|%s" % [v2_id, skel_rel_path]
	if _shared_fighter_libs_by_gender.has(cache_key):
		_fully_warmed_bodies[v2_id] = true
		temp_root.free()
		return true
	var partial: Dictionary = _shared_fighter_partial_libs.get(cache_key, {}) as Dictionary
	if not partial.has(lib_key):
		_remap_skeleton_bone_names_static(temp_skel)
		partial[lib_key] = _build_single_fighter_anim_lib(lib_key, temp_skel, skel_rel_path)
		_shared_fighter_partial_libs[cache_key] = partial
	var all_done := true
	for k in FIGHTER_ANIM_LIB_KEYS:
		if not partial.has(k):
			all_done = false
			break
	if all_done:
		partial["kk"] = AnimationLibrary.new()
		_shared_fighter_libs_by_gender[cache_key] = partial
		_shared_fighter_partial_libs.erase(cache_key)
		_fully_warmed_bodies[v2_id] = true
	temp_root.free()
	return true


func _find_first_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var found := _find_first_skeleton(ch)
		if found != null:
			return found
	return null


func _collect_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	if node == null:
		return result
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result.append(node as MeshInstance3D)
	for ch in node.get_children():
		result.append_array(_collect_mesh_instances(ch))
	return result


func _collect_all_avatar_meshes() -> Array[MeshInstance3D]:
	if _mannequin_root == null:
		return []
	return _collect_mesh_instances(_mannequin_root)


func _has_skinned_mesh(meshes: Array[MeshInstance3D]) -> bool:
	for m in meshes:
		if m.skin != null:
			return true
	return false


func _find_bone_by_candidates(skel: Skeleton3D, candidates: PackedStringArray) -> int:
	if skel == null:
		return -1
	for c in candidates:
		var idx := skel.find_bone(c)
		if idx >= 0:
			return idx
	return -1


func _set_candidate_bone_scale(candidates: PackedStringArray, s: Vector3) -> void:
	var idx := _find_bone_by_candidates(_skeleton, candidates)
	if idx >= 0:
		_skeleton.set_bone_pose_scale(idx, s)


func _rotate_bone_model_space(candidates: PackedStringArray, model_axis: Vector3, deg: float) -> void:
	var idx := _find_bone_by_candidates(_skeleton, candidates)
	if idx < 0:
		return
	var g_rest := _skeleton.get_bone_global_rest(idx).basis.orthonormalized()
	var local_axis := (g_rest.inverse() * model_axis).normalized()
	if local_axis.length_squared() < 0.0001:
		return
	var cur_rot := _skeleton.get_bone_pose_rotation(idx)
	var delta_q := Quaternion(local_axis, deg_to_rad(deg))
	_skeleton.set_bone_pose_rotation(idx, cur_rot * delta_q)


func _apply_optional_blend_shape(mi: MeshInstance3D, shape_name: String, weight: float) -> void:
	if mi == null or mi.mesh == null:
		return
	var idx := mi.find_blend_shape_by_name(shape_name)
	if idx >= 0:
		mi.set_blend_shape_value(idx, weight)


func _is_node_chain_visible(n: Node) -> bool:
	var cur := n
	while cur != null and cur != self:
		if cur is Node3D and not (cur as Node3D).visible:
			return false
		cur = cur.get_parent()
	return true


func _count_mesh_triangles(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var tris := 0
	for s_idx in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s_idx)
		if arrays.is_empty():
			continue
		var indices = arrays[Mesh.ARRAY_INDEX]
		if indices != null and indices.size() >= 3:
			tris += int(indices.size() / 3)
		else:
			var verts = arrays[Mesh.ARRAY_VERTEX]
			if verts != null and verts.size() >= 3:
				tris += int(verts.size() / 3)
	return tris


func _count_mesh_vertices(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var v_total := 0
	for s_idx in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(s_idx)
		if arrays.is_empty():
			continue
		var verts = arrays[Mesh.ARRAY_VERTEX]
		if verts != null:
			v_total += verts.size()
	return v_total


# -----------------------------------------------------------------------------
# Modular v3 Production Assembly, Look-Dev, Metrics & Mixamo Retargeting API
# -----------------------------------------------------------------------------

func assemble_modular_v2(config: Dictionary = {}) -> Dictionary:
	var req_gender := String(config.get("gender", "")).strip_edges().to_lower()
	var req_arch := String(config.get("archetype", "balanced")).strip_edges().to_lower()
	if not (req_arch in ["agile", "balanced", "heavy"]):
		req_arch = "balanced"

	var body_id := String(config.get("body_id", "")).strip_edges()
	if body_id.is_empty():
		var g_use := req_gender if (req_gender in ["male", "female"]) else "male"
		body_id = "body_%s_%s" % [g_use, req_arch]
	if not MODULAR_V2_BODIES.has(body_id):
		return {"ok": false, "error": "UNKNOWN_MODULAR_V2_BODY:%s" % body_id}

	var inferred_gender := "female" if body_id.contains("_female_") else "male"
	var head_id := String(config.get("head_id", "")).strip_edges()
	if head_id.is_empty():
		head_id = "head_female_01_standard" if inferred_gender == "female" else "head_male_01_standard"
	if not MODULAR_V2_HEADS.has(head_id):
		return {"ok": false, "error": "UNKNOWN_MODULAR_V2_HEAD:%s" % head_id}

	var req_wig_id := String(config.get("wig_id", "")).strip_edges()
	var wig_id := req_wig_id
	var hair_id := String(config.get("hair_id", "")).strip_edges()
	if not hair_id.is_empty() and UNIFIED_HAIRS.has(hair_id):
		wig_id = hair_id
	elif not wig_id.is_empty() and LEGACY_WIG_TO_UNIFIED_HAIR.has(wig_id):
		wig_id = String(LEGACY_WIG_TO_UNIFIED_HAIR[wig_id])
	if wig_id.is_empty() and not config.has("wig_id") and not config.has("hair_id"):
		wig_id = "hair_02_bob_cut" if inferred_gender == "female" else "hair_01_spiky_short"
		req_wig_id = "wig_02_bob_cut" if inferred_gender == "female" else "wig_01_spiky_short"
	if not wig_id.is_empty() and not MODULAR_V2_WIGS.has(wig_id) and not UNIFIED_HAIRS.has(wig_id):
		return {"ok": false, "error": "UNKNOWN_MODULAR_V2_WIG:%s" % wig_id}

	var outfit_id := String(config.get("outfit_id", "base")).strip_edges().to_lower()
	if outfit_id.is_empty():
		outfit_id = "base"
	var face_idx := clampi(int(config.get("face_preset_idx", 0)), 0, 4)
	var unified_path := "" if bool(config.get("force_legacy_modular", false)) else _resolve_unified_char_path(body_id, outfit_id)

	if not unified_path.is_empty():
		var loaded_root := _instantiate_from_glb_or_scene(unified_path)
		if loaded_root == null or not setup_mannequin_from_node(loaded_root):
			return {"ok": false, "error": "FAILED_UNIFIED_CHAR_LOAD:%s" % unified_path}
		_loaded_from_glb = true
		_is_unified_char = true
		_loaded_v2_body_id = body_id
		_loaded_v2_head_id = head_id
		_loaded_gender = inferred_gender
		_loaded_unified_char_id = unified_path.get_file().get_basename()
		_active_outfit_id = outfit_id
		_active_face_preset_idx = face_idx
		_active_unified_cfg = config.duplicate(true)
		_use_neck_socket_for_head = false
		# Soft archetype silhouette scale when sharing techwear outfit across agile/balanced/heavy builds
		if _loaded_unified_char_id.ends_with("_techwear") and _mannequin_root != null:
			if req_arch == "agile":
				_mannequin_root.scale = Vector3(0.955, 0.985, 0.955)
			elif req_arch == "heavy":
				_mannequin_root.scale = Vector3(1.085, 1.020, 1.075) if inferred_gender == "male" else Vector3(1.075, 0.980, 1.065)
			else:
				_mannequin_root.scale = Vector3.ONE
		_ensure_head_and_wig_sockets()
		if not wig_id.is_empty():
			var hair_src := String(UNIFIED_HAIRS[wig_id]) if UNIFIED_HAIRS.has(wig_id) else String(MODULAR_V2_WIGS[wig_id])
			if not swap_wig(hair_src):
				return {"ok": false, "error": "FAILED_WIG_SWAP:%s" % wig_id}
			_loaded_v2_wig_id = req_wig_id if not req_wig_id.is_empty() else wig_id
		else:
			swap_wig("")
	else:
		if not load_mannequin_from_glb(String(MODULAR_V2_BODIES[body_id])):
			return {"ok": false, "error": "FAILED_BODY_LOAD:%s" % body_id}
		if not swap_head(String(MODULAR_V2_HEADS[head_id]), "rigid"):
			return {"ok": false, "error": "FAILED_HEAD_SWAP:%s" % head_id}
		if not wig_id.is_empty():
			if not swap_wig(String(MODULAR_V2_WIGS[wig_id])):
				return {"ok": false, "error": "FAILED_WIG_SWAP:%s" % wig_id}
		else:
			swap_wig("")

	if bool(config.get("remap_to_def", false)):
		remap_skeleton_to_def_names()
	if bool(config.get("mount_animations", false)):
		_mount_fighter_rig_animation_libraries(body_id)
	_picked_tints = {}
	if bool(config.get("apply_toon", false)):
		var pal_cfg: Dictionary = config.get("palette", {}) as Dictionary
		for tk in ["skin_tint_color", "hair_tint_color"]:
			if pal_cfg.has(tk):
				_picked_tints[tk] = pal_cfg[tk]
		var morph_id := "body_%s" % req_arch
		apply_body_palette_lookdev(morph_id, pal_cfg, inferred_gender == "male")

	var cal := load_socket_calibration()
	var bh_pairs: Dictionary = cal.get("body_head_pairs", {}) as Dictionary
	var hw_pairs: Dictionary = cal.get("head_wig_pairs", {}) as Dictionary
	var val := validate_assembly()
	return {
		"ok": bool(val.get("ok", false)),
		"body_id": _loaded_v2_body_id,
		"head_id": _loaded_v2_head_id,
		"wig_id": _loaded_v2_wig_id,
		"gender": _loaded_gender,
		"socket_bone": _head_wig_socket.bone_name if is_instance_valid(_head_wig_socket) else "",
		"body_head_calibration": bh_pairs.get("%s__%s" % [body_id, head_id], {}),
		"head_wig_calibration": hw_pairs.get("%s__%s" % [head_id, wig_id], {}) if not wig_id.is_empty() else {},
		"validation": val,
		"toon_mats": _active_toon_mats,
	}


func assemble_female_v3(with_athletic_outfit: bool = false) -> Dictionary:
	var res := assemble_modular_v2({
		"body_id": "body_female_balanced",
		"head_id": "head_female_01_standard",
		"wig_id": "wig_02_bob_cut",
	})
	if not bool(res.get("ok", false)):
		return res
	if with_athletic_outfit and not MODULAR_FEMALE_OUTFIT_01_GLB.is_empty() and _asset_exists(MODULAR_FEMALE_OUTFIT_01_GLB):
		var athletic_mask: int = (
			BodyRegionMask.UPPER_ARMS
			| BodyRegionMask.TORSO_INNER
			| BodyRegionMask.THIGHS
			| BodyRegionMask.FEET
		)
		var eq := equip_garment(GarmentSlot.TOP, MODULAR_FEMALE_OUTFIT_01_GLB, athletic_mask)
		if not bool(eq.get("ok", false)):
			return eq
	return validate_assembly()


func apply_toon_lookdev_materials() -> int:
	var mats := apply_body_palette_lookdev("", {}, false)
	return mats.size()


func apply_body_palette_lookdev(body_id: String, pal: Dictionary = {}, is_male: bool = false) -> Array[ShaderMaterial]:
	_active_toon_mats.clear()
	_active_face_mat = null
	var cloth_ao_tex: Texture2D = null
	if ResourceLoader.exists(CLOTH_PAINTERLY_AO_PATH):
		cloth_ao_tex = ResourceLoader.load(CLOTH_PAINTERLY_AO_PATH) as Texture2D

	var skin_mult := Color(1.04, 1.02, 1.00) if is_male else Color(1.03, 1.01, 1.00)
	var hair_mult := Color(0.96, 0.97, 1.0)
	var hair_ring_col := Color(0.76, 0.92, 1.0)
	var cloth_top_mult := Color(0.96, 0.98, 1.0)
	var cloth_shoe_mult := Color(0.96, 0.97, 1.0)
	var rim_col_override := Color(-1.0, 0.0, 0.0)

	match body_id:
		"body_agile":
			skin_mult = Color(1.04, 1.02, 1.00) if is_male else Color(1.03, 1.01, 1.00)
			hair_mult = Color(0.94, 0.97, 1.0)
			hair_ring_col = Color(0.46, 0.94, 1.0)
			cloth_top_mult = Color(0.94, 0.96, 1.0)
			cloth_shoe_mult = Color(0.92, 0.97, 1.0)
			rim_col_override = Color(0.32, 0.94, 1.0)
		"body_balanced":
			skin_mult = Color(1.04, 1.02, 1.00) if is_male else Color(1.03, 1.01, 1.00)
			hair_mult = Color(0.96, 0.95, 0.95) if is_male else Color(0.34, 0.25, 0.29)
			hair_ring_col = Color(0.96, 0.56, 0.44)
			cloth_top_mult = Color(0.98, 0.96, 0.96) if is_male else Color(1.0, 0.54, 0.52)
			cloth_shoe_mult = Color(0.96, 0.94, 0.94)
			rim_col_override = Color(1.0, 0.62, 0.30)
		"body_heavy":
			skin_mult = Color(1.03, 1.00, 0.98) if is_male else Color(1.03, 1.01, 1.00)
			hair_mult = Color(0.96, 0.90, 0.82) if is_male else Color(0.58, 0.36, 0.22)
			hair_ring_col = Color(1.0, 0.78, 0.36)
			cloth_top_mult = Color(0.98, 0.88, 0.72) if is_male else Color(1.0, 0.74, 0.40)
			cloth_shoe_mult = Color(0.88, 0.80, 0.72)
			rim_col_override = Color(1.0, 0.74, 0.22)

	# Colours picked on the My Page (skin and hair tint multipliers); absent for fighters that use the default look.
	# Callers that pass a plain body palette (weapon-swap reuse, awakening end -> set_awakening_form("")) keep the picks.
	pal = pal.merged(_picked_tints)
	var pick_skin: Color = pal.get("skin_tint_color", Color.WHITE) as Color
	var pick_hair: Color = pal.get("hair_tint_color", Color.WHITE) as Color
	skin_mult = Color(skin_mult.r * pick_skin.r, skin_mult.g * pick_skin.g, skin_mult.b * pick_skin.b)
	hair_mult = Color(hair_mult.r * pick_hair.r, hair_mult.g * pick_hair.g, hair_mult.b * pick_hair.b)

	var sh_tint: Color = pal.get("shadow_tint", Color(0.54, 0.50, 0.74)) as Color
	var kw_tint: Color = pal.get("key_warm_tint", Color(0.98, 0.94, 0.88)) as Color
	var sb_tint: Color = pal.get("sky_bounce_tint", Color(0.76, 0.86, 1.0)) as Color

	var head_mesh_set: Dictionary = {}
	for hn in _active_head_nodes:
		if is_instance_valid(hn):
			for hm in _collect_mesh_instances(hn):
				head_mesh_set[hm.get_instance_id()] = true
	var wig_mesh_set: Dictionary = {}
	if is_instance_valid(_active_wig_node):
		for wm in _collect_mesh_instances(_active_wig_node):
			wig_mesh_set[wm.get_instance_id()] = true

	for mi in _collect_all_avatar_meshes():
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		var is_v2_head_mi := head_mesh_set.has(mi.get_instance_id())
		var is_v2_wig_mi := wig_mesh_set.has(mi.get_instance_id())
		var is_v2_body_mi := (not _loaded_v2_body_id.is_empty()) and (not is_v2_head_mi) and (not is_v2_wig_mi)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s_idx in range(mi.mesh.get_surface_count()):
			var surf_name: String = (mi.mesh as ArrayMesh).surface_get_name(s_idx) if mi.mesh is ArrayMesh else ""
			var base_mat: Material = mi.mesh.surface_get_material(s_idx)
			var mat_name: String = base_mat.resource_name if base_mat != null else ""
			var key_l: String = (mi.name + " " + surf_name + " " + mat_name).to_lower()
			var is_cutout: bool = (
				key_l.contains("eyecut")
				or key_l.contains("eyelash")
				or key_l.contains("eyebrow")
				or key_l.contains("eyeline")
				or key_l.contains("iris")
				or key_l.contains("highlight")
			)
			if base_mat is BaseMaterial3D:
				var bm := base_mat as BaseMaterial3D
				if _is_unified_char:
					# Constitutional #5: Dedicated Genshin/Strinova/ZZZ anime_cel_avatar.gdshader for ALL Avatar v3 surfaces!
					var cel := ShaderMaterial.new()
					cel.shader = ANIME_CEL_SHADER
					var is_hair_v3: bool = is_v2_wig_mi or key_l.contains("hair") or key_l.contains("wig")
					var is_iris_v3: bool = key_l.contains("eyeiris") or key_l.contains("iris")
					var is_face_feature_v3: bool = (
						is_iris_v3 or key_l.contains("eyelash") or key_l.contains("eyeline")
						or key_l.contains("facebrow") or key_l.contains("eyewhite")
						or key_l.contains("eyehighlight") or key_l.contains("eyeextra")
						or key_l.contains("facemouth")
					)
					var is_face_skin_v3: bool = (not is_hair_v3) and (not is_face_feature_v3) and (key_l.contains("face_00_skin") or key_l.contains("face"))
					var head_y_center: float = _calibrated_neck_seam_y + 0.085 if _calibrated_neck_seam_y > 0.5 else 1.48

					if is_hair_v3:
						cel.set_shader_parameter("surface_mode", 2)
						cel.set_shader_parameter("albedo_color", Color.WHITE)
						cel.set_shader_parameter("hair_albedo_tint", pick_hair if pick_hair != Color.WHITE else Color(0.24, 0.28, 0.42, 1.0))
						cel.set_shader_parameter("hair_recolor_strength", 0.94)
						cel.set_shader_parameter("angel_ring_strength", 0.80)
						cel.set_shader_parameter("angel_ring_height", 0.58)
						cel.set_shader_parameter("angel_ring_color", Color(1.0, 0.97, 0.94, 1.0))
						cel.set_shader_parameter("use_alpha_scissor", 1.0 if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED else 0.0)
						cel.set_shader_parameter("rim_strength", 0.26)
						if bm.albedo_texture != null:
							cel.set_shader_parameter("albedo_tex", bm.albedo_texture)
							cel.set_shader_parameter("use_albedo_tex", 1.0)
						var h_out := ShaderMaterial.new()
						h_out.shader = OUTLINE_SHADER
						h_out.set_shader_parameter("use_region_palette", 0.0)
						h_out.set_shader_parameter("outline_color", Color(0.11, 0.09, 0.14, 1.0))
						h_out.set_shader_parameter("outline_width", 0.0055)
						h_out.set_shader_parameter("use_smooth_normal_uv2", 0.0)
						h_out.set_shader_parameter("z_bias", 0.0020)
						cel.next_pass = h_out
					elif is_iris_v3:
						cel.set_shader_parameter("surface_mode", 1)
						cel.set_shader_parameter("albedo_color", Color.WHITE)
						cel.set_shader_parameter("face_normal_flatten", 0.95)
						cel.set_shader_parameter("face_center_local", Vector3(0.0, head_y_center, 0.01))
						cel.set_shader_parameter("use_alpha_scissor", 1.0)
						cel.set_shader_parameter("alpha_scissor_threshold", 0.25)
						cel.set_shader_parameter("ambient_floor", 0.78)
						cel.set_shader_parameter("rim_strength", 0.0)
						var f_tex := _load_unified_face_texture(_loaded_gender, _active_face_preset_idx)
						if f_tex != null:
							cel.set_shader_parameter("albedo_tex", f_tex)
							cel.set_shader_parameter("use_albedo_tex", 1.0)
						elif bm.albedo_texture != null:
							cel.set_shader_parameter("albedo_tex", bm.albedo_texture)
							cel.set_shader_parameter("use_albedo_tex", 1.0)
						cel.next_pass = null
						_active_face_mat = cel
					elif is_face_feature_v3:
						cel.set_shader_parameter("surface_mode", 1)
						cel.set_shader_parameter("albedo_color", Color.WHITE)
						cel.set_shader_parameter("face_normal_flatten", 0.95)
						cel.set_shader_parameter("face_center_local", Vector3(0.0, head_y_center, 0.01))
						cel.set_shader_parameter("use_alpha_scissor", 1.0)
						cel.set_shader_parameter("alpha_scissor_threshold", 0.38)
						cel.set_shader_parameter("ambient_floor", 0.72)
						cel.set_shader_parameter("rim_strength", 0.0)
						if bm.albedo_texture != null:
							cel.set_shader_parameter("albedo_tex", bm.albedo_texture)
							cel.set_shader_parameter("use_albedo_tex", 1.0)
						cel.next_pass = null
					elif is_face_skin_v3:
						cel.set_shader_parameter("surface_mode", 1)
						cel.set_shader_parameter("albedo_color", pick_skin)
						cel.set_shader_parameter("face_normal_flatten", 0.90)
						cel.set_shader_parameter("face_center_local", Vector3(0.0, head_y_center, 0.01))
						cel.set_shader_parameter("ambient_floor", 0.64)
						cel.set_shader_parameter("rim_strength", 0.14)
						if bm.albedo_texture != null:
							cel.set_shader_parameter("albedo_tex", bm.albedo_texture)
							cel.set_shader_parameter("use_albedo_tex", 1.0)
						var f_out := ShaderMaterial.new()
						f_out.shader = OUTLINE_SHADER
						f_out.set_shader_parameter("use_region_palette", 0.0)
						f_out.set_shader_parameter("outline_color", Color(0.28, 0.16, 0.15, 1.0))
						f_out.set_shader_parameter("outline_width", 0.0045)
						f_out.set_shader_parameter("use_smooth_normal_uv2", 0.0)
						f_out.set_shader_parameter("z_bias", 0.0022)
						f_out.set_shader_parameter("face_feature_thin", 1.0)
						cel.next_pass = f_out
					else:
						# Body_00_SKIN (with athletic innerwear) + Shoes
						cel.set_shader_parameter("surface_mode", 0)
						cel.set_shader_parameter("albedo_color", pick_skin)
						cel.set_shader_parameter("ambient_floor", 0.58)
						cel.set_shader_parameter("rim_strength", 0.18)
						if bm.albedo_texture != null:
							cel.set_shader_parameter("albedo_tex", bm.albedo_texture)
							cel.set_shader_parameter("use_albedo_tex", 1.0)
						var b_out := ShaderMaterial.new()
						b_out.shader = OUTLINE_SHADER
						b_out.set_shader_parameter("use_region_palette", 0.0)
						b_out.set_shader_parameter("outline_color", Color(0.14, 0.10, 0.12, 1.0))
						b_out.set_shader_parameter("outline_width", 0.0060)
						b_out.set_shader_parameter("use_smooth_normal_uv2", 0.0)
						b_out.set_shader_parameter("z_bias", 0.0018)
						cel.next_pass = b_out
					mi.set_surface_override_material(s_idx, cel)
					continue
				if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or is_cutout:
					mi.set_surface_override_material(s_idx, bm)
					continue
				var toon := ShaderMaterial.new()
				toon.shader = TOON_SHADER
				toon.set_shader_parameter("use_region_palette", 0.0)
				toon.set_shader_parameter("shadow_tint", sh_tint)
				toon.set_shader_parameter("key_warm_tint", kw_tint)
				toon.set_shader_parameter("sky_bounce_tint", sb_tint)

				var is_unified_face: bool = _is_unified_char and (not is_v2_wig_mi) and (mat_name.to_lower().contains("facemat") or surf_name.to_lower().contains("facemat"))
				var is_unified_body: bool = _is_unified_char and (not is_v2_wig_mi) and (not is_unified_face)
				var is_skin: bool = is_unified_face or is_v2_head_mi or ((not _is_unified_char) and is_v2_body_mi) or key_l.contains("skin") or key_l.contains("face")
				var is_hair: bool = is_v2_wig_mi or key_l.contains("hair") or key_l.contains("wig") or key_l.contains("bob") or key_l.contains("martial")
				var is_shoe: bool = key_l.contains("sneaker") or key_l.contains("shoe") or key_l.contains("boot")

				var base_alb: Color = HERO_COLOR_SCRIPT.sanitize_painterly_color(bm.albedo_color)
				var final_alb: Color = base_alb
				if is_unified_face or is_unified_body:
					# Preserve exact unified porcelain skin & matte charcoal athletic colors; only multiply user skin_tint_color
					final_alb = Color(base_alb.r * pick_skin.r, base_alb.g * pick_skin.g, base_alb.b * pick_skin.b, 1.0)
				elif body_id != "":
					if is_skin:
						final_alb = Color(base_alb.r * skin_mult.r, base_alb.g * skin_mult.g, base_alb.b * skin_mult.b, 1.0) if bm.albedo_texture != null else (pal.get("skin", base_alb) as Color)
					elif is_hair:
						final_alb = Color(base_alb.r * hair_mult.r, base_alb.g * hair_mult.g, base_alb.b * hair_mult.b, 1.0)
					elif is_shoe:
						final_alb = Color(base_alb.r * cloth_shoe_mult.r, base_alb.g * cloth_shoe_mult.g, base_alb.b * cloth_shoe_mult.b, 1.0)
					else:
						final_alb = Color(base_alb.r * cloth_top_mult.r, base_alb.g * cloth_top_mult.g, base_alb.b * cloth_top_mult.b, 1.0)
				if is_v2_head_mi:
					final_alb = Color(
						clampf(final_alb.r * _head_skin_tint.r, 0.0, 1.38),
						clampf(final_alb.g * _head_skin_tint.g, 0.0, 1.38),
						clampf(final_alb.b * _head_skin_tint.b, 0.0, 1.38),
						1.0
					)

				toon.set_shader_parameter("albedo_color", final_alb)
				toon.set_shader_parameter("cel_sharpness", 0.86)
				var eff_rim: Color = rim_col_override if rim_col_override.r >= 0.0 else final_alb.lightened(0.28)
				var is_head_mesh: bool = is_unified_face or is_v2_head_mi or key_l.contains("face")
				if is_unified_face:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_SKIN)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("rim_strength", 0.10)
					toon.set_shader_parameter("rim_color", final_alb.lightened(0.20))
					toon.set_shader_parameter("sss_strength", 0.18)
					toon.set_shader_parameter("face_normal_smooth", 0.0)
					var f_tex := _load_unified_face_texture(_loaded_gender, _active_face_preset_idx)
					if f_tex != null:
						toon.set_shader_parameter("face_overlay_tex", f_tex)
						toon.set_shader_parameter("use_face_overlay", 1.0)
						toon.set_shader_parameter("face_uv_rect", Vector4(0.0, 0.0, 1.0, 1.0))
					_active_face_mat = toon
				elif is_unified_body:
					# Unified single-mesh skin+matte-cloth: toon_character.gdshader separates skin vs cloth per-pixel at ROUGHNESS=0.96, SPECULAR=0.0!
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("rim_color", eff_rim)
					toon.set_shader_parameter("rim_strength", 0.12)
					toon.set_shader_parameter("sss_strength", 0.18)
					toon.set_shader_parameter("use_cloth_ao", 0.0)
				elif is_skin:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_SKIN)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("rim_strength", 0.16 if is_head_mesh else 0.11)
					toon.set_shader_parameter("rim_color", final_alb.lightened(0.24))
					toon.set_shader_parameter("sss_strength", 0.24)
					if is_head_mesh:
						var is_male_hd: bool = _loaded_gender == "male" or _loaded_v2_head_id.begins_with("head_male_")
						toon.set_shader_parameter("face_normal_smooth", 0.45 if is_male_hd else 0.64)
						toon.set_shader_parameter("face_center_local", Vector3(0.0, 0.148, 0.006) if is_male_hd else Vector3(0.0, 0.098, -0.008))
					else:
						toon.set_shader_parameter("face_normal_smooth", 0.0)
				elif is_hair:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_HAIR)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("hair_angel_ring_strength", 0.92)
					toon.set_shader_parameter("hair_highlight_tint", hair_ring_col)
					toon.set_shader_parameter("rim_color", hair_ring_col)
					toon.set_shader_parameter("rim_strength", 0.24)
				else:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
					toon.set_shader_parameter("specular_strength", 0.04)
					toon.set_shader_parameter("rim_color", eff_rim)
					toon.set_shader_parameter("rim_strength", 0.18)
					if cloth_ao_tex != null:
						toon.set_shader_parameter("cloth_ao_tex", cloth_ao_tex)
						toon.set_shader_parameter("use_cloth_ao", 1.0)
				if bm.albedo_texture != null:
					toon.set_shader_parameter("albedo_tex", bm.albedo_texture)
					toon.set_shader_parameter("use_albedo_tex", 1.0)
				# Full-Body + Head + Hair Crack-Free Anime Ink Outlines (v4: UV2 smooth normals + per-part thickness + z-bias)
				var has_uv2: bool = false
				if mi.mesh != null and s_idx < mi.mesh.get_surface_count():
					var surf_arr := mi.mesh.surface_get_arrays(s_idx)
					if surf_arr.size() > Mesh.ARRAY_TEX_UV2 and surf_arr[Mesh.ARRAY_TEX_UV2] != null:
						has_uv2 = true
				if is_unified_face:
					# Unified FaceMat covers interior front face only; outer head/jaw/ear silhouette ink comes from BodyMat!
					# Skipping inverted-hull pass on FaceMat guarantees 0% black outline specks on sculpted eyelid creases.
					toon.next_pass = null
				else:
					var out_mat := ShaderMaterial.new()
					out_mat.shader = OUTLINE_SHADER
					out_mat.set_shader_parameter("use_region_palette", 0.0)
					if is_head_mesh:
						out_mat.set_shader_parameter("outline_color", Color(0.24, 0.12, 0.11, 1.0))
						out_mat.set_shader_parameter("outline_width", 0.0085)
						out_mat.set_shader_parameter("use_smooth_normal_uv2", 1.0 if has_uv2 else 0.0)
						out_mat.set_shader_parameter("z_bias", 0.0018)
						out_mat.set_shader_parameter("face_feature_thin", 1.0)
					elif is_hair:
						var hair_ink := Color(
							clampf(final_alb.r * 0.22, 0.04, 0.16),
							clampf(final_alb.g * 0.18, 0.03, 0.13),
							clampf(final_alb.b * 0.24, 0.05, 0.18),
							1.0
						)
						out_mat.set_shader_parameter("outline_color", hair_ink)
						out_mat.set_shader_parameter("outline_width", 0.010)
						out_mat.set_shader_parameter("use_smooth_normal_uv2", 1.0 if has_uv2 else 0.0)
						out_mat.set_shader_parameter("z_bias", 0.0032)
						out_mat.set_shader_parameter("face_feature_thin", 0.0)
					else:
						var stype := HERO_COLOR_SCRIPT.SURFACE_SKIN if is_skin else HERO_COLOR_SCRIPT.SURFACE_CLOTH
						var ink := Color(0.11, 0.07, 0.09, 1.0) if is_unified_body else HERO_COLOR_SCRIPT.pick_outline_ink_for_color(final_alb, stype, pal)
						out_mat.set_shader_parameter("outline_color", ink)
						out_mat.set_shader_parameter("outline_width", 0.010 if is_unified_body else 0.013)
						out_mat.set_shader_parameter("use_smooth_normal_uv2", 1.0 if (is_unified_body and has_uv2) else 0.0)
						out_mat.set_shader_parameter("z_bias", 0.0015 if is_unified_body else 0.0012)
						out_mat.set_shader_parameter("face_feature_thin", 0.0)
					toon.next_pass = out_mat
				mi.set_surface_override_material(s_idx, toon)
				_active_toon_mats.append(toon)
	return _active_toon_mats


func get_mannequin_submesh_triangle_counts() -> Dictionary:
	var out := {}
	for m in _always_visible_mannequin_meshes:
		if is_instance_valid(m):
			out[m.name] = _count_mesh_triangles(m.mesh)
	for region_bit in _body_region_meshes.keys():
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi):
				out[mi.name] = _count_mesh_triangles(mi.mesh)
	return out


func get_mannequin_vertex_count() -> int:
	var total := 0
	for m in _always_visible_mannequin_meshes:
		if is_instance_valid(m):
			total += _count_mesh_vertices(m.mesh)
	for region_bit in _body_region_meshes.keys():
		for m in _body_region_meshes[region_bit]:
			var mi := m as MeshInstance3D
			if is_instance_valid(mi):
				total += _count_mesh_vertices(mi.mesh)
	return total


func get_finger_bone_counts() -> Dictionary:
	if _skeleton == null:
		return {"left": 0, "right": 0, "total_bones": 0}
	var left_c := 0
	var right_c := 0
	var finger_tokens := ["thumb", "index", "middle", "ring", "little", "pinky"]
	for i in range(_skeleton.get_bone_count()):
		var bn := _skeleton.get_bone_name(i).to_lower()
		var is_f := false
		for tok in finger_tokens:
			if bn.contains(tok):
				is_f = true
				break
		if not is_f:
			continue
		if bn.contains("_l_") or bn.ends_with(".l") or bn.begins_with("left") or bn.contains("_left") or bn.contains(":left"):
			left_c += 1
		elif bn.contains("_r_") or bn.ends_with(".r") or bn.begins_with("right") or bn.contains("_right") or bn.contains(":right"):
			right_c += 1
	return {
		"left": left_c,
		"right": right_c,
		"total_bones": _skeleton.get_bone_count(),
	}


func compute_posed_silhouette_metrics() -> Dictionary:
	if _skeleton == null:
		return {"ok": false}
	var l_sh := _find_bone_by_candidates(_skeleton, LEFT_UPPER_ARM_CANDIDATES)
	var shoulder_joint_abs_x := absf(_skeleton.get_bone_global_pose(l_sh).origin.x) if l_sh >= 0 else 0.11

	var torso_max_abs_x := 0.0
	var min_foot_y := INF
	var max_crown_y := -INF
	for mi in _collect_all_avatar_meshes():
		if not is_instance_valid(mi) or mi.mesh == null or not _is_node_chain_visible(mi):
			continue
		var is_torso := mi.name.to_lower().contains("torso")
		for s_idx in range(mi.mesh.get_surface_count()):
			var arr := mi.mesh.surface_get_arrays(s_idx)
			if arr.is_empty():
				continue
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for v in verts:
				min_foot_y = minf(min_foot_y, v.y)
				max_crown_y = maxf(max_crown_y, v.y)
				if is_torso and v.y > 1.02 and v.y < 1.28:
					torso_max_abs_x = maxf(torso_max_abs_x, absf(v.x))

	var l_hand := _find_bone_by_candidates(_skeleton, PackedStringArray(["mixamorig_LeftHand", "J_Bip_L_Hand", "DEF-hand.L"]))
	var r_hand := _find_bone_by_candidates(_skeleton, PackedStringArray(["mixamorig_RightHand", "J_Bip_R_Hand", "DEF-hand.R"]))
	var l_foot := _find_bone_by_candidates(_skeleton, PackedStringArray(["mixamorig_LeftFoot", "J_Bip_L_Foot", "DEF-foot.L"]))
	var r_foot := _find_bone_by_candidates(_skeleton, PackedStringArray(["mixamorig_RightFoot", "J_Bip_R_Foot", "DEF-foot.R"]))
	var hips := _find_bone_by_candidates(_skeleton, HIPS_BONE_CANDIDATES)

	return {
		"ok": true,
		"forward_z_sign": _detect_character_forward_z(),
		"shoulder_joint_abs_x": shoulder_joint_abs_x,
		"torso_max_abs_x": torso_max_abs_x,
		"shoulder_overhang_m": maxf(0.0, torso_max_abs_x - shoulder_joint_abs_x),
		"rest_min_y": min_foot_y,
		"rest_max_y": max_crown_y,
		"hips_pose": _skeleton.get_bone_global_pose(hips).origin if hips >= 0 else Vector3.ZERO,
		"left_hand_pose": _skeleton.get_bone_global_pose(l_hand).origin if l_hand >= 0 else Vector3.ZERO,
		"right_hand_pose": _skeleton.get_bone_global_pose(r_hand).origin if r_hand >= 0 else Vector3.ZERO,
		"left_foot_pose": _skeleton.get_bone_global_pose(l_foot).origin if l_foot >= 0 else Vector3.ZERO,
		"right_foot_pose": _skeleton.get_bone_global_pose(r_foot).origin if r_foot >= 0 else Vector3.ZERO,
	}


# -----------------------------------------------------------------------------
# Pure-Math Off-Tree Retargeter & SDCharacterRig Mainline v3 Integration
# -----------------------------------------------------------------------------

func remap_skeleton_to_def_names() -> int:
	if _skeleton == null:
		return 0
	var jbip_to_def := _get_jbip_to_def_map()
	var mixamo_to_def := _get_mixamo_to_def_map()
	var renamed := 0
	for def_b in DEF_TO_JBIP_MAP.keys():
		var jbip_b: String = DEF_TO_JBIP_MAP[def_b]
		var bi := _skeleton.find_bone(jbip_b)
		if bi < 0 and DEF_TO_MIXAMO_MAP.has(def_b):
			var mx_b: String = DEF_TO_MIXAMO_MAP[def_b]
			bi = _skeleton.find_bone(mx_b)
			if bi < 0:
				bi = _skeleton.find_bone(mx_b.replace("mixamorig_", "mixamorig:"))
		if bi >= 0:
			_skeleton.set_bone_name(bi, def_b)
			renamed += 1

	# Remap Skin named/indexed binds across all mannequin, head, and outfit MeshInstance3Ds
	for mi in _collect_all_avatar_meshes():
		if not is_instance_valid(mi) or mi.skin == null:
			continue
		var old_s := mi.skin
		var new_s := Skin.new()
		for b_i in range(old_s.get_bind_count()):
			var b_name := String(old_s.get_bind_name(b_i))
			if b_name.is_empty():
				var sb := old_s.get_bind_bone(b_i)
				if sb >= 0 and sb < _skeleton.get_bone_count():
					b_name = _skeleton.get_bone_name(sb)
			elif jbip_to_def.has(b_name):
				b_name = String(jbip_to_def[b_name])
			elif mixamo_to_def.has(b_name):
				b_name = String(mixamo_to_def[b_name])
			var b_pose := old_s.get_bind_pose(b_i)
			if not b_name.is_empty():
				new_s.add_named_bind(b_name, b_pose)
			else:
				new_s.add_bind(old_s.get_bind_bone(b_i), b_pose)
		mi.skin = new_s

	_is_def_remapped = true
	_head_bone_idx = _find_bone_by_candidates(_skeleton, HEAD_BONE_CANDIDATES)
	_neck_bone_idx = _find_bone_by_candidates(_skeleton, NECK_BONE_CANDIDATES)
	var sock_idx := _get_active_socket_bone_idx()
	if is_instance_valid(_head_wig_socket) and sock_idx >= 0:
		_head_wig_socket.bone_name = _skeleton.get_bone_name(sock_idx)
		_head_wig_socket.bone_idx = sock_idx
		_refresh_wig_socket_alignment()
	return renamed


static func _preset_for_body_id(body_id: String) -> BodyPreset:
	match body_id:
		"body_agile":
			return BodyPreset.AGILE
		"body_heavy":
			return BodyPreset.HEAVY
		_:
			return BodyPreset.BALANCED


static func _default_v2_loadout_for_body_morph(body_id: String) -> Dictionary:
	match body_id:
		"body_agile":
			return {
				"body_id": "body_female_agile",
				"head_id": "head_female_01_standard",
				"wig_id": "wig_02_bob_cut",
				"gender": "female",
			}
		"body_heavy":
			return {
				"body_id": "body_male_heavy",
				"head_id": "head_male_03_broad",
				"wig_id": "wig_07_undercut_slick",
				"gender": "male",
			}
		_:
			return {
				"body_id": "body_male_balanced",
				"head_id": "head_male_01_standard",
				"wig_id": "wig_01_spiky_short",
				"gender": "male",
			}


func assemble_male_v3(with_mma_shorts: bool = false) -> Dictionary:
	var res := assemble_modular_v2({
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
	})
	if not bool(res.get("ok", false)):
		return res
	if with_mma_shorts and not MODULAR_MALE_OUTFIT_01_GLB.is_empty() and _asset_exists(MODULAR_MALE_OUTFIT_01_GLB):
		var mma_mask: int = BodyRegionMask.THIGHS | BodyRegionMask.FEET
		var eq := equip_garment(GarmentSlot.BOTTOM, MODULAR_MALE_OUTFIT_01_GLB, mma_mask)
		if not bool(eq.get("ok", false)):
			return eq
	return validate_assembly()


# Any mounted v2 body of the same build counts (body_female_heavy serves body_heavy). Matching only the default
# body made every weapon swap of a My Page look rebuild the default avatar: a 1-2s cold-load freeze and the look lost.
func can_reuse_for_body(body_id: String) -> bool:
	return _skeleton != null and _mannequin_root != null and _is_def_remapped and not _loaded_v2_body_id.is_empty() \
		and _loaded_v2_body_id.ends_with(body_id.trim_prefix("body"))


func assemble_for_fighter_rig(body_id: String, pal: Dictionary = {}) -> Dictionary:
	var loadout := _default_v2_loadout_for_body_morph(body_id)
	var target_v2_body := String(loadout.get("body_id", "body_male_balanced"))
	var target_v2_head := String(loadout.get("head_id", "head_male_01_standard"))
	var target_v2_wig := String(loadout.get("wig_id", "wig_01_spiky_short"))
	var target_preset := _preset_for_body_id(body_id)

	# Fast <0.2ms path when a sculpted Modular v2 body of this build is already mounted
	if can_reuse_for_body(body_id):
		apply_body_preset(target_preset)
		var reused_mats := apply_body_palette_lookdev(body_id, pal, _loaded_gender == "male")
		return {
			"ok": true,
			"reused": true,
			"body_id": _loaded_v2_body_id,
			"head_id": _loaded_v2_head_id,
			"wig_id": _loaded_v2_wig_id,
			"gender": _loaded_gender,
			"is_male": _loaded_gender == "male",
			"preset": target_preset,
			"toon_mats": reused_mats,
		}

	var asm := assemble_modular_v2({
		"body_id": target_v2_body,
		"head_id": target_v2_head,
		"wig_id": target_v2_wig,
		"remap_to_def": true,
		"mount_animations": true,
	})
	if not bool(asm.get("ok", false)):
		return {"ok": false, "error": String(asm.get("error", "FAILED_MODULAR_V2_LOAD"))}

	apply_body_preset(target_preset)
	var mats := apply_body_palette_lookdev(body_id, pal, _loaded_gender == "male")

	return {
		"ok": true,
		"reused": false,
		"body_id": _loaded_v2_body_id,
		"head_id": _loaded_v2_head_id,
		"wig_id": _loaded_v2_wig_id,
		"gender": _loaded_gender,
		"is_male": _loaded_gender == "male",
		"preset": target_preset,
		"toon_mats": mats,
	}


func _ensure_modular_anim_player() -> void:
	if _mannequin_root == null:
		return
	if not is_instance_valid(_anim_player) or _anim_player.get_parent() != _mannequin_root:
		_anim_player = AnimationPlayer.new()
		_anim_player.name = "ModularAnimPlayer"
		_mannequin_root.add_child(_anim_player)
		_anim_player.root_node = NodePath("..")
		_anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL


func set_hit_flash_amount(amount: float) -> void:
	var clamped_amt := clampf(amount, 0.0, 0.25)
	for m in _active_toon_mats:
		if is_instance_valid(m):
			m.set_shader_parameter("flash_amount", clamped_amt)


static func _build_single_fighter_anim_lib(lib_key: String, tgt_skel: Skeleton3D, skel_rel_path: String) -> AnimationLibrary:
	match lib_key:
		"":
			return _retarget_glb_to_library(BASE_FIGHTER_GLB_PATH, tgt_skel, skel_rel_path, BASE_LOCOMOTION_CLIPS, BASE_LOOPING_CLIPS)
		"ual2":
			return _retarget_glb_to_library(UAL2_COMBAT_GLB_PATH, tgt_skel, skel_rel_path, UAL2_ESSENTIAL_CLIPS, UAL2_LOOPING_CLIPS)
		"mixamo":
			return _retarget_glb_to_library(MIXAMO_CORE_COMBAT_GLB, tgt_skel, skel_rel_path, PackedStringArray(), MIXAMO_CORE_LOOP_CLIPS)
		"mixamo_capoeira":
			return _retarget_glb_to_library(MIXAMO_CAPOEIRA_GLB, tgt_skel, skel_rel_path, PackedStringArray(), CAPOEIRA_LOOP_CLIPS)
		"mixamo_action_adventure":
			return _retarget_glb_to_library(MIXAMO_ACTION_ADVENTURE_GLB, tgt_skel, skel_rel_path, PackedStringArray(), ACTION_ADVENTURE_LOOP_CLIPS)
		"cmu":
			return _retarget_tres_to_library(CMU_MARTIAL_TRES, tgt_skel, skel_rel_path, PackedStringArray(), PackedStringArray(), 20.0)
		"ext":
			return _retarget_tres_to_library(EXTERNAL_CC0_COMBAT_TRES, tgt_skel, skel_rel_path, PackedStringArray(), EXTERNAL_CC0_LOOP_CLIPS, 20.0)
		"cr":
			return MotionLibraryLoader.retarget_glb_for_skeleton(MotionLibraryLoader.CLEANROOM_AGILE_HEAVY_GLB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), PackedStringArray(), 30.0)
		_:
			return AnimationLibrary.new()


func _mount_fighter_rig_animation_libraries(gender_key: String) -> void:
	if _skeleton == null or _mannequin_root == null:
		return
	_ensure_modular_anim_player()
	var skel_rel_path := String(_mannequin_root.get_path_to(_skeleton))
	var cache_key := "%s|%s" % [gender_key, skel_rel_path]
	var lib_bundle: Dictionary
	if _shared_fighter_libs_by_gender.has(cache_key):
		lib_bundle = _shared_fighter_libs_by_gender[cache_key] as Dictionary
	else:
		lib_bundle = _shared_fighter_partial_libs.get(cache_key, {}) as Dictionary
		for lib_key in FIGHTER_ANIM_LIB_KEYS:
			if not lib_bundle.has(lib_key):
				lib_bundle[lib_key] = _build_single_fighter_anim_lib(lib_key, _skeleton, skel_rel_path)
		if not lib_bundle.has("kk"):
			lib_bundle["kk"] = AnimationLibrary.new()
		_shared_fighter_libs_by_gender[cache_key] = lib_bundle
		_shared_fighter_partial_libs.erase(cache_key)
	if MODULAR_V2_BODIES.has(gender_key):
		_fully_warmed_bodies[gender_key] = true

	for lib_name_v in lib_bundle.keys():
		var lname := String(lib_name_v)
		var lib := lib_bundle[lib_name_v] as AnimationLibrary
		if lib == null:
			continue
		if _anim_player.has_animation_library(lname):
			_anim_player.remove_animation_library(lname)
		_anim_player.add_animation_library(lname, lib)


static func _retarget_tres_to_library(
	tres_path: String,
	tgt_skel: Skeleton3D,
	skel_rel_path: String,
	filter_clips: PackedStringArray,
	loop_clips: PackedStringArray,
	sample_fps: float = 30.0
) -> AnimationLibrary:
	var out_lib := AnimationLibrary.new()
	if tgt_skel == null or not _asset_exists(tres_path) or not _asset_exists(BASE_FIGHTER_GLB_PATH):
		return out_lib
	var src_lib: AnimationLibrary = _shared_anim_tres_cache.get(tres_path, null) as AnimationLibrary
	if src_lib == null:
		src_lib = ResourceLoader.load(tres_path) as AnimationLibrary
		if src_lib != null:
			_shared_anim_tres_cache[tres_path] = src_lib
	if src_lib == null:
		return out_lib
	var base_root := _instantiate_cached_glb_or_scene(BASE_FIGHTER_GLB_PATH)
	if base_root == null:
		return out_lib
	var src_skel := _find_first_skeleton_static(base_root)
	if src_skel == null:
		base_root.free()
		return out_lib
	var src_anims: Dictionary = {}
	for aname in src_lib.get_animation_list():
		src_anims[String(aname)] = src_lib.get_animation(aname)
	out_lib = _retarget_anim_dict_to_library(src_anims, src_skel, tgt_skel, skel_rel_path, filter_clips, loop_clips, sample_fps)
	base_root.free()
	return out_lib


static func _retarget_glb_to_library(
	glb_path: String,
	tgt_skel: Skeleton3D,
	skel_rel_path: String,
	filter_clips: PackedStringArray,
	loop_clips: PackedStringArray,
	sample_fps: float = 30.0
) -> AnimationLibrary:
	var out_lib := AnimationLibrary.new()
	if tgt_skel == null or not _asset_exists(glb_path):
		return out_lib

	var src_root := _instantiate_cached_glb_or_scene(glb_path)
	if src_root == null:
		return out_lib

	var src_ap := _find_first_anim_player_static(src_root)
	var src_skel := _find_first_skeleton_static(src_root)
	var fallback_base_root: Node3D = null
	if src_skel == null and glb_path != BASE_FIGHTER_GLB_PATH and _asset_exists(BASE_FIGHTER_GLB_PATH):
		fallback_base_root = _instantiate_cached_glb_or_scene(BASE_FIGHTER_GLB_PATH)
		if fallback_base_root != null:
			src_skel = _find_first_skeleton_static(fallback_base_root)

	if src_skel == null or src_ap == null:
		if fallback_base_root != null:
			fallback_base_root.free()
		src_root.free()
		return out_lib

	var src_anims: Dictionary = {}
	for aname in src_ap.get_animation_list():
		src_anims[String(aname)] = src_ap.get_animation(aname)
	out_lib = _retarget_anim_dict_to_library(src_anims, src_skel, tgt_skel, skel_rel_path, filter_clips, loop_clips, sample_fps)

	if fallback_base_root != null:
		fallback_base_root.free()
	src_root.free()
	return out_lib


static func _retarget_anim_dict_to_library(
	src_anims: Dictionary,
	src_skel: Skeleton3D,
	tgt_skel: Skeleton3D,
	skel_rel_path: String,
	filter_clips: PackedStringArray,
	loop_clips: PackedStringArray,
	sample_fps: float = 30.0
) -> AnimationLibrary:
	var out_lib := AnimationLibrary.new()
	if src_skel == null or tgt_skel == null or src_anims.is_empty():
		return out_lib
	var fps_use := clampf(sample_fps, 15.0, 60.0)
	var src_count := src_skel.get_bone_count()
	var tgt_count := tgt_skel.get_bone_count()

	var tgt_to_src_arr := PackedInt32Array()
	tgt_to_src_arr.resize(tgt_count)
	tgt_to_src_arr.fill(-1)
	var needed_src_mask := PackedByteArray()
	needed_src_mask.resize(src_count)
	var needed_tgt_mask := PackedByteArray()
	needed_tgt_mask.resize(tgt_count)

	for def_b in DEF_TO_JBIP_MAP.keys():
		var jbip_b: String = DEF_TO_JBIP_MAP[def_b]
		var s_idx := src_skel.find_bone(def_b)
		var t_idx := tgt_skel.find_bone(def_b)
		if t_idx < 0:
			t_idx = tgt_skel.find_bone(jbip_b)
		if t_idx < 0 and DEF_TO_MIXAMO_MAP.has(def_b):
			var mx_b: String = DEF_TO_MIXAMO_MAP[def_b]
			t_idx = tgt_skel.find_bone(mx_b)
			if t_idx < 0:
				t_idx = tgt_skel.find_bone(mx_b.replace("mixamorig_", "mixamorig:"))
		if s_idx >= 0 and t_idx >= 0:
			tgt_to_src_arr[t_idx] = s_idx
			var cs := s_idx
			while cs >= 0 and needed_src_mask[cs] == 0:
				needed_src_mask[cs] = 1
				cs = src_skel.get_bone_parent(cs)
			var ct := t_idx
			while ct >= 0 and needed_tgt_mask[ct] == 0:
				needed_tgt_mask[ct] = 1
				ct = tgt_skel.get_bone_parent(ct)

	var s_hips := src_skel.find_bone("DEF-hips")
	var t_hips := -1
	for hc in HIPS_BONE_CANDIDATES:
		var hi := tgt_skel.find_bone(hc)
		if hi >= 0:
			t_hips = hi
			break

	var src_hips_chain := PackedInt32Array()
	if s_hips >= 0:
		var h_anc: Array[int] = []
		var ch := s_hips
		while ch >= 0:
			needed_src_mask[ch] = 1
			h_anc.append(ch)
			ch = src_skel.get_bone_parent(ch)
		h_anc.reverse()
		src_hips_chain = PackedInt32Array(h_anc)

	var src_parents := PackedInt32Array()
	src_parents.resize(src_count)
	var src_local_rest_q: Array[Quaternion] = []
	src_local_rest_q.resize(src_count)
	var src_local_rest_pos := PackedVector3Array()
	src_local_rest_pos.resize(src_count)
	var src_global_rest_q_inv: Array[Quaternion] = []
	src_global_rest_q_inv.resize(src_count)
	var topo_src_list: Array[int] = []
	for s_bi in range(src_count):
		src_parents[s_bi] = src_skel.get_bone_parent(s_bi)
		var r_xf := src_skel.get_bone_rest(s_bi)
		src_local_rest_q[s_bi] = r_xf.basis.get_rotation_quaternion()
		src_local_rest_pos[s_bi] = r_xf.origin
		src_global_rest_q_inv[s_bi] = src_skel.get_bone_global_rest(s_bi).basis.get_rotation_quaternion().inverse()
		if needed_src_mask[s_bi] != 0:
			topo_src_list.append(s_bi)
	topo_src_list.sort_custom(func(a: int, b: int) -> bool:
		return _get_bone_depth_static(src_skel, a) < _get_bone_depth_static(src_skel, b)
	)
	var topo_src_indices := PackedInt32Array(topo_src_list)

	var fwd_z := -1.0
	for lc in LEFT_UPPER_ARM_CANDIDATES:
		var li := tgt_skel.find_bone(lc)
		if li >= 0:
			var lx := tgt_skel.get_bone_global_rest(li).origin.x
			fwd_z = 1.0 if lx > 0.01 else -1.0
			break
	var need_flip := fwd_z < 0.0
	var flip_q := Quaternion(Vector3.UP, PI) if need_flip else Quaternion.IDENTITY
	var flip_q_inv := flip_q.inverse()

	var tgt_rest_align := MotionLibraryLoader.compute_tpose_rest_align_for_skeleton(tgt_skel, src_skel, fwd_z)
	var tgt_parents := PackedInt32Array()
	tgt_parents.resize(tgt_count)
	var tgt_local_rest_q: Array[Quaternion] = []
	tgt_local_rest_q.resize(tgt_count)
	var tgt_retarget_rhs: Array[Quaternion] = []
	tgt_retarget_rhs.resize(tgt_count)
	var tgt_track_paths: Array[NodePath] = []
	tgt_track_paths.resize(tgt_count)
	var topo_tgt_list: Array[int] = []
	for t_bi in range(tgt_count):
		tgt_parents[t_bi] = tgt_skel.get_bone_parent(t_bi)
		tgt_local_rest_q[t_bi] = tgt_skel.get_bone_rest(t_bi).basis.get_rotation_quaternion()
		var s_mapped := tgt_to_src_arr[t_bi]
		if s_mapped >= 0:
			var tgt_g_q := (tgt_rest_align[t_bi] * tgt_skel.get_bone_global_rest(t_bi).basis.get_rotation_quaternion()).normalized()
			if need_flip:
				tgt_retarget_rhs[t_bi] = src_global_rest_q_inv[s_mapped] * flip_q_inv * tgt_g_q
			else:
				tgt_retarget_rhs[t_bi] = src_global_rest_q_inv[s_mapped] * tgt_g_q
			tgt_track_paths[t_bi] = NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_bi)])
		if needed_tgt_mask[t_bi] != 0:
			topo_tgt_list.append(t_bi)
	topo_tgt_list.sort_custom(func(a: int, b: int) -> bool:
		return _get_bone_depth_static(tgt_skel, a) < _get_bone_depth_static(tgt_skel, b)
	)
	var topo_tgt_indices := PackedInt32Array(topo_tgt_list)

	var s_hips_rest_y := src_skel.get_bone_global_rest(s_hips).origin.y if s_hips >= 0 else 0.917
	var t_hips_global_rest := tgt_skel.get_bone_global_rest(t_hips) if t_hips >= 0 else Transform3D.IDENTITY
	var t_hips_parent := tgt_skel.get_bone_parent(t_hips) if t_hips >= 0 else -1
	var t_hips_parent_global_inv := tgt_skel.get_bone_global_rest(t_hips_parent).affine_inverse() if t_hips_parent >= 0 else Transform3D.IDENTITY
	var hips_scale_y := t_hips_global_rest.origin.y / maxf(s_hips_rest_y, 0.25)
	var t_hips_path := NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_hips)]) if t_hips >= 0 else NodePath()

	var use_filter := not filter_clips.is_empty()
	var src_posed_q: Array[Quaternion] = []
	src_posed_q.resize(src_count)
	var tgt_posed_q: Array[Quaternion] = []
	tgt_posed_q.resize(tgt_count)
	var src_rot_track_arr := PackedInt32Array()
	src_rot_track_arr.resize(src_count)
	var src_pos_track_arr := PackedInt32Array()
	src_pos_track_arr.resize(src_count)
	var track_rot_arr := PackedInt32Array()
	track_rot_arr.resize(tgt_count)
	var prev_q_arr: Array[Quaternion] = []
	prev_q_arr.resize(tgt_count)

	for aname_v in src_anims.keys():
		var aname := String(aname_v)
		if aname == "RESET" or aname.ends_with("_RM"):
			continue
		if use_filter and not filter_clips.has(aname):
			continue
		var s_anim := src_anims[aname_v] as Animation
		if s_anim == null or s_anim.length <= 0.01:
			continue

		src_rot_track_arr.fill(-1)
		src_pos_track_arr.fill(-1)
		for ti in range(s_anim.get_track_count()):
			var tp_str := String(s_anim.track_get_path(ti))
			var c_pos := tp_str.find(":")
			if c_pos < 0:
				continue
			var b_name := tp_str.substr(c_pos + 1)
			var s_bi := src_skel.find_bone(b_name)
			if s_bi < 0:
				continue
			var tt := s_anim.track_get_type(ti)
			if tt == Animation.TYPE_ROTATION_3D:
				src_rot_track_arr[s_bi] = ti
			elif tt == Animation.TYPE_POSITION_3D:
				src_pos_track_arr[s_bi] = ti

		var new_anim := Animation.new()
		new_anim.length = s_anim.length
		new_anim.loop_mode = Animation.LOOP_LINEAR if loop_clips.has(aname) else s_anim.loop_mode
		new_anim.step = 1.0 / fps_use

		track_rot_arr.fill(-1)
		for t_idx in topo_tgt_indices:
			if tgt_to_src_arr[t_idx] < 0:
				continue
			var tr := new_anim.add_track(Animation.TYPE_ROTATION_3D)
			new_anim.track_set_path(tr, tgt_track_paths[t_idx])
			track_rot_arr[t_idx] = tr

		var hips_pos_track := -1
		if t_hips >= 0 and s_hips >= 0:
			hips_pos_track = new_anim.add_track(Animation.TYPE_POSITION_3D)
			new_anim.track_set_path(hips_pos_track, t_hips_path)

		var n_steps := maxi(2, int(round(s_anim.length * fps_use)) + 1)

		for si in range(n_steps):
			var t_sec := minf(float(si) / fps_use, s_anim.length)

			# 1. Pure-math quaternion forward kinematics on needed source bones (works 100% off-tree)
			for s_bi in topo_src_indices:
				var sp := src_parents[s_bi]
				var rt := src_rot_track_arr[s_bi]
				var l_rot: Quaternion = s_anim.rotation_track_interpolate(rt, t_sec) if rt >= 0 else src_local_rest_q[s_bi]
				src_posed_q[s_bi] = (src_posed_q[sp] * l_rot) if sp >= 0 else l_rot

			# 2. Global delta rotation retarget onto target skeleton rest poses
			for t_idx in topo_tgt_indices:
				var p_idx := tgt_parents[t_idx]
				var p_global_q: Quaternion = tgt_posed_q[p_idx] if p_idx >= 0 else Quaternion.IDENTITY
				var s_idx := tgt_to_src_arr[t_idx]
				if s_idx >= 0:
					var s_cur_q := src_posed_q[s_idx]
					var desired_g_q: Quaternion = ((flip_q * s_cur_q) * tgt_retarget_rhs[t_idx]).normalized() if need_flip else (s_cur_q * tgt_retarget_rhs[t_idx]).normalized()
					var local_pose_q: Quaternion = (p_global_q.inverse() * desired_g_q).normalized()
					if si > 0 and prev_q_arr[t_idx].dot(local_pose_q) < 0.0:
						local_pose_q = -local_pose_q
					prev_q_arr[t_idx] = local_pose_q
					new_anim.rotation_track_insert_key(track_rot_arr[t_idx], t_sec, local_pose_q)
					tgt_posed_q[t_idx] = desired_g_q
				else:
					tgt_posed_q[t_idx] = (p_global_q * tgt_local_rest_q[t_idx]).normalized()

			# 3. Hips vertical bounce retarget (XZ drift stripped cleanly)
			if hips_pos_track >= 0:
				var cur_pos := Vector3.ZERO
				for h_bi in src_hips_chain:
					var hp := src_parents[h_bi]
					var pt := src_pos_track_arr[h_bi]
					var lp: Vector3 = s_anim.position_track_interpolate(pt, t_sec) if pt >= 0 else src_local_rest_pos[h_bi]
					cur_pos = (cur_pos + src_posed_q[hp] * lp) if hp >= 0 else lp
				var dy := (cur_pos.y - s_hips_rest_y) * hips_scale_y
				var desired_g_origin := Vector3(
					t_hips_global_rest.origin.x,
					maxf(0.12, t_hips_global_rest.origin.y + dy),
					t_hips_global_rest.origin.z
				)
				var local_hips_pos: Vector3 = t_hips_parent_global_inv * desired_g_origin
				new_anim.position_track_insert_key(hips_pos_track, t_sec, local_hips_pos)

		out_lib.add_animation(aname, new_anim)

	return out_lib


func mount_mixamo_animation_library(glb_path: String = MIXAMO_CORE_COMBAT_GLB, lib_name: String = "mixamo") -> int:
	if _skeleton == null or _mannequin_root == null:
		return 0
	_ensure_modular_anim_player()
	var skel_rel_path := String(_mannequin_root.get_path_to(_skeleton))
	var loop_c := MIXAMO_CORE_LOOP_CLIPS if glb_path == MIXAMO_CORE_COMBAT_GLB else (
		ACTION_ADVENTURE_LOOP_CLIPS if glb_path == MIXAMO_ACTION_ADVENTURE_GLB else (
			CAPOEIRA_LOOP_CLIPS if glb_path == MIXAMO_CAPOEIRA_GLB else PackedStringArray()
		)
	)
	var out_lib := _retarget_glb_to_library(glb_path, _skeleton, skel_rel_path, PackedStringArray(), loop_c)
	var added_count := out_lib.get_animation_list().size()
	if added_count <= 0:
		return 0
	if _anim_player.has_animation_library(lib_name):
		_anim_player.remove_animation_library(lib_name)
	_anim_player.add_animation_library(lib_name, out_lib)
	return added_count


func play_animation(anim_name: String, seek_sec: float = -1.0) -> bool:
	if not is_instance_valid(_anim_player) or not _anim_player.has_animation(anim_name):
		return false
	reset_pose()
	_anim_player.play(anim_name, 0.0, 1.0)
	var eval_t := 0.0 if seek_sec < 0.0 else seek_sec
	_anim_player.seek(eval_t, true)
	_anim_player.advance(0.0)
	_apply_animation_tracks_direct(_anim_player.get_animation(anim_name), eval_t)
	return true


func seek_animation(time_sec: float) -> void:
	if is_instance_valid(_anim_player):
		_anim_player.seek(time_sec, true)
		_anim_player.advance(0.0)
		if _anim_player.current_animation != "" and _anim_player.has_animation(_anim_player.current_animation):
			_apply_animation_tracks_direct(_anim_player.get_animation(_anim_player.current_animation), time_sec)


func apply_animation_tracks_direct(anim: Animation, time_sec: float) -> void:
	_apply_animation_tracks_direct(anim, time_sec)


func _apply_animation_tracks_direct(anim: Animation, time_sec: float) -> void:
	if anim == null or _skeleton == null:
		return
	var clamped_t := clampf(time_sec, 0.0, anim.length)
	for ti in range(anim.get_track_count()):
		var tp_str := String(anim.track_get_path(ti))
		var c_pos := tp_str.find(":")
		if c_pos < 0:
			continue
		var b_name := tp_str.substr(c_pos + 1)
		var b_idx := _skeleton.find_bone(b_name)
		if b_idx < 0:
			continue
		var t_type := anim.track_get_type(ti)
		if t_type == Animation.TYPE_ROTATION_3D:
			_skeleton.set_bone_pose_rotation(b_idx, anim.rotation_track_interpolate(ti, clamped_t))
		elif t_type == Animation.TYPE_POSITION_3D:
			_skeleton.set_bone_pose_position(b_idx, anim.position_track_interpolate(ti, clamped_t))
	_skeleton.force_update_all_bone_transforms()


static func _find_first_skeleton_static(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var found := _find_first_skeleton_static(ch)
		if found != null:
			return found
	return null


static func _find_first_anim_player_static(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var f := _find_first_anim_player_static(ch)
		if f != null:
			return f
	return null


static func _get_bone_depth_static(skel: Skeleton3D, b_idx: int) -> int:
	var d := 0
	var cur := skel.get_bone_parent(b_idx)
	while cur >= 0:
		d += 1
		cur = skel.get_bone_parent(cur)
	return d


func _find_first_anim_player(node: Node) -> AnimationPlayer:
	return _find_first_anim_player_static(node)


func _get_bone_depth(skel: Skeleton3D, b_idx: int) -> int:
	return _get_bone_depth_static(skel, b_idx)
