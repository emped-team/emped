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
const MANNEQUIN_MAX_TRIS: int = 22000
const UPPER_ARMS_MIN_TRIS: int = 450
const FOREARMS_MIN_TRIS: int = 350
const NECK_SEAM_STANDARD_Y: float = 1.38
const HEAD_WIG_SOCKET_LOCAL_OFFSET := Vector3(0.0, 0.165, 0.0)
const HEAD_WIG_SOCKET_NAME := "Head_Wig_Socket"

# Variant 02 parts (wig_male_02_layered_crest, wig_female_03_high_ponytail, outfit_male_02_brawler_vest,
# outfit_female_02_track_jacket) are switched off since 2026-12-04: the art audit rejected them and the
# characters are about to be replaced by new models. The GLBs stay on disk; set to true to re-enable.
const VARIANT02_PARTS_ENABLED: bool = false

# Tripo3D bodies from assets/models/tripo/ (2026-12-04). One fixed set per body id; set to false to go back
# to the modular v3 mannequins. neck_y is the in-game neck bone height (m) each body is scaled to, taken
# from the mannequin it replaces, so reach, hit boxes and camera framing keep working unchanged.
# The parts share no origin, so wigs and bodies carry fit knobs (tuned by eye from renders): fit = wig cap
# size / skull size, lift and head sink = fractions of head height.
const TRIPO_BODIES_ENABLED: bool = true
const TRIPO_DIR := "res://assets/models/tripo/"
# Default look per body id (used for AI fighters and until the player picks one in the lobby).
const TRIPO_DEFAULT_LOOKS := {
	"body_agile": {"male": false, "head": 0, "wig": 1},
	"body_balanced": {"male": true, "head": 0, "wig": 0},
	"body_heavy": {"male": true, "head": 2, "wig": 6},
}
const TRIPO_SHAPES := {"body_agile": "agile", "body_balanced": "balanced", "body_heavy": "heavy"}
const TRIPO_NECK_Y := {"male": {"agile": 1.40, "balanced": 1.46, "heavy": 1.52}, "female": {"agile": 1.35, "balanced": 1.40, "heavy": 1.46}}
const TRIPO_HEAD_SINK := {"agile": 0.22, "balanced": 0.22, "heavy": 0.34}
const TRIPO_HEADS := {
	"male": ["head_male_01_standard", "head_male_02_sharp", "head_male_03_broad", "head_male_04_mature", "head_male_05_youth"],
	"female": ["head_female_01_standard", "head_female_02_soft", "head_female_03_sharp", "head_female_04_mature", "head_female_05_cute"],
}
const TRIPO_WIGS: PackedStringArray = ["wig_01_spiky_short", "wig_02_bob_cut", "wig_03_high_ponytail", "wig_04_long_straight", "wig_05_wavy_medium", "wig_06_wolf_cut", "wig_07_undercut_slick", "wig_08_curly_afro", "wig_09_twin_tails", "wig_10_messy_bun"]
const TRIPO_WIG_FIT_DEFAULT := {"fit": 1.25, "lift": 0.08}
# Long or tied-up wigs hide where the skull sits inside their bounding box, so those name it in the wig's own
# units: cap_w = hair width at the temples, cap_z = skull centre front/back, cap_top = crown height.
# deep stretches front-to-back the wigs that came out as a flat front shell with an open back.
const TRIPO_WIG_FIT := {
	"wig_01_spiky_short": {"fit": 1.30, "lift": 0.10},
	"wig_02_bob_cut": {"fit": 1.18, "lift": 0.04},
	"wig_03_high_ponytail": {"fit": 1.15, "lift": 0.08, "cap_w": 0.32, "cap_z": 0.25, "cap_top": 0.93},
	"wig_05_wavy_medium": {"fit": 1.15, "lift": 0.08, "cap_w": 0.40, "cap_z": 0.09, "deep": 1.3},
	"wig_07_undercut_slick": {"fit": 1.25, "lift": 0.10},
	"wig_08_curly_afro": {"fit": 1.15, "lift": 0.08, "cap_w": 0.42, "cap_z": 0.07, "deep": 1.3},
	"wig_10_messy_bun": {"fit": 1.15, "lift": 0.08, "cap_w": 0.60, "cap_z": 0.05, "cap_top": 0.86},
}
const TRIPO_HEAD_HEIGHT_RATIO: float = 0.215  # head height / headless body height (tripo manifest)
const TRIPO_SCALP_CAP_BASE: float = 0.50  # cap rim height inside the skull slice (0 = mid-face, 1 = crown)
const TRIPO_SCALP_CAP_TILT_DEG: float = 22.0
const TRIPO_SCALP_CAP_BACK: float = 0.06  # cap shift toward the back of the head, as a fraction of skull depth
const TRIPO_PART_YAW_DEG: float = 0.0  # heads and wigs already face +Z once the body skeleton is baked to +Z (the README +90 is for the unbaked skeleton space)

const MODULAR_FEMALE_MANNEQUIN_GLB := "res://assets/models/modular/mannequin_female_base.glb"
const MODULAR_FEMALE_HEAD_01_GLB := "res://assets/models/modular/head_female_01_anime.glb"
const MODULAR_WIG_02_BOB_GLB := "res://assets/models/modular/wig_02_twist_bob.glb"
const MODULAR_FEMALE_WIG_03_GLB := "res://assets/models/modular/wig_female_03_high_ponytail.glb"
const MODULAR_FEMALE_OUTFIT_01_GLB := "res://assets/models/modular/outfit_female_01_athletic_set.glb"
const MODULAR_FEMALE_OUTFIT_02_GLB := "res://assets/models/modular/outfit_female_02_track_jacket.glb"

const MODULAR_MALE_MANNEQUIN_GLB := "res://assets/models/modular/mannequin_male_base.glb"
const MODULAR_MALE_HEAD_01_GLB := "res://assets/models/modular/head_male_01_fighter.glb"
const MODULAR_MALE_WIG_01_GLB := "res://assets/models/modular/wig_male_01_martial.glb"
const MODULAR_MALE_WIG_02_GLB := "res://assets/models/modular/wig_male_02_layered_crest.glb"
const MODULAR_MALE_OUTFIT_01_GLB := "res://assets/models/modular/outfit_male_01_mma_shorts.glb"
const MODULAR_MALE_OUTFIT_02_GLB := "res://assets/models/modular/outfit_male_02_brawler_vest.glb"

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

const HEAD_BONE_CANDIDATES: PackedStringArray = [
	"J_Bip_C_Head",
	"Head",
	"DEF-spine.006",
	"DEF-head",
	"mixamorig:Head",
	"head",
]

const NECK_BONE_CANDIDATES: PackedStringArray = [
	"J_Bip_C_Neck",
	"Neck",
	"DEF-spine.005",
	"DEF-neck",
	"mixamorig:Neck",
	"neck",
]

const HIPS_BONE_CANDIDATES: PackedStringArray = [
	"J_Bip_C_Hips",
	"Hips",
	"DEF-spine",
	"DEF-hips",
	"mixamorig:Hips",
]

const UPPER_CHEST_CANDIDATES: PackedStringArray = [
	"J_Bip_C_UpperChest",
	"UpperChest",
	"J_Bip_C_Chest",
	"Chest",
	"DEF-spine.003",
	"DEF-spine.002",
]

const LEFT_UPPER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_L_UpperArm", "LeftUpperArm", "DEF-upper_arm.L", "mixamorig:LeftArm"]
const RIGHT_UPPER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_R_UpperArm", "RightUpperArm", "DEF-upper_arm.R", "mixamorig:RightArm"]
const LEFT_LOWER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_L_LowerArm", "LeftLowerArm", "DEF-forearm.L", "mixamorig:LeftForeArm"]
const RIGHT_LOWER_ARM_CANDIDATES: PackedStringArray = ["J_Bip_R_LowerArm", "RightLowerArm", "DEF-forearm.R", "mixamorig:RightForeArm"]
const LEFT_UPPER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_L_UpperLeg", "LeftUpperLeg", "DEF-thigh.L", "mixamorig:LeftUpLeg"]
const RIGHT_UPPER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_R_UpperLeg", "RightUpperLeg", "DEF-thigh.R", "mixamorig:RightUpLeg"]
const LEFT_LOWER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_L_LowerLeg", "LeftLowerLeg", "DEF-shin.L", "mixamorig:LeftLeg"]
const RIGHT_LOWER_LEG_CANDIDATES: PackedStringArray = ["J_Bip_R_LowerLeg", "RightLowerLeg", "DEF-shin.R", "mixamorig:RightLeg"]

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
var _tripo_body_id: String = ""
var _tripo_sig: String = ""
## Set on the rigs that show the local player's own character (lobby preview, PlayerFighter).
var use_player_look: bool = false
## The look picked in the lobby: {"male": bool, "head": int, "wig": int (-1 = bald), "hair": Color, "skin": Color}.
## Missing keys fall back to the body's default look. Bump player_look_rev after changing it.
static var player_look: Dictionary = {}
static var player_look_rev: int = 0
static var _tripo_tex_avg_cache: Dictionary = {}
var _tripo_body_aabb: AABB = AABB()
var _tripo_neck_top_center: Vector3 = Vector3.ZERO
var _loaded_from_glb: bool = false
var _last_lookdev_body_id: String = ""
var _last_lookdev_palette: Dictionary = {}
var _cached_preset_root_scale: Vector3 = Vector3.ONE
var _cached_preset_bone_scales: Dictionary = {}
var _active_toon_mats: Array[ShaderMaterial] = []

static var _jbip_to_def_cache: Dictionary = {}
static var _shared_fighter_libs_by_gender: Dictionary = {}
static var _shared_glb_packed_cache: Dictionary = {}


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
	var loaded_root := _instantiate_from_glb_or_scene(glb_path)
	if loaded_root == null:
		push_error("ModularAvatarAssembler: Failed to load mannequin GLB at '%s'" % glb_path)
		return false
	var ok := setup_mannequin_from_node(loaded_root)
	if ok:
		_loaded_from_glb = true
		var low_p := glb_path.to_lower()
		if low_p.contains("female"):
			_loaded_gender = "female"
		elif low_p.contains("male"):
			_loaded_gender = "male"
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

	var incoming := _resolve_source_node(head_source)
	if incoming == null:
		return false

	# Clear swap_head owner warning as well
	for old_node in _active_head_nodes:
		if is_instance_valid(old_node):
			old_node.free()
	_active_head_nodes.clear()

	var target_seam_y := _calibrated_neck_seam_y if neck_seam_y < 0.0 else neck_seam_y
	var mode_lower := skin_mode.strip_edges().to_lower()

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
		if incoming.get_parent() == null and not _active_head_nodes.has(incoming):
			incoming.free()
	else:
		# Rigid helmet / robot head / animal mask mounted onto Head BoneAttachment3D
		if incoming.get_parent() != null:
			incoming.get_parent().remove_child(incoming)
		_rigid_head_mount.add_child(incoming)
		if neck_seam_y >= 0.0 and _head_bone_idx >= 0:
			var head_y := _skeleton.get_bone_global_rest(_head_bone_idx).origin.y
			incoming.position.y += (target_seam_y - head_y)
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
		return true

	var incoming := _resolve_source_node(wig_source)
	if incoming == null:
		return false

	# Strip any Skins from magnetic socket wigs so they ride cleanly on Head_Wig_Socket
	for mi in _collect_mesh_instances(incoming):
		mi.skin = null
		mi.skeleton = NodePath("")

	if incoming.get_parent() != null:
		incoming.get_parent().remove_child(incoming)
	_wig_mount_pivot.add_child(incoming)
	incoming.position = local_offset
	incoming.rotation = Vector3.ZERO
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
	_rotate_bone_model_space(["J_Bip_L_Thumb1", "DEF-thumb.01.L"], Vector3(0.0, 1.0, 0.0), 16.0 * fwd_z)
	_rotate_bone_model_space(["J_Bip_R_Thumb1", "DEF-thumb.01.R"], Vector3(0.0, -1.0, 0.0), 16.0 * fwd_z)
	_rotate_bone_model_space(["J_Bip_L_Index1", "DEF-f_index.01.L"], Vector3(0.0, 1.0, 0.0), 8.0 * fwd_z)
	_rotate_bone_model_space(["J_Bip_L_Ring1", "DEF-f_ring.01.L"], Vector3(0.0, -1.0, 0.0), 7.0 * fwd_z)
	_rotate_bone_model_space(["J_Bip_L_Little1", "DEF-f_pinky.01.L"], Vector3(0.0, -1.0, 0.0), 14.0 * fwd_z)
	_rotate_bone_model_space(["J_Bip_R_Index1", "DEF-f_index.01.R"], Vector3(0.0, -1.0, 0.0), 8.0 * fwd_z)
	_rotate_bone_model_space(["J_Bip_R_Ring1", "DEF-f_ring.01.R"], Vector3(0.0, 1.0, 0.0), 7.0 * fwd_z)
	_rotate_bone_model_space(["J_Bip_R_Little1", "DEF-f_pinky.01.R"], Vector3(0.0, 1.0, 0.0), 14.0 * fwd_z)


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
	_tripo_body_id = ""
	_tripo_sig = ""
	_loaded_from_glb = false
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


func _ensure_head_and_wig_sockets() -> void:
	if _skeleton == null:
		return
	if is_instance_valid(_head_wig_socket) and _head_wig_socket.get_parent() == _skeleton:
		_refresh_wig_socket_alignment()
		return

	_head_wig_socket = BoneAttachment3D.new()
	_head_wig_socket.name = HEAD_WIG_SOCKET_NAME
	if _head_bone_idx >= 0:
		_head_wig_socket.bone_name = _skeleton.get_bone_name(_head_bone_idx)
		_head_wig_socket.bone_idx = _head_bone_idx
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
	var inv_head_basis := Basis.IDENTITY
	if _head_bone_idx >= 0:
		inv_head_basis = _skeleton.get_bone_global_rest(_head_bone_idx).basis.orthonormalized().inverse()
	_rigid_head_mount.transform = Transform3D(inv_head_basis, Vector3.ZERO)
	var crown_offset := HEAD_WIG_SOCKET_LOCAL_OFFSET
	_wig_mount_pivot.transform = Transform3D(inv_head_basis, inv_head_basis * crown_offset)


func _rebind_mesh_to_mannequin_skeleton(mesh_inst: MeshInstance3D, src_skel: Skeleton3D) -> MeshInstance3D:
	var old_skin := mesh_inst.skin
	if old_skin != null and _skeleton != null:
		var jbip_to_def := _get_jbip_to_def_map()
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
				elif DEF_TO_JBIP_MAP.has(b_name) and _skeleton.find_bone(String(DEF_TO_JBIP_MAP[b_name])) >= 0:
					b_name = String(DEF_TO_JBIP_MAP[b_name])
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


static func _instantiate_cached_glb_or_scene(path: String) -> Node3D:
	if path.is_empty():
		return null
	if _shared_glb_packed_cache.has(path):
		var cached_ps := _shared_glb_packed_cache[path] as PackedScene
		if cached_ps != null:
			return cached_ps.instantiate() as Node3D

	if path.begins_with("res://") and ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is PackedScene:
			_shared_glb_packed_cache[path] = res
			return (res as PackedScene).instantiate() as Node3D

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
	if scene_root != null:
		var ps := PackedScene.new()
		if ps.pack(scene_root) == OK:
			_shared_glb_packed_cache[path] = ps
	return scene_root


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

func assemble_female_v3(with_athletic_outfit: bool = false) -> Dictionary:
	if not load_mannequin_from_glb(MODULAR_FEMALE_MANNEQUIN_GLB):
		return {"ok": false, "error": "FAILED_FEMALE_MANNEQUIN_LOAD"}
	if not swap_head(MODULAR_FEMALE_HEAD_01_GLB, "skinned"):
		return {"ok": false, "error": "FAILED_FEMALE_HEAD_SWAP"}
	if not swap_wig(MODULAR_WIG_02_BOB_GLB):
		return {"ok": false, "error": "FAILED_FEMALE_WIG_SWAP"}

	if with_athletic_outfit:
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
	if _tripo_body_id != "":
		# ponytail: Tripo meshes keep their own PBR materials, so no toon palette, outline or hit flash yet.
		_active_toon_mats.clear()
		return _active_toon_mats
	_last_lookdev_body_id = body_id
	_last_lookdev_palette = pal.duplicate()
	_active_toon_mats.clear()
	var cloth_ao_tex: Texture2D = null
	if ResourceLoader.exists(CLOTH_PAINTERLY_AO_PATH):
		cloth_ao_tex = ResourceLoader.load(CLOTH_PAINTERLY_AO_PATH) as Texture2D

	var skin_mult := Color(0.99, 0.95, 0.92) if is_male else Color(0.92, 0.86, 0.83)
	var hair_mult := Color(0.96, 0.97, 1.0)
	var hair_ring_col := Color(0.76, 0.92, 1.0)
	var cloth_top_mult := Color(0.96, 0.98, 1.0)
	var cloth_shoe_mult := Color(0.96, 0.97, 1.0)
	var rim_col_override := Color(-1.0, 0.0, 0.0)

	match body_id:
		"body_agile":
			skin_mult = Color(0.98, 0.94, 0.91) if is_male else Color(0.92, 0.86, 0.83)
			hair_mult = Color(0.94, 0.97, 1.0)
			hair_ring_col = Color(0.46, 0.94, 1.0)
			cloth_top_mult = Color(0.94, 0.96, 1.0)
			cloth_shoe_mult = Color(0.92, 0.97, 1.0)
			rim_col_override = Color(0.32, 0.94, 1.0)
		"body_balanced":
			skin_mult = Color(0.99, 0.95, 0.92)
			hair_mult = Color(0.96, 0.95, 0.95) if is_male else Color(0.34, 0.25, 0.29)
			hair_ring_col = Color(0.96, 0.56, 0.44)
			cloth_top_mult = Color(0.98, 0.96, 0.96) if is_male else Color(1.0, 0.54, 0.52)
			cloth_shoe_mult = Color(0.96, 0.94, 0.94)
			rim_col_override = Color(1.0, 0.62, 0.30)
		"body_heavy":
			skin_mult = Color(0.98, 0.92, 0.87)
			hair_mult = Color(0.96, 0.90, 0.82) if is_male else Color(0.58, 0.36, 0.22)
			hair_ring_col = Color(1.0, 0.78, 0.36)
			cloth_top_mult = Color(0.98, 0.88, 0.72) if is_male else Color(1.0, 0.74, 0.40)
			cloth_shoe_mult = Color(0.88, 0.80, 0.72)
			rim_col_override = Color(1.0, 0.74, 0.22)

	var sh_tint: Color = pal.get("shadow_tint", Color(0.54, 0.50, 0.74)) as Color
	var kw_tint: Color = pal.get("key_warm_tint", Color(0.98, 0.94, 0.88)) as Color
	var sb_tint: Color = pal.get("sky_bounce_tint", Color(0.76, 0.86, 1.0)) as Color

	for mi in _collect_all_avatar_meshes():
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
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
				if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or is_cutout:
					mi.set_surface_override_material(s_idx, bm)
					continue
				var toon := ShaderMaterial.new()
				toon.shader = TOON_SHADER
				toon.set_shader_parameter("use_region_palette", 0.0)
				toon.set_shader_parameter("shadow_tint", sh_tint)
				toon.set_shader_parameter("key_warm_tint", kw_tint)
				toon.set_shader_parameter("sky_bounce_tint", sb_tint)

				var is_skin: bool = key_l.contains("skin") or key_l.contains("face")
				var is_hair: bool = (
					key_l.contains("hair")
					or key_l.contains("wig")
					or key_l.contains("bob")
					or key_l.contains("martial")
					or key_l.contains("crest")
					or key_l.contains("ponytail")
				)
				var is_shoe: bool = key_l.contains("sneaker") or key_l.contains("shoe") or key_l.contains("boot")

				var base_alb: Color = HERO_COLOR_SCRIPT.sanitize_painterly_color(bm.albedo_color)
				var final_alb: Color = base_alb
				if body_id != "":
					if is_skin:
						final_alb = Color(base_alb.r * skin_mult.r, base_alb.g * skin_mult.g, base_alb.b * skin_mult.b, 1.0) if bm.albedo_texture != null else (pal.get("skin", base_alb) as Color)
					elif is_hair:
						final_alb = Color(base_alb.r * hair_mult.r, base_alb.g * hair_mult.g, base_alb.b * hair_mult.b, 1.0)
					elif is_shoe:
						final_alb = Color(base_alb.r * cloth_shoe_mult.r, base_alb.g * cloth_shoe_mult.g, base_alb.b * cloth_shoe_mult.b, 1.0)
					else:
						final_alb = Color(base_alb.r * cloth_top_mult.r, base_alb.g * cloth_top_mult.g, base_alb.b * cloth_top_mult.b, 1.0)

				toon.set_shader_parameter("albedo_color", final_alb)
				var eff_rim: Color = rim_col_override if rim_col_override.r >= 0.0 else final_alb.lightened(0.28)
				if is_skin:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_SKIN)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("rim_strength", 0.08)
					toon.set_shader_parameter("rim_color", final_alb.lightened(0.22))
					toon.set_shader_parameter("sss_strength", 0.22)
				elif is_hair:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_HAIR)
					toon.set_shader_parameter("specular_strength", 0.0)
					toon.set_shader_parameter("hair_angel_ring_strength", 0.50)
					toon.set_shader_parameter("hair_highlight_tint", hair_ring_col)
					toon.set_shader_parameter("rim_color", hair_ring_col)
					toon.set_shader_parameter("rim_strength", 0.14)
				else:
					toon.set_shader_parameter("material_surface_type", HERO_COLOR_SCRIPT.SURFACE_CLOTH)
					toon.set_shader_parameter("specular_strength", 0.04)
					toon.set_shader_parameter("rim_color", eff_rim)
					toon.set_shader_parameter("rim_strength", 0.13)
					if cloth_ao_tex != null:
						toon.set_shader_parameter("cloth_ao_tex", cloth_ao_tex)
						toon.set_shader_parameter("use_cloth_ao", 1.0)
				if bm.albedo_texture != null:
					toon.set_shader_parameter("albedo_tex", bm.albedo_texture)
					toon.set_shader_parameter("use_albedo_tex", 1.0)
				# F1 Guard: Omit backface-extruded outline on face & thin hair cards so zero jagged dark shards appear
				if not key_l.contains("face") and not is_hair:
					var stype := HERO_COLOR_SCRIPT.SURFACE_SKIN if is_skin else HERO_COLOR_SCRIPT.SURFACE_CLOTH
					var ink := HERO_COLOR_SCRIPT.pick_outline_ink_for_color(final_alb, stype, pal)
					var out_mat := ShaderMaterial.new()
					out_mat.shader = OUTLINE_SHADER
					out_mat.set_shader_parameter("outline_color", ink)
					out_mat.set_shader_parameter("outline_width", 0.011)
					out_mat.set_shader_parameter("use_region_palette", 0.0)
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
		if bn.contains("_l_") or bn.ends_with(".l") or bn.begins_with("left"):
			left_c += 1
		elif bn.contains("_r_") or bn.ends_with(".r") or bn.begins_with("right"):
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

	var l_hand := _skeleton.find_bone("J_Bip_L_Hand") if _skeleton.find_bone("J_Bip_L_Hand") >= 0 else _skeleton.find_bone("DEF-hand.L")
	var r_hand := _skeleton.find_bone("J_Bip_R_Hand") if _skeleton.find_bone("J_Bip_R_Hand") >= 0 else _skeleton.find_bone("DEF-hand.R")
	var l_foot := _skeleton.find_bone("J_Bip_L_Foot") if _skeleton.find_bone("J_Bip_L_Foot") >= 0 else _skeleton.find_bone("DEF-foot.L")
	var r_foot := _skeleton.find_bone("J_Bip_R_Foot") if _skeleton.find_bone("J_Bip_R_Foot") >= 0 else _skeleton.find_bone("DEF-foot.R")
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
	var renamed := 0
	for def_b in DEF_TO_JBIP_MAP.keys():
		var jbip_b: String = DEF_TO_JBIP_MAP[def_b]
		var bi := _skeleton.find_bone(jbip_b)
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
			var b_pose := old_s.get_bind_pose(b_i)
			if not b_name.is_empty():
				new_s.add_named_bind(b_name, b_pose)
			else:
				new_s.add_bind(old_s.get_bind_bone(b_i), b_pose)
		mi.skin = new_s

	_is_def_remapped = true
	_head_bone_idx = _find_bone_by_candidates(_skeleton, HEAD_BONE_CANDIDATES)
	_neck_bone_idx = _find_bone_by_candidates(_skeleton, NECK_BONE_CANDIDATES)
	if is_instance_valid(_head_wig_socket) and _head_bone_idx >= 0:
		_head_wig_socket.bone_name = _skeleton.get_bone_name(_head_bone_idx)
		_head_wig_socket.bone_idx = _head_bone_idx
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


func assemble_male_v3(with_mma_shorts: bool = false) -> Dictionary:
	if not load_mannequin_from_glb(MODULAR_MALE_MANNEQUIN_GLB):
		return {"ok": false, "error": "FAILED_MALE_MANNEQUIN_LOAD"}
	if not swap_head(MODULAR_MALE_HEAD_01_GLB, "skinned"):
		return {"ok": false, "error": "FAILED_MALE_HEAD_SWAP"}
	if not swap_wig(MODULAR_MALE_WIG_01_GLB):
		return {"ok": false, "error": "FAILED_MALE_WIG_SWAP"}

	if with_mma_shorts:
		var mma_mask: int = BodyRegionMask.THIGHS | BodyRegionMask.FEET
		var eq := equip_garment(GarmentSlot.BOTTOM, MODULAR_MALE_OUTFIT_01_GLB, mma_mask)
		if not bool(eq.get("ok", false)):
			return eq

	return validate_assembly()


func get_available_wigs(gender: String) -> Array[Dictionary]:
	var norm_gender := "male" if gender.strip_edges().to_lower() == "male" else "female"
	var out: Array[Dictionary] = []
	if norm_gender == "male":
		out.append({
			"id": "wig_male_01_martial",
			"name": "무투가 레이어드 쇼트",
			"path": MODULAR_MALE_WIG_01_GLB,
			"gender": "male",
			"variant": 1,
			"offset": Vector3.ZERO,
			"exists": _asset_exists(MODULAR_MALE_WIG_01_GLB),
		})
		if VARIANT02_PARTS_ENABLED:
			out.append({
				"id": "wig_male_02_layered_crest",
				"name": "와일드 에어로 크레스트",
				"path": MODULAR_MALE_WIG_02_GLB,
				"gender": "male",
				"variant": 2,
				"offset": Vector3.ZERO,
				"exists": _asset_exists(MODULAR_MALE_WIG_02_GLB),
			})
	else:
		out.append({
			"id": "wig_02_twist_bob",
			"name": "샴페인 트위스트 보브",
			"path": MODULAR_WIG_02_BOB_GLB,
			"gender": "female",
			"variant": 1,
			"offset": Vector3.ZERO,
			"exists": _asset_exists(MODULAR_WIG_02_BOB_GLB),
		})
		if VARIANT02_PARTS_ENABLED:
			out.append({
				"id": "wig_female_03_high_ponytail",
				"name": "네오 하이 포니테일",
				"path": MODULAR_FEMALE_WIG_03_GLB,
				"gender": "female",
				"variant": 2,
				"offset": Vector3.ZERO,
				"exists": _asset_exists(MODULAR_FEMALE_WIG_03_GLB),
			})
	return out


func get_available_outfits(gender: String) -> Array[Dictionary]:
	var norm_gender := "male" if gender.strip_edges().to_lower() == "male" else "female"
	var out: Array[Dictionary] = []
	if norm_gender == "male":
		out.append({
			"id": "outfit_male_01_mma_shorts",
			"name": "MMA 파이트 쇼츠 세트",
			"path": MODULAR_MALE_OUTFIT_01_GLB,
			"gender": "male",
			"variant": 1,
			"slot": GarmentSlot.BOTTOM,
			"mask": BodyRegionMask.THIGHS | BodyRegionMask.FEET,
			"exists": _asset_exists(MODULAR_MALE_OUTFIT_01_GLB),
		})
		if VARIANT02_PARTS_ENABLED:
			out.append({
				"id": "outfit_male_02_brawler_vest",
				"name": "브롤러 마샬 베스트 세트",
				"path": MODULAR_MALE_OUTFIT_02_GLB,
				"gender": "male",
				"variant": 2,
				"slot": GarmentSlot.TOP,
				"mask": (
					BodyRegionMask.TORSO_INNER
					| BodyRegionMask.THIGHS
					| BodyRegionMask.FEET
				),
				"exists": _asset_exists(MODULAR_MALE_OUTFIT_02_GLB),
			})
	else:
		out.append({
			"id": "outfit_female_01_athletic_set",
			"name": "스트라이커 애슬레틱 세트",
			"path": MODULAR_FEMALE_OUTFIT_01_GLB,
			"gender": "female",
			"variant": 1,
			"slot": GarmentSlot.TOP,
			"mask": (
				BodyRegionMask.UPPER_ARMS
				| BodyRegionMask.TORSO_INNER
				| BodyRegionMask.THIGHS
				| BodyRegionMask.FEET
			),
			"exists": _asset_exists(MODULAR_FEMALE_OUTFIT_01_GLB),
		})
		if VARIANT02_PARTS_ENABLED:
			out.append({
				"id": "outfit_female_02_track_jacket",
				"name": "네오 트랙 재킷 세트",
				"path": MODULAR_FEMALE_OUTFIT_02_GLB,
				"gender": "female",
				"variant": 2,
				"slot": GarmentSlot.COAT,
				"mask": (
					BodyRegionMask.UPPER_ARMS
					| BodyRegionMask.FOREARMS
					| BodyRegionMask.TORSO_INNER
					| BodyRegionMask.THIGHS
					| BodyRegionMask.CALVES
					| BodyRegionMask.FEET
				),
				"exists": _asset_exists(MODULAR_FEMALE_OUTFIT_02_GLB),
			})
	return out


func equip_preset_variant(gender: String, wig_idx: int, outfit_idx: int) -> Dictionary:
	var norm_gender := "male" if gender.strip_edges().to_lower() == "male" else "female"
	var wigs := get_available_wigs(norm_gender)
	var outfits := get_available_outfits(norm_gender)
	if wig_idx < 0 or wig_idx >= wigs.size() or outfit_idx < 0 or outfit_idx >= outfits.size():
		return {
			"ok": false,
			"error": "INVALID_VARIANT_INDEX",
			"gender": norm_gender,
			"wig_idx": wig_idx,
			"outfit_idx": outfit_idx,
		}

	var had_lookdev := not _active_toon_mats.is_empty()
	var saved_preset := _active_body_preset
	var saved_def_remap := _is_def_remapped

	if _skeleton == null or _mannequin_root == null or _loaded_gender != norm_gender:
		var m_path := MODULAR_MALE_MANNEQUIN_GLB if norm_gender == "male" else MODULAR_FEMALE_MANNEQUIN_GLB
		var h_path := MODULAR_MALE_HEAD_01_GLB if norm_gender == "male" else MODULAR_FEMALE_HEAD_01_GLB
		if not load_mannequin_from_glb(m_path):
			return {"ok": false, "error": "FAILED_MANNEQUIN_LOAD", "gender": norm_gender}
		_loaded_gender = norm_gender
		if not swap_head(h_path, "skinned"):
			return {"ok": false, "error": "FAILED_HEAD_SWAP", "gender": norm_gender}
		if saved_def_remap:
			remap_skeleton_to_def_names()
			_mount_fighter_rig_animation_libraries(_loaded_gender)

	var wig_cfg: Dictionary = wigs[wig_idx]
	var outfit_cfg: Dictionary = outfits[outfit_idx]

	if not swap_wig(String(wig_cfg.get("path", "")), wig_cfg.get("offset", Vector3.ZERO) as Vector3):
		return {"ok": false, "error": "FAILED_WIG_SWAP", "wig_id": wig_cfg.get("id", "")}

	for s_val in GarmentSlot.values():
		unequip_garment(s_val as GarmentSlot)

	var eq_res := equip_garment(
		int(outfit_cfg.get("slot", GarmentSlot.TOP)) as GarmentSlot,
		String(outfit_cfg.get("path", "")),
		int(outfit_cfg.get("mask", 0))
	)
	if not bool(eq_res.get("ok", false)):
		return eq_res

	if saved_preset != BodyPreset.BALANCED:
		apply_body_preset(saved_preset)
	if had_lookdev:
		apply_body_palette_lookdev(_last_lookdev_body_id, _last_lookdev_palette, norm_gender == "male")

	var val := validate_assembly()
	val["gender"] = norm_gender
	val["wig_idx"] = wig_idx
	val["outfit_idx"] = outfit_idx
	val["wig_id"] = String(wig_cfg.get("id", ""))
	val["wig_path"] = String(wig_cfg.get("path", ""))
	val["outfit_id"] = String(outfit_cfg.get("id", ""))
	val["outfit_path"] = String(outfit_cfg.get("path", ""))
	return val


func can_reuse_for_body(body_id: String) -> bool:
	var reuse_set := _tripo_set_for(body_id)
	if reuse_set.size() > 0:
		return _skeleton != null and _mannequin_root != null and _tripo_sig == String(reuse_set["sig"])
	var want_male := (body_id in ["body_balanced", "body_heavy"]) and has_male_v3_assets()
	var target_gender := "male" if want_male else "female"
	return _skeleton != null and _mannequin_root != null and _is_def_remapped and _loaded_gender == target_gender


func _tripo_set_for(body_id: String) -> Dictionary:
	if not TRIPO_BODIES_ENABLED or not TRIPO_DEFAULT_LOOKS.has(body_id):
		return {}
	var look: Dictionary = (TRIPO_DEFAULT_LOOKS[body_id] as Dictionary).duplicate()
	if use_player_look:
		look.merge(player_look, true)
	var gender := "male" if bool(look["male"]) else "female"
	var shape: String = TRIPO_SHAPES[body_id]
	var heads: Array = TRIPO_HEADS[gender]
	var wig_i := int(look["wig"])
	var wig_name := TRIPO_WIGS[wig_i] if wig_i >= 0 and wig_i < TRIPO_WIGS.size() else ""
	var set_d := {
		"body": "01_bodies/body_%s_%s.glb" % [gender, shape],
		"head": "02_heads/%s.glb" % String(heads[clampi(int(look["head"]), 0, heads.size() - 1)]),
		"wig": ("03_wigs/%s.glb" % wig_name) if wig_name != "" else "",
		"wig_name": wig_name,
		"neck_y": float(TRIPO_NECK_Y[gender][shape]),
		"head_sink": float(TRIPO_HEAD_SINK[shape]),
		"male": gender == "male",
		"hair": look.get("hair"),
		"skin": look.get("skin"),
	}
	set_d["sig"] = "%s|%s|%s|%s|%s" % [set_d["body"], set_d["head"], set_d["wig"], str(set_d["hair"]), str(set_d["skin"])]
	return set_d if _asset_exists(TRIPO_DIR + String(set_d["body"])) else {}


static func _mixamo_to_def_name(bone: String) -> String:
	if not bone.begins_with("mixamorig"):
		return ""
	var n := bone.trim_prefix("mixamorig_").trim_prefix("mixamorig:")
	var core := {"Hips": "DEF-hips", "Spine": "DEF-spine.001", "Spine1": "DEF-spine.002", "Spine2": "DEF-spine.003", "Neck": "DEF-neck", "Head": "DEF-head"}
	if core.has(n):
		return core[n]
	var side := ".L" if n.begins_with("Left") else (".R" if n.begins_with("Right") else "")
	if side == "":
		return ""
	n = n.trim_prefix("Left").trim_prefix("Right")
	var limb := {"Shoulder": "shoulder", "Arm": "upper_arm", "ForeArm": "forearm", "Hand": "hand", "UpLeg": "thigh", "Leg": "shin", "Foot": "foot", "ToeBase": "toe"}
	if limb.has(n):
		return "DEF-%s%s" % [limb[n], side]
	var finger := {"HandThumb": "thumb", "HandIndex": "f_index", "HandMiddle": "f_middle", "HandRing": "f_ring", "HandPinky": "f_pinky"}
	for k: String in finger:
		if n.begins_with(k):
			var seg := n.trim_prefix(k).to_int()
			if seg >= 1 and seg <= 3:
				return "DEF-%s.0%d%s" % [finger[k], seg, side]
	return ""


func _assemble_tripo(body_id: String, set_d: Dictionary) -> Dictionary:
	var gender := "male" if bool(set_d["male"]) else "female"
	if _skeleton != null and _mannequin_root != null and _tripo_sig == String(set_d["sig"]):
		return {"ok": true, "reused": true, "gender": gender, "is_male": gender == "male", "preset": BodyPreset.BALANCED, "toon_mats": _active_toon_mats}
	if not load_mannequin_from_glb(TRIPO_DIR + String(set_d["body"])):
		return {"ok": false, "error": "FAILED_TRIPO_LOAD"}
	_loaded_gender = gender
	_tripo_body_id = body_id
	_tripo_sig = String(set_d["sig"])
	_tripo_normalize_skeleton(float(set_d["neck_y"]))
	if set_d["skin"] is Color:
		_tripo_tint(_mannequin_root, set_d["skin"])
	_tripo_mount_head_and_wig(set_d)
	# retargeted clips depend only on the body file (skeleton + scale), not on head or wig
	_mount_fighter_rig_animation_libraries("tripo_" + String(set_d["body"]))
	return {"ok": true, "reused": false, "gender": gender, "is_male": gender == "male", "preset": BodyPreset.BALANCED, "toon_mats": _active_toon_mats}


# Tripo bodies arrive with mixamorig_* bone names, a skeleton that faces +X under a -90 degree parent node,
# and about 0.9 m tall. Everything downstream (retarget, hit zones, leg IK, sockets) expects DEF-* names in
# a +Z facing skeleton at game height, so bake all three into the rest pose and the skin binds here.
func _tripo_normalize_skeleton(target_neck_y: float) -> void:
	var rel := Transform3D.IDENTITY
	var n: Node = _skeleton
	while n != null and n != _mannequin_root:
		if n is Node3D:
			rel = (n as Node3D).transform * rel
			(n as Node3D).transform = Transform3D.IDENTITY
		n = n.get_parent()
	var rot := rel.basis.orthonormalized()

	var bone_count := _skeleton.get_bone_count()
	var old_g: Array[Transform3D] = []
	var old_idx: Dictionary = {}
	for i in bone_count:
		old_g.append(_skeleton.get_bone_global_rest(i))
		old_idx[_skeleton.get_bone_name(i)] = i
	var neck_old := -1
	for i in bone_count:
		if _mixamo_to_def_name(_skeleton.get_bone_name(i)) == "DEF-neck":
			neck_old = i
	var s := 1.0
	if neck_old >= 0:
		s = target_neck_y / maxf((rel * old_g[neck_old].origin).y, 0.1)
	var bake := Transform3D(rot * s, rel.origin * s)

	var new_g: Array[Transform3D] = []
	for i in bone_count:
		new_g.append(Transform3D(rot * old_g[i].basis, bake * old_g[i].origin))
	for i in bone_count:
		var p := _skeleton.get_bone_parent(i)
		_skeleton.set_bone_rest(i, new_g[i] if p < 0 else new_g[p].affine_inverse() * new_g[i])
		var def_name := _mixamo_to_def_name(_skeleton.get_bone_name(i))
		if def_name != "":
			_skeleton.set_bone_name(i, def_name)

	_tripo_body_aabb = AABB()
	for mi in _collect_mesh_instances(_mannequin_root):
		if mi.skin == null or mi.mesh == null:
			continue
		var mesh_aabb := bake * mi.mesh.get_aabb()
		_tripo_body_aabb = mesh_aabb if _tripo_body_aabb.size == Vector3.ZERO else _tripo_body_aabb.merge(mesh_aabb)
		var new_skin := Skin.new()
		for b in mi.skin.get_bind_count():
			var bind_name := String(mi.skin.get_bind_name(b))
			var bi: int = int(old_idx.get(bind_name, -1)) if bind_name != "" else mi.skin.get_bind_bone(b)
			if bi < 0 or bi >= bone_count:
				new_skin.add_bind(mi.skin.get_bind_bone(b), mi.skin.get_bind_pose(b))
				continue
			new_skin.add_named_bind(_skeleton.get_bone_name(bi), new_g[bi].affine_inverse() * bake * old_g[bi] * mi.skin.get_bind_pose(b))
		mi.skin = new_skin

	_tripo_neck_top_center = bake * _tripo_slice_aabb(_mannequin_root, Basis.IDENTITY, 0.97, 1.0).get_center()

	# Four of the six bodies stop at the neck bone; the retarget, hit zones and the head socket want a head bone.
	var neck_i := _skeleton.find_bone("DEF-neck")
	if _skeleton.find_bone("DEF-head") < 0 and neck_i >= 0:
		_skeleton.add_bone("DEF-head")
		var head_i := _skeleton.find_bone("DEF-head")
		_skeleton.set_bone_parent(head_i, neck_i)
		_skeleton.set_bone_rest(head_i, new_g[neck_i].affine_inverse() * Transform3D(Basis.IDENTITY, new_g[neck_i].origin + Vector3(0.0, 0.08, 0.0)))

	_skeleton.reset_bone_poses()
	_cache_skeleton_rest_poses()
	_is_def_remapped = true
	_head_bone_idx = _skeleton.find_bone("DEF-head")
	_neck_bone_idx = neck_i
	if is_instance_valid(_head_wig_socket) and _head_bone_idx >= 0:
		_head_wig_socket.bone_name = "DEF-head"
		_head_wig_socket.bone_idx = _head_bone_idx
	_refresh_wig_socket_alignment()


# Heads and wigs are unskinned, unit-sized meshes with no shared origin, so place them from their shapes:
# the head's neck cut sits (sunk) on the body's neck, the wig's cap is centred on the skull.
# Both ride the head bone through RigidHeadMount.
func _tripo_mount_head_and_wig(set_d: Dictionary) -> void:
	if not is_instance_valid(_rigid_head_mount) or _head_bone_idx < 0:
		return
	var head_bone_pos := _skeleton.get_bone_global_rest(_head_bone_idx).origin
	var body_top := _tripo_body_aabb.end.y
	var neck_pos := _tripo_neck_top_center  # centre of the body's neck stump, which leans forward of the neck bone
	var yaw := Basis(Vector3.UP, deg_to_rad(TRIPO_PART_YAW_DEG))

	var head := _instantiate_from_glb_or_scene(TRIPO_DIR + String(set_d["head"]))
	if head == null:
		return
	var head_aabb := _tripo_slice_aabb(head, yaw, 0.0, 1.0)
	var neck_cut := _tripo_slice_aabb(head, yaw, 0.0, 0.12)
	var skull := _tripo_slice_aabb(head, yaw, 0.5, 1.0)
	var head_s := TRIPO_HEAD_HEIGHT_RATIO * body_top / maxf(head_aabb.size.y, 0.01)
	var head_base := Vector3(neck_pos.x, body_top - float(set_d["head_sink"]) * head_aabb.size.y * head_s, neck_pos.z)
	var cut_center := neck_cut.get_center()
	var head_origin := head_base - Vector3(cut_center.x, head_aabb.position.y, cut_center.z) * head_s
	_rigid_head_mount.add_child(head)
	head.transform = Transform3D(yaw * head_s, head_origin - head_bone_pos)
	_active_head_nodes.append(head)
	_active_head_mode = "rigid"
	if set_d["skin"] is Color:
		_tripo_tint(head, set_d["skin"])

	if String(set_d["wig"]) == "":
		return  # bald
	var wig := _instantiate_from_glb_or_scene(TRIPO_DIR + String(set_d["wig"]))
	if wig == null:
		return
	if set_d["hair"] is Color:
		_tripo_tint(wig, set_d["hair"])
	var wig_fit: Dictionary = TRIPO_WIG_FIT.get(String(set_d["wig_name"]), TRIPO_WIG_FIT_DEFAULT)
	var wig_aabb := _tripo_slice_aabb(wig, yaw, 0.0, 1.0)
	var wig_cap := _tripo_slice_aabb(wig, yaw, 0.5, 1.0)
	# the cap has to enclose the skull in both width and depth; spikes and bangs make either one alone unreliable
	var wig_s := float(wig_fit["fit"]) * maxf(skull.size.x / maxf(wig_cap.size.x, 0.01), skull.size.z / maxf(wig_cap.size.z, 0.01)) * head_s
	if wig_fit.has("cap_w"):
		wig_s = float(wig_fit["fit"]) * skull.size.x / float(wig_fit["cap_w"]) * head_s
	var skull_center := head_origin + skull.get_center() * head_s
	var wig_top := Vector3(skull_center.x, head_origin.y + skull.end.y * head_s + float(wig_fit["lift"]) * head_aabb.size.y * head_s, skull_center.z)
	var cap_anchor := Vector3(wig_cap.get_center().x, wig_aabb.end.y, wig_cap.get_center().z)
	if wig_fit.has("cap_z"):
		cap_anchor = Vector3(0.0, wig_aabb.position.y + float(wig_fit.get("cap_top", wig_aabb.size.y)), float(wig_fit["cap_z"]))
	var wig_basis := yaw * Basis.from_scale(Vector3(1.0, 1.0, float(wig_fit.get("deep", 1.0))) * wig_s)
	_rigid_head_mount.add_child(wig)
	wig.transform = Transform3D(wig_basis, wig_top - head_bone_pos - wig_basis * cap_anchor)
	_active_wig_node = wig

	# The wigs are open shells of hair clumps, so bare scalp shows through the gaps from above and behind.
	# A hair-coloured cap hugging the top and back of the skull fills them.
	var cap := MeshInstance3D.new()
	cap.name = "TripoScalpCap"
	var dome := SphereMesh.new()
	dome.is_hemisphere = true
	dome.radius = 0.5
	dome.height = 0.5
	dome.radial_segments = 24
	dome.rings = 8
	cap.mesh = dome
	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = (set_d["hair"] as Color) if set_d["hair"] is Color else _tripo_average_albedo(wig)
	cap_mat.roughness = 0.9
	cap.material_override = cap_mat
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cap_base_y := lerpf(skull.position.y, skull.end.y, TRIPO_SCALP_CAP_BASE)
	var cap_size := Vector3(skull.size.x * 1.06, (skull.end.y - cap_base_y) * 2.0 * 1.04, skull.size.z * 1.04) * head_s
	var cap_tilt := Basis(Vector3.RIGHT, deg_to_rad(-TRIPO_SCALP_CAP_TILT_DEG))  # front edge up at the hairline, back edge down the nape
	var scalp_center := head_origin + Vector3(skull.get_center().x, cap_base_y, skull.get_center().z - skull.size.z * TRIPO_SCALP_CAP_BACK) * head_s
	_rigid_head_mount.add_child(cap)
	cap.transform = Transform3D(cap_tilt * Basis.from_scale(cap_size), scalp_center - head_bone_pos)


func _tripo_average_albedo(part: Node3D) -> Color:
	for mi in _collect_mesh_instances(part):
		if mi.mesh == null or mi.mesh.get_surface_count() == 0:
			continue
		var mat := mi.get_active_material(0) as BaseMaterial3D
		if mat != null:
			return _tripo_texture_average(mat.albedo_texture) * mat.albedo_color
	return Color(0.2, 0.15, 0.13)


static func _tripo_texture_average(tex: Texture2D) -> Color:
	if tex == null:
		return Color.WHITE
	var key := tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id())
	if not _tripo_tex_avg_cache.has(key):
		var avg := Color.WHITE
		var img := tex.get_image()
		if img != null:
			if img.is_compressed():
				img.decompress()
			img.resize(1, 1, Image.INTERPOLATE_LANCZOS)
			avg = img.get_pixel(0, 0)
		_tripo_tex_avg_cache[key] = avg
	return _tripo_tex_avg_cache[key]


# Recolour a part so its average colour becomes `target` while the texture keeps its shading detail.
# ponytail: one multiply for the whole texture, so the underwear painted into the body texture shifts with the skin;
# a skin mask texture is the upgrade if that matters.
func _tripo_tint(part: Node3D, target: Color) -> void:
	for mi in _collect_mesh_instances(part):
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(si) as BaseMaterial3D
			if mat == null:
				continue
			var avg := _tripo_texture_average(mat.albedo_texture)
			var tinted := mat.duplicate() as BaseMaterial3D
			tinted.albedo_color = Color(target.r / maxf(avg.r, 0.05), target.g / maxf(avg.g, 0.05), target.b / maxf(avg.b, 0.05))
			mi.set_surface_override_material(si, tinted)


# AABB of the part's vertices whose height lies in [lo, hi] as a fraction of the part's full height.
func _tripo_slice_aabb(part: Node3D, yaw: Basis, lo: float, hi: float) -> AABB:
	var verts := PackedVector3Array()
	for mi in _collect_mesh_instances(part):
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			verts.append_array(mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	if verts.is_empty():
		return AABB()
	var y_min := INF
	var y_max := -INF
	for v in verts:
		y_min = minf(y_min, v.y)
		y_max = maxf(y_max, v.y)
	var y_lo := lerpf(y_min, y_max, lo) - 0.0001
	var y_hi := lerpf(y_min, y_max, hi) + 0.0001
	var out := AABB()
	var first := true
	for v in verts:
		if v.y < y_lo or v.y > y_hi:
			continue
		var p := yaw * v
		if first:
			out = AABB(p, Vector3.ZERO)
			first = false
		else:
			out = out.expand(p)
	return out


func assemble_for_fighter_rig(body_id: String, pal: Dictionary = {}) -> Dictionary:
	var want_male := (body_id in ["body_balanced", "body_heavy"]) and has_male_v3_assets()
	var target_gender := "male" if want_male else "female"
	var target_preset := _preset_for_body_id(body_id)

	var tripo_set := _tripo_set_for(body_id)
	if tripo_set.size() > 0:
		var tripo_res := _assemble_tripo(body_id, tripo_set)
		if bool(tripo_res.get("ok", false)):
			return tripo_res

	# Fast <0.2ms path when switching body presets on an already-assembled gender mannequin
	if _skeleton != null and _mannequin_root != null and _is_def_remapped and _loaded_gender == target_gender:
		apply_body_preset(target_preset)
		var reused_mats := apply_body_palette_lookdev(body_id, pal, target_gender == "male")
		return {
			"ok": true,
			"reused": true,
			"gender": _loaded_gender,
			"is_male": _loaded_gender == "male",
			"preset": target_preset,
			"toon_mats": reused_mats,
		}

	var loaded_ok := false
	if want_male:
		if load_mannequin_from_glb(MODULAR_MALE_MANNEQUIN_GLB):
			loaded_ok = true
			_loaded_gender = "male"
			if _asset_exists(MODULAR_MALE_HEAD_01_GLB):
				swap_head(MODULAR_MALE_HEAD_01_GLB, "skinned")
			if _asset_exists(MODULAR_MALE_WIG_01_GLB):
				swap_wig(MODULAR_MALE_WIG_01_GLB)
			if _asset_exists(MODULAR_MALE_OUTFIT_01_GLB):
				var male_mask: int = BodyRegionMask.THIGHS | BodyRegionMask.FEET
				equip_garment(GarmentSlot.BOTTOM, MODULAR_MALE_OUTFIT_01_GLB, male_mask)

	if not loaded_ok:
		if not load_mannequin_from_glb(MODULAR_FEMALE_MANNEQUIN_GLB):
			return {"ok": false, "error": "FAILED_MODULAR_V3_LOAD"}
		_loaded_gender = "female"
		swap_head(MODULAR_FEMALE_HEAD_01_GLB, "skinned")
		swap_wig(MODULAR_WIG_02_BOB_GLB)
		if _asset_exists(MODULAR_FEMALE_OUTFIT_01_GLB):
			var fem_mask: int = (
				BodyRegionMask.UPPER_ARMS
				| BodyRegionMask.TORSO_INNER
				| BodyRegionMask.THIGHS
				| BodyRegionMask.FEET
			)
			equip_garment(GarmentSlot.TOP, MODULAR_FEMALE_OUTFIT_01_GLB, fem_mask)

	remap_skeleton_to_def_names()
	_mount_fighter_rig_animation_libraries(_loaded_gender)
	apply_body_preset(target_preset)
	var mats := apply_body_palette_lookdev(body_id, pal, _loaded_gender == "male")

	return {
		"ok": true,
		"reused": false,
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
		lib_bundle = {
			"": _retarget_glb_to_library(BASE_FIGHTER_GLB_PATH, _skeleton, skel_rel_path, BASE_LOCOMOTION_CLIPS, BASE_LOOPING_CLIPS),
			"ual2": _retarget_glb_to_library(UAL2_COMBAT_GLB_PATH, _skeleton, skel_rel_path, UAL2_ESSENTIAL_CLIPS, UAL2_LOOPING_CLIPS),
			"mixamo": _retarget_glb_to_library(MIXAMO_CORE_COMBAT_GLB, _skeleton, skel_rel_path, PackedStringArray(), MIXAMO_CORE_LOOP_CLIPS),
			"mixamo_capoeira": _retarget_glb_to_library(MIXAMO_CAPOEIRA_GLB, _skeleton, skel_rel_path, PackedStringArray(), CAPOEIRA_LOOP_CLIPS),
			"mixamo_action_adventure": _retarget_glb_to_library(MIXAMO_ACTION_ADVENTURE_GLB, _skeleton, skel_rel_path, PackedStringArray(), ACTION_ADVENTURE_LOOP_CLIPS),
			"cmu": _retarget_tres_to_library(CMU_MARTIAL_TRES, _skeleton, skel_rel_path, PackedStringArray(), PackedStringArray(), 20.0),
			"ext": _retarget_tres_to_library(EXTERNAL_CC0_COMBAT_TRES, _skeleton, skel_rel_path, PackedStringArray(), EXTERNAL_CC0_LOOP_CLIPS, 20.0),
			"kk": AnimationLibrary.new(),
		}
		_shared_fighter_libs_by_gender[cache_key] = lib_bundle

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
	var src_lib: AnimationLibrary = ResourceLoader.load(tres_path) as AnimationLibrary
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

	var tgt_to_src: Dictionary = {}
	for def_b in DEF_TO_JBIP_MAP.keys():
		var jbip_b: String = DEF_TO_JBIP_MAP[def_b]
		var s_idx := src_skel.find_bone(def_b)
		var t_idx := tgt_skel.find_bone(def_b)
		if t_idx < 0:
			t_idx = tgt_skel.find_bone(jbip_b)
		if s_idx >= 0 and t_idx >= 0:
			tgt_to_src[t_idx] = s_idx

	var topo_src_indices: Array[int] = []
	for s_bi in range(src_skel.get_bone_count()):
		topo_src_indices.append(s_bi)
	topo_src_indices.sort_custom(func(a: int, b: int) -> bool:
		return _get_bone_depth_static(src_skel, a) < _get_bone_depth_static(src_skel, b)
	)

	var topo_tgt_indices: Array[int] = []
	for t_bi in range(tgt_skel.get_bone_count()):
		topo_tgt_indices.append(t_bi)
	topo_tgt_indices.sort_custom(func(a: int, b: int) -> bool:
		return _get_bone_depth_static(tgt_skel, a) < _get_bone_depth_static(tgt_skel, b)
	)

	var src_local_rest_xf: Array[Transform3D] = []
	src_local_rest_xf.resize(src_skel.get_bone_count())
	var src_global_rest_q_inv: Dictionary = {}
	for s_bi in range(src_skel.get_bone_count()):
		src_local_rest_xf[s_bi] = src_skel.get_bone_rest(s_bi)
		src_global_rest_q_inv[s_bi] = src_skel.get_bone_global_rest(s_bi).basis.get_rotation_quaternion().inverse()

	var tgt_global_rest_q: Array[Quaternion] = []
	var tgt_local_rest_q: Array[Quaternion] = []
	tgt_global_rest_q.resize(tgt_skel.get_bone_count())
	tgt_local_rest_q.resize(tgt_skel.get_bone_count())
	for t_bi in range(tgt_skel.get_bone_count()):
		tgt_global_rest_q[t_bi] = tgt_skel.get_bone_global_rest(t_bi).basis.get_rotation_quaternion()
		tgt_local_rest_q[t_bi] = tgt_skel.get_bone_rest(t_bi).basis.get_rotation_quaternion()

	var s_hips := src_skel.find_bone("DEF-hips")
	var t_hips := -1
	for hc in HIPS_BONE_CANDIDATES:
		var hi := tgt_skel.find_bone(hc)
		if hi >= 0:
			t_hips = hi
			break

	var s_hips_rest_y := src_skel.get_bone_global_rest(s_hips).origin.y if s_hips >= 0 else 0.917
	var t_hips_global_rest := tgt_skel.get_bone_global_rest(t_hips) if t_hips >= 0 else Transform3D.IDENTITY
	var t_hips_parent := tgt_skel.get_bone_parent(t_hips) if t_hips >= 0 else -1
	var t_hips_parent_global_inv := tgt_skel.get_bone_global_rest(t_hips_parent).affine_inverse() if t_hips_parent >= 0 else Transform3D.IDENTITY
	var hips_scale_y := t_hips_global_rest.origin.y / maxf(s_hips_rest_y, 0.25)

	var fwd_z := -1.0
	for lc in LEFT_UPPER_ARM_CANDIDATES:
		var li := tgt_skel.find_bone(lc)
		if li >= 0:
			var lx := tgt_skel.get_bone_global_rest(li).origin.x
			fwd_z = 1.0 if lx > 0.01 else -1.0
			break
	var flip_q := Quaternion(Vector3.UP, PI) if fwd_z < 0.0 else Quaternion.IDENTITY
	var flip_q_inv := flip_q.inverse()

	var use_filter := not filter_clips.is_empty()
	var src_posed_xf: Array[Transform3D] = []
	src_posed_xf.resize(src_skel.get_bone_count())
	var tgt_posed_q: Array[Quaternion] = []
	tgt_posed_q.resize(tgt_skel.get_bone_count())

	for aname_v in src_anims.keys():
		var aname := String(aname_v)
		if aname == "RESET" or aname.ends_with("_RM"):
			continue
		if use_filter and not filter_clips.has(aname):
			continue
		var s_anim := src_anims[aname_v] as Animation
		if s_anim == null or s_anim.length <= 0.01:
			continue

		var src_rot_tracks: Dictionary = {}
		var src_pos_tracks: Dictionary = {}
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
				src_rot_tracks[s_bi] = ti
			elif tt == Animation.TYPE_POSITION_3D:
				src_pos_tracks[s_bi] = ti

		var new_anim := Animation.new()
		new_anim.length = s_anim.length
		new_anim.loop_mode = Animation.LOOP_LINEAR if loop_clips.has(aname) else s_anim.loop_mode
		new_anim.step = 1.0 / fps_use

		var track_map_rot: Dictionary = {}
		for t_idx in topo_tgt_indices:
			if not tgt_to_src.has(t_idx):
				continue
			var tr := new_anim.add_track(Animation.TYPE_ROTATION_3D)
			new_anim.track_set_path(tr, NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_idx)]))
			track_map_rot[t_idx] = tr

		var hips_pos_track := -1
		if t_hips >= 0 and s_hips >= 0:
			hips_pos_track = new_anim.add_track(Animation.TYPE_POSITION_3D)
			new_anim.track_set_path(hips_pos_track, NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_hips)]))

		var n_steps := maxi(2, int(round(s_anim.length * fps_use)) + 1)
		var prev_q_by_bone: Dictionary = {}

		for si in range(n_steps):
			var t_sec := minf(float(si) / fps_use, s_anim.length)

			# 1. Pure-math forward kinematics on source skeleton (works 100% off-tree)
			for s_bi in topo_src_indices:
				var sp := src_skel.get_bone_parent(s_bi)
				var r_xf := src_local_rest_xf[s_bi]
				var l_rot: Quaternion = s_anim.rotation_track_interpolate(int(src_rot_tracks[s_bi]), t_sec) if src_rot_tracks.has(s_bi) else r_xf.basis.get_rotation_quaternion()
				var l_pos: Vector3 = s_anim.position_track_interpolate(int(src_pos_tracks[s_bi]), t_sec) if src_pos_tracks.has(s_bi) else r_xf.origin
				var local_xf := Transform3D(Basis(l_rot), l_pos)
				src_posed_xf[s_bi] = (src_posed_xf[sp] * local_xf) if sp >= 0 else local_xf

			# 2. Global delta rotation retarget onto target skeleton rest poses
			for t_idx in topo_tgt_indices:
				var p_idx := tgt_skel.get_bone_parent(t_idx)
				var p_global_q: Quaternion = tgt_posed_q[p_idx] if p_idx >= 0 else Quaternion.IDENTITY
				if tgt_to_src.has(t_idx):
					var s_idx: int = tgt_to_src[t_idx]
					var s_cur_q := src_posed_xf[s_idx].basis.get_rotation_quaternion()
					var delta_q: Quaternion = s_cur_q * (src_global_rest_q_inv[s_idx] as Quaternion)
					if fwd_z < 0.0:
						delta_q = flip_q * delta_q * flip_q_inv
					var desired_g_q: Quaternion = (delta_q * tgt_global_rest_q[t_idx]).normalized()
					var local_pose_q: Quaternion = (p_global_q.inverse() * desired_g_q).normalized()
					if prev_q_by_bone.has(t_idx) and (prev_q_by_bone[t_idx] as Quaternion).dot(local_pose_q) < 0.0:
						local_pose_q = -local_pose_q
					prev_q_by_bone[t_idx] = local_pose_q
					new_anim.rotation_track_insert_key(int(track_map_rot[t_idx]), t_sec, local_pose_q)
					tgt_posed_q[t_idx] = desired_g_q
				else:
					tgt_posed_q[t_idx] = (p_global_q * tgt_local_rest_q[t_idx]).normalized()

			# 3. Hips vertical bounce retarget (XZ drift stripped cleanly)
			if hips_pos_track >= 0:
				var s_hy := src_posed_xf[s_hips].origin.y
				var dy := (s_hy - s_hips_rest_y) * hips_scale_y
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
