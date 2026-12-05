class_name EmoteAnimator
extends RefCounted

## HeroCraft (by BioForge) Universal 3-Body & 19-Mercenary Victory/Taunt Emote Animator.
## Drives procedural full-body bone poses for all 13 Victory/Taunt emotes across:
##   - body_agile (날렵이), body_balanced (평범이), body_heavy (뚱이)
##   - All 19 mercenary GLB Skeleton3D rigs AND primitive fallback rigs
## Plus Grade-A WebGL2-safe (gl_compatibility) 3D geometric VFX props with zero blurry spheres.

const EMOTE_CATALOG := preload("res://scripts/emote_gacha_catalog.gd")
const RIG_BUILDER := preload("res://scripts/rig/rig_mesh_builder.gd")

const EMOTE_VFX_NODE_NAME := "EmoteVfxRoot"

enum BoneSlot {
	HIPS = 0,
	SPINE1,
	SPINE2,
	SPINE3,
	NECK,
	HEAD,
	SHOULDER_L,
	UARM_L,
	FARM_L,
	HAND_L,
	SHOULDER_R,
	UARM_R,
	FARM_R,
	HAND_R,
	THIGH_L,
	SHIN_L,
	FOOT_L,
	THIGH_R,
	SHIN_R,
	FOOT_R,
	COUNT,
}

const BONE_CANDIDATES := [
	["DEF-hips", "mixamorig_Hips", "mixamorig:Hips", "Hips", "J_Bip_C_Hips", "hips"],
	["DEF-spine.001", "mixamorig_Spine", "mixamorig:Spine", "Spine", "J_Bip_C_Spine", "spine.001"],
	["DEF-spine.002", "mixamorig_Spine1", "mixamorig:Spine1", "Chest", "J_Bip_C_Chest", "spine.002"],
	["DEF-spine.003", "mixamorig_Spine2", "mixamorig:Spine2", "UpperChest", "J_Bip_C_UpperChest", "spine.003"],
	["DEF-neck", "mixamorig_Neck", "mixamorig:Neck", "Neck", "J_Bip_C_Neck", "neck"],
	["DEF-head", "mixamorig_Head", "mixamorig:Head", "Head", "J_Bip_C_Head", "head"],
	["DEF-shoulder.L", "mixamorig_LeftShoulder", "mixamorig:LeftShoulder", "LeftShoulder", "J_Bip_L_Shoulder", "shoulder.L"],
	["DEF-upper_arm.L", "mixamorig_LeftArm", "mixamorig:LeftArm", "LeftUpperArm", "J_Bip_L_UpperArm", "upper_arm.L"],
	["DEF-forearm.L", "mixamorig_LeftForeArm", "mixamorig:LeftForeArm", "LeftLowerArm", "J_Bip_L_LowerArm", "forearm.L"],
	["DEF-hand.L", "mixamorig_LeftHand", "mixamorig:LeftHand", "LeftHand", "J_Bip_L_Hand", "hand.L"],
	["DEF-shoulder.R", "mixamorig_RightShoulder", "mixamorig:RightShoulder", "RightShoulder", "J_Bip_R_Shoulder", "shoulder.R"],
	["DEF-upper_arm.R", "mixamorig_RightArm", "mixamorig:RightArm", "RightUpperArm", "J_Bip_R_UpperArm", "upper_arm.R"],
	["DEF-forearm.R", "mixamorig_RightForeArm", "mixamorig:RightForeArm", "RightLowerArm", "J_Bip_R_LowerArm", "forearm.R"],
	["DEF-hand.R", "mixamorig_RightHand", "mixamorig:RightHand", "RightHand", "J_Bip_R_Hand", "hand.R"],
	["DEF-thigh.L", "mixamorig_LeftUpLeg", "mixamorig:LeftUpLeg", "LeftUpperLeg", "J_Bip_L_UpperLeg", "thigh.L"],
	["DEF-shin.L", "mixamorig_LeftLeg", "mixamorig:LeftLeg", "LeftLowerLeg", "J_Bip_L_LowerLeg", "shin.L"],
	["DEF-foot.L", "mixamorig_LeftFoot", "mixamorig:LeftFoot", "LeftFoot", "J_Bip_L_Foot", "foot.L"],
	["DEF-thigh.R", "mixamorig_RightUpLeg", "mixamorig:RightUpLeg", "RightUpperLeg", "J_Bip_R_UpperLeg", "thigh.R"],
	["DEF-shin.R", "mixamorig_RightLeg", "mixamorig:RightLeg", "RightLowerLeg", "J_Bip_R_LowerLeg", "shin.R"],
	["DEF-foot.R", "mixamorig_RightFoot", "mixamorig:RightFoot", "RightFoot", "J_Bip_R_Foot", "foot.R"],
]

# Static caches (zero per-frame mesh/material rebuilds, WebGL2 safe)
static var _skel_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func get_supported_emote_ids() -> PackedStringArray:
	return EMOTE_CATALOG.get_emote_ids()


static func is_supported_emote(emote_id: String) -> bool:
	return EMOTE_CATALOG.has_emote(emote_id)


static func cleanup_caches() -> void:
	_skel_cache.clear()
	_mesh_cache.clear()
	_mat_cache.clear()


# ==============================================================================
# PUBLIC POSE API (GLB Skeleton3D + Primitive Fallback + 3-Body Clearance)
# ==============================================================================

static func reset_emote_pose(rig: Node3D) -> void:
	if rig == null or not is_instance_valid(rig):
		return
	var body_pivot: Node3D = rig.get("body_pivot") as Node3D
	if body_pivot != null and is_instance_valid(body_pivot):
		body_pivot.position = Vector3.ZERO
		body_pivot.rotation = Vector3.ZERO
		body_pivot.scale = Vector3.ONE
	var skel: Skeleton3D = _resolve_skeleton(rig)
	if skel != null and is_instance_valid(skel):
		var cache: Dictionary = _get_or_bind_skeleton_cache(skel)
		var b_idx: PackedInt32Array = cache["bone_idx"]
		var l_rot: Array = cache["local_rest_rot"]
		var l_pos: Array = cache["local_rest_pos"]
		for slot in BoneSlot.COUNT:
			var bi: int = b_idx[slot]
			if bi >= 0:
				skel.set_bone_pose_rotation(bi, l_rot[slot] as Quaternion)
				if slot == BoneSlot.HIPS:
					skel.set_bone_pose_position(bi, l_pos[slot] as Vector3)
	if rig.has_method("_apply_custom_proportions_to_skeleton"):
		rig.call("_apply_custom_proportions_to_skeleton")
	if rig.has_method("_sync_bone_attachments"):
		rig.call("_sync_bone_attachments")


static func apply_emote_pose(
	rig: Node3D,
	emote_id: String,
	elapsed: float,
	delta: float = 0.016,
	body_id: String = ""
) -> Dictionary:
	if rig == null or not is_instance_valid(rig):
		return {"ok": false, "reason": "invalid_rig", "emote_id": emote_id}

	var clean_id := emote_id.strip_edges()
	var info := EMOTE_CATALOG.get_emote(clean_id)
	if info.is_empty():
		clean_id = "emote_dust_shoulder"
		info = EMOTE_CATALOG.get_emote(clean_id)

	var resolved_body := body_id.strip_edges()
	if resolved_body == "":
		var rig_bm: Variant = rig.get("_body_morph_id")
		resolved_body = str(rig_bm) if rig_bm != null and str(rig_bm) != "" else "body_balanced"

	var dur := maxf(0.5, float(info.get("duration", 2.4)))
	var safe_t := maxf(0.0, elapsed)
	var cycle_t := fposmod(safe_t, dur) / dur

	# Body-specific clearance & kinetic weight adaptation
	var arm_pad := 0.24 if resolved_body == "body_heavy" else (-0.04 if resolved_body == "body_agile" else 0.0)
	var hop_mult := 0.82 if resolved_body == "body_heavy" else (1.14 if resolved_body == "body_agile" else 1.0)
	var sway_mult := 0.86 if resolved_body == "body_heavy" else (1.10 if resolved_body == "body_agile" else 1.0)

	var pose := _compute_emote_pose(clean_id, safe_t, cycle_t, arm_pad, hop_mult, sway_mult)

	var body_pivot: Node3D = rig.get("body_pivot") as Node3D
	var body_pos: Vector3 = pose["body_pos"]
	var body_rot: Vector3 = pose["body_rot"]
	var body_scale: Vector3 = pose["body_scale"]

	if body_pivot != null and is_instance_valid(body_pivot):
		var blend := 1.0 if delta <= 0.0001 else clampf(delta * 18.0, 0.28, 1.0)
		if bool(pose.get("snap_body", false)):
			body_pivot.position = body_pos
			body_pivot.rotation = body_rot
			body_pivot.scale = body_scale
		else:
			body_pivot.position = body_pivot.position.lerp(body_pos, blend)
			body_pivot.rotation = body_pivot.rotation.lerp(body_rot, blend)
			body_pivot.scale = body_pivot.scale.lerp(body_scale, blend)

	var skel: Skeleton3D = _resolve_skeleton(rig)
	if skel != null and is_instance_valid(skel):
		_apply_pose_to_skeleton(skel, pose)
	else:
		_apply_pose_to_primitive_rig(rig, pose)

	if rig.has_method("_apply_custom_proportions_to_skeleton"):
		rig.call("_apply_custom_proportions_to_skeleton")
	if rig.has_method("_sync_bone_attachments"):
		rig.call("_sync_bone_attachments")

	return {
		"ok": true,
		"emote_id": clean_id,
		"body_id": resolved_body,
		"elapsed": safe_t,
		"cycle_t": cycle_t,
		"body_pos": body_pos,
		"body_rot": body_rot,
		"body_scale": body_scale,
		"vfx_style": str(info.get("vfx_style", "none")),
		"camera_zoom": bool(info.get("camera_zoom", false)),
		"sfx": str(info.get("sfx", "emote_taunt_spark")),
	}


# ==============================================================================
# 13-EMOTE FULL-BODY PROCEDURAL CHOREOGRAPHY
# Model space: +X = Left, +Y = Up, +Z = Forward
# ==============================================================================

static func _make_neutral_pose() -> Dictionary:
	return {
		"body_pos": Vector3.ZERO,
		"body_rot": Vector3.ZERO,
		"body_scale": Vector3.ONE,
		"snap_body": false,
		"hips_y": 0.0,
		"hips": Vector3.ZERO,
		"spine": Vector3.ZERO,
		"head": Vector3.ZERO,
		"sh_l": Vector3.ZERO,
		"ua_l": Vector3(0.0, -0.15, -1.16),
		"fa_l": Vector3(0.0, -0.24, 0.0),
		"hand_l": Vector3.ZERO,
		"sh_r": Vector3.ZERO,
		"ua_r": Vector3(0.0, 0.15, 1.16),
		"fa_r": Vector3(0.0, 0.24, 0.0),
		"hand_r": Vector3.ZERO,
		"th_l": Vector3(-0.06, 0.0, 0.08),
		"sn_l": Vector3(0.12, 0.0, 0.0),
		"ft_l": Vector3(-0.06, 0.0, 0.0),
		"th_r": Vector3(-0.06, 0.0, -0.08),
		"sn_r": Vector3(0.12, 0.0, 0.0),
		"ft_r": Vector3(-0.06, 0.0, 0.0),
	}


static func _compute_emote_pose(
	emote_id: String,
	t: float,
	u: float,
	arm_pad: float,
	hop_mult: float,
	sway_mult: float
) -> Dictionary:
	var p := _make_neutral_pose()

	match emote_id:
		"emote_dust_shoulder":
			# Confident hip-pop stance: right hand flicks dust off left shoulder twice, then left hand flicks right shoulder!
			var nod := sin(t * 5.2) * 0.12
			p["body_pos"] = Vector3(0.0, -0.02 + absf(sin(t * 2.6)) * 0.015, 0.0)
			p["body_rot"] = Vector3(0.0, 0.22 * sway_mult, 0.0)
			p["hips"] = Vector3(0.0, -0.14, 0.08 * sway_mult)
			p["spine"] = Vector3(-0.08, 0.10, -0.06 * sway_mult)
			p["head"] = Vector3(-0.08 + nod, -0.18, 0.12 * sin(t * 2.8))
			if u < 0.56:
				# Right hand brushes left shoulder twice
				var flick := sin(u / 0.56 * TAU * 2.0)
				p["ua_r"] = Vector3(0.0, 1.24 - arm_pad * 0.5, 0.34 - flick * 0.18)
				p["fa_r"] = Vector3(0.0, 1.72 + flick * 0.30, 0.0)
				p["hand_r"] = Vector3(0.0, 0.0, flick * 0.45)
				# Left hand casually resting on hip
				p["ua_l"] = Vector3(0.0, -0.22, -0.82 - arm_pad * 0.2)
				p["fa_l"] = Vector3(0.0, -1.52, 0.0)
			else:
				# Left hand brushes right shoulder smoothly
				var u2 := (u - 0.56) / 0.44
				var flick2 := sin(u2 * TAU * 1.5)
				p["ua_l"] = Vector3(0.0, -1.24 + arm_pad * 0.5, -0.34 + flick2 * 0.18)
				p["fa_l"] = Vector3(0.0, -1.72 - flick2 * 0.30, 0.0)
				p["hand_l"] = Vector3(0.0, 0.0, -flick2 * 0.45)
				p["ua_r"] = Vector3(0.0, 0.22, 0.82 + arm_pad * 0.2)
				p["fa_r"] = Vector3(0.0, 1.52, 0.0)
			p["th_l"] = Vector3(-0.12, 0.0, 0.12)
			p["sn_l"] = Vector3(0.22, 0.0, 0.0)
			p["th_r"] = Vector3(0.06, 0.0, -0.10)
			p["sn_r"] = Vector3(0.10, 0.0, 0.0)

		"emote_yawn_stretch":
			# Phase 1: Bored hand-over-mouth yawn -> Phase 2: Huge overhead arms stretch -> Phase 3: Relaxed slouch
			if u < 0.42:
				var yw := sin((u / 0.42) * PI)
				p["body_pos"] = Vector3(0.0, -0.03 * yw, 0.0)
				p["body_scale"] = Vector3(1.0 + 0.03 * yw, 1.0 + 0.04 * yw, 1.0 + 0.03 * yw)
				p["spine"] = Vector3(-0.14 * yw, 0.0, 0.06 * yw)
				p["head"] = Vector3(-0.26 * yw, 0.08 * yw, 0.12 * yw)
				p["ua_r"] = Vector3(0.0, 1.02 - arm_pad * 0.35, -0.18)
				p["fa_r"] = Vector3(0.0, 1.98, 0.0)
				p["ua_l"] = Vector3(0.0, -0.18, -1.06)
				p["fa_l"] = Vector3(0.0, -0.35, 0.0)
			elif u < 0.84:
				var st := sin(((u - 0.42) / 0.42) * PI)
				p["body_pos"] = Vector3(0.0, 0.06 * st * hop_mult, 0.0)
				p["body_scale"] = Vector3(1.0 - 0.04 * st, 1.0 + 0.09 * st, 1.0 - 0.04 * st)
				p["spine"] = Vector3(-0.30 * st, 0.0, sin(t * 3.0) * 0.08 * st)
				p["head"] = Vector3(-0.22 * st, 0.0, 0.0)
				p["ua_r"] = Vector3(0.0, 0.20, lerpf(0.65, -1.48, st))
				p["fa_r"] = Vector3(0.0, lerpf(0.85, 0.26, st), 0.0)
				p["ua_l"] = Vector3(0.0, -0.20, lerpf(-0.65, 1.48, st))
				p["fa_l"] = Vector3(0.0, lerpf(-0.85, -0.26, st), 0.0)
				p["th_l"] = Vector3(0.04, 0.0, 0.10)
				p["th_r"] = Vector3(0.04, 0.0, -0.10)
				p["sn_l"] = Vector3(0.04, 0.0, 0.0)
				p["sn_r"] = Vector3(0.04, 0.0, 0.0)
			else:
				var relax := (u - 0.84) / 0.16
				p["spine"] = Vector3(0.08 * sin(relax * PI), 0.0, 0.0)
				p["head"] = Vector3(0.08 * sin(relax * PI), 0.0, 0.0)

		"emote_slow_clap":
			# Condescending 3-beat mocking slow clap ("짝... 짝... 짝!") + smug head nod
			var clap_phase := fposmod(u * 3.0, 1.0)
			var clap_hit := pow(maxf(0.0, 1.0 - absf(clap_phase - 0.35) * 4.5), 1.6)
			var open_amt := 1.0 - clap_hit
			p["body_pos"] = Vector3(0.0, -0.02 - 0.015 * clap_hit, 0.0)
			p["hips"] = Vector3(0.04, 0.10 * sway_mult, 0.06)
			p["spine"] = Vector3(0.10 + 0.04 * clap_hit, -0.08 * sway_mult, 0.0)
			p["head"] = Vector3(0.06 + 0.18 * clap_hit, 0.0, 0.10 * sin(t * 2.2))
			var arm_spread := 0.24 * open_amt + arm_pad * 0.28
			p["ua_r"] = Vector3(0.0, 1.18 - arm_spread, 0.56)
			p["fa_r"] = Vector3(0.0, 1.22 + 0.38 * clap_hit, 0.0)
			p["ua_l"] = Vector3(0.0, -1.18 + arm_spread, -0.56)
			p["fa_l"] = Vector3(0.0, -1.22 - 0.38 * clap_hit, 0.0)
			p["th_l"] = Vector3(-0.12, 0.0, 0.12)
			p["sn_l"] = Vector3(0.24, 0.0, 0.0)
			p["th_r"] = Vector3(-0.08, 0.0, -0.12)
			p["sn_r"] = Vector3(0.18, 0.0, 0.0)

		"emote_come_on_finger":
			# Sideways cocky martial stance, left hand on hip, right arm beckoning opponent inward!
			var beckon := sin(t * 11.0)
			p["body_pos"] = Vector3(0.0, -0.02 + absf(sin(t * 3.6)) * 0.015, 0.0)
			p["body_rot"] = Vector3(0.0, -0.36, 0.0)
			p["hips"] = Vector3(0.02, -0.18, 0.0)
			p["spine"] = Vector3(-0.06, 0.28, -0.05)
			p["head"] = Vector3(-0.10 + beckon * 0.05, 0.18, 0.14)
			p["ua_r"] = Vector3(0.0, 1.05, 0.10)
			p["fa_r"] = Vector3(0.0, 0.62 + maxf(0.0, beckon) * 0.58, 0.0)
			p["hand_r"] = Vector3(-0.35 - maxf(0.0, beckon) * 0.45, 0.0, 0.0)
			p["ua_l"] = Vector3(0.0, -0.20, -0.78 - arm_pad * 0.2)
			p["fa_l"] = Vector3(0.0, -1.58, 0.0)
			p["th_l"] = Vector3(-0.18, 0.0, 0.16)
			p["sn_l"] = Vector3(0.32, 0.0, 0.0)
			p["th_r"] = Vector3(0.12, 0.0, -0.14)
			p["sn_r"] = Vector3(0.18, 0.0, 0.0)

		"emote_arms_crossed_no":
			# Wide stoic stance, arms folded tightly across chest, slow patronizing head-shake
			var shake := sin(t * 5.2) * 0.44
			p["body_pos"] = Vector3(0.0, -0.01, 0.0)
			p["hips"] = Vector3(-0.04, 0.0, 0.0)
			p["spine"] = Vector3(-0.12, 0.0, 0.0)
			p["head"] = Vector3(-0.08, shake, -shake * 0.18)
			var cross_y := 1.24 - arm_pad * 0.55
			p["ua_r"] = Vector3(0.0, cross_y, 0.72)
			p["fa_r"] = Vector3(0.0, 1.88, 0.0)
			p["ua_l"] = Vector3(0.0, -cross_y, -0.72)
			p["fa_l"] = Vector3(0.0, -1.88, 0.0)
			p["th_l"] = Vector3(-0.08, 0.0, 0.16)
			p["sn_l"] = Vector3(0.14, 0.0, 0.0)
			p["th_r"] = Vector3(-0.08, 0.0, -0.16)
			p["sn_r"] = Vector3(0.14, 0.0, 0.0)

		"emote_backflip_pose":
			# Spring crouch -> 360 backward airborne flip -> 3-point hero landing -> upright fist pump!
			p["snap_body"] = true
			if u < 0.20:
				var cu := u / 0.20
				p["body_pos"] = Vector3(0.0, -0.16 * cu, 0.0)
				p["body_scale"] = Vector3(1.0 + 0.08 * cu, 1.0 - 0.12 * cu, 1.0 + 0.08 * cu)
				p["spine"] = Vector3(0.38 * cu, 0.0, 0.0)
				p["ua_r"] = Vector3(0.0, -0.58 * cu, 0.95)
				p["ua_l"] = Vector3(0.0, 0.58 * cu, -0.95)
				p["th_l"] = Vector3(-0.72 * cu, 0.0, 0.12)
				p["sn_l"] = Vector3(1.28 * cu, 0.0, 0.0)
				p["th_r"] = Vector3(-0.72 * cu, 0.0, -0.12)
				p["sn_r"] = Vector3(1.28 * cu, 0.0, 0.0)
			elif u < 0.62:
				var fu := (u - 0.20) / 0.42
				var arc := sin(fu * PI)
				p["body_pos"] = Vector3(0.0, arc * 1.28 * hop_mult, -sin(fu * PI) * 0.12)
				p["body_rot"] = Vector3(-fu * TAU, 0.0, 0.0)
				p["body_scale"] = Vector3(0.95, 1.06, 0.95)
				p["spine"] = Vector3(-0.24, 0.0, 0.0)
				p["ua_r"] = Vector3(0.0, 0.72, 0.45)
				p["fa_r"] = Vector3(0.0, 1.55, 0.0)
				p["ua_l"] = Vector3(0.0, -0.72, -0.45)
				p["fa_l"] = Vector3(0.0, -1.55, 0.0)
				p["th_l"] = Vector3(-1.18, 0.0, 0.14)
				p["sn_l"] = Vector3(1.78, 0.0, 0.0)
				p["th_r"] = Vector3(-1.18, 0.0, -0.14)
				p["sn_r"] = Vector3(1.78, 0.0, 0.0)
			elif u < 0.78:
				var lu := (u - 0.62) / 0.16
				var land_d := 1.0 - lu
				p["body_pos"] = Vector3(0.0, -0.22 * land_d, 0.0)
				p["body_scale"] = Vector3(1.0 + 0.10 * land_d, 1.0 - 0.12 * land_d, 1.0 + 0.10 * land_d)
				p["spine"] = Vector3(0.42 * land_d, -0.24 * land_d, 0.0)
				p["head"] = Vector3(-0.34 * land_d, 0.20 * land_d, 0.0)
				p["ua_r"] = Vector3(0.0, 0.95, 0.85)
				p["fa_r"] = Vector3(0.0, 0.25, 0.0)
				p["ua_l"] = Vector3(0.0, 0.65, -0.40)
				p["fa_l"] = Vector3(0.0, -0.45, 0.0)
				p["th_l"] = Vector3(-0.85 * land_d - 0.14, 0.0, 0.16)
				p["sn_l"] = Vector3(1.38 * land_d + 0.20, 0.0, 0.0)
				p["th_r"] = Vector3(0.24 * land_d, 0.0, -0.16)
				p["sn_r"] = Vector3(0.95 * land_d + 0.15, 0.0, 0.0)
			else:
				var pu := clampf((u - 0.78) / 0.14, 0.0, 1.0)
				p["body_pos"] = Vector3(0.0, 0.03 * pu, 0.0)
				p["body_rot"] = Vector3(0.0, 0.24 * pu, 0.0)
				p["spine"] = Vector3(-0.16 * pu, 0.18 * pu, 0.0)
				p["head"] = Vector3(-0.14 * pu, -0.22 * pu, 0.0)
				p["ua_r"] = Vector3(0.0, 0.35, lerpf(0.55, -1.48, pu))
				p["fa_r"] = Vector3(0.0, lerpf(0.85, 0.20, pu), 0.0)
				p["ua_l"] = Vector3(0.0, -0.24, -0.78 - arm_pad * 0.2)
				p["fa_l"] = Vector3(0.0, -1.55, 0.0)
				p["th_l"] = Vector3(-0.14, 0.0, 0.16)
				p["sn_l"] = Vector3(0.22, 0.0, 0.0)
				p["th_r"] = Vector3(0.08, 0.0, -0.14)
				p["sn_r"] = Vector3(0.14, 0.0, 0.0)

		"emote_shadow_boxing":
			# Rapid Left Jab -> Right Cross -> Left Hook -> Right Uppercut -> Cool Camera Point!
			if u < 0.62:
				var beat := u / 0.62 * 4.0
				var step := int(floor(beat)) % 4
				var local_p := sin(fposmod(beat, 1.0) * PI)
				var bounce := absf(sin(t * 10.5)) * 0.045 * hop_mult
				p["body_pos"] = Vector3(0.0, -0.04 + bounce, 0.04 * local_p)
				p["th_l"] = Vector3(-0.30, 0.0, 0.14)
				p["sn_l"] = Vector3(0.54, 0.0, 0.0)
				p["th_r"] = Vector3(0.16, 0.0, -0.14)
				p["sn_r"] = Vector3(0.32, 0.0, 0.0)
				# Guard default
				p["ua_l"] = Vector3(0.0, -0.92, -0.64)
				p["fa_l"] = Vector3(0.0, -1.78, 0.0)
				p["ua_r"] = Vector3(0.0, 0.92, 0.64)
				p["fa_r"] = Vector3(0.0, 1.78, 0.0)
				match step:
					0: # Left Jab
						p["spine"] = Vector3(0.10, -0.44 * local_p, 0.0)
						p["head"] = Vector3(-0.06, 0.42 * local_p, 0.0)
						p["ua_l"] = Vector3(0.0, -0.96, lerpf(-0.64, 0.18, local_p))
						p["fa_l"] = Vector3(0.0, lerpf(-1.78, -0.08, local_p), 0.0)
					1: # Right Cross
						p["spine"] = Vector3(0.12, 0.52 * local_p, 0.0)
						p["head"] = Vector3(-0.06, -0.48 * local_p, 0.0)
						p["ua_r"] = Vector3(0.0, 0.88, lerpf(0.64, -0.16, local_p))
						p["fa_r"] = Vector3(0.0, lerpf(1.78, 0.08, local_p), 0.0)
					2: # Left Hook
						p["spine"] = Vector3(0.10, -0.62 * local_p, 0.08 * local_p)
						p["head"] = Vector3(-0.06, 0.56 * local_p, 0.0)
						p["ua_l"] = Vector3(0.0, lerpf(-0.92, -1.42, local_p), 0.06)
						p["fa_l"] = Vector3(0.0, -1.38, 0.0)
					_: # Right Uppercut
						p["spine"] = Vector3(lerpf(0.18, -0.22, local_p), 0.46 * local_p, 0.0)
						p["head"] = Vector3(-0.08, -0.40 * local_p, 0.0)
						p["ua_r"] = Vector3(0.0, 0.72, lerpf(0.88, -1.24, local_p))
						p["fa_r"] = Vector3(0.0, lerpf(1.60, 0.35, local_p), 0.0)
			else:
				# Stop & Point straight at defeated opponent/camera ("다음 타자는 너다!")
				var hold_u := clampf((u - 0.62) / 0.14, 0.0, 1.0)
				p["body_pos"] = Vector3(0.0, -0.01, 0.02 * hold_u)
				p["body_rot"] = Vector3(0.0, 0.30 * hold_u, 0.0)
				p["spine"] = Vector3(-0.06 * hold_u, 0.24 * hold_u, 0.0)
				p["head"] = Vector3(-0.08 * hold_u, -0.48 * hold_u, 0.12 * hold_u)
				p["ua_r"] = Vector3(0.0, 0.92, -0.06)
				p["fa_r"] = Vector3(0.0, 0.05, 0.0)
				p["ua_l"] = Vector3(0.0, -0.20, -0.80 - arm_pad * 0.2)
				p["fa_l"] = Vector3(0.0, -1.55, 0.0)

		"emote_air_guitar_star":
			# Knee-slide rockstar shredding under single spotlight + passionate headbanging!
			if u < 0.84:
				var enter_u := clampf(u / 0.16, 0.0, 1.0)
				var strum := sin(t * 20.0)
				var headbang := sin(t * 11.5)
				p["body_pos"] = Vector3(0.0, -0.26 * enter_u, 0.16 * enter_u)
				p["body_rot"] = Vector3(-0.18 * enter_u, -0.18, 0.0)
				p["hips"] = Vector3(-0.16 * enter_u, 0.10, 0.0)
				p["spine"] = Vector3(-0.28 * enter_u + headbang * 0.08, -0.14, 0.08 * sin(t * 4.5))
				p["head"] = Vector3(-0.16 + headbang * 0.34, 0.12, 0.10 * sin(t * 5.0))
				# Left hand grips guitar neck extended out-front
				p["ua_l"] = Vector3(0.0, -1.04 + arm_pad * 0.25, -0.28)
				p["fa_l"] = Vector3(0.0, -0.62, 0.0)
				# Right arm aggressively windmilling/strumming across body
				p["ua_r"] = Vector3(0.0, 0.92 - arm_pad * 0.3, 0.62 + strum * 0.44)
				p["fa_r"] = Vector3(0.0, 1.44 + strum * 0.36, 0.0)
				# Kneeling slide legs
				p["th_l"] = Vector3(0.10 * enter_u, 0.0, 0.18)
				p["sn_l"] = Vector3(1.62 * enter_u, 0.0, 0.0)
				p["th_r"] = Vector3(0.10 * enter_u, 0.0, -0.18)
				p["sn_r"] = Vector3(1.62 * enter_u, 0.0, 0.0)
			else:
				# Rockstar finale leap & skyward power chord!
				var fin := (u - 0.84) / 0.16
				var pop := sin(fin * PI)
				p["body_pos"] = Vector3(0.0, pop * 0.32 * hop_mult, 0.0)
				p["spine"] = Vector3(-0.24, 0.0, 0.0)
				p["head"] = Vector3(-0.24, 0.0, 0.0)
				p["ua_r"] = Vector3(0.0, 0.24, -1.52)
				p["fa_r"] = Vector3(0.0, 0.10, 0.0)
				p["ua_l"] = Vector3(0.0, -0.58, 0.72)
				p["fa_l"] = Vector3(0.0, -0.45, 0.0)

		"emote_take_the_l":
			# CEO SEED #1: Take the L Step!
			# Right hand held crisply to forehead in L shape + alternating hop-kick left & right + neon L overhead!
			var step_phase := t * 3.1
			var s_val := sin(step_phase * PI) # alternates +1 (right kick) / -1 (left kick)
			var hop := absf(sin(step_phase * PI))
			var kick_r := maxf(0.0, s_val)
			var kick_l := maxf(0.0, -s_val)

			p["body_pos"] = Vector3(s_val * 0.09 * sway_mult, hop * 0.18 * hop_mult, 0.0)
			p["body_rot"] = Vector3(0.04 * hop, s_val * 0.14 * sway_mult, -s_val * 0.10 * sway_mult)
			p["body_scale"] = Vector3(1.0 - 0.04 * hop, 1.0 + 0.06 * hop, 1.0 - 0.04 * hop)

			p["hips"] = Vector3(-0.08, s_val * 0.16, -s_val * 0.14 * sway_mult)
			p["spine"] = Vector3(-0.10, -s_val * 0.14, s_val * 0.16 * sway_mult)
			p["head"] = Vector3(-0.10 + 0.06 * hop, -s_val * 0.12, -s_val * 0.18)

			# Right hand held crisply at forehead/temple in iconic L salute (leaving eyes 100% readable!)
			p["sh_r"] = Vector3(0.0, 0.14, -0.24)
			p["ua_r"] = Vector3(0.0, 0.84 - arm_pad * 0.30, -1.18)
			p["fa_r"] = Vector3(0.0, 1.66, -0.22)
			p["hand_r"] = Vector3(-0.18, 0.0, 0.28)

			# Left arm swings jauntily in sync with the hopping beat
			p["ua_l"] = Vector3(0.0, -0.22 + s_val * 0.45, -0.84 - arm_pad * 0.20 + hop * 0.22)
			p["fa_l"] = Vector3(0.0, -1.18 - 0.25 * hop, 0.0)

			# Alternating energetic front-side hop kicks!
			p["th_r"] = Vector3(lerpf(-0.16, -1.12, kick_r), -0.26 * kick_r, -0.14 - 0.42 * kick_r)
			p["sn_r"] = Vector3(lerpf(0.46, 0.10, kick_r), 0.0, 0.0)
			p["ft_r"] = Vector3(0.32 * kick_r - 0.16 * (1.0 - kick_r), 0.0, 0.0)

			p["th_l"] = Vector3(lerpf(-0.16, -1.12, kick_l), 0.26 * kick_l, 0.14 + 0.42 * kick_l)
			p["sn_l"] = Vector3(lerpf(0.46, 0.10, kick_l), 0.0, 0.0)
			p["ft_l"] = Vector3(0.32 * kick_l - 0.16 * (1.0 - kick_l), 0.0, 0.0)

		"emote_cream_cheese_honey":
			# CEO SEED #2: Cream Cheese Honey Sway!
			# Contagious viral double-time upper-body bounce + figure-8 hip sway + cute innocent cheek/sparkle hand choreography!
			var groove := t * 4.6
			var sway_x := sin(groove)
			var sway_y := cos(groove)
			var bounce := absf(sin(groove * 2.0))
			var beat_hi := maxf(0.0, sin(groove * 2.0))

			p["body_pos"] = Vector3(sway_x * 0.08 * sway_mult, -0.05 + bounce * 0.085 * hop_mult, 0.0)
			p["body_rot"] = Vector3(0.03 * bounce, sway_y * 0.16 * sway_mult, sway_x * 0.07 * sway_mult)
			p["body_scale"] = Vector3(1.0 + 0.03 * (1.0 - bounce), 1.0 + 0.04 * bounce, 1.0 + 0.03 * (1.0 - bounce))

			# Expressive counter-swaying hips & upper torso
			p["hips"] = Vector3(0.06 * (1.0 - bounce), sway_y * 0.24 * sway_mult, sway_x * 0.24 * sway_mult)
			p["spine"] = Vector3(-0.06 + 0.10 * bounce, -sway_y * 0.22 * sway_mult, -sway_x * 0.20 * sway_mult)
			p["head"] = Vector3(-0.08 + 0.10 * beat_hi, sway_x * 0.18, sway_x * 0.26)

			# Cute alternating hand waves & cheek-frame scoops!
			var r_lift := clampf(0.5 + sway_x * 0.5, 0.0, 1.0)
			var l_lift := 1.0 - r_lift
			p["ua_r"] = Vector3(0.0, 0.88 - arm_pad * 0.32 + r_lift * 0.28, lerpf(0.54, -0.36, r_lift) + beat_hi * 0.14)
			p["fa_r"] = Vector3(0.0, lerpf(1.22, 1.88, r_lift) - beat_hi * 0.24, 0.0)
			p["hand_r"] = Vector3(0.20 * sin(groove * 2.0), 0.0, 0.34 * sway_x)

			p["ua_l"] = Vector3(0.0, -0.88 + arm_pad * 0.32 - l_lift * 0.28, lerpf(-0.54, 0.36, l_lift) - beat_hi * 0.14)
			p["fa_l"] = Vector3(0.0, lerpf(-1.22, -1.88, l_lift) + beat_hi * 0.24, 0.0)
			p["hand_l"] = Vector3(-0.20 * sin(groove * 2.0), 0.0, 0.34 * sway_x)

			# Soft rhythmic knee bounce + alternating heel groove
			p["th_l"] = Vector3(-0.22 - 0.14 * (1.0 - bounce), 0.0, 0.14 + 0.06 * l_lift)
			p["sn_l"] = Vector3(0.42 + 0.24 * (1.0 - bounce), 0.0, 0.0)
			p["ft_l"] = Vector3(-0.18, 0.0, 0.0)
			p["th_r"] = Vector3(-0.22 - 0.14 * (1.0 - bounce), 0.0, -0.14 - 0.06 * r_lift)
			p["sn_r"] = Vector3(0.42 + 0.24 * (1.0 - bounce), 0.0, 0.0)
			p["ft_r"] = Vector3(-0.18, 0.0, 0.0)

		"emote_golden_crown_throne":
			# Sovereign Crown Descent -> Royal Ruler Pose ("왕관의 무게를 견뎌라!")
			if u < 0.38:
				var su := u / 0.38
				var open_e := sin(su * PI * 0.5)
				p["body_pos"] = Vector3(0.0, 0.03 * open_e, 0.0)
				p["spine"] = Vector3(-0.20 * open_e, 0.0, 0.0)
				p["head"] = Vector3(-0.24 * open_e, 0.0, 0.0)
				p["ua_r"] = Vector3(0.0, 0.22, lerpf(0.85, -0.88, open_e))
				p["fa_r"] = Vector3(0.0, lerpf(0.80, 0.28, open_e), 0.0)
				p["ua_l"] = Vector3(0.0, -0.22, lerpf(-0.85, 0.88, open_e))
				p["fa_l"] = Vector3(0.0, lerpf(-0.80, -0.28, open_e), 0.0)
			else:
				var ru := (u - 0.38) / 0.62
				var wave := sin(ru * TAU) * 0.26
				p["body_pos"] = Vector3(0.0, 0.02 + sin(t * 2.4) * 0.015, 0.0)
				p["body_rot"] = Vector3(0.0, 0.22, 0.0)
				p["hips"] = Vector3(-0.04, -0.12, 0.05)
				p["spine"] = Vector3(-0.18, 0.14, -0.04)
				p["head"] = Vector3(-0.18, -0.24, 0.06)
				# Left hand on hip, right hand regal dismissive wave
				p["ua_l"] = Vector3(0.0, -0.24, -0.78 - arm_pad * 0.22)
				p["fa_l"] = Vector3(0.0, -1.62, 0.0)
				p["ua_r"] = Vector3(0.0, 0.84 + wave * 0.4, 0.16 + wave)
				p["fa_r"] = Vector3(0.0, 0.56 - wave * 0.5, 0.0)
				p["hand_r"] = Vector3(0.28 + wave * 0.5, 0.0, 0.0)
			p["th_l"] = Vector3(-0.10, 0.0, 0.16)
			p["sn_l"] = Vector3(0.16, 0.0, 0.0)
			p["th_r"] = Vector3(0.06, 0.0, -0.16)
			p["sn_r"] = Vector3(0.10, 0.0, 0.0)

		"emote_thunder_overlord":
			# Power-charge crouch -> Skyward Thunder Summon Roar -> Imperious Rival Point!
			if u < 0.28:
				var cu := u / 0.28
				var tremor := sin(t * 44.0) * 0.025 * cu
				p["body_pos"] = Vector3(tremor, -0.14 * cu, 0.0)
				p["body_scale"] = Vector3(1.0 + 0.08 * cu, 1.0 - 0.10 * cu, 1.0 + 0.08 * cu)
				p["spine"] = Vector3(0.32 * cu, 0.0, 0.0)
				p["head"] = Vector3(0.18 * cu, 0.0, 0.0)
				p["ua_r"] = Vector3(0.0, 1.18 - arm_pad * 0.45, 0.62)
				p["fa_r"] = Vector3(0.0, 1.72, 0.0)
				p["ua_l"] = Vector3(0.0, -1.18 + arm_pad * 0.45, -0.62)
				p["fa_l"] = Vector3(0.0, -1.72, 0.0)
				p["th_l"] = Vector3(-0.56 * cu, 0.0, 0.18)
				p["sn_l"] = Vector3(1.04 * cu, 0.0, 0.0)
				p["th_r"] = Vector3(-0.56 * cu, 0.0, -0.18)
				p["sn_r"] = Vector3(1.04 * cu, 0.0, 0.0)
			elif u < 0.56:
				var bu := clampf((u - 0.28) / 0.12, 0.0, 1.0)
				p["body_pos"] = Vector3(0.0, 0.05 * bu, 0.0)
				p["body_scale"] = Vector3(1.0 - 0.04 * bu, 1.0 + 0.10 * bu, 1.0 - 0.04 * bu)
				p["spine"] = Vector3(-0.28 * bu, 0.24 * bu, 0.0)
				p["head"] = Vector3(-0.34 * bu, -0.18 * bu, 0.0)
				p["ua_r"] = Vector3(0.0, 0.28, lerpf(0.62, -1.64, bu))
				p["fa_r"] = Vector3(0.0, lerpf(1.40, 0.08, bu), 0.0)
				p["ua_l"] = Vector3(0.0, 0.45 * bu, -0.65)
				p["fa_l"] = Vector3(0.0, -0.55, 0.0)
				p["th_l"] = Vector3(-0.18, 0.0, 0.20)
				p["sn_l"] = Vector3(0.28, 0.0, 0.0)
				p["th_r"] = Vector3(0.10, 0.0, -0.18)
				p["sn_r"] = Vector3(0.18, 0.0, 0.0)
			else:
				var pu := clampf((u - 0.56) / 0.16, 0.0, 1.0)
				p["body_pos"] = Vector3(0.0, 0.01, 0.0)
				p["body_rot"] = Vector3(0.0, 0.26 * pu, 0.0)
				p["spine"] = Vector3(-0.12, 0.22 * pu, 0.0)
				p["head"] = Vector3(-0.10, -0.40 * pu, 0.0)
				p["ua_r"] = Vector3(0.0, lerpf(0.28, 1.04, pu), lerpf(-1.64, 0.28, pu))
				p["fa_r"] = Vector3(0.0, 0.10, 0.0)
				p["ua_l"] = Vector3(0.0, -0.25, -0.82 - arm_pad * 0.2)
				p["fa_l"] = Vector3(0.0, -1.45, 0.0)
				p["th_l"] = Vector3(-0.14, 0.0, 0.18)
				p["sn_l"] = Vector3(0.22, 0.0, 0.0)
				p["th_r"] = Vector3(0.08, 0.0, -0.18)
				p["sn_r"] = Vector3(0.14, 0.0, 0.0)

		"emote_spotlight_dance_party":
			# 3-phase Party Dance: Disco Sky Points -> 360 Celebratory Spin -> Triumphant V-Star Bounce!
			var beat := t * 5.8
			var b_hop := absf(sin(beat))
			if u < 0.38:
				var side_sgn := 1.0 if sin(beat * 0.5) >= 0.0 else -1.0
				p["body_pos"] = Vector3(side_sgn * 0.08 * sway_mult, -0.03 + b_hop * 0.09 * hop_mult, 0.0)
				p["hips"] = Vector3(0.0, side_sgn * 0.24, side_sgn * 0.20 * sway_mult)
				p["spine"] = Vector3(-0.08, -side_sgn * 0.22, -side_sgn * 0.18 * sway_mult)
				p["head"] = Vector3(-0.12, side_sgn * 0.16, side_sgn * 0.18)
				if side_sgn > 0.0:
					p["ua_r"] = Vector3(0.0, 0.35, -1.38)
					p["fa_r"] = Vector3(0.0, 0.12, 0.0)
					p["ua_l"] = Vector3(0.0, -0.68, -0.78 - arm_pad * 0.2)
					p["fa_l"] = Vector3(0.0, -1.30, 0.0)
				else:
					p["ua_l"] = Vector3(0.0, -0.35, 1.38)
					p["fa_l"] = Vector3(0.0, -0.12, 0.0)
					p["ua_r"] = Vector3(0.0, 0.68, 0.78 + arm_pad * 0.2)
					p["fa_r"] = Vector3(0.0, 1.30, 0.0)
				p["th_l"] = Vector3(-0.24 - 0.18 * maxf(0.0, side_sgn), 0.0, 0.14)
				p["sn_l"] = Vector3(0.42 + 0.22 * maxf(0.0, side_sgn), 0.0, 0.0)
				p["th_r"] = Vector3(-0.24 - 0.18 * maxf(0.0, -side_sgn), 0.0, -0.14)
				p["sn_r"] = Vector3(0.42 + 0.22 * maxf(0.0, -side_sgn), 0.0, 0.0)
			elif u < 0.68:
				var sp_u := (u - 0.38) / 0.30
				p["snap_body"] = true
				p["body_pos"] = Vector3(0.0, sin(sp_u * PI) * 0.18 * hop_mult, 0.0)
				p["body_rot"] = Vector3(0.0, sp_u * TAU, 0.0)
				p["spine"] = Vector3(-0.10, 0.0, 0.0)
				p["ua_r"] = Vector3(0.0, 0.50, -0.55)
				p["fa_r"] = Vector3(0.0, 1.25, 0.0)
				p["ua_l"] = Vector3(0.0, -0.50, 0.55)
				p["fa_l"] = Vector3(0.0, -1.25, 0.0)
				p["th_l"] = Vector3(-0.34, 0.0, 0.14)
				p["sn_l"] = Vector3(0.58, 0.0, 0.0)
				p["th_r"] = Vector3(-0.18, 0.0, -0.14)
				p["sn_r"] = Vector3(0.32, 0.0, 0.0)
			else:
				var fu := (u - 0.68) / 0.32
				var pop := absf(sin(fu * PI * 2.0))
				p["body_pos"] = Vector3(0.0, pop * 0.16 * hop_mult, 0.0)
				p["body_scale"] = Vector3(1.0 - 0.03 * pop, 1.0 + 0.06 * pop, 1.0 - 0.03 * pop)
				p["spine"] = Vector3(-0.18, 0.0, sin(t * 6.0) * 0.10)
				p["head"] = Vector3(-0.16, 0.0, sin(t * 6.0) * 0.14)
				p["ua_r"] = Vector3(0.0, 0.25, -1.30)
				p["fa_r"] = Vector3(0.0, 0.14, 0.0)
				p["ua_l"] = Vector3(0.0, -0.25, 1.30)
				p["fa_l"] = Vector3(0.0, -0.14, 0.0)
				p["th_l"] = Vector3(-0.16, 0.0, 0.20)
				p["sn_l"] = Vector3(0.24, 0.0, 0.0)
				p["th_r"] = Vector3(-0.16, 0.0, -0.20)
				p["sn_r"] = Vector3(0.24, 0.0, 0.0)

	return p


# ==============================================================================
# SKELETON3D & PRIMITIVE FALLBACK APPLICATION
# ==============================================================================

static func _resolve_skeleton(rig: Node3D) -> Skeleton3D:
	if rig.has_method("get_skeleton"):
		var sk: Variant = rig.call("get_skeleton")
		if sk is Skeleton3D:
			return sk as Skeleton3D
	var direct: Variant = rig.get("_skeleton")
	if direct is Skeleton3D:
		return direct as Skeleton3D
	return null


static func _get_or_bind_skeleton_cache(skel: Skeleton3D) -> Dictionary:
	var sid := skel.get_instance_id()
	if _skel_cache.has(sid):
		return _skel_cache[sid] as Dictionary

	if _skel_cache.size() > 64:
		var stale: Array = []
		for k in _skel_cache.keys():
			if not is_instance_id_valid(int(k)):
				stale.append(k)
		for sk in stale:
			_skel_cache.erase(sk)

	var bone_idx := PackedInt32Array()
	bone_idx.resize(BoneSlot.COUNT)
	var parent_rest_g: Array = []
	var parent_rest_g_inv: Array = []
	var local_rest_rot: Array = []
	var local_rest_pos: Array = []
	parent_rest_g.resize(BoneSlot.COUNT)
	parent_rest_g_inv.resize(BoneSlot.COUNT)
	local_rest_rot.resize(BoneSlot.COUNT)
	local_rest_pos.resize(BoneSlot.COUNT)

	var b_cnt := skel.get_bone_count()
	for slot in BoneSlot.COUNT:
		var cands: Array = BONE_CANDIDATES[slot]
		var found := -1
		for cand_v in cands:
			var idx := skel.find_bone(str(cand_v))
			if idx >= 0:
				found = idx
				break
		if found < 0:
			for cand_v in cands:
				var cl := str(cand_v).to_lower()
				for bi in b_cnt:
					if skel.get_bone_name(bi).to_lower() == cl:
						found = bi
						break
				if found >= 0:
					break
		bone_idx[slot] = found
		if found >= 0:
			var pi := skel.get_bone_parent(found)
			var p_g := skel.get_bone_global_rest(pi).basis.orthonormalized().get_rotation_quaternion() if pi >= 0 else Quaternion.IDENTITY
			var b_rest := skel.get_bone_rest(found)
			parent_rest_g[slot] = p_g
			parent_rest_g_inv[slot] = p_g.inverse()
			local_rest_rot[slot] = b_rest.basis.orthonormalized().get_rotation_quaternion()
			local_rest_pos[slot] = b_rest.origin
		else:
			parent_rest_g[slot] = Quaternion.IDENTITY
			parent_rest_g_inv[slot] = Quaternion.IDENTITY
			local_rest_rot[slot] = Quaternion.IDENTITY
			local_rest_pos[slot] = Vector3.ZERO

	var entry := {
		"bone_idx": bone_idx,
		"parent_rest_g": parent_rest_g,
		"parent_rest_g_inv": parent_rest_g_inv,
		"local_rest_rot": local_rest_rot,
		"local_rest_pos": local_rest_pos,
	}
	_skel_cache[sid] = entry
	return entry


static func _set_bone_euler(skel: Skeleton3D, cache: Dictionary, slot: int, euler_model: Vector3) -> void:
	var b_idx: PackedInt32Array = cache["bone_idx"]
	var bi: int = b_idx[slot]
	if bi < 0:
		return
	var q_model := Quaternion.from_euler(euler_model)
	var p_inv: Quaternion = cache["parent_rest_g_inv"][slot]
	var p_g: Quaternion = cache["parent_rest_g"][slot]
	var l_rest: Quaternion = cache["local_rest_rot"][slot]
	skel.set_bone_pose_rotation(bi, (p_inv * q_model * p_g) * l_rest)


static func _apply_pose_to_skeleton(skel: Skeleton3D, pose: Dictionary) -> void:
	var cache := _get_or_bind_skeleton_cache(skel)
	var b_idx: PackedInt32Array = cache["bone_idx"]

	var hips_idx: int = b_idx[BoneSlot.HIPS]
	if hips_idx >= 0:
		var hips_y: float = float(pose.get("hips_y", 0.0))
		var base_p: Vector3 = cache["local_rest_pos"][BoneSlot.HIPS]
		if absf(hips_y) > 0.001:
			var p_inv: Quaternion = cache["parent_rest_g_inv"][BoneSlot.HIPS]
			skel.set_bone_pose_position(hips_idx, base_p + p_inv * Vector3(0.0, hips_y, 0.0))
		else:
			skel.set_bone_pose_position(hips_idx, base_p)

	var spine_e: Vector3 = pose["spine"]
	var head_e: Vector3 = pose["head"]
	_set_bone_euler(skel, cache, BoneSlot.HIPS, pose["hips"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.SPINE1, spine_e * 0.26)
	_set_bone_euler(skel, cache, BoneSlot.SPINE2, spine_e * 0.36)
	_set_bone_euler(skel, cache, BoneSlot.SPINE3, spine_e * 0.38)
	if b_idx[BoneSlot.HEAD] >= 0:
		_set_bone_euler(skel, cache, BoneSlot.NECK, head_e * 0.35)
		_set_bone_euler(skel, cache, BoneSlot.HEAD, head_e * 0.65)
	else:
		_set_bone_euler(skel, cache, BoneSlot.NECK, head_e * 0.85)
	_set_bone_euler(skel, cache, BoneSlot.SHOULDER_L, pose["sh_l"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.UARM_L, pose["ua_l"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.FARM_L, pose["fa_l"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.HAND_L, pose["hand_l"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.SHOULDER_R, pose["sh_r"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.UARM_R, pose["ua_r"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.FARM_R, pose["fa_r"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.HAND_R, pose["hand_r"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.THIGH_L, pose["th_l"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.SHIN_L, pose["sn_l"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.FOOT_L, pose["ft_l"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.THIGH_R, pose["th_r"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.SHIN_R, pose["sn_r"] as Vector3)
	_set_bone_euler(skel, cache, BoneSlot.FOOT_R, pose["ft_r"] as Vector3)


static func _apply_pose_to_primitive_rig(rig: Node3D, pose: Dictionary) -> void:
	var torso: Node3D = rig.get("torso_pivot") as Node3D
	var head: Node3D = rig.get("head_pivot") as Node3D
	var l_arm: Node3D = rig.get("left_arm_pivot") as Node3D
	var r_arm: Node3D = rig.get("right_arm_pivot") as Node3D
	var l_elb: Node3D = rig.get("left_elbow_pivot") as Node3D
	var r_elb: Node3D = rig.get("right_elbow_pivot") as Node3D
	var l_leg: Node3D = rig.get("left_leg_pivot") as Node3D
	var r_leg: Node3D = rig.get("right_leg_pivot") as Node3D
	var l_knee: Node3D = rig.get("left_knee_pivot") as Node3D
	var r_knee: Node3D = rig.get("right_knee_pivot") as Node3D

	if torso != null:
		torso.rotation = (pose["spine"] as Vector3) + (pose["hips"] as Vector3) * 0.5
	if head != null:
		head.rotation = pose["head"] as Vector3
	if l_arm != null:
		var ual: Vector3 = pose["ua_l"]
		l_arm.rotation = Vector3(-ual.y * 0.75, 0.0, ual.z + 1.16)
	if r_arm != null:
		var uar: Vector3 = pose["ua_r"]
		r_arm.rotation = Vector3(-uar.y * 0.75, 0.0, uar.z - 1.16)
	if l_elb != null:
		l_elb.rotation = Vector3((pose["fa_l"] as Vector3).y * 0.85, 0.0, 0.0)
	if r_elb != null:
		r_elb.rotation = Vector3(-(pose["fa_r"] as Vector3).y * 0.85, 0.0, 0.0)
	if l_leg != null:
		l_leg.rotation = pose["th_l"] as Vector3
	if r_leg != null:
		r_leg.rotation = pose["th_r"] as Vector3
	if l_knee != null:
		l_knee.rotation = pose["sn_l"] as Vector3
	if r_knee != null:
		r_knee.rotation = pose["sn_r"] as Vector3


# ==============================================================================
# GRADE-A 3D EMOTE VFX / PROPS (WebGL2 gl_compatibility SAFE, ZERO BLURRY SPHERES)
# ==============================================================================

static func clear_emote_vfx(rig_or_parent: Node3D) -> void:
	if rig_or_parent == null or not is_instance_valid(rig_or_parent):
		return
	var existing := rig_or_parent.get_node_or_null(EMOTE_VFX_NODE_NAME)
	if existing != null and is_instance_valid(existing):
		var par := existing.get_parent()
		if par != null:
			par.remove_child(existing)
		existing.queue_free()


static func spawn_emote_vfx(rig: Node3D, emote_id: String, parent_node: Node3D = null) -> Node3D:
	var host: Node3D = parent_node if (parent_node != null and is_instance_valid(parent_node)) else rig
	if host == null or not is_instance_valid(host):
		return null

	clear_emote_vfx(host)
	if rig != null and rig != host:
		clear_emote_vfx(rig)

	var clean_id := emote_id.strip_edges()
	var info := EMOTE_CATALOG.get_emote(clean_id)
	var vfx_style := str(info.get("vfx_style", "none"))
	if info.is_empty() and clean_id in ["neon_l_hologram", "sparkle_hearts", "golden_crown", "thunder_overlord", "spotlight_dance", "single_spotlight"]:
		vfx_style = clean_id

	var body_id := "body_balanced"
	if rig != null and is_instance_valid(rig):
		var bm: Variant = rig.get("_body_morph_id")
		if bm != null and str(bm) != "":
			body_id = str(bm)
	var head_y := 2.02 if body_id == "body_heavy" else (1.98 if body_id == "body_agile" else 1.92)

	var root := Node3D.new()
	root.name = EMOTE_VFX_NODE_NAME
	host.add_child(root)

	var parts: Dictionary = {}
	match vfx_style:
		"neon_l_hologram":
			parts = _build_vfx_neon_l_hologram(root, head_y)
		"sparkle_hearts":
			parts = _build_vfx_sparkle_hearts(root, head_y)
		"golden_crown":
			parts = _build_vfx_golden_crown(root, head_y)
		"thunder_overlord":
			parts = _build_vfx_thunder_overlord(root, head_y)
		"spotlight_dance":
			parts = _build_vfx_spotlight_dance(root, head_y)
		"single_spotlight":
			parts = _build_vfx_single_spotlight(root, head_y)
		_:
			parts = _build_vfx_subtle_glint(root, head_y, info.get("accent_color", Color(0.75, 0.85, 1.0)) as Color)

	root.set_meta("_emote_id", clean_id)
	root.set_meta("_vfx_style", vfx_style)
	root.set_meta("_head_y", head_y)
	root.set_meta("_parts", parts)
	update_emote_vfx(root, 0.0, 0.0)
	return root


static func update_emote_vfx(vfx_root: Node3D, elapsed: float, _delta: float = 0.016) -> void:
	if vfx_root == null or not is_instance_valid(vfx_root):
		return
	var style := str(vfx_root.get_meta("_vfx_style", "none"))
	var head_y := float(vfx_root.get_meta("_head_y", 1.92))
	var parts: Dictionary = vfx_root.get_meta("_parts", {})
	var t := maxf(0.0, elapsed)

	match style:
		"neon_l_hologram":
			var l_pivot := parts.get("l_pivot", null) as Node3D
			var halo := parts.get("halo_ring", null) as Node3D
			var sparks: Array = parts.get("sparks", [])
			var hop_bob := absf(sin(t * 3.1 * PI)) * 0.14
			var strobe := 0.92 + 0.16 * sin(t * 16.0)
			if is_instance_valid(l_pivot):
				l_pivot.position.y = head_y + 0.44 + hop_bob
				# Cheeky 3D sway facing viewer so the glowing "L" ALWAYS reads as "L" (never mirrored "J"!)
				l_pivot.rotation.y = sin(t * 2.6) * 0.46
				l_pivot.rotation.z = sin(t * 3.1 * PI) * 0.15
				l_pivot.scale = Vector3.ONE * strobe
			if is_instance_valid(halo):
				halo.position.y = head_y + 0.44 + hop_bob
				halo.rotation.y = -t * 3.6
				halo.rotation.x = 0.25 * sin(t * 4.0)
			for i in sparks.size():
				var sp := sparks[i] as Node3D
				if is_instance_valid(sp):
					var ang := t * 3.2 + float(i) * (TAU / maxf(1.0, float(sparks.size())))
					var r := 0.56 + 0.10 * sin(t * 6.0 + float(i))
					sp.position = Vector3(cos(ang) * r, head_y + 0.38 + sin(t * 5.0 + float(i) * 1.3) * 0.24, sin(ang) * r)
					sp.rotation.y = -ang * 2.0
					sp.scale = Vector3.ONE * (0.75 + 0.45 * absf(sin(t * 7.0 + float(i))))

		"sparkle_hearts":
			var hearts: Array = parts.get("hearts", [])
			var stars: Array = parts.get("stars", [])
			var floor_ring := parts.get("floor_ring", null) as Node3D
			if is_instance_valid(floor_ring):
				floor_ring.rotation.y = t * 1.8
				var rs := 1.0 + 0.08 * sin(t * 9.2)
				floor_ring.scale = Vector3(rs, 1.0, rs)
			for i in hearts.size():
				var h := hearts[i] as Node3D
				if is_instance_valid(h):
					var phase := fposmod(t * 0.58 + float(i) / maxf(1.0, float(hearts.size())), 1.0)
					var ang := float(i) * 2.39996 + t * 1.65
					var rad := 0.52 + 0.44 * sin(phase * PI)
					var y_pos := 0.28 + phase * (head_y + 0.65)
					h.position = Vector3(cos(ang) * rad, y_pos, sin(ang) * rad)
					h.rotation = Vector3(0.0, -ang + PI * 0.5, sin(t * 6.5 + float(i)) * 0.24)
					var pop := sin(phase * PI)
					h.scale = Vector3.ONE * maxf(0.01, pop * (0.85 + 0.25 * sin(t * 9.0 + float(i))))
			for j in stars.size():
				var st := stars[j] as Node3D
				if is_instance_valid(st):
					var sp_p := fposmod(t * 0.82 + float(j) * 0.17, 1.0)
					var ang2 := -t * 2.1 + float(j) * 1.9
					var rad2 := 0.44 + 0.55 * sp_p
					st.position = Vector3(cos(ang2) * rad2, 0.35 + sp_p * (head_y + 0.55), sin(ang2) * rad2)
					st.rotation = Vector3(t * 3.0, t * 4.5 + float(j), t * 2.0)
					var tw := sin(sp_p * PI) * (0.55 + 0.55 * absf(sin(t * 11.0 + float(j) * 2.1)))
					st.scale = Vector3.ONE * maxf(0.01, tw)

		"golden_crown":
			var crown := parts.get("crown", null) as Node3D
			var ring_in := parts.get("ring_in", null) as Node3D
			var ring_out := parts.get("ring_out", null) as Node3D
			var confetti: Array = parts.get("confetti", [])
			var desc_u := clampf(t / 0.85, 0.0, 1.0)
			var ease_desc := 1.0 - pow(1.0 - desc_u, 3.0)
			if is_instance_valid(crown):
				crown.position.y = lerpf(head_y + 1.45, head_y + 0.26, ease_desc) + sin(t * 3.2) * 0.045
				crown.rotation.y = t * 1.65
				var cs := lerpf(0.55, 1.0, ease_desc)
				crown.scale = Vector3.ONE * cs
			if is_instance_valid(ring_in):
				ring_in.rotation.y = t * 1.4
			if is_instance_valid(ring_out):
				var rp := fposmod(t * 0.75, 1.0)
				ring_out.rotation.y = -t * 1.2
				var r_sc := 0.85 + rp * 0.85
				ring_out.scale = Vector3(r_sc, 1.0, r_sc)
			for i in confetti.size():
				var cf := confetti[i] as Node3D
				if is_instance_valid(cf):
					var fall_u := fposmod(t * 0.46 + float(i) * 0.13, 1.0)
					var ang := float(i) * 2.1 + t * 1.2
					var rad := 0.42 + 0.78 * sin(fall_u * PI * 0.85)
					cf.position = Vector3(cos(ang) * rad, lerpf(head_y + 1.25, 0.06, fall_u), sin(ang) * rad)
					cf.rotation = Vector3(t * 4.8 + float(i), t * 3.4, t * 5.6 + float(i) * 0.7)

		"thunder_overlord":
			var bolts := parts.get("bolts_root", null) as Node3D
			var cracks := parts.get("cracks_root", null) as Node3D
			var shock := parts.get("shock_ring", null) as Node3D
			var strike_cycle := fposmod(t, 3.4) / 3.4
			var strike_on := (strike_cycle >= 0.24 and strike_cycle <= 0.62)
			var bolt_vis := strike_on or (fposmod(t * 7.0, 1.0) > 0.78)
			if is_instance_valid(bolts):
				bolts.visible = bolt_vis
				bolts.rotation.y = floor(t * 18.0) * 1.15
				var flick := 0.90 + 0.25 * sin(t * 42.0)
				bolts.scale = Vector3(flick, 1.0, flick)
			var impact_u := clampf((strike_cycle - 0.26) / 0.14, 0.0, 1.0)
			if is_instance_valid(cracks):
				var cr_sc := maxf(0.01, lerpf(0.15, 1.05, impact_u) if strike_cycle >= 0.26 else 0.25)
				cracks.scale = Vector3(cr_sc, 1.0, cr_sc)
			if is_instance_valid(shock):
				var sh_u := fposmod(maxf(0.0, t - 0.9), 1.1) / 1.1
				var sh_sc := 0.55 + sh_u * 1.45
				shock.scale = Vector3(sh_sc, 1.0, sh_sc)
				shock.rotation.y = -t * 2.4

		"spotlight_dance":
			var beams: Array = parts.get("beams", [])
			var disco := parts.get("disco_ball", null) as Node3D
			var pool := parts.get("floor_pool", null) as Node3D
			var confetti: Array = parts.get("confetti", [])
			for i in beams.size():
				var bm := beams[i] as Node3D
				if is_instance_valid(bm):
					var phase := t * 2.4 + float(i) * (TAU / 3.0)
					var aim_z := (float(i) - 1.0) * -0.22 + sin(phase) * 0.10
					bm.rotation = Vector3(-0.14 + cos(phase) * 0.08, 0.0, aim_z)
			if is_instance_valid(disco):
				disco.position.y = head_y + 1.08 + sin(t * 4.2) * 0.08
				disco.rotation.y = t * 3.4
			if is_instance_valid(pool):
				pool.rotation.y = -t * 2.6
			for j in confetti.size():
				var cf := confetti[j] as Node3D
				if is_instance_valid(cf):
					var fu := fposmod(t * 0.55 + float(j) * 0.11, 1.0)
					var ang := float(j) * 1.73 + t * 1.5
					var rad := 0.38 + 0.92 * sin(fu * PI * 0.8)
					cf.position = Vector3(cos(ang) * rad, lerpf(head_y + 1.35, 0.08, fu), sin(ang) * rad)
					cf.rotation = Vector3(t * 5.2 + float(j), t * 4.0, t * 6.1)

		"single_spotlight":
			var beam := parts.get("beam", null) as Node3D
			var pool := parts.get("floor_pool", null) as Node3D
			var stars: Array = parts.get("stars", [])
			if is_instance_valid(beam):
				beam.rotation.z = sin(t * 2.2) * 0.10
			if is_instance_valid(pool):
				pool.rotation.y = t * 1.6
			for i in stars.size():
				var st := stars[i] as Node3D
				if is_instance_valid(st):
					var ang := t * 3.4 + float(i) * (TAU / maxf(1.0, float(stars.size())))
					var r := 0.58 + 0.18 * sin(t * 6.0 + float(i))
					st.position = Vector3(cos(ang) * r, 0.45 + fposmod(t * 0.7 + float(i) * 0.19, 1.0) * 1.4, sin(ang) * r)
					st.rotation = Vector3(0.0, t * 4.0, t * 3.0)

		_:
			var glints: Array = parts.get("glints", [])
			for i in glints.size():
				var gl := glints[i] as Node3D
				if is_instance_valid(gl):
					var ang := t * 2.2 + float(i) * (TAU / maxf(1.0, float(glints.size())))
					var pulse := maxf(0.01, sin(fposmod(t * 1.6 + float(i) * 0.33, 1.0) * PI))
					gl.position = Vector3(cos(ang) * 0.52, head_y - 0.15 + sin(t * 3.4 + float(i)) * 0.16, sin(ang) * 0.52)
					gl.rotation.y = t * 3.5
					gl.scale = Vector3.ONE * pulse * 0.72


# ==============================================================================
# 3D VFX BUILDERS (SHARP GEOMETRIC PROPS, CEL OUTLINES, ZERO BLURRY SPHERES)
# ==============================================================================

static func _build_vfx_neon_l_hologram(root: Node3D, head_y: float) -> Dictionary:
	var l_pivot := Node3D.new()
	l_pivot.name = "NeonLBlockPivot"
	l_pivot.position = Vector3(0.0, head_y + 0.44, 0.0)
	root.add_child(l_pivot)

	var neon_core := _get_unshaded_glow_mat("neon_l_core", Color(0.14, 1.0, 0.72, 1.0), 2.8, 1.0, 0.014)
	var neon_rim := _get_unshaded_glow_mat("neon_l_rim", Color(0.10, 0.90, 1.0, 1.0), 2.4, 0.85, 0.0)
	var cyber_ink := _get_unshaded_glow_mat("neon_l_ink", Color(0.05, 0.08, 0.16, 1.0), 0.2, 1.0, 0.0)
	var magenta_pop := _get_unshaded_glow_mat("neon_l_mag", Color(1.0, 0.24, 0.68, 1.0), 2.2, 0.92, 0.0)

	# Crisp double-sided 3D extruded geometric "L" block (bright cyan-lime front & back + recessed dark cyber frame + magenta edge strips)
	_add_box_node(l_pivot, Vector3(0.13, 0.56, 0.105), Vector3(-0.14, 0.05, 0.0), neon_core)
	_add_box_node(l_pivot, Vector3(0.42, 0.13, 0.105), Vector3(0.005, -0.17, 0.0), neon_core)
	_add_box_node(l_pivot, Vector3(0.168, 0.60, 0.064), Vector3(-0.14, 0.05, 0.0), cyber_ink)
	_add_box_node(l_pivot, Vector3(0.458, 0.168, 0.064), Vector3(0.005, -0.17, 0.0), cyber_ink)
	_add_box_node(l_pivot, Vector3(0.048, 0.54, 0.118), Vector3(-0.075, 0.05, 0.0), magenta_pop)
	_add_box_node(l_pivot, Vector3(0.38, 0.044, 0.118), Vector3(0.01, -0.115, 0.0), magenta_pop)

	# Rotating cyber hologram halo ring
	var halo_ring := Node3D.new()
	halo_ring.name = "NeonLHalo"
	halo_ring.position = Vector3(0.0, head_y + 0.44, 0.0)
	root.add_child(halo_ring)
	RIG_BUILDER.add_mesh(halo_ring, RIG_BUILDER.build_band_ring(0.44, 0.44, 0.032, 0.022, 20), neon_rim, Vector3.ZERO)

	# 6 orbiting diamond cyber sparks
	var star_mesh := _get_star_diamond_mesh(0.075, 0.024)
	var sparks: Array = []
	for i in 6:
		var mat: Material = neon_core if (i % 2 == 0) else magenta_pop
		sparks.append(RIG_BUILDER.add_mesh(root, star_mesh, mat, Vector3(0.0, head_y + 0.4, 0.0)))

	return {"l_pivot": l_pivot, "halo_ring": halo_ring, "sparks": sparks}


static func _build_vfx_sparkle_hearts(root: Node3D, head_y: float) -> Dictionary:
	var pink_m := _get_unshaded_glow_mat("cch_pink", Color(1.0, 0.45, 0.72, 1.0), 2.1, 1.0, 0.012)
	var honey_m := _get_unshaded_glow_mat("cch_honey", Color(1.0, 0.80, 0.30, 1.0), 2.2, 1.0, 0.012)
	var cream_m := _get_unshaded_glow_mat("cch_cream", Color(1.0, 0.96, 0.84, 1.0), 2.4, 0.95, 0.0)
	var ring_m := _get_unshaded_glow_mat("cch_ring", Color(1.0, 0.62, 0.82, 1.0), 1.9, 0.82, 0.0)

	var heart_mesh := _get_sculpted_heart_mesh(0.115, 0.044)
	var star_mesh := _get_star_diamond_mesh(0.088, 0.024)

	var hearts: Array = []
	for i in 10:
		var mat: Material = pink_m if (i % 3 != 0) else honey_m
		hearts.append(RIG_BUILDER.add_mesh(root, heart_mesh, mat, Vector3(0.0, head_y * 0.5, 0.0)))

	var stars: Array = []
	for j in 10:
		var mat2: Material = cream_m if (j % 2 == 0) else honey_m
		stars.append(RIG_BUILDER.add_mesh(root, star_mesh, mat2, Vector3(0.0, head_y * 0.5, 0.0)))

	var floor_ring := Node3D.new()
	floor_ring.name = "HoneyFloorRing"
	floor_ring.position = Vector3(0.0, 0.045, 0.0)
	root.add_child(floor_ring)
	RIG_BUILDER.add_mesh(floor_ring, RIG_BUILDER.build_band_ring(0.76, 0.76, 0.028, 0.032, 24), ring_m, Vector3.ZERO)
	RIG_BUILDER.add_mesh(floor_ring, RIG_BUILDER.build_band_ring(0.56, 0.56, 0.022, 0.020, 20), honey_m, Vector3.ZERO)

	return {"hearts": hearts, "stars": stars, "floor_ring": floor_ring}


static func _build_vfx_golden_crown(root: Node3D, head_y: float) -> Dictionary:
	var gold_m := RIG_BUILDER.make_metal_mat(Color(1.0, 0.80, 0.18, 1.0), 0.92, 0.16, Color(0.95, 0.68, 0.08), 0.85, 0.014)
	var ruby_m := _get_unshaded_glow_mat("crown_ruby", Color(1.0, 0.18, 0.30, 1.0), 2.2, 1.0, 0.008)
	var cyan_gem_m := _get_unshaded_glow_mat("crown_sapphire", Color(0.24, 0.86, 1.0, 1.0), 2.0, 1.0, 0.008)
	var aura_gold := _get_unshaded_glow_mat("crown_aura_gold", Color(1.0, 0.84, 0.24, 1.0), 2.3, 0.84, 0.0)
	var white_cf := _get_unshaded_glow_mat("crown_cf_white", Color(1.0, 0.98, 0.90, 1.0), 1.4, 1.0, 0.0)

	# 3D 5-Point Royal Golden Crown (band ring + 5 faceted golden spires + faceted tip jewels!)
	var crown := Node3D.new()
	crown.name = "GoldenCrownProp"
	crown.position = Vector3(0.0, head_y + 0.26, 0.0)
	root.add_child(crown)
	RIG_BUILDER.add_mesh(crown, RIG_BUILDER.build_band_ring(0.22, 0.22, 0.11, 0.028, 20), gold_m, Vector3.ZERO)
	var spire_mesh := RIG_BUILDER.build_faceted_shard(0.22, 0.052, 4, 0.18)
	var gem_mesh := _get_star_diamond_mesh(0.048, 0.022)
	for i in 5:
		var ang := float(i) * (TAU / 5.0)
		var sx := cos(ang) * 0.225
		var sz := sin(ang) * 0.225
		RIG_BUILDER.add_mesh(crown, spire_mesh, gold_m, Vector3(sx, 0.035, sz), Vector3(0.0, -rad_to_deg(ang), 0.0))
		var g_mat: Material = ruby_m if (i % 2 == 0) else cyan_gem_m
		RIG_BUILDER.add_mesh(crown, gem_mesh, g_mat, Vector3(sx, 0.255, sz))
		RIG_BUILDER.add_mesh(crown, gem_mesh, g_mat, Vector3(cos(ang) * 0.255, 0.0, sin(ang) * 0.255), Vector3.ZERO, Vector3.ONE * 0.72)

	# Dual Golden Aura Floor Rings
	var ring_in := Node3D.new()
	ring_in.name = "GoldenAuraInner"
	ring_in.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(ring_in)
	RIG_BUILDER.add_mesh(ring_in, RIG_BUILDER.build_band_ring(0.72, 0.72, 0.032, 0.036, 24), aura_gold, Vector3.ZERO)

	var ring_out := Node3D.new()
	ring_out.name = "GoldenAuraOuter"
	ring_out.position = Vector3(0.0, 0.035, 0.0)
	root.add_child(ring_out)
	RIG_BUILDER.add_mesh(ring_out, RIG_BUILDER.build_band_ring(0.95, 0.95, 0.022, 0.024, 24), aura_gold, Vector3.ZERO)

	# 14 Metallic Confetti Ribbons
	var confetti_mesh := _get_confetti_mesh()
	var confetti: Array = []
	for c_i in 14:
		var c_mat: Material = aura_gold if (c_i % 3 == 0) else (ruby_m if (c_i % 3 == 1) else white_cf)
		confetti.append(RIG_BUILDER.add_mesh(root, confetti_mesh, c_mat, Vector3(0.0, head_y + 0.9, 0.0)))

	return {"crown": crown, "ring_in": ring_in, "ring_out": ring_out, "confetti": confetti}


static func _build_vfx_thunder_overlord(root: Node3D, _head_y: float) -> Dictionary:
	var core_bolt_m := _get_unshaded_glow_mat("th_core", Color(0.82, 0.98, 1.0, 1.0), 3.4, 1.0, 0.022)
	var cyan_bolt_m := _get_unshaded_glow_mat("th_cyan", Color(0.18, 0.82, 1.0, 1.0), 2.8, 0.92, 0.018)
	var gold_arc_m := _get_unshaded_glow_mat("th_gold", Color(1.0, 0.86, 0.24, 1.0), 2.6, 0.95, 0.014)
	var crack_ink_m := _get_unshaded_glow_mat("th_crack_ink", Color(0.05, 0.07, 0.12, 1.0), 0.1, 1.0, 0.0)

	# 3 Jagged Sky-to-Ground Ink-Outlined Lightning Bolts framing behind/around the Overlord (never bisecting torso!)
	var bolts_root := Node3D.new()
	bolts_root.name = "ThunderBoltsRoot"
	bolts_root.position = Vector3(0.0, 0.0, -0.42)
	root.add_child(bolts_root)
	RIG_BUILDER.add_mesh(bolts_root, _get_zigzag_bolt_mesh(0, 4.9, 0.082), core_bolt_m, Vector3(-0.34, 0.0, -0.06))
	RIG_BUILDER.add_mesh(bolts_root, _get_zigzag_bolt_mesh(1, 4.5, 0.052), cyan_bolt_m, Vector3(0.48, 0.0, -0.12))
	RIG_BUILDER.add_mesh(bolts_root, _get_zigzag_bolt_mesh(2, 4.3, 0.044), gold_arc_m, Vector3(-0.62, 0.0, 0.10))

	# 8 Radial Ground Crack Wedges (sharp dark fissure + inner electric cyan seam!)
	var cracks_root := Node3D.new()
	cracks_root.name = "ThunderGroundCracks"
	cracks_root.position = Vector3(0.0, 0.032, 0.0)
	root.add_child(cracks_root)
	var wedge_outer := RIG_BUILDER.build_blade_mesh(1.38, 0.14, 0.024, 0.0, 5, true)
	var wedge_inner := RIG_BUILDER.build_blade_mesh(1.18, 0.06, 0.028, 0.0, 5, true)
	for i in 8:
		var ang_deg := float(i) * 45.0 + (11.0 if i % 2 == 0 else -7.0)
		RIG_BUILDER.add_mesh(cracks_root, wedge_outer, crack_ink_m, Vector3.ZERO, Vector3(0.0, ang_deg, 90.0))
		RIG_BUILDER.add_mesh(cracks_root, wedge_inner, cyan_bolt_m, Vector3(0.0, 0.012, 0.0), Vector3(0.0, ang_deg, 90.0))

	# Crackling Shockwave Floor Ring
	var shock_ring := Node3D.new()
	shock_ring.name = "ThunderShockRing"
	shock_ring.position = Vector3(0.0, 0.05, 0.0)
	root.add_child(shock_ring)
	RIG_BUILDER.add_mesh(shock_ring, RIG_BUILDER.build_band_ring(0.84, 0.84, 0.036, 0.030, 20), cyan_bolt_m, Vector3.ZERO)

	return {"bolts_root": bolts_root, "cracks_root": cracks_root, "shock_ring": shock_ring}


static func _build_vfx_spotlight_dance(root: Node3D, head_y: float) -> Dictionary:
	var cyan_beam_m := _get_spotlight_mat("spot_cyan_v2", Color(0.16, 0.88, 1.0, 0.14))
	var mag_beam_m := _get_spotlight_mat("spot_mag_v2", Color(1.0, 0.28, 0.62, 0.14))
	var gold_beam_m := _get_spotlight_mat("spot_gold_v2", Color(1.0, 0.84, 0.18, 0.14))
	var cone_mesh := _get_spotlight_cone_mesh()

	# 3-Color Prism Spotlight Cones framing the stage behind/beside the dancer (crisp character readability!)
	var beam_mats: Array = [cyan_beam_m, mag_beam_m, gold_beam_m]
	var beam_offsets: Array = [Vector3(-0.95, 4.4, -0.75), Vector3(0.0, 4.4, -0.95), Vector3(0.95, 4.4, -0.75)]
	var beams: Array = []
	for i in 3:
		var pivot := Node3D.new()
		pivot.name = "PrismSpotlight_%d" % i
		pivot.position = beam_offsets[i] as Vector3
		root.add_child(pivot)
		RIG_BUILDER.add_mesh(pivot, cone_mesh, beam_mats[i], Vector3(0.0, -2.2, 0.0))
		beams.append(pivot)

	# Overhead Faceted Spinning Disco Prism Crystal (octahedral crystal, NOT a blurry sphere!)
	var disco_m := RIG_BUILDER.make_metal_mat(Color(0.92, 0.96, 1.0, 1.0), 0.96, 0.10, Color(0.65, 0.88, 1.0), 1.4, 0.012)
	var disco_ball := Node3D.new()
	disco_ball.name = "DiscoPrismCrystal"
	disco_ball.position = Vector3(0.0, head_y + 1.08, 0.0)
	root.add_child(disco_ball)
	var shard_up := RIG_BUILDER.build_faceted_shard(0.24, 0.17, 6, 0.45)
	RIG_BUILDER.add_mesh(disco_ball, shard_up, disco_m, Vector3(0.0, -0.12, 0.0))
	var ring_m := _get_unshaded_glow_mat("disco_ring", Color(1.0, 0.42, 0.78, 1.0), 2.2, 0.90, 0.0)
	RIG_BUILDER.add_mesh(disco_ball, RIG_BUILDER.build_band_ring(0.24, 0.24, 0.025, 0.016, 16), ring_m, Vector3.ZERO)

	# 3-Color Floor Dance Pool Rings
	var floor_pool := Node3D.new()
	floor_pool.name = "DiscoFloorPool"
	floor_pool.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(floor_pool)
	var c_ring := _get_unshaded_glow_mat("pool_c", Color(0.16, 0.90, 1.0, 1.0), 2.1, 0.86, 0.0)
	var m_ring := _get_unshaded_glow_mat("pool_m", Color(1.0, 0.28, 0.60, 1.0), 2.1, 0.86, 0.0)
	var g_ring := _get_unshaded_glow_mat("pool_g", Color(1.0, 0.86, 0.18, 1.0), 2.1, 0.86, 0.0)
	RIG_BUILDER.add_mesh(floor_pool, RIG_BUILDER.build_band_ring(0.94, 0.94, 0.024, 0.026, 24), c_ring, Vector3.ZERO)
	RIG_BUILDER.add_mesh(floor_pool, RIG_BUILDER.build_band_ring(0.72, 0.72, 0.024, 0.024, 22), m_ring, Vector3.ZERO)
	RIG_BUILDER.add_mesh(floor_pool, RIG_BUILDER.build_band_ring(0.50, 0.50, 0.024, 0.022, 20), g_ring, Vector3.ZERO)

	# 18 Colorful Party Confetti Strips
	var cf_mesh := _get_confetti_mesh()
	var cf_mats: Array = [c_ring, m_ring, g_ring]
	var confetti: Array = []
	for j in 18:
		confetti.append(RIG_BUILDER.add_mesh(root, cf_mesh, cf_mats[j % 3], Vector3(0.0, head_y + 1.0, 0.0)))

	return {"beams": beams, "disco_ball": disco_ball, "floor_pool": floor_pool, "confetti": confetti}


static func _build_vfx_single_spotlight(root: Node3D, head_y: float) -> Dictionary:
	var spot_m := _get_spotlight_mat("spot_rock_purple_v2", Color(0.76, 0.44, 1.0, 0.16))
	var ring_m := _get_unshaded_glow_mat("rock_stage_ring", Color(0.78, 0.46, 1.0, 1.0), 2.2, 0.88, 0.0)
	var star_m := _get_unshaded_glow_mat("rock_spark_gold", Color(1.0, 0.86, 0.26, 1.0), 2.4, 1.0, 0.0)

	var beam := Node3D.new()
	beam.name = "SingleSpotlightBeam"
	beam.position = Vector3(0.0, 4.4, -0.75)
	beam.rotation = Vector3(-0.14, 0.0, 0.0)
	root.add_child(beam)
	RIG_BUILDER.add_mesh(beam, _get_spotlight_cone_mesh(), spot_m, Vector3(0.0, -2.2, 0.0))

	var floor_pool := Node3D.new()
	floor_pool.name = "RockStageRing"
	floor_pool.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(floor_pool)
	RIG_BUILDER.add_mesh(floor_pool, RIG_BUILDER.build_band_ring(0.84, 0.84, 0.026, 0.032, 24), ring_m, Vector3.ZERO)

	var star_mesh := _get_star_diamond_mesh(0.072, 0.022)
	var stars: Array = []
	for i in 8:
		stars.append(RIG_BUILDER.add_mesh(root, star_mesh, star_m, Vector3(0.0, head_y * 0.6, 0.0)))

	return {"beam": beam, "floor_pool": floor_pool, "stars": stars}


static func _build_vfx_subtle_glint(root: Node3D, head_y: float, accent: Color) -> Dictionary:
	var glint_m := _get_unshaded_glow_mat("taunt_glint_%s" % accent.to_html(), accent.lightened(0.22), 2.0, 0.92, 0.0)
	var star_mesh := _get_star_diamond_mesh(0.062, 0.018)
	var glints: Array = []
	for i in 4:
		glints.append(RIG_BUILDER.add_mesh(root, star_mesh, glint_m, Vector3(0.0, head_y - 0.15, 0.0)))
	return {"glints": glints}


# ==============================================================================
# PROCEDURAL 3D MESH & MATERIAL HELPERS (STATICALLY CACHED, WEBGL2 SAFE)
# ==============================================================================

static func _add_box_node(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var key := "eb:%.4f:%.4f:%.4f" % [sz.x, sz.y, sz.z]
	var bm: BoxMesh = _mesh_cache.get(key, null)
	if bm == null:
		bm = BoxMesh.new()
		bm.size = sz
		_mesh_cache[key] = bm
	return RIG_BUILDER.add_mesh(parent, bm, mat, pos)


static func _get_unshaded_glow_mat(
	key: String,
	col: Color,
	energy: float = 2.2,
	alpha: float = 1.0,
	outline_width: float = 0.0
) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	elif outline_width > 0.0005:
		m.next_pass = RIG_BUILDER.get_outline_mat(outline_width)
	_mat_cache[key] = m
	return m


static func _get_spotlight_mat(key: String, col: Color) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = col
	_mat_cache[key] = m
	return m


static func _get_spotlight_cone_mesh() -> CylinderMesh:
	var key := "spot_cone_v1"
	if _mesh_cache.has(key):
		return _mesh_cache[key] as CylinderMesh
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22
	cm.bottom_radius = 1.38
	cm.height = 4.4
	cm.radial_segments = 18
	cm.cap_top = false
	cm.cap_bottom = false
	_mesh_cache[key] = cm
	return cm


static func _get_confetti_mesh() -> BoxMesh:
	var key := "confetti_strip_v1"
	if _mesh_cache.has(key):
		return _mesh_cache[key] as BoxMesh
	var bm := BoxMesh.new()
	bm.size = Vector3(0.085, 0.042, 0.010)
	_mesh_cache[key] = bm
	return bm


static func _get_sculpted_heart_mesh(size: float = 0.115, depth: float = 0.044) -> ArrayMesh:
	var key := "heart:%.4f:%.4f" % [size, depth]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	# Parametric crisp 3D faceted heart contour (16 rim vertices + front & back center apexes)
	var rim := PackedVector3Array()
	var segs := 16
	for i in segs:
		var ang := (float(i) / float(segs)) * TAU
		var sx := 16.0 * pow(sin(ang), 3.0)
		var sy := 13.0 * cos(ang) - 5.0 * cos(2.0 * ang) - 2.0 * cos(3.0 * ang) - cos(4.0 * ang)
		rim.append(Vector3(sx / 16.0 * size, sy / 16.0 * size, 0.0))

	var front_c := Vector3(0.0, 0.08 * size, depth)
	var back_c := Vector3(0.0, 0.08 * size, -depth)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var ni := (i + 1) % segs
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(front_c)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(rim[i])
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(rim[ni])

		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(back_c)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(rim[ni])
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(rim[i])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache[key] = mesh_res
	return mesh_res


static func _get_star_diamond_mesh(radius: float = 0.08, thickness: float = 0.024) -> ArrayMesh:
	var key := "star_diamond:%.4f:%.4f" % [radius, thickness]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh

	var inner := radius * 0.30
	var rim := PackedVector3Array([
		Vector3(0.0, radius, 0.0),
		Vector3(inner, inner, 0.0),
		Vector3(radius, 0.0, 0.0),
		Vector3(inner, -inner, 0.0),
		Vector3(0.0, -radius, 0.0),
		Vector3(-inner, -inner, 0.0),
		Vector3(-radius, 0.0, 0.0),
		Vector3(-inner, inner, 0.0),
	])
	var f_tip := Vector3(0.0, 0.0, thickness)
	var b_tip := Vector3(0.0, 0.0, -thickness)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in rim.size():
		var ni := (i + 1) % rim.size()
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(f_tip)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(rim[ni])
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(rim[i])

		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(b_tip)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(rim[i])
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(rim[ni])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache[key] = mesh_res
	return mesh_res


static func _get_zigzag_bolt_mesh(seed_idx: int, height: float = 4.8, base_r: float = 0.08) -> ArrayMesh:
	var key := "zz_bolt:%d:%.3f:%.4f" % [seed_idx, height, base_r]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var pts := PackedVector3Array()
	var rads := PackedFloat32Array()
	var segs := 9
	for i in segs + 1:
		var ty := float(i) / float(segs)
		var jitter := 0.0 if (i == 0 or i == segs) else (1.0 if ((i + seed_idx) % 2 == 0) else -1.0)
		var amp := 0.24 * sin(ty * PI)
		var x := jitter * amp
		var z := sin(float(i) * 1.9 + float(seed_idx) * 2.1) * amp * 0.72
		pts.append(Vector3(x, ty * height, z))
		rads.append(lerpf(base_r * 0.55, base_r * 1.25, ty))
	var mesh_res := RIG_BUILDER.build_lofted_tube(pts, rads, 5, true, true)
	_mesh_cache[key] = mesh_res
	return mesh_res
