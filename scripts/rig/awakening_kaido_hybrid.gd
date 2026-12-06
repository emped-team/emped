extends RefCounted

# Kaido Stage 2 Awakening: Azure Dragon Hybrid Form (drake_hybrid / 청룡 인수형)
# Faithful to ref_kaido_hybrid.png & VISUAL_SPEC.md 2-3:
# - 7.2-head Hulking Giant Warrior (shoulder:waist:ankle = 2.45:1.0:1.25), replace_human_visual = true
# - Sharp skin/scale contrast: muscular peach chest/abs/biceps/feet (#D69872) + X-scar
#   vs teal-cyan dragon scales (#1FA3A8 / #0C4F5C / #67E6DF) on shoulders, forearms, face, shins, tail
# - Colossal U-shaped cream-ivory horns (#EAE1C9) + wild cascading black lion-mane
# - Purple braided Shimenawa waist rope (#7E2252) + white zigzag paper Shide (#ECEAE4) + tattered black pants
# - Authentic 8-sided (octagonal) gunmetal spiked Kanabo (#242830 / #555F70)
# - Black-Core (#080407) + Blazing Crimson-Rim (#F01E38) Conqueror's Haki lightning ribbons (blend_mix!)

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")


static func build(root: Node3D, _rig: Node, _form_id: String, _accent_col: Color, _accessory_id: int) -> Dictionary:
	var chains: Array = []
	var orbiters: Array = []
	var anim_parts: Dictionary = {}

	# --- Reference Palette (VISUAL_SPEC 2-3) ---
	var col_scale_dark := Color.html("#0C4F5C")
	var col_scale_mid := Color.html("#1FA3A8")
	var col_scale_rim := Color.html("#67E6DF")
	var col_skin := Color.html("#C98562")
	var col_skin_sh := Color.html("#8D4F38")
	var col_scar := Color.html("#7A2828")
	var col_horn := Color.html("#EAE1C9")
	var col_horn_sh := Color.html("#B4AA90")
	var col_rope := Color.html("#5A1D48")
	var col_rope_sh := Color.html("#320B26")
	var col_shide := Color.html("#ECEAE4")
	var col_pants := Color.html("#191A22")
	var col_pants_sh := Color.html("#0B0B10")
	var col_hair := Color.html("#121319")
	var col_kanabo := Color.html("#242830")
	var col_spike := Color.html("#6A7486")

	var flame_noise_tex: Texture2D = MB.load_cached_texture(MB.FLAME_WISPS_NOISE_PATH)
	var scale_mat: ShaderMaterial = MB.make_scale_mat(col_scale_mid, col_scale_dark, col_scale_rim, 14.0, 0.015, Color(0.03, 0.08, 0.10, 1.0))
	if flame_noise_tex != null:
		scale_mat.set_shader_parameter("noise_tex", flame_noise_tex)
		scale_mat.set_shader_parameter("use_noise_tex", 1.0)
	scale_mat.set_shader_parameter("jade_sheen", 0.72)
	var cloud_mat: ShaderMaterial = MB.make_homuragumo_mat(
		Color.html("#241716"),
		Color.html("#FF6A1A"),
		Color.html("#FFD059"),
		2.0,
		2.65
	).duplicate(false) as ShaderMaterial
	if flame_noise_tex != null:
		cloud_mat.set_shader_parameter("noise_tex", flame_noise_tex)
		cloud_mat.set_shader_parameter("use_noise_tex", 1.0)
	cloud_mat.set_shader_parameter("swirl_scale", 1.2)
	cloud_mat.set_shader_parameter("cel_rim_sharpness", 0.76)
	var skin_mat: ShaderMaterial = MB.make_cel_mat(col_skin, col_skin_sh, Color(1.0, 0.85, 0.72), 0.16, 0.014, Color(0.10, 0.05, 0.04, 1.0), 0.03)
	var scar_mat: ShaderMaterial = MB.make_cel_mat(col_scar, Color(0.32, 0.10, 0.10), Color(0.85, 0.35, 0.32), 0.15, 0.004, Color.BLACK, 0.04)
	var horn_mat: ShaderMaterial = MB.make_cel_mat(col_horn, col_horn_sh, Color(1.0, 0.98, 0.92), 0.25, 0.016, Color(0.12, 0.10, 0.08, 1.0), 0.10)
	var mane_mat: ShaderMaterial = MB.make_cel_mat(col_hair, Color(0.04, 0.04, 0.07), Color(0.28, 0.32, 0.42), 0.32, 0.014, Color(0.02, 0.02, 0.03, 1.0), 0.04)
	var pants_mat: ShaderMaterial = MB.make_cel_mat(col_pants, col_pants_sh, Color(0.28, 0.30, 0.38), 0.20, 0.015, Color(0.02, 0.02, 0.04, 1.0), 0.04)
	var rope_mat: ShaderMaterial = MB.make_cel_mat(col_rope, col_rope_sh, Color(0.75, 0.35, 0.62), 0.25, 0.014, Color(0.10, 0.02, 0.07, 1.0), 0.05)
	var shide_mat: ShaderMaterial = MB.make_cel_mat(col_shide, Color(0.76, 0.75, 0.82), Color.WHITE, 0.20, 0.010, Color(0.14, 0.12, 0.18, 1.0), 0.14)
	var bracer_mat: ShaderMaterial = MB.make_cel_mat(Color(0.18, 0.13, 0.12), Color(0.09, 0.06, 0.06), Color(0.42, 0.34, 0.30), 0.25, 0.012, Color.BLACK, 0.04)
	var kanabo_mat: StandardMaterial3D = MB.make_metal_mat(col_kanabo, 0.78, 0.32, Color(-1.0, 0.0, 0.0), 0.0, 0.012)
	var spike_mat: StandardMaterial3D = MB.make_metal_mat(col_spike, 0.88, 0.24, Color(-1.0, 0.0, 0.0), 0.0, 0.010)
	var eye_glow: StandardMaterial3D = MB.make_glow_mat(Color(1.0, 0.82, 0.18), 2.8, 1.0)
	var fang_mat: ShaderMaterial = MB.make_cel_mat(Color(0.97, 0.96, 0.92), Color(0.78, 0.76, 0.72), Color.WHITE, 0.2, 0.008, Color.BLACK, 0.12)

	var body_root := Node3D.new()
	body_root.name = "KaidoHybridBody"
	root.add_child(body_root)

	# =========================================================================
	# 1. HULKING V-TAPER TORSO (Peach Muscle Chest/Abs + Teal Scale Shoulders!)
	# =========================================================================
	var pelvis := Node3D.new()
	pelvis.name = "HybridPelvis"
	pelvis.position = Vector3(0.0, -0.08, 0.0)
	body_root.add_child(pelvis)

	# Slim muscular waist -> huge broad inverted-triangle upper torso
	var upper := Node3D.new()
	upper.name = "HybridUpperTorso"
	upper.position = Vector3(0.0, 0.06, 0.0)
	pelvis.add_child(upper)

	var torso_pts := PackedVector3Array([
		Vector3(0.0, -0.02, 0.0),
		Vector3(0.0, 0.16, 0.015),
		Vector3(0.0, 0.36, 0.025),
		Vector3(0.0, 0.52, 0.0),
	])
	var torso_rads := PackedFloat32Array([0.165, 0.205, 0.305, 0.255])
	MB.add_mesh(upper, MB.build_lofted_tube(torso_pts, torso_rads, 14, true, true, Vector2(1.26, 0.78)), skin_mat)

	# Sculpted muscular peach pectorals & 6-pack abs!
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		MB.add_sphere(upper, 0.135, Vector3(side * 0.135, 0.36, 0.135), skin_mat, Vector3(1.18, 0.78, 0.75))
		# Thick teal-scaled trapezius + upper shoulder slope framing neck (exact ref_kaido_hybrid.png transition!)
		var trap_pts := PackedVector3Array([
			Vector3(side * 0.09, 0.50, 0.02),
			Vector3(side * 0.22, 0.48, 0.03),
			Vector3(side * 0.35, 0.42, 0.01),
		])
		MB.add_mesh(upper, MB.build_lofted_tube(trap_pts, PackedFloat32Array([0.095, 0.125, 0.138]), 10, true, true, Vector2(1.0, 0.85)), scale_mat)

		# Lateral teal-scaled rib patches wrapping outer torso
		var lat_pts := PackedVector3Array([
			Vector3(side * 0.16, 0.06, 0.02),
			Vector3(side * 0.25, 0.24, -0.02),
			Vector3(side * 0.28, 0.40, -0.06),
		])
		MB.add_mesh(upper, MB.build_lofted_tube(lat_pts, PackedFloat32Array([0.070, 0.105, 0.120]), 10, true, true, Vector2(0.85, 1.05)), scale_mat)

	# 3 rows of sculpted peach 6-pack abs
	for ai in 3:
		var ay: float = 0.22 - float(ai) * 0.072
		for side_val in [-1.0, 1.0]:
			var side: float = float(side_val)
			MB.add_sphere(upper, 0.048, Vector3(side * 0.052, ay, 0.168 - float(ai) * 0.008), skin_mat, Vector3(1.05, 0.72, 0.55))

	# Dorsal Dragon Scale Crest Spines down upper spine + sweeping Homuragumo shoulder cloud wisps
	var dorsal_fin: ArrayMesh = MB.build_curved_horn(0.165, 0.032, 0.005, 0.0, -0.05, 5, 6)
	for di in 5:
		var df: float = float(di) / 4.0
		MB.add_mesh(upper, dorsal_fin, scale_mat, Vector3(0.0, lerpf(0.46, 0.14, df), -lerpf(0.18, 0.21, sin(df * PI))), Vector3(-52.0, 0.0, 0.0))
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var hg_pts := PackedVector3Array([
			Vector3(side * 0.24, 0.50, 0.06),
			Vector3(side * 0.44, 0.56, -0.06),
			Vector3(side * 0.52, 0.42, -0.22),
			Vector3(side * 0.40, 0.22, -0.34),
			Vector3(side * 0.20, 0.06, -0.36),
		])
		MB.add_mesh(upper, MB.build_ribbon_strip(hg_pts, PackedFloat32Array([0.06, 0.14, 0.16, 0.12, 0.05]), true, false), cloud_mat)

	# Iconic X-shaped Oden battle scar across right lower pec/ribs!
	var scar_a := PackedVector3Array([Vector3(0.055, 0.30, 0.215), Vector3(0.115, 0.245, 0.225), Vector3(0.175, 0.190, 0.200)])
	var scar_b := PackedVector3Array([Vector3(0.175, 0.295, 0.200), Vector3(0.115, 0.245, 0.226), Vector3(0.055, 0.195, 0.212)])
	MB.add_mesh(upper, MB.build_lofted_tube(scar_a, PackedFloat32Array([0.006, 0.013, 0.006]), 6, true, true), scar_mat)
	MB.add_mesh(upper, MB.build_lofted_tube(scar_b, PackedFloat32Array([0.006, 0.013, 0.006]), 6, true, true), scar_mat)

	# =========================================================================
	# 2. PURPLE SHIMENAWA BELT, WHITE PAPER SHIDE & TATTERED BLACK PANTS
	# =========================================================================
	MB.add_cyl(pelvis, 0.195, 0.215, 0.16, Vector3(0.0, 0.0, 0.0), pants_mat, Vector3.ZERO, 14)

	# Thick braided ceremonial purple Shimenawa rope belt (#5A1D48) + white jagged paper Shide
	for ri in 16:
		var ang: float = (float(ri) / 16.0) * TAU
		var bead_pos := Vector3(cos(ang) * 0.205, 0.045, sin(ang) * 0.168)
		MB.add_mesh(
			pelvis,
			MB.build_lofted_tube(
				PackedVector3Array([Vector3(0.0, -0.025, 0.0), Vector3(0.0, 0.025, 0.0)]),
				PackedFloat32Array([0.036, 0.036]), 8, true, true, Vector2(1.25, 0.88)
			),
			rope_mat,
			bead_pos,
			Vector3(0.0, -rad_to_deg(ang), 14.0)
		)
	MB.add_sphere(pelvis, 0.056, Vector3(0.0, 0.048, 0.185), rope_mat, Vector3(1.3, 0.9, 0.85))

	# Twin hanging white zigzag paper Shide (#ECEAE4) on front belt
	for ss in [-1.0, 1.0]:
		var s: float = float(ss)
		var shide_pts := PackedVector3Array([
			Vector3(s * 0.065, 0.02, 0.215),
			Vector3(s * 0.085, -0.05, 0.222),
			Vector3(s * 0.055, -0.10, 0.228),
			Vector3(s * 0.095, -0.17, 0.232),
			Vector3(s * 0.065, -0.23, 0.235),
		])
		MB.add_mesh(pelvis, MB.build_ribbon_strip(shide_pts, PackedFloat32Array([0.042, 0.048, 0.048, 0.052, 0.036]), false, false), shide_mat)

	# Tattered dark waist loincloth flap
	var front_flap := MB.build_curved_plate(0.18, 0.17, 72.0, 0.28, 0.018, 6, 4, 0.05)
	MB.add_mesh(pelvis, front_flap, pants_mat, Vector3(0.0, -0.14, 0.02))
	MB.add_mesh(pelvis, front_flap, pants_mat, Vector3(0.0, -0.14, -0.02), Vector3(0.0, 180.0, 0.0))

	# =========================================================================
	# 3. MUSCULAR LEGS (Black Tattered Trousers -> Teal Scale Shins -> Bare Clawed Feet at y=-0.90)
	# =========================================================================
	var thigh_pts := PackedVector3Array([Vector3(0.0, 0.02, 0.0), Vector3(0.0, -0.18, 0.01), Vector3(0.0, -0.38, 0.0)])
	var thigh_mesh: ArrayMesh = MB.build_lofted_tube(thigh_pts, PackedFloat32Array([0.135, 0.148, 0.118]), 12, true, true)
	var shin_pts := PackedVector3Array([Vector3(0.0, 0.02, 0.0), Vector3(0.0, -0.16, -0.01), Vector3(0.0, -0.36, 0.0)])
	var shin_mesh: ArrayMesh = MB.build_lofted_tube(shin_pts, PackedFloat32Array([0.098, 0.112, 0.072]), 12, true, true)

	var leg_pivs: Array = []
	var knee_pivs: Array = []
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var l_piv := Node3D.new()
		l_piv.position = Vector3(side * 0.155, -0.04, 0.0)
		var l_base := Vector3(deg_to_rad(-8.0), side * deg_to_rad(-12.0), side * deg_to_rad(8.0))
		l_piv.rotation = l_base
		pelvis.add_child(l_piv)
		MB.add_mesh(l_piv, thigh_mesh, pants_mat)

		var k_piv := Node3D.new()
		k_piv.position = Vector3(0.0, -0.38, 0.0)
		var k_base := Vector3(deg_to_rad(10.0), 0.0, -side * deg_to_rad(5.0))
		k_piv.rotation = k_base
		l_piv.add_child(k_piv)
		MB.add_mesh(k_piv, shin_mesh, scale_mat)
		MB.add_torus(k_piv, 0.098, 0.114, Vector3(0.0, -0.04, 0.0), rope_mat)

		# Bare muscular peach feet grounded at y = -0.90 (-0.08 -0.04 -0.38 -0.40 = -0.90!)
		MB.add_sphere(k_piv, 0.074, Vector3(0.0, -0.365, 0.065), skin_mat, Vector3(1.05, 0.48, 1.65))
		for ti in 4:
			var tx: float = (float(ti) - 1.5) * 0.032
			MB.add_mesh(k_piv, MB.build_curved_horn(0.052, 0.011, 0.002, 0.0, 0.01, 4, 5), mane_mat, Vector3(tx, -0.385, 0.165), Vector3(82.0, 0.0, 0.0))

		leg_pivs.append({"node": l_piv, "base": l_base, "side": side})
		knee_pivs.append({"node": k_piv, "base": k_base, "side": side})

	# =========================================================================
	# 4. TEAL DRAGON-MAN HEAD, U-SHAPED IVORY HORNS & WILD BLACK LION MANE
	# =========================================================================
	var head_piv := Node3D.new()
	head_piv.name = "HybridHead"
	head_piv.position = Vector3(0.0, 0.56, 0.02)
	upper.add_child(head_piv)

	# Thick scaled neck + draconic face + snout ridge
	MB.add_cyl(head_piv, 0.105, 0.125, 0.12, Vector3(0.0, 0.03, 0.0), scale_mat, Vector3.ZERO, 10)
	MB.add_sphere(head_piv, 0.135, Vector3(0.0, 0.16, 0.02), scale_mat, Vector3(0.96, 1.12, 1.06))
	# Dark eye-socket recesses so fierce golden-crimson eyes glow vividly!
	var dark_socket_mat: ShaderMaterial = MB.make_cel_mat(Color(0.04, 0.05, 0.08), Color.BLACK, Color.BLACK, 0.0, 0.002, Color.BLACK, 0.0)

	# Fierce brow, glowing eyes, fangs, beard, long mustache, colossal U-shaped ivory horns!
	for side_val in [-1.0, 1.0]:
		var side: float = float(side_val)
		var brow_pts := PackedVector3Array([
			Vector3(side * 0.012, 0.205, 0.148),
			Vector3(side * 0.068, 0.228, 0.140),
			Vector3(side * 0.115, 0.246, 0.095),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(brow_pts, PackedFloat32Array([0.018, 0.024, 0.014]), 7, true, true), scale_mat)
		MB.add_sphere(head_piv, 0.028, Vector3(side * 0.054, 0.184, 0.136), dark_socket_mat, Vector3(1.35, 0.72, 0.55))
		MB.add_sphere(head_piv, 0.020, Vector3(side * 0.054, 0.186, 0.145), eye_glow, Vector3(1.25, 0.52, 0.45))

		# Snarling fangs + drooping dragon mustache
		MB.add_mesh(head_piv, MB.build_curved_horn(0.036, 0.008, 0.002, side * 0.004, 0.006, 4, 6), fang_mat, Vector3(side * 0.042, 0.095, 0.152), Vector3(8.0, 0.0, -side * 10.0))
		var stache := PackedVector3Array([
			Vector3(side * 0.045, 0.132, 0.155),
			Vector3(side * 0.135, 0.105, 0.148),
			Vector3(side * 0.205, 0.015, 0.120),
			Vector3(side * 0.225, -0.095, 0.115),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(stache, PackedFloat32Array([0.015, 0.016, 0.012, 0.004]), 7, true, true), mane_mat)

		# Colossal U-shaped Ivory Bull Horns (span = 0.85x shoulder width!)
		var horn_pts := PackedVector3Array([
			Vector3(side * 0.10, 0.235, 0.03),
			Vector3(side * 0.23, 0.255, 0.06),
			Vector3(side * 0.37, 0.345, 0.07),
			Vector3(side * 0.43, 0.515, 0.04),
			Vector3(side * 0.39, 0.685, 0.01),
		])
		MB.add_mesh(head_piv, MB.build_lofted_tube(horn_pts, PackedFloat32Array([0.052, 0.048, 0.042, 0.028, 0.007]), 10, true, true), horn_mat)

	# Snarling mouth & spiked black beard
	MB.add_sphere(head_piv, 0.042, Vector3(0.0, 0.108, 0.135), scar_mat, Vector3(1.38, 0.48, 0.45))
	MB.add_mesh(head_piv, MB.build_curved_horn(0.14, 0.034, 0.006, 0.0, 0.02, 5, 7), mane_mat, Vector3(0.0, 0.072, 0.132), Vector3(164.0, 0.0, 0.0))

	# Lush swept-back Black Lion-Mane Cap + Cascading Dread-Locks tucked smoothly into scalp!
	MB.add_sphere(head_piv, 0.148, Vector3(0.0, 0.205, -0.028), mane_mat, Vector3(1.08, 0.96, 1.10))
	for mi in 9:
		var frac: float = (float(mi) / 8.0) * 2.0 - 1.0
		var lock_len: float = 0.56 + (1.0 - absf(frac)) * 0.18
		var lock_m: ArrayMesh = MB.build_curved_horn(lock_len, 0.062, 0.008, frac * 0.12, -0.12, 7, 8)
		MB.add_mesh(head_piv, lock_m, mane_mat, Vector3(frac * 0.13, 0.15 - absf(frac) * 0.04, -0.09), Vector3(-118.0, 0.0, -frac * 28.0))
	for bi in 6:
		var bf: float = (float(bi) / 5.0) * 2.0 - 1.0
		var back_lock: ArrayMesh = MB.build_curved_horn(0.68, 0.076, 0.012, bf * 0.12, -0.10, 7, 8)
		MB.add_mesh(head_piv, back_lock, mane_mat, Vector3(bf * 0.18, 0.09, -0.15), Vector3(-156.0, 0.0, -bf * 18.0))

	# =========================================================================
	# 5. MASSIVE ARMS (Teal Scale Deltoids -> Peach Biceps -> Scaled Forearms -> KANABO!)
	# =========================================================================
	var upper_arm_pts := PackedVector3Array([Vector3(0.0, 0.02, 0.0), Vector3(0.0, -0.16, 0.015), Vector3(0.0, -0.32, 0.03)])
	var upper_arm_mesh: ArrayMesh = MB.build_lofted_tube(upper_arm_pts, PackedFloat32Array([0.118, 0.112, 0.092]), 10, true, true)
	var forearm_pts := PackedVector3Array([Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.02, 0.16), Vector3(0.0, 0.0, 0.34)])
	var forearm_mesh: ArrayMesh = MB.build_lofted_tube(forearm_pts, PackedFloat32Array([0.092, 0.112, 0.082]), 10, true, true)

	var shoulder_scale_plate: ArrayMesh = MB.build_curved_plate(0.168, 0.168, 120.0, 0.13, 0.022, 6, 3, 0.036)
	var forearm_fin: ArrayMesh = MB.build_curved_horn(0.18, 0.028, 0.004, 0.0, -0.04, 5, 6)

	# --- RIGHT ARM (+X): Holds 8-sided Spiked Kanabo cleanly behind/beside shoulder! ---
	var r_arm := Node3D.new()
	r_arm.name = "HybridRightArm"
	r_arm.position = Vector3(0.39, 0.44, 0.0)
	var r_arm_base := Vector3(deg_to_rad(-16.0), deg_to_rad(14.0), deg_to_rad(28.0))
	r_arm.rotation = r_arm_base
	upper.add_child(r_arm)
	MB.add_sphere(r_arm, 0.145, Vector3(0.0, 0.0, 0.0), scale_mat, Vector3(1.12, 1.05, 1.08))
	MB.add_mesh(r_arm, shoulder_scale_plate, scale_mat, Vector3(0.02, 0.06, 0.0), Vector3(0.0, 86.0, -18.0))
	MB.add_mesh(r_arm, upper_arm_mesh, skin_mat)

	var r_elbow := Node3D.new()
	r_elbow.name = "HybridRightElbow"
	r_elbow.position = Vector3(0.0, -0.32, 0.03)
	var r_elbow_base := Vector3(deg_to_rad(-36.0), deg_to_rad(14.0), deg_to_rad(6.0))
	r_elbow.rotation = r_elbow_base
	r_arm.add_child(r_elbow)
	MB.add_mesh(r_elbow, forearm_mesh, scale_mat)
	MB.add_mesh(r_elbow, forearm_fin, scale_mat, Vector3(0.06, 0.04, 0.14), Vector3(-56.0, 0.0, -24.0))
	MB.add_cyl(r_elbow, 0.092, 0.086, 0.12, Vector3(0.0, 0.0, 0.25), bracer_mat, Vector3(90.0, 0.0, 0.0), 10)
	# Sculpted clenched dragon-clawed fist gripping Kanabo!
	MB.add_mesh(r_elbow, MB.build_lofted_tube(PackedVector3Array([Vector3(0.0, -0.02, 0.32), Vector3(0.0, 0.01, 0.42)]), PackedFloat32Array([0.072, 0.082]), 10, true, true, Vector2(1.15, 0.92)), skin_mat)
	for fi in 4:
		var fx: float = (float(fi) - 1.5) * 0.032
		MB.add_mesh(r_elbow, MB.build_curved_horn(0.065, 0.016, 0.004, 0.0, -0.02, 4, 6), mane_mat, Vector3(fx, 0.055, 0.39), Vector3(-115.0, 0.0, 0.0))

	# Authentic 8-sided Hassaikai Kanabo wrapped in Conqueror's Haki lightning ribbons!
	var kanabo_root := Node3D.new()
	kanabo_root.name = "HassaikaiKanabo"
	kanabo_root.position = Vector3(0.04, 0.04, 0.37)
	kanabo_root.rotation_degrees = Vector3(36.0, -24.0, -58.0)
	r_elbow.add_child(kanabo_root)
	MB.build_kanabo_club(1.55, 0.112, kanabo_mat, spike_mat, kanabo_root)
	for kh_i in 2:
		var k_pts := PackedVector3Array()
		var k_wids := PackedFloat32Array()
		var k_phase: float = float(kh_i) * PI
		for ks in 15:
			var ku: float = float(ks) / 14.0
			var ka: float = ku * TAU * 2.4 + k_phase
			var kr: float = lerpf(0.085, 0.165, sin(ku * PI * 0.85))
			k_pts.append(Vector3(cos(ka) * kr, lerpf(0.30, 1.52, ku), sin(ka) * kr))
			k_wids.append(lerpf(0.03, 0.085, sin(ku * PI)))
		var kh_mat: ShaderMaterial = MB.make_black_lightning_mat(Color.html("#080407"), Color.html("#F01E38"), 3.9, 5.2 + float(kh_i) * 4.1, 15.0)
		MB.add_mesh(kanabo_root, MB.build_ribbon_strip(k_pts, k_wids, true, false), kh_mat)

	# --- LEFT ARM (-X): Clenched Muscular Dragon-Claw Fist ---
	var l_arm := Node3D.new()
	l_arm.name = "HybridLeftArm"
	l_arm.position = Vector3(-0.39, 0.44, 0.0)
	var l_arm_base := Vector3(deg_to_rad(-10.0), deg_to_rad(-12.0), deg_to_rad(-28.0))
	l_arm.rotation = l_arm_base
	upper.add_child(l_arm)
	MB.add_sphere(l_arm, 0.145, Vector3(0.0, 0.0, 0.0), scale_mat, Vector3(1.12, 1.05, 1.08))
	MB.add_mesh(l_arm, shoulder_scale_plate, scale_mat, Vector3(-0.02, 0.06, 0.0), Vector3(0.0, -86.0, 18.0))
	MB.add_mesh(l_arm, upper_arm_mesh, skin_mat)

	var l_elbow := Node3D.new()
	l_elbow.name = "HybridLeftElbow"
	l_elbow.position = Vector3(0.0, -0.32, 0.03)
	var l_elbow_base := Vector3(deg_to_rad(18.0), deg_to_rad(-10.0), deg_to_rad(6.0))
	l_elbow.rotation = l_elbow_base
	l_arm.add_child(l_elbow)
	MB.add_mesh(l_elbow, forearm_mesh, scale_mat)
	MB.add_mesh(l_elbow, forearm_fin, scale_mat, Vector3(-0.06, 0.04, 0.14), Vector3(-56.0, 0.0, 24.0))
	MB.add_cyl(l_elbow, 0.092, 0.086, 0.12, Vector3(0.0, 0.0, 0.25), bracer_mat, Vector3(90.0, 0.0, 0.0), 10)
	MB.add_mesh(l_elbow, MB.build_lofted_tube(PackedVector3Array([Vector3(0.0, -0.02, 0.32), Vector3(0.0, 0.01, 0.42)]), PackedFloat32Array([0.072, 0.082]), 10, true, true, Vector2(1.15, 0.92)), skin_mat)
	for fi in 4:
		var fx: float = (float(fi) - 1.5) * 0.032
		MB.add_mesh(l_elbow, MB.build_curved_horn(0.068, 0.016, 0.004, 0.0, -0.02, 4, 6), mane_mat, Vector3(fx, 0.055, 0.39), Vector3(-115.0, 0.0, 0.0))

	# =========================================================================
	# 6. THICK 8-SEGMENT AZURE DRAGON TAIL WITH IVORY VENTRAL PLATES & BLACK TUFT
	# =========================================================================
	var tail_whip_root := Node3D.new()
	tail_whip_root.name = "DragonTailWhipRoot"
	tail_whip_root.position = Vector3(0.0, -0.06, -0.15)
	pelvis.add_child(tail_whip_root)

	var tail_nodes: Array = []
	var tail_base_rots: Array = []
	var tail_parent: Node3D = tail_whip_root
	var seg_count: int = 8
	for si in seg_count:
		var t0: float = float(si) / float(seg_count - 1)
		var t1: float = minf(1.0, float(si + 1) / float(seg_count - 1))
		var r_s: float = lerpf(0.18, 0.042, pow(t0, 0.88))
		var r_e: float = lerpf(0.18, 0.042, pow(t1, 0.88))
		var seg_len: float = lerpf(0.28, 0.21, t0)

		var jp := Node3D.new()
		jp.name = "TailSeg_%d" % si
		jp.position = Vector3.ZERO if si == 0 else Vector3(0.0, 0.0, -lerpf(0.28, 0.21, float(si - 1) / float(seg_count - 1)) * 0.88)
		var pitch_deg: float = -22.0 + float(si) * 8.0 if si < 4 else 14.0 + float(si - 4) * 8.0
		var yaw_deg: float = 16.0 if si < 3 else (12.0 if si < 6 else -10.0)
		var base_rot := Vector3(deg_to_rad(pitch_deg), deg_to_rad(yaw_deg), 0.0)
		jp.rotation = base_rot
		tail_parent.add_child(jp)

		var seg_pts := PackedVector3Array([Vector3(0.0, 0.0, 0.03), Vector3(0.0, 0.0, -seg_len * 0.5), Vector3(0.0, 0.0, -seg_len)])
		MB.add_mesh(jp, MB.build_lofted_tube(seg_pts, PackedFloat32Array([r_s, (r_s + r_e) * 0.5, r_e]), 10, true, true), scale_mat)

		# Cream-ivory underside belly scutes
		var b_pts := PackedVector3Array([Vector3(0.0, -r_s * 0.72, -0.02), Vector3(0.0, -r_e * 0.72, -seg_len * 0.92)])
		MB.add_mesh(jp, MB.build_lofted_tube(b_pts, PackedFloat32Array([r_s * 0.54, r_e * 0.50]), 8, true, true, Vector2(1.25, 0.42)), horn_mat)

		# Bold dark tail hair tuft at tip
		if si == seg_count - 1:
			var tuft := Node3D.new()
			tuft.position = Vector3(0.0, 0.0, -seg_len * 0.92)
			jp.add_child(tuft)
			for fi in 5:
				var fa: float = (float(fi) / 5.0) * TAU
				MB.add_mesh(tuft, MB.build_curved_horn(0.38, 0.048, 0.006, cos(fa) * 0.08, sin(fa) * 0.08, 6, 7), mane_mat, Vector3(cos(fa) * 0.025, sin(fa) * 0.025, -0.02), Vector3(-90.0 + sin(fa) * 18.0, -cos(fa) * 18.0, 0.0))

		tail_nodes.append(jp)
		tail_base_rots.append(base_rot)
		tail_parent = jp

	# Driven directly per-state in animate() via tail_nodes + tail_base_rots

	# =========================================================================
	# 7. CONQUEROR'S HAKI BLACK-CORE CRIMSON LIGHTNING RIBBONS (blend_mix!)
	# =========================================================================
	var haki_orbit := Node3D.new()
	haki_orbit.name = "ConquerorHakiRibbons"
	body_root.add_child(haki_orbit)

	var haki_bolts: Array = []
	for bi in 6:
		var ang: float = (float(bi) / 6.0) * TAU + 0.4
		var r_orb: float = 0.54 + float(bi % 2) * 0.14
		var bp := Node3D.new()
		bp.position = Vector3(cos(ang) * r_orb, 0.12 + float(bi % 3 - 1) * 0.22, sin(ang) * r_orb * 0.72)
		bp.rotation = Vector3(sin(ang) * 0.4, ang, cos(ang) * 0.35)
		haki_orbit.add_child(bp)

		var l_pts := PackedVector3Array()
		var l_wids := PackedFloat32Array()
		for k in 9:
			var tk: float = float(k) / 8.0
			var env: float = sin(tk * PI)
			var jx: float = (1.0 if k % 2 == 0 else -1.0) * (0.06 + 0.04 * sin(float(bi) * 2.1 + float(k))) * env
			l_pts.append(Vector3(jx, lerpf(-0.42, 0.48, tk), cos(float(k) * 1.9 + float(bi)) * 0.05 * env))
			l_wids.append(lerpf(0.02, 0.12, env))
		var l_mat: ShaderMaterial = MB.make_black_lightning_mat(Color.html("#080407"), Color.html("#F01E38"), 3.8, float(bi) * 3.7 + 1.0, 14.0)
		MB.add_mesh(bp, MB.build_ribbon_strip(l_pts, l_wids, true, false), l_mat)
		haki_bolts.append(bp)

	anim_parts["body_root"] = body_root
	anim_parts["pelvis"] = pelvis
	anim_parts["upper"] = upper
	anim_parts["head"] = head_piv
	anim_parts["kanabo"] = kanabo_root
	anim_parts["kanabo_base"] = kanabo_root.rotation
	anim_parts["r_arm"] = r_arm
	anim_parts["r_arm_base"] = r_arm_base
	anim_parts["r_elbow"] = r_elbow
	anim_parts["r_elbow_base"] = r_elbow_base
	anim_parts["l_arm"] = l_arm
	anim_parts["l_arm_base"] = l_arm_base
	anim_parts["l_elbow"] = l_elbow
	anim_parts["l_elbow_base"] = l_elbow_base
	anim_parts["legs"] = leg_pivs
	anim_parts["knees"] = knee_pivs
	anim_parts["tail_whip_root"] = tail_whip_root
	anim_parts["tail_nodes"] = tail_nodes
	anim_parts["tail_base_rots"] = tail_base_rots
	anim_parts["haki_orbit"] = haki_orbit
	anim_parts["haki_bolts"] = haki_bolts

	return {
		"hide_human_body": false,
		"replace_human_visual": true,
		"rig_scale": 1.32,
		"hover_y": 0.0,
		"chains": chains,
		"orbiters": orbiters,
		"anim_parts": anim_parts,
		"palette": {},
		"custom_animate": animate,
	}


static func animate(t: float, dt: float, state: int, attack_phase: String, attack_id: String, anim_parts: Dictionary) -> void:
	var spd_ratio: float = float(anim_parts.get("_move_speed_ratio", 1.0 if state in [1, 2, 5] else 0.0))
	var on_floor: bool = bool(anim_parts.get("_is_on_floor", true))
	var atk_prog: float = float(anim_parts.get("_attack_progress", 0.5))
	var phase_prog: float = float(anim_parts.get("_phase_progress", 0.5))
	var hit_t: float = float(anim_parts.get("_hit_reaction_timer", 0.0))

	var blend: float = clampf(dt * 14.0, 0.0, 1.0)
	var breath: float = sin(t * 3.0)
	var p: float = clampf(phase_prog, 0.0, 1.0)

	var body_root: Node3D = anim_parts.get("body_root") as Node3D
	var pelvis: Node3D = anim_parts.get("pelvis") as Node3D
	var upper: Node3D = anim_parts.get("upper") as Node3D
	var head: Node3D = anim_parts.get("head") as Node3D
	var kanabo: Node3D = anim_parts.get("kanabo") as Node3D
	var r_arm: Node3D = anim_parts.get("r_arm") as Node3D
	var r_elbow: Node3D = anim_parts.get("r_elbow") as Node3D
	var l_arm: Node3D = anim_parts.get("l_arm") as Node3D
	var l_elbow: Node3D = anim_parts.get("l_elbow") as Node3D
	var r_base: Vector3 = anim_parts.get("r_arm_base", Vector3.ZERO)
	var r_ebase: Vector3 = anim_parts.get("r_elbow_base", Vector3.ZERO)
	var l_base: Vector3 = anim_parts.get("l_arm_base", Vector3.ZERO)
	var l_ebase: Vector3 = anim_parts.get("l_elbow_base", Vector3.ZERO)
	var k_base: Vector3 = anim_parts.get("kanabo_base", Vector3.ZERO)

	# --- Default Targets: IDLE (0) - Heavy Yonko breathing & subtle Kanabo sway ---
	var root_pos := Vector3(0.0, breath * 0.030, 0.0)
	var root_rot := Vector3.ZERO
	var pelvis_rot := Vector3.ZERO
	var upper_rot := Vector3(breath * 0.04, 0.08 + sin(t * 1.4) * 0.04, 0.0)
	var head_rot := Vector3(-0.04 + breath * 0.025, -0.06, 0.0)
	var r_target: Vector3 = r_base + Vector3(breath * 0.05, 0.0, 0.0)
	var r_etarget: Vector3 = r_ebase + Vector3(breath * 0.03, 0.0, 0.0)
	var l_target: Vector3 = l_base + Vector3(-breath * 0.05, 0.0, 0.0)
	var l_etarget: Vector3 = l_ebase
	var kanabo_target: Vector3 = k_base + Vector3(breath * 0.04, 0.0, sin(t * 2.1) * 0.05)

	var tail_root_rot := Vector3(0.0, sin(t * 2.2) * 0.10, 0.0)
	var tail_wave_freq: float = 2.4
	var tail_wave_amp: float = 0.16
	var tail_phase_step: float = 0.72
	var tail_pitch_bias: float = 0.0
	var tail_yaw_bias: float = 0.0

	var haki_spin: float = 1.4
	var haki_scale: float = 1.0
	var keep_spin_angle: bool = false

	# Leg mode overrides for non-gait poses
	var leg_mode: String = "idle"
	var gait_freq: float = 9.2

	if state == 10: # DOWNED: collapses onto floor
		blend = clampf(dt * 12.0, 0.0, 1.0)
		root_pos = Vector3(0.0, -0.45, 0.0)
		root_rot = Vector3(-1.25, 0.0, 0.10)
		upper_rot = Vector3(0.08, 0.0, 0.0)
		head_rot = Vector3(0.22, 0.18, 0.12)
		r_target = Vector3(0.18, 0.35, 0.55)
		r_etarget = Vector3(0.20, 0.0, 0.0)
		l_target = Vector3(0.18, -0.35, -0.55)
		l_etarget = Vector3(0.20, 0.0, 0.0)
		kanabo_target = k_base + Vector3(0.35, 0.0, 0.25)
		tail_root_rot = Vector3(-0.18, 0.10, 0.0)
		tail_wave_freq = 0.6
		tail_wave_amp = 0.02
		tail_pitch_bias = -0.10
		leg_mode = "downed"
		haki_spin = 0.4
		haki_scale = 0.65

	elif state == 9 or (hit_t > 0.0 and state != 4): # STUNNED / HIT REACTION
		blend = clampf(dt * 22.0, 0.0, 1.0)
		var tremor: float = sin(t * 38.0)
		var hit_amp: float = clampf(hit_t * 4.0, 0.80, 1.35) if hit_t > 0.0 else 1.0
		root_pos = Vector3(tremor * 0.045 * hit_amp, -0.05, -0.08)
		root_rot = Vector3(-0.28, tremor * 0.08, tremor * 0.12)
		upper_rot = Vector3(-0.26, tremor * 0.10, tremor * 0.08)
		head_rot = Vector3(-0.42, tremor * 0.16, tremor * 0.12)
		# Arms stagger wide outward
		r_target = Vector3(-0.25, 0.52, 0.65)
		r_etarget = Vector3(0.15, 0.25, 0.0)
		l_target = Vector3(-0.25, -0.52, -0.65)
		l_etarget = Vector3(0.15, -0.25, 0.0)
		tail_root_rot = Vector3(-0.12, tremor * 0.18, 0.0)
		tail_wave_freq = 22.0
		tail_wave_amp = 0.22 * hit_amp
		leg_mode = "stun"
		haki_spin = 2.6
		haki_scale = 0.90

	elif state == 4: # ATTACK (differentiated by attack_id + attack_phase + phase_prog)
		blend = clampf(dt * 22.0, 0.0, 1.0)
		var is_windup: bool = (attack_phase == "windup" or attack_phase == "startup")
		var is_active: bool = (attack_phase == "active")
		var is_slam: bool = (
			attack_id == "d_z_kaido_ragnaraku"
			or attack_id == "x3"
			or attack_id == "c5"
			or attack_id == "air_c"
			or attack_id == "air_x"
			or attack_id == "x_chase"
		)
		var is_bagua_sweep: bool = (
			attack_id == "c1"
			or attack_id == "c4"
			or attack_id == "x1"
			or attack_id == "d_c"
			or attack_id == "d_x"
			or attack_id == "a_b_kaido_gust"
			or attack_id == "c_chase"
			or attack_id == "guard_counter"
		)
		var is_upper: bool = (
			attack_id == "x2"
			or attack_id == "cx_branch"
			or attack_id == "charge_break"
		)
		var is_roar: bool = (
			attack_id == "a_s_kaido_bolo"
			or attack_id == "z_kaido_flaming_dragon"
			or attack_id == "z_kaido_flame_dragon"
		)
		var is_twister: bool = (attack_id == "j_z_kaido_twister" or attack_id == "c3")

		if is_slam:
			haki_spin = 4.2
			if is_windup:
				root_pos = Vector3(0.0, lerpf(0.0, 0.18, p), -0.04)
				root_rot = Vector3(lerpf(-0.04, -0.14, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(-0.08, -0.28, p), lerpf(0.08, 0.24, p), 0.0)
				head_rot = Vector3(-0.22, 0.0, 0.0)
				r_target = Vector3(deg_to_rad(lerpf(-85.0, -148.0, p)), deg_to_rad(12.0), deg_to_rad(20.0))
				r_etarget = Vector3(deg_to_rad(92.0), 0.0, 0.0)
				kanabo_target = k_base + Vector3(deg_to_rad(-24.0), deg_to_rad(12.0), deg_to_rad(42.0))
				l_target = Vector3(deg_to_rad(-135.0), -0.15, -0.20)
				l_etarget = Vector3(deg_to_rad(85.0), 0.0, 0.0)
				tail_root_rot = Vector3(0.18, -0.22, 0.0)
				tail_wave_freq = 7.0
				tail_wave_amp = 0.16
				leg_mode = "brace"
			elif is_active:
				blend = clampf(dt * 28.0, 0.0, 1.0)
				root_pos = Vector3(0.0, lerpf(0.16, -0.02, p), lerpf(0.02, 0.24, p))
				root_rot = Vector3(lerpf(-0.10, 0.34, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(-0.22, 0.44, p), lerpf(0.20, -0.28, p), 0.0)
				head_rot = Vector3(lerpf(-0.18, 0.12, p), 0.0, 0.0)
				r_target = Vector3(lerpf(-2.45, -0.45, p), lerpf(0.20, -0.24, p), lerpf(0.32, -0.08, p))
				r_etarget = Vector3(lerpf(1.48, 0.92, p), 0.0, 0.0)
				kanabo_target = k_base + Vector3(lerpf(-0.35, 0.78, p), 0.0, lerpf(0.68, 0.42, p))
				l_target = Vector3(lerpf(-2.20, -0.40, p), 0.15, -0.24)
				l_etarget = Vector3(0.65, 0.0, 0.0)
				tail_root_rot = Vector3(lerpf(-0.10, 0.38, p), 0.18, 0.0)
				tail_wave_freq = 12.0
				tail_wave_amp = 0.26
				tail_pitch_bias = lerpf(0.08, 0.20, p)
				leg_mode = "slam_drop"
				haki_scale = 1.24 + sin(p * PI) * 0.12
			else:
				root_pos = Vector3(0.0, lerpf(-0.14, 0.0, p), lerpf(0.16, 0.0, p))
				upper_rot = Vector3(lerpf(0.26, 0.04, p), lerpf(-0.22, 0.08, p), 0.0)
				leg_mode = "brace"

		elif is_bagua_sweep:
			haki_spin = 4.0
			if is_windup:
				root_pos = Vector3(0.0, -0.06, -0.04)
				upper_rot = Vector3(-0.08, lerpf(0.25, 0.78, p), 0.0)
				head_rot = Vector3(-0.06, -0.32, 0.0)
				r_target = Vector3(deg_to_rad(-42.0), deg_to_rad(72.0), deg_to_rad(48.0))
				r_etarget = Vector3(deg_to_rad(32.0), deg_to_rad(18.0), 0.0)
				kanabo_target = k_base + Vector3(0.0, 0.0, deg_to_rad(-22.0))
				l_target = l_base + Vector3(-0.25, 0.28, 0.10)
				tail_root_rot = Vector3(0.0, -0.44, 0.0)
				tail_wave_freq = 8.0
				tail_yaw_bias = -0.18
				leg_mode = "lunge"
			elif is_active:
				blend = clampf(dt * 28.0, 0.0, 1.0)
				root_pos = Vector3(0.0, -0.06, lerpf(0.02, 0.24, p))
				root_rot = Vector3(0.18, 0.0, 0.0)
				upper_rot = Vector3(0.22, lerpf(0.72, -0.92, p), 0.0)
				head_rot = Vector3(-0.12, lerpf(-0.35, 0.45, p), 0.0)
				r_target = Vector3(lerpf(-0.74, -1.32, p), lerpf(0.95, -1.08, p), lerpf(0.68, -0.22, p))
				r_etarget = Vector3(lerpf(0.55, 1.08, p), lerpf(0.25, -0.42, p), 0.0)
				kanabo_target = k_base + Vector3(deg_to_rad(28.0), deg_to_rad(-18.0), deg_to_rad(-20.0))
				l_target = l_base + Vector3(0.28, -0.22, -0.20)
				tail_root_rot = Vector3(0.08, lerpf(-0.42, 0.78, p), 0.0)
				tail_wave_freq = 14.0
				tail_wave_amp = 0.28
				tail_yaw_bias = lerpf(-0.20, 0.28, p)
				leg_mode = "lunge"
				haki_scale = 1.24
			else:
				upper_rot = Vector3(lerpf(0.16, 0.04, p), lerpf(-0.68, 0.08, p), 0.0)
				leg_mode = "lunge"

		elif is_upper:
			haki_spin = 3.8
			if is_windup:
				root_pos = Vector3(0.0, lerpf(0.0, -0.02, p), -0.04)
				upper_rot = Vector3(0.28, lerpf(0.15, 0.52, p), 0.0)
				head_rot = Vector3(-0.16, -0.20, 0.0)
				r_target = Vector3(deg_to_rad(22.0), deg_to_rad(26.0), deg_to_rad(28.0))
				r_etarget = Vector3(deg_to_rad(40.0), 0.0, 0.0)
				l_target = l_base + Vector3(0.15, -0.15, -0.15)
				tail_root_rot = Vector3(-0.15, -0.35, 0.0)
				leg_mode = "crouch"
			elif is_active:
				blend = clampf(dt * 28.0, 0.0, 1.0)
				root_pos = Vector3(0.0, lerpf(-0.16, 0.24, p), lerpf(0.02, 0.18, p))
				root_rot = Vector3(lerpf(0.16, -0.18, p), 0.0, 0.0)
				upper_rot = Vector3(lerpf(0.24, -0.26, p), lerpf(0.48, -0.62, p), 0.0)
				head_rot = Vector3(-0.24, 0.18, 0.0)
				r_target = Vector3(lerpf(0.20, -2.25, p), lerpf(0.32, -0.22, p), lerpf(0.38, 0.10, p))
				r_etarget = Vector3(lerpf(0.60, 0.96, p), 0.0, 0.0)
				kanabo_target = k_base + Vector3(lerpf(0.24, -0.28, p), 0.0, deg_to_rad(20.0))
				l_target = Vector3(lerpf(-0.25, -1.92, p), 0.18, -0.18)
				l_etarget = Vector3(lerpf(0.25, 0.78, p), 0.0, 0.0)
				tail_root_rot = Vector3(0.25, 0.42, 0.0)
				tail_wave_freq = 12.0
				tail_wave_amp = 0.26
				leg_mode = "upper_drive"
				haki_scale = 1.22
			else:
				root_pos = Vector3(0.0, lerpf(0.16, 0.0, p), 0.04)
				leg_mode = "brace"

		elif is_roar:
			haki_spin = 4.4
			if is_windup:
				root_pos = Vector3(0.0, -0.06, -0.06)
				upper_rot = Vector3(-0.24, 0.0, 0.0)
				head_rot = Vector3(-0.30, 0.0, 0.0)
				r_target = Vector3(-0.35, 0.48, 0.48)
				l_target = Vector3(-0.35, -0.48, -0.48)
				tail_wave_freq = 10.0
				tail_wave_amp = 0.20
				leg_mode = "brace"
			elif is_active:
				root_pos = Vector3(0.0, -0.04, 0.20)
				root_rot = Vector3(0.14, 0.0, 0.0)
				upper_rot = Vector3(0.26, 0.0, 0.0)
				head_rot = Vector3(-0.36 + sin(t * 28.0) * 0.05, 0.0, sin(t * 32.0) * 0.04)
				r_target = Vector3(-0.32, 0.68, 0.62)
				r_etarget = Vector3(0.12, 0.25, 0.0)
				l_target = Vector3(-0.32, -0.68, -0.62)
				l_etarget = Vector3(0.12, -0.25, 0.0)
				tail_wave_freq = 15.0
				tail_wave_amp = 0.30
				leg_mode = "brace"
				haki_scale = 1.32
			else:
				upper_rot = Vector3(lerpf(0.18, 0.04, p), 0.0, 0.0)
				leg_mode = "brace"

		elif is_twister:
			haki_spin = 5.4
			if is_windup:
				upper_rot = Vector3(-0.08, lerpf(0.18, 0.68, p), 0.0)
				r_target = Vector3(-0.55, 0.55, 0.48)
				tail_root_rot = Vector3(0.0, -0.45, 0.0)
				leg_mode = "brace"
			elif is_active:
				keep_spin_angle = true
				root_pos = Vector3(0.0, 0.06 + sin(p * PI) * 0.12, 0.08)
				root_rot = Vector3(0.12, p * TAU * 2.0, 0.0)
				upper_rot = Vector3(0.14, -0.35, 0.0)
				head_rot = Vector3(-0.10, 0.20, 0.0)
				r_target = Vector3(-1.35, 0.10, 0.95)
				r_etarget = Vector3(1.22, 0.0, 0.0)
				kanabo_target = k_base + Vector3(0.25, 0.0, -0.45)
				l_target = Vector3(-1.15, -0.25, -0.85)
				l_etarget = Vector3(0.85, 0.0, 0.0)
				tail_root_rot = Vector3(0.12, 0.55, 0.0)
				tail_wave_freq = 20.0
				tail_wave_amp = 0.36
				tail_yaw_bias = 0.20
				leg_mode = "brace"
				haki_scale = 1.35
			else:
				leg_mode = "brace"

		else:
			# Left Scaled Claw Jab & Flurry (c2)
			var is_flurry: bool = (attack_id == "c2")
			haki_spin = 3.6
			if is_windup:
				root_pos = Vector3(0.0, -0.04, -0.04)
				upper_rot = Vector3(0.08, lerpf(-0.15, -0.58, p), 0.0)
				head_rot = Vector3(-0.04, 0.26, 0.0)
				l_target = Vector3(deg_to_rad(24.0), deg_to_rad(-18.0), deg_to_rad(-18.0))
				l_etarget = Vector3(deg_to_rad(-42.0), 0.0, 0.0)
				r_target = r_base + Vector3(0.28, 0.25, 0.15)
				tail_root_rot = Vector3(0.0, 0.35, 0.0)
				leg_mode = "lunge"
			elif is_active:
				blend = clampf(dt * 28.0, 0.0, 1.0)
				if is_flurry:
					var fl: float = sin(t * 36.0)
					root_pos = Vector3(0.0, -0.04, 0.18)
					root_rot = Vector3(0.16, 0.0, 0.0)
					upper_rot = Vector3(0.18, fl * 0.54, 0.0)
					head_rot = Vector3(-0.10, -fl * 0.24, 0.0)
					# Alternate left claw straight jab and right Kanabo strike
					l_target = Vector3(lerpf(0.15, deg_to_rad(-82.0), maxf(0.0, fl)), 0.16, -0.06)
					l_etarget = Vector3(lerpf(-0.35, deg_to_rad(80.0), maxf(0.0, fl)), 0.0, 0.0)
					r_target = Vector3(lerpf(-0.30, -1.25, maxf(0.0, -fl)), lerpf(0.45, -0.65, maxf(0.0, -fl)), 0.20)
					r_etarget = Vector3(lerpf(-0.20, 0.95, maxf(0.0, -fl)), 0.0, 0.0)
					tail_root_rot = Vector3(0.08, -fl * 0.45, 0.0)
					tail_wave_freq = 16.0
					tail_wave_amp = 0.30
				else:
					# Left clawed fist extends straight forward along +Z (-82 deg + 80 deg = -2 deg!)
					root_pos = Vector3(0.0, -0.04, lerpf(0.02, 0.22, p))
					root_rot = Vector3(0.18, 0.0, 0.0)
					upper_rot = Vector3(0.16, lerpf(-0.48, 0.72, p), 0.0)
					head_rot = Vector3(-0.10, lerpf(0.24, -0.32, p), 0.0)
					l_target = Vector3(lerpf(0.25, deg_to_rad(-82.0), p), lerpf(-0.20, 0.16, p), -0.06)
					l_etarget = Vector3(lerpf(-0.38, deg_to_rad(80.0), p), 0.0, 0.0)
					r_target = r_base + Vector3(0.32, 0.28, 0.16)
					tail_root_rot = Vector3(0.08, lerpf(0.32, -0.52, p), 0.0)
					tail_wave_freq = 12.0
					tail_wave_amp = 0.26
				leg_mode = "lunge"
				haki_scale = 1.18 + atk_prog * 0.08
			else:
				upper_rot = Vector3(lerpf(0.12, 0.04, p), lerpf(0.42, 0.08, p), 0.0)
				leg_mode = "lunge"

		if hit_t > 0.0:
			var ht: float = sin(t * 40.0) * 0.05
			head_rot.z += ht
			upper_rot.z += ht * 0.5

	elif state == 2 or state == 5: # DASH / CHASE_DASH: ferocious full-speed bull-charge sprint!
		blend = clampf(dt * 18.0, 0.0, 1.0)
		var ds: float = sin(t * 14.5)
		var dc: float = cos(t * 14.5)
		root_pos = Vector3(0.0, -0.05 + absf(dc) * 0.055, 0.06)
		root_rot = Vector3(0.26, 0.0, 0.0)
		pelvis_rot = Vector3(0.0, ds * 0.12, -ds * 0.08)
		upper_rot = Vector3(0.16, 0.24 - ds * 0.12, 0.0)
		head_rot = Vector3(-0.18, -0.14, 0.0)
		r_target = r_base + Vector3(deg_to_rad(38.0), deg_to_rad(22.0), deg_to_rad(14.0))
		r_etarget = r_ebase + Vector3(deg_to_rad(24.0), 0.0, 0.0)
		kanabo_target = k_base + Vector3(deg_to_rad(-18.0), 0.0, deg_to_rad(-16.0))
		l_target = l_base + Vector3(ds * 0.55 - 0.15, 0.0, -0.10)
		l_etarget = Vector3(-0.35, 0.0, 0.0)
		tail_root_rot = Vector3(-0.10, -ds * 0.14, 0.0)
		tail_wave_freq = 14.5
		tail_wave_amp = 0.26
		tail_pitch_bias = -0.06
		leg_mode = "dash"
		haki_spin = 3.2
		haki_scale = 1.14

	elif state == 8: # GUARD: massive shield wall with crossed Kanabo & forearm, knees bent low
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, -0.01, -0.04)
		root_rot = Vector3(-0.06, 0.0, 0.0)
		upper_rot = Vector3(0.14, 0.0, 0.0)
		head_rot = Vector3(0.12, 0.0, 0.0)
		# +Y/+Z on left (-X), -Y/-Z on right (+X) crosses arms squarely in front of chest!
		l_target = Vector3(-1.05, 0.72, 0.22)
		l_etarget = Vector3(-0.58, 0.34, 0.0)
		r_target = Vector3(-1.05, -0.72, -0.22)
		r_etarget = Vector3(-0.52, -0.36, 0.0)
		kanabo_target = k_base + Vector3(deg_to_rad(-18.0), deg_to_rad(25.0), deg_to_rad(32.0))
		tail_root_rot = Vector3(0.08, 0.28, 0.0)
		tail_wave_freq = 3.6
		tail_wave_amp = 0.06
		tail_yaw_bias = 0.14
		leg_mode = "guard"
		haki_spin = 2.0
		haki_scale = 0.96

	elif state == 11: # CHARGING: Conqueror's Haki power build-up
		blend = clampf(dt * 16.0, 0.0, 1.0)
		var vib: float = sin(t * 40.0) * 0.025
		root_pos = Vector3(vib, -0.02, 0.0)
		root_rot = Vector3(0.12, 0.0, vib * 0.8)
		upper_rot = Vector3(0.16, 0.52, 0.0)
		head_rot = Vector3(-0.18, -0.28, 0.0)
		r_target = r_base + Vector3(0.32, 0.36, 0.24)
		r_etarget = r_ebase + Vector3(0.24, 0.0, 0.0)
		l_target = l_base + Vector3(-0.45, 0.20, -0.24)
		l_etarget = Vector3(-0.52, 0.0, 0.0)
		tail_wave_freq = 18.0
		tail_wave_amp = 0.18
		leg_mode = "crouch"
		haki_spin = 3.8
		haki_scale = 1.24

	elif state == 15: # AIMING: focused predator target lock
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, -0.06 + breath * 0.02, 0.0)
		root_rot = Vector3(0.10, 0.0, 0.0)
		upper_rot = Vector3(0.08, -0.24, 0.0)
		head_rot = Vector3(-0.06, 0.24, 0.0)
		l_target = Vector3(deg_to_rad(-80.0), 0.12, 0.0)
		l_etarget = Vector3(deg_to_rad(78.0), 0.0, 0.0)
		r_target = r_base + Vector3(0.20, 0.22, 0.12)
		tail_wave_freq = 4.6
		tail_wave_amp = 0.14
		leg_mode = "brace"
		haki_spin = 2.2

	elif not on_floor: # JUMP / AIRBORNE: high-knee beast leap, Kanabo poised overhead
		blend = clampf(dt * 14.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.08, 0.0)
		root_rot = Vector3(0.12, 0.0, 0.0)
		upper_rot = Vector3(0.10, 0.18, 0.0)
		head_rot = Vector3(-0.12, -0.10, 0.0)
		r_target = Vector3(deg_to_rad(-124.0), deg_to_rad(14.0), deg_to_rad(28.0))
		r_etarget = Vector3(deg_to_rad(75.0), 0.0, 0.0)
		kanabo_target = k_base + Vector3(deg_to_rad(-18.0), 0.0, deg_to_rad(28.0))
		l_target = Vector3(-0.75, 0.15, -0.35)
		l_etarget = Vector3(-0.45, 0.0, 0.0)
		tail_wave_freq = 5.0
		tail_wave_amp = 0.22
		tail_pitch_bias = 0.06
		leg_mode = "airborne"
		haki_spin = 2.2
		haki_scale = 1.08

	elif state == 3: # BRAKE: leans back digging heels in
		blend = clampf(dt * 16.0, 0.0, 1.0)
		root_pos = Vector3(0.0, 0.0, -0.04)
		root_rot = Vector3(-0.28, 0.0, 0.0)
		upper_rot = Vector3(-0.14, 0.16, 0.0)
		head_rot = Vector3(0.18, 0.0, 0.0)
		l_target = Vector3(-0.68, -0.25, -0.38)
		l_etarget = Vector3(0.25, 0.0, 0.0)
		r_target = Vector3(-0.52, 0.28, 0.38)
		r_etarget = Vector3(0.18, 0.0, 0.0)
		tail_wave_freq = 5.5
		tail_wave_amp = 0.20
		leg_mode = "brake"
		haki_spin = 2.0

	elif state == 1: # MOVE: massive grounded juggernaut walk
		gait_freq = 9.2 * clampf(spd_ratio, 0.5, 1.3)
		var st: float = sin(t * gait_freq)
		var ct: float = cos(t * gait_freq)
		root_pos = Vector3(0.0, -0.03 + absf(ct) * 0.045, 0.0)
		root_rot = Vector3(0.11, 0.0, 0.0)
		pelvis_rot = Vector3(0.0, st * 0.08, -st * 0.07)
		upper_rot = Vector3(0.08, -st * 0.18, st * 0.04)
		head_rot = Vector3(-0.08, st * 0.10, 0.0)
		r_target = r_base + Vector3(-st * 0.34, 0.0, 0.06)
		r_etarget = r_ebase + Vector3(0.12 + st * 0.14, 0.0, 0.0)
		kanabo_target = k_base + Vector3(-st * 0.12, 0.0, 0.0)
		l_target = l_base + Vector3(st * 0.42, 0.0, -0.06)
		l_etarget = l_ebase + Vector3(-0.18 - maxf(0.0, -st) * 0.20, 0.0, 0.0)
		tail_root_rot = Vector3(0.0, -st * 0.14, 0.0)
		tail_wave_freq = gait_freq
		tail_wave_amp = 0.24
		tail_yaw_bias = -st * 0.06
		leg_mode = "move"
		haki_spin = 1.9

	# --- Apply Smooth Interpolations ---
	if is_instance_valid(body_root):
		body_root.position = body_root.position.lerp(root_pos, blend)
		if keep_spin_angle:
			body_root.rotation = body_root.rotation.lerp(root_rot, blend)
		else:
			body_root.rotation.y = wrapf(body_root.rotation.y, -PI, PI)
			body_root.rotation = body_root.rotation.lerp(root_rot, blend)
	if is_instance_valid(pelvis):
		pelvis.rotation = pelvis.rotation.lerp(pelvis_rot, blend)
	if is_instance_valid(upper):
		upper.rotation = upper.rotation.lerp(upper_rot, blend)
	if is_instance_valid(head):
		head.rotation = head.rotation.lerp(head_rot, blend)
	if is_instance_valid(r_arm):
		r_arm.rotation = r_arm.rotation.lerp(r_target, blend)
	if is_instance_valid(r_elbow):
		r_elbow.rotation = r_elbow.rotation.lerp(r_etarget, blend)
	if is_instance_valid(l_arm):
		l_arm.rotation = l_arm.rotation.lerp(l_target, blend)
	if is_instance_valid(l_elbow):
		l_elbow.rotation = l_elbow.rotation.lerp(l_etarget, blend)
	if is_instance_valid(kanabo):
		kanabo.rotation = kanabo.rotation.lerp(kanabo_target, blend)

	var legs: Array = anim_parts.get("legs", [])
	var knees: Array = anim_parts.get("knees", [])
	for i in mini(legs.size(), knees.size()):
		var ld: Dictionary = legs[i]
		var kd: Dictionary = knees[i]
		var l_node: Node3D = ld.get("node") as Node3D
		var k_node: Node3D = kd.get("node") as Node3D
		var side: float = float(ld.get("side", 1.0))
		var lt: Vector3 = ld.get("base", Vector3.ZERO)
		var kt: Vector3 = kd.get("base", Vector3.ZERO)
		if leg_mode == "move":
			var ph: float = sin(t * gait_freq) * side
			lt.x = -0.08 + ph * 0.48
			kt.x = clampf(0.24 + maxf(0.0, ph) * 0.46 + maxf(0.0, -ph) * 0.34, 0.15, 1.05)
		elif leg_mode == "dash":
			var ph: float = sin(t * 14.5) * side
			lt.x = -0.12 + ph * 0.65
			kt.x = clampf(0.34 + maxf(0.0, ph) * 0.65 + maxf(0.0, -ph) * 0.45, 0.24, 1.25)
		elif leg_mode == "guard":
			lt.x = -0.32
			kt.x = 0.55
		elif leg_mode == "crouch":
			lt.x = -0.45
			kt.x = 0.78
		elif leg_mode == "airborne":
			if side < 0.0:
				lt.x = -0.86
				kt.x = 1.12
			else:
				lt.x = 0.34
				kt.x = 0.56
		elif leg_mode == "brake":
			if side < 0.0:
				lt.x = -0.58
				kt.x = 0.62
			else:
				lt.x = 0.36
				kt.x = 0.44
		elif leg_mode == "lunge":
			if side < 0.0:
				lt.x = -0.46
				kt.x = 0.60
			else:
				lt.x = 0.38
				kt.x = 0.42
		elif leg_mode == "slam_drop":
			if side < 0.0:
				lt.x = lerpf(-0.25, -0.52, p)
				kt.x = lerpf(0.35, 0.88, p)
			else:
				lt.x = lerpf(0.15, 0.42, p)
				kt.x = lerpf(0.35, 0.72, p)
		elif leg_mode == "upper_drive":
			if side > 0.0:
				lt.x = lerpf(0.10, -0.95, p)
				kt.x = lerpf(0.65, 1.15, p)
			else:
				lt.x = 0.28
				kt.x = 0.24
		elif leg_mode == "brace":
			lt.x = -0.24
			kt.x = 0.44
		elif leg_mode == "stun":
			lt.x = -0.22 * side
			kt.x = 0.40
		elif leg_mode == "downed":
			lt.x = 0.05
			kt.x = 0.12
		if is_instance_valid(l_node):
			l_node.rotation = l_node.rotation.lerp(lt, blend)
		if is_instance_valid(k_node):
			k_node.rotation = k_node.rotation.lerp(kt, blend)

	var tail_root: Node3D = anim_parts.get("tail_whip_root") as Node3D
	if is_instance_valid(tail_root):
		tail_root.rotation = tail_root.rotation.lerp(tail_root_rot, blend)

	# State-driven propagating wave across all 8 dragon tail segments
	var tail_nodes: Array = anim_parts.get("tail_nodes", [])
	var tail_base_rots: Array = anim_parts.get("tail_base_rots", [])
	for si in mini(tail_nodes.size(), tail_base_rots.size()):
		var seg: Node3D = tail_nodes[si] as Node3D
		if is_instance_valid(seg):
			var br: Vector3 = tail_base_rots[si] as Vector3
			var wave_u: float = 0.55 + 0.65 * (float(si) / 7.0)
			var w_sin: float = sin(t * tail_wave_freq - float(si) * tail_phase_step)
			var w_cos: float = cos(t * tail_wave_freq - float(si) * tail_phase_step)
			var seg_target := Vector3(
				br.x + tail_pitch_bias + w_cos * tail_wave_amp * 0.35 * wave_u,
				br.y + tail_yaw_bias + w_sin * tail_wave_amp * wave_u,
				br.z + w_sin * tail_wave_amp * 0.20 * wave_u
			)
			seg.rotation = seg.rotation.lerp(seg_target, blend)

	var haki_orbit: Node3D = anim_parts.get("haki_orbit") as Node3D
	if is_instance_valid(haki_orbit):
		haki_orbit.rotation.y += dt * haki_spin
		haki_orbit.scale = haki_orbit.scale.lerp(Vector3.ONE * haki_scale, blend)
