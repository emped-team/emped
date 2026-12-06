class_name RigLegIkSolver
extends RefCounted

# Leaf module for SDCharacterRig:
# Analytic 2-bone leg/foot ground-plant IK, foot-lock floor clamp, contact-fit lunge,
# ukemi roll floor lift, hips yaw stabilization, and skeleton limb/hit-zone world-space pose math.

const MODULAR_ASSEMBLER := preload("res://scripts/rig/modular_avatar_assembler.gd")

const LEG_IK_NONE := 0
const LEG_IK_PLANT := 1
const LEG_IK_KNEEL := 2
const LEG_IK_HEIGHT := 3

const RIGHT_HAND_BONE_CANDIDATES: PackedStringArray = [
	"DEF-hand.R", "RightHand", "J_Bip_R_Hand", "mixamorig_RightHand", "mixamorig:RightHand", "hand.R",
]
const LEFT_HAND_BONE_CANDIDATES: PackedStringArray = [
	"DEF-hand.L", "LeftHand", "J_Bip_L_Hand", "mixamorig_LeftHand", "mixamorig:LeftHand", "hand.L",
]
const RIGHT_FOOT_BONE_CANDIDATES: PackedStringArray = [
	"DEF-foot.R", "RightFoot", "J_Bip_R_Foot", "mixamorig_RightFoot", "mixamorig:RightFoot", "foot.R",
]
const LEFT_FOOT_BONE_CANDIDATES: PackedStringArray = [
	"DEF-foot.L", "LeftFoot", "J_Bip_L_Foot", "mixamorig_LeftFoot", "mixamorig:LeftFoot", "foot.L",
]
const RIGHT_FOREARM_BONE_CANDIDATES: PackedStringArray = [
	"DEF-forearm.R", "RightLowerArm", "J_Bip_R_LowerArm", "mixamorig_RightForeArm", "mixamorig:RightForeArm", "forearm.R",
]
const LEFT_FOREARM_BONE_CANDIDATES: PackedStringArray = [
	"DEF-forearm.L", "LeftLowerArm", "J_Bip_L_LowerArm", "mixamorig_LeftForeArm", "mixamorig:LeftForeArm", "forearm.L",
]
const RIGHT_SHIN_BONE_CANDIDATES: PackedStringArray = [
	"DEF-shin.R", "RightLowerLeg", "J_Bip_R_LowerLeg", "mixamorig_RightLeg", "mixamorig:RightLeg", "shin.R",
]
const LEFT_SHIN_BONE_CANDIDATES: PackedStringArray = [
	"DEF-shin.L", "LeftLowerLeg", "J_Bip_L_LowerLeg", "mixamorig_LeftLeg", "mixamorig:LeftLeg", "shin.L",
]
const RIGHT_TOE_BONE_CANDIDATES: PackedStringArray = [
	"DEF-toe.R", "RightToes", "J_Bip_R_ToeBase", "mixamorig_RightToeBase", "mixamorig:RightToeBase", "toe.R",
]
const LEFT_TOE_BONE_CANDIDATES: PackedStringArray = [
	"DEF-toe.L", "LeftToes", "J_Bip_L_ToeBase", "mixamorig_LeftToeBase", "mixamorig:LeftToeBase", "toe.L",
]


static func _find_bone_name(skel: Skeleton3D, candidates: PackedStringArray) -> String:
	if skel == null:
		return ""
	for cand in candidates:
		if skel.find_bone(cand) >= 0:
			return cand
	var bone_count: int = skel.get_bone_count()
	for cand in candidates:
		var cand_l: String = cand.to_lower()
		for bi in bone_count:
			var bn: String = skel.get_bone_name(bi)
			if bn.to_lower() == cand_l:
				return bn
	for cand in candidates:
		var cand_l: String = cand.to_lower()
		for bi in bone_count:
			var bn: String = skel.get_bone_name(bi)
			if bn.to_lower().find(cand_l) != -1:
				return bn
	return ""


static func find_rig_bone(skeleton: Skeleton3D, def_name: String) -> int:
	if skeleton == null:
		return -1
	var bi := skeleton.find_bone(def_name)
	if bi >= 0:
		return bi
	var jbip: String = str(MODULAR_ASSEMBLER.DEF_TO_JBIP_MAP.get(def_name, ""))
	if jbip != "":
		return skeleton.find_bone(jbip)
	return -1


static func try_get_knee_bone_global_transform(skeleton: Skeleton3D, is_right: bool) -> Variant:
	if skeleton != null and skeleton.is_inside_tree():
		var b_name := "DEF-shin.R" if is_right else "DEF-shin.L"
		var bi := find_rig_bone(skeleton, b_name)
		if bi >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(bi)
	return null


static func resolve_cached_limb_bone_idx(skeleton: Skeleton3D, cache: Dictionary, key: String, candidates: PackedStringArray) -> int:
	if skeleton == null:
		return -1
	if cache.has(key):
		return int(cache[key])
	var bn := _find_bone_name(skeleton, candidates)
	var bi := skeleton.find_bone(bn) if bn != "" else -1
	cache[key] = bi
	return bi


static func get_skeleton_bone_world_pos(skeleton: Skeleton3D, bone_idx: int) -> Vector3:
	if skeleton == null or bone_idx < 0 or bone_idx >= skeleton.get_bone_count():
		return Vector3(INF, INF, INF)
	var sk_xf := skeleton.global_transform if skeleton.is_inside_tree() else skeleton.transform
	return (sk_xf * skeleton.get_bone_global_pose(bone_idx)).origin


static func sample_skeleton_limb_bone_pair_world(skeleton: Skeleton3D, cache: Dictionary, socket_name: String) -> Array[Vector3]:
	if skeleton == null or not skeleton.is_inside_tree():
		return []
	match socket_name:
		"right_hand":
			var fa_i := resolve_cached_limb_bone_idx(skeleton, cache, "fa_r", RIGHT_FOREARM_BONE_CANDIDATES)
			var h_i := resolve_cached_limb_bone_idx(skeleton, cache, "h_r", RIGHT_HAND_BONE_CANDIDATES)
			if fa_i >= 0 and h_i >= 0:
				var prox := get_skeleton_bone_world_pos(skeleton, fa_i)
				var hand_p := get_skeleton_bone_world_pos(skeleton, h_i)
				if prox.is_finite() and hand_p.is_finite():
					var h_dir := (hand_p - prox)
					var h_n := h_dir.normalized() if h_dir.length_squared() > 0.0004 else Vector3.FORWARD
					return [prox, hand_p + h_n * 0.14]
		"left_hand":
			var fa_i := resolve_cached_limb_bone_idx(skeleton, cache, "fa_l", LEFT_FOREARM_BONE_CANDIDATES)
			var h_i := resolve_cached_limb_bone_idx(skeleton, cache, "h_l", LEFT_HAND_BONE_CANDIDATES)
			if fa_i >= 0 and h_i >= 0:
				var prox := get_skeleton_bone_world_pos(skeleton, fa_i)
				var hand_p := get_skeleton_bone_world_pos(skeleton, h_i)
				if prox.is_finite() and hand_p.is_finite():
					var h_dir := (hand_p - prox)
					var h_n := h_dir.normalized() if h_dir.length_squared() > 0.0004 else Vector3.FORWARD
					return [prox, hand_p + h_n * 0.14]
		"right_foot":
			var sh_i := resolve_cached_limb_bone_idx(skeleton, cache, "sh_r", RIGHT_SHIN_BONE_CANDIDATES)
			var f_i := resolve_cached_limb_bone_idx(skeleton, cache, "f_r", RIGHT_FOOT_BONE_CANDIDATES)
			var t_i := resolve_cached_limb_bone_idx(skeleton, cache, "t_r", RIGHT_TOE_BONE_CANDIDATES)
			if sh_i >= 0 and (f_i >= 0 or t_i >= 0):
				var prox := get_skeleton_bone_world_pos(skeleton, sh_i)
				var foot_p := get_skeleton_bone_world_pos(skeleton, f_i if f_i >= 0 else t_i)
				var toe_p := get_skeleton_bone_world_pos(skeleton, t_i) if t_i >= 0 else foot_p
				if prox.is_finite() and foot_p.is_finite():
					var toe_dir := (toe_p - foot_p) if (t_i >= 0 and toe_p.is_finite() and toe_p.distance_squared_to(foot_p) > 0.0004) else (foot_p - prox)
					var t_n := toe_dir.normalized() if toe_dir.length_squared() > 0.0004 else Vector3.FORWARD
					var base_tip := toe_p if (t_i >= 0 and toe_p.is_finite()) else foot_p
					return [prox, base_tip + t_n * 0.16]
		"left_foot":
			var sh_i := resolve_cached_limb_bone_idx(skeleton, cache, "sh_l", LEFT_SHIN_BONE_CANDIDATES)
			var f_i := resolve_cached_limb_bone_idx(skeleton, cache, "f_l", LEFT_FOOT_BONE_CANDIDATES)
			var t_i := resolve_cached_limb_bone_idx(skeleton, cache, "t_l", LEFT_TOE_BONE_CANDIDATES)
			if sh_i >= 0 and (f_i >= 0 or t_i >= 0):
				var prox := get_skeleton_bone_world_pos(skeleton, sh_i)
				var foot_p := get_skeleton_bone_world_pos(skeleton, f_i if f_i >= 0 else t_i)
				var toe_p := get_skeleton_bone_world_pos(skeleton, t_i) if t_i >= 0 else foot_p
				if prox.is_finite() and foot_p.is_finite():
					var toe_dir := (toe_p - foot_p) if (t_i >= 0 and toe_p.is_finite() and toe_p.distance_squared_to(foot_p) > 0.0004) else (foot_p - prox)
					var t_n := toe_dir.normalized() if toe_dir.length_squared() > 0.0004 else Vector3.FORWARD
					var base_tip := toe_p if (t_i >= 0 and toe_p.is_finite()) else foot_p
					return [prox, base_tip + t_n * 0.16]
		_:
			var fa_d := resolve_cached_limb_bone_idx(skeleton, cache, "fa_r", RIGHT_FOREARM_BONE_CANDIDATES)
			var h_d := resolve_cached_limb_bone_idx(skeleton, cache, "h_r", RIGHT_HAND_BONE_CANDIDATES)
			if fa_d >= 0 and h_d >= 0:
				var prox := get_skeleton_bone_world_pos(skeleton, fa_d)
				var hand_p := get_skeleton_bone_world_pos(skeleton, h_d)
				if prox.is_finite() and hand_p.is_finite():
					var h_dir := (hand_p - prox)
					var h_n := h_dir.normalized() if h_dir.length_squared() > 0.0004 else Vector3.FORWARD
					return [prox, hand_p + h_n * 0.14]
	return []


static func get_hit_zone_world_point(skeleton: Skeleton3D, rig_global_position: Vector3, zone: String) -> Vector3:
	var base := rig_global_position + Vector3(0.0, 1.0, 0.0)
	if skeleton == null or not skeleton.is_inside_tree():
		return base
	var names: PackedStringArray
	match zone:
		"head":
			names = PackedStringArray(["DEF-head", "DEF-neck"])
		"low":
			names = PackedStringArray(["DEF-foot.L", "DEF-foot.R", "DEF-shin.L", "DEF-shin.R"])
		"launcher":
			names = PackedStringArray(["DEF-spine.002", "DEF-spine.003"])
		"slam":
			names = PackedStringArray(["DEF-spine.002", "DEF-spine.003"])
		_:
			names = PackedStringArray(["DEF-spine.001", "DEF-spine.002"])
	var acc := Vector3.ZERO
	var cnt := 0
	for n in names:
		var bi := find_rig_bone(skeleton, n)
		if bi >= 0:
			acc += (skeleton.global_transform * skeleton.get_bone_global_pose(bi)).origin
			cnt += 1
	return acc / float(cnt) if cnt > 0 else base


static func contact_limb_bone(skeleton: Skeleton3D, limb: String, use_toe_tip: bool) -> int:
	if skeleton == null:
		return -1
	match limb:
		"left_hand":
			return find_rig_bone(skeleton, "DEF-hand.L")
		"right_hand":
			return find_rig_bone(skeleton, "DEF-hand.R")
		"left_foot":
			if use_toe_tip:
				var tl := find_rig_bone(skeleton, "DEF-toe.L")
				if tl >= 0:
					return tl
			return find_rig_bone(skeleton, "DEF-foot.L")
		"right_foot":
			if use_toe_tip:
				var tr := find_rig_bone(skeleton, "DEF-toe.R")
				if tr >= 0:
					return tr
			return find_rig_bone(skeleton, "DEF-foot.R")
		"left_knee":
			return find_rig_bone(skeleton, "DEF-shin.L")
		"right_knee":
			return find_rig_bone(skeleton, "DEF-shin.R")
	return -1


static func build_leg_ik_bones(skeleton: Skeleton3D) -> PackedInt32Array:
	var bones := PackedInt32Array()
	for n in ["DEF-thigh.L", "DEF-shin.L", "DEF-foot.L", "DEF-toe.L", "DEF-thigh.R", "DEF-shin.R", "DEF-foot.R", "DEF-toe.R"]:
		bones.append(find_rig_bone(skeleton, n))
	return bones


static func compute_plant_ankle_dy_sk(skeleton: Skeleton3D, leg_ik_bones: PackedInt32Array, fallback_dy: float = 0.10) -> float:
	if skeleton != null and leg_ik_bones.size() >= 4 and leg_ik_bones[2] >= 0 and leg_ik_bones[3] >= 0:
		var fr: Vector3 = skeleton.get_bone_global_rest(leg_ik_bones[2]).origin
		var tr: Vector3 = skeleton.get_bone_global_rest(leg_ik_bones[3]).origin
		return clampf(fr.y - tr.y, 0.05, 0.16)
	return fallback_dy


static func bone_world(skeleton: Skeleton3D, bi: int) -> Vector3:
	return (skeleton.global_transform * skeleton.get_bone_global_pose(bi)).origin


# Pre-multiply a bone's skeleton-space rotation by r (about its own origin) while keeping its parent intact.
static func rotate_bone_global(skeleton: Skeleton3D, bi: int, r: Quaternion) -> void:
	if skeleton == null:
		return
	var pi := skeleton.get_bone_parent(bi)
	var pq := Quaternion.IDENTITY
	if pi >= 0:
		pq = skeleton.get_bone_global_pose(pi).basis.orthonormalized().get_rotation_quaternion()
	var lq: Quaternion = skeleton.get_bone_pose_rotation(bi)
	skeleton.set_bone_pose_rotation(bi, (pq.inverse() * r * pq * lq).normalized())


static func arc_quat(from_v: Vector3, to_v: Vector3) -> Quaternion:
	if from_v.length_squared() < 1e-8 or to_v.length_squared() < 1e-8:
		return Quaternion.IDENTITY
	var a := from_v.normalized()
	var b := to_v.normalized()
	if a.dot(b) > 0.99999:
		return Quaternion.IDENTITY
	if a.dot(b) < -0.9999:
		var ax := a.cross(Vector3.UP)
		if ax.length_squared() < 1e-6:
			ax = a.cross(Vector3.RIGHT)
		return Quaternion(ax.normalized(), PI)
	return Quaternion(a, b)


# Rotate bone `bi` about its origin so its child `ci` reaches world height `target_y` (keeps horizontal heading & length).
static func aim_segment_to_world_height(
	skeleton: Skeleton3D,
	rig_global_transform: Transform3D,
	bi: int,
	ci: int,
	target_y: float,
	blend: float = 1.0,
	fallback_dir: Vector3 = Vector3.ZERO
) -> void:
	if skeleton == null or bi < 0 or ci < 0 or blend <= 0.001:
		return
	var sk_xf: Transform3D = skeleton.global_transform
	var p_sk: Vector3 = skeleton.get_bone_global_pose(bi).origin
	var c_sk: Vector3 = skeleton.get_bone_global_pose(ci).origin
	var p_w: Vector3 = sk_xf * p_sk
	var c_w: Vector3 = sk_xf * c_sk
	var seg: Vector3 = c_w - p_w
	var seg_len: float = seg.length()
	if seg_len < 0.01:
		return
	var dy: float = clampf(lerpf(c_w.y, target_y, blend) - p_w.y, -seg_len * 0.995, seg_len * 0.995)
	var hz := Vector3(seg.x, 0.0, seg.z)
	if hz.length_squared() < 1e-5:
		hz = fallback_dir if fallback_dir.length_squared() > 1e-5 else rig_global_transform.basis.z
		hz.y = 0.0
	var dest_w: Vector3 = p_w + hz.normalized() * sqrt(maxf(0.0, seg_len * seg_len - dy * dy)) + Vector3(0.0, dy, 0.0)
	var dest_sk: Vector3 = sk_xf.affine_inverse() * dest_w
	rotate_bone_global(skeleton, bi, arc_quat(c_sk - p_sk, dest_sk - p_sk))


# Analytic two-bone (thigh/shin) IK in skeleton space toward a world-space ankle target; knee bends in its current plane.
static func solve_leg_two_bone(skeleton: Skeleton3D, th: int, sh: int, ft: int, target_w: Vector3, blend: float) -> void:
	if skeleton == null or th < 0 or sh < 0 or ft < 0 or blend <= 0.001:
		return
	var sk_xf: Transform3D = skeleton.global_transform
	var foot_gq: Quaternion = skeleton.get_bone_global_pose(ft).basis.orthonormalized().get_rotation_quaternion()
	var h: Vector3 = skeleton.get_bone_global_pose(th).origin
	var k: Vector3 = skeleton.get_bone_global_pose(sh).origin
	var a: Vector3 = skeleton.get_bone_global_pose(ft).origin
	var t_sk: Vector3 = sk_xf.affine_inverse() * target_w
	t_sk = a.lerp(t_sk, clampf(blend, 0.0, 1.0))
	var l1: float = h.distance_to(k)
	var l2: float = k.distance_to(a)
	var to_t: Vector3 = t_sk - h
	if to_t.length_squared() < 1e-6 or l1 < 0.01 or l2 < 0.01:
		return
	var d: float = clampf(to_t.length(), absf(l1 - l2) + 0.004, l1 + l2 - 0.004)
	var u: Vector3 = to_t.normalized()
	var pole: Vector3 = (k - h) - u * (k - h).dot(u)
	if pole.length_squared() < 0.0004:
		var fwd_sk := Vector3(0.0, 0.25, 1.0)
		pole = fwd_sk - u * fwd_sk.dot(u)
		if pole.length_squared() < 1e-6:
			return
	pole = pole.normalized()
	var ca: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var hgt: float = sqrt(maxf(0.0, l1 * l1 - ca * ca))
	var k2: Vector3 = h + u * ca + pole * hgt
	rotate_bone_global(skeleton, th, arc_quat(k - h, k2 - h))
	var kn: Vector3 = skeleton.get_bone_global_pose(sh).origin
	var an: Vector3 = skeleton.get_bone_global_pose(ft).origin
	rotate_bone_global(skeleton, sh, arc_quat(an - kn, (h + u * d) - kn))
	# Keep the foot's prior world orientation (no ankle snapping from the knee correction).
	var shq: Quaternion = skeleton.get_bone_global_pose(sh).basis.orthonormalized().get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(ft, (shq.inverse() * foot_gq).normalized())


static func plant_ankle_height_w(skeleton: Skeleton3D, plant_ankle_dy_sk: float) -> float:
	var sy: float = skeleton.global_transform.basis.get_scale().y
	return 0.042 + plant_ankle_dy_sk * sy


# Contact-fit: slide the body along its facing so the strike limb meets the victim's hit-zone surface
# while guaranteeing attacker head/chest NEVER penetrates into the victim's torso.
# Returns Vector3(desired_z, updated_fit_hold_z, last_contact_gap).
static func apply_contact_fit(
	skeleton: Skeleton3D,
	rig_global_transform: Transform3D,
	body_pivot: Node3D,
	contact_fit_active: bool,
	contact_fit_point: Vector3,
	contact_fit_surface: float,
	contact_fit_limb: String,
	use_toe_tip: bool,
	contact_victim_origin: Vector3,
	contact_min_torso_sep: float,
	fit_hold_z: float,
	fit_w: float,
	max_fwd: float,
	attack_phase: String,
	phase_prog: float
) -> Vector3:
	var out_gap: float = -1.0
	var out_hold: float = fit_hold_z
	var desired_z: float = 0.0
	var fwd: Vector3 = rig_global_transform.basis.z
	fwd.y = 0.0
	var has_fwd: bool = fwd.length_squared() > 1e-6
	if has_fwd:
		fwd = fwd.normalized()
	if contact_fit_active and fit_w > 0.001 and skeleton != null and has_fwd:
		var bi := contact_limb_bone(skeleton, contact_fit_limb, use_toe_tip)
		if bi >= 0:
			var c_w: Vector3 = bone_world(skeleton, bi)
			var gap: float = (contact_fit_point - c_w).dot(fwd) - contact_fit_surface
			out_gap = gap
			desired_z = clampf(gap, -0.34, max_fwd) * clampf(fit_w, 0.0, 1.0)
			if attack_phase == "active":
				out_hold = desired_z
	if desired_z == 0.0 and attack_phase == "recovery" and absf(out_hold) > 0.001:
		desired_z = out_hold * clampf(1.0 - phase_prog * 1.35, 0.0, 1.0)
	elif desired_z == 0.0 and attack_phase != "active":
		out_hold = 0.0
	# Torso/head non-penetration cap during active & recovery frames:
	if contact_min_torso_sep > 0.01 and skeleton != null and has_fwd and attack_phase in ["active", "recovery"]:
		var max_front_proj: float = contact_victim_origin.dot(fwd) - contact_min_torso_sep
		var cur_front_proj: float = -1e9
		for t_bn in ["DEF-spine.003", "DEF-head", "DEF-spine.002"]:
			var t_bi := find_rig_bone(skeleton, t_bn)
			if t_bi >= 0:
				cur_front_proj = maxf(cur_front_proj, bone_world(skeleton, t_bi).dot(fwd))
		if cur_front_proj > -1e8 and (cur_front_proj + desired_z) > max_front_proj:
			desired_z -= (cur_front_proj + desired_z) - max_front_proj
			desired_z = maxf(desired_z, -0.45)
	if absf(desired_z) > 0.0005:
		body_pivot.position.z += desired_z
	return Vector3(desired_z, out_hold, out_gap)


# Ground-contact leg pass (runs BEFORE safety floor clamp so crouched sweeps & kneels keep exact pelvis height).
# Returns Vector2(applied_kneel_dy, 1.0 if kneel was applied else 0.0).
static func apply_ground_contact_legs(
	skeleton: Skeleton3D,
	rig_global_transform: Transform3D,
	rig_global_position: Vector3,
	body_pivot: Node3D,
	leg_ik_bones: PackedInt32Array,
	plant_ankle_dy_sk: float,
	mode_l: int,
	mode_r: int,
	h_l: float,
	h_r: float,
	w: float
) -> Vector2:
	var floor_y: float = rig_global_position.y
	var w_c: float = clampf(w, 0.0, 1.0)
	var fwd_w: Vector3 = rig_global_transform.basis.z
	fwd_w.y = 0.0
	if fwd_w.length_squared() < 1e-6:
		fwd_w = Vector3.BACK
	else:
		fwd_w = fwd_w.normalized()
	# 1) Kneel: drop/raise the whole body so the kneeling knee joint rests cleanly on the floor.
	var kneel_result := Vector2(0.0, 0.0)
	var kneel_side: int = 0 if mode_l == LEG_IK_KNEEL else (4 if mode_r == LEG_IK_KNEEL else -1)
	if kneel_side >= 0:
		var knee_w: Vector3 = bone_world(skeleton, leg_ik_bones[kneel_side + 1])
		var knee_floor_h: float = 0.068 * skeleton.global_transform.basis.get_scale().y
		var dy: float = clampf((floor_y + knee_floor_h) - knee_w.y, -0.62, 0.30) * w_c
		body_pivot.position.y += dy
		kneel_result = Vector2(dy, 1.0)
	var plant_h: float = plant_ankle_height_w(skeleton, plant_ankle_dy_sk)
	for side in [0, 4]:
		var mode: int = mode_l if side == 0 else mode_r
		var h_extra: float = h_l if side == 0 else h_r
		var th: int = leg_ik_bones[side]
		var sh: int = leg_ik_bones[side + 1]
		var ft: int = leg_ik_bones[side + 2]
		var toe: int = leg_ik_bones[side + 3]
		match mode:
			LEG_IK_PLANT:
				var a_w: Vector3 = bone_world(skeleton, ft)
				var tgt_y: float = floor_y + plant_h + maxf(0.0, h_extra)
				solve_leg_two_bone(skeleton, th, sh, ft, Vector3(a_w.x, tgt_y, a_w.z), w_c)
				if toe >= 0:
					aim_segment_to_world_height(skeleton, rig_global_transform, ft, toe, floor_y + 0.042, w_c, fwd_w)
			LEG_IK_HEIGHT:
				var tgt_y2: float = floor_y + maxf(0.06, h_extra)
				aim_segment_to_world_height(skeleton, rig_global_transform, th, ft, tgt_y2, w_c, fwd_w)
				if toe >= 0:
					aim_segment_to_world_height(skeleton, rig_global_transform, ft, toe, floor_y + maxf(0.044, h_extra - 0.038), w_c, fwd_w)
			LEG_IK_KNEEL:
				# Shin lies horizontally back along the floor (NO floating runner foot!) with toes resting on floor.
				aim_segment_to_world_height(skeleton, rig_global_transform, sh, ft, floor_y + maxf(0.088, h_extra), w_c, -fwd_w)
				if toe >= 0:
					aim_segment_to_world_height(skeleton, rig_global_transform, ft, toe, floor_y + 0.042, w_c, -fwd_w)
	return kneel_result


# Universal Zero-GC Real-Time Foot-Bone Floor Grounding Safety Clamp + DC/DX hard-brake foot lock.
# Returns the delta to add to `_applied_kneel_dy`.
static func apply_floor_foot_clamp_and_lock(
	skeleton: Skeleton3D,
	body_pivot: Node3D,
	rig_global_y: float,
	floor_foot_bone_ids: PackedInt32Array,
	state: int,
	attack_phase: String,
	attack_id: String,
	phase_progress: float,
	is_kneel: bool
) -> float:
	if floor_foot_bone_ids.is_empty():
		return 0.0
	var sk_xf_c: Transform3D = skeleton.global_transform
	var min_foot_y: float = 999.0
	for fbi in floor_foot_bone_ids:
		var fp_y: float = (sk_xf_c * skeleton.get_bone_global_pose(fbi).origin).y - rig_global_y
		if fp_y < min_foot_y:
			min_foot_y = fp_y
	if min_foot_y < 0.040:
		var lift_dy: float = clampf(0.040 - min_foot_y, 0.0, 0.55)
		body_pivot.position.y += lift_dy
		if is_kneel:
			return lift_dy
		return 0.0
	elif state == 4 and attack_phase == "recovery" and (attack_id == "d_c" or attack_id == "d_x" or attack_id == "dash_c" or attack_id == "dash_x") and min_foot_y > 0.14:
		# Grounded DC/DX hard-brake foot lock: eliminates any airborne floating residue during Recovery!
		var drop_w: float = clampf(phase_progress * 1.4, 0.25, 1.0)
		var drop_dy: float = clampf((min_foot_y - 0.08) * drop_w, 0.0, 0.45)
		body_pivot.position.y -= drop_dy
		return -drop_dy
	return 0.0


# Ukemi roll floor lift: prevents head/shoulders sinking into the floor during roll blend-out.
static func apply_ukemi_roll_floor_lift(skeleton: Skeleton3D, body_pivot: Node3D, rig_global_y: float) -> void:
	# ponytail: scans every DEF- bone (~150) only during the 0.42s roll; cache indices if this ever spreads to other states
	var floor_y: float = rig_global_y + body_pivot.position.y
	var low_y: float = INF
	for bi in skeleton.get_bone_count():
		var bn: String = skeleton.get_bone_name(bi)
		if bn.begins_with("DEF-") and not (bn.contains("f_") or bn.contains("toe") or bn.contains("thumb") or bn.contains("palm")):
			low_y = minf(low_y, (skeleton.global_transform * skeleton.get_bone_global_pose(bi).origin).y - floor_y)
	if low_y < 0.06:
		body_pivot.position.y = maxf(body_pivot.position.y, 0.06 - low_y)


# Universal ALL-HERO Attack HIPS Yaw Stabilizer: keeps attacks from twisting sideways/backward.
static func apply_attack_hips_yaw_stabilizer(skeleton: Skeleton3D, body_pivot: Node3D, sh_l_i: int, sh_r_i: int) -> void:
	if sh_l_i >= 0 and sh_r_i >= 0:
		var p_l: Vector3 = body_pivot.transform * skeleton.get_bone_global_pose(sh_l_i).origin
		var p_r: Vector3 = body_pivot.transform * skeleton.get_bone_global_pose(sh_r_i).origin
		var sh_vec: Vector3 = p_l - p_r
		sh_vec.y = 0.0
		if sh_vec.length_squared() > 0.002:
			var chest_fwd: Vector3 = sh_vec.cross(Vector3.UP).normalized()
			var net_yaw: float = atan2(chest_fwd.x, chest_fwd.z)
			var max_net_yaw: float = 0.45
			if absf(net_yaw) > max_net_yaw:
				var fix_yaw: float = net_yaw - clampf(net_yaw, -max_net_yaw, max_net_yaw)
				body_pivot.rotation.y = wrapf(body_pivot.rotation.y - fix_yaw, -PI, PI)
