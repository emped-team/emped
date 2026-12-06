extends RefCounted

# Sculpted, cel-shaded + ink-outlined 3D Naruto crossover accessories for EMPED:
# 1. LIGHTNING_CLAW  — Sasuke (Chidori / Shimenawa Rope / Kusanagi / Rogue Headband)
# 2. RASENGAN_SCROLL — Naruto (Sage Mode Swirling Rasengan / Mount Myoboku Scroll)
# 3. NARUTO_ITACHI   — Uchiha Itachi (Akatsuki Cloak / Mangekyo Sharingan / Amaterasu Wisps / Crow Feathers)
# 4. NARUTO_PAIN     — Pain Deva Path (Akatsuki Cloak / Rinnegan / Piercings / Chakra Rods / 6-Tomoe Halo)

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")


static func build(acc_id: int, color: Color, sockets: Dictionary) -> bool:
	var head_root: Node3D = sockets.get("head") as Node3D
	var back_root: Node3D = sockets.get("back") as Node3D
	var torso_root: Node3D = sockets.get("torso") as Node3D
	var l_hand: Node3D = sockets.get("left_hand") as Node3D
	var r_hand: Node3D = sockets.get("right_hand") as Node3D

	match acc_id:
		CSD.AccessoryId.LIGHTNING_CLAW:
			_build_sasuke(color, head_root, back_root, torso_root, l_hand, r_hand)
			return true
		CSD.AccessoryId.RASENGAN_SCROLL:
			_build_naruto(color, head_root, back_root, torso_root, l_hand, r_hand)
			return true
		CSD.AccessoryId.NARUTO_ITACHI:
			_build_itachi(color, head_root, back_root, torso_root, l_hand, r_hand)
			return true
		CSD.AccessoryId.NARUTO_PAIN:
			_build_pain(color, head_root, back_root, torso_root, l_hand, r_hand)
			return true
		_:
			return false


# ==============================================================================
# SHARED HELPER: Curved Arc Forehead Plate (CW outward winding, zero BoxMesh)
# ==============================================================================
static func _build_arc_plate(
	radius_x: float,
	radius_z: float,
	arc_half_rad: float,
	height: float,
	thickness: float,
	segs: int = 10
) -> ArrayMesh:
	var ckey := "nar_arc:%.4f:%.4f:%.4f:%.4f:%.4f:%d" % [radius_x, radius_z, arc_half_rad, height, thickness, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hh: float = height * 0.5
	var a_start: float = PI * 0.5 - arc_half_rad
	var a_end: float = PI * 0.5 + arc_half_rad

	for i in segs:
		var t0: float = float(i) / float(segs)
		var t1: float = float(i + 1) / float(segs)
		var a0: float = lerpf(a_start, a_end, t0)
		var a1: float = lerpf(a_start, a_end, t1)
		var c0: float = cos(a0)
		var s0: float = sin(a0)
		var c1: float = cos(a1)
		var s1: float = sin(a1)

		var o_t0 := Vector3(c0 * (radius_x + thickness), hh, s0 * (radius_z + thickness))
		var o_b0 := Vector3(c0 * (radius_x + thickness), -hh, s0 * (radius_z + thickness))
		var o_t1 := Vector3(c1 * (radius_x + thickness), hh, s1 * (radius_z + thickness))
		var o_b1 := Vector3(c1 * (radius_x + thickness), -hh, s1 * (radius_z + thickness))

		var i_t0 := Vector3(c0 * radius_x, hh, s0 * radius_z)
		var i_b0 := Vector3(c0 * radius_x, -hh, s0 * radius_z)
		var i_t1 := Vector3(c1 * radius_x, hh, s1 * radius_z)
		var i_b1 := Vector3(c1 * radius_x, -hh, s1 * radius_z)

		# Outer front face (+Z outward, CW)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(o_t0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(o_b0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(o_b1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(o_t0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(o_b1)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(o_t1)

		# Inner back face (-Z inward, CW)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(i_t1)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(i_b1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(i_b1)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(i_b0)

		# Top cap (+Y outward, CW)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(o_t0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(o_t1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(i_t0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(o_t1)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(i_t1)

		# Bottom cap (-Y outward, CW)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(o_b0)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(i_b0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(i_b1)
		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(o_b0)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(i_b1)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(o_b1)

		# Right side end-cap at i == 0
		if i == 0:
			st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(i_t0)
			st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(i_b0)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(o_b0)
			st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(i_t0)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(o_b0)
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(o_t0)

		# Left side end-cap at i == segs - 1
		if i == segs - 1:
			st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(o_t1)
			st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(o_b1)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(i_b1)
			st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(o_t1)
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(i_b1)
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(i_t1)

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res


# ==============================================================================
# SHARED HELPER 1: Sculpted Shinobi Headband (Band Ring + Curved Plate + Tails)
# ==============================================================================
static func _add_shinobi_headband(
	head_root: Node3D,
	cloth_col: Color,
	is_rogue: bool,
	village_style: String = "konoha"
) -> void:
	if head_root == null:
		return

	var cloth_mat: ShaderMaterial = MB.make_toon_mat(cloth_col, cloth_col.lightened(0.32), 0.34, 0.015)
	var steel_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.76, 0.81, 0.88),
		0.88,
		0.20,
		Color(0.28, 0.36, 0.48),
		0.14,
		0.011
	)
	var rivet_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.88, 0.91, 0.96),
		0.92,
		0.14,
		Color(-1.0, 0.0, 0.0),
		0.0,
		0.005
	)
	var engrave_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.06, 0.07, 0.11),
		Color(0.24, 0.28, 0.36),
		0.18,
		0.0
	)

	var band_y: float = 0.432

	# 1. Snug elliptical headband cloth ring wrapping the anime skull cleanly (no floating side gaps!)
	var band_mesh: ArrayMesh = MB.build_band_ring(0.208, 0.202, 0.082, 0.018, 24)
	MB.add_mesh(head_root, band_mesh, cloth_mat, Vector3(0.0, band_y, -0.008), Vector3.ZERO, Vector3(0.92, 1.0, 1.14))

	# 2. Curved metallic forehead protector plate conforming to the front +Z arc
	var plate_rx: float = 0.204
	var plate_rz: float = 0.236
	var plate_thick: float = 0.015
	var plate_mesh: ArrayMesh = _build_arc_plate(plate_rx, plate_rz, 0.45, 0.070, plate_thick, 10)
	MB.add_mesh(head_root, plate_mesh, steel_mat, Vector3(0.0, band_y, 0.0))

	var surf_rx: float = plate_rx + plate_thick + 0.0025
	var surf_rz: float = plate_rz + plate_thick + 0.0025

	# 3. 6 tiny corner rivets (3 left, 3 right) flush on the curved forehead plate
	var rivet_angles: Array[float] = [PI * 0.5 - 0.38, PI * 0.5 + 0.38]
	var rivet_y_offs: Array[float] = [-0.022, 0.0, 0.022]
	for ang_idx in rivet_angles.size():
		var ang: float = rivet_angles[ang_idx]
		var rx: float = cos(ang) * surf_rx
		var rz: float = sin(ang) * surf_rz
		for y_idx in rivet_y_offs.size():
			var r_mi: MeshInstance3D = MB.add_sphere(
				head_root,
				0.0062,
				Vector3(rx, band_y + rivet_y_offs[y_idx], rz),
				rivet_mat,
				Vector3(1.0, 1.0, 0.7)
			)
			r_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4. Village emblem engraving on the curved plate center
	if village_style == "ame":
		# Hidden Rain: 4 crisp vertical engraved rain bars
		var rain_offsets: Array[float] = [-0.15, -0.05, 0.05, 0.15]
		for r_idx in rain_offsets.size():
			var a: float = PI * 0.5 + rain_offsets[r_idx]
			var px: float = cos(a) * (surf_rx + 0.001)
			var pz: float = sin(a) * (surf_rz + 0.001)
			var pts := PackedVector3Array([
				Vector3(px, band_y - 0.022, pz),
				Vector3(px, band_y, pz),
				Vector3(px, band_y + 0.022, pz),
			])
			var rads := PackedFloat32Array([0.0032, 0.0036, 0.0032])
			var bar_mi: MeshInstance3D = MB.add_mesh(head_root, MB.build_lofted_tube(pts, rads, 6, true, true), engrave_mat)
			bar_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		# Hidden Leaf: stylized curved Konoha spiral-leaf motif
		var leaf_pts := PackedVector3Array()
		var leaf_rads := PackedFloat32Array()
		var leaf_steps: int = 10
		for k in leaf_steps + 1:
			var t: float = float(k) / float(leaf_steps)
			var theta: float = t * TAU * 0.92
			var spiral_r: float = lerpf(0.004, 0.020, t)
			var local_ang: float = PI * 0.5 + cos(theta) * (spiral_r / surf_rx) * 1.4
			var ly: float = band_y + sin(theta) * spiral_r * 0.85
			leaf_pts.append(Vector3(cos(local_ang) * (surf_rx + 0.001), ly, sin(local_ang) * (surf_rz + 0.001)))
			leaf_rads.append(lerpf(0.0026, 0.0036, t))
		var leaf_mi: MeshInstance3D = MB.add_mesh(head_root, MB.build_lofted_tube(leaf_pts, leaf_rads, 6, true, true), engrave_mat)
		leaf_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 5. Rogue shinobi horizontal slash groove across the plate
	if is_rogue:
		var slash_pts := PackedVector3Array()
		var slash_rads := PackedFloat32Array()
		var slash_segs: int = 8
		for s in slash_segs + 1:
			var st_t: float = float(s) / float(slash_segs)
			var sa: float = lerpf(PI * 0.5 - 0.34, PI * 0.5 + 0.34, st_t)
			var sy: float = band_y + lerpf(0.004, -0.005, st_t)
			slash_pts.append(Vector3(cos(sa) * (surf_rx + 0.003), sy, sin(sa) * (surf_rz + 0.003)))
			var taper: float = sin(st_t * PI)
			slash_rads.append(maxf(0.0020, 0.0068 * taper))
		var slash_mesh: ArrayMesh = MB.build_lofted_tube(slash_pts, slash_rads, 7, true, true, Vector2(0.85, 1.15))
		var slash_mi: MeshInstance3D = MB.add_mesh(head_root, slash_mesh, engrave_mat)
		slash_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 6. Back knot + two flowing cloth ribbon tails trailing from the back of the headband
	MB.add_sphere(head_root, 0.036, Vector3(0.0, band_y - 0.006, -0.242), cloth_mat, Vector3(1.25, 0.92, 0.85))

	var tail_left_pts := PackedVector3Array([
		Vector3(-0.020, band_y - 0.010, -0.244),
		Vector3(-0.070, band_y - 0.055, -0.312),
		Vector3(-0.125, band_y - 0.145, -0.398),
		Vector3(-0.160, band_y - 0.255, -0.465),
		Vector3(-0.205, band_y - 0.350, -0.530),
	])
	var tail_left_rads := PackedFloat32Array([0.020, 0.023, 0.026, 0.022, 0.007])
	var tail_left_mesh: ArrayMesh = MB.build_lofted_tube(tail_left_pts, tail_left_rads, 8, true, true, Vector2(1.85, 0.38))
	MB.add_mesh(head_root, tail_left_mesh, cloth_mat)

	var tail_right_pts := PackedVector3Array([
		Vector3(0.020, band_y - 0.010, -0.244),
		Vector3(0.075, band_y - 0.045, -0.325),
		Vector3(0.135, band_y - 0.120, -0.435),
		Vector3(0.185, band_y - 0.220, -0.525),
		Vector3(0.235, band_y - 0.315, -0.610),
	])
	var tail_right_rads := PackedFloat32Array([0.020, 0.024, 0.028, 0.024, 0.008])
	var tail_right_mesh: ArrayMesh = MB.build_lofted_tube(tail_right_pts, tail_right_rads, 8, true, true, Vector2(1.85, 0.38))
	MB.add_mesh(head_root, tail_right_mesh, cloth_mat)


# ==============================================================================
# SHARED HELPER 2: Sculpted High-Collared Akatsuki Cloak + Organic Red Clouds
# ==============================================================================
static func _eval_cloak_outer_pos(sx: float, ty: float, width_top: float, width_bot: float, length: float, arch_depth: float, billow_z: float, thickness: float) -> Vector3:
	var w: float = lerpf(width_top, width_bot, pow(ty, 0.85))
	var x: float = sx * w * 0.5
	var y: float = 0.28 - ty * length
	var z_sweep: float = billow_z * pow(ty, 1.25) - sin(ty * PI) * 0.06
	var wrap: float = (sx * sx) * arch_depth * (1.0 - ty * 0.35)
	var pleat: float = sin(sx * PI * 3.0) * 0.035 * ty
	var z: float = z_sweep + wrap + pleat - thickness * 0.5
	return Vector3(x, y, z)


static func _add_akatsuki_cloud_emblem(
	parent: Node3D,
	pos: Vector3,
	rot_deg: Vector3,
	scl: float,
	red_mat: Material,
	white_mat: Material,
	seed_val: float
) -> void:
	var cloud_root := Node3D.new()
	cloud_root.position = pos
	cloud_root.rotation_degrees = rot_deg
	cloud_root.scale = Vector3.ONE * scl
	parent.add_child(cloud_root)

	# White thin outline rim puff layer sitting flush behind the crimson cloud (cloak outer faces -Z)
	var white_puff: Node3D = MB.build_cloud_puff(cloud_root, white_mat, Vector3(0.0, 0.0, 0.004), 0.082, 5, seed_val)
	white_puff.scale = Vector3(1.28, 0.92, 0.22)

	# Crimson inner multi-lobe organic Akatsuki cloud
	var red_puff: Node3D = MB.build_cloud_puff(cloud_root, red_mat, Vector3(0.0, 0.0, -0.005), 0.072, 5, seed_val)
	red_puff.scale = Vector3(1.24, 0.88, 0.24)

	# Signature Akatsuki curved C-swirl cloud tail curling under the right lobe
	var swirl_pts := PackedVector3Array([
		Vector3(0.068, -0.015, -0.006),
		Vector3(0.118, -0.030, -0.007),
		Vector3(0.132, -0.066, -0.007),
		Vector3(0.095, -0.088, -0.006),
		Vector3(0.056, -0.070, -0.006),
	])
	var swirl_white_rads := PackedFloat32Array([0.024, 0.022, 0.019, 0.016, 0.011])
	var swirl_red_rads := PackedFloat32Array([0.018, 0.016, 0.013, 0.011, 0.007])
	var sw_w_mesh: ArrayMesh = MB.build_lofted_tube(swirl_pts, swirl_white_rads, 7, true, true, Vector2(1.0, 0.36))
	var sw_r_mesh: ArrayMesh = MB.build_lofted_tube(swirl_pts, swirl_red_rads, 7, true, true, Vector2(1.0, 0.36))
	MB.add_mesh(cloud_root, sw_w_mesh, white_mat, Vector3(0.0, 0.0, 0.005))
	MB.add_mesh(cloud_root, sw_r_mesh, red_mat, Vector3(0.0, 0.0, -0.003))


static func _add_akatsuki_cloak(back_root: Node3D, torso_root: Node3D) -> void:
	var cloak_black_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.055, 0.058, 0.078),
		Color(0.32, 0.10, 0.14),
		0.36,
		0.018,
		Color(0.01, 0.01, 0.02, 1.0)
	)
	var crimson_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.78, 0.08, 0.11),
		Color(1.0, 0.38, 0.36),
		0.40,
		0.008,
		Color(0.12, 0.02, 0.03, 1.0)
	)
	var cloud_white_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.95, 0.96, 0.99),
		Color(1.0, 0.96, 0.96),
		0.25,
		0.006,
		Color(0.06, 0.04, 0.06, 1.0)
	)

	# 1. Sculpted billowing black Akatsuki Long Cloak on back_root
	if back_root != null:
		var cloak_root := Node3D.new()
		cloak_root.position = Vector3(0.0, -0.10, -0.025)
		back_root.add_child(cloak_root)

		var w_top: float = 0.60
		var w_bot: float = 1.18
		var c_len: float = 1.18
		var arch_d: float = 0.24
		var billow_z: float = -0.26
		var thick: float = 0.028

		var cape_mesh: ArrayMesh = MB.build_curved_cape(w_top, w_bot, c_len, arch_d, billow_z, 10, 8, thick)
		MB.add_mesh(cloak_root, cape_mesh, cloak_black_mat)

		# Subtle crimson inner hem trim piping tracing the pleated lower border
		var hem_pts := PackedVector3Array()
		var hem_rads := PackedFloat32Array()
		var hem_segs: int = 10
		for ix in hem_segs + 1:
			var sx: float = (float(ix) / float(hem_segs) - 0.5) * 2.0
			var hp: Vector3 = _eval_cloak_outer_pos(sx, 1.0, w_top, w_bot, c_len, arch_d, billow_z, thick)
			hem_pts.append(Vector3(hp.x, hp.y + 0.008, hp.z + thick * 0.55))
			hem_rads.append(0.012)
		MB.add_mesh(cloak_root, MB.build_lofted_tube(hem_pts, hem_rads, 7, true, true), crimson_mat)

		# 4 Sculpted Crimson Akatsuki Cloud Emblems flush on the curved cloak back
		var cloud_specs: Array = [
			{"sx": -0.34, "ty": 0.24, "scl": 0.92, "roll": 12.0, "seed": 0.4},
			{"sx": 0.36, "ty": 0.48, "scl": 1.02, "roll": -14.0, "seed": 1.9},
			{"sx": -0.38, "ty": 0.76, "scl": 1.08, "roll": 8.0, "seed": 3.3},
			{"sx": 0.22, "ty": 0.84, "scl": 0.88, "roll": -8.0, "seed": 4.7},
		]
		for c_idx in cloud_specs.size():
			var spec: Dictionary = cloud_specs[c_idx]
			var sx: float = float(spec["sx"])
			var ty: float = float(spec["ty"])
			var c_scl: float = float(spec["scl"])
			var c_roll: float = float(spec["roll"])
			var c_seed: float = float(spec["seed"])

			var p_center: Vector3 = _eval_cloak_outer_pos(sx, ty, w_top, w_bot, c_len, arch_d, billow_z, thick)
			var p_right: Vector3 = _eval_cloak_outer_pos(clampf(sx + 0.06, -1.0, 1.0), ty, w_top, w_bot, c_len, arch_d, billow_z, thick)
			var p_down: Vector3 = _eval_cloak_outer_pos(sx, clampf(ty + 0.05, 0.0, 1.0), w_top, w_bot, c_len, arch_d, billow_z, thick)

			var dx_vec: Vector3 = p_right - p_center
			var dy_vec: Vector3 = p_down - p_center
			var yaw_deg: float = rad_to_deg(atan2(-dx_vec.z, maxf(0.001, dx_vec.x)))
			var pitch_deg: float = rad_to_deg(atan2(dy_vec.z, maxf(0.001, -dy_vec.y)))

			_add_akatsuki_cloud_emblem(
				cloak_root,
				p_center + Vector3(0.0, 0.0, -0.008),
				Vector3(pitch_deg, yaw_deg, c_roll),
				c_scl,
				crimson_mat,
				cloud_white_mat,
				c_seed
			)

	# 2. Iconic Tall Open-Front Wrap-Around Akatsuki Collar + Front Coat Trim on torso_root
	# Open 95-deg V-front keeps chin, lower jaw, and face_itachi/face_pain cleanly framed!
	if torso_root != null:
		var outer_collar: ArrayMesh = MB.build_curved_plate(0.192, 0.200, 265.0, 0.165, 0.024, 14, 3, 0.024)
		MB.add_mesh(torso_root, outer_collar, cloak_black_mat, Vector3(0.0, 0.465, -0.015), Vector3(0.0, 180.0, 0.0))

		var inner_collar: ArrayMesh = MB.build_curved_plate(0.184, 0.192, 258.0, 0.158, 0.010, 14, 3, 0.022)
		MB.add_mesh(torso_root, inner_collar, crimson_mat, Vector3(0.0, 0.468, -0.012), Vector3(0.0, 180.0, 0.0))

		# 2 Iconic Front-Coat Crimson Akatsuki Red Clouds (sitting flush on front coat, clearly visible from quarter-view!)
		_add_akatsuki_cloud_emblem(
			torso_root,
			Vector3(0.115, 0.345, 0.215),
			Vector3(-6.0, -162.0, -10.0),
			0.92,
			crimson_mat,
			cloud_white_mat,
			1.2
		)
		_add_akatsuki_cloud_emblem(
			torso_root,
			Vector3(-0.118, 0.045, 0.222),
			Vector3(4.0, 162.0, 10.0),
			0.94,
			crimson_mat,
			cloud_white_mat,
			2.7
		)

		# Front coat center zipper seam + twin black shoulder drape lapels hugging torso cleanly
		var seam_pts := PackedVector3Array([
			Vector3(0.0, 0.38, 0.148),
			Vector3(0.0, 0.22, 0.156),
			Vector3(0.0, 0.04, 0.144),
		])
		var seam_rads := PackedFloat32Array([0.008, 0.009, 0.008])
		MB.add_mesh(torso_root, MB.build_lofted_tube(seam_pts, seam_rads, 6, true, true), crimson_mat)

		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var lapel_pts := PackedVector3Array([
				Vector3(s_f * 0.096, 0.44, 0.122),
				Vector3(s_f * 0.132, 0.34, 0.132),
				Vector3(s_f * 0.122, 0.17, 0.132),
				Vector3(s_f * 0.104, 0.03, 0.128),
			])
			var lapel_rads := PackedFloat32Array([0.018, 0.020, 0.019, 0.016])
			var lapel_mesh: ArrayMesh = MB.build_lofted_tube(lapel_pts, lapel_rads, 8, true, true, Vector2(1.40, 0.45))
			MB.add_mesh(torso_root, lapel_mesh, cloak_black_mat)


# ==============================================================================
# 1. SASUKE — CSD.AccessoryId.LIGHTNING_CLAW (Chidori / Shimenawa / Kusanagi)
# ==============================================================================
static func _build_sasuke(
	_color: Color,
	head_root: Node3D,
	_back_root: Node3D,
	torso_root: Node3D,
	l_hand: Node3D,
	r_hand: Node3D
) -> void:
	# --- HEAD: Full Midnight-Navy Uchiha Hair (ZERO Bald Back!) + Rogue Konoha Headband ---
	if head_root != null:
		var hair_root := Node3D.new()
		hair_root.name = "SasukeUchihaHair"
		head_root.add_child(hair_root)

		_add_shinobi_headband(head_root, Color(0.08, 0.11, 0.25), true, "konoha")

		var hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.065, 0.082, 0.155),
			Color(0.28, 0.40, 0.68),
			0.36,
			0.015
		)
		# Full skull, occipital & nape coverage so ZERO bald skin ever appears from behind or side!
		MB.add_sphere(hair_root, 0.194, Vector3(0.0, 0.405, -0.022), hair_mat, Vector3(1.04, 0.90, 1.15))
		MB.add_sphere(hair_root, 0.184, Vector3(0.0, 0.305, -0.095), hair_mat, Vector3(1.02, 1.02, 1.00))
		MB.add_sphere(hair_root, 0.146, Vector3(0.0, 0.215, -0.118), hair_mat, Vector3(0.96, 0.85, 0.88))

		# Forehead bangs peeking over/beside headband + 7 iconic swept-back Uchiha ducktail spikes
		var ducktail_specs: Array = [
			{"pos": Vector3(0.0, 0.492, -0.125), "rot": Vector3(-56.0, 0.0, 0.0), "len": 0.34, "r": 0.058, "cx": 0.0, "cz": -0.09},
			{"pos": Vector3(-0.082, 0.472, -0.125), "rot": Vector3(-52.0, -18.0, 24.0), "len": 0.31, "r": 0.052, "cx": -0.06, "cz": -0.08},
			{"pos": Vector3(0.082, 0.472, -0.125), "rot": Vector3(-52.0, 18.0, -24.0), "len": 0.31, "r": 0.052, "cx": 0.06, "cz": -0.08},
			{"pos": Vector3(-0.140, 0.415, -0.135), "rot": Vector3(-66.0, -28.0, 36.0), "len": 0.27, "r": 0.046, "cx": -0.05, "cz": -0.07},
			{"pos": Vector3(0.140, 0.415, -0.135), "rot": Vector3(-66.0, 28.0, -36.0), "len": 0.27, "r": 0.046, "cx": 0.05, "cz": -0.07},
			{"pos": Vector3(-0.070, 0.320, -0.180), "rot": Vector3(-114.0, -14.0, 14.0), "len": 0.22, "r": 0.042, "cx": -0.02, "cz": -0.05},
			{"pos": Vector3(0.070, 0.320, -0.180), "rot": Vector3(-114.0, 14.0, -14.0), "len": 0.22, "r": 0.042, "cx": 0.02, "cz": -0.05},
			{"pos": Vector3(0.0, 0.300, -0.192), "rot": Vector3(-122.0, 0.0, 0.0), "len": 0.24, "r": 0.046, "cx": 0.0, "cz": -0.06},
			{"pos": Vector3(-0.052, 0.460, 0.140), "rot": Vector3(92.0, -12.0, 16.0), "len": 0.13, "r": 0.032, "cx": -0.015, "cz": 0.012},
			{"pos": Vector3(0.052, 0.460, 0.140), "rot": Vector3(92.0, 12.0, -16.0), "len": 0.13, "r": 0.032, "cx": 0.015, "cz": 0.012},
		]
		for d_idx in ducktail_specs.size():
			var ds: Dictionary = ducktail_specs[d_idx]
			var h_mesh: ArrayMesh = MB.build_curved_horn(
				float(ds["len"]),
				float(ds["r"]),
				0.007,
				float(ds["cx"]),
				float(ds["cz"]),
				7,
				9
			)
			MB.add_mesh(hair_root, h_mesh, hair_mat, ds["pos"] as Vector3, ds["rot"] as Vector3)

		# Iconic long Sasuke cheek-framing locks framing jawline cleanly clear of Sharingan/Rinnegan
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var bang_mesh: ArrayMesh = MB.build_curved_horn(0.22, 0.032, 0.005, -s_f * 0.018, 0.015, 7, 8)
			MB.add_mesh(
				hair_root,
				bang_mesh,
				hair_mat,
				Vector3(s_f * 0.158, 0.382, 0.102),
				Vector3(162.0, 0.0, s_f * 12.0),
				Vector3(1.25, 1.0, 0.55)
			)

	# --- HANDS: Right-hand GLB Kusanagi + Left-hand Compact Crackling Chidori ---
	var chidori_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.84, 0.96, 1.0), 2.5, 0.92)
	var chidori_shell_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.20, 0.72, 0.96),
		Color(0.82, 0.96, 1.0),
		0.52,
		1.85,
		3.6,
		6.8
	)
	var chidori_arc_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.32, 0.84, 1.0),
		Color(0.95, 0.99, 1.0),
		0.84,
		2.35,
		5.2,
		8.5
	)
	var wrist_tape_mat: ShaderMaterial = MB.make_toon_mat(Color(0.11, 0.14, 0.24), Color(0.32, 0.48, 0.78), 0.32, 0.012)

	if l_hand != null:
		MB.add_mesh(l_hand, MB.build_band_ring(0.048, 0.048, 0.092, 0.010, 14), wrist_tape_mat, Vector3(0.0, -0.095, -0.018))
		MB.add_sphere(l_hand, 0.042, Vector3(0.0, 0.012, 0.055), chidori_core_mat)
		MB.add_sphere(l_hand, 0.072, Vector3(0.0, 0.012, 0.058), chidori_shell_mat)

		var arc_sets: Array = [
			PackedVector3Array([
				Vector3(0.0, 0.02, 0.04),
				Vector3(-0.032, 0.07, 0.12),
				Vector3(0.024, 0.03, 0.21),
				Vector3(-0.020, 0.06, 0.30),
				Vector3(0.0, 0.02, 0.36),
			]),
			PackedVector3Array([
				Vector3(-0.04, 0.01, 0.04),
				Vector3(-0.09, 0.03, 0.13),
				Vector3(-0.05, -0.03, 0.22),
				Vector3(-0.09, 0.01, 0.29),
				Vector3(-0.04, -0.02, 0.34),
			]),
			PackedVector3Array([
				Vector3(0.04, -0.01, 0.04),
				Vector3(0.08, -0.05, 0.13),
				Vector3(0.04, 0.01, 0.22),
				Vector3(0.07, -0.05, 0.29),
				Vector3(0.03, -0.03, 0.34),
			]),
			PackedVector3Array([
				Vector3(-0.06, 0.04, -0.01),
				Vector3(-0.01, 0.08, 0.05),
				Vector3(0.06, 0.06, 0.08),
				Vector3(0.08, -0.02, 0.02),
				Vector3(0.03, -0.07, -0.02),
			]),
		]
		var arc_rads := PackedFloat32Array([0.008, 0.009, 0.007, 0.006, 0.0025])
		for a_idx in arc_sets.size():
			var pts: PackedVector3Array = arc_sets[a_idx] as PackedVector3Array
			MB.add_mesh(l_hand, MB.build_lofted_tube(pts, arc_rads, 6, true, true), chidori_arc_mat)

	if r_hand != null:
		MB.add_mesh(r_hand, MB.build_band_ring(0.048, 0.048, 0.092, 0.010, 14), wrist_tape_mat, Vector3(0.0, -0.095, -0.018))
		var blade_root := Node3D.new()
		blade_root.name = "LightningBlade"
		blade_root.rotation_degrees = Vector3(0.0, -8.0, 0.0)
		r_hand.add_child(blade_root)
		var steel_m: StandardMaterial3D = MB.make_metal_mat(Color(0.88, 0.93, 0.99), 0.92, 0.14, Color(0.40, 0.80, 1.0), 0.25, 0.011)
		MB.add_cyl(blade_root, 0.020, 0.019, 0.30, Vector3(0.0, 0.0, -0.09), wrist_tape_mat, Vector3(90.0, 0.0, 0.0), 10)
		MB.add_mesh(blade_root, MB.build_blade_mesh(1.18, 0.058, 0.018, 0.0, 10, true), steel_m, Vector3(0.0, 0.0, 0.06))
		var blade_arc_pts := PackedVector3Array()
		var blade_arc_rads := PackedFloat32Array()
		for k in 11:
			var u: float = float(k) / 10.0
			var ang: float = u * TAU * 1.8
			var rad: float = lerpf(0.036, 0.012, u)
			blade_arc_pts.append(Vector3(cos(ang) * rad, sin(ang) * rad, 0.12 + u * 0.96))
			blade_arc_rads.append(maxf(0.0025, 0.006 * sin(u * PI)))
		MB.add_mesh(r_hand, MB.build_lofted_tube(blade_arc_pts, blade_arc_rads, 5, true, true), chidori_arc_mat, Vector3.ZERO, Vector3(0.0, -8.0, 0.0))

	# --- TORSO: Shippuden High Kimono Collar + Indigo Waist Apron (Tare) + Snug Shimenawa + Scabbard ---
	if torso_root != null:
		var kimono_white_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.88, 0.90, 0.95), Color(0.98, 0.99, 1.0), 0.30, 0.014
		)
		var waist_indigo_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.11, 0.15, 0.30), Color(0.28, 0.38, 0.64), 0.32, 0.014
		)
		var rope_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.38, 0.22, 0.58),
			Color(0.66, 0.50, 0.84),
			0.36,
			0.015
		)
		var rope_dark_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.26, 0.14, 0.44),
			Color(0.54, 0.38, 0.74),
			0.34,
			0.014
		)

		# Shippuden Open-V High Kimono Collar framing Sasuke's neck + Proud V-neck Lapels + Chest Opening
		# High crisp white Uchiha kimono standing collar (covering neck base cleanly so zero purple collar peeks!)
		MB.add_mesh(torso_root, MB.build_curved_plate(0.110, 0.112, 235.0, 0.112, 0.018, 16, 3, 0.012), kimono_white_mat, Vector3(0.0, 0.464, -0.006), Vector3(0.0, 180.0, 0.0))
		MB.add_mesh(torso_root, MB.build_curved_plate(0.136, 0.140, 215.0, 0.088, 0.014, 14, 2, 0.010), kimono_white_mat, Vector3(0.0, 0.455, -0.010), Vector3(0.0, 180.0, 0.0))
		var skin_v_mat: ShaderMaterial = MB.make_toon_mat(Color(0.95, 0.79, 0.69), Color(1.0, 0.88, 0.79), 0.10, 0.0)
		var chest_v := PackedVector3Array([
			Vector3(0.0, 0.486, 0.096),
			Vector3(0.0, 0.432, 0.138),
			Vector3(0.0, 0.340, 0.162),
			Vector3(0.0, 0.228, 0.168),
		])
		MB.add_mesh(torso_root, MB.build_lofted_tube(chest_v, PackedFloat32Array([0.052, 0.044, 0.026, 0.008]), 6, true, true, Vector2(1.35, 0.32)), skin_v_mat)
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var lapel := PackedVector3Array([
				Vector3(s_f * 0.098, 0.482, 0.088),
				Vector3(s_f * 0.082, 0.415, 0.136),
				Vector3(s_f * 0.056, 0.330, 0.160),
				Vector3(0.0, 0.224, 0.172),
			])
			MB.add_mesh(torso_root, MB.build_lofted_tube(lapel, PackedFloat32Array([0.019, 0.020, 0.019, 0.014]), 7, true, true, Vector2(1.50, 0.42)), kimono_white_mat)

		# Iconic Shippuden Navy-Indigo Waist Cloth Apron (Tare) tucked under Shimenawa rope!
		MB.add_mesh(torso_root, MB.build_curved_plate(0.154, 0.128, 330.0, 0.31, 0.014, 18, 4, 0.044), waist_indigo_mat, Vector3(0.0, -0.145, 0.0), Vector3(0.0, 180.0, 0.0))

		# Snug intertwined helical Shimenawa waist rope fitted tightly to waist (rx=0.158, rz=0.132)
		var waist_segs: int = 24
		for strand in 2:
			var strand_pts := PackedVector3Array()
			var strand_rads := PackedFloat32Array()
			var phase: float = float(strand) * PI
			for i in waist_segs + 1:
				var t: float = float(i) / float(waist_segs)
				var ang: float = t * TAU
				var twist: float = sin(t * TAU * 6.0 + phase)
				var twist_y: float = cos(t * TAU * 6.0 + phase)
				var rx: float = 0.158 + twist * 0.010
				var rz: float = 0.132 + twist * 0.009
				strand_pts.append(Vector3(cos(ang) * rx, 0.024 + twist_y * 0.011, sin(ang) * rz))
				strand_rads.append(0.028)
			var mat_use: ShaderMaterial = rope_mat if strand == 0 else rope_dark_mat
			MB.add_mesh(torso_root, MB.build_lofted_tube(strand_pts, strand_rads, 9, false, false), mat_use)

		# Flush braided Shimenawa bow knot hugging lower back (z = -0.156, zero protruding gap!)
		MB.add_sphere(torso_root, 0.046, Vector3(0.0, 0.024, -0.152), rope_mat, Vector3(1.12, 0.92, 0.88))
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var loop_pts := PackedVector3Array([
				Vector3(s_f * 0.014, 0.032, -0.154),
				Vector3(s_f * 0.078, 0.075, -0.172),
				Vector3(s_f * 0.118, 0.032, -0.178),
				Vector3(s_f * 0.088, -0.028, -0.172),
				Vector3(s_f * 0.018, 0.004, -0.154),
			])
			var loop_rads := PackedFloat32Array([0.025, 0.029, 0.030, 0.027, 0.024])
			MB.add_mesh(torso_root, MB.build_lofted_tube(loop_pts, loop_rads, 8, true, true), rope_mat)

			var hang_pts := PackedVector3Array([
				Vector3(s_f * 0.024, 0.004, -0.156),
				Vector3(s_f * 0.054, -0.095, -0.174),
				Vector3(s_f * 0.072, -0.205, -0.184),
				Vector3(s_f * 0.082, -0.295, -0.188),
			])
			var hang_rads := PackedFloat32Array([0.026, 0.028, 0.024, 0.012])
			MB.add_mesh(torso_root, MB.build_lofted_tube(hang_pts, hang_rads, 8, true, true), rope_dark_mat)

		# Empty black Kusanagi scabbard resting neatly above Shimenawa bow (no overlap!)
		var scabbard_root := Node3D.new()
		scabbard_root.position = Vector3(0.02, 0.084, -0.184)
		scabbard_root.rotation_degrees = Vector3(0.0, 0.0, 8.0)
		torso_root.add_child(scabbard_root)

		var saya_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.075, 0.082, 0.115),
			Color(0.34, 0.42, 0.60),
			0.40,
			0.014
		)
		var trim_metal: StandardMaterial3D = MB.make_metal_mat(Color(0.76, 0.80, 0.88), 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.008)
		var uchiha_red: ShaderMaterial = MB.make_toon_mat(Color(0.78, 0.10, 0.12), Color(0.95, 0.38, 0.38), 0.34, 0.005)
		var uchiha_white: ShaderMaterial = MB.make_toon_mat(Color(0.93, 0.94, 0.97), Color.WHITE, 0.25, 0.005)

		var saya_pts := PackedVector3Array([
			Vector3(-0.54, 0.0, 0.0),
			Vector3(-0.18, 0.0, 0.0),
			Vector3(0.16, 0.0, 0.0),
			Vector3(0.28, 0.0, 0.0),
		])
		var saya_rads := PackedFloat32Array([0.020, 0.024, 0.025, 0.026])
		MB.add_mesh(scabbard_root, MB.build_lofted_tube(saya_pts, saya_rads, 10, true, true, Vector2(0.56, 1.38)), saya_mat)
		MB.add_cyl(scabbard_root, 0.028, 0.028, 0.036, Vector3(0.285, 0.0, 0.0), trim_metal, Vector3(0.0, 0.0, 90.0), 12)
		MB.add_cyl(scabbard_root, 0.022, 0.018, 0.042, Vector3(-0.545, 0.0, 0.0), trim_metal, Vector3(0.0, 0.0, 90.0), 12)
		MB.add_sphere(scabbard_root, 0.015, Vector3(0.22, 0.007, -0.020), uchiha_red, Vector3(1.0, 0.9, 0.45))
		MB.add_sphere(scabbard_root, 0.011, Vector3(0.22, -0.006, -0.020), uchiha_white, Vector3(0.95, 0.8, 0.45))


# ==============================================================================
# 2. NARUTO — CSD.AccessoryId.RASENGAN_SCROLL (Sage Mode Rasengan + Scroll)
# ==============================================================================
static func _build_naruto(
	_color: Color,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D,
	l_hand: Node3D,
	r_hand: Node3D
) -> void:
	var spiral_orange_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.88, 0.42, 0.08),
		Color(0.98, 0.72, 0.34),
		0.36,
		0.014
	)
	var black_cloth_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.09, 0.10, 0.14),
		Color(0.30, 0.34, 0.44),
		0.32,
		0.013
	)

	# --- HEAD: Shippuden Black Konoha Headband + Full Golden-Blonde Spiky Hair (ZERO Bald Gaps!) ---
	if head_root != null:
		var hair_root := Node3D.new()
		hair_root.name = "NarutoSageHair"
		head_root.add_child(hair_root)

		_add_shinobi_headband(head_root, Color(0.09, 0.10, 0.14), false, "konoha")

		var blonde_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.90, 0.70, 0.18),
			Color(0.99, 0.90, 0.50),
			0.38,
			0.015
		)
		# Full skull, occipital & nape golden hair domes so zero dark gaps or bald spots appear anywhere
		MB.add_sphere(hair_root, 0.194, Vector3(0.0, 0.415, -0.022), blonde_mat, Vector3(1.05, 0.88, 1.15))
		MB.add_sphere(hair_root, 0.182, Vector3(0.0, 0.310, -0.094), blonde_mat, Vector3(1.03, 1.00, 1.00))
		MB.add_sphere(hair_root, 0.144, Vector3(0.0, 0.220, -0.116), blonde_mat, Vector3(0.98, 0.84, 0.88))

		var spike_specs: Array = [
			{"pos": Vector3(0.0, 0.525, 0.005), "rot": Vector3(-22.0, 0.0, 0.0), "len": 0.26, "r": 0.058, "cx": 0.0, "cz": -0.06},
			{"pos": Vector3(-0.045, 0.522, 0.015), "rot": Vector3(-16.0, -8.0, 18.0), "len": 0.23, "r": 0.052, "cx": -0.02, "cz": -0.04},
			{"pos": Vector3(0.045, 0.522, 0.015), "rot": Vector3(-16.0, 8.0, -18.0), "len": 0.23, "r": 0.052, "cx": 0.02, "cz": -0.04},
			{"pos": Vector3(0.0, 0.508, -0.032), "rot": Vector3(-42.0, 0.0, 0.0), "len": 0.24, "r": 0.056, "cx": 0.0, "cz": -0.08},
			{"pos": Vector3(0.0, 0.514, 0.048), "rot": Vector3(-12.0, 0.0, 0.0), "len": 0.21, "r": 0.050, "cx": 0.0, "cz": -0.05},
			{"pos": Vector3(-0.070, 0.506, 0.055), "rot": Vector3(-12.0, -14.0, 32.0), "len": 0.20, "r": 0.048, "cx": -0.04, "cz": -0.04},
			{"pos": Vector3(0.070, 0.506, 0.055), "rot": Vector3(-12.0, 14.0, -32.0), "len": 0.20, "r": 0.048, "cx": 0.04, "cz": -0.04},
			{"pos": Vector3(-0.086, 0.490, -0.010), "rot": Vector3(-26.0, -18.0, 46.0), "len": 0.23, "r": 0.052, "cx": -0.06, "cz": -0.06},
			{"pos": Vector3(0.086, 0.490, -0.010), "rot": Vector3(-26.0, 18.0, -46.0), "len": 0.23, "r": 0.052, "cx": 0.06, "cz": -0.06},
			{"pos": Vector3(-0.148, 0.442, -0.025), "rot": Vector3(-16.0, -24.0, 72.0), "len": 0.21, "r": 0.048, "cx": -0.06, "cz": -0.05},
			{"pos": Vector3(0.148, 0.442, -0.025), "rot": Vector3(-16.0, 24.0, -72.0), "len": 0.21, "r": 0.048, "cx": 0.06, "cz": -0.05},
			{"pos": Vector3(0.0, 0.465, -0.140), "rot": Vector3(-68.0, 0.0, 0.0), "len": 0.25, "r": 0.056, "cx": 0.0, "cz": -0.09},
			{"pos": Vector3(-0.102, 0.435, -0.140), "rot": Vector3(-64.0, -22.0, 38.0), "len": 0.23, "r": 0.050, "cx": -0.05, "cz": -0.08},
			{"pos": Vector3(0.102, 0.435, -0.140), "rot": Vector3(-64.0, 22.0, -38.0), "len": 0.23, "r": 0.050, "cx": 0.05, "cz": -0.08},
			{"pos": Vector3(-0.115, 0.335, -0.165), "rot": Vector3(-102.0, -22.0, 30.0), "len": 0.19, "r": 0.044, "cx": -0.03, "cz": -0.05},
			{"pos": Vector3(0.115, 0.335, -0.165), "rot": Vector3(-102.0, 22.0, -30.0), "len": 0.19, "r": 0.044, "cx": 0.03, "cz": -0.05},
			{"pos": Vector3(0.0, 0.305, -0.185), "rot": Vector3(-118.0, 0.0, 0.0), "len": 0.20, "r": 0.048, "cx": 0.0, "cz": -0.06},
			{"pos": Vector3(-0.072, 0.456, 0.138), "rot": Vector3(84.0, -16.0, 22.0), "len": 0.14, "r": 0.036, "cx": -0.02, "cz": 0.015},
			{"pos": Vector3(0.0, 0.466, 0.148), "rot": Vector3(86.0, 0.0, 0.0), "len": 0.15, "r": 0.038, "cx": 0.0, "cz": 0.015},
			{"pos": Vector3(0.072, 0.456, 0.138), "rot": Vector3(84.0, 16.0, -22.0), "len": 0.14, "r": 0.036, "cx": 0.02, "cz": 0.015},
		]
		for s_idx in spike_specs.size():
			var sp: Dictionary = spike_specs[s_idx]
			var sp_mesh: ArrayMesh = MB.build_curved_horn(
				float(sp["len"]),
				float(sp["r"]),
				0.007,
				float(sp["cx"]),
				float(sp["cz"]),
				7,
				9
			)
			MB.add_mesh(hair_root, sp_mesh, blonde_mat, sp["pos"] as Vector3, sp["rot"] as Vector3)

		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var frame_mesh: ArrayMesh = MB.build_curved_horn(0.16, 0.028, 0.005, -s_f * 0.022, 0.020, 6, 8)
			MB.add_mesh(
				hair_root,
				frame_mesh,
				blonde_mat,
				Vector3(s_f * 0.154, 0.378, 0.115),
				Vector3(160.0, 0.0, s_f * 16.0)
			)

	# --- RIGHT HAND: Compact Intense Swirling Rasengan (no oversized chest-blocking beachball!) ---
	if r_hand != null:
		var ras_root := Node3D.new()
		ras_root.position = Vector3(0.0, 0.018, 0.105)
		r_hand.add_child(ras_root)

		var ras_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.80, 0.96, 1.0), 2.5, 0.94)
		var ras_mid_mat: ShaderMaterial = MB.make_aura_mat(
			Color(0.18, 0.68, 0.96),
			Color(0.80, 0.96, 1.0),
			0.54,
			1.85,
			3.8,
			5.5
		)
		var ras_ribbon_mat: ShaderMaterial = MB.make_aura_mat(
			Color(0.38, 0.84, 1.0),
			Color(0.96, 0.99, 1.0),
			0.84,
			2.25,
			5.2,
			6.6
		)

		MB.add_sphere(ras_root, 0.044, Vector3.ZERO, ras_core_mat)
		MB.add_sphere(ras_root, 0.076, Vector3.ZERO, ras_mid_mat)

		var spiral_tilts: Array[Vector3] = [
			Vector3(24.0, 0.0, 14.0),
			Vector3(-36.0, 58.0, -28.0),
			Vector3(64.0, -44.0, 42.0),
		]
		for t_idx in spiral_tilts.size():
			var ribbon_pts := PackedVector3Array()
			var ribbon_rads := PackedFloat32Array()
			var steps: int = 20
			var rad_shell: float = 0.084 + float(t_idx) * 0.008
			for k in steps + 1:
				var u: float = float(k) / float(steps)
				var phi: float = u * TAU * 1.45
				var lat: float = lerpf(-0.92, 0.92, u)
				var r_ring: float = cos(lat) * rad_shell
				ribbon_pts.append(Vector3(cos(phi) * r_ring, sin(lat) * rad_shell, sin(phi) * r_ring))
				var taper: float = sin(u * PI)
				ribbon_rads.append(maxf(0.003, 0.009 * taper))
			var rib_mesh: ArrayMesh = MB.build_lofted_tube(ribbon_pts, ribbon_rads, 7, true, true, Vector2(2.2, 0.34))
			MB.add_mesh(ras_root, rib_mesh, ras_ribbon_mat, Vector3.ZERO, spiral_tilts[t_idx])

		for w_idx in 2:
			var wf: float = -1.0 if w_idx == 0 else 1.0
			var wisp_pts := PackedVector3Array([
				Vector3(wf * 0.090, -0.025, 0.02),
				Vector3(wf * 0.070, 0.052, 0.070),
				Vector3(0.0, 0.105, 0.030),
				Vector3(-wf * 0.085, 0.070, -0.045),
				Vector3(-wf * 0.108, -0.015, -0.055),
			])
			var wisp_rads := PackedFloat32Array([0.003, 0.008, 0.009, 0.006, 0.002])
			MB.add_mesh(
				ras_root,
				MB.build_lofted_tube(wisp_pts, wisp_rads, 6, true, true, Vector2(1.9, 0.32)),
				ras_ribbon_mat,
				Vector3.ZERO,
				Vector3(float(w_idx) * 52.0, float(w_idx) * 35.0, 0.0)
			)

	for hand_node in [l_hand, r_hand]:
		var h_n: Node3D = hand_node as Node3D
		if h_n != null:
			MB.add_mesh(h_n, MB.build_band_ring(0.048, 0.048, 0.088, 0.010, 14), black_cloth_mat, Vector3(0.0, -0.095, -0.018))
			MB.add_mesh(h_n, MB.build_band_ring(0.050, 0.050, 0.020, 0.011, 14), spiral_orange_mat, Vector3(0.0, -0.055, -0.018))

	# --- BACK: Proportioned Mount Myoboku Sage Scroll + Shippuden Jacket Collar ---
	if back_root != null:
		var scroll_root := Node3D.new()
		scroll_root.position = Vector3(0.0, -0.03, -0.115)
		scroll_root.rotation_degrees = Vector3(0.0, 0.0, -36.0)
		back_root.add_child(scroll_root)

		var scroll_red_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.68, 0.10, 0.12),
			Color(0.94, 0.40, 0.34),
			0.36,
			0.015
		)
		var parchment_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.90, 0.84, 0.66),
			Color(0.98, 0.95, 0.84),
			0.30,
			0.011
		)
		var wood_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.22, 0.12, 0.07),
			Color(0.50, 0.32, 0.18),
			0.32,
			0.012
		)
		var gold_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.88, 0.70, 0.22),
			0.84,
			0.24,
			Color(0.52, 0.36, 0.08),
			0.16,
			0.011
		)

		# Sleek proportioned Sage Scroll (radius 0.088 instead of bulky 0.154 oil drum!)
		MB.add_cyl(scroll_root, 0.088, 0.088, 0.58, Vector3.ZERO, scroll_red_mat, Vector3.ZERO, 18)
		MB.add_cyl(scroll_root, 0.074, 0.074, 0.63, Vector3.ZERO, parchment_mat, Vector3.ZERO, 16)

		var end_ring: ArrayMesh = MB.build_band_ring(0.086, 0.086, 0.044, 0.010, 18)
		MB.add_mesh(scroll_root, end_ring, gold_mat, Vector3(0.0, 0.24, 0.0))
		MB.add_mesh(scroll_root, end_ring, gold_mat, Vector3(0.0, -0.24, 0.0))
		var center_ring: ArrayMesh = MB.build_band_ring(0.087, 0.087, 0.062, 0.010, 18)
		MB.add_mesh(scroll_root, center_ring, black_cloth_mat, Vector3(0.0, 0.0, 0.0))
		var seal_ring: ArrayMesh = MB.build_band_ring(0.090, 0.090, 0.015, 0.011, 18)
		MB.add_mesh(scroll_root, seal_ring, gold_mat, Vector3(0.0, 0.036, 0.0))
		MB.add_mesh(scroll_root, seal_ring, gold_mat, Vector3(0.0, -0.036, 0.0))

		for end_sign in [-1.0, 1.0]:
			var es: float = float(end_sign)
			MB.add_cyl(scroll_root, 0.032, 0.032, 0.12, Vector3(0.0, es * 0.34, 0.0), wood_mat, Vector3.ZERO, 12)
			MB.add_cyl(scroll_root, 0.042, 0.042, 0.026, Vector3(0.0, es * 0.395, 0.0), gold_mat, Vector3.ZERO, 12)
			MB.add_sphere(scroll_root, 0.036, Vector3(0.0, es * 0.415, 0.0), gold_mat, Vector3(1.0, 0.85, 1.0))

		# Standing Shippuden black-orange jacket collar hugging neck cleanly
		var collar_pts := PackedVector3Array([
			Vector3(-0.115, 0.14, 0.135),
			Vector3(-0.145, 0.17, 0.045),
			Vector3(0.0, 0.195, -0.025),
			Vector3(0.145, 0.17, 0.045),
			Vector3(0.115, 0.14, 0.135),
		])
		var collar_rads := PackedFloat32Array([0.022, 0.030, 0.036, 0.030, 0.022])
		MB.add_mesh(back_root, MB.build_lofted_tube(collar_pts, collar_rads, 8, true, true, Vector2(0.85, 1.25)), black_cloth_mat)
		var trim_collar := PackedVector3Array([
			Vector3(-0.118, 0.165, 0.135),
			Vector3(-0.148, 0.195, 0.045),
			Vector3(0.0, 0.224, -0.025),
			Vector3(0.148, 0.195, 0.045),
			Vector3(0.118, 0.165, 0.135),
		])
		MB.add_mesh(back_root, MB.build_lofted_tube(trim_collar, PackedFloat32Array([0.010, 0.012, 0.014, 0.012, 0.010]), 6, true, true), spiral_orange_mat)

	# --- TORSO: Sculpted Shippuden Black Shoulder Yoke Straps (Zero Chest Clipping) + Zipper + Scroll Strap ---
	if torso_root != null:
		# Clean arched black yoke bands over shoulders/clavicles + center zipper seam (zero curved_plate chest z-fighting!)
		for yoke_z in [0.150, -0.158]:
			var yz: float = float(yoke_z)
			var is_front: bool = (yz > 0.0)
			var y_top: float = 0.448 if is_front else 0.440
			var y_mid: float = 0.415 if is_front else 0.398
			var yoke_pts := PackedVector3Array([
				Vector3(-0.188, y_top, yz * 0.52),
				Vector3(-0.115, y_mid, yz * 0.94),
				Vector3(0.0, y_mid - 0.015, yz * 1.05),
				Vector3(0.115, y_mid, yz * 0.94),
				Vector3(0.188, y_top, yz * 0.52),
			])
			MB.add_mesh(torso_root, MB.build_lofted_tube(yoke_pts, PackedFloat32Array([0.022, 0.028, 0.032, 0.028, 0.022]), 7, true, true, Vector2(1.4, 0.42)), black_cloth_mat)
		for side in [-1.0, 1.0]:
			var sh_cap := PackedVector3Array([
				Vector3(side * 0.165, 0.455, 0.090),
				Vector3(side * 0.190, 0.455, 0.0),
				Vector3(side * 0.165, 0.450, -0.090),
			])
			MB.add_mesh(torso_root, MB.build_lofted_tube(sh_cap, PackedFloat32Array([0.024, 0.028, 0.024]), 7, true, true, Vector2(1.5, 0.45)), black_cloth_mat)
		var zip_pts := PackedVector3Array([
			Vector3(0.0, 0.43, 0.156),
			Vector3(0.0, 0.24, 0.168),
			Vector3(0.0, 0.05, 0.150),
		])
		MB.add_mesh(torso_root, MB.build_lofted_tube(zip_pts, PackedFloat32Array([0.008, 0.009, 0.008]), 6, true, true), black_cloth_mat)
		MB.add_mesh(torso_root, MB.build_curved_plate(0.156, 0.130, 355.0, 0.042, 0.010, 18, 2, 0.003), black_cloth_mat, Vector3(0.0, 0.028, 0.0))

		var strap_white_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.92, 0.89, 0.80),
			Color(0.98, 0.96, 0.88),
			0.30,
			0.011
		)
		var strap_gold_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.84, 0.66, 0.22),
			Color(0.96, 0.86, 0.50),
			0.36,
			0.010
		)
		var strap_base_pts := PackedVector3Array([
			Vector3(-0.168, 0.440, -0.07),
			Vector3(-0.172, 0.448, 0.04),
			Vector3(-0.110, 0.340, 0.145),
			Vector3(0.010, 0.205, 0.154),
			Vector3(0.120, 0.075, 0.136),
			Vector3(0.158, 0.030, 0.02),
			Vector3(0.125, 0.055, -0.13),
			Vector3(-0.020, 0.225, -0.16),
			Vector3(-0.168, 0.440, -0.07),
		])
		for strand in 2:
			var s_pts := PackedVector3Array()
			var s_rads := PackedFloat32Array()
			var off_dir: float = -1.0 if strand == 0 else 1.0
			for i in strap_base_pts.size():
				var bp: Vector3 = strap_base_pts[i]
				var wave: float = sin(float(i) * 1.8) * 0.007 * off_dir
				s_pts.append(bp + Vector3(0.007 * off_dir, wave, 0.002 * off_dir))
				s_rads.append(0.013)
			var s_mat: ShaderMaterial = strap_white_mat if strand == 0 else strap_gold_mat
			MB.add_mesh(torso_root, MB.build_lofted_tube(s_pts, s_rads, 7, false, false, Vector2(1.25, 0.72)), s_mat)


# ==============================================================================
# 3. ITACHI — CSD.AccessoryId.NARUTO_ITACHI (Akatsuki + Mangekyo + Amaterasu)
# ==============================================================================
static func _build_itachi(
	_color: Color,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D,
	l_hand: Node3D,
	r_hand: Node3D
) -> void:
	# --- HEAD: Rogue Konoha Headband + Swept Raven Ponytail (Sharingan & tear lines rendered via face_itachi.png) ---
	if head_root != null:
		_add_shinobi_headband(head_root, Color(0.08, 0.09, 0.14), true, "konoha")

		# Swept raven-black hair: long iconic cheek-framing locks + low-tied ponytail
		var raven_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.045, 0.050, 0.075),
			Color(0.28, 0.32, 0.48),
			0.38,
			0.015
		)
		var tie_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.84, 0.10, 0.12), Color(1.0, 0.40, 0.38), 0.35, 0.008)

		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var lock_mesh: ArrayMesh = MB.build_curved_horn(0.28, 0.040, 0.006, -s_f * 0.016, -0.018, 8, 9)
			MB.add_mesh(
				head_root,
				lock_mesh,
				raven_mat,
				Vector3(s_f * 0.174, 0.365, 0.082),
				Vector3(172.0, 0.0, s_f * 8.0)
			)

		# Sleek low-tied raven ponytail sweeping down behind the head with crimson hair elastic
		MB.add_torus(head_root, 0.036, 0.052, Vector3(0.0, 0.21, -0.255), tie_red_mat, Vector3(22.0, 0.0, 0.0))
		var pony_main: ArrayMesh = MB.build_curved_horn(0.42, 0.056, 0.010, 0.0, -0.10, 8, 10)
		MB.add_mesh(head_root, pony_main, raven_mat, Vector3(0.0, 0.21, -0.255), Vector3(-164.0, 0.0, 0.0))
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var sub_tail: ArrayMesh = MB.build_curved_horn(0.32, 0.036, 0.007, s_f * 0.045, -0.08, 7, 8)
			MB.add_mesh(head_root, sub_tail, raven_mat, Vector3(s_f * 0.026, 0.20, -0.255), Vector3(-160.0, 0.0, s_f * 12.0))

	# --- HANDS: Swirling Dark-Crimson Amaterasu / Susanoo Flame Wisps (NO plain balls!) ---
	var amaterasu_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.035, 0.012, 0.025),
		Color(0.98, 0.14, 0.10),
		0.92,
		0.014,
		Color(0.68, 0.05, 0.08, 1.0)
	)
	var susanoo_flame_mat: ShaderMaterial = MB.make_toon_mat(
		Color(0.06, 0.015, 0.04),
		Color(0.94, 0.16, 0.18),
		0.86,
		0.014,
		Color(0.56, 0.04, 0.08, 1.0)
	)
	var crimson_ring_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.88, 0.08, 0.10),
		0.85,
		0.18,
		Color(0.96, 0.12, 0.10),
		0.55,
		0.005
	)

	var raven_hands: Array[Node3D] = [l_hand, r_hand]
	for h_idx in raven_hands.size():
		var hand_node: Node3D = raven_hands[h_idx]
		if hand_node == null:
			continue
		var flip: float = -1.0 if h_idx == 0 else 1.0

		# 4 curling 3D Amaterasu & Susanoo flame tongues spiraling around each wrist & fist
		var tongue_specs: Array = [
			{"pos": Vector3(flip * 0.085, -0.02, 0.02), "rot": Vector3(58.0, flip * 25.0, -flip * 22.0), "len": 0.38, "r": 0.044, "cx": -flip * 0.11, "cz": 0.09, "dark": true},
			{"pos": Vector3(-flip * 0.080, 0.02, 0.01), "rot": Vector3(72.0, -flip * 32.0, flip * 28.0), "len": 0.34, "r": 0.038, "cx": flip * 0.12, "cz": 0.08, "dark": false},
			{"pos": Vector3(0.0, 0.095, -0.01), "rot": Vector3(44.0, flip * 14.0, flip * 18.0), "len": 0.32, "r": 0.036, "cx": flip * 0.09, "cz": 0.11, "dark": true},
			{"pos": Vector3(flip * 0.025, -0.085, 0.03), "rot": Vector3(95.0, -flip * 18.0, -flip * 15.0), "len": 0.30, "r": 0.034, "cx": -flip * 0.10, "cz": 0.07, "dark": false},
		]
		for f_idx in tongue_specs.size():
			var ts: Dictionary = tongue_specs[f_idx]
			var flame_mesh: ArrayMesh = MB.build_curved_horn(
				float(ts["len"]),
				float(ts["r"]),
				0.005,
				float(ts["cx"]),
				float(ts["cz"]),
				8,
				8
			)
			var f_mat: Material = amaterasu_mat if bool(ts["dark"]) else susanoo_flame_mat
			MB.add_mesh(hand_node, flame_mesh, f_mat, ts["pos"] as Vector3, ts["rot"] as Vector3)

		# Subtle spiraling crimson chakra ribbon around wrist
		var wrist_pts := PackedVector3Array()
		var wrist_rads := PackedFloat32Array()
		for k in 13:
			var u: float = float(k) / 12.0
			var a: float = u * TAU * 1.25 * flip
			wrist_pts.append(Vector3(cos(a) * 0.115, 0.13 - u * 0.14, sin(a) * 0.115 + u * 0.04))
			wrist_rads.append(maxf(0.004, 0.015 * sin(u * PI)))
		MB.add_mesh(hand_node, MB.build_lofted_tube(wrist_pts, wrist_rads, 6, true, true, Vector2(1.7, 0.4)), susanoo_flame_mat)

		# Itachi's signature Akatsuki scarlet ring on right hand
		if h_idx == 1:
			MB.add_torus(hand_node, 0.020, 0.030, Vector3(-0.025, -0.01, 0.095), crimson_ring_mat, Vector3(90.0, 0.0, 0.0))

	# --- BACK & TORSO: Sculpted Akatsuki Cloak + Hovering Obsidian Crow-Feather Accents ---
	_add_akatsuki_cloak(back_root, torso_root)

	if back_root != null:
		var crow_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.045, 0.050, 0.082),
			Color(0.82, 0.14, 0.18),
			0.58,
			0.012
		)
		# 2 primary dark obsidian crow feathers trailing from the cloak shoulders + 2 delicate echo feathers
		var feather_specs: Array = [
			{"pos": Vector3(-0.22, 0.16, -0.15), "rot": Vector3(-38.0, -24.0, 24.0), "len": 0.38, "w": 0.105},
			{"pos": Vector3(0.22, 0.16, -0.15), "rot": Vector3(-38.0, 24.0, -24.0), "len": 0.38, "w": 0.105},
			{"pos": Vector3(-0.34, 0.03, -0.21), "rot": Vector3(-32.0, -38.0, 36.0), "len": 0.28, "w": 0.076},
			{"pos": Vector3(0.34, 0.03, -0.21), "rot": Vector3(-32.0, 38.0, -36.0), "len": 0.28, "w": 0.076},
		]
		for cf_idx in feather_specs.size():
			var cf: Dictionary = feather_specs[cf_idx]
			var feather_mesh: ArrayMesh = MB.build_wing_feather(float(cf["len"]), float(cf["w"]), 0.015, 0.09)
			MB.add_mesh(back_root, feather_mesh, crow_mat, cf["pos"] as Vector3, cf["rot"] as Vector3)


# ==============================================================================
# 4. PAIN (DEVA PATH) — CSD.AccessoryId.NARUTO_PAIN (Akatsuki + Rinnegan + Rods)
# ==============================================================================
static func _build_pain(
	_color: Color,
	head_root: Node3D,
	back_root: Node3D,
	torso_root: Node3D,
	l_hand: Node3D,
	r_hand: Node3D
) -> void:
	var pierce_metal: StandardMaterial3D = MB.make_metal_mat(
		Color(0.12, 0.13, 0.18),
		0.92,
		0.16,
		Color(0.50, 0.30, 0.85),
		0.22,
		0.005
	)

	# --- HEAD: Rogue Ame Headband + Burnt-Orange Spiky Hair + Ear Chakra Studs ---
	# (Rinnegan eyes & nose/lip piercings are rendered cleanly on face_pain.png)
	if head_root != null:
		_add_shinobi_headband(head_root, Color(0.10, 0.11, 0.15), true, "ame")

		# Spiky burnt-orange Deva Path hair crown & radial spikes
		var orange_hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.90, 0.38, 0.10),
			Color(1.0, 0.68, 0.36),
			0.44,
			0.016
		)
		MB.add_mesh(
			head_root,
			MB.build_band_ring(0.184, 0.168, 0.088, 0.024, 18),
			orange_hair_mat,
			Vector3(0.0, 0.456, -0.014),
			Vector3(0.0, 0.0, 0.0),
			Vector3(0.95, 1.0, 1.12)
		)
		MB.add_sphere(head_root, 0.156, Vector3(0.0, 0.468, -0.018), orange_hair_mat, Vector3(1.06, 0.54, 1.16))

		var astra_spikes: Array = [
			{"pos": Vector3(0.0, 0.518, 0.015), "rot": Vector3(-8.0, 0.0, 0.0), "len": 0.25, "r": 0.054, "cx": 0.0, "cz": -0.05},
			{"pos": Vector3(-0.095, 0.492, 0.032), "rot": Vector3(10.0, -14.0, 32.0), "len": 0.24, "r": 0.050, "cx": -0.05, "cz": -0.04},
			{"pos": Vector3(0.095, 0.492, 0.032), "rot": Vector3(10.0, 14.0, -32.0), "len": 0.24, "r": 0.050, "cx": 0.05, "cz": -0.04},
			{"pos": Vector3(-0.165, 0.445, -0.015), "rot": Vector3(-12.0, -20.0, 56.0), "len": 0.23, "r": 0.046, "cx": -0.06, "cz": -0.06},
			{"pos": Vector3(0.165, 0.445, -0.015), "rot": Vector3(-12.0, 20.0, -56.0), "len": 0.23, "r": 0.046, "cx": 0.06, "cz": -0.06},
			{"pos": Vector3(-0.072, 0.475, -0.130), "rot": Vector3(-48.0, -16.0, 18.0), "len": 0.24, "r": 0.048, "cx": -0.04, "cz": -0.08},
			{"pos": Vector3(0.072, 0.475, -0.130), "rot": Vector3(-48.0, 16.0, -18.0), "len": 0.24, "r": 0.048, "cx": 0.04, "cz": -0.08},
			{"pos": Vector3(0.0, 0.460, -0.155), "rot": Vector3(-62.0, 0.0, 0.0), "len": 0.25, "r": 0.050, "cx": 0.0, "cz": -0.08},
			{"pos": Vector3(-0.158, 0.370, 0.115), "rot": Vector3(154.0, 0.0, -16.0), "len": 0.18, "r": 0.034, "cx": 0.02, "cz": 0.03},
			{"pos": Vector3(0.158, 0.370, 0.115), "rot": Vector3(154.0, 0.0, 16.0), "len": 0.18, "r": 0.034, "cx": -0.02, "cz": 0.03},
		]
		for p_idx in astra_spikes.size():
			var ps: Dictionary = astra_spikes[p_idx]
			var sp_mesh: ArrayMesh = MB.build_curved_horn(
				float(ps["len"]),
				float(ps["r"]),
				0.007,
				float(ps["cx"]),
				float(ps["cz"]),
				7,
				9
			)
			MB.add_mesh(head_root, sp_mesh, orange_hair_mat, ps["pos"] as Vector3, ps["rot"] as Vector3)

		# Sleek ear chakra receiver rods on ears (no overlapping 3D front face meshes)
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var ear_rod: MeshInstance3D = MB.add_cyl(head_root, 0.005, 0.005, 0.042, Vector3(s_f * 0.192, 0.245, -0.010), pierce_metal, Vector3(0.0, 0.0, s_f * 78.0), 8)
			ear_rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# --- HANDS: Twin Procedural Dark Energy Receiver Rods + Delicate Violet Filament ---
	var violet_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.60, 0.34, 1.0),
		Color(0.92, 0.80, 1.0),
		0.72,
		2.1,
		3.2,
		5.2
	)
	var rod_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.09, 0.09, 0.13), 0.88, 0.22, Color(0.55, 0.28, 0.95), 0.18, 0.011
	)

	var astra_hands: Array[Node3D] = [l_hand, r_hand]
	for h_idx in astra_hands.size():
		var hand_node: Node3D = astra_hands[h_idx]
		if hand_node == null:
			continue
		var flip: float = -1.0 if h_idx == 0 else 1.0

		MB.add_cyl(hand_node, 0.010, 0.022, 1.32, Vector3(0.0, 0.0, 0.44), rod_mat, Vector3(90.0, 0.0, 0.0), 10)
		MB.add_mesh(hand_node, MB.build_faceted_shard(0.16, 0.014, 6, 0.15), rod_mat, Vector3(0.0, 0.0, 1.12), Vector3(90.0, 0.0, 0.0))
		MB.add_cyl(hand_node, 0.026, 0.026, 0.024, Vector3(0.0, 0.0, 0.06), pierce_metal, Vector3(90.0, 0.0, 0.0), 10)

		# Delicate violet energy filament coiling lightly along the rod shaft
		var coil_pts := PackedVector3Array()
		var coil_rads := PackedFloat32Array()
		for k in 13:
			var u: float = float(k) / 12.0
			var a: float = u * TAU * 1.6 * flip
			var r_c: float = lerpf(0.034, 0.012, u)
			coil_pts.append(Vector3(cos(a) * r_c, sin(a) * r_c, 0.06 + u * 1.05))
			coil_rads.append(maxf(0.003, 0.008 * sin(u * PI)))
		MB.add_mesh(hand_node, MB.build_lofted_tube(coil_pts, coil_rads, 5, true, true), violet_aura_mat)

	# --- BACK & TORSO: Sculpted Akatsuki Cloak + Sacred 6-Tomoe Rinnegan Violet Halo ---
	_add_akatsuki_cloak(back_root, torso_root)

	if back_root != null:
		var halo_root := Node3D.new()
		halo_root.position = Vector3(0.0, 0.42, -0.24)
		back_root.add_child(halo_root)

		var halo_outer_mat: ShaderMaterial = MB.make_aura_mat(
			Color(0.58, 0.34, 0.98),
			Color(0.92, 0.82, 1.0),
			0.82,
			2.2,
			2.4,
			4.0
		)
		var halo_inner_mat: ShaderMaterial = MB.make_aura_mat(
			Color(0.76, 0.56, 1.0),
			Color(1.0, 0.95, 1.0),
			0.75,
			2.4,
			-2.8,
			4.6
		)
		var tomoe_orb_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.90, 0.78, 1.0), 2.8, 0.96)
		var tomoe_tail_mat: ShaderMaterial = MB.make_aura_mat(
			Color(0.72, 0.48, 1.0),
			Color(1.0, 0.94, 1.0),
			0.90,
			2.5,
			2.0,
			3.8
		)

		# Sleek dual thin concentric violet aura rings
		MB.add_torus(halo_root, 0.382, 0.408, Vector3.ZERO, halo_outer_mat, Vector3(90.0, 0.0, 0.0))
		MB.add_torus(halo_root, 0.278, 0.298, Vector3.ZERO, halo_inner_mat, Vector3(90.0, 0.0, 0.0))

		# 6 glowing orbs with curved tomoe tails evenly spaced around the Rinnegan halo
		var orb_ring_r: float = 0.340
		for k in 6:
			var ang: float = (float(k) / 6.0) * TAU + PI * 0.5
			var ox: float = cos(ang) * orb_ring_r
			var oy: float = sin(ang) * orb_ring_r
			MB.add_sphere(halo_root, 0.032, Vector3(ox, oy, 0.0), tomoe_orb_mat)

			# Tangential curved comma-tail trailing each tomoe orb along the ring
			var tail_pts := PackedVector3Array()
			var tail_rads := PackedFloat32Array()
			for t_step in 6:
				var u: float = float(t_step) / 5.0
				var ta: float = ang - u * 0.36
				tail_pts.append(Vector3(cos(ta) * orb_ring_r, sin(ta) * orb_ring_r, 0.0))
				tail_rads.append(lerpf(0.024, 0.004, pow(u, 0.85)))
			MB.add_mesh(halo_root, MB.build_lofted_tube(tail_pts, tail_rads, 6, true, true), tomoe_tail_mat)
