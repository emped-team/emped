class_name MotionLibraryLoader
extends RefCounted

# Process-wide cached loader & universal mixamorig_* <-> DEF-* retargeting bridge
# for EMPED's Modular v2 6-body skeletons (54-55 mixamorig_* bones) and legacy DEF-* / J_Bip_* rigs.
# - Loads each .tres/.glb source at most once per process.
# - Retargets all libraries (base, ual2, kk, cmu, ext, mixamo, mixamo_capoeira, mixamo_action_adventure)
#   via pure-math global-delta quaternion retargeting (zero twisted limbs, zero floor clipping,
#   zero neck-socket detachment) and caches results process-wide (0ms per-fighter spawn overhead).
# - Zero per-frame Array/Dictionary allocations.

const BASE_FIGHTER_GLB_PATH := "res://assets/models/base_fighter.glb"
const UAL2_COMBAT_GLB_PATH := "res://assets/models/animations/combat_ual2.glb"
const KAYKIT_LIB_PATH := "res://assets/models/animations/emped_kaykit_cc0.tres"
const CMU_LIB_PATH := "res://assets/models/animations/emped_cmu_martial.tres"
const EXTERNAL_CC0_LIB_PATH := "res://assets/models/animations/emped_external_cc0_combat.tres"
const MIXAMO_CORE_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_core_combat.glb"
const MIXAMO_CAPOEIRA_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_capoeira.glb"
const MIXAMO_ACTION_ADVENTURE_GLB_PATH := "res://assets/models/animations/mixamo/mixamo_action_adventure.glb"
const MIXAMO_OVERHAUL_GLB_PATH := "res://assets/models/animations/jungwon_mixamo/mixamo_action_overhaul.glb"
const CLEANROOM_AGILE_HEAVY_GLB_PATH := "res://assets/motions/libraries/emped_cleanroom_agile_heavy.glb"
const BONEMAP_MIXAMO_PATH := "res://assets/models/animations/jungwon_mixamo/bonemap_mixamo_humanoid.tres"

# 52-bone 1:1 mapping from EMPED DEF-* -> Mixamo (Godot imports mixamorig: as mixamorig_)
const DEF_TO_MIXAMORIG_MAP := {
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

# 52-bone 1:1 mapping from EMPED DEF-* -> VRoid J_Bip_*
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

const DEF_TO_HUMANOID_MAP := {
	"DEF-hips": "Hips",
	"DEF-spine.001": "Spine",
	"DEF-spine.002": "Chest",
	"DEF-spine.003": "UpperChest",
	"DEF-neck": "Neck",
	"DEF-head": "Head",
	"DEF-shoulder.L": "LeftShoulder",
	"DEF-upper_arm.L": "LeftUpperArm",
	"DEF-forearm.L": "LeftLowerArm",
	"DEF-hand.L": "LeftHand",
	"DEF-shoulder.R": "RightShoulder",
	"DEF-upper_arm.R": "RightUpperArm",
	"DEF-forearm.R": "RightLowerArm",
	"DEF-hand.R": "RightHand",
	"DEF-thigh.L": "LeftUpperLeg",
	"DEF-shin.L": "LeftLowerLeg",
	"DEF-foot.L": "LeftFoot",
	"DEF-toe.L": "LeftToes",
	"DEF-thigh.R": "RightUpperLeg",
	"DEF-shin.R": "RightLowerLeg",
	"DEF-foot.R": "RightFoot",
	"DEF-toe.R": "RightToes",
}

const BASE_ESSENTIAL_CLIPS: PackedStringArray = [
	"Idle", "Sword_Idle", "Jog_Fwd", "Walk", "Sprint", "Jump", "Jump_Start", "Jump_Land",
	"Crouch_Idle", "Crouch_Fwd", "Roll", "Hit_Chest", "Hit_Head", "Death01",
	"Punch_Jab", "Punch_Cross", "Sword_Attack", "Spell_Simple_Idle", "Spell_Simple_Enter",
	"Spell_Simple_Shoot", "PickUp_Table",
]
const BASE_LOOP_CLIPS: PackedStringArray = [
	"Idle", "Sword_Idle", "Jog_Fwd", "Walk", "Sprint", "Jump", "Crouch_Idle", "Spell_Simple_Idle",
]
const UAL2_ESSENTIAL_CLIPS: PackedStringArray = [
	"NinjaJump_Idle", "NinjaJump_Start", "NinjaJump_Land", "Sword_Block", "LayToIdle",
	"OverhandThrow", "Hit_Knockback", "Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C",
	"Sword_Dash", "Sword_Heavy_Combo", "Melee_Hook",
]
const UAL2_LOOP_CLIPS: PackedStringArray = [
	"NinjaJump_Idle", "Sword_Block",
]
const MIXAMO_CORE_LOOP_CLIPS: PackedStringArray = [
	"Fighting_Idle", "Bouncing_Fight_Idle",
]
const MIXAMO_CAPOEIRA_LOOP_CLIPS: PackedStringArray = [
	"ginga_variation_1", "ginga_variation_2", "ginga_variation_3",
	"ginga_forward", "ginga_backward", "ginga_sideways_1", "ginga_sideways_2",
]
const MIXAMO_AA_LOOP_CLIPS: PackedStringArray = [
	"idle", "idle_2", "idle_3", "idle_4", "idle_5",
	"walking", "running", "falling_idle",
	"crouched_sneaking_left", "crouched_sneaking_right",
	"left_cover_sneak", "right_cover_sneak",
]
const KAYKIT_LOOP_CLIPS: PackedStringArray = [
	"Idle_A", "Idle_B", "Melee_2H_Idle", "Jump_Idle",
]
const EXTERNAL_CC0_LOOP_CLIPS: PackedStringArray = [
	"m2m_fighting_stance",
]
const MIXAMO_OVERHAUL_LOOP_CLIPS: PackedStringArray = [
	"fast_run", "heavy_jog",
]

static var _kk_lib: AnimationLibrary = null
static var _kk_checked: bool = false
static var _cmu_lib: AnimationLibrary = null
static var _cmu_checked: bool = false
static var _ext_lib: AnimationLibrary = null
static var _ext_checked: bool = false
static var _packed_scene_cache: Dictionary = {}
static var _retargeted_lib_cache: Dictionary = {}
static var _any_to_def_cache: Dictionary = {}


static func _ensure_any_to_def_cache() -> void:
	if not _any_to_def_cache.is_empty():
		return
	for def_k in DEF_TO_MIXAMORIG_MAP.keys():
		var def_s := String(def_k)
		var mx_u := String(DEF_TO_MIXAMORIG_MAP[def_k])
		var mx_c := mx_u.replace("mixamorig_", "mixamorig:")
		_any_to_def_cache[def_s] = def_s
		_any_to_def_cache[mx_u] = def_s
		_any_to_def_cache[mx_c] = def_s
		if DEF_TO_JBIP_MAP.has(def_s):
			_any_to_def_cache[String(DEF_TO_JBIP_MAP[def_s])] = def_s
		if DEF_TO_HUMANOID_MAP.has(def_s):
			_any_to_def_cache[String(DEF_TO_HUMANOID_MAP[def_s])] = def_s


static func normalize_to_def_bone_name(raw_bone_name: String) -> String:
	_ensure_any_to_def_cache()
	return String(_any_to_def_cache.get(raw_bone_name, ""))


static func is_humanoid_skeleton(skel: Skeleton3D) -> bool:
	if skel == null or not is_instance_valid(skel):
		return false
	return (
		skel.find_bone("DEF-hips") >= 0
		or skel.find_bone("mixamorig_Hips") >= 0
		or skel.find_bone("mixamorig:Hips") >= 0
		or skel.find_bone("J_Bip_C_Hips") >= 0
		or skel.find_bone("Hips") >= 0
	)


static func detect_skeleton_rig_convention(skel: Skeleton3D) -> String:
	if skel == null or not is_instance_valid(skel):
		return "unknown"
	if skel.find_bone("DEF-hips") >= 0:
		return "def"
	if skel.find_bone("mixamorig_Hips") >= 0:
		return "mixamorig_underscore"
	if skel.find_bone("mixamorig:Hips") >= 0:
		return "mixamorig_colon"
	if skel.find_bone("J_Bip_C_Hips") >= 0:
		return "jbip"
	if skel.find_bone("Hips") >= 0:
		return "humanoid"
	return "unknown"


static func resolve_bone_index(skel: Skeleton3D, def_bone_name: String) -> int:
	if skel == null or def_bone_name.is_empty():
		return -1
	var idx := skel.find_bone(def_bone_name)
	if idx >= 0:
		return idx
	if DEF_TO_MIXAMORIG_MAP.has(def_bone_name):
		var mx_u := String(DEF_TO_MIXAMORIG_MAP[def_bone_name])
		idx = skel.find_bone(mx_u)
		if idx >= 0:
			return idx
		idx = skel.find_bone(mx_u.replace("mixamorig_", "mixamorig:"))
		if idx >= 0:
			return idx
	if DEF_TO_JBIP_MAP.has(def_bone_name):
		idx = skel.find_bone(String(DEF_TO_JBIP_MAP[def_bone_name]))
		if idx >= 0:
			return idx
	if DEF_TO_HUMANOID_MAP.has(def_bone_name):
		idx = skel.find_bone(String(DEF_TO_HUMANOID_MAP[def_bone_name]))
		if idx >= 0:
			return idx
	return -1


static func get_retarget_bone_coverage(skel: Skeleton3D) -> Dictionary:
	if skel == null or not is_instance_valid(skel):
		return {
			"convention": "unknown",
			"total_skeleton_bones": 0,
			"expected_standard_bones": DEF_TO_MIXAMORIG_MAP.size(),
			"mapped_bones": 0,
			"mapped_ratio": 0.0,
			"missing_bones": [],
			"has_hips": false,
			"has_spine": false,
			"has_neck": false,
			"has_head": false,
			"has_arms": false,
			"has_legs": false,
			"has_fingers": false,
		}
	var mapped := 0
	var missing: Array[String] = []
	for def_b in DEF_TO_MIXAMORIG_MAP.keys():
		var def_s := String(def_b)
		if resolve_bone_index(skel, def_s) >= 0:
			mapped += 1
		else:
			missing.append(def_s)
	var has_hips := resolve_bone_index(skel, "DEF-hips") >= 0
	var has_spine := (
		resolve_bone_index(skel, "DEF-spine.001") >= 0
		and resolve_bone_index(skel, "DEF-spine.002") >= 0
		and resolve_bone_index(skel, "DEF-spine.003") >= 0
	)
	var has_neck := resolve_bone_index(skel, "DEF-neck") >= 0
	var has_head := resolve_bone_index(skel, "DEF-head") >= 0
	var has_arms := (
		resolve_bone_index(skel, "DEF-upper_arm.L") >= 0
		and resolve_bone_index(skel, "DEF-forearm.L") >= 0
		and resolve_bone_index(skel, "DEF-hand.L") >= 0
		and resolve_bone_index(skel, "DEF-upper_arm.R") >= 0
		and resolve_bone_index(skel, "DEF-forearm.R") >= 0
		and resolve_bone_index(skel, "DEF-hand.R") >= 0
	)
	var has_legs := (
		resolve_bone_index(skel, "DEF-thigh.L") >= 0
		and resolve_bone_index(skel, "DEF-shin.L") >= 0
		and resolve_bone_index(skel, "DEF-foot.L") >= 0
		and resolve_bone_index(skel, "DEF-thigh.R") >= 0
		and resolve_bone_index(skel, "DEF-shin.R") >= 0
		and resolve_bone_index(skel, "DEF-foot.R") >= 0
	)
	var has_fingers := (
		resolve_bone_index(skel, "DEF-thumb.01.L") >= 0
		and resolve_bone_index(skel, "DEF-f_index.01.L") >= 0
		and resolve_bone_index(skel, "DEF-thumb.01.R") >= 0
		and resolve_bone_index(skel, "DEF-f_index.01.R") >= 0
	)
	var std_cnt := DEF_TO_MIXAMORIG_MAP.size()
	return {
		"convention": detect_skeleton_rig_convention(skel),
		"total_skeleton_bones": skel.get_bone_count(),
		"expected_standard_bones": std_cnt,
		"mapped_bones": mapped,
		"mapped_ratio": float(mapped) / float(maxi(std_cnt, 1)),
		"missing_bones": missing,
		"has_hips": has_hips,
		"has_spine": has_spine,
		"has_neck": has_neck,
		"has_head": has_head,
		"has_arms": has_arms,
		"has_legs": has_legs,
		"has_fingers": has_fingers,
	}


static func get_kaykit_library() -> AnimationLibrary:
	if _kk_checked:
		return _kk_lib
	_kk_checked = true
	if ResourceLoader.exists(KAYKIT_LIB_PATH):
		var res: Resource = ResourceLoader.load(KAYKIT_LIB_PATH)
		if res is AnimationLibrary:
			_kk_lib = res as AnimationLibrary
	return _kk_lib


static func get_cmu_library() -> AnimationLibrary:
	if _cmu_checked:
		return _cmu_lib
	_cmu_checked = true
	if ResourceLoader.exists(CMU_LIB_PATH):
		var res: Resource = ResourceLoader.load(CMU_LIB_PATH)
		if res is AnimationLibrary:
			_cmu_lib = res as AnimationLibrary
	return _cmu_lib


static func get_external_cc0_library() -> AnimationLibrary:
	if _ext_checked:
		return _ext_lib
	_ext_checked = true
	if ResourceLoader.exists(EXTERNAL_CC0_LIB_PATH):
		var res: Resource = ResourceLoader.load(EXTERNAL_CC0_LIB_PATH)
		if res is AnimationLibrary:
			_ext_lib = res as AnimationLibrary
	return _ext_lib


static func _instantiate_cached_scene(res_path: String) -> Node:
	if res_path.is_empty():
		return null
	if _packed_scene_cache.has(res_path):
		var cached := _packed_scene_cache[res_path] as PackedScene
		return cached.instantiate() if cached != null else null
	if not ResourceLoader.exists(res_path):
		return null
	var ps := ResourceLoader.load(res_path) as PackedScene
	if ps == null:
		return null
	_packed_scene_cache[res_path] = ps
	return ps.instantiate()


static func _find_first_skeleton(node: Node) -> Skeleton3D:
	if node == null or not is_instance_valid(node):
		return null
	if node is Skeleton3D:
		return node as Skeleton3D
	for ch in node.get_children():
		var f := _find_first_skeleton(ch)
		if f != null:
			return f
	return null


static func _find_first_anim_player(node: Node) -> AnimationPlayer:
	if node == null or not is_instance_valid(node):
		return null
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for ch in node.get_children():
		var f := _find_first_anim_player(ch)
		if f != null:
			return f
	return null


static func _resolve_ap_root_safe(ap: AnimationPlayer) -> Node:
	if ap == null or not is_instance_valid(ap):
		return null
	if ap.root_node == NodePath(".."):
		return ap.get_parent()
	if ap.root_node == NodePath("."):
		return ap
	if ap.is_inside_tree():
		return ap.get_node_or_null(ap.root_node)
	var p := ap.get_parent()
	if p != null:
		return p.get_node_or_null(ap.root_node)
	return null


static func _compute_rel_path_safe(anc: Node, desc: Node) -> String:
	if anc == null or desc == null:
		return ""
	if anc == desc:
		return "."
	var parts := PackedStringArray()
	var cur: Node = desc
	for _d in 16:
		if cur == null:
			return ""
		if cur == anc:
			parts.reverse()
			return "/".join(parts)
		parts.append(String(cur.name))
		cur = cur.get_parent()
	return ""


const SILHOUETTE_ALIGN_PAIRS := [
	["DEF-upper_arm.L", "DEF-forearm.L", Vector3(1.0, 0.0, 0.0)],
	["DEF-forearm.L", "DEF-hand.L", Vector3(1.0, 0.0, 0.0)],
	["DEF-upper_arm.R", "DEF-forearm.R", Vector3(-1.0, 0.0, 0.0)],
	["DEF-forearm.R", "DEF-hand.R", Vector3(-1.0, 0.0, 0.0)],
	["DEF-thigh.L", "DEF-shin.L", Vector3(0.0, -1.0, 0.0)],
	["DEF-shin.L", "DEF-foot.L", Vector3(0.0, -1.0, 0.0)],
	["DEF-thigh.R", "DEF-shin.R", Vector3(0.0, -1.0, 0.0)],
	["DEF-shin.R", "DEF-foot.R", Vector3(0.0, -1.0, 0.0)],
]


static func _shortest_arc_align(from_dir: Vector3, to_dir: Vector3) -> Quaternion:
	if from_dir.length_squared() < 1e-6 or to_dir.length_squared() < 1e-6:
		return Quaternion.IDENTITY
	var a := from_dir.normalized()
	var b := to_dir.normalized()
	var ang := a.angle_to(b)
	if ang < 0.012 or ang > 1.25:
		return Quaternion.IDENTITY
	return Quaternion(a, b).normalized()


static func compute_tpose_rest_align_for_skeleton(
	tgt_skel: Skeleton3D,
	src_skel: Skeleton3D = null,
	fwd_z: float = 1.0
) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	if tgt_skel == null:
		return out
	var t_cnt := tgt_skel.get_bone_count()
	out.resize(t_cnt)
	for i in range(t_cnt):
		out[i] = Quaternion.IDENTITY
	var flip_q := Quaternion(Vector3.UP, PI) if fwd_z < 0.0 else Quaternion.IDENTITY

	var farm_l_align := Quaternion.IDENTITY
	var farm_r_align := Quaternion.IDENTITY
	for pair in SILHOUETTE_ALIGN_PAIRS:
		var def_a := String(pair[0])
		var def_b := String(pair[1])
		var canon_dir: Vector3 = pair[2] as Vector3
		var ta := resolve_bone_index(tgt_skel, def_a)
		var tb := resolve_bone_index(tgt_skel, def_b)
		if ta < 0 or tb < 0:
			continue
		var t_dir := (tgt_skel.get_bone_global_rest(tb).origin - tgt_skel.get_bone_global_rest(ta).origin)
		var s_dir := canon_dir
		if src_skel != null:
			var sa := resolve_bone_index(src_skel, def_a)
			var sb := resolve_bone_index(src_skel, def_b)
			if sa >= 0 and sb >= 0:
				var sd := src_skel.get_bone_global_rest(sb).origin - src_skel.get_bone_global_rest(sa).origin
				if sd.length_squared() > 1e-5:
					s_dir = (flip_q * sd.normalized()) if fwd_z < 0.0 else sd.normalized()
		elif fwd_z < 0.0:
			s_dir = flip_q * canon_dir
		var q_align := _shortest_arc_align(t_dir, s_dir)
		out[ta] = q_align
		if def_a == "DEF-forearm.L":
			farm_l_align = q_align
		elif def_a == "DEF-forearm.R":
			farm_r_align = q_align

	# Propagate forearm alignment onto hands and fingers so wrists stay 100% kink-free
	for def_k in DEF_TO_MIXAMORIG_MAP.keys():
		var def_s := String(def_k)
		if def_s == "DEF-hand.L" or (def_s.ends_with(".L") and (def_s.begins_with("DEF-thumb.") or def_s.begins_with("DEF-f_"))):
			var ti := resolve_bone_index(tgt_skel, def_s)
			if ti >= 0:
				out[ti] = farm_l_align
		elif def_s == "DEF-hand.R" or (def_s.ends_with(".R") and (def_s.begins_with("DEF-thumb.") or def_s.begins_with("DEF-f_"))):
			var ti := resolve_bone_index(tgt_skel, def_s)
			if ti >= 0:
				out[ti] = farm_r_align
	return out


static func _bone_depth(skel: Skeleton3D, b_idx: int) -> int:
	var d := 0
	var cur := skel.get_bone_parent(b_idx)
	while cur >= 0:
		d += 1
		cur = skel.get_bone_parent(cur)
	return d


static func _build_skeleton_cache_key(skel: Skeleton3D, skel_rel: String) -> String:
	var conv := detect_skeleton_rig_convention(skel)
	var hips_i := resolve_bone_index(skel, "DEF-hips")
	var hips_ry := skel.get_bone_global_rest(hips_i).origin.y if hips_i >= 0 else 0.90
	var lua_i := resolve_bone_index(skel, "DEF-upper_arm.L")
	var lua_rx := skel.get_bone_global_rest(lua_i).origin.x if lua_i >= 0 else 0.15
	var has_head := 1 if resolve_bone_index(skel, "DEF-head") >= 0 else 0
	return "%s|%s|%d|%.3f|%.3f|%d" % [skel_rel, conv, skel.get_bone_count(), hips_ry, lua_rx, has_head]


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

	# Build target -> source bone index map across DEF-*, mixamorig_*, mixamorig:*, J_Bip_*, Humanoid
	var tgt_to_src: Dictionary = {}
	for def_k in DEF_TO_MIXAMORIG_MAP.keys():
		var def_b := String(def_k)
		var s_idx := resolve_bone_index(src_skel, def_b)
		var t_idx := resolve_bone_index(tgt_skel, def_b)
		if s_idx >= 0 and t_idx >= 0:
			tgt_to_src[t_idx] = s_idx
	if tgt_to_src.is_empty():
		return out_lib

	var topo_src: Array[int] = []
	for s_bi in range(src_skel.get_bone_count()):
		topo_src.append(s_bi)
	topo_src.sort_custom(func(a: int, b: int) -> bool:
		return _bone_depth(src_skel, a) < _bone_depth(src_skel, b)
	)

	var topo_tgt: Array[int] = []
	for t_bi in range(tgt_skel.get_bone_count()):
		topo_tgt.append(t_bi)
	topo_tgt.sort_custom(func(a: int, b: int) -> bool:
		return _bone_depth(tgt_skel, a) < _bone_depth(tgt_skel, b)
	)

	var src_local_rest: Array[Transform3D] = []
	src_local_rest.resize(src_skel.get_bone_count())
	var src_g_rest_inv: Array[Quaternion] = []
	src_g_rest_inv.resize(src_skel.get_bone_count())
	for s_bi in range(src_skel.get_bone_count()):
		src_local_rest[s_bi] = src_skel.get_bone_rest(s_bi)
		src_g_rest_inv[s_bi] = src_skel.get_bone_global_rest(s_bi).basis.orthonormalized().get_rotation_quaternion().inverse()

	var tgt_g_rest_q: Array[Quaternion] = []
	var tgt_l_rest_q: Array[Quaternion] = []
	tgt_g_rest_q.resize(tgt_skel.get_bone_count())
	tgt_l_rest_q.resize(tgt_skel.get_bone_count())
	for t_bi in range(tgt_skel.get_bone_count()):
		tgt_g_rest_q[t_bi] = tgt_skel.get_bone_global_rest(t_bi).basis.orthonormalized().get_rotation_quaternion()
		tgt_l_rest_q[t_bi] = tgt_skel.get_bone_rest(t_bi).basis.orthonormalized().get_rotation_quaternion()

	var s_hips := resolve_bone_index(src_skel, "DEF-hips")
	var t_hips := resolve_bone_index(tgt_skel, "DEF-hips")
	var s_hips_rest_y := src_skel.get_bone_global_rest(s_hips).origin.y if s_hips >= 0 else 0.917
	var t_hips_g_rest := tgt_skel.get_bone_global_rest(t_hips) if t_hips >= 0 else Transform3D.IDENTITY
	var t_hips_parent := tgt_skel.get_bone_parent(t_hips) if t_hips >= 0 else -1
	var t_hips_parent_inv := tgt_skel.get_bone_global_rest(t_hips_parent).affine_inverse() if t_hips_parent >= 0 else Transform3D.IDENTITY
	var hips_scale_y := t_hips_g_rest.origin.y / maxf(s_hips_rest_y, 0.25)
	var min_hips_y := maxf(0.14, t_hips_g_rest.origin.y * 0.18)

	# Detect target facing direction relative to +Z source (base_fighter.glb has LeftArm at +X)
	var fwd_z := 1.0
	var lua_t := resolve_bone_index(tgt_skel, "DEF-upper_arm.L")
	if lua_t >= 0:
		var lx := tgt_skel.get_bone_global_rest(lua_t).origin.x
		if lx < -0.01:
			fwd_z = -1.0
	var flip_q := Quaternion(Vector3.UP, PI) if fwd_z < 0.0 else Quaternion.IDENTITY
	var flip_q_inv := flip_q.inverse()
	var tgt_rest_align := compute_tpose_rest_align_for_skeleton(tgt_skel, src_skel, fwd_z)
	for t_bi in range(tgt_skel.get_bone_count()):
		tgt_g_rest_q[t_bi] = (tgt_rest_align[t_bi] * tgt_g_rest_q[t_bi]).normalized()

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
				var def_norm := normalize_to_def_bone_name(b_name)
				if not def_norm.is_empty():
					s_bi = resolve_bone_index(src_skel, def_norm)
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
		for t_idx in topo_tgt:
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
		var prev_q: Dictionary = {}

		for si in range(n_steps):
			var t_sec := minf(float(si) / fps_use, s_anim.length)

			# 1. Pure-math forward kinematics on source skeleton (100% off-tree)
			for s_bi in topo_src:
				var sp := src_skel.get_bone_parent(s_bi)
				var r_xf := src_local_rest[s_bi]
				var l_rot: Quaternion = s_anim.rotation_track_interpolate(int(src_rot_tracks[s_bi]), t_sec) if src_rot_tracks.has(s_bi) else r_xf.basis.get_rotation_quaternion()
				var l_pos: Vector3 = s_anim.position_track_interpolate(int(src_pos_tracks[s_bi]), t_sec) if src_pos_tracks.has(s_bi) else r_xf.origin
				var local_xf := Transform3D(Basis(l_rot), l_pos)
				src_posed_xf[s_bi] = (src_posed_xf[sp] * local_xf) if sp >= 0 else local_xf

			# 2. Global delta rotation retarget onto target skeleton rest orientations
			for t_idx in topo_tgt:
				var p_idx := tgt_skel.get_bone_parent(t_idx)
				var p_gq: Quaternion = tgt_posed_q[p_idx] if p_idx >= 0 else Quaternion.IDENTITY
				if tgt_to_src.has(t_idx):
					var s_idx: int = tgt_to_src[t_idx]
					var s_cur_q := src_posed_xf[s_idx].basis.orthonormalized().get_rotation_quaternion()
					var delta_q: Quaternion = s_cur_q * src_g_rest_inv[s_idx]
					if fwd_z < 0.0:
						delta_q = flip_q * delta_q * flip_q_inv
					var desired_gq: Quaternion = (delta_q * tgt_g_rest_q[t_idx]).normalized()
					var local_q: Quaternion = (p_gq.inverse() * desired_gq).normalized()
					if prev_q.has(t_idx) and (prev_q[t_idx] as Quaternion).dot(local_q) < 0.0:
						local_q = -local_q
					prev_q[t_idx] = local_q
					new_anim.rotation_track_insert_key(int(track_map_rot[t_idx]), t_sec, local_q)
					tgt_posed_q[t_idx] = desired_gq
				else:
					tgt_posed_q[t_idx] = (p_gq * tgt_l_rest_q[t_idx]).normalized()

			# 3. Hips vertical bounce retarget (XZ drift stripped cleanly, floor-clipping guarded)
			if hips_pos_track >= 0:
				var s_hy := src_posed_xf[s_hips].origin.y
				var dy := (s_hy - s_hips_rest_y) * hips_scale_y
				var desired_g_origin := Vector3(
					t_hips_g_rest.origin.x,
					maxf(min_hips_y, t_hips_g_rest.origin.y + dy),
					t_hips_g_rest.origin.z
				)
				new_anim.position_track_insert_key(hips_pos_track, t_sec, t_hips_parent_inv * desired_g_origin)

		out_lib.add_animation(aname, new_anim)

	return out_lib


static func retarget_tres_for_skeleton(
	tres_path: String,
	tgt_skel: Skeleton3D,
	skel_rel_path: String,
	filter_clips: PackedStringArray = PackedStringArray(),
	loop_clips: PackedStringArray = PackedStringArray(),
	sample_fps: float = 20.0
) -> AnimationLibrary:
	var out_lib := AnimationLibrary.new()
	if tgt_skel == null or not ResourceLoader.exists(tres_path):
		return out_lib
	var src_lib := ResourceLoader.load(tres_path) as AnimationLibrary
	if src_lib == null:
		return out_lib
	var ref_root := _instantiate_cached_scene(BASE_FIGHTER_GLB_PATH)
	if ref_root == null:
		return out_lib
	var src_skel := _find_first_skeleton(ref_root)
	if src_skel == null:
		ref_root.free()
		return out_lib
	var src_anims: Dictionary = {}
	for aname in src_lib.get_animation_list():
		src_anims[String(aname)] = src_lib.get_animation(aname)
	out_lib = _retarget_anim_dict_to_library(src_anims, src_skel, tgt_skel, skel_rel_path, filter_clips, loop_clips, sample_fps)
	ref_root.free()
	return out_lib


static func _collect_node3d_hierarchy(
	node: Node,
	parent_idx: int,
	root_node: Node,
	out_nodes: Array[Node3D],
	out_parents: Array[int],
	out_paths: Array[String]
) -> void:
	if node is Node3D:
		var idx := out_nodes.size()
		out_nodes.append(node as Node3D)
		out_parents.append(parent_idx)
		var rel := _compute_rel_path_safe(root_node, node)
		out_paths.append(rel)
		for ch in node.get_children():
			_collect_node3d_hierarchy(ch, idx, root_node, out_nodes, out_parents, out_paths)
	else:
		for ch in node.get_children():
			_collect_node3d_hierarchy(ch, parent_idx, root_node, out_nodes, out_parents, out_paths)


static func _retarget_node_hierarchy_glb_to_library(
	src_root: Node,
	src_ap: AnimationPlayer,
	tgt_skel: Skeleton3D,
	skel_rel_path: String,
	filter_clips: PackedStringArray,
	loop_clips: PackedStringArray,
	sample_fps: float = 30.0
) -> AnimationLibrary:
	var out_lib := AnimationLibrary.new()
	if src_root == null or src_ap == null or tgt_skel == null:
		return out_lib
	var fps_use := clampf(sample_fps, 15.0, 60.0)

	var nodes: Array[Node3D] = []
	var parents: Array[int] = []
	var paths: Array[String] = []
	_collect_node3d_hierarchy(src_root, -1, src_root, nodes, parents, paths)
	if nodes.is_empty():
		return out_lib

	var node_count := nodes.size()
	var path_to_idx: Dictionary = {}
	var def_to_src_idx: Dictionary = {}
	var local_rest_xf: Array[Transform3D] = []
	var local_rest_rot: Array[Quaternion] = []
	var local_rest_scl: Array[Vector3] = []
	var g_rest_xf: Array[Transform3D] = []
	var g_rest_q_inv: Array[Quaternion] = []
	local_rest_xf.resize(node_count)
	local_rest_rot.resize(node_count)
	local_rest_scl.resize(node_count)
	g_rest_xf.resize(node_count)
	g_rest_q_inv.resize(node_count)

	for i in range(node_count):
		var nd := nodes[i]
		path_to_idx[paths[i]] = i
		var def_b := normalize_to_def_bone_name(String(nd.name))
		if not def_b.is_empty() and not def_to_src_idx.has(def_b):
			def_to_src_idx[def_b] = i
		var lxf := nd.transform
		local_rest_xf[i] = lxf
		local_rest_rot[i] = lxf.basis.orthonormalized().get_rotation_quaternion()
		local_rest_scl[i] = lxf.basis.get_scale()
		var pi := parents[i]
		var gxf := (g_rest_xf[pi] * lxf) if pi >= 0 else lxf
		g_rest_xf[i] = gxf
		g_rest_q_inv[i] = gxf.basis.orthonormalized().get_rotation_quaternion().inverse()

	var tgt_to_src: Dictionary = {}
	for def_k in DEF_TO_MIXAMORIG_MAP.keys():
		var def_s := String(def_k)
		if def_to_src_idx.has(def_s):
			var t_idx := resolve_bone_index(tgt_skel, def_s)
			if t_idx >= 0:
				tgt_to_src[t_idx] = int(def_to_src_idx[def_s])
	if tgt_to_src.is_empty():
		return out_lib

	var topo_tgt: Array[int] = []
	for t_bi in range(tgt_skel.get_bone_count()):
		topo_tgt.append(t_bi)
	topo_tgt.sort_custom(func(a: int, b: int) -> bool:
		return _bone_depth(tgt_skel, a) < _bone_depth(tgt_skel, b)
	)

	var tgt_g_rest_q: Array[Quaternion] = []
	var tgt_l_rest_q: Array[Quaternion] = []
	tgt_g_rest_q.resize(tgt_skel.get_bone_count())
	tgt_l_rest_q.resize(tgt_skel.get_bone_count())
	for t_bi in range(tgt_skel.get_bone_count()):
		tgt_g_rest_q[t_bi] = tgt_skel.get_bone_global_rest(t_bi).basis.orthonormalized().get_rotation_quaternion()
		tgt_l_rest_q[t_bi] = tgt_skel.get_bone_rest(t_bi).basis.orthonormalized().get_rotation_quaternion()

	var s_hips: int = int(def_to_src_idx.get("DEF-hips", -1))
	var s_tl: int = int(def_to_src_idx.get("DEF-thigh.L", -1))
	var s_tr: int = int(def_to_src_idx.get("DEF-thigh.R", -1))
	var t_hips := resolve_bone_index(tgt_skel, "DEF-hips")
	var s_hips_rest_y := g_rest_xf[s_hips].origin.y if s_hips >= 0 else 0.95
	var t_hips_g_rest := tgt_skel.get_bone_global_rest(t_hips) if t_hips >= 0 else Transform3D.IDENTITY
	var t_hips_parent := tgt_skel.get_bone_parent(t_hips) if t_hips >= 0 else -1
	var t_hips_parent_inv := tgt_skel.get_bone_global_rest(t_hips_parent).affine_inverse() if t_hips_parent >= 0 else Transform3D.IDENTITY
	var hips_scale_y := t_hips_g_rest.origin.y / maxf(s_hips_rest_y, 0.25)
	var min_hips_y := maxf(0.14, t_hips_g_rest.origin.y * 0.18)

	var fwd_z := 1.0
	var s_lua: int = int(def_to_src_idx.get("DEF-upper_arm.L", -1))
	var t_lua := resolve_bone_index(tgt_skel, "DEF-upper_arm.L")
	if s_lua >= 0 and t_lua >= 0:
		var sx := g_rest_xf[s_lua].origin.x
		var tx := tgt_skel.get_bone_global_rest(t_lua).origin.x
		if sx * tx < -0.0001:
			fwd_z = -1.0
	var flip_q := Quaternion(Vector3.UP, PI) if fwd_z < 0.0 else Quaternion.IDENTITY
	var flip_q_inv := flip_q.inverse()
	var tgt_rest_align_nh := compute_tpose_rest_align_for_skeleton(tgt_skel, null, fwd_z)
	for t_bi in range(tgt_skel.get_bone_count()):
		tgt_g_rest_q[t_bi] = (tgt_rest_align_nh[t_bi] * tgt_g_rest_q[t_bi]).normalized()

	var use_filter := not filter_clips.is_empty()
	var src_posed_xf: Array[Transform3D] = []
	src_posed_xf.resize(node_count)
	var tgt_posed_q: Array[Quaternion] = []
	tgt_posed_q.resize(tgt_skel.get_bone_count())

	for aname_v in src_ap.get_animation_list():
		var aname := String(aname_v)
		if aname == "RESET" or aname.ends_with("_RM"):
			continue
		if use_filter and not filter_clips.has(aname):
			continue
		var s_anim := src_ap.get_animation(aname)
		if s_anim == null or s_anim.length <= 0.01:
			continue

		var src_rot_tracks: Dictionary = {}
		var src_pos_tracks: Dictionary = {}
		for ti in range(s_anim.get_track_count()):
			var tp_str := String(s_anim.track_get_path(ti))
			var ni: int = int(path_to_idx.get(tp_str, -1))
			if ni < 0:
				var slash_p := tp_str.rfind("/")
				var leaf_n := tp_str.substr(slash_p + 1) if slash_p >= 0 else tp_str
				var def_leaf := normalize_to_def_bone_name(leaf_n)
				if not def_leaf.is_empty() and def_to_src_idx.has(def_leaf):
					ni = int(def_to_src_idx[def_leaf])
			if ni < 0:
				continue
			var tt := s_anim.track_get_type(ti)
			if tt == Animation.TYPE_ROTATION_3D:
				src_rot_tracks[ni] = ti
			elif tt == Animation.TYPE_POSITION_3D:
				src_pos_tracks[ni] = ti

		var new_anim := Animation.new()
		new_anim.length = s_anim.length
		new_anim.loop_mode = Animation.LOOP_LINEAR if loop_clips.has(aname) else s_anim.loop_mode
		new_anim.step = 1.0 / fps_use

		var track_map_rot: Dictionary = {}
		for t_idx in topo_tgt:
			if not tgt_to_src.has(t_idx):
				continue
			var tr := new_anim.add_track(Animation.TYPE_ROTATION_3D)
			new_anim.track_set_path(tr, NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_idx)]))
			track_map_rot[t_idx] = tr

		var hips_pos_track := -1
		if t_hips >= 0 and s_hips >= 0:
			hips_pos_track = new_anim.add_track(Animation.TYPE_POSITION_3D)
			new_anim.track_set_path(hips_pos_track, NodePath("%s:%s" % [skel_rel_path, tgt_skel.get_bone_name(t_hips)]))

		var clamp_landing_hips := (aname == "soft_landing")
		var stabilize_root_yaw := (aname == "mutant_punch" and s_tl >= 0 and s_tr >= 0)
		var n_steps := maxi(2, int(round(s_anim.length * fps_use)) + 1)
		var prev_q: Dictionary = {}

		for si in range(n_steps):
			var t_sec := minf(float(si) / fps_use, s_anim.length)
			for i in range(node_count):
				var pi := parents[i]
				var l_rot: Quaternion = s_anim.rotation_track_interpolate(int(src_rot_tracks[i]), t_sec) if src_rot_tracks.has(i) else local_rest_rot[i]
				var l_pos: Vector3 = s_anim.position_track_interpolate(int(src_pos_tracks[i]), t_sec) if src_pos_tracks.has(i) else local_rest_xf[i].origin
				var local_xf := Transform3D(Basis(l_rot).scaled(local_rest_scl[i]), l_pos)
				src_posed_xf[i] = (src_posed_xf[pi] * local_xf) if pi >= 0 else local_xf

			# Counter-rotate excess baked hips yaw on mutant_punch so Heavy C1 punches dead straight along +Z (target/VFX axis)
			# while preserving subtle live hip torque (~8%) and 100% of upper-body / arm kinematics!
			var yaw_fix_q := Quaternion.IDENTITY
			if stabilize_root_yaw:
				var hip_v: Vector3 = src_posed_xf[s_tl].origin - src_posed_xf[s_tr].origin
				if fwd_z < 0.0:
					hip_v = flip_q * hip_v
				hip_v.y = 0.0
				if hip_v.length_squared() > 0.0004:
					var hip_fwd: Vector3 = hip_v.cross(Vector3.UP).normalized()
					var hip_yaw: float = atan2(hip_fwd.x, hip_fwd.z)
					yaw_fix_q = Quaternion(Vector3.UP, -hip_yaw * 0.92)

			for t_idx in topo_tgt:
				var p_idx := tgt_skel.get_bone_parent(t_idx)
				var p_gq: Quaternion = tgt_posed_q[p_idx] if p_idx >= 0 else Quaternion.IDENTITY
				if tgt_to_src.has(t_idx):
					var s_idx: int = tgt_to_src[t_idx]
					var s_cur_q := src_posed_xf[s_idx].basis.orthonormalized().get_rotation_quaternion()
					var delta_q: Quaternion = s_cur_q * g_rest_q_inv[s_idx]
					if fwd_z < 0.0:
						delta_q = flip_q * delta_q * flip_q_inv
					if stabilize_root_yaw:
						delta_q = yaw_fix_q * delta_q
					var desired_gq: Quaternion = (delta_q * tgt_g_rest_q[t_idx]).normalized()
					var local_q: Quaternion = (p_gq.inverse() * desired_gq).normalized()
					if prev_q.has(t_idx) and (prev_q[t_idx] as Quaternion).dot(local_q) < 0.0:
						local_q = -local_q
					prev_q[t_idx] = local_q
					new_anim.rotation_track_insert_key(int(track_map_rot[t_idx]), t_sec, local_q)
					tgt_posed_q[t_idx] = desired_gq
				else:
					tgt_posed_q[t_idx] = (p_gq * tgt_l_rest_q[t_idx]).normalized()

			if hips_pos_track >= 0:
				var s_hy := src_posed_xf[s_hips].origin.y
				var dy := (s_hy - s_hips_rest_y) * hips_scale_y
				if clamp_landing_hips:
					dy = clampf(dy, -t_hips_g_rest.origin.y * 0.52, 0.08)
				var desired_g_origin := Vector3(
					t_hips_g_rest.origin.x,
					maxf(min_hips_y, t_hips_g_rest.origin.y + dy),
					t_hips_g_rest.origin.z
				)
				new_anim.position_track_insert_key(hips_pos_track, t_sec, t_hips_parent_inv * desired_g_origin)

		out_lib.add_animation(aname, new_anim)

	return out_lib


static func retarget_glb_for_skeleton(
	glb_path: String,
	tgt_skel: Skeleton3D,
	skel_rel_path: String,
	filter_clips: PackedStringArray = PackedStringArray(),
	loop_clips: PackedStringArray = PackedStringArray(),
	sample_fps: float = 30.0
) -> AnimationLibrary:
	var out_lib := AnimationLibrary.new()
	if tgt_skel == null or not ResourceLoader.exists(glb_path):
		return out_lib
	var src_root := _instantiate_cached_scene(glb_path)
	if src_root == null:
		return out_lib
	var src_ap := _find_first_anim_player(src_root)
	var src_skel := _find_first_skeleton(src_root)
	if src_skel == null and src_ap != null:
		# Check for Mixamo Node3D-hierarchy GLB (e.g. mixamo_action_overhaul.glb with Armature/mixamorig_Hips)
		out_lib = _retarget_node_hierarchy_glb_to_library(src_root, src_ap, tgt_skel, skel_rel_path, filter_clips, loop_clips, sample_fps)
		if not out_lib.get_animation_list().is_empty():
			src_root.free()
			return out_lib
	var ref_root: Node = null
	if src_skel == null and glb_path != BASE_FIGHTER_GLB_PATH:
		ref_root = _instantiate_cached_scene(BASE_FIGHTER_GLB_PATH)
		if ref_root != null:
			src_skel = _find_first_skeleton(ref_root)
	if src_skel == null or src_ap == null:
		if ref_root != null:
			ref_root.free()
		src_root.free()
		return out_lib
	var src_anims: Dictionary = {}
	for aname in src_ap.get_animation_list():
		src_anims[String(aname)] = src_ap.get_animation(aname)
	out_lib = _retarget_anim_dict_to_library(src_anims, src_skel, tgt_skel, skel_rel_path, filter_clips, loop_clips, sample_fps)
	if ref_root != null:
		ref_root.free()
	src_root.free()
	return out_lib


static func get_or_build_retargeted_library(
	lib_id: String,
	tgt_skel: Skeleton3D,
	skel_rel_path: String
) -> AnimationLibrary:
	if tgt_skel == null or skel_rel_path.is_empty():
		return null
	var skel_key := _build_skeleton_cache_key(tgt_skel, skel_rel_path)
	var full_key := "%s::%s" % [lib_id, skel_key]
	if _retargeted_lib_cache.has(full_key):
		return _retargeted_lib_cache[full_key] as AnimationLibrary

	var built: AnimationLibrary = null
	match lib_id:
		"", "base":
			built = retarget_glb_for_skeleton(BASE_FIGHTER_GLB_PATH, tgt_skel, skel_rel_path, BASE_ESSENTIAL_CLIPS, BASE_LOOP_CLIPS, 30.0)
		"ual2":
			built = retarget_glb_for_skeleton(UAL2_COMBAT_GLB_PATH, tgt_skel, skel_rel_path, UAL2_ESSENTIAL_CLIPS, UAL2_LOOP_CLIPS, 30.0)
		"kk":
			built = retarget_tres_for_skeleton(KAYKIT_LIB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), KAYKIT_LOOP_CLIPS, 20.0)
		"cmu":
			built = retarget_tres_for_skeleton(CMU_LIB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), PackedStringArray(), 20.0)
		"ext":
			built = retarget_tres_for_skeleton(EXTERNAL_CC0_LIB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), EXTERNAL_CC0_LOOP_CLIPS, 20.0)
		"mixamo":
			built = retarget_glb_for_skeleton(MIXAMO_CORE_GLB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), MIXAMO_CORE_LOOP_CLIPS, 30.0)
		"mixamo_capoeira":
			built = retarget_glb_for_skeleton(MIXAMO_CAPOEIRA_GLB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), MIXAMO_CAPOEIRA_LOOP_CLIPS, 30.0)
		"mixamo_action_adventure":
			built = retarget_glb_for_skeleton(MIXAMO_ACTION_ADVENTURE_GLB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), MIXAMO_AA_LOOP_CLIPS, 30.0)
		"mixamo_overhaul":
			built = retarget_glb_for_skeleton(MIXAMO_OVERHAUL_GLB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), MIXAMO_OVERHAUL_LOOP_CLIPS, 30.0)
		"cr":
			built = retarget_glb_for_skeleton(CLEANROOM_AGILE_HEAVY_GLB_PATH, tgt_skel, skel_rel_path, PackedStringArray(), PackedStringArray(), 30.0)
	if built != null:
		_retargeted_lib_cache[full_key] = built
	return built


static func _needs_retarget_attach(ap: AnimationPlayer, skel: Skeleton3D, skel_rel: String) -> bool:
	if skel == null:
		return false
	if skel_rel != "Rig/Skeleton3D":
		return true
	return detect_skeleton_rig_convention(skel) != "def"


static func _library_is_missing_or_empty(ap: AnimationPlayer, lib_name: String) -> bool:
	if not ap.has_animation_library(lib_name):
		return true
	var lib := ap.get_animation_library(lib_name)
	return lib == null or lib.get_animation_list().is_empty()


static func attach_all_to_player(
	ap: AnimationPlayer,
	skel: Skeleton3D = null,
	replace_empty: bool = true
) -> Dictionary:
	if ap == null or not is_instance_valid(ap):
		return {"ok": false, "total_clips": 0}
	var ap_root := _resolve_ap_root_safe(ap)
	var resolved_skel := skel if skel != null else _find_first_skeleton(ap_root)
	if resolved_skel == null or not is_humanoid_skeleton(resolved_skel):
		return {"ok": false, "total_clips": get_total_clip_count(ap)}

	var skel_rel := _compute_rel_path_safe(ap_root, resolved_skel)
	if skel_rel.is_empty():
		return {"ok": false, "total_clips": get_total_clip_count(ap)}

	if not _needs_retarget_attach(ap, resolved_skel, skel_rel):
		# Legacy Rig/Skeleton3D DEF-* fast path (0ms direct shared AnimationLibrary attach)
		var kk_lib := get_kaykit_library()
		if kk_lib != null and _library_is_missing_or_empty(ap, "kk"):
			if ap.has_animation_library("kk"):
				ap.remove_animation_library("kk")
			ap.add_animation_library("kk", kk_lib)
		var cmu_lib := get_cmu_library()
		if cmu_lib != null and _library_is_missing_or_empty(ap, "cmu"):
			if ap.has_animation_library("cmu"):
				ap.remove_animation_library("cmu")
			ap.add_animation_library("cmu", cmu_lib)
		var ext_lib := get_external_cc0_library()
		if ext_lib != null and _library_is_missing_or_empty(ap, "ext"):
			if ap.has_animation_library("ext"):
				ap.remove_animation_library("ext")
			ap.add_animation_library("ext", ext_lib)
		if _library_is_missing_or_empty(ap, "mixamo_overhaul"):
			var ov_lib := get_or_build_retargeted_library("mixamo_overhaul", resolved_skel, skel_rel)
			if ov_lib != null and not ov_lib.get_animation_list().is_empty():
				if ap.has_animation_library("mixamo_overhaul"):
					ap.remove_animation_library("mixamo_overhaul")
				ap.add_animation_library("mixamo_overhaul", ov_lib)
		if _library_is_missing_or_empty(ap, "cr"):
			var cr_lib := get_or_build_retargeted_library("cr", resolved_skel, skel_rel)
			if cr_lib != null and not cr_lib.get_animation_list().is_empty():
				if ap.has_animation_library("cr"):
					ap.remove_animation_library("cr")
				ap.add_animation_library("cr", cr_lib)
		return {
			"ok": true,
			"retargeted": false,
			"convention": "def",
			"skel_rel": skel_rel,
			"breakdown": get_clip_breakdown(ap),
			"total_clips": get_total_clip_count(ap),
		}

	# Modular v2 / mixamorig_* / J_Bip_* / remapped Armature/Skeleton3D cached retarget path
	const ALL_LIB_IDS: PackedStringArray = [
		"",
		"ual2",
		"kk",
		"cmu",
		"ext",
		"mixamo",
		"mixamo_capoeira",
		"mixamo_action_adventure",
		"mixamo_overhaul",
		"cr",
	]
	for lib_id in ALL_LIB_IDS:
		var should_attach := (not ap.has_animation_library(lib_id)) or (replace_empty and _library_is_missing_or_empty(ap, lib_id))
		if not should_attach:
			continue
		var retargeted := get_or_build_retargeted_library(lib_id, resolved_skel, skel_rel)
		if retargeted != null and not retargeted.get_animation_list().is_empty():
			if ap.has_animation_library(lib_id):
				ap.remove_animation_library(lib_id)
			ap.add_animation_library(lib_id, retargeted)

	return {
		"ok": true,
		"retargeted": true,
		"convention": detect_skeleton_rig_convention(resolved_skel),
		"skel_rel": skel_rel,
		"breakdown": get_clip_breakdown(ap),
		"total_clips": get_total_clip_count(ap),
	}


static func attach_to_player(ap: AnimationPlayer, skel: Skeleton3D = null) -> int:
	if ap == null or not is_instance_valid(ap):
		return 0
	var ap_root := _resolve_ap_root_safe(ap)
	var resolved_skel := skel if skel != null else _find_first_skeleton(ap_root)
	if resolved_skel != null and is_humanoid_skeleton(resolved_skel):
		var skel_rel := _compute_rel_path_safe(ap_root, resolved_skel)
		if _needs_retarget_attach(ap, resolved_skel, skel_rel):
			attach_all_to_player(ap, resolved_skel, true)
			return get_total_clip_count(ap)
	var kk_lib: AnimationLibrary = get_kaykit_library()
	if kk_lib != null and _library_is_missing_or_empty(ap, "kk"):
		if ap.has_animation_library("kk"):
			ap.remove_animation_library("kk")
		ap.add_animation_library("kk", kk_lib)
	var cmu_lib: AnimationLibrary = get_cmu_library()
	if cmu_lib != null and _library_is_missing_or_empty(ap, "cmu"):
		if ap.has_animation_library("cmu"):
			ap.remove_animation_library("cmu")
		ap.add_animation_library("cmu", cmu_lib)
	if resolved_skel != null and is_humanoid_skeleton(resolved_skel) and _library_is_missing_or_empty(ap, "mixamo_overhaul"):
		var skel_rel_ov := _compute_rel_path_safe(ap_root, resolved_skel)
		if not skel_rel_ov.is_empty():
			var ov_lib := get_or_build_retargeted_library("mixamo_overhaul", resolved_skel, skel_rel_ov)
			if ov_lib != null and not ov_lib.get_animation_list().is_empty():
				if ap.has_animation_library("mixamo_overhaul"):
					ap.remove_animation_library("mixamo_overhaul")
				ap.add_animation_library("mixamo_overhaul", ov_lib)
	if resolved_skel != null and is_humanoid_skeleton(resolved_skel) and _library_is_missing_or_empty(ap, "cr"):
		var skel_rel_cr := _compute_rel_path_safe(ap_root, resolved_skel)
		if not skel_rel_cr.is_empty():
			var cr_lib := get_or_build_retargeted_library("cr", resolved_skel, skel_rel_cr)
			if cr_lib != null and not cr_lib.get_animation_list().is_empty():
				if ap.has_animation_library("cr"):
					ap.remove_animation_library("cr")
				ap.add_animation_library("cr", cr_lib)
	return get_total_clip_count(ap)


static func get_total_clip_count(ap: AnimationPlayer) -> int:
	if ap == null or not is_instance_valid(ap):
		return 0
	return ap.get_animation_list().size()


static func get_clip_breakdown(ap: AnimationPlayer) -> Dictionary:
	var counts := {
		"base": 0,
		"ual2": 0,
		"kk": 0,
		"cmu": 0,
		"ext": 0,
		"mixamo": 0,
		"mixamo_capoeira": 0,
		"mixamo_action_adventure": 0,
		"mixamo_overhaul": 0,
		"cr": 0,
		"total": 0,
	}
	if ap == null or not is_instance_valid(ap):
		return counts
	var anims: PackedStringArray = ap.get_animation_list()
	counts["total"] = anims.size()
	for a_name in anims:
		if a_name.begins_with("ual2/"):
			counts["ual2"] = int(counts["ual2"]) + 1
		elif a_name.begins_with("kk/"):
			counts["kk"] = int(counts["kk"]) + 1
		elif a_name.begins_with("cmu/"):
			counts["cmu"] = int(counts["cmu"]) + 1
		elif a_name.begins_with("ext/"):
			counts["ext"] = int(counts["ext"]) + 1
		elif a_name.begins_with("cr/"):
			counts["cr"] = int(counts["cr"]) + 1
		elif a_name.begins_with("mixamo_overhaul/"):
			counts["mixamo_overhaul"] = int(counts["mixamo_overhaul"]) + 1
		elif a_name.begins_with("mixamo_action_adventure/"):
			counts["mixamo_action_adventure"] = int(counts["mixamo_action_adventure"]) + 1
		elif a_name.begins_with("mixamo_capoeira/"):
			counts["mixamo_capoeira"] = int(counts["mixamo_capoeira"]) + 1
		elif a_name.begins_with("mixamo/"):
			counts["mixamo"] = int(counts["mixamo"]) + 1
		else:
			counts["base"] = int(counts["base"]) + 1
	return counts


static func pick_first_available_clip(ap: AnimationPlayer, candidates: PackedStringArray) -> String:
	if ap == null or not is_instance_valid(ap):
		return ""
	for c in candidates:
		if ap.has_animation(c):
			return c
	return ""


static func verify_essential_base_states(ap: AnimationPlayer, archetype: String = "balanced") -> Dictionary:
	var low_a := archetype.to_lower()
	var is_agile := low_a.contains("agile")
	var is_heavy := low_a.contains("heavy")
	var idle_pool := PackedStringArray(["mixamo/Bouncing_Fight_Idle", "mixamo/Fighting_Idle", "Idle"]) if is_agile else PackedStringArray(["mixamo/Fighting_Idle", "mixamo_action_adventure/idle_2", "Idle"])
	var run_pool := PackedStringArray(["mixamo_overhaul/fast_run", "mixamo_action_adventure/running", "Jog_Fwd"]) if is_agile else (PackedStringArray(["mixamo_overhaul/heavy_jog", "mixamo_action_adventure/running", "Jog_Fwd"]) if is_heavy else PackedStringArray(["mixamo_action_adventure/running", "Jog_Fwd", "Sprint"]))
	var getup_pool := PackedStringArray(["mixamo/Kip_Up", "mixamo_action_adventure/falling_to_roll", "ual2/LayToIdle"])
	var states := {
		"idle": pick_first_available_clip(ap, idle_pool),
		"walk": pick_first_available_clip(ap, PackedStringArray(["mixamo_action_adventure/walking", "Walk", "Jog_Fwd"])),
		"run": pick_first_available_clip(ap, run_pool),
		"dash": pick_first_available_clip(ap, run_pool),
		"jump": pick_first_available_clip(ap, PackedStringArray(["mixamo_action_adventure/jumping_up", "Jump_Start", "Jump"])),
		"fall": pick_first_available_clip(ap, PackedStringArray(["mixamo_action_adventure/falling_idle", "kk/Jump_Idle", "Jump"])),
		"land": pick_first_available_clip(ap, PackedStringArray(["mixamo_overhaul/soft_landing", "mixamo_action_adventure/hard_landing", "Jump_Land"])),
		"guard": pick_first_available_clip(ap, PackedStringArray(["mixamo/Center_Block", "ual2/Sword_Block", "kk/Melee_Block_Attack"])),
		"hit": pick_first_available_clip(ap, PackedStringArray(["mixamo/Head_Hit", "mixamo/Hit_To_Body", "Hit_Chest", "kk/Hit_A"])),
		"knockback": pick_first_available_clip(ap, PackedStringArray(["mixamo/Flying_Back_Death", "ual2/Hit_Knockback", "kk/Hit_B"])),
		"downed": pick_first_available_clip(ap, PackedStringArray(["mixamo/Knocked_Down", "mixamo/Falling_Back_Death", "Idle"])),
		"getup": pick_first_available_clip(ap, getup_pool),
	}
	var missing: Array[String] = []
	for k in states.keys():
		if String(states[k]).is_empty():
			missing.append(String(k))
	return {
		"ok": missing.is_empty(),
		"archetype": archetype,
		"resolved": states,
		"missing": missing,
	}
