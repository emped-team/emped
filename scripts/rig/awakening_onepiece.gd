extends RefCounted

# Sculpted Anime 3D Awakening Transformations for One Piece Characters
# (Gear 5 Nika, Admiral Logia x3, Haki Emperor x5 — excludes Kaido which has dedicated modules)
# WebGL2 (gl_compatibility) 100% safe: uses RigMeshBuilder SurfaceTool ArrayMesh + toon/aura shaders.

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")
const _EMPTY_ARR: Array = []

# Pre-allocated static tables so animate() never allocates Arrays/Objects per frame.
const G5_GATLING_IDS := ["z_gatling", "c3", "z_flame"]
const G5_AXE_IDS := ["j_z_axe", "x3", "air_x"]
const G5_KICK_IDS := ["c4", "d_x", "air_c"]
const G5_UPPER_IDS := ["x2", "cx_branch", "charge_break"]
const G5_SWEEP_IDS := ["x1", "guard_counter"]
const G5_PISTOL_IDS := ["a_s_pistol", "d_z_jet"]
const G5_LEFT_IDS := ["c1", "c5", "d_c"]
const ASHURA_TATSUMAKI_IDS := ["a_b_tatsumaki", "d_z_asura", "z_sanzen"]
const ASHURA_OVERHEAD_IDS := ["x3", "j_z_wind", "air_x", "x2"]
const ACE_EMPEROR_IDS := ["z_emperor", "a_b_storm", "j_z_meteor"]
const SHANKS_BURST_IDS := ["z_kamusari", "a_b_shanks_haki", "d_z_gryphon", "j_z_haki_dive"]
const LAW_PIERCE_IDS := ["z_gamma", "a_b_radio", "d_z_injection", "j_z_takt"]
const GRAV_PULL_IDS := ["a_s_pull", "a_s_bansho"]
const GRAV_SMASH_IDS := ["a_b_smash", "j_z_hammer", "z_hammer", "x3", "a_b_shinra", "j_z_shinra", "z_chibaku"]
const LAW_GYRO_SPINS: Array[Vector3] = [
	Vector3(0.95, 1.45, 0.55),
	Vector3(-1.35, 0.72, 1.25),
	Vector3(0.68, -1.55, -1.05),
]


static func _with_noise(mat: ShaderMaterial) -> ShaderMaterial:
	var tex: Texture2D = MB.load_cached_texture(MB.FLAME_WISPS_NOISE_PATH)
	if tex != null:
		mat.set_shader_parameter("noise_tex", tex)
		mat.set_shader_parameter("use_noise_tex", 1.0)
	return mat


static func _attach_refs(rig: Node, parts: Dictionary, attach_l: Node3D, attach_r: Node3D, attach_torso: Node3D = null) -> void:
	parts["attach_l_node"] = attach_l
	parts["attach_r_node"] = attach_r
	parts["attach_torso_node"] = attach_torso
	if rig != null:
		parts["hand_l_ref"] = rig.get("left_hand_attach") as Node3D
		parts["hand_r_ref"] = rig.get("right_hand_attach") as Node3D
		parts["torso_ref"] = rig.get("accessory_torso_attach") as Node3D


static func _sync_pair(node: Node3D, ref: Node3D, root_node: Node3D) -> void:
	if is_instance_valid(node) and is_instance_valid(ref) and is_instance_valid(root_node):
		if root_node.is_inside_tree() and ref.is_inside_tree():
			node.global_transform = ref.global_transform


static func _sync_attached_parts(parts: Dictionary) -> void:
	var r_node: Node3D = parts.get("root", null) as Node3D
	_sync_pair(parts.get("attach_l_node") as Node3D, parts.get("hand_l_ref") as Node3D, r_node)
	_sync_pair(parts.get("attach_r_node") as Node3D, parts.get("hand_r_ref") as Node3D, r_node)
	_sync_pair(parts.get("attach_torso_node") as Node3D, parts.get("torso_ref") as Node3D, r_node)


static func build(
	root: Node3D,
	rig: Node,
	form_id: String,
	accent_col: Color,
	accessory_id: int
) -> Dictionary:
	var result: Dictionary = {
		"hide_human_body": false,
		"rig_scale": 1.05,
		"hover_y": 0.04,
		"chains": [],
		"orbiters": [],
		"anim_parts": {},
		"palette": {},
		"custom_animate": animate,
	}

	if form_id == "gear5_nika":
		_build_gear5_nika(root, result)
	elif form_id == "admiral_logia":
		match accessory_id:
			CSD.AccessoryId.ADMIRAL_ICE:
				_build_admiral_ice(root, result, rig)
			CSD.AccessoryId.ADMIRAL_LIGHT:
				_build_admiral_light(root, result, rig)
			_:
				_build_admiral_magma(root, result, rig)
	else:
		match accessory_id:
			CSD.AccessoryId.WIND_KATANA:
				_build_zoro_ashura(root, result)
			CSD.AccessoryId.FLAME_GAUNTLET:
				_build_ace_dai_enkai(root, result)
			CSD.AccessoryId.OP_SHANKS:
				_build_shanks_haki(root, result)
			CSD.AccessoryId.OP_LAW:
				_build_law_kroom(root, result)
			CSD.AccessoryId.GRAVITY_HAMMER:
				_build_gravity_emperor(root, result, accent_col, true)
			_:
				_build_gravity_emperor(root, result, accent_col, false)

	(result["anim_parts"] as Dictionary)["root"] = root
	_disable_shadows_recursive(root)
	return result


# =============================================================================
# 1. LUFFY — GEAR 5 SUN GOD NIKA
# =============================================================================
static func _build_gear5_nika(root: Node3D, res: Dictionary) -> void:
	res["replace_human_visual"] = true
	res["hide_human_body"] = false
	res["rig_scale"] = 1.08
	res["hover_y"] = 0.04
	res["palette"] = {
		"primary": Color.html("#FAF9FF"),
		"rim": Color.html("#E3C8FF"),
		"secondary": Color.html("#C6BFE6"),
		"hair": Color.html("#FAF9FF"),
		"pants": Color.html("#FAF9FF"),
		"inner": Color.html("#9B4CE0"),
		"iris": Color.html("#D91E5B"),
		"iris_emit": Color.html("#D91E5B"),
	}

	var outline_col: Color = Color.html("#1C1726")
	var skin_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#DF956B"),
		Color.html("#AA5E40"),
		Color(1.0, 0.90, 0.80),
		0.18,
		0.011,
		outline_col,
		0.05
	)
	var scar_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#B86258"),
		Color.html("#88423A"),
		Color(1.0, 0.78, 0.72),
		0.10,
		0.003,
		outline_col,
		0.06
	)
	var white_cel_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#FAF9FF"),
		Color.html("#C6BFE6"),
		Color(1.0, 0.98, 0.94),
		0.24,
		0.012,
		outline_col,
		0.22
	)
	var hagoromo_mat: ShaderMaterial = _with_noise(MB.make_homuragumo_mat(
		Color.html("#D2CAE8"),
		Color.html("#F8F6FF"),
		Color.html("#FFFFFF"),
		1.65,
		1.85
	).duplicate(false) as ShaderMaterial)
	hagoromo_mat.set_shader_parameter("swirl_scale", 1.35)
	hagoromo_mat.set_shader_parameter("cel_rim_sharpness", 0.78)
	hagoromo_mat.set_shader_parameter("scroll_speed", Vector2(-0.42, -0.35))
	var nika_radiance_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.95, 0.24, 0.42, 0.24),
		Color(1.0, 0.76, 0.88, 0.56),
		Color(1.0, 0.98, 1.0, 0.92),
		2.0,
		1.95,
		0.22,
		0.15,
		0.0,
		0.0,
		Vector2(0.18, -1.15)
	))
	var hair_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#FAF9FF"),
		Color.html("#C6BFE6"),
		Color(1.0, 0.98, 0.94),
		0.24,
		0.010,
		outline_col,
		0.22
	)
	var sash_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#7934B8"),
		Color.html("#451875"),
		Color(0.75, 0.52, 0.95),
		0.22,
		0.011,
		outline_col,
		0.06
	)
	var teeth_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#FFFFFF"),
		Color.html("#E6E2F5"),
		Color.WHITE,
		0.12,
		0.003,
		outline_col,
		0.45
	)
	var eye_red_mat: ShaderMaterial = MB.make_cel_mat(
		Color.html("#D91E5B"),
		Color.html("#B01046"),
		Color(1.0, 0.45, 0.65),
		0.15,
		0.002,
		outline_col,
		0.65
	)
	var dark_ink_mat: ShaderMaterial = MB.make_cel_mat(
		outline_col,
		outline_col,
		outline_col,
		0.0,
		0.002,
		outline_col,
		0.02
	)
	var spark_mat: StandardMaterial3D = MB.make_glow_mat(Color.html("#E3C8FF"), 2.2, 0.96, 0.0)
	var haki_red_mat: StandardMaterial3D = MB.make_glow_mat(Color.html("#D91E5B"), 2.4, 0.95, 0.0)

	# -----------------------------------------------------------------
	# 1) FULL SCULPTED RUBBER-HOSE GEAR 5 LUFFY BODY (y=-0.90 ground)
	# -----------------------------------------------------------------
	var body_root := Node3D.new()
	body_root.name = "Gear5BodyRoot"
	root.add_child(body_root)

	# Bare Torso (sculpted athletic chest -> trim waist)
	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.02, 0.0),
		Vector3(0.0, 0.12, 0.01),
		Vector3(0.0, 0.27, 0.015),
		Vector3(0.0, 0.39, 0.005),
		Vector3(0.0, 0.46, 0.0),
	])
	var torso_rads := PackedFloat32Array([0.115, 0.105, 0.142, 0.128, 0.056])
	var torso_mesh: ArrayMesh = MB.build_lofted_tube(torso_pts, torso_rads, 14, true, true, Vector2(1.36, 0.88))
	MB.add_mesh(body_root, torso_mesh, skin_mat)

	# Chest X-Scar (clean curved ribbon bands across sternum)
	for s_dir in [-1.0, 1.0]:
		var sd: float = float(s_dir)
		var scar_pts := PackedVector3Array([
			Vector3(-0.052 * sd, 0.18, 0.124),
			Vector3(0.0, 0.25, 0.135),
			Vector3(0.052 * sd, 0.32, 0.124),
		])
		var scar_mesh: ArrayMesh = MB.build_ribbon_strip(scar_pts, PackedFloat32Array([0.010, 0.013, 0.010]), false)
		MB.add_mesh(body_root, scar_mesh, scar_mat)

	# Clean Open White Sleeveless Vest (back shell + clean open front shoulder straps proud of chest!)
	var vest_back := MB.build_curved_plate(0.205, 0.144, 186.0, 0.40, 0.020, 12, 5, 0.024)
	MB.add_mesh(body_root, vest_back, white_cel_mat, Vector3(0.0, 0.22, -0.015), Vector3(0.0, 180.0, 0.0))
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var strap := MB.build_lofted_tube(
			PackedVector3Array([
				Vector3(side * 0.118, 0.04, 0.115),
				Vector3(side * 0.132, 0.23, 0.136),
				Vector3(side * 0.125, 0.39, 0.088),
				Vector3(side * 0.102, 0.43, -0.065),
			]),
			PackedFloat32Array([0.042, 0.042, 0.036, 0.032]), 8, true, true, Vector2(1.45, 0.45)
		)
		MB.add_mesh(body_root, strap, white_cel_mat)

	# Purple Waist Sash + Knotted Trailing Ties (#9B4CE0 / #5F2499)
	var sash_ring: ArrayMesh = MB.build_band_ring(0.158, 0.118, 0.115, 0.026, 18)
	MB.add_mesh(body_root, sash_ring, sash_mat, Vector3(0.0, 0.01, 0.0))
	var knot_mesh: ArrayMesh = MB.build_lofted_tube(
		PackedVector3Array([Vector3(0.0, -0.025, 0.0), Vector3(0.0, 0.025, 0.01)]),
		PackedFloat32Array([0.042, 0.044]), 10, true, true, Vector2(1.2, 0.9)
	)
	MB.add_mesh(body_root, knot_mesh, sash_mat, Vector3(-0.145, 0.005, 0.068))
	for ti in 2:
		var t_off: float = float(ti)
		var tie_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(-0.07 - t_off * 0.03, -0.09, 0.03 + t_off * 0.02),
			Vector3(-0.13 - t_off * 0.05, -0.22, -0.01 + t_off * 0.04),
		])
		var tie_mesh: ArrayMesh = MB.build_ribbon_strip(tie_pts, PackedFloat32Array([0.045, 0.058, 0.024]), true)
		MB.add_mesh(body_root, tie_mesh, sash_mat, Vector3(-0.145, -0.01, 0.068))

	# White Shorts Pelvis Base
	var pelvis_mesh: ArrayMesh = MB.build_lofted_tube(
		PackedVector3Array([Vector3(0.0, -0.15, 0.0), Vector3(0.0, -0.03, 0.0)]),
		PackedFloat32Array([0.165, 0.148]), 14, true, true, Vector2(1.28, 0.92)
	)
	MB.add_mesh(body_root, pelvis_mesh, white_cel_mat)

	# Legs with Puffy White Shorts Cuffs & Bare Feet (soles at y=-0.90)
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	leg_l.position = Vector3(-0.125, -0.09, 0.02)
	leg_l.rotation_degrees = Vector3(-12.0, -10.0, -10.0)
	body_root.add_child(leg_l)

	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	leg_r.position = Vector3(0.125, -0.09, -0.01)
	leg_r.rotation_degrees = Vector3(8.0, 10.0, 10.0)
	body_root.add_child(leg_r)

	var knee_l: Node3D = null
	var knee_r: Node3D = null
	for li in 2:
		var leg_node: Node3D = leg_l if li == 0 else leg_r
		# Baggy short thigh tube down to knee y_local=-0.30
		var short_leg_mesh: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, 0.04, 0.0), Vector3(0.0, -0.15, 0.01), Vector3(0.0, -0.30, 0.0)]),
			PackedFloat32Array([0.095, 0.115, 0.122]), 12, true, true, Vector2(1.05, 1.0)
		)
		MB.add_mesh(leg_node, short_leg_mesh, white_cel_mat)
		# Fluffy scalloped cloud cuff at knee
		var cuff_ring: ArrayMesh = MB.build_band_ring(0.118, 0.114, 0.068, 0.028, 14)
		MB.add_mesh(leg_node, cuff_ring, white_cel_mat, Vector3(0.0, -0.305, 0.0))
		# Articulated knee pivot inside puffy cuff (y_local=-0.30); child shin/foot shifted +0.30 so soles stay at world y=-0.90
		var knee_pivot := Node3D.new()
		knee_pivot.name = "KneeR" if li == 1 else "KneeL"
		knee_pivot.position = Vector3(0.0, -0.30, 0.0)
		leg_node.add_child(knee_pivot)
		if li == 0:
			knee_l = knee_pivot
		else:
			knee_r = knee_pivot
		# Lean sinewy shin down to ankle y_local=-0.43 (was -0.73)
		var shin_mesh: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, 0.01, 0.0), Vector3(0.0, -0.19, 0.015), Vector3(0.0, -0.43, -0.01)]),
			PackedFloat32Array([0.060, 0.056, 0.042]), 10, true, true, Vector2(0.95, 1.05)
		)
		MB.add_mesh(knee_pivot, shin_mesh, skin_mat)
		# Bare Foot pointing forward +Z (bottom sole touches y_local=-0.51 -> world y=-0.90)
		var foot_mesh: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, -0.468, -0.03), Vector3(0.0, -0.474, 0.06), Vector3(0.0, -0.478, 0.145)]),
			PackedFloat32Array([0.046, 0.052, 0.042]), 10, true, true, Vector2(1.15, 0.72)
		)
		MB.add_mesh(knee_pivot, foot_mesh, skin_mat)
		# Sculpted toes fan
		for toe_i in 4:
			var tx: float = (float(toe_i) - 1.5) * 0.020
			var tr: float = 0.014 if toe_i == 0 else 0.010
			var toe_m: ArrayMesh = MB.build_lofted_tube(
				PackedVector3Array([Vector3(tx, -0.485, 0.14), Vector3(tx * 1.08, -0.488, 0.185)]),
				PackedFloat32Array([tr, tr * 0.75]), 7, true, true
			)
			MB.add_mesh(knee_pivot, toe_m, skin_mat)

	# Joyful Elastic Arms (L cheerful open wave, R cocked punch)
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	arm_l.position = Vector3(-0.205, 0.355, 0.0)
	arm_l.rotation_degrees = Vector3(-24.0, 0.0, -42.0) # -Z swings downward arm outward (-X)
	body_root.add_child(arm_l)

	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	arm_r.position = Vector3(0.205, 0.355, 0.0)
	arm_r.rotation_degrees = Vector3(-42.0, -14.0, 46.0) # +Z swings downward arm outward (+X)
	body_root.add_child(arm_r)

	var fore_l: Node3D = null
	var fore_r: Node3D = null
	for ai in 2:
		var is_right: bool = (ai == 1)
		var arm_node: Node3D = arm_r if is_right else arm_l
		var sleeve_m: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, 0.02, 0.0), Vector3(0.0, -0.10, 0.0)]),
			PackedFloat32Array([0.072, 0.082]), 10, true, true
		)
		MB.add_mesh(arm_node, sleeve_m, white_cel_mat)
		var up_arm_m: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, -0.06, 0.0), Vector3(0.0, -0.25, 0.0)]),
			PackedFloat32Array([0.052, 0.044]), 10, true, true
		)
		MB.add_mesh(arm_node, up_arm_m, skin_mat)
		var forearm_pivot := Node3D.new()
		forearm_pivot.name = "Forearm"
		forearm_pivot.position = Vector3(0.0, -0.24, 0.0)
		forearm_pivot.rotation_degrees = Vector3(-64.0, 0.0, 0.0) if is_right else Vector3(-52.0, 12.0, -18.0)
		arm_node.add_child(forearm_pivot)
		if is_right:
			fore_r = forearm_pivot
		else:
			fore_l = forearm_pivot
		var fore_m: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, 0.01, 0.0), Vector3(0.0, -0.21, 0.0)]),
			PackedFloat32Array([0.045, 0.038]), 10, true, true
		)
		MB.add_mesh(forearm_pivot, fore_m, skin_mat)
		# Cartoonish elastic Gear 5 fist
		var fist_r: float = 0.066 if is_right else 0.056
		var fist_m: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, -0.20, -0.01), Vector3(0.0, -0.29, 0.015)]),
			PackedFloat32Array([fist_r * 0.85, fist_r]), 10, true, true, Vector2(1.1, 1.0)
		)
		MB.add_mesh(forearm_pivot, fist_m, skin_mat)

	# -----------------------------------------------------------------
	# 2) EXPRESSIVE JOYFUL NIKA FACE + SWIRLING WHITE FLAME HAIR
	# -----------------------------------------------------------------
	var hair_crown := Node3D.new()
	hair_crown.name = "NikaHeadAndHair"
	hair_crown.position = Vector3(0.0, 0.56, 0.025)
	body_root.add_child(hair_crown)

	# Head ovoid + chin
	var head_m: ArrayMesh = MB.build_lofted_tube(
		PackedVector3Array([
			Vector3(0.0, -0.115, 0.01),
			Vector3(0.0, -0.04, 0.01),
			Vector3(0.0, 0.04, 0.0),
			Vector3(0.0, 0.125, -0.005),
		]),
		PackedFloat32Array([0.078, 0.110, 0.114, 0.095]),
		14, true, true, Vector2(1.06, 0.96)
	)
	MB.add_mesh(hair_crown, head_m, skin_mat)

	# Sculpted ears
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var ear_m: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, -0.028, 0.0), Vector3(0.0, 0.028, 0.0)]),
			PackedFloat32Array([0.020, 0.024]), 8, true, true, Vector2(0.55, 1.0)
		)
		MB.add_mesh(hair_crown, ear_m, skin_mat, Vector3(side * 0.115, -0.004, -0.01), Vector3(0.0, side * 12.0, side * 8.0))

	# Small rounded nose + left cheek scar
	var nose_m: ArrayMesh = MB.build_lofted_tube(
		PackedVector3Array([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.012, 0.028)]),
		PackedFloat32Array([0.016, 0.011]), 8, true, true
	)
	MB.add_mesh(hair_crown, nose_m, skin_mat, Vector3(0.0, -0.008, 0.102))
	var cheek_scar_m: ArrayMesh = MB.build_ribbon_strip(
		PackedVector3Array([Vector3(-0.068, -0.028, 0.096), Vector3(-0.040, -0.034, 0.106)]),
		PackedFloat32Array([0.005, 0.006]), false
	)
	MB.add_mesh(hair_crown, cheek_scar_m, dark_ink_mat)

	# Giant wide joyful U-shaped toothy Nika grin!
	var smile_pts := PackedVector3Array([
		Vector3(-0.056, -0.044, 0.088),
		Vector3(-0.030, -0.062, 0.104),
		Vector3(0.0, -0.068, 0.108),
		Vector3(0.030, -0.062, 0.104),
		Vector3(0.056, -0.044, 0.088),
	])
	MB.add_mesh(hair_crown, MB.build_lofted_tube(smile_pts, PackedFloat32Array([0.008, 0.017, 0.020, 0.017, 0.008]), 8, true, true, Vector2(0.85, 1.15)), teeth_mat)
	# Crisp smile contour rim
	MB.add_mesh(hair_crown, MB.build_ribbon_strip(smile_pts, PackedFloat32Array([0.005, 0.006, 0.006, 0.006, 0.005]), false), dark_ink_mat, Vector3(0.0, 0.0, 0.014))

	# Crimson-Magenta Ring Eyes (#D91E5B) + Fluffy Swirling White Brows
	var eye_flares: Array = []
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var sclera_m: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, 0.0, -0.006), Vector3(0.0, 0.0, 0.008)]),
			PackedFloat32Array([0.024, 0.022]), 12, true, true, Vector2(0.92, 1.16)
		)
		MB.add_mesh(hair_crown, sclera_m, teeth_mat, Vector3(side * 0.044, 0.015, 0.098), Vector3(0.0, side * 18.0, 0.0))
		var iris_ring_m: ArrayMesh = MB.build_band_ring(0.014, 0.014, 0.007, 0.0045, 14)
		var iris_inst: MeshInstance3D = MB.add_mesh(
			hair_crown,
			iris_ring_m,
			eye_red_mat,
			Vector3(side * 0.046, 0.015, 0.107),
			Vector3(90.0, side * 18.0, 0.0)
		)
		eye_flares.append(iris_inst)
		var pupil_m: ArrayMesh = MB.build_lofted_tube(
			PackedVector3Array([Vector3(0.0, 0.0, -0.003), Vector3(0.0, 0.0, 0.004)]),
			PackedFloat32Array([0.007, 0.006]), 8, true, true
		)
		MB.add_mesh(hair_crown, pupil_m, dark_ink_mat, Vector3(side * 0.046, 0.015, 0.110))
		# Fluffy S-curling white cloud eyebrow
		var brow_m: ArrayMesh = MB.build_curved_horn(0.068, 0.014, 0.005, side * 0.032, 0.012, 6, 8)
		MB.add_mesh(
			hair_crown,
			brow_m,
			white_cel_mat,
			Vector3(side * 0.016, 0.048, 0.104),
			Vector3(6.0, side * 14.0, -side * 78.0)
		)

	# Full Crown + Back Hair Base + 9 Swirling White Flame Hair Curls (~0.65x head height above crown)
	var hair_cap_m: ArrayMesh = MB.build_lofted_tube(
		PackedVector3Array([Vector3(0.0, -0.02, -0.025), Vector3(0.0, 0.06, -0.022), Vector3(0.0, 0.14, -0.018)]),
		PackedFloat32Array([0.122, 0.128, 0.095]), 14, true, true, Vector2(1.08, 1.06)
	)
	MB.add_mesh(hair_crown, hair_cap_m, hair_mat)

	var hair_specs: Array = [
		# [pos, rot_deg, length, base_r, curve_x, curve_z]
		[Vector3(0.0, 0.12, -0.01), Vector3(-12.0, 0.0, 0.0), 0.19, 0.068, 0.045, -0.085],
		[Vector3(-0.075, 0.11, 0.01), Vector3(-8.0, 0.0, 26.0), 0.18, 0.060, -0.068, -0.055],
		[Vector3(0.075, 0.11, 0.01), Vector3(-8.0, 0.0, -26.0), 0.18, 0.060, 0.068, -0.055],
		[Vector3(-0.125, 0.065, -0.01), Vector3(-10.0, 0.0, 56.0), 0.16, 0.052, -0.072, -0.040],
		[Vector3(0.125, 0.065, -0.01), Vector3(-10.0, 0.0, -56.0), 0.16, 0.052, 0.072, -0.040],
		[Vector3(-0.06, 0.095, -0.095), Vector3(-48.0, 0.0, 18.0), 0.17, 0.056, -0.045, -0.068],
		[Vector3(0.06, 0.095, -0.095), Vector3(-48.0, 0.0, -18.0), 0.17, 0.056, 0.045, -0.068],
		[Vector3(-0.112, 0.015, 0.03), Vector3(14.0, 0.0, 108.0), 0.11, 0.034, -0.030, 0.025],
		[Vector3(0.112, 0.015, 0.03), Vector3(14.0, 0.0, -108.0), 0.11, 0.034, 0.030, 0.025],
	]
	for hs_v in hair_specs:
		var hs: Array = hs_v as Array
		var sp_mesh: ArrayMesh = MB.build_curved_horn(
			float(hs[2]), float(hs[3]), 0.008, float(hs[4]), float(hs[5]), 7, 10
		)
		MB.add_mesh(hair_crown, sp_mesh, hair_mat, hs[0] as Vector3, hs[1] as Vector3)
	for n_side in [-1.0, 1.0]:
		var ns: float = float(n_side)
		MB.add_mesh(hair_crown, MB.build_curved_horn(0.18, 0.028, 0.005, ns * 0.055, -0.055, 6, 7), hagoromo_mat, Vector3(ns * 0.085, 0.12, -0.02), Vector3(-12.0, 0.0, -ns * 32.0))

	# -----------------------------------------------------------------
	# 3) BUOYANT FLOATING S-LOOP HAGOROMO CLOUD ARCH (~2.0x shoulder width)
	# -----------------------------------------------------------------
	var hagoromo_root := Node3D.new()
	hagoromo_root.name = "Gear5Hagoromo"
	root.add_child(hagoromo_root)

	var scarf_pts := PackedVector3Array()
	var scarf_rads := PackedFloat32Array()
	var sample_count: int = 28
	for i in sample_count + 1:
		var u: float = float(i) / float(sample_count)
		var s: float = (u - 0.5) * 2.0 # -1..+1
		var as_val: float = absf(s)
		var x: float = s * 0.44 + signf(s) * sin(as_val * PI * 0.85) * 0.18
		var y: float = 0.76 - pow(as_val, 1.35) * 0.40 + pow(maxf(0.0, as_val - 0.65), 1.6) * 0.65
		var z: float = -0.34 + pow(as_val, 1.15) * 0.48
		scarf_pts.append(Vector3(x, y, z))

		var tip_taper: float = sin(clampf(u, 0.04, 0.96) * PI)
		var billow: float = 1.0 + 0.18 * sin(u * PI * 9.0)
		var rad: float = (0.022 + 0.056 * pow(tip_taper, 0.50)) * billow
		scarf_rads.append(rad)

	var scarf_mesh: ArrayMesh = MB.build_lofted_tube(scarf_pts, scarf_rads, 14, true, true, Vector2(1.12, 0.96))
	MB.add_mesh(hagoromo_root, scarf_mesh, hagoromo_mat)
	var veil_wids := PackedFloat32Array()
	for _vi in scarf_rads.size():
		veil_wids.append(scarf_rads[_vi] * 2.8)
	MB.add_mesh(hagoromo_root, MB.build_ribbon_strip(scarf_pts, veil_wids, false, false), nika_radiance_mat, Vector3(0.0, 0.02, -0.02))
	for r_side in [-1.0, 1.0]:
		var rs: float = float(r_side)
		MB.add_mesh(root, MB.build_wing_feather(0.68, 0.20, 0.015, 0.06), nika_radiance_mat, Vector3(rs * 0.18, 0.16, -0.22), Vector3(-16.0, rs * 36.0, -rs * 18.0))

	var puffs: Array = []
	var puff_indices: Array[int] = [2, 6, 10, 14, 18, 22, 26]
	for pi in puff_indices.size():
		var idx: int = puff_indices[pi]
		var p_pos: Vector3 = scarf_pts[idx]
		var base_r: float = 0.105 if idx == 14 else (0.088 if (idx == 6 or idx == 22) else 0.072)
		var puff: Node3D = MB.build_cloud_puff(hagoromo_root, hagoromo_mat, p_pos, base_r, 5, float(pi) * 1.15)
		puff.set_meta("base_pos", p_pos)
		puffs.append(puff)

	# -----------------------------------------------------------------
	# 4) COMIC GROUND PUFFS BEHIND HEELS (feet/toes stay visible in front!)
	# -----------------------------------------------------------------
	var ground_puffs: Array = []
	var gp_specs: Array = [
		[Vector3(-0.38, -0.84, -0.14), 0.10],
		[Vector3(0.40, -0.84, -0.14), 0.11],
		[Vector3(-0.22, -0.85, -0.26), 0.09],
		[Vector3(0.24, -0.85, -0.26), 0.09],
	]
	for gi in gp_specs.size():
		var gs: Array = gp_specs[gi] as Array
		var gp: Node3D = MB.build_cloud_puff(root, white_cel_mat, gs[0] as Vector3, float(gs[1]), 4, float(gi) * 2.1 + 0.5)
		gp.set_meta("base_pos", gs[0] as Vector3)
		ground_puffs.append(gp)

	# 4-point comic star sparks (#E3C8FF) around Hagoromo & fists
	var comic_sparks: Array = []
	var spark_positions: Array = [
		Vector3(-0.56, 0.44, 0.14),
		Vector3(0.58, 0.48, 0.12),
		Vector3(-0.46, 0.84, -0.12),
		Vector3(0.46, 0.82, -0.10),
		Vector3(-0.38, -0.34, 0.24),
		Vector3(0.42, -0.28, 0.22),
	]
	for si in spark_positions.size():
		var sp_pivot := Node3D.new()
		sp_pivot.position = spark_positions[si] as Vector3
		root.add_child(sp_pivot)
		var v_star: ArrayMesh = MB.build_faceted_shard(0.11, 0.018, 4, 0.5)
		MB.add_mesh(sp_pivot, v_star, spark_mat, Vector3(0.0, -0.055, 0.0), Vector3(-90.0, 0.0, 0.0))
		MB.add_mesh(sp_pivot, v_star, spark_mat, Vector3(-0.055, 0.0, 0.0), Vector3(0.0, 90.0, 0.0))
		sp_pivot.set_meta("base_pos", sp_pivot.position)
		comic_sparks.append(sp_pivot)

	# Tight crimson-ink Haki crackle accents
	var bolts: Array = []
	for bi in 4:
		var ang: float = (float(bi) / 4.0) * TAU + 0.55
		var bolt_pivot := Node3D.new()
		bolt_pivot.position = Vector3(cos(ang) * 0.44, 0.12 + sin(float(bi) * 1.9) * 0.14, sin(ang) * 0.28 - 0.06)
		bolt_pivot.rotation = Vector3(sin(ang) * 0.35, ang, cos(ang) * 0.30)
		root.add_child(bolt_pivot)
		var bolt_mesh: ArrayMesh = _build_zigzag_bolt(0.42, 0.011, 0.065, float(bi) * 2.1)
		MB.add_mesh(bolt_pivot, bolt_mesh, haki_red_mat)
		var aura_mesh: ArrayMesh = _build_zigzag_bolt(0.44, 0.018, 0.068, float(bi) * 2.1)
		MB.add_mesh(bolt_pivot, aura_mesh, dark_ink_mat)
		bolt_pivot.set_meta("base_rot", bolt_pivot.rotation)
		bolts.append(bolt_pivot)

	res["anim_parts"] = {
		"mode": "gear5_nika",
		"body_root": body_root,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"fore_l": fore_l,
		"fore_r": fore_r,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"knee_l": knee_l,
		"knee_r": knee_r,
		"arm_l_base": arm_l.rotation,
		"arm_r_base": arm_r.rotation,
		"fore_l_base": fore_l.rotation,
		"fore_r_base": fore_r.rotation,
		"leg_l_base": leg_l.rotation,
		"leg_r_base": leg_r.rotation,
		"knee_l_base": knee_l.rotation,
		"knee_r_base": knee_r.rotation,
		"head": hair_crown,
		"head_base_pos": hair_crown.position,
		"hagoromo": hagoromo_root,
		"puffs": puffs,
		"ground_puffs": ground_puffs,
		"hair_crown": hair_crown,
		"eye_flares": eye_flares,
		"comic_sparks": comic_sparks,
		"bolts": bolts,
	}


# =============================================================================
# 2A. ADMIRAL MAGMA (AKAINU) — VOLCANIC OBSIDIAN-MAGMA WINGS & BOULDERS
# =============================================================================
static func _build_admiral_magma(root: Node3D, res: Dictionary, rig: Node) -> void:
	res["rig_scale"] = 1.08
	res["hover_y"] = 0.04
	res["palette"] = {
		"primary": Color(0.22, 0.06, 0.05),
		"rim": Color(1.0, 0.36, 0.04),
		"secondary": Color(0.11, 0.05, 0.05),
		"glove": Color(0.98, 0.26, 0.04),
		"iris": Color(1.0, 0.45, 0.06),
		"iris_emit": Color(1.0, 0.30, 0.02),
	}

	var obsidian_mat: ShaderMaterial = _with_noise(MB.make_obsidian_lava_mat(
		8.5,
		1.05,
		2.25,
		0.018,
		Color(0.03, 0.01, 0.01, 1.0)
	))
	obsidian_mat.set_shader_parameter("magma_flow_speed", 0.52)
	var lava_aura_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.30, 0.03, 0.01, 0.52),
		Color(1.0, 0.28, 0.02, 0.86),
		Color(1.0, 0.88, 0.24, 0.98),
		2.1,
		2.15,
		0.38,
		0.42,
		0.0,
		0.0,
		Vector2(0.08, -1.25)
	))
	var magma_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.38, 0.04), 2.8, 0.96, 0.0)

	# 1) Towering volcanic obsidian-magma jagged wings
	var wing_left := Node3D.new()
	wing_left.name = "MagmaWingLeft"
	wing_left.position = Vector3(-0.20, 0.26, -0.22)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "MagmaWingRight"
	wing_right.position = Vector3(0.20, 0.26, -0.22)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# Sculpted volcanic spine spar
		var spar_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.28, 0.22, -0.14),
			Vector3(side * 0.62, 0.46, -0.26),
			Vector3(side * 0.96, 0.56, -0.34),
		])
		var spar_rads := PackedFloat32Array([0.078, 0.068, 0.052, 0.020])
		MB.add_mesh(wp, MB.build_lofted_tube(spar_pts, spar_rads, 8, true, true), obsidian_mat)

		# 5 towering obsidian jagged spires + nested lava vein shards per wing
		for si in 5:
			var t: float = float(si) / 4.0
			var len_rock: float = lerpf(0.68, 1.08, sin(t * PI * 0.78 + 0.25))
			var rad_rock: float = lerpf(0.088, 0.062, t)
			var base_p := Vector3(
				side * (0.16 + t * 0.72),
				0.08 + t * 0.40 - float(si % 2) * 0.05,
				-0.08 - t * 0.24
			)
			var spread_z: float = -side * (24.0 + t * 52.0)
			var tilt_x: float = -18.0 - t * 14.0
			var spire_mesh: ArrayMesh = MB.build_faceted_shard(len_rock, rad_rock, 5, 0.26)
			MB.add_mesh(wp, spire_mesh, obsidian_mat, base_p, Vector3(tilt_x, side * 12.0, spread_z))

			# Glowing lava vein shard emerging alongside the obsidian spire
			var vein_mesh: ArrayMesh = MB.build_faceted_shard(len_rock * 0.92, rad_rock * 0.82, 5, 0.22)
			MB.add_mesh(
				wp,
				vein_mesh,
				lava_aura_mat,
				base_p + Vector3(side * 0.02, -0.02, 0.03),
				Vector3(tilt_x + 4.0, side * 14.0, spread_z - side * 5.0)
			)

		# Lower jagged basalt pinion blade
		var low_shard: ArrayMesh = MB.build_faceted_shard(0.56, 0.068, 5, 0.28)
		MB.add_mesh(
			wp,
			low_shard,
			obsidian_mat,
			Vector3(side * 0.22, -0.04, -0.10),
			Vector3(-22.0, 0.0, -side * 108.0)
		)
		MB.add_mesh(
			wp,
			MB.build_faceted_shard(0.52, 0.056, 5, 0.25),
			lava_aura_mat,
			Vector3(side * 0.24, -0.05, -0.08),
			Vector3(-18.0, 0.0, -side * 112.0)
		)

	# 2) Glowing volcanic shoulder armor plates
	var pauldrons: Array = []
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var pauldron := Node3D.new()
		pauldron.position = Vector3(side * 0.35, 0.33, 0.0)
		root.add_child(pauldron)
		var plate_shell: ArrayMesh = MB.build_curved_horn(0.28, 0.115, 0.035, side * 0.10, -0.04, 6, 8)
		MB.add_mesh(pauldron, plate_shell, obsidian_mat, Vector3(0.0, -0.04, 0.0), Vector3(0.0, 0.0, -side * 58.0), Vector3(1.15, 1.0, 1.32))
		var ridge_spike: ArrayMesh = MB.build_faceted_shard(0.24, 0.052, 5, 0.30)
		MB.add_mesh(pauldron, ridge_spike, obsidian_mat, Vector3(side * 0.05, 0.04, -0.02), Vector3(-12.0, 0.0, -side * 38.0))
		var lava_trim: ArrayMesh = MB.build_faceted_shard(0.21, 0.046, 5, 0.28)
		MB.add_mesh(pauldron, lava_trim, lava_aura_mat, Vector3(side * 0.03, 0.02, 0.03), Vector3(8.0, 0.0, -side * 46.0))
		pauldron.set_meta("base_pos", pauldron.position)
		pauldron.set_meta("side", side)
		pauldrons.append(pauldron)

	# 3) Floating molten magma boulders orbiting shoulders
	var boulder_ring := Node3D.new()
	boulder_ring.name = "MagmaBoulderOrbit"
	boulder_ring.position = Vector3(0.0, 0.34, 0.0)
	root.add_child(boulder_ring)

	var boulders: Array = []
	for bi in 6:
		var ang: float = (float(bi) / 6.0) * TAU
		var b_node := Node3D.new()
		var rad_orb: float = 0.72 + float(bi % 2) * 0.10
		b_node.position = Vector3(cos(ang) * rad_orb, sin(ang * 2.0) * 0.12, sin(ang) * rad_orb)
		boulder_ring.add_child(b_node)
		var r_sz: float = 0.082 + float(bi % 3) * 0.018
		var chunk_a: ArrayMesh = MB.build_faceted_shard(r_sz * 2.1, r_sz, 5, 0.46)
		var chunk_b: ArrayMesh = MB.build_faceted_shard(r_sz * 1.8, r_sz * 0.9, 5, 0.50)
		MB.add_mesh(b_node, chunk_a, obsidian_mat, Vector3(0.0, -r_sz, 0.0), Vector3(20.0 * float(bi), 35.0 * float(bi), 18.0))
		MB.add_mesh(b_node, chunk_b, lava_aura_mat, Vector3(0.0, -r_sz * 0.85, 0.0), Vector3(-32.0, 48.0 * float(bi), 62.0))
		MB.add_sphere(b_node, r_sz * 0.52, Vector3.ZERO, magma_core_mat)
		b_node.set_meta("base_y", b_node.position.y)
		boulders.append(b_node)

	# 4) Cracked Obsidian-Lava Volcanic Gauntlets & Collared Cuirass synced to character hands & torso
	var gauntlet_l := Node3D.new()
	gauntlet_l.name = "MagmaGauntletL"
	root.add_child(gauntlet_l)
	var gauntlet_r := Node3D.new()
	gauntlet_r.name = "MagmaGauntletR"
	root.add_child(gauntlet_r)
	var magma_cuff: ArrayMesh = MB.build_curved_plate(0.155, 0.155, 230.0, 0.24, 0.024, 7, 3, 0.024, Color(1.0, 1.0, 1.0))
	var magma_knuckle: ArrayMesh = MB.build_faceted_shard(0.14, 0.042, 5, 0.32)
	for gi in 2:
		var gp_node: Node3D = gauntlet_l if gi == 0 else gauntlet_r
		var gs: float = -1.0 if gi == 0 else 1.0
		MB.add_mesh(gp_node, magma_cuff, obsidian_mat, Vector3(0.0, -0.06, 0.0), Vector3(0.0, 180.0, 0.0))
		MB.add_mesh(gp_node, MB.build_band_ring(0.165, 0.165, 0.022, 0.015, 10), lava_aura_mat, Vector3(0.0, -0.15, 0.0))
		MB.add_mesh(gp_node, magma_knuckle, obsidian_mat, Vector3(gs * 0.13, 0.02, 0.06), Vector3(45.0, 0.0, -gs * 28.0))
		MB.add_mesh(gp_node, magma_knuckle, lava_aura_mat, Vector3(0.0, 0.04, 0.14), Vector3(68.0, 0.0, 0.0))

	var magma_torso_armor := Node3D.new()
	magma_torso_armor.name = "MagmaArmorTorso"
	root.add_child(magma_torso_armor)
	var magma_collar: ArrayMesh = MB.build_curved_plate(0.28, 0.25, 150.0, 0.18, 0.024, 8, 3, 0.04, Color(1.0, 0.90, 0.70))
	MB.add_mesh(magma_torso_armor, magma_collar, obsidian_mat, Vector3(0.0, 0.34, 0.02), Vector3(-12.0, 180.0, 0.0))
	MB.add_mesh(magma_torso_armor, MB.build_faceted_shard(0.22, 0.052, 5, 0.35), lava_aura_mat, Vector3(0.0, 0.25, 0.20), Vector3(-18.0, 0.0, 0.0))

	var magma_parts: Dictionary = {
		"mode": "admiral_magma",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"pauldrons": pauldrons,
		"orbit_ring": boulder_ring,
		"boulders": boulders,
	}
	_attach_refs(rig, magma_parts, gauntlet_l, gauntlet_r, magma_torso_armor)
	res["anim_parts"] = magma_parts


# =============================================================================
# 2B. ADMIRAL ICE (AOKIJI) — FROST-PHOENIX ICE WINGS, CROWN HALO & ICICLE LANCES
# =============================================================================
static func _build_admiral_ice(root: Node3D, res: Dictionary, rig: Node) -> void:
	res["rig_scale"] = 1.05
	res["hover_y"] = 0.05
	res["palette"] = {
		"primary": Color(0.22, 0.60, 0.88),
		"rim": Color(0.80, 0.99, 1.0),
		"secondary": Color(0.11, 0.28, 0.50),
		"glove": Color(0.60, 0.94, 1.0),
		"iris": Color(0.58, 0.96, 1.0),
		"iris_emit": Color(0.45, 0.92, 1.0),
	}

	var ice_toon_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.58, 0.92, 1.0),
		Color(0.96, 1.0, 1.0),
		0.80,
		0.015,
		Color(0.06, 0.22, 0.40, 1.0)
	)
	var ice_deep_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.24, 0.68, 0.94),
		Color(0.88, 0.99, 1.0),
		0.72,
		0.015,
		Color(0.04, 0.16, 0.34, 1.0)
	)
	var frost_aura_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.06, 0.28, 0.54, 0.52),
		Color(0.30, 0.88, 1.0, 0.78),
		Color(0.92, 1.0, 1.0, 0.98),
		2.1,
		1.95,
		0.34,
		0.58,
		0.0,
		0.0,
		Vector2(0.08, -0.95)
	))
	frost_aura_mat.set_shader_parameter("pulse_speed", 3.0)

	# 1) Crystalline frost-phoenix ice wings (layered hexagonal faceted crystal blades + icy Fresnel aura)
	var wing_left := Node3D.new()
	wing_left.name = "FrostWingLeft"
	wing_left.position = Vector3(-0.18, 0.26, -0.22)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "FrostWingRight"
	wing_right.position = Vector3(0.18, 0.26, -0.22)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# Curved glacial wing rachis
		var arch_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.26, 0.26, -0.10),
			Vector3(side * 0.58, 0.44, -0.20),
			Vector3(side * 0.90, 0.46, -0.28),
		])
		var arch_rads := PackedFloat32Array([0.056, 0.048, 0.036, 0.012])
		MB.add_mesh(wp, MB.build_lofted_tube(arch_pts, arch_rads, 6, true, true), ice_deep_mat)

		# Primary row: 5 long hexagonal crystal pinions
		for fi in 5:
			var t: float = float(fi) / 4.0
			var len_c: float = lerpf(0.74, 1.12, sin(t * PI * 0.80 + 0.18))
			var pos_c := Vector3(side * (0.14 + t * 0.68), 0.10 + t * 0.34, -0.06 - t * 0.20)
			var rot_c := Vector3(-16.0 - t * 10.0, side * 10.0, -side * (34.0 + t * 48.0))
			var shard_m: ArrayMesh = MB.build_faceted_shard(len_c, 0.064 - t * 0.010, 6, 0.24)
			MB.add_mesh(wp, shard_m, ice_toon_mat, pos_c, rot_c, Vector3(1.0, 1.0, 0.52))
			var aura_m: ArrayMesh = MB.build_faceted_shard(len_c * 1.08, 0.078 - t * 0.010, 6, 0.24)
			MB.add_mesh(wp, aura_m, frost_aura_mat, pos_c + Vector3(0.0, 0.0, -0.015), rot_c, Vector3(1.08, 1.0, 0.58))

		# Secondary lower crystal plume tier (3 blades)
		for si in 3:
			var ts: float = float(si) / 2.0
			var pos_s := Vector3(side * (0.14 + ts * 0.36), -0.02 + ts * 0.10, -0.08 - ts * 0.08)
			var rot_s := Vector3(-20.0, side * 12.0, -side * (96.0 + ts * 22.0))
			MB.add_mesh(wp, MB.build_faceted_shard(0.56 - ts * 0.08, 0.048, 6, 0.25), ice_deep_mat, pos_s, rot_s, Vector3(1.0, 1.0, 0.5))
			MB.add_mesh(wp, MB.build_faceted_shard(0.60 - ts * 0.08, 0.058, 6, 0.25), frost_aura_mat, pos_s, rot_s, Vector3(1.05, 1.0, 0.55))

	# 2) Floating frost-crown halo above head
	var frost_crown := Node3D.new()
	frost_crown.name = "FrostCrownHalo"
	frost_crown.position = Vector3(0.0, 0.89, -0.05)
	root.add_child(frost_crown)
	var crown_band: ArrayMesh = MB.build_band_ring(0.28, 0.28, 0.028, 0.014, 12)
	MB.add_mesh(frost_crown, crown_band, frost_aura_mat)
	for ci in 8:
		var ca: float = (float(ci) / 8.0) * TAU
		var spire_len: float = 0.20 if (ci % 2 == 0) else 0.13
		var sp_m: ArrayMesh = MB.build_faceted_shard(spire_len, 0.026, 6, 0.26)
		MB.add_mesh(
			frost_crown,
			sp_m,
			ice_toon_mat if (ci % 2 == 0) else frost_aura_mat,
			Vector3(cos(ca) * 0.285, 0.0, sin(ca) * 0.285),
			Vector3(sin(ca) * 26.0, 0.0, -cos(ca) * 26.0)
		)

	# 3) Orbiting icicle lances (Partisan spears)
	var lance_ring := Node3D.new()
	lance_ring.name = "IcicleLanceOrbit"
	lance_ring.position = Vector3(0.0, 0.30, 0.0)
	root.add_child(lance_ring)

	var lances: Array = []
	for li in 6:
		var ang: float = (float(li) / 6.0) * TAU
		var lance := Node3D.new()
		lance.position = Vector3(cos(ang) * 0.74, sin(ang * 2.0) * 0.10, sin(ang) * 0.68)
		lance.rotation = Vector3(deg_to_rad(72.0), -ang, 0.0)
		lance_ring.add_child(lance)
		MB.add_mesh(lance, MB.build_faceted_shard(0.54, 0.036, 6, 0.20), ice_toon_mat, Vector3(0.0, -0.14, 0.0))
		MB.add_mesh(lance, MB.build_faceted_shard(0.58, 0.046, 6, 0.20), frost_aura_mat, Vector3(0.0, -0.15, 0.0))
		MB.add_mesh(lance, MB.build_faceted_shard(0.18, 0.030, 6, 0.30), ice_deep_mat, Vector3(0.0, -0.12, 0.0), Vector3(180.0, 0.0, 0.0))
		lance.set_meta("base_rot", lance.rotation)
		lance.set_meta("base_pos", lance.position)
		lance.set_meta("base_y", lance.position.y)
		lances.append(lance)

	# 4) Crystalline Glacier Frost Armor & Ice Gauntlets synced to character torso & hands
	var frost_gauntlet_l := Node3D.new()
	frost_gauntlet_l.name = "FrostGauntletL"
	root.add_child(frost_gauntlet_l)
	var frost_gauntlet_r := Node3D.new()
	frost_gauntlet_r.name = "FrostGauntletR"
	root.add_child(frost_gauntlet_r)
	var ice_cuff: ArrayMesh = MB.build_curved_plate(0.145, 0.145, 220.0, 0.22, 0.020, 6, 3, 0.022)
	var ice_spur: ArrayMesh = MB.build_faceted_shard(0.24, 0.042, 6, 0.24)
	for ii in 2:
		var fp_node: Node3D = frost_gauntlet_l if ii == 0 else frost_gauntlet_r
		var fs: float = -1.0 if ii == 0 else 1.0
		MB.add_mesh(fp_node, ice_cuff, ice_toon_mat, Vector3(0.0, -0.05, 0.0), Vector3(0.0, 180.0, 0.0))
		MB.add_mesh(fp_node, ice_cuff, frost_aura_mat, Vector3(0.0, -0.05, 0.0), Vector3(0.0, 180.0, 0.0), Vector3(1.06, 1.04, 1.06))
		MB.add_mesh(fp_node, ice_spur, frost_aura_mat, Vector3(fs * 0.14, -0.06, 0.0), Vector3(-115.0, 0.0, -fs * 22.0))

	var frost_torso_armor := Node3D.new()
	frost_torso_armor.name = "FrostArmorTorso"
	root.add_child(frost_torso_armor)
	var chest_crest: ArrayMesh = MB.build_curved_plate(0.27, 0.24, 140.0, 0.18, 0.022, 7, 3, 0.036)
	MB.add_mesh(frost_torso_armor, chest_crest, ice_deep_mat, Vector3(0.0, 0.34, 0.02), Vector3(-10.0, 180.0, 0.0))
	MB.add_mesh(frost_torso_armor, MB.build_faceted_shard(0.24, 0.048, 6, 0.26), frost_aura_mat, Vector3(0.0, 0.26, 0.21), Vector3(-16.0, 0.0, 0.0))
	for cs in [-1.0, 1.0]:
		var fcs: float = float(cs)
		MB.add_mesh(frost_torso_armor, MB.build_faceted_shard(0.26, 0.052, 6, 0.26), ice_toon_mat, Vector3(fcs * 0.29, 0.40, 0.0), Vector3(0.0, 0.0, -fcs * 48.0))

	var ice_parts: Dictionary = {
		"mode": "admiral_ice",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"frost_crown": frost_crown,
		"orbit_ring": lance_ring,
		"lances": lances,
	}
	_attach_refs(rig, ice_parts, frost_gauntlet_l, frost_gauntlet_r, frost_torso_armor)
	res["anim_parts"] = ice_parts


# =============================================================================
# 2C. ADMIRAL LIGHT (KIZARU) — GOLDEN SERAPH WINGS, YATA-NO-KAGAMI MANDALA & PHOTONS
# =============================================================================
static func _build_admiral_light(root: Node3D, res: Dictionary, rig: Node) -> void:
	res["rig_scale"] = 1.05
	res["hover_y"] = 0.08
	res["palette"] = {
		"primary": Color(0.96, 0.84, 0.20),
		"rim": Color(1.0, 0.99, 0.76),
		"secondary": Color(0.24, 0.20, 0.10),
		"glove": Color(1.0, 0.94, 0.40),
		"iris": Color(1.0, 0.96, 0.42),
		"iris_emit": Color(1.0, 0.90, 0.20),
	}

	var gold_metal_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(1.0, 0.86, 0.24),
		0.88,
		0.16,
		Color(1.0, 0.84, 0.18),
		1.1,
		0.012
	)
	var laser_aura_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.45, 0.28, 0.02, 0.40),
		Color(1.0, 0.86, 0.18, 0.78),
		Color(1.0, 1.0, 0.82, 0.98),
		2.1,
		2.15,
		0.28,
		0.35,
		0.0,
		0.0,
		Vector2(0.35, -1.25)
	))
	var photon_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.98, 0.62), 3.2, 1.0, 0.0)

	# 1) Radiant golden light-prism seraph wings (6 sharp geometric golden laser feathers via MB.build_wing_feather)
	var wing_left := Node3D.new()
	wing_left.name = "LightWingLeft"
	wing_left.position = Vector3(-0.20, 0.28, -0.22)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "LightWingRight"
	wing_right.position = Vector3(0.20, 0.28, -0.22)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# Geometric golden prism mount bracket at wing root
		MB.add_mesh(wp, MB.build_faceted_shard(0.24, 0.068, 4, 0.45), gold_metal_mat, Vector3(side * 0.06, -0.06, -0.04), Vector3(0.0, 0.0, -side * 42.0))

		# 3 grand geometric golden laser feathers per wing (= 6 primary seraph feathers total!)
		# plus crisp inner metallic core ribs so they read razor-sharp from all angles
		var feather_specs: Array = [
			# [pos, pitch_x, yaw_offset, roll_z, length, width]
			[Vector3(side * 0.08, 0.18, -0.06), -34.0, 110.0, -side * 12.0, 1.18, 0.18],
			[Vector3(side * 0.12, 0.06, -0.08), -12.0, 118.0, -side * 6.0, 1.04, 0.16],
			[Vector3(side * 0.10, -0.08, -0.10), 14.0, 124.0, side * 4.0, 0.86, 0.14],
		]
		for fsv in feather_specs:
			var fs: Array = fsv as Array
			var f_pos: Vector3 = fs[0] as Vector3
			var f_rot := Vector3(float(fs[1]), side * float(fs[2]), float(fs[3]))
			var f_len: float = float(fs[4])
			var f_wid: float = float(fs[5])
			var core_m: ArrayMesh = MB.build_wing_feather(f_len * 0.86, f_wid * 0.56, 0.022, 0.04)
			var aura_m: ArrayMesh = MB.build_wing_feather(f_len, f_wid, 0.030, 0.05)
			MB.add_mesh(wp, core_m, gold_metal_mat, f_pos, f_rot)
			MB.add_mesh(wp, aura_m, laser_aura_mat, f_pos, f_rot)

	# 2) Glowing Yata-no-Kagami golden mirror mandala behind back
	var mandala_root := Node3D.new()
	mandala_root.name = "YataNoKagamiMandala"
	mandala_root.position = Vector3(0.0, 0.34, -0.36)
	root.add_child(mandala_root)

	var outer_ring := Node3D.new()
	mandala_root.add_child(outer_ring)
	MB.add_mesh(outer_ring, MB.build_band_ring(0.54, 0.54, 0.032, 0.020, 8), gold_metal_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_mesh(outer_ring, MB.build_band_ring(0.58, 0.58, 0.018, 0.014, 8), laser_aura_mat, Vector3.ZERO, Vector3(90.0, 0.0, 22.5))
	MB.add_mesh(outer_ring, MB.build_band_ring(0.76, 0.76, 0.020, 0.014, 16), laser_aura_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	for r_d in 4:
		var ra: float = (float(r_d) * 0.5 + 0.25) * PI
		MB.add_mesh(outer_ring, MB.build_wing_feather(0.42, 0.10, 0.014, 0.02), laser_aura_mat, Vector3(cos(ra) * 0.76, sin(ra) * 0.76, 0.0), Vector3(0.0, 0.0, rad_to_deg(ra) - 90.0))
	for ri in 8:
		var a: float = (float(ri) / 8.0) * TAU
		var spoke: ArrayMesh = MB.build_faceted_shard(0.18, 0.026, 4, 0.30)
		MB.add_mesh(
			outer_ring,
			spoke,
			laser_aura_mat if (ri % 2 == 1) else gold_metal_mat,
			Vector3(cos(a) * 0.54, sin(a) * 0.54, 0.0),
			Vector3(0.0, 0.0, rad_to_deg(a) - 90.0)
		)

	var inner_ring := Node3D.new()
	mandala_root.add_child(inner_ring)
	MB.add_mesh(inner_ring, MB.build_band_ring(0.34, 0.34, 0.022, 0.014, 8), laser_aura_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
	MB.add_sphere(inner_ring, 0.095, Vector3.ZERO, photon_core_mat, Vector3(1.0, 1.0, 0.35))

	# 3) Orbiting photon spheres (Yasakani no Magatama)
	var photon_ring := Node3D.new()
	photon_ring.name = "PhotonOrbit"
	photon_ring.position = Vector3(0.0, 0.28, 0.0)
	root.add_child(photon_ring)

	var photons: Array = []
	for pi in 8:
		var ang: float = (float(pi) / 8.0) * TAU
		var p_node := Node3D.new()
		p_node.position = Vector3(cos(ang) * 0.72, sin(ang * 2.0) * 0.14, sin(ang) * 0.72)
		photon_ring.add_child(p_node)
		MB.add_sphere(p_node, 0.052, Vector3.ZERO, photon_core_mat)
		MB.add_sphere(p_node, 0.088, Vector3.ZERO, laser_aura_mat)
		p_node.set_meta("base_y", p_node.position.y)
		p_node.set_meta("base_pos", p_node.position)
		photons.append(p_node)

	# 4) Golden Photon Wrist Cuffs & Diamond Laser Prism Emitters synced to hands
	var photon_cuff_l := Node3D.new()
	photon_cuff_l.name = "PhotonGauntletL"
	root.add_child(photon_cuff_l)
	var photon_cuff_r := Node3D.new()
	photon_cuff_r.name = "PhotonGauntletR"
	root.add_child(photon_cuff_r)
	var p_ring: ArrayMesh = MB.build_band_ring(0.135, 0.135, 0.024, 0.014, 8)
	var p_emitter: ArrayMesh = MB.build_faceted_shard(0.18, 0.032, 4, 0.40)
	for pi_h in 2:
		var ph_node: Node3D = photon_cuff_l if pi_h == 0 else photon_cuff_r
		MB.add_mesh(ph_node, p_ring, gold_metal_mat, Vector3(0.0, -0.05, 0.0))
		MB.add_mesh(ph_node, p_ring, laser_aura_mat, Vector3(0.0, 0.02, 0.0), Vector3(0.0, 22.5, 0.0), Vector3(1.12, 1.0, 1.12))
		MB.add_mesh(ph_node, p_emitter, laser_aura_mat, Vector3(0.0, 0.04, 0.14), Vector3(76.0, 0.0, 0.0))

	var light_parts: Dictionary = {
		"mode": "admiral_light",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"mandala_root": mandala_root,
		"mandala_outer": outer_ring,
		"mandala_inner": inner_ring,
		"orbit_ring": photon_ring,
		"photons": photons,
	}
	_attach_refs(rig, light_parts, photon_cuff_l, photon_cuff_r)
	res["anim_parts"] = light_parts


# =============================================================================
# 3A. ZORO — ASHURA 9-SWORD DEMON FORM
# =============================================================================
static func _build_zoro_ashura(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.06
	res["hover_y"] = 0.02
	res["palette"] = {
		"primary": Color(0.08, 0.24, 0.18),
		"rim": Color(0.24, 1.0, 0.60),
		"secondary": Color(0.20, 0.08, 0.28),
		"iris": Color(1.0, 0.18, 0.24),
		"iris_emit": Color(1.0, 0.22, 0.28),
	}

	var demon_aura_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.18, 0.04, 0.36, 0.44),
		Color(0.56, 0.16, 0.92, 0.72),
		Color(0.24, 1.0, 0.62, 0.96),
		2.1,
		2.05,
		0.46,
		0.28,
		0.0,
		0.0,
		Vector2(0.08, -1.05)
	))
	demon_aura_mat.set_shader_parameter("pulse_speed", 3.6)
	var mist_aura_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.08, 0.34, 0.22, 0.38),
		Color(0.18, 0.92, 0.56, 0.72),
		Color(0.76, 0.40, 1.0, 0.96),
		2.0,
		2.15,
		0.40,
		0.22,
		0.0,
		0.0,
		Vector2(-0.12, -1.25)
	))
	var katana_steel_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.10, 0.16, 0.18),
		0.90,
		0.18,
		Color(0.18, 0.96, 0.56),
		0.85,
		0.012
	)
	var katana_edge_mat: ShaderMaterial = MB.make_flame_blade_mat(
		Color(0.16, 0.98, 0.56, 0.82),
		Color(0.84, 0.42, 1.0),
		2.25,
		0.045,
		9.0,
		0.10,
		Color(0.18, 0.04, 0.32),
		0.16,
		0.36,
		0.78,
		Vector2(0.08, -1.85)
	)
	var gold_tsuba_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.95, 0.78, 0.22), 0.88, 0.22, Color(0.95, 0.75, 0.18), 0.5, 0.010)
	var demon_eye_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.18, 0.26), 3.2, 1.0, 0.0)

	# 1) Ethereal emerald-violet Ashura demon silhouette towering behind back
	var demon_root := Node3D.new()
	demon_root.name = "AshuraDemonSilhouette"
	demon_root.position = Vector3(0.0, 0.24, -0.32)
	root.add_child(demon_root)

	# Spectral demon mantle / shoulders
	var mantle_mesh: ArrayMesh = MB.build_curved_cape(0.78, 1.18, 0.98, 0.26, -0.28, 8, 6, 0.032)
	MB.add_mesh(demon_root, mantle_mesh, demon_aura_mat, Vector3(0.0, 0.34, -0.06))
	# Spectral demon torso & looming crowned head
	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.20, 0.0),
		Vector3(0.0, 0.18, -0.04),
		Vector3(0.0, 0.54, -0.02),
		Vector3(0.0, 0.80, 0.04),
	])
	var torso_rads := PackedFloat32Array([0.14, 0.28, 0.22, 0.17])
	MB.add_mesh(demon_root, MB.build_lofted_tube(torso_pts, torso_rads, 10, true, true, Vector2(1.25, 0.85)), demon_aura_mat)

	# 3-Faced Ashura Demon Head Cluster (Central Demon Head + Twin Angled Side Phantom Faces, 6 glowing crimson eyes!)
	MB.add_sphere(demon_root, 0.16, Vector3(0.0, 0.78, 0.06), demon_aura_mat, Vector3(0.95, 1.15, 1.05))
	MB.add_mesh(demon_root, MB.build_curved_horn(0.24, 0.036, 0.004, 0.0, -0.06, 5, 7), mist_aura_mat, Vector3(0.0, 0.92, 0.04), Vector3(-24.0, 0.0, 0.0))
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var horn_m: ArrayMesh = MB.build_curved_horn(0.46, 0.062, 0.008, side * 0.16, -0.10, 7, 8)
		MB.add_mesh(demon_root, horn_m, mist_aura_mat, Vector3(side * 0.14, 0.84, 0.0), Vector3(-16.0, 0.0, -side * 22.0))
		# Sculpted left/right flanking Ashura demon face skulls
		MB.add_sphere(demon_root, 0.125, Vector3(side * 0.21, 0.72, 0.04), demon_aura_mat, Vector3(0.90, 1.10, 1.02))
		MB.add_mesh(demon_root, MB.build_curved_horn(0.18, 0.026, 0.004, side * 0.05, -0.04, 4, 6), mist_aura_mat, Vector3(side * 0.24, 0.84, 0.04), Vector3(-18.0, side * 24.0, -side * 16.0))
		# Phantom side-face outer & central face glowing eyes (3 faces, 6 eyes!)
		MB.add_mesh(
			demon_root,
			MB.build_faceted_shard(0.095, 0.017, 4, 0.30),
			demon_eye_mat,
			Vector3(side * 0.23, 0.72, 0.13),
			Vector3(0.0, side * 32.0, -side * 76.0)
		)
		MB.add_mesh(
			demon_root,
			MB.build_faceted_shard(0.085, 0.015, 4, 0.30),
			demon_eye_mat,
			Vector3(side * 0.075, 0.78, 0.19),
			Vector3(0.0, side * 8.0, -side * 82.0)
		)

	# 2) 4 Spectral extra arms, each gripping a glowing curved MB.build_blade_mesh katana!
	var ashura_arms: Array = []
	var arm_configs: Array = [
		# [pos, base_rot_deg, side, tier (0=upper, 1=lower)]
		[Vector3(-0.36, 0.42, -0.18), Vector3(-12.0, -24.0, 32.0), -1.0, 0],
		[Vector3(-0.42, 0.16, -0.16), Vector3(8.0, -32.0, 12.0), -1.0, 1],
		[Vector3(0.36, 0.42, -0.18), Vector3(-12.0, 24.0, -32.0), 1.0, 0],
		[Vector3(0.42, 0.16, -0.16), Vector3(8.0, 32.0, -12.0), 1.0, 1],
	]
	var blade_mesh: ArrayMesh = MB.build_blade_mesh(1.26, 0.070, 0.022, 0.095, 10, false)
	var blade_aura_mesh: ArrayMesh = MB.build_blade_mesh(1.32, 0.096, 0.032, 0.098, 10, false)
	var tsuba_mesh: ArrayMesh = MB.build_band_ring(0.052, 0.052, 0.016, 0.018, 12)

	for acv in arm_configs:
		var ac: Array = acv as Array
		var side: float = float(ac[2])
		var tier: int = int(ac[3])
		var arm_pivot := Node3D.new()
		arm_pivot.position = ac[0] as Vector3
		var br_deg: Vector3 = ac[1] as Vector3
		arm_pivot.rotation = Vector3(deg_to_rad(br_deg.x), deg_to_rad(br_deg.y), deg_to_rad(br_deg.z))
		root.add_child(arm_pivot)

		# Sculpted spectral arm extending outward and forward to grip the katana
		var arm_pts := PackedVector3Array([
			Vector3(0.0, 0.0, 0.0),
			Vector3(side * 0.24, 0.04 if tier == 0 else -0.04, 0.08),
			Vector3(side * 0.46, 0.02 if tier == 0 else -0.06, 0.26),
		])
		var arm_rads := PackedFloat32Array([0.072, 0.058, 0.052])
		MB.add_mesh(arm_pivot, MB.build_lofted_tube(arm_pts, arm_rads, 8, true, true), demon_aura_mat)
		MB.add_sphere(arm_pivot, 0.068, Vector3(side * 0.46, 0.02 if tier == 0 else -0.06, 0.26), mist_aura_mat)

		# Katana assembly in spectral hand
		var sword_node := Node3D.new()
		sword_node.position = Vector3(side * 0.46, 0.02 if tier == 0 else -0.06, 0.26)
		sword_node.rotation_degrees = Vector3(-16.0 if tier == 0 else 12.0, side * 18.0, side * 24.0)
		arm_pivot.add_child(sword_node)

		# Hilt extending slightly backward (-Z)
		var hilt_pts := PackedVector3Array([Vector3(0.0, 0.0, -0.26), Vector3(0.0, 0.0, 0.02)])
		var hilt_rads := PackedFloat32Array([0.022, 0.025])
		MB.add_mesh(sword_node, MB.build_lofted_tube(hilt_pts, hilt_rads, 8, true, true), demon_aura_mat)
		MB.add_mesh(sword_node, tsuba_mesh, gold_tsuba_mat, Vector3(0.0, 0.0, 0.02), Vector3(90.0, 0.0, 0.0))
		MB.add_mesh(sword_node, blade_mesh, katana_steel_mat, Vector3(0.0, 0.0, 0.03))
		MB.add_mesh(sword_node, blade_aura_mesh, katana_edge_mat, Vector3(0.0, 0.0, 0.03))
		MB.add_mesh(sword_node, MB.build_flame_blade_sheet(1.36, 0.22, 0.10, 12), katana_edge_mat, Vector3(0.0, 0.0, 0.03))

		arm_pivot.set_meta("base_rot", arm_pivot.rotation)
		arm_pivot.set_meta("side", side)
		arm_pivot.set_meta("tier", tier)
		ashura_arms.append(arm_pivot)

	# 3) Swirling green Conqueror's Haki mist tendrils & puffs
	var mist_vortex := Node3D.new()
	mist_vortex.name = "AshuraHakiMist"
	mist_vortex.position = Vector3(0.0, 0.06, 0.0)
	root.add_child(mist_vortex)

	for mi in 4:
		var base_ang: float = (float(mi) / 4.0) * TAU
		var m_pts := PackedVector3Array()
		var m_rads := PackedFloat32Array()
		for si in 14:
			var u: float = float(si) / 13.0
			var a: float = base_ang + u * PI * 1.65
			var r_swirl: float = lerpf(0.68, 0.42, u)
			m_pts.append(Vector3(cos(a) * r_swirl, -0.18 + u * 0.92, sin(a) * r_swirl))
			m_rads.append(0.012 + sin(u * PI) * 0.042)
		MB.add_mesh(mist_vortex, MB.build_lofted_tube(m_pts, m_rads, 7, false, false), mist_aura_mat)

	res["anim_parts"] = {
		"mode": "ronin_tempest",
		"demon_root": demon_root,
		"ashura_arms": ashura_arms,
		"mist_vortex": mist_vortex,
	}


# =============================================================================
# 3B. ACE — DAI ENKAI / FLAME EMPEROR
# =============================================================================
static func _build_ace_dai_enkai(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.06
	res["hover_y"] = 0.05
	res["palette"] = {
		"primary": Color(0.96, 0.34, 0.06),
		"rim": Color(1.0, 0.90, 0.30),
		"secondary": Color(0.32, 0.08, 0.04),
		"glove": Color(1.0, 0.54, 0.08),
		"iris": Color(1.0, 0.72, 0.16),
		"iris_emit": Color(1.0, 0.56, 0.06),
	}

	var flame_outer_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.42, 0.05, 0.01, 0.46),
		Color(1.0, 0.28, 0.02, 0.84),
		Color(1.0, 0.88, 0.26, 0.98),
		2.2,
		2.25,
		0.36,
		0.32,
		0.0,
		0.0,
		Vector2(0.08, -1.45)
	))
	var flame_inner_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.76, 0.16, 0.02, 0.56),
		Color(1.0, 0.68, 0.10, 0.88),
		Color(1.0, 0.98, 0.70, 1.0),
		2.3,
		2.45,
		0.24,
		0.40,
		0.0,
		0.0,
		Vector2(-0.08, -1.75)
	))
	var ember_toon_mat: ShaderMaterial = MB.make_toon_mat(
		Color(1.0, 0.42, 0.06),
		Color(1.0, 0.94, 0.42),
		0.85,
		0.012,
		Color(0.36, 0.06, 0.01, 1.0)
	)
	var sun_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.96, 0.72), 3.4, 1.0, 0.0)

	# 1) Blazing phoenix-like twin fire wings (layered MB.build_wing_feather flame plumes)
	var wing_left := Node3D.new()
	wing_left.name = "PhoenixFireWingLeft"
	wing_left.position = Vector3(-0.18, 0.26, -0.20)
	root.add_child(wing_left)

	var wing_right := Node3D.new()
	wing_right.name = "PhoenixFireWingRight"
	wing_right.position = Vector3(0.18, 0.26, -0.20)
	root.add_child(wing_right)

	var wings: Array = [wing_left, wing_right]
	for wi in 2:
		var side: float = -1.0 if wi == 0 else 1.0
		var wp: Node3D = wings[wi] as Node3D

		# 5 grand outer blazing phoenix plumes
		for fi in 5:
			var t: float = float(fi) / 4.0
			var f_len: float = lerpf(1.18, 0.72, t)
			var f_wid: float = lerpf(0.22, 0.14, t)
			var f_pos := Vector3(side * (0.06 + t * 0.16), 0.22 - t * 0.30, -0.05 - t * 0.06)
			var f_rot := Vector3(-36.0 + t * 56.0, side * (108.0 + t * 18.0), -side * (16.0 - t * 14.0))
			MB.add_mesh(wp, MB.build_wing_feather(f_len, f_wid, 0.032, 0.18), flame_outer_mat, f_pos, f_rot)
			if fi < 3:
				MB.add_mesh(wp, MB.build_wing_feather(f_len * 0.76, f_wid * 0.62, 0.022, 0.14), flame_inner_mat, f_pos + Vector3(0.0, 0.0, 0.02), f_rot)

		# Curling ember crest licking upward off wing shoulder
		var crest: ArrayMesh = MB.build_curved_horn(0.46, 0.062, 0.008, side * 0.18, -0.10, 7, 8)
		MB.add_mesh(wp, crest, ember_toon_mat, Vector3(side * 0.12, 0.22, -0.06), Vector3(-18.0, 0.0, -side * 34.0))

	# 2) Miniature blazing sun-core (Dai Enkai Entei) hovering high behind shoulders
	var sun_root := Node3D.new()
	sun_root.name = "DaiEnkaiSunCore"
	sun_root.position = Vector3(0.0, 0.96, -0.34)
	root.add_child(sun_root)

	MB.add_sphere(sun_root, 0.22, Vector3.ZERO, sun_core_mat)
	MB.add_sphere(sun_root, 0.30, Vector3.ZERO, flame_inner_mat)
	MB.add_sphere(sun_root, 0.37, Vector3.ZERO, flame_outer_mat)

	var sun_flares := Node3D.new()
	sun_root.add_child(sun_flares)
	for si in 8:
		var ang: float = (float(si) / 8.0) * TAU
		var prom: ArrayMesh = MB.build_curved_horn(0.28, 0.056, 0.006, 0.12, 0.04, 6, 7)
		MB.add_mesh(
			sun_flares,
			prom,
			flame_outer_mat if (si % 2 == 0) else flame_inner_mat,
			Vector3(cos(ang) * 0.24, sin(ang) * 0.24, 0.0),
			Vector3(0.0, 0.0, rad_to_deg(ang) - 90.0)
		)

	# 3) Rising flame-emperor vortex wisps
	var fire_swirl := Node3D.new()
	fire_swirl.position = Vector3(0.0, 0.02, 0.0)
	root.add_child(fire_swirl)
	for wi in 3:
		var ba: float = (float(wi) / 3.0) * TAU
		var f_pts := PackedVector3Array()
		var f_rads := PackedFloat32Array()
		for k in 12:
			var u: float = float(k) / 11.0
			var a: float = ba + u * PI * 1.4
			var r: float = lerpf(0.58, 0.36, u)
			f_pts.append(Vector3(cos(a) * r, -0.14 + u * 0.86, sin(a) * r))
			f_rads.append(0.010 + sin(u * PI) * 0.036)
		MB.add_mesh(fire_swirl, MB.build_lofted_tube(f_pts, f_rads, 7, false, false), flame_outer_mat)

	res["anim_parts"] = {
		"mode": "ace_dai_enkai",
		"wing_left": wing_left,
		"wing_right": wing_right,
		"sun_root": sun_root,
		"sun_flares": sun_flares,
		"fire_swirl": fire_swirl,
	}


# =============================================================================
# 3C. SHANKS — CONQUEROR'S HAKI EMPEROR
# =============================================================================
static func _build_shanks_haki(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.06
	res["hover_y"] = 0.02
	res["palette"] = {
		"primary": Color(0.12, 0.04, 0.07),
		"rim": Color(1.0, 0.08, 0.20),
		"secondary": Color(0.24, 0.04, 0.08),
		"hair": Color(0.76, 0.10, 0.14),
		"iris": Color(1.0, 0.12, 0.20),
		"iris_emit": Color(1.0, 0.16, 0.24),
	}

	var black_core_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.02, 0.01, 0.03),
		Color(1.0, 0.08, 0.20),
		0.90,
		0.015,
		Color(0.98, 0.06, 0.18, 1.0)
	)
	var crimson_haki_mat: ShaderMaterial = MB.make_black_lightning_mat(
		Color(0.03, 0.01, 0.04),
		Color(1.0, 0.14, 0.24),
		3.8,
		2.4,
		15.0
	)
	var cloak_aura_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.05, 0.01, 0.03, 0.62),
		Color(0.68, 0.04, 0.14, 0.82),
		Color(1.0, 0.16, 0.26, 0.98),
		2.1,
		2.25,
		0.55,
		0.26,
		0.0,
		0.0,
		Vector2(0.06, -1.25)
	))
	var fierce_eye_mat: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.10, 0.20), 3.4, 1.0, 0.0)

	# 1) Intense jagged black-core & crimson-rim Conqueror's Haki lightning arcs
	var bolts: Array = []
	for bi in 8:
		var ang: float = (float(bi) / 8.0) * TAU
		var bp := Node3D.new()
		var r_off: float = 0.36 + float(bi % 2) * 0.14
		bp.position = Vector3(cos(ang) * r_off, 0.14 + float(bi % 3) * 0.16, sin(ang) * r_off - 0.08)
		bp.rotation = Vector3(sin(ang) * 0.45, ang, cos(ang) * 0.55)
		root.add_child(bp)

		var len_b: float = 0.72 + float(bi % 3) * 0.14
		var core_m: ArrayMesh = _build_zigzag_bolt(len_b, 0.020, 0.115, float(bi) * 1.73)
		var rim_m: ArrayMesh = _build_zigzag_bolt(len_b * 1.04, 0.036, 0.118, float(bi) * 1.73)
		MB.add_mesh(bp, core_m, black_core_mat)
		MB.add_mesh(bp, rim_m, crimson_haki_mat)
		bp.set_meta("base_rot", bp.rotation)
		bp.set_meta("base_pos", bp.position)
		bolts.append(bp)

	# 2) Tattered crimson-black aura cloak waves billowing behind shoulders
	var cloak_root := Node3D.new()
	cloak_root.name = "ShanksHakiCloak"
	cloak_root.position = Vector3(0.0, 0.28, -0.18)
	root.add_child(cloak_root)

	var main_cape: ArrayMesh = MB.build_curved_cape(0.64, 1.28, 1.16, 0.24, -0.44, 10, 8, 0.026)
	MB.add_mesh(cloak_root, main_cape, cloak_aura_mat)

	var chains: Array = res["chains"] as Array
	for ti in 4:
		var side_t: float = (float(ti) - 1.5) / 1.5 # -1.0 .. +1.0
		var c0 := Node3D.new()
		c0.position = Vector3(side_t * 0.26, 0.12 - absf(side_t) * 0.08, -0.10)
		var r0 := Vector3(deg_to_rad(-16.0), deg_to_rad(-side_t * 24.0), 0.0)
		c0.rotation = r0
		cloak_root.add_child(c0)
		MB.add_mesh(c0, MB.build_wing_feather(0.44, 0.13, 0.020, 0.06), crimson_haki_mat, Vector3.ZERO, Vector3(0.0, 180.0, 0.0))

		var c1 := Node3D.new()
		c1.position = Vector3(0.0, 0.0, -0.40)
		var r1 := Vector3(deg_to_rad(10.0), 0.0, 0.0)
		c1.rotation = r1
		c0.add_child(c1)
		MB.add_mesh(c1, MB.build_wing_feather(0.46, 0.10, 0.016, 0.08), black_core_mat, Vector3.ZERO, Vector3(0.0, 180.0, 0.0))

		chains.append({
			"nodes": [c0, c1],
			"base_rots": [r0, r1],
			"phase": float(ti) * 1.15,
			"amp": 0.24,
			"speed": 6.4,
		})

	# 3) Fierce glowing Conqueror's eyes + crimson intimidation gleam
	var eye_glints: Array = []
	for side_f in [-1.0, 1.0]:
		var side: float = float(side_f)
		var glint: MeshInstance3D = MB.add_mesh(
			root,
			MB.build_faceted_shard(0.18, 0.015, 4, 0.22),
			fierce_eye_mat,
			Vector3(side * 0.072, 0.74, 0.165),
			Vector3(0.0, side * 14.0, -side * 82.0)
		)
		eye_glints.append(glint)

	res["anim_parts"] = {
		"mode": "shanks_haki",
		"bolts": bolts,
		"cloak_root": cloak_root,
		"eye_glints": eye_glints,
	}


# =============================================================================
# 3D. LAW — K-ROOM / OPE OPE AWAKENING
# =============================================================================
static func _build_law_kroom(root: Node3D, res: Dictionary) -> void:
	res["rig_scale"] = 1.04
	res["hover_y"] = 0.07
	res["palette"] = {
		"primary": Color(0.10, 0.14, 0.22),
		"rim": Color(0.16, 0.96, 1.0),
		"secondary": Color(0.07, 0.24, 0.34),
		"iris": Color(0.28, 0.98, 1.0),
		"iris_emit": Color(0.20, 0.94, 1.0),
	}

	var kroom_band_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.04, 0.26, 0.44, 0.46),
		Color(0.10, 0.86, 1.0, 0.80),
		Color(0.86, 1.0, 1.0, 0.98),
		2.2,
		2.15,
		0.28,
		0.38,
		0.0,
		0.0,
		Vector2(0.28, -1.05)
	))
	var kroom_shell_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.06, 0.72, 1.0),
		Color(0.68, 0.98, 1.0),
		0.18,
		1.55,
		1.2,
		2.8
	)
	var blade_coat_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.06, 0.36, 0.56, 0.52),
		Color(0.16, 0.94, 1.0, 0.86),
		Color(0.94, 1.0, 1.0, 1.0),
		2.3,
		2.35,
		0.26,
		0.45,
		0.0,
		0.0,
		Vector2(0.12, -1.65)
	))
	var node_glow_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.62, 0.98, 1.0), 3.0, 0.96, 0.0)

	# 1) Translucent electric-cyan spherical geodesic energy rings (3 tilted intersecting slim aura bands)
	var kroom_center := Node3D.new()
	kroom_center.name = "KRoomGeodesicSphere"
	kroom_center.position = Vector3(0.0, 0.26, 0.0)
	root.add_child(kroom_center)

	# Subtle translucent spherical ROOM dome veil
	var dome_mesh := SphereMesh.new()
	dome_mesh.radius = 0.76
	dome_mesh.height = 1.52
	dome_mesh.radial_segments = 24
	dome_mesh.rings = 14
	var dome_mi: MeshInstance3D = MB.add_mesh(kroom_center, dome_mesh, kroom_shell_mat)

	var gyro_rings: Array = []
	var ring_configs: Array = [
		# [radius, height, thickness, init_rot_deg]
		[0.74, 0.032, 0.012, Vector3(32.0, 0.0, 22.0)],
		[0.79, 0.028, 0.011, Vector3(-46.0, 58.0, -24.0)],
		[0.84, 0.026, 0.011, Vector3(74.0, -34.0, 48.0)],
	]
	for ri in ring_configs.size():
		var rc: Array = ring_configs[ri] as Array
		var r_rad: float = float(rc[0])
		var ring_node := Node3D.new()
		ring_node.rotation_degrees = rc[3] as Vector3
		kroom_center.add_child(ring_node)

		var band_m: ArrayMesh = MB.build_band_ring(r_rad, r_rad, float(rc[1]), float(rc[2]), 32)
		MB.add_mesh(ring_node, band_m, kroom_band_mat)

		# 4 geodesic node prisms on each ring
		for ni in 4:
			var na: float = (float(ni) / 4.0) * TAU
			var node_p: ArrayMesh = MB.build_faceted_shard(0.085, 0.022, 4, 0.5)
			MB.add_mesh(
				ring_node,
				node_p,
				node_glow_mat,
				Vector3(cos(na) * r_rad, -0.042, sin(na) * r_rad)
			)
		gyro_rings.append(ring_node)

	# 2) Glowing cyan surgical blade coat energy around right sword arm (-X in GLB!)
	var arm_coat := Node3D.new()
	arm_coat.name = "LawSurgicalBladeCoat"
	arm_coat.position = Vector3(-0.36, 0.16, 0.12)
	root.add_child(arm_coat)

	# Helical surgical K-ROOM energy coil wrapping right forearm
	var coil_pts := PackedVector3Array()
	var coil_rads := PackedFloat32Array()
	for ci in 18:
		var u: float = float(ci) / 17.0
		var ang: float = u * TAU * 2.2
		coil_pts.append(Vector3(cos(ang) * 0.11, 0.12 - u * 0.24, -0.06 + u * 0.36 + sin(ang) * 0.06))
		coil_rads.append(0.012 + sin(u * PI) * 0.014)
	MB.add_mesh(arm_coat, MB.build_lofted_tube(coil_pts, coil_rads, 7, true, true), blade_coat_mat)

	# Sculpted glowing cyan Anesthesia K-ROOM surgical blade energy extension
	var surg_blade: ArrayMesh = MB.build_blade_mesh(1.36, 0.086, 0.032, 0.055, 10, false)
	var surg_core: ArrayMesh = MB.build_blade_mesh(1.24, 0.042, 0.016, 0.050, 10, false)
	var blade_pivot := Node3D.new()
	blade_pivot.position = Vector3(0.02, -0.06, 0.16)
	blade_pivot.rotation_degrees = Vector3(-10.0, -8.0, 0.0)
	arm_coat.add_child(blade_pivot)
	MB.add_mesh(blade_pivot, surg_blade, blade_coat_mat)
	MB.add_mesh(blade_pivot, surg_core, node_glow_mat)

	res["anim_parts"] = {
		"mode": "law_kroom",
		"kroom_center": kroom_center,
		"kroom_dome": dome_mi,
		"gyro_rings": gyro_rings,
		"arm_coat": arm_coat,
		"blade_pivot": blade_pivot,
	}


# =============================================================================
# 3E. GRAVITY HAMMER / FALLBACK — ASTRAL CELESTIAL SOVEREIGN / GRAVITY EMPEROR
# =============================================================================
static func _build_gravity_emperor(root: Node3D, res: Dictionary, accent_col: Color, is_astral_paladin: bool = false) -> void:
	res["rig_scale"] = 1.07
	res["hover_y"] = 0.06

	var grav_col: Color = Color(0.24, 0.84, 1.0) if is_astral_paladin else (Color(0.66, 0.22, 1.0) if accent_col.get_luminance() < 0.05 else accent_col)
	var rim_col: Color = Color(1.0, 0.90, 0.52) if is_astral_paladin else grav_col.lightened(0.45)
	if is_astral_paladin:
		res["palette"] = {
			"primary": Color(0.09, 0.25, 0.68),
			"rim": Color(0.24, 0.66, 0.92),
			"secondary": Color(0.06, 0.14, 0.44),
			"hair": Color(0.14, 0.28, 0.58),
			"skin": Color(0.86, 0.63, 0.47),
			"pants": Color(0.07, 0.13, 0.32),
			"iris": Color(0.20, 0.84, 1.0),
			"iris_emit": Color(0.16, 0.72, 0.92),
		}
	else:
		res["palette"] = {
			"primary": grav_col.darkened(0.58),
			"rim": rim_col,
			"secondary": grav_col.darkened(0.74),
			"iris": rim_col,
			"iris_emit": grav_col,
		}

	var meteor_mat: ShaderMaterial = _with_noise(MB.make_obsidian_lava_mat(
		7.8,
		0.92,
		2.15,
		0.018,
		Color(0.02, 0.05, 0.14, 1.0) if is_astral_paladin else Color(0.04, 0.02, 0.08, 1.0)
	))
	if is_astral_paladin:
		meteor_mat.set_shader_parameter("deep_magma", Color(0.08, 0.28, 0.72, 1.0))
		meteor_mat.set_shader_parameter("mid_lava", Color(0.24, 0.88, 1.0, 1.0))
		meteor_mat.set_shader_parameter("hot_core", Color(1.0, 0.92, 0.54, 1.0))
	else:
		meteor_mat.set_shader_parameter("deep_magma", Color(0.28, 0.06, 0.56, 1.0))
		meteor_mat.set_shader_parameter("mid_lava", rim_col)
		meteor_mat.set_shader_parameter("hot_core", Color(0.95, 0.82, 1.0, 1.0))

	var grav_aura_mat: ShaderMaterial = _with_noise(MB.make_chakra_mat(
		Color(0.06, 0.22, 0.56, 0.44) if is_astral_paladin else Color(0.14, 0.03, 0.28, 0.48),
		grav_col,
		rim_col,
		2.1,
		2.15,
		0.38,
		0.34,
		0.0,
		0.0,
		Vector2(0.12, -0.95)
	))
	var void_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.06, 0.20, 0.58) if is_astral_paladin else Color(0.03, 0.01, 0.06),
		rim_col,
		0.95,
		0.016,
		Color(grav_col.r, grav_col.g, grav_col.b, 1.0)
	)
	var astral_gold_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.98, 0.80, 0.24), 0.90, 0.16, Color(0.96, 0.76, 0.18), 0.34, 0.010
	) if is_astral_paladin else null
	var astral_gem_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.08, 0.36, 0.88), Color(0.32, 0.88, 1.0), 0.55, 0.012, Color(0.02, 0.05, 0.14, 1.0)
	) if is_astral_paladin else null

	# 1) Orbiting celestial starstone monoliths (crisp solid faceted pillars with gold astrolabe girdle for #03)
	var meteor_ring := Node3D.new()
	meteor_ring.name = "GravityMeteorOrbit"
	meteor_ring.position = Vector3(0.0, 0.34, 0.0)
	root.add_child(meteor_ring)

	var meteors: Array = []
	for mi in 6:
		var ang: float = (float(mi) / 6.0) * TAU + 0.3
		var m_node := Node3D.new()
		var r_orb: float = 0.84 + float(mi % 2) * 0.10
		m_node.position = Vector3(cos(ang) * r_orb, 0.08 + sin(ang * 2.0) * 0.18, sin(ang) * r_orb)
		meteor_ring.add_child(m_node)
		var sz: float = 0.082 + float(mi % 3) * 0.018
		var m_tilt := Vector3(float(mi % 3 - 1) * 14.0, float(mi) * 35.0, float((mi + 1) % 3 - 1) * 12.0)
		MB.add_mesh(m_node, MB.build_faceted_shard(sz * 2.1, sz * 0.92, 6, 0.42), meteor_mat, Vector3(0.0, -sz * 0.9, 0.0), m_tilt)
		if is_astral_paladin and astral_gold_mat != null and astral_gem_mat != null:
			MB.add_mesh(m_node, MB.build_band_ring(sz * 0.86, sz * 1.04, sz * 0.28, sz * 0.28, 6), astral_gold_mat, Vector3(0.0, -sz * 0.15, 0.0), m_tilt)
			MB.add_mesh(m_node, MB.build_faceted_shard(sz * 0.95, sz * 0.52, 6, 0.30), astral_gem_mat, Vector3(0.0, sz * 0.45, 0.0), m_tilt + Vector3(180.0, 0.0, 0.0))
		else:
			MB.add_mesh(m_node, MB.build_faceted_shard(sz * 1.9, sz * 0.85, 5, 0.52), grav_aura_mat, Vector3(0.0, -sz * 0.9, 0.0), Vector3(-40.0, float(mi) * 55.0, 74.0))
		m_node.set_meta("base_pos", m_node.position)
		meteors.append(m_node)

	# 2) Celestial gravity field bands: 1 ground gravity aura circle under feet + 2 tilted astrolabe halo bands
	var well_bands: Array = []
	for bi in 3:
		var band_pivot := Node3D.new()
		if is_astral_paladin:
			band_pivot.set_meta("astral_bi", bi)
			if bi == 0:
				band_pivot.position = Vector3(0.0, -0.76, 0.0)
				band_pivot.rotation_degrees = Vector3(0.0, 0.0, 0.0)
			else:
				var sign_b: float = -1.0 if bi == 1 else 1.0
				band_pivot.position = Vector3(0.0, 0.42, -0.22)
				band_pivot.rotation_degrees = Vector3(48.0, sign_b * 24.0, sign_b * 34.0)
		else:
			band_pivot.position = Vector3(0.0, 0.10 + float(bi) * 0.22, 0.0)
			band_pivot.rotation_degrees = Vector3(18.0 * float(bi - 1), float(bi) * 45.0, -14.0 * float(bi - 1))
		root.add_child(band_pivot)
		var w_pts := PackedVector3Array()
		var w_rads := PackedFloat32Array()
		var segs: int = 28
		var r_band: float = (0.86 if bi == 0 else (0.58 + float(bi) * 0.10)) if is_astral_paladin else (0.62 + float(bi) * 0.13)
		for si in segs + 1:
			var a: float = (float(si) / float(segs)) * TAU
			var warp_y: float = (0.025 if (is_astral_paladin and bi == 0) else 0.075) * sin(a * 3.0 + float(bi) * 1.4)
			var warp_r: float = r_band + cos(a * 2.0) * (0.025 if is_astral_paladin else 0.055)
			w_pts.append(Vector3(cos(a) * warp_r, warp_y, sin(a) * warp_r))
			w_rads.append(0.016 + 0.006 * absf(sin(a * 3.0)))
		MB.add_mesh(band_pivot, MB.build_lofted_tube(w_pts, w_rads, 7, false, false), grav_aura_mat)
		if astral_gold_mat != null:
			MB.add_torus(band_pivot, r_band - 0.012, r_band + 0.010, Vector3.ZERO, astral_gold_mat)
		well_bands.append(band_pivot)

	# 3) Elevated cosmic singularity star behind upper shoulders (zero head overlap!)
	var sing_pos: Vector3 = Vector3(0.0, 0.84, -0.48) if is_astral_paladin else Vector3(0.0, 0.56, -0.34)
	var sing_core: MeshInstance3D = MB.add_sphere(root, 0.13, sing_pos, void_mat)
	MB.add_sphere(sing_core, 0.19, Vector3.ZERO, grav_aura_mat)
	if astral_gold_mat != null:
		MB.add_torus(sing_core, 0.22, 0.246, Vector3.ZERO, astral_gold_mat, Vector3(72.0, 18.0, 0.0))

	res["anim_parts"] = {
		"mode": "gravity_emperor",
		"orbit_ring": meteor_ring,
		"meteors": meteors,
		"well_bands": well_bands,
		"sing_core": sing_core,
	}


# =============================================================================
# SHARED CUSTOM ANIMATOR
# =============================================================================
static func animate(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	anim_parts: Dictionary
) -> void:
	if anim_parts.is_empty():
		return

	var mode: String = str(anim_parts.get("mode", ""))
	var spd_ratio: float = float(anim_parts.get("_move_speed_ratio", 1.0 if (state == 1 or state == 2 or state == 5) else 0.0))
	var on_floor: bool = bool(anim_parts.get("_is_on_floor", true))
	var atk_prog: float = float(anim_parts.get("_attack_progress", 0.5))
	var phase_prog: float = float(anim_parts.get("_phase_progress", 0.5))
	var hit_t: float = float(anim_parts.get("_hit_reaction_timer", 0.0))
	var blend: float = clampf(dt * 14.0, 0.0, 1.0)

	match mode:
		"gear5_nika":
			_animate_gear5(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, atk_prog, phase_prog, hit_t, blend, anim_parts)
		"admiral_magma":
			_animate_magma(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)
		"admiral_ice":
			_animate_ice(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)
		"admiral_light":
			_animate_light(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)
		"ronin_tempest":
			_animate_ashura(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)
		"ace_dai_enkai":
			_animate_ace(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)
		"shanks_haki":
			_animate_shanks(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)
		"law_kroom":
			_animate_law(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)
		"gravity_emperor":
			_animate_gravity(t, dt, state, attack_phase, attack_id, spd_ratio, on_floor, phase_prog, hit_t, blend, anim_parts)


static func _lerp_xform(node: Node3D, pos: Vector3, rot: Vector3, scl: Vector3, blend: float) -> void:
	if not is_instance_valid(node):
		return
	node.position = node.position.lerp(pos, blend)
	node.rotation = node.rotation.lerp(rot, blend)
	node.scale = node.scale.lerp(scl, blend)


static func _lerp_rot_scl(node: Node3D, rot: Vector3, scl: Vector3, blend: float) -> void:
	if not is_instance_valid(node):
		return
	node.rotation = node.rotation.lerp(rot, blend)
	node.scale = node.scale.lerp(scl, blend)


static func _animate_gear5(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	atk_prog: float,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	var body_root: Node3D = parts.get("body_root", null) as Node3D
	var arm_l: Node3D = parts.get("arm_l", null) as Node3D
	var arm_r: Node3D = parts.get("arm_r", null) as Node3D
	var fore_l: Node3D = parts.get("fore_l", null) as Node3D
	var fore_r: Node3D = parts.get("fore_r", null) as Node3D
	var leg_l: Node3D = parts.get("leg_l", null) as Node3D
	var leg_r: Node3D = parts.get("leg_r", null) as Node3D
	var knee_l: Node3D = parts.get("knee_l", null) as Node3D
	var knee_r: Node3D = parts.get("knee_r", null) as Node3D
	var head: Node3D = parts.get("head", parts.get("hair_crown", null)) as Node3D

	var arm_l_base: Vector3 = parts.get("arm_l_base", Vector3.ZERO) as Vector3
	var arm_r_base: Vector3 = parts.get("arm_r_base", Vector3.ZERO) as Vector3
	var fore_l_base: Vector3 = parts.get("fore_l_base", Vector3.ZERO) as Vector3
	var fore_r_base: Vector3 = parts.get("fore_r_base", Vector3.ZERO) as Vector3
	var leg_l_base: Vector3 = parts.get("leg_l_base", Vector3.ZERO) as Vector3
	var leg_r_base: Vector3 = parts.get("leg_r_base", Vector3.ZERO) as Vector3
	var knee_l_base: Vector3 = parts.get("knee_l_base", Vector3.ZERO) as Vector3
	var knee_r_base: Vector3 = parts.get("knee_r_base", Vector3.ZERO) as Vector3
	var head_base_pos: Vector3 = parts.get("head_base_pos", Vector3(0.0, 0.56, 0.025)) as Vector3

	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_dash: bool = (state == 2 or state == 5)
	var is_move: bool = (state == 1)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)

	if is_attack and not is_downed and not (state == 9):
		_animate_gear5_attack(
			t, dt, attack_phase, attack_id, atk_prog, phase_prog,
			body_root, head, arm_l, arm_r, fore_l, fore_r, leg_l, leg_r, knee_l, knee_r,
			arm_l_base, arm_r_base, fore_l_base, fore_r_base, leg_l_base, leg_r_base, head_base_pos
		)
	else:
		var body_pos := Vector3.ZERO
		var body_rot := Vector3.ZERO
		var body_scl := Vector3.ONE
		var head_pos := head_base_pos
		var head_rot := Vector3.ZERO
		var head_scl := Vector3.ONE
		var arm_l_rot := arm_l_base
		var arm_r_rot := arm_r_base
		var fore_l_rot := fore_l_base
		var fore_r_rot := fore_r_base
		var leg_l_rot := leg_l_base
		var leg_r_rot := leg_r_base
		var knee_l_rot := knee_l_base
		var knee_r_rot := knee_r_base
		var arm_l_scl := Vector3.ONE
		var arm_r_scl := Vector3.ONE
		var fore_l_scl := Vector3.ONE
		var fore_r_scl := Vector3.ONE
		var leg_l_scl := Vector3.ONE
		var leg_r_scl := Vector3.ONE
		var knee_l_scl := Vector3.ONE
		var knee_r_scl := Vector3.ONE
		var limb_blend: float = blend

		if is_downed:
			body_pos = Vector3(0.0, -0.62, 0.0)
			body_rot = Vector3(-1.48, 0.0, sin(t * 2.4) * 0.06)
			body_scl = Vector3(1.18, 0.72, 1.18)
			arm_l_rot = Vector3(-0.20, 0.0, -1.08)
			arm_r_rot = Vector3(-0.20, 0.0, 1.08)
			fore_l_rot = Vector3(-0.26, 0.0, 0.0)
			fore_r_rot = Vector3(-0.26, 0.0, 0.0)
			leg_l_rot = Vector3(0.05, 0.0, -0.40)
			leg_r_rot = Vector3(0.05, 0.0, 0.40)
			knee_l_rot = Vector3(0.18, 0.0, 0.0)
			knee_r_rot = Vector3(0.18, 0.0, 0.0)
			head_rot = Vector3(0.24, sin(t * 3.0) * 0.14, 0.0)
			head_scl = Vector3(1.12, 0.85, 1.12)
		elif is_hit:
			var wob: float = sin(t * 36.0)
			var wob2: float = cos(t * 28.0)
			body_pos = Vector3(wob2 * 0.04, -0.07, -0.06)
			body_rot = Vector3(-0.42 + wob * 0.10, wob * 0.22, wob2 * 0.18)
			body_scl = Vector3(1.0 + wob * 0.14, 1.0 - wob * 0.16, 1.0 + wob * 0.14)
			arm_l_rot = Vector3(-0.35 + wob * 0.22, 0.0, -0.92 + wob2 * 0.22)
			arm_r_rot = Vector3(-0.35 - wob * 0.22, 0.0, 0.92 - wob2 * 0.22)
			fore_l_rot = Vector3(-0.72 + wob2 * 0.25, 0.0, -0.22)
			fore_r_rot = Vector3(-0.72 - wob2 * 0.25, 0.0, 0.22)
			leg_l_rot = Vector3(-0.34, 0.0, -0.22)
			leg_r_rot = Vector3(0.24, 0.0, 0.22)
			knee_l_rot = Vector3(0.46, 0.0, 0.0)
			knee_r_rot = Vector3(0.36, 0.0, 0.0)
			head_rot = Vector3(-0.36, wob * 0.34, -wob2 * 0.24)
			head_scl = Vector3(1.0 + wob * 0.09, 1.0 - wob * 0.09, 1.0)
			limb_blend = clampf(dt * 26.0, 0.0, 1.0)
		elif is_guard:
			body_pos = Vector3(0.0, -0.15, -0.02)
			body_rot = Vector3(0.14, 0.0, 0.0)
			body_scl = Vector3(1.12, 0.86, 1.12)
			leg_l_rot = Vector3(-0.56, -0.18, -0.24)
			leg_r_rot = Vector3(-0.44, 0.18, 0.24)
			knee_l_rot = Vector3(0.95, 0.0, 0.0)
			knee_r_rot = Vector3(0.95, 0.0, 0.0)
			arm_l_rot = Vector3(-1.15, 0.36, 0.58)
			arm_r_rot = Vector3(-1.22, -0.36, -0.58)
			fore_l_rot = Vector3(-1.45, 0.18, 0.42)
			fore_r_rot = Vector3(-1.45, -0.18, -0.42)
			head_pos = head_base_pos + Vector3(0.0, -0.04, -0.02)
			head_rot = Vector3(0.20, 0.0, 0.0)
			limb_blend = clampf(dt * 20.0, 0.0, 1.0)
		elif is_charge:
			var pulse: float = sin(t * 24.0)
			body_pos = Vector3(pulse * 0.025, -0.14, 0.0)
			body_rot = Vector3(0.22, -0.24 + pulse * 0.05, 0.0)
			body_scl = Vector3(1.10 + pulse * 0.04, 0.88 - pulse * 0.04, 1.10 + pulse * 0.04)
			leg_l_rot = Vector3(-0.52, -0.12, -0.22)
			leg_r_rot = Vector3(-0.42, 0.12, 0.22)
			knee_l_rot = Vector3(0.92, 0.0, 0.0)
			knee_r_rot = Vector3(0.92, 0.0, 0.0)
			arm_l_rot = Vector3(-0.62, 0.24, -0.46)
			arm_r_rot = Vector3(0.22, -0.16, 0.34)
			fore_l_rot = Vector3(-1.45, 0.12, 0.0)
			fore_r_rot = Vector3(-1.55, -0.12, 0.0)
			head_rot = Vector3(-0.14, 0.18, sin(t * 14.0) * 0.08)
		elif not on_floor:
			var air_b: float = sin(t * 8.0)
			body_pos = Vector3(0.0, 0.08 + air_b * 0.03, 0.0)
			body_rot = Vector3(-0.14 + air_b * 0.04, sin(t * 4.5) * 0.14, cos(t * 4.5) * 0.06)
			body_scl = Vector3(0.92, 1.14, 0.92)
			leg_l_rot = Vector3(-1.16 + air_b * 0.10, -0.12, -0.22)
			leg_r_rot = Vector3(-0.76 - air_b * 0.10, 0.12, 0.22)
			knee_l_rot = Vector3(1.76, 0.0, 0.0)
			knee_r_rot = Vector3(1.38, 0.0, 0.0)
			arm_l_rot = Vector3(-2.12 + air_b * 0.12, -0.18, -0.92)
			arm_r_rot = Vector3(-2.12 - air_b * 0.12, 0.18, 0.92)
			fore_l_rot = Vector3(-0.46, 0.0, -0.15)
			fore_r_rot = Vector3(-0.46, 0.0, 0.15)
			head_rot = Vector3(-0.18, sin(t * 5.0) * 0.12, 0.0)
		elif is_dash or is_move:
			var run_spd: float = clampf(spd_ratio, 0.45, 1.35)
			var freq: float = 17.0 if is_dash else (11.5 * clampf(spd_ratio, 0.65, 1.25))
			var amp: float = 1.22 if is_dash else clampf(0.55 + spd_ratio * 0.55, 0.55, 1.15)
			var ph_l: float = t * freq
			var ph_r: float = ph_l + PI
			var cl: float = cos(ph_l)
			var sl: float = sin(ph_l)
			var cr: float = cos(ph_r)
			var sr: float = sin(ph_r)
			var hop: float = absf(sl) * (0.075 if is_dash else 0.048 * run_spd)
			var run_sq: float = sl * (0.075 if is_dash else 0.042)
			body_pos = Vector3(0.0, hop - 0.02, 0.04 if is_dash else 0.0)
			body_rot = Vector3(0.42 if is_dash else (0.20 * run_spd), sl * (0.16 if is_dash else 0.12), cl * (0.08 if is_dash else 0.05))
			body_scl = Vector3(1.0 - run_sq * 0.5, 1.0 + run_sq, 1.0 - run_sq * 0.5)
			leg_l_rot = Vector3(-0.18 - cl * 0.96 * amp, -0.06, -0.16 if is_dash else -0.08)
			leg_r_rot = Vector3(-0.18 - cr * 0.96 * amp, 0.06, 0.16 if is_dash else 0.08)
			knee_l_rot = Vector3(clampf(0.86 - (0.55 * cl + 0.62 * sl) * amp, 0.12, 1.88), 0.0, 0.0)
			knee_r_rot = Vector3(clampf(0.86 - (0.55 * cr + 0.62 * sr) * amp, 0.12, 1.88), 0.0, 0.0)
			var leg_str: float = 0.14 if is_dash else 0.06
			leg_l_scl = Vector3(0.96, 1.0 + absf(cl) * leg_str, 0.96)
			leg_r_scl = Vector3(0.96, 1.0 + absf(cr) * leg_str, 0.96)
			if is_dash:
				arm_l_rot = Vector3(-0.45 + sl * 1.48, cl * 0.25, -0.78 - cl * 0.26)
				arm_r_rot = Vector3(-0.45 + sr * 1.48, cr * 0.25, 0.78 + cr * 0.26)
				fore_l_rot = Vector3(-0.78 - cl * 0.52, 0.0, -0.22)
				fore_r_rot = Vector3(-0.78 - cr * 0.52, 0.0, 0.22)
				arm_l_scl = Vector3(0.92, 1.18 + absf(sl) * 0.14, 0.92)
				arm_r_scl = Vector3(0.92, 1.18 + absf(sr) * 0.14, 0.92)
			else:
				arm_l_rot = Vector3(-0.35 + sl * 0.85 * amp, 0.10, -0.45 - cl * 0.18)
				arm_r_rot = Vector3(-0.35 + sr * 0.85 * amp, -0.10, 0.45 + cr * 0.18)
				fore_l_rot = Vector3(-1.15 - cl * 0.35, 0.0, -0.14)
				fore_r_rot = Vector3(-1.15 - cr * 0.35, 0.0, 0.14)
			head_rot = Vector3(-0.24 if is_dash else -0.10, -sl * 0.10, sin(t * 10.0) * 0.06)
			limb_blend = clampf(dt * (22.0 if is_dash else 18.0), 0.0, 1.0)
		elif state == 3: # BRAKE
			body_pos = Vector3(0.0, -0.08, 0.0)
			body_rot = Vector3(-0.30, 0.0, 0.0)
			body_scl = Vector3(1.06, 0.92, 1.06)
			leg_l_rot = Vector3(-0.72, -0.12, -0.18)
			leg_r_rot = Vector3(0.38, 0.12, 0.18)
			knee_l_rot = Vector3(0.75, 0.0, 0.0)
			knee_r_rot = Vector3(0.45, 0.0, 0.0)
			arm_l_rot = Vector3(-0.95, 0.0, -0.78)
			arm_r_rot = Vector3(-0.95, 0.0, 0.78)
			fore_l_rot = Vector3(-0.65, 0.0, 0.0)
			fore_r_rot = Vector3(-0.65, 0.0, 0.0)
		elif state == 15: # AIMING
			var aim_b: float = sin(t * 7.5)
			body_pos = Vector3(0.0, -0.08 + aim_b * 0.02, 0.0)
			body_rot = Vector3(0.14, -0.34, 0.0)
			leg_l_rot = Vector3(-0.36, -0.12, -0.18)
			leg_r_rot = Vector3(0.32, 0.12, 0.18)
			knee_l_rot = Vector3(0.58, 0.0, 0.0)
			knee_r_rot = Vector3(0.52, 0.0, 0.0)
			arm_l_rot = Vector3(-1.42, 0.22, -0.16)
			fore_l_rot = Vector3(-0.22, 0.0, 0.0)
			arm_r_rot = Vector3(0.65, -0.16, 0.32)
			fore_r_rot = Vector3(-0.95, 0.0, 0.0)
			head_rot = Vector3(-0.08, 0.30, 0.0)
		elif state == 14: # WAKEUP_ROLL
			body_pos = Vector3(0.0, -0.22, 0.0)
			body_rot = Vector3(wrapf(t * 14.0, -PI, PI), 0.0, 0.0)
			body_scl = Vector3(1.12, 0.84, 1.12)
			leg_l_rot = Vector3(-1.10, 0.0, -0.15)
			leg_r_rot = Vector3(-1.10, 0.0, 0.15)
			knee_l_rot = Vector3(1.75, 0.0, 0.0)
			knee_r_rot = Vector3(1.75, 0.0, 0.0)
			arm_l_rot = Vector3(-1.15, 0.25, 0.28)
			arm_r_rot = Vector3(-1.15, -0.25, -0.28)
			fore_l_rot = Vector3(-1.50, 0.0, 0.0)
			fore_r_rot = Vector3(-1.50, 0.0, 0.0)
			limb_blend = clampf(dt * 24.0, 0.0, 1.0)
		else: # IDLE (+ grab/throw fallback)
			var s: float = sin(t * 6.4)
			var sq: float = s * 0.042
			body_pos = Vector3(0.0, -0.02 + s * 0.032, 0.0)
			body_rot = Vector3(0.04 + s * 0.04, sin(t * 3.0) * 0.12, cos(t * 3.2) * 0.05)
			body_scl = Vector3(1.0 - sq * 0.5, 1.0 + sq, 1.0 - sq * 0.5)
			leg_l_rot = leg_l_base + Vector3(-0.10 - s * 0.08, 0.0, 0.0)
			leg_r_rot = leg_r_base + Vector3(-0.08 - s * 0.08, 0.0, 0.0)
			knee_l_rot = knee_l_base + Vector3(0.22 + (1.0 - s) * 0.10, 0.0, 0.0)
			knee_r_rot = knee_r_base + Vector3(0.22 + (1.0 - s) * 0.10, 0.0, 0.0)
			arm_l_rot = arm_l_base + Vector3(s * 0.24, sin(t * 4.5) * 0.14, -s * 0.18)
			arm_r_rot = arm_r_base + Vector3(-s * 0.22, cos(t * 4.2) * 0.10, s * 0.15)
			fore_l_rot = fore_l_base + Vector3(s * 0.18, 0.0, sin(t * 5.0) * 0.10)
			fore_r_rot = fore_r_base + Vector3(-s * 0.16, 0.0, 0.0)
			head_pos = head_base_pos + Vector3(0.0, s * 0.018, 0.0)
			head_rot = Vector3(-0.06 + sin(t * 12.8) * 0.06, sin(t * 3.0) * 0.10, cos(t * 3.2) * 0.07)
			head_scl = Vector3(1.0 + sin(t * 12.8) * 0.03, 1.0 + cos(t * 12.8) * 0.035, 1.0 + sin(t * 12.8) * 0.03)

		if is_instance_valid(body_root) and state != 14:
			body_root.rotation.x = wrapf(body_root.rotation.x, -PI, PI)
		_lerp_xform(body_root, body_pos, body_rot, body_scl, limb_blend)
		_lerp_xform(head, head_pos, head_rot, head_scl, limb_blend)
		_lerp_rot_scl(arm_l, arm_l_rot, arm_l_scl, limb_blend)
		_lerp_rot_scl(arm_r, arm_r_rot, arm_r_scl, limb_blend)
		_lerp_rot_scl(fore_l, fore_l_rot, fore_l_scl, limb_blend)
		_lerp_rot_scl(fore_r, fore_r_rot, fore_r_scl, limb_blend)
		_lerp_rot_scl(leg_l, leg_l_rot, leg_l_scl, limb_blend)
		_lerp_rot_scl(leg_r, leg_r_rot, leg_r_scl, limb_blend)
		_lerp_rot_scl(knee_l, knee_l_rot, knee_l_scl, limb_blend)
		_lerp_rot_scl(knee_r, knee_r_rot, knee_r_scl, limb_blend)

	_animate_gear5_fx(t, is_attack, is_active, is_dash, is_charge, is_guard, is_hit, is_downed, on_floor, spd_ratio, blend, parts)


static func _animate_gear5_attack(
	t: float,
	dt: float,
	attack_phase: String,
	attack_id: String,
	atk_prog: float,
	phase_prog: float,
	body_root: Node3D,
	head: Node3D,
	arm_l: Node3D,
	arm_r: Node3D,
	fore_l: Node3D,
	fore_r: Node3D,
	leg_l: Node3D,
	leg_r: Node3D,
	knee_l: Node3D,
	knee_r: Node3D,
	arm_l_base: Vector3,
	arm_r_base: Vector3,
	fore_l_base: Vector3,
	fore_r_base: Vector3,
	leg_l_base: Vector3,
	leg_r_base: Vector3,
	head_base_pos: Vector3
) -> void:
	var p: float = clampf(phase_prog, 0.0, 1.0)
	var is_gatling: bool = (attack_id in G5_GATLING_IDS)
	var is_bazooka: bool = (attack_id == "a_b_bazooka")
	var is_axe_slam: bool = (attack_id in G5_AXE_IDS)
	var is_kick: bool = (attack_id in G5_KICK_IDS)
	var is_upper: bool = (attack_id in G5_UPPER_IDS)
	var is_sweep: bool = (attack_id in G5_SWEEP_IDS)
	var is_pistol: bool = (attack_id in G5_PISTOL_IDS)
	var is_left_lead: bool = (attack_id in G5_LEFT_IDS)

	var body_pos := Vector3.ZERO
	var body_rot := Vector3.ZERO
	var body_scl := Vector3.ONE
	var head_pos := head_base_pos
	var head_rot := Vector3.ZERO
	var head_scl := Vector3.ONE
	var arm_l_rot := arm_l_base
	var arm_r_rot := arm_r_base
	var fore_l_rot := fore_l_base
	var fore_r_rot := fore_r_base
	var leg_l_rot := leg_l_base
	var leg_r_rot := leg_r_base
	var knee_l_rot := Vector3(0.32, 0.0, 0.0)
	var knee_r_rot := Vector3(0.32, 0.0, 0.0)
	var arm_l_scl := Vector3.ONE
	var arm_r_scl := Vector3.ONE
	var fore_l_scl := Vector3.ONE
	var fore_r_scl := Vector3.ONE
	var leg_l_scl := Vector3.ONE
	var leg_r_scl := Vector3.ONE
	var knee_l_scl := Vector3.ONE
	var knee_r_scl := Vector3.ONE
	var abl: float = clampf(dt * 26.0, 0.0, 1.0)

	if attack_phase == "windup" or attack_phase == "startup":
		abl = clampf(dt * 22.0, 0.0, 1.0)
		body_pos = Vector3(0.0, -0.10, -0.06)
		body_rot = Vector3(-0.22, 0.0, 0.0)
		body_scl = Vector3(1.10, 0.88, 1.08)
		leg_l_rot = Vector3(-0.46, -0.12, -0.16)
		leg_r_rot = Vector3(0.36, 0.12, 0.16)
		knee_l_rot = Vector3(0.82, 0.0, 0.0)
		knee_r_rot = Vector3(0.82, 0.0, 0.0)
		if is_bazooka:
			body_rot = Vector3(-0.28, 0.0, 0.0)
			arm_l_rot = Vector3(1.15, -0.12, -0.35)
			arm_r_rot = Vector3(1.15, 0.12, 0.35)
			fore_l_rot = Vector3(-0.35, 0.0, 0.0)
			fore_r_rot = Vector3(-0.35, 0.0, 0.0)
		elif is_gatling:
			arm_l_rot = Vector3(0.45, 0.15, -0.28)
			arm_r_rot = Vector3(0.45, -0.15, 0.28)
			fore_l_rot = Vector3(-1.75, 0.0, 0.0)
			fore_r_rot = Vector3(-1.75, 0.0, 0.0)
		elif is_axe_slam:
			body_pos = Vector3(0.0, 0.14, -0.04)
			body_rot = Vector3(-0.30, -0.18, 0.0)
			if attack_id == "j_z_axe" or attack_id == "air_x":
				leg_r_rot = Vector3(-2.55, 0.0, 0.18)
				knee_r_rot = Vector3(0.14, 0.0, 0.0)
				leg_r_scl = Vector3(1.12, 1.32, 1.12)
				arm_l_rot = Vector3(-0.95, 0.0, -0.82)
				arm_r_rot = Vector3(-0.95, 0.0, 0.82)
			else:
				arm_l_rot = Vector3(-2.68, 0.15, -0.22)
				arm_r_rot = Vector3(-2.68, -0.15, 0.22)
				fore_l_rot = Vector3(-0.35, 0.0, 0.0)
				fore_r_rot = Vector3(-0.35, 0.0, 0.0)
		elif is_kick:
			body_rot = Vector3(-0.18, -0.58, -0.14)
			leg_r_rot = Vector3(0.66, 0.10, 0.26)
			knee_r_rot = Vector3(1.48, 0.0, 0.0)
			arm_l_rot = Vector3(-0.85, 0.32, -0.36)
			arm_r_rot = Vector3(-0.65, -0.28, 0.36)
		elif is_left_lead:
			body_rot = Vector3(-0.20, -0.62, 0.0)
			arm_l_rot = Vector3(1.12, 0.12, -0.32)
			fore_l_rot = Vector3(-0.48, 0.0, 0.0)
			arm_r_rot = Vector3(-0.82, -0.24, 0.26)
			fore_r_rot = Vector3(-1.42, 0.0, 0.0)
		else:
			body_rot = Vector3(-0.22, 0.64, 0.0)
			arm_r_rot = Vector3(1.18, -0.12, 0.32)
			fore_r_rot = Vector3(-0.48, 0.0, 0.0)
			arm_l_rot = Vector3(-0.82, 0.24, -0.26)
			fore_l_rot = Vector3(-1.42, 0.0, 0.0)
		head_rot = Vector3(0.10, -body_rot.y * 0.5, 0.0)
	elif attack_phase == "active":
		abl = clampf(dt * 32.0, 0.0, 1.0)
		var snap: float = clampf(sin(clampf(p, 0.06, 0.94) * PI), 0.38, 1.0)
		leg_l_rot = Vector3(-0.48, -0.08, -0.12)
		leg_r_rot = Vector3(0.44, 0.08, 0.12)
		knee_l_rot = Vector3(0.48, 0.0, 0.0)
		knee_r_rot = Vector3(0.30, 0.0, 0.0)
		if is_gatling:
			var fl: float = sin(t * 52.0)
			body_pos = Vector3(0.0, -0.04, 0.18)
			body_rot = Vector3(0.28, fl * 0.42, 0.0)
			body_scl = Vector3(0.96, 1.02, 1.12)
			arm_l_rot = Vector3(-1.58 + fl * 0.24, 0.08, -0.06)
			arm_r_rot = Vector3(-1.58 - fl * 0.24, -0.08, 0.06)
			fore_l_rot = Vector3(lerpf(-1.55, -0.05, maxf(0.0, fl)), 0.0, 0.0)
			fore_r_rot = Vector3(lerpf(-1.55, -0.05, maxf(0.0, -fl)), 0.0, 0.0)
			var l_ext: float = maxf(0.0, fl)
			var r_ext: float = maxf(0.0, -fl)
			arm_l_scl = Vector3(0.90, 1.0 + 0.58 * l_ext, 0.90)
			fore_l_scl = Vector3(1.04, 1.0 + 0.42 * l_ext, 1.04)
			arm_r_scl = Vector3(0.90, 1.0 + 0.58 * r_ext, 0.90)
			fore_r_scl = Vector3(1.04, 1.0 + 0.42 * r_ext, 1.04)
		elif is_bazooka:
			body_pos = Vector3(0.0, -0.04, 0.24)
			body_rot = Vector3(0.34, 0.0, 0.0)
			body_scl = Vector3(0.92, 0.98, 1.16)
			arm_l_rot = Vector3(-1.56, 0.12, -0.05)
			arm_r_rot = Vector3(-1.56, -0.12, 0.05)
			fore_l_rot = Vector3(-0.05, 0.0, 0.0)
			fore_r_rot = Vector3(-0.05, 0.0, 0.0)
			var baz_s: float = 1.0 + 0.72 * snap
			var baz_fs: float = 1.0 + 0.48 * snap
			arm_l_scl = Vector3(0.88, baz_s, 0.88)
			arm_r_scl = Vector3(0.88, baz_s, 0.88)
			fore_l_scl = Vector3(1.08, baz_fs, 1.08)
			fore_r_scl = Vector3(1.08, baz_fs, 1.08)
		elif is_axe_slam:
			var slam_t: float = clampf(p * 1.45, 0.0, 1.0)
			if attack_id == "j_z_axe" or attack_id == "air_x":
				body_pos = Vector3(0.0, lerpf(0.14, -0.10, slam_t), 0.18)
				body_rot = Vector3(lerpf(-0.12, 0.42, slam_t), -0.16, 0.0)
				leg_r_rot = Vector3(lerpf(-2.65, -0.45, slam_t), 0.0, 0.16)
				knee_r_rot = Vector3(0.08, 0.0, 0.0)
				leg_r_scl = Vector3(1.16, 1.56 * snap + (1.0 - snap), 1.16)
				knee_r_scl = Vector3(1.22, 1.38 * snap + (1.0 - snap), 1.22)
				leg_l_rot = Vector3(0.28, 0.0, -0.16)
				knee_l_rot = Vector3(0.32, 0.0, 0.0)
				arm_l_rot = Vector3(-0.85, 0.0, -0.95)
				arm_r_rot = Vector3(-0.85, 0.0, 0.95)
			else:
				body_pos = Vector3(0.0, -0.12, 0.24)
				body_rot = Vector3(0.44, 0.0, 0.0)
				body_scl = Vector3(1.16, 0.84, 1.16)
				arm_l_rot = Vector3(lerpf(-2.55, -0.78, slam_t), 0.10, -0.12)
				arm_r_rot = Vector3(lerpf(-2.55, -0.78, slam_t), -0.10, 0.12)
				fore_l_rot = Vector3(-0.12, 0.0, 0.0)
				fore_r_rot = Vector3(-0.12, 0.0, 0.0)
				arm_l_scl = Vector3(1.20, 1.56 * snap + (1.0 - snap), 1.20)
				arm_r_scl = Vector3(1.20, 1.56 * snap + (1.0 - snap), 1.20)
				fore_l_scl = Vector3(1.26, 1.32 * snap + (1.0 - snap), 1.26)
				fore_r_scl = Vector3(1.26, 1.32 * snap + (1.0 - snap), 1.26)
		elif is_kick:
			body_pos = Vector3(0.0, 0.06, 0.16)
			body_rot = Vector3(-0.20, 0.68, 0.26)
			body_scl = Vector3(1.04, 0.96, 1.10)
			leg_r_rot = Vector3(-1.58, -0.12, 0.36)
			knee_r_rot = Vector3(0.06, 0.0, 0.0)
			leg_r_scl = Vector3(0.90, 1.56 * snap + (1.0 - snap), 0.90)
			knee_r_scl = Vector3(1.08, 1.34 * snap + (1.0 - snap), 1.08)
			leg_l_rot = Vector3(0.28, 0.0, -0.14)
			knee_l_rot = Vector3(0.26, 0.0, 0.0)
			arm_l_rot = Vector3(-0.78, 0.32, -0.45)
			arm_r_rot = Vector3(0.35, -0.25, 0.52)
		elif is_upper:
			body_pos = Vector3(0.0, 0.18, 0.16)
			body_rot = Vector3(-0.18, -0.62, 0.0)
			body_scl = Vector3(0.92, 1.14, 0.92)
			arm_r_rot = Vector3(-2.68, -0.14, 0.12)
			fore_r_rot = Vector3(-0.10, 0.0, 0.0)
			arm_r_scl = Vector3(0.92, 1.50 * snap + (1.0 - snap), 0.92)
			fore_r_scl = Vector3(1.08, 1.28 * snap + (1.0 - snap), 1.08)
			arm_l_rot = Vector3(0.35, 0.20, -0.35)
			leg_r_rot = Vector3(-1.12, 0.0, 0.08)
			knee_r_rot = Vector3(1.36, 0.0, 0.0)
		elif is_sweep:
			var sw: float = lerpf(-0.95, 0.95, p)
			body_pos = Vector3(0.0, -0.05, 0.20)
			body_rot = Vector3(0.24, sw * 0.75, 0.0)
			arm_r_rot = Vector3(-1.52, -sw, 0.16)
			fore_r_rot = Vector3(-0.08, 0.0, 0.0)
			arm_r_scl = Vector3(0.92, 1.48 * snap + (1.0 - snap), 0.92)
			fore_r_scl = Vector3(1.06, 1.24 * snap + (1.0 - snap), 1.06)
			arm_l_rot = Vector3(0.36, 0.28, -0.32)
		elif is_left_lead:
			body_pos = Vector3(0.0, -0.04, 0.22)
			body_rot = Vector3(0.26, 0.68, 0.0)
			body_scl = Vector3(0.94, 1.02, 1.12)
			arm_l_rot = Vector3(-1.58, 0.14, -0.04)
			fore_l_rot = Vector3(-0.04, 0.0, 0.0)
			arm_l_scl = Vector3(0.88, 1.0 + 0.54 * snap, 0.88)
			fore_l_scl = Vector3(1.06, 1.0 + 0.34 * snap, 1.06)
			arm_r_rot = Vector3(0.35, -0.22, 0.26)
			fore_r_rot = Vector3(-1.45, 0.0, 0.0)
		else:
			var str_amp: float = 0.72 if is_pistol else 0.56
			var f_amp: float = 0.44 if is_pistol else 0.34
			body_pos = Vector3(0.0, -0.05, 0.26 if is_pistol else 0.22)
			body_rot = Vector3(0.28, -0.72, 0.0)
			body_scl = Vector3(0.94, 1.02, 1.14)
			arm_r_rot = Vector3(-1.60, -0.14, 0.04)
			fore_r_rot = Vector3(-0.04, 0.0, 0.0)
			arm_r_scl = Vector3(0.88, 1.0 + str_amp * snap, 0.88)
			fore_r_scl = Vector3(1.08, 1.0 + f_amp * snap, 1.08)
			arm_l_rot = Vector3(0.38, 0.22, -0.26)
			fore_l_rot = Vector3(-1.45, 0.0, 0.0)
		head_rot = Vector3(-0.14, -body_rot.y * 0.45, 0.0)
	else: # recovery — bouncy elastic snap-back!
		abl = clampf(dt * 18.0, 0.0, 1.0)
		var rec: float = clampf(p if p > 0.0 else atk_prog, 0.0, 1.0)
		var wobble: float = sin(rec * PI * 3.0) * (1.0 - rec)
		body_pos = Vector3(0.0, lerpf(-0.06, -0.02, rec), lerpf(0.14, 0.0, rec))
		body_rot = Vector3(lerpf(0.16, 0.04, rec), lerpf(-0.28, 0.08, rec), wobble * 0.08)
		body_scl = Vector3(1.0 + wobble * 0.10, 1.0 - wobble * 0.12, 1.0 + wobble * 0.10)
		arm_l_rot = arm_l_base.lerp(Vector3(-0.75, 0.15, -0.45), 1.0 - rec)
		arm_r_rot = arm_r_base.lerp(Vector3(-0.82, -0.15, 0.45), 1.0 - rec)
		fore_l_rot = fore_l_base.lerp(Vector3(-1.25, 0.0, 0.0), 1.0 - rec)
		fore_r_rot = fore_r_base.lerp(Vector3(-1.25, 0.0, 0.0), 1.0 - rec)
		arm_l_scl = Vector3(1.0 + wobble * 0.08, 1.0 - wobble * 0.16, 1.0 + wobble * 0.08)
		arm_r_scl = Vector3(1.0 + wobble * 0.08, 1.0 - wobble * 0.16, 1.0 + wobble * 0.08)
		leg_l_rot = leg_l_base + Vector3(-0.14, 0.0, 0.0)
		leg_r_rot = leg_r_base + Vector3(-0.08, 0.0, 0.0)
		knee_l_rot = Vector3(0.36, 0.0, 0.0)
		knee_r_rot = Vector3(0.36, 0.0, 0.0)

	_lerp_xform(body_root, body_pos, body_rot, body_scl, abl)
	_lerp_xform(head, head_pos, head_rot, head_scl, abl)
	_lerp_rot_scl(arm_l, arm_l_rot, arm_l_scl, abl)
	_lerp_rot_scl(arm_r, arm_r_rot, arm_r_scl, abl)
	_lerp_rot_scl(fore_l, fore_l_rot, fore_l_scl, abl)
	_lerp_rot_scl(fore_r, fore_r_rot, fore_r_scl, abl)
	_lerp_rot_scl(leg_l, leg_l_rot, leg_l_scl, abl)
	_lerp_rot_scl(leg_r, leg_r_rot, leg_r_scl, abl)
	_lerp_rot_scl(knee_l, knee_l_rot, knee_l_scl, abl)
	_lerp_rot_scl(knee_r, knee_r_rot, knee_r_scl, abl)


static func _animate_gear5_fx(
	t: float,
	is_attack: bool,
	is_active: bool,
	is_dash: bool,
	is_charge: bool,
	is_guard: bool,
	is_hit: bool,
	is_downed: bool,
	on_floor: bool,
	spd_ratio: float,
	blend: float,
	parts: Dictionary
) -> void:
	var bounce_freq: float = 15.0 if is_dash else (11.0 if is_attack else 6.4)
	var s: float = sin(t * bounce_freq)

	var hagoromo: Node3D = parts.get("hagoromo", null) as Node3D
	if is_instance_valid(hagoromo):
		var h_pos := Vector3(0.0, s * 0.045, 0.0)
		var h_rot := Vector3(s * 0.06, sin(t * 3.0) * 0.08, cos(t * 3.4) * 0.05)
		var h_scl := Vector3(1.0 + s * 0.04, 1.0 - s * 0.032, 1.0 + s * 0.02)
		if is_downed:
			h_pos = Vector3(0.0, -0.14, -0.08)
			h_rot = Vector3(-1.18, 0.0, 0.0)
			h_scl = Vector3(1.18, 0.72, 1.06)
		elif is_hit:
			var hw: float = sin(t * 32.0)
			h_pos = Vector3(hw * 0.04, -0.06, -0.06)
			h_rot = Vector3(-0.34, hw * 0.24, cos(t * 28.0) * 0.16)
			h_scl = Vector3(1.0 + hw * 0.10, 1.0 - hw * 0.10, 1.0)
		elif is_guard:
			h_pos = Vector3(0.0, -0.10, 0.06)
			h_rot = Vector3(0.18, 0.0, 0.0)
			h_scl = Vector3(0.90, 1.04, 0.86)
		elif not on_floor:
			h_pos = Vector3(0.0, 0.12 + s * 0.04, -0.04)
			h_rot = Vector3(-0.12, sin(t * 4.0) * 0.10, 0.0)
			h_scl = Vector3(1.18, 1.10, 1.12)
		elif is_dash:
			h_pos = Vector3(0.0, s * 0.075, -0.10)
			h_rot = Vector3(0.22, sin(t * 6.0) * 0.10, cos(t * 6.0) * 0.06)
			h_scl = Vector3(1.08, 1.0 - s * 0.06, 1.16)
		elif is_active:
			h_pos = Vector3(0.0, s * 0.065, 0.04)
			h_rot = Vector3(0.10, sin(t * 5.0) * 0.10, 0.0)
			h_scl = Vector3(1.12, 1.0 - s * 0.06, 1.10)
		elif spd_ratio > 0.1:
			h_pos = Vector3(0.0, s * 0.055, -0.04 * spd_ratio)
			h_rot = Vector3(0.10 * spd_ratio, sin(t * 4.5) * 0.09, cos(t * 4.5) * 0.06)
		_lerp_xform(hagoromo, h_pos, h_rot, h_scl, blend)

	var puffs: Array = parts.get("puffs", []) as Array
	for i in puffs.size():
		var puff: Node3D = puffs[i] as Node3D
		if is_instance_valid(puff):
			var bp: Vector3 = puff.get_meta("base_pos") as Vector3
			var p_wave: float = sin(t * (10.5 if is_dash else 7.2) + float(i) * 0.95)
			puff.position.y = bp.y + p_wave * (0.045 if (is_dash or is_active) else 0.025)
			var ps: float = (1.10 if is_active else 1.0) + p_wave * 0.095
			puff.scale = Vector3(ps, 1.0 / sqrt(ps), ps)

	var gpuffs: Array = parts.get("ground_puffs", []) as Array
	for gi in gpuffs.size():
		var gp: Node3D = gpuffs[gi] as Node3D
		if is_instance_valid(gp):
			if not on_floor:
				gp.scale = gp.scale.lerp(Vector3.ONE * 0.05, blend)
			else:
				var g_wave: float = sin(t * (12.0 if is_dash else 5.8) + float(gi) * 1.4)
				var gs_base: float = 1.35 if is_dash else (1.22 if is_active else (1.12 if spd_ratio > 0.2 else 1.0))
				var gs: float = maxf(0.40, gs_base + g_wave * 0.12)
				gp.scale = gp.scale.lerp(Vector3(gs, 1.0 / sqrt(gs), gs), blend)

	var flares: Array = parts.get("eye_flares", []) as Array
	for fi in flares.size():
		var fl: Node3D = flares[fi] as Node3D
		if is_instance_valid(fl):
			var fs: float = (1.48 if is_hit else (1.30 if is_active else 1.0)) + sin(t * 14.0 + float(fi)) * 0.08
			fl.scale = Vector3(fs, fs, 1.0)

	var sparks: Array = parts.get("comic_sparks", []) as Array
	for si in sparks.size():
		var sp: Node3D = sparks[si] as Node3D
		if is_instance_valid(sp):
			var sb: Vector3 = sp.get_meta("base_pos") as Vector3
			var sw: float = sin(t * 8.0 + float(si) * 1.7)
			sp.position.y = sb.y + sw * 0.035
			var ss: float = (1.15 if (is_active or is_dash) else 0.85) + 0.35 * absf(sw)
			sp.scale = Vector3.ONE * ss

	var step_t: float = floor(t * 14.0)
	var bolts: Array = parts.get("bolts", []) as Array
	for bi in bolts.size():
		var b: Node3D = bolts[bi] as Node3D
		if is_instance_valid(b):
			var br: Vector3 = b.get_meta("base_rot") as Vector3
			var jitter: float = sin(step_t * 3.7 + float(bi) * 2.3)
			b.rotation = br + Vector3(jitter * 0.35, sin(step_t * 2.9 + float(bi)) * 0.45, cos(step_t * 4.1 + float(bi)) * 0.35)
			var bs: float = (0.55 if is_downed else (1.32 if (is_active or is_charge) else 0.96)) + absf(jitter) * 0.24
			b.scale = Vector3.ONE * bs


static func _animate_wings_generic(
	t: float,
	state: int,
	attack_phase: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary,
	idle_amp: float,
	idle_spd: float
) -> void:
	var wl: Node3D = parts.get("wing_left", null) as Node3D
	var wr: Node3D = parts.get("wing_right", null) as Node3D
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_move: bool = (state == 1)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)

	var beat_spd: float = idle_spd
	var beat_amp: float = idle_amp
	var yaw_flare: float = 0.06
	var pitch_flare: float = 0.0
	var roll_flare: float = 0.0
	var scl_boost: float = 1.0
	var asym_l: Vector3 = Vector3.ZERO
	var asym_r: Vector3 = Vector3.ZERO

	if is_downed:
		yaw_flare = 0.24
		pitch_flare = 0.42
		roll_flare = 0.48
		scl_boost = 0.80
		beat_amp = idle_amp * 0.25
	elif is_hit:
		var jolt: float = sin(t * 38.0)
		yaw_flare = 0.28
		pitch_flare = -0.18
		scl_boost = 0.94 + absf(jolt) * 0.10
		asym_l = Vector3(jolt * 0.28, -jolt * 0.25, jolt * 0.22)
		asym_r = Vector3(-jolt * 0.26, -jolt * 0.22, jolt * 0.24)
	elif is_guard:
		# Fold wings forward (+Z) like an elemental barrier!
		yaw_flare = -1.04
		pitch_flare = -0.14
		roll_flare = 0.20
		scl_boost = 1.06
		beat_amp = idle_amp * 0.35
	elif is_active:
		var pulse: float = sin(clampf(phase_prog, 0.05, 0.95) * PI)
		yaw_flare = 0.44 + pulse * 0.32
		pitch_flare = -0.22
		roll_flare = -0.14
		scl_boost = 1.14 + pulse * 0.12
	elif is_windup or is_charge:
		var ch_jit: float = sin(t * 28.0) * 0.04 if is_charge else 0.0
		yaw_flare = -0.38
		pitch_flare = -0.12
		roll_flare = -0.10 + ch_jit
		scl_boost = 0.95 + absf(ch_jit)
	elif is_attack:
		var rec: float = clampf(phase_prog, 0.0, 1.0)
		yaw_flare = lerpf(0.36, 0.08, rec)
		pitch_flare = lerpf(-0.14, 0.0, rec)
		scl_boost = lerpf(1.10, 1.0, rec)
	elif not on_floor:
		# High wingbeat flare mid-air!
		beat_spd = idle_spd * 1.45
		beat_amp = idle_amp * 1.75
		yaw_flare = 0.36
		pitch_flare = -0.20
		roll_flare = -0.16
		scl_boost = 1.14
	elif is_dash:
		# Aerodynamic swept-back wings (-Z)!
		beat_spd = 14.0
		beat_amp = 0.08
		yaw_flare = 0.58
		pitch_flare = 0.22
		roll_flare = 0.18
		scl_boost = 1.12
	elif is_move:
		var sr: float = clampf(spd_ratio, 0.3, 1.3)
		beat_spd = idle_spd + 4.5 * sr
		beat_amp = idle_amp * (1.0 + 0.55 * sr)
		yaw_flare = 0.16 * sr
		pitch_flare = 0.12 * sr
		scl_boost = 1.0 + 0.05 * sr

	var beat: float = sin(t * beat_spd) * beat_amp
	if is_instance_valid(wl):
		var tl_rot := Vector3(pitch_flare + beat * 0.25, -yaw_flare - beat, roll_flare + beat * 0.45) + asym_l
		wl.rotation = wl.rotation.lerp(tl_rot, blend)
		wl.scale = wl.scale.lerp(Vector3.ONE * scl_boost, blend)
	if is_instance_valid(wr):
		var tr_rot := Vector3(pitch_flare + beat * 0.25, yaw_flare + beat, -roll_flare - beat * 0.45) + asym_r
		wr.rotation = wr.rotation.lerp(tr_rot, blend)
		wr.scale = wr.scale.lerp(Vector3.ONE * scl_boost, blend)


static func _animate_magma(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	_attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, state, attack_phase, spd_ratio, on_floor, phase_prog, hit_t, blend, parts, 0.14, 3.6)
	_sync_attached_parts(parts)

	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)

	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	if is_instance_valid(ring):
		var r_pos := Vector3(0.0, 0.34 + sin(t * 3.4) * 0.04, 0.0)
		var r_scl := Vector3.ONE
		var r_rot_x: float = 0.0
		var r_rot_z: float = 0.0
		var r_spin: float = 1.7 + spd_ratio * 1.8
		if is_downed:
			r_pos = Vector3(0.0, -0.32, 0.0)
			r_scl = Vector3.ONE * 0.82
			r_spin = 0.4
		elif is_hit:
			r_scl = Vector3.ONE * (1.28 + sin(t * 32.0) * 0.08)
			r_rot_z = sin(t * 28.0) * 0.28
			r_spin = 0.6
		elif is_guard:
			# Boulders tighten forward in front as molten barrier
			r_pos = Vector3(0.0, 0.32, 0.26)
			r_scl = Vector3(0.86, 0.90, 0.64)
			r_spin = 1.0
		elif is_active:
			var surge: float = sin(clampf(phase_prog, 0.05, 0.95) * PI)
			r_pos = Vector3(0.0, 0.34, 0.44 * surge)
			r_scl = Vector3.ONE * (1.20 + surge * 0.14)
			r_spin = 5.4
		elif is_windup or is_charge:
			r_pos = Vector3(0.0, 0.34, -0.10)
			r_scl = Vector3.ONE * 0.84
			r_spin = 3.2
		elif not on_floor:
			r_pos = Vector3(0.0, 0.42, 0.0)
			r_scl = Vector3.ONE * 1.12
			r_spin = 2.8
		elif is_dash:
			r_pos = Vector3(0.0, 0.34, -0.10)
			r_rot_x = 0.24
			r_scl = Vector3(0.94, 0.94, 1.14)
			r_spin = 5.2
		ring.rotation.y = wrapf(ring.rotation.y + dt * r_spin, -PI, PI)
		ring.rotation.x = lerpf(ring.rotation.x, r_rot_x, blend)
		ring.rotation.z = lerpf(ring.rotation.z, r_rot_z, blend)
		ring.position = ring.position.lerp(r_pos, blend)
		ring.scale = ring.scale.lerp(r_scl, blend)

	var boulders: Array = parts.get("boulders", []) as Array
	for bi in boulders.size():
		var b: Node3D = boulders[bi] as Node3D
		if is_instance_valid(b):
			b.rotation.x += dt * (1.8 + float(bi % 3) * 0.5)
			b.rotation.z += dt * (1.4 + float(bi % 2) * 0.6)
			var by: float = float(b.get_meta("base_y"))
			var jit_y: float = sin(t * 34.0 + float(bi) * 2.1) * 0.14 if is_hit else sin(t * 4.5 + float(bi) * 1.1) * 0.045
			b.position.y = by + jit_y
			var b_scl: float = 1.32 if is_active else (0.85 if is_downed else 1.0)
			b.scale = b.scale.lerp(Vector3.ONE * b_scl, blend)

	var pauldrons: Array = parts.get("pauldrons", []) as Array
	for pi in pauldrons.size():
		var p: Node3D = pauldrons[pi] as Node3D
		if is_instance_valid(p):
			var bp: Vector3 = p.get_meta("base_pos") as Vector3
			var side: float = float(p.get_meta("side"))
			var off := Vector3.ZERO
			if is_hit:
				off = Vector3(side * 0.04, sin(t * 36.0 + float(pi)) * 0.04, -0.03)
			elif is_guard:
				off = Vector3(-side * 0.05, -0.02, 0.08)
			elif is_active:
				off = Vector3(side * 0.07, 0.03, 0.05)
			elif is_charge:
				off = Vector3(side * 0.03, 0.02, 0.0)
			p.position = p.position.lerp(bp + off, blend)


static func _animate_ice(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	_attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, state, attack_phase, spd_ratio, on_floor, phase_prog, hit_t, blend, parts, 0.16, 4.2)
	_sync_attached_parts(parts)

	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)

	var crown: Node3D = parts.get("frost_crown", null) as Node3D
	if is_instance_valid(crown):
		crown.rotation.y = wrapf(crown.rotation.y + dt * (3.2 if (is_active or is_dash or is_charge) else 1.2), -PI, PI)
		var cy: float = 0.30 if is_downed else (0.96 if not on_floor else 0.89 + sin(t * 3.8) * 0.032)
		var cz: float = -0.10 if is_dash else -0.05
		var c_rot_x: float = 0.18 if is_dash else (-0.22 if is_hit else 0.0)
		var c_rot_z: float = sin(t * 32.0) * 0.24 if is_hit else 0.0
		crown.position = crown.position.lerp(Vector3(0.0, cy, cz), blend)
		crown.rotation.x = lerpf(crown.rotation.x, c_rot_x, blend)
		crown.rotation.z = lerpf(crown.rotation.z, c_rot_z, blend)

	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	var ring_yaw: float = 0.0
	if is_instance_valid(ring):
		var r_pos := Vector3(0.0, 0.30, 0.0)
		var r_scl := Vector3.ONE
		var r_spin: float = 1.6 + spd_ratio * 1.8
		if is_downed:
			r_pos = Vector3(0.0, -0.35, 0.0)
			r_scl = Vector3.ONE * 0.80
			r_spin = 0.3
		elif is_hit:
			r_scl = Vector3.ONE * 1.24
			r_spin = 0.5
		elif is_guard:
			r_pos = Vector3(0.0, 0.30, 0.22)
			r_scl = Vector3(0.84, 0.90, 0.72)
			r_spin = 1.0
		elif is_attack:
			r_spin = 0.35 # Stabilize ring during lance aim & thrust
		elif not on_floor:
			r_pos = Vector3(0.0, 0.38, 0.0)
			r_scl = Vector3.ONE * 1.10
			r_spin = 2.6
		elif is_dash:
			r_pos = Vector3(0.0, 0.30, -0.12)
			r_spin = 4.8
		ring.rotation.y = wrapf(ring.rotation.y + dt * r_spin, -PI, PI)
		ring_yaw = ring.rotation.y
		ring.position = ring.position.lerp(r_pos, blend)
		ring.scale = ring.scale.lerp(r_scl, blend)

	var lances: Array = parts.get("lances", []) as Array
	var aim_fwd_local := Vector3(-sin(ring_yaw), 0.0, cos(ring_yaw))
	var thrust_curve: float = sin(clampf(phase_prog, 0.05, 0.95) * PI)
	for li in lances.size():
		var lc: Node3D = lances[li] as Node3D
		if is_instance_valid(lc):
			var br: Vector3 = lc.get_meta("base_rot") as Vector3
			var bp: Vector3 = lc.get_meta("base_pos") as Vector3
			var tgt_pos := bp + Vector3(0.0, sin(t * 4.4 + float(li) * 1.05) * 0.04, 0.0)
			var tgt_rot := br + Vector3(sin(t * 4.0 + float(li)) * 0.08, 0.0, 0.0)
			var tgt_scl := Vector3.ONE
			var l_blend: float = blend
			if is_downed:
				tgt_pos = Vector3(bp.x * 0.80, -0.18, bp.z)
				tgt_rot = br + Vector3(0.45, 0.0, 0.0)
				tgt_scl = Vector3.ONE * 0.48
			elif is_hit:
				tgt_pos = bp * 1.18 + Vector3(0.0, sin(t * 32.0 + float(li)) * 0.10, 0.0)
				tgt_rot = br + Vector3(sin(t * 26.0 + float(li)) * 0.35, 0.0, cos(t * 24.0 + float(li)) * 0.25)
			elif is_guard:
				tgt_rot = br + Vector3(-0.38, 0.0, 0.0)
			elif is_charge:
				tgt_pos = bp * 1.10 + Vector3(0.0, sin(t * 16.0 + float(li)) * 0.05, 0.0)
				tgt_rot = br + Vector3(0.18, 0.0, 0.0)
				tgt_scl = Vector3.ONE * 1.14
			elif is_windup:
				tgt_pos = bp - aim_fwd_local * 0.14
				tgt_rot = Vector3(deg_to_rad(72.0), -ring_yaw, 0.0)
				l_blend = clampf(dt * 20.0, 0.0, 1.0)
			elif is_active:
				tgt_pos = bp + aim_fwd_local * (0.48 * thrust_curve)
				tgt_rot = Vector3(deg_to_rad(88.0), -ring_yaw, 0.0)
				tgt_scl = Vector3(1.0, 1.32, 1.0)
				l_blend = clampf(dt * 28.0, 0.0, 1.0)
			elif is_attack:
				tgt_rot = br
			elif is_dash:
				tgt_rot = br + Vector3(0.28, 0.0, 0.0)
			lc.position = lc.position.lerp(tgt_pos, l_blend)
			lc.rotation = Vector3(
				lerpf(lc.rotation.x, tgt_rot.x, l_blend),
				lerp_angle(wrapf(lc.rotation.y, -PI, PI), wrapf(tgt_rot.y, -PI, PI), l_blend),
				lerpf(lc.rotation.z, tgt_rot.z, l_blend)
			)
			lc.scale = lc.scale.lerp(tgt_scl, l_blend)


static func _animate_light(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	_attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, state, attack_phase, spd_ratio, on_floor, phase_prog, hit_t, blend, parts, 0.12, 5.2)
	_sync_attached_parts(parts)

	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)

	var m_root: Node3D = parts.get("mandala_root", null) as Node3D
	if is_instance_valid(m_root):
		var m_pos := Vector3(0.0, 0.34, -0.36)
		var m_rot := Vector3.ZERO
		if is_downed:
			m_pos = Vector3(0.0, -0.32, -0.22)
			m_rot = Vector3(-1.1, 0.0, 0.0)
		elif is_hit:
			m_rot = Vector3(sin(t * 36.0) * 0.24, cos(t * 30.0) * 0.24, 0.0)
		elif is_guard:
			# Yata-no-Kagami mirror shifts in front as radiant barrier!
			m_pos = Vector3(0.0, 0.34, 0.38)
		elif not on_floor:
			m_pos = Vector3(0.0, 0.42, -0.36)
			m_rot = Vector3(-0.14, 0.0, 0.0)
		elif is_dash:
			m_pos = Vector3(0.0, 0.34, -0.44)
			m_rot = Vector3(0.22, 0.0, 0.0)
		m_root.position = m_root.position.lerp(m_pos, blend)
		m_root.rotation = m_root.rotation.lerp(m_rot, blend)

	var m_out: Node3D = parts.get("mandala_outer", null) as Node3D
	if is_instance_valid(m_out):
		var spin_o: float = 11.0 if (is_active or is_dash or is_charge) else (1.5 + spd_ratio * 2.2)
		m_out.rotation.z = wrapf(m_out.rotation.z + dt * spin_o, -PI, PI)
		var ms: float = 1.0 + sin(t * 4.6) * 0.04
		if is_active:
			ms = 1.38 + sin(clampf(phase_prog, 0.0, 1.0) * PI) * 0.16
		elif is_windup or is_charge:
			ms = 0.80
		elif is_guard:
			ms = 0.95
		elif not on_floor or is_dash:
			ms = 1.14
		elif is_downed:
			ms = 0.65
		m_out.scale = m_out.scale.lerp(Vector3.ONE * ms, blend)

	var m_in: Node3D = parts.get("mandala_inner", null) as Node3D
	if is_instance_valid(m_in):
		var spin_i: float = 13.0 if (is_active or is_dash or is_charge) else (2.4 + spd_ratio * 2.6)
		m_in.rotation.z = wrapf(m_in.rotation.z - dt * spin_i, -PI, PI)
		var mis: float = 1.44 if is_active else (0.78 if is_windup else 1.0)
		m_in.scale = m_in.scale.lerp(Vector3.ONE * mis, blend)

	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	if is_instance_valid(ring):
		var r_pos := Vector3(0.0, 0.28, 0.0)
		var r_scl := Vector3.ONE
		var r_spin: float = 2.6 + spd_ratio * 2.4
		if is_downed:
			r_pos = Vector3(0.0, -0.35, 0.0)
			r_scl = Vector3.ONE * 0.72
			r_spin = 0.5
		elif is_hit:
			r_scl = Vector3.ONE * 1.32
			r_spin = 0.8
		elif is_guard:
			r_pos = Vector3(0.0, 0.28, 0.24)
			r_scl = Vector3(0.82, 0.88, 0.65)
			r_spin = 1.8
		elif is_active:
			var surge: float = sin(clampf(phase_prog, 0.05, 0.95) * PI)
			r_pos = Vector3(0.0, 0.28, 0.44 * surge)
			r_scl = Vector3(1.18, 1.14, 1.32)
			r_spin = 7.6
		elif is_windup or is_charge:
			r_scl = Vector3.ONE * 0.78
			r_spin = 6.2
		elif is_dash:
			r_pos = Vector3(0.0, 0.28, -0.14)
			r_scl = Vector3(0.92, 0.92, 1.18)
			r_spin = 8.5
		ring.rotation.y = wrapf(ring.rotation.y + dt * r_spin, -PI, PI)
		ring.position = ring.position.lerp(r_pos, blend)
		ring.scale = ring.scale.lerp(r_scl, blend)

	var photons: Array = parts.get("photons", []) as Array
	for pi in photons.size():
		var ph: Node3D = photons[pi] as Node3D
		if is_instance_valid(ph):
			var by: float = float(ph.get_meta("base_y"))
			var p_jit: float = sin(t * 36.0 + float(pi) * 1.9) * 0.12 if is_hit else sin(t * 7.2 + float(pi) * 0.85) * 0.055
			ph.position.y = by + p_jit
			var ps: float = 1.0 + sin(t * 14.0 + float(pi)) * 0.14
			if is_active:
				ph.scale = Vector3(1.25, 1.25, 2.15)
			else:
				ph.scale = Vector3.ONE * (0.75 if is_downed else ps)


static func _animate_ashura(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_move: bool = (state == 1)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)

	var is_tatsumaki: bool = (attack_id in ASHURA_TATSUMAKI_IDS)
	var is_overhead: bool = (attack_id in ASHURA_OVERHEAD_IDS)
	var p: float = clampf(phase_prog, 0.0, 1.0)

	var demon: Node3D = parts.get("demon_root", null) as Node3D
	if is_instance_valid(demon):
		var d_pos := Vector3(0.0, 0.24 + sin(t * 4.2) * 0.035, -0.32)
		var d_rot := Vector3.ZERO
		var d_scl := Vector3.ONE
		if is_downed:
			d_pos = Vector3(0.0, -0.06, -0.22)
			d_rot = Vector3(-0.42, 0.0, 0.0)
			d_scl = Vector3.ONE * 0.66
		elif is_hit:
			var sh: float = sin(t * 44.0)
			d_pos = Vector3(sh * 0.04, 0.22, -0.36)
			d_rot = Vector3(-0.34, sh * 0.18, cos(t * 36.0) * 0.14)
			d_scl = Vector3.ONE * 0.94
		elif is_guard:
			d_pos = Vector3(0.0, 0.16, -0.22)
			d_scl = Vector3.ONE * 0.96
		elif is_active:
			d_pos = Vector3(0.0, 0.26, -0.18 if is_overhead else -0.24)
			d_scl = Vector3.ONE * 1.14
			if is_overhead:
				d_rot = Vector3(lerpf(-0.20, 0.34, clampf(p * 1.4, 0.0, 1.0)), 0.0, 0.0)
		elif is_windup:
			d_pos = Vector3(0.0, 0.34 if is_overhead else 0.22, -0.36)
			d_rot = Vector3(-0.24 if is_overhead else -0.08, 0.0, 0.0)
			d_scl = Vector3.ONE * 0.96
		elif is_charge:
			d_pos = Vector3(0.0, 0.20, -0.28)
			d_scl = Vector3.ONE * (1.04 + sin(t * 24.0) * 0.05)
		elif not on_floor:
			d_pos = Vector3(0.0, 0.34, -0.30)
			d_rot = Vector3(-0.12, 0.0, 0.0)
			d_scl = Vector3.ONE * 1.08
		elif is_dash:
			d_pos = Vector3(0.0, 0.20, -0.38)
			d_rot = Vector3(0.32, 0.0, 0.0)
			d_scl = Vector3.ONE * 1.06
		elif is_move:
			var bob: float = sin(t * 10.5 * clampf(spd_ratio, 0.5, 1.2)) * 0.04
			d_pos = Vector3(0.0, 0.24 + bob, -0.32 - 0.03 * spd_ratio)
			d_rot = Vector3(0.14 * spd_ratio, 0.0, 0.0)
		demon.position = demon.position.lerp(d_pos, blend)
		demon.scale = demon.scale.lerp(d_scl, blend)
		if is_active and attack_id == "a_b_tatsumaki":
			demon.rotation.x = lerpf(demon.rotation.x, d_rot.x, blend)
			demon.rotation.y = wrapf(demon.rotation.y + dt * 16.0, -PI, PI)
			demon.rotation.z = lerpf(demon.rotation.z, d_rot.z, blend)
		else:
			demon.rotation = Vector3(
				lerpf(demon.rotation.x, d_rot.x, blend),
				lerp_angle(wrapf(demon.rotation.y, -PI, PI), d_rot.y, blend),
				lerpf(demon.rotation.z, d_rot.z, blend)
			)

	var slash_dir: float = -1.0 if (attack_id == "c2" or attack_id.ends_with("2")) else 1.0
	var arms: Array = parts.get("ashura_arms", []) as Array
	for ai in arms.size():
		var arm: Node3D = arms[ai] as Node3D
		if is_instance_valid(arm):
			var br: Vector3 = arm.get_meta("base_rot") as Vector3
			var side: float = float(arm.get_meta("side"))
			var tier: int = int(arm.get_meta("tier"))
			var target_rot: Vector3 = br
			var arm_blend: float = blend
			if is_downed:
				target_rot = br + Vector3(0.55, side * 0.35, -side * 0.25)
			elif is_hit:
				var sh: float = sin(t * 44.0 + float(ai) * 1.3)
				target_rot = br + Vector3(-0.22 + sh * 0.18, side * 0.54, -side * 0.25 + sh * 0.16)
				arm_blend = clampf(dt * 26.0, 0.0, 1.0)
			elif is_guard:
				# 4 spectral katanas form an X-shield wall in front!
				var x_pitch: float = 0.54 if tier == 0 else -0.58
				var x_roll: float = side * (0.42 if tier == 0 else -0.42)
				target_rot = br + Vector3(x_pitch, -side * 1.35, x_roll)
				arm_blend = clampf(dt * 20.0, 0.0, 1.0)
			elif is_active:
				arm_blend = clampf(dt * 30.0, 0.0, 1.0)
				if is_tatsumaki:
					var spin_sw: float = sin(p * PI)
					target_rot = br + Vector3(0.12 if tier == 0 else -0.12, -side * (0.65 + 0.75 * spin_sw), side * 0.35)
				elif is_overhead:
					var cleave: float = lerpf(-1.05, 0.96, clampf(p * 1.35, 0.0, 1.0))
					target_rot = br + Vector3(cleave, -side * 0.42, side * 0.20)
				else:
					var sweep_t: float = clampf(p * 1.35, 0.0, 1.0)
					var tier_pitch: float = 0.58 if tier == 0 else -0.44
					var sweep_yaw: float = -side * lerpf(-0.20, 1.15 + 0.22 * slash_dir, sweep_t)
					target_rot = br + Vector3(tier_pitch, sweep_yaw, side * 0.42 * slash_dir)
			elif is_windup:
				if is_overhead:
					target_rot = br + Vector3(-1.22, -side * 0.24, -side * 0.18)
				else:
					target_rot = br + Vector3(-0.34 if tier == 0 else 0.24, side * 0.58, -side * 0.26)
			elif is_attack:
				target_rot = br + Vector3(0.12, lerpf(-side * 0.55, 0.0, p), 0.0)
			elif is_charge:
				target_rot = br + Vector3(-0.18 if tier == 0 else 0.18, side * 0.45, -side * 0.20) + Vector3.ONE * (sin(t * 28.0 + float(ai)) * 0.04)
			elif not on_floor:
				target_rot = br + Vector3(-0.28 if tier == 0 else 0.18, side * 0.48, -side * 0.32)
			elif is_dash:
				target_rot = br + Vector3(0.18, side * 0.58, -side * 0.18)
			elif is_move:
				var st_sw: float = sin(t * 10.5 * clampf(spd_ratio, 0.5, 1.2) + float(ai) * 1.1)
				target_rot = br + Vector3(st_sw * 0.18 * spd_ratio, st_sw * 0.22 * side * spd_ratio, 0.0)
			else:
				var sway: float = sin(t * 4.6 + float(ai) * 1.25)
				target_rot = br + Vector3(sway * 0.12, sway * 0.16 * side, cos(t * 3.8 + float(ai)) * 0.08)
			arm.rotation = arm.rotation.lerp(target_rot, arm_blend)

	var mist: Node3D = parts.get("mist_vortex", null) as Node3D
	if is_instance_valid(mist):
		var mist_spd: float = 0.35 if is_downed else (1.2 if is_hit else (16.0 if (is_active and is_tatsumaki) else (6.5 if is_active else (4.5 if (is_dash or is_charge) else (2.4 + spd_ratio * 1.8)))))
		mist.rotation.y = wrapf(mist.rotation.y + dt * mist_spd, -PI, PI)
		var m_scl: float = 0.45 if is_downed else (0.72 if is_hit else (1.38 if (is_active and is_tatsumaki) else (0.75 if is_guard else 1.0)))
		mist.scale = mist.scale.lerp(Vector3.ONE * m_scl, blend)


static func _animate_ace(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	_animate_wings_generic(t, state, attack_phase, spd_ratio, on_floor, phase_prog, hit_t, blend, parts, 0.20, 5.8)

	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)
	var is_emperor: bool = (attack_id in ACE_EMPEROR_IDS)
	var p: float = clampf(phase_prog, 0.0, 1.0)

	var sun: Node3D = parts.get("sun_root", null) as Node3D
	if is_instance_valid(sun):
		var s_pos := Vector3(0.0, 0.96 + sin(t * 4.6) * 0.055, -0.34 - 0.04 * spd_ratio)
		var s_scl := Vector3.ONE * (1.0 + 0.05 * spd_ratio + sin(t * 9.5) * 0.05)
		if is_downed:
			s_pos = Vector3(0.0, 0.35, -0.25)
			s_scl = Vector3.ONE * 0.55
		elif is_hit:
			s_pos = Vector3(sin(t * 42.0) * 0.08, 0.92, -0.36)
			s_scl = Vector3.ONE * (0.82 + sin(t * 38.0) * 0.16)
		elif is_guard:
			s_pos = Vector3(0.0, 0.82, -0.26)
			s_scl = Vector3.ONE * 0.84
		elif is_windup:
			# Dai Enkai Sun charges compactly in windup!
			s_pos = Vector3(0.0, 1.06, -0.18)
			s_scl = Vector3.ONE * (0.72 + p * 0.18)
		elif is_active:
			var surge_t: float = clampf(p * 1.4, 0.0, 1.0)
			var arch: float = sin(p * PI)
			s_pos = Vector3(0.0, 0.92 - 0.10 * arch, lerpf(0.42, 0.88 if is_emperor else 0.70, surge_t))
			s_scl = Vector3.ONE * ((1.24 if is_emperor else 1.08) + sin(t * 14.0) * 0.06)
		elif is_charge:
			s_pos = Vector3(0.0, 1.02, -0.24)
			s_scl = Vector3.ONE * (0.84 + sin(t * 28.0) * 0.08)
		elif not on_floor:
			s_pos = Vector3(0.0, 1.10, -0.32)
			s_scl = Vector3.ONE * 1.16
		elif is_dash:
			s_pos = Vector3(0.0, 0.92, -0.44)
			s_scl = Vector3(1.10, 1.06, 1.24)
		sun.position = sun.position.lerp(s_pos, blend)
		sun.scale = sun.scale.lerp(s_scl, blend)

	var flares: Node3D = parts.get("sun_flares", null) as Node3D
	if is_instance_valid(flares):
		var fl_spd: float = 9.5 if (is_windup or is_active or is_charge) else (4.2 if is_dash else 1.9 + spd_ratio * 1.4)
		flares.rotation.z = wrapf(flares.rotation.z + dt * fl_spd, -PI, PI)

	var swirl: Node3D = parts.get("fire_swirl", null) as Node3D
	if is_instance_valid(swirl):
		var sw_spd: float = 7.2 if (is_active or is_dash or is_charge) else (2.6 + spd_ratio * 2.4)
		swirl.rotation.y = wrapf(swirl.rotation.y + dt * sw_spd, -PI, PI)
		var sw_scl: float = 0.78 if is_guard else (1.28 if is_active else (0.70 if is_downed else 1.0))
		swirl.scale = swirl.scale.lerp(Vector3.ONE * sw_scl, blend)


static func _animate_shanks(
	t: float,
	_dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)
	var is_haki_burst: bool = (attack_id in SHANKS_BURST_IDS)
	var p: float = clampf(phase_prog, 0.0, 1.0)

	var step_t: float = floor(t * (22.0 if (is_active or is_charge or is_hit) else 16.0))
	var bolts: Array = parts.get("bolts", []) as Array
	for bi in bolts.size():
		var b: Node3D = bolts[bi] as Node3D
		if is_instance_valid(b):
			var br: Vector3 = b.get_meta("base_rot") as Vector3
			var bp: Vector3 = b.get_meta("base_pos") as Vector3
			var jx: float = sin(step_t * 4.3 + float(bi) * 1.9)
			var jy: float = cos(step_t * 3.1 + float(bi) * 2.7)
			b.rotation = br + Vector3(jx * 0.42, jy * 0.52, (jx - jy) * 0.28)
			var b_pos: Vector3 = bp
			var bs: float = 0.96 + spd_ratio * 0.14
			if is_downed:
				b_pos = bp * 0.72 + Vector3(0.0, -0.35, 0.0)
				bs = 0.55
			elif is_hit:
				b_pos = bp + Vector3(jx * 0.12, jy * 0.12, 0.0)
				bs = 0.75 + absf(jx) * 0.55
			elif is_guard:
				b_pos = bp * 0.72
				bs = 0.78
			elif is_active:
				var burst_mult: float = (1.42 + 0.35 * sin(p * PI)) if is_haki_burst else 1.15
				b_pos = bp * burst_mult + Vector3(0.0, 0.0, 0.28 if attack_id == "z_kamusari" else 0.0)
				bs = (1.82 if is_haki_burst else 1.42) + absf(jx) * 0.30
			elif is_windup:
				b_pos = bp * 0.85
				bs = 1.12 + absf(jx) * 0.25
			elif is_charge:
				bs = 1.35 + absf(jx) * 0.35
			elif not on_floor or is_dash:
				bs = 1.24 + absf(jx) * 0.28
			b.position = b.position.lerp(b_pos, blend)
			b.scale = Vector3.ONE * bs

	var cloak: Node3D = parts.get("cloak_root", null) as Node3D
	if is_instance_valid(cloak):
		var c_rot := Vector3(0.06 + sin(t * 3.8) * 0.07, sin(t * 2.4) * 0.07, 0.0)
		var c_scl := Vector3.ONE
		if is_downed:
			c_rot = Vector3(-0.65, 0.0, 0.0)
			c_scl = Vector3(0.85, 0.75, 0.85)
		elif is_hit:
			c_rot = Vector3(-0.18 + sin(t * 36.0) * 0.18, cos(t * 30.0) * 0.24, sin(t * 32.0) * 0.16)
		elif is_guard:
			c_rot = Vector3(-0.22, 0.0, 0.0)
			c_scl = Vector3(0.84, 0.98, 0.78)
		elif is_active:
			c_rot = Vector3(0.42, 0.32 * sin(p * PI), 0.0)
			c_scl = Vector3(1.26, 1.0, 1.24)
		elif is_windup:
			c_rot = Vector3(0.22, -0.28, 0.0)
			c_scl = Vector3(0.95, 1.0, 0.95)
		elif is_charge:
			c_rot = Vector3(0.34 + sin(t * 24.0) * 0.05, 0.0, 0.0)
			c_scl = Vector3(1.18, 1.0, 1.15)
		elif not on_floor:
			c_rot = Vector3(0.28, sin(t * 4.5) * 0.10, 0.0)
			c_scl = Vector3(1.22, 1.04, 1.18)
		elif is_dash:
			c_rot = Vector3(0.56, sin(t * 9.0) * 0.10, 0.0)
			c_scl = Vector3(1.06, 1.0, 1.32)
		elif spd_ratio > 0.05:
			c_rot = Vector3(0.14 + 0.24 * spd_ratio + sin(t * (7.5 + 4.5 * spd_ratio)) * 0.08, sin(t * 6.5) * 0.10 * spd_ratio, 0.0)
			c_scl = Vector3(1.0 + 0.08 * spd_ratio, 1.0, 1.0 + 0.15 * spd_ratio)
		cloak.rotation = cloak.rotation.lerp(c_rot, blend)
		cloak.scale = cloak.scale.lerp(c_scl, blend)

	var eyes: Array = parts.get("eye_glints", []) as Array
	for ei in eyes.size():
		var gl: Node3D = eyes[ei] as Node3D
		if is_instance_valid(gl):
			var gs: float = 1.0
			if is_downed:
				gs = 0.35
			elif is_hit:
				gs = 0.65 + absf(sin(t * 36.0)) * 0.45
			elif is_guard:
				gs = 0.65
			elif is_active:
				gs = (2.10 if is_haki_burst else 1.75) + sin(t * 20.0 + float(ei)) * 0.18
			elif is_attack or is_dash or is_charge:
				gs = 1.45 + sin(t * 20.0 + float(ei)) * 0.16
			else:
				gs = 1.0 + sin(t * 14.0 + float(ei)) * 0.12
			gl.scale = Vector3(1.0, gs, 1.0)


static func _animate_law(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)
	var is_deep_pierce: bool = (attack_id in LAW_PIERCE_IDS)
	var p: float = clampf(phase_prog, 0.0, 1.0)

	var spd_mult: float = 1.0 + spd_ratio * 1.2
	if is_hit or is_downed:
		spd_mult = 0.4
	elif is_guard:
		spd_mult = 0.7
	elif is_active or is_dash:
		spd_mult = 3.0
	elif is_attack or is_charge or not on_floor:
		spd_mult = 2.1

	var rings: Array = parts.get("gyro_rings", _EMPTY_ARR) as Array
	for ri in rings.size():
		var r_node: Node3D = rings[ri] as Node3D
		if is_instance_valid(r_node):
			var sv: Vector3 = LAW_GYRO_SPINS[ri % LAW_GYRO_SPINS.size()]
			r_node.rotation = Vector3(
				wrapf(r_node.rotation.x + sv.x * dt * spd_mult, -PI, PI),
				wrapf(r_node.rotation.y + sv.y * dt * spd_mult, -PI, PI),
				wrapf(r_node.rotation.z + sv.z * dt * spd_mult, -PI, PI)
			)

	var k_center: Node3D = parts.get("kroom_center", null) as Node3D
	if is_instance_valid(k_center):
		var k_pos := Vector3(0.0, 0.26, 0.0)
		var k_rot := Vector3.ZERO
		var k_scl := Vector3.ONE * (1.0 + 0.04 * spd_ratio + sin(t * 3.6) * 0.03)
		if is_downed:
			k_pos = Vector3(0.0, -0.10, 0.0)
			k_scl = Vector3.ONE * 0.52
		elif is_hit:
			k_rot = Vector3(sin(t * 36.0) * 0.22, cos(t * 30.0) * 0.22, sin(t * 40.0) * 0.18)
			k_scl = Vector3.ONE * (0.88 + sin(t * 44.0) * 0.14)
		elif is_guard:
			k_pos = Vector3(0.0, 0.24, 0.08)
			k_scl = Vector3.ONE * 0.66
		elif is_active:
			k_pos = Vector3(0.0, 0.26, 0.16)
			var base_exp: float = 1.34 if is_deep_pierce else 1.22
			k_scl = Vector3.ONE * (base_exp + sin(p * PI) * 0.12)
		elif is_windup or is_charge:
			k_scl = Vector3.ONE * (0.86 + sin(t * 20.0) * 0.06)
		elif not on_floor:
			k_pos = Vector3(0.0, 0.32, 0.0)
			k_rot = Vector3(-0.18, 0.0, 0.0)
			k_scl = Vector3.ONE * 1.16
		elif is_dash:
			k_rot = Vector3(0.28, 0.0, 0.0)
			k_scl = Vector3(1.12, 1.04, 1.18)
		elif spd_ratio > 0.05:
			k_rot = Vector3(0.10 * spd_ratio, 0.0, 0.0)
		_lerp_xform(k_center, k_pos, k_rot, k_scl, blend)

	var arm_coat: Node3D = parts.get("arm_coat", null) as Node3D
	var blade_p: Node3D = parts.get("blade_pivot", null) as Node3D
	var ac_pos := Vector3(-0.36, 0.16 + sin(t * 5.2) * 0.025, 0.12)
	var ac_rot := Vector3(0.08 * spd_ratio, 0.0, 0.0)
	var bp_rot := Vector3(deg_to_rad(-10.0), deg_to_rad(-8.0), sin(t * 5.0) * 0.08)
	var bp_scl := Vector3.ONE
	var arm_blend: float = blend

	if is_downed:
		ac_pos = Vector3(0.38, -0.30, 0.0)
		ac_rot = Vector3(-1.2, 0.0, 0.35)
		bp_scl = Vector3.ONE * 0.72
	elif is_hit:
		ac_pos = Vector3(0.42, 0.12, -0.08)
		ac_rot = Vector3(-0.22, 0.25, sin(t * 36.0) * 0.22)
		bp_scl = Vector3(0.90, 0.90, 0.85)
		arm_blend = clampf(dt * 24.0, 0.0, 1.0)
	elif is_guard:
		ac_pos = Vector3(0.18, 0.18, 0.26)
		ac_rot = Vector3(0.0, -0.25, 0.0)
		bp_rot = Vector3(-0.35, -1.10, -0.45)
		bp_scl = Vector3(1.0, 1.0, 0.92)
		arm_blend = clampf(dt * 20.0, 0.0, 1.0)
	elif is_windup:
		ac_pos = Vector3(0.42, 0.18, -0.22)
		ac_rot = Vector3(-0.18, 0.36, 0.0)
		bp_rot = Vector3(deg_to_rad(-24.0), deg_to_rad(22.0), 0.0)
		bp_scl = Vector3(1.05, 1.05, 0.92)
		arm_blend = clampf(dt * 22.0, 0.0, 1.0)
	elif is_active:
		var thrust_t: float = clampf(p * 1.45, 0.0, 1.0)
		ac_pos = Vector3(0.30, 0.16, lerpf(0.28, 0.62 if is_deep_pierce else 0.48, thrust_t))
		ac_rot = Vector3(0.08, -0.18, 0.0)
		var b_len: float = (1.68 if is_deep_pierce else 1.46) * (0.85 + 0.25 * sin(p * PI))
		bp_scl = Vector3(1.18, 1.18, b_len)
		bp_rot = Vector3(0.04, -0.28, 0.0)
		arm_blend = clampf(dt * 30.0, 0.0, 1.0)
	elif is_attack:
		ac_pos = Vector3(0.34, 0.16, lerpf(0.32, 0.12, p))
		bp_scl = Vector3.ONE * lerpf(1.22, 1.0, p)
	elif is_charge:
		ac_pos = Vector3(0.38, 0.14, 0.04)
		bp_scl = Vector3(1.12, 1.12, 1.25 + sin(t * 24.0) * 0.06)
	elif not on_floor:
		ac_pos = Vector3(0.38, 0.26, 0.10)
		bp_rot = Vector3(0.24, -0.10, 0.0)
	elif is_dash:
		ac_pos = Vector3(0.38, 0.14, -0.06)
		ac_rot = Vector3(0.18, 0.25, 0.0)
		bp_rot = Vector3(0.08, 0.35, 0.0)
		bp_scl = Vector3(1.0, 1.0, 1.14)

	if is_instance_valid(arm_coat):
		arm_coat.position = arm_coat.position.lerp(ac_pos, arm_blend)
		arm_coat.rotation = arm_coat.rotation.lerp(ac_rot, arm_blend)
	if is_instance_valid(blade_p):
		blade_p.rotation = blade_p.rotation.lerp(bp_rot, arm_blend)
		blade_p.scale = blade_p.scale.lerp(bp_scl, arm_blend)


static func _animate_gravity(
	t: float,
	dt: float,
	state: int,
	attack_phase: String,
	attack_id: String,
	spd_ratio: float,
	on_floor: bool,
	phase_prog: float,
	hit_t: float,
	blend: float,
	parts: Dictionary
) -> void:
	var is_attack: bool = (state == 4)
	var is_active: bool = is_attack and (attack_phase == "active")
	var is_windup: bool = is_attack and (attack_phase == "windup" or attack_phase == "startup")
	var is_dash: bool = (state == 2 or state == 5)
	var is_guard: bool = (state == 8)
	var is_charge: bool = (state == 11)
	var is_downed: bool = (state == 10)
	var is_hit: bool = (state == 9) or (hit_t > 0.001)
	var is_pull: bool = (attack_id in GRAV_PULL_IDS)
	var is_smash: bool = (attack_id in GRAV_SMASH_IDS)
	var p: float = clampf(phase_prog, 0.0, 1.0)

	var ring: Node3D = parts.get("orbit_ring", null) as Node3D
	if is_instance_valid(ring):
		var r_pos := Vector3(0.0, 0.28 + sin(t * 7.0) * 0.03 * spd_ratio, 0.0)
		var r_scl := Vector3.ONE
		var r_rot_z: float = 0.0
		var r_spin: float = 1.6 + spd_ratio * 2.0
		if is_downed:
			r_pos = Vector3(0.0, -0.35, 0.0)
			r_scl = Vector3.ONE * 0.85
			r_spin = 0.3
		elif is_hit:
			r_rot_z = sin(t * 32.0) * 0.24
			r_scl = Vector3.ONE * 1.18
			r_spin = 0.6
		elif is_guard:
			# Stabilize ring yaw to 0 so meteors form front semicircular shield wall
			ring.rotation.y = lerp_angle(wrapf(ring.rotation.y, -PI, PI), 0.0, blend)
			r_pos = Vector3(0.0, 0.28, 0.14)
			r_spin = 0.0
		elif is_windup:
			if is_pull:
				r_scl = Vector3.ONE * 1.28
			elif is_smash:
				r_pos = Vector3(0.0, 0.78, -0.12)
				r_scl = Vector3.ONE * 1.18
			else:
				r_scl = Vector3.ONE * 0.82
			r_spin = 3.2
		elif is_active:
			var t_act: float = clampf(p * 1.45, 0.0, 1.0)
			if is_pull:
				r_scl = Vector3.ONE * lerpf(1.24, 0.62, t_act)
				r_spin = 6.2
			elif is_smash:
				r_pos = Vector3(0.0, lerpf(0.68, -0.32, t_act), lerpf(0.0, 0.52, t_act))
				r_scl = Vector3.ONE * 1.32
				r_spin = 2.4
			else:
				r_pos = Vector3(0.0, 0.28, 0.26)
				r_scl = Vector3.ONE * 1.28
				r_spin = 6.8
		elif is_charge:
			r_scl = Vector3.ONE * 0.78
			r_spin = 4.5
		elif not on_floor:
			r_pos = Vector3(0.0, 0.38, 0.0)
			r_scl = Vector3(1.16, 1.08, 1.16)
			r_spin = 2.8
		elif is_dash:
			r_pos = Vector3(0.0, 0.28, -0.12)
			r_scl = Vector3(0.95, 0.95, 1.18)
			r_spin = 5.6
		if not is_guard:
			ring.rotation.y = wrapf(ring.rotation.y + dt * r_spin, -PI, PI)
		ring.rotation.z = lerpf(ring.rotation.z, r_rot_z, blend)
		ring.position = ring.position.lerp(r_pos, blend)
		ring.scale = ring.scale.lerp(r_scl, blend)

	var meteors: Array = parts.get("meteors", []) as Array
	var m_count: int = maxi(1, meteors.size() - 1)
	for mi in meteors.size():
		var m: Node3D = meteors[mi] as Node3D
		if is_instance_valid(m):
			m.rotation.x += dt * (1.6 + float(mi % 3) * 0.5)
			m.rotation.y += dt * (2.1 + float(mi % 2) * 0.4)
			var bp: Vector3 = m.get_meta("base_pos") as Vector3
			var m_pos := bp + Vector3(0.0, sin(t * 4.2 + float(mi) * 1.15) * 0.055, 0.0)
			if is_hit:
				m_pos = bp * 1.28 + Vector3(sin(t * 40.0 + float(mi)) * 0.12, cos(t * 36.0 + float(mi) * 1.7) * 0.14, sin(t * 32.0 + float(mi) * 2.3) * 0.12)
			elif is_guard:
				var ang_f: float = lerpf(-1.25, 1.25, float(mi) / float(m_count))
				m_pos = Vector3(sin(ang_f) * 0.62, -0.12 + float(mi % 2) * 0.28, cos(ang_f) * 0.58)
			m.position = m.position.lerp(m_pos, blend)

	var bands: Array = parts.get("well_bands", []) as Array
	for bi in bands.size():
		var wb: Node3D = bands[bi] as Node3D
		if is_instance_valid(wb):
			var dir: float = 1.0 if (bi % 2 == 0) else -1.0
			var b_spin: float = 4.8 if (is_active or is_dash or is_charge) else (1.5 + spd_ratio * 1.6)
			wb.rotation.y = wrapf(wb.rotation.y + dt * dir * b_spin, -PI, PI)
			var b_rx: float = 0.65 if is_guard else (0.12 * spd_ratio + sin(t * 2.4 + float(bi)) * 0.28)
			if wb.has_meta("astral_bi"):
				var abi: int = int(wb.get_meta("astral_bi"))
				if abi == 0:
					b_rx = 0.04 * sin(t * 2.0)
				else:
					var tilt_dir: float = 1.0 if abi == 1 else -1.0
					b_rx = tilt_dir * ((0.84 if not is_guard else 1.10) + sin(t * 2.4 + float(bi)) * 0.12)
			var b_scl := Vector3.ONE
			if is_downed:
				b_scl = Vector3.ONE * 0.75
			elif is_guard:
				b_scl = Vector3.ONE * 0.88
			elif is_active and is_pull:
				b_scl = Vector3.ONE * 0.68
			elif is_active and is_smash:
				b_scl = Vector3(1.26, 0.65, 1.26)
			elif not on_floor:
				b_scl = Vector3.ONE * 1.15
			wb.rotation.x = lerpf(wb.rotation.x, b_rx, blend)
			wb.scale = wb.scale.lerp(b_scl, blend)

	var sing: Node3D = parts.get("sing_core", null) as Node3D
	if is_instance_valid(sing):
		var s_scl: float = (1.0 + 0.08 * spd_ratio) + sin(t * 7.0) * 0.08
		if is_downed:
			s_scl = 0.65
		elif is_hit:
			s_scl = 0.75 + sin(t * 42.0) * 0.22
		elif is_guard:
			s_scl = 0.82
		elif is_active:
			s_scl = (1.55 if is_pull else 1.38) + sin(t * 14.0) * 0.10
		elif is_charge:
			s_scl = 1.35 + sin(t * 24.0) * 0.10
		sing.scale = sing.scale.lerp(Vector3.ONE * s_scl, blend)


# =============================================================================
# HELPERS
# =============================================================================
static func _build_zigzag_bolt(
	length: float,
	base_radius: float,
	jagged_amp: float,
	seed_phase: float
) -> ArrayMesh:
	var pts := PackedVector3Array()
	var rads := PackedFloat32Array()
	var segs: int = 7
	for i in segs + 1:
		var u: float = float(i) / float(segs)
		var env: float = sin(u * PI)
		var zig_x: float = (1.0 if (i % 2 == 0) else -1.0) * jagged_amp * env * (0.7 + 0.3 * sin(seed_phase + float(i)))
		var zig_z: float = cos(seed_phase + float(i) * 2.1) * jagged_amp * 0.65 * env
		pts.append(Vector3(zig_x, u * length, zig_z))
		rads.append(maxf(0.004, base_radius * (1.0 - u * 0.72)))
	return MB.build_lofted_tube(pts, rads, 6, true, true)


static func _disable_shadows_recursive(node: Node) -> void:
	if node == null:
		return
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in node.get_children():
		_disable_shadows_recursive(ch)
