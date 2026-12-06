extends RefCounted

# Sculpted, cel-shaded + ink-outlined 3D visuals for 5 One Piece Straw Hat / New World accessories:
# 1. FLAME_GAUNTLET (Portgas D. Ace)
# 2. RUBBER_FIST    (Monkey D. Luffy)
# 3. WIND_KATANA    (Roronoa Zoro — Santoryu 3-Sword Style)
# 4. OP_SHANKS      (Red-Haired Shanks)
# 5. OP_LAW         (Trafalgar Law)

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const CSD := preload("res://scripts/character_style_data.gd")


static func build(acc_id: int, color: Color, sockets: Dictionary) -> bool:
	var left_hand: Node3D = sockets.get("left_hand") as Node3D
	var right_hand: Node3D = sockets.get("right_hand") as Node3D
	var head: Node3D = sockets.get("head") as Node3D
	var back: Node3D = sockets.get("back") as Node3D
	var torso: Node3D = sockets.get("torso") as Node3D

	match acc_id:
		CSD.AccessoryId.FLAME_GAUNTLET:
			_build_ace(color, left_hand, right_hand, head, torso)
			return true
		CSD.AccessoryId.RUBBER_FIST:
			_build_luffy(color, left_hand, right_hand, head, back, torso)
			return true
		CSD.AccessoryId.WIND_KATANA:
			_build_zoro(color, left_hand, right_hand, head, torso)
			return true
		CSD.AccessoryId.OP_SHANKS:
			_build_shanks(color, right_hand, head, back)
			return true
		CSD.AccessoryId.OP_LAW:
			_build_law(color, left_hand, right_hand, head, back)
			return true
	return false


# =============================================================================
# 1. PORTGAS D. ACE — FLAME_GAUNTLET
# =============================================================================
static func _build_ace(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, torso: Node3D) -> void:
	var flame_core_col: Color = color.lerp(Color(0.95, 0.42, 0.08), 0.55)
	var hat_dark_mat: ShaderMaterial = MB.make_toon_mat(Color(0.58, 0.22, 0.06), Color(0.88, 0.50, 0.24), 0.30, 0.013)
	var black_hair_mat: ShaderMaterial = MB.make_toon_mat(Color(0.06, 0.06, 0.09), Color(0.24, 0.26, 0.34), 0.34, 0.014)
	var leather_mat: ShaderMaterial = MB.make_toon_mat(Color(0.20, 0.12, 0.09), Color(0.46, 0.30, 0.20), 0.30, 0.014)
	var brass_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.84, 0.66, 0.26), 0.85, 0.24, Color(-1.0, 0.0, 0.0), 0.0, 0.012)
	var silver_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.80, 0.84, 0.90), 0.86, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.010)
	var ink_mat: ShaderMaterial = MB.make_toon_mat(Color(0.06, 0.06, 0.09), Color(0.20, 0.22, 0.30), 0.15, 0.008)
	var coral_mat: ShaderMaterial = MB.make_toon_mat(Color(0.82, 0.18, 0.12), Color(0.96, 0.52, 0.36), 0.40, 0.013)
	var ace_sash_mat: ShaderMaterial = MB.make_toon_mat(Color(0.84, 0.38, 0.09), Color(0.98, 0.66, 0.30), 0.34, 0.013)

	# --- HEAD: Procedural Sculpted Cowboy Hat + Wavy Black Hair + Chin-Bead Cord ---
	if head != null:
		var hat_root := Node3D.new()
		hat_root.name = "AceCowboyHat"
		hat_root.position = Vector3(0.0, 0.396, -0.016)
		hat_root.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
		hat_root.scale = Vector3.ONE * 1.76
		head.add_child(hat_root)

		var brim_mesh: ArrayMesh = _build_sculpted_brim_mesh(0.125, 0.285, 0.015, 0.052, -0.022, 26)
		MB.add_mesh(hat_root, brim_mesh, ace_sash_mat)
		var crown_mesh: ArrayMesh = _build_cowboy_crown_mesh(0.138, 0.118, 0.132, 0.028, 22, 8)
		MB.add_mesh(hat_root, crown_mesh, ace_sash_mat, Vector3(0.0, 0.004, 0.0))
		MB.add_mesh(hat_root, MB.build_band_ring(0.140, 0.136, 0.032, 0.010, 22), coral_mat, Vector3(0.0, 0.020, 0.0))
		for b_side: float in [-1.0, 1.0]:
			MB.add_sphere(hat_root, 0.018, Vector3(b_side * 0.048, 0.024, 0.144), coral_mat, Vector3(1.0, 1.0, 0.45))
		# Red bead cord clasp & twin hanging tassels trailing cleanly behind hat
		MB.add_sphere(hat_root, 0.016, Vector3(0.0, 0.016, -0.145), coral_mat)
		for side in [-1.0, 1.0]:
			var hat_cord_pts := PackedVector3Array([
				Vector3(side * 0.010, 0.012, -0.145),
				Vector3(side * 0.026, -0.032, -0.178),
				Vector3(side * 0.038, -0.078, -0.192),
			])
			MB.add_mesh(hat_root, MB.build_lofted_tube(hat_cord_pts, PackedFloat32Array([0.006, 0.005, 0.004]), 6, true, true), hat_dark_mat)

		var hair_root := Node3D.new()
		hair_root.name = "AceWavyHair"
		head.add_child(hair_root)
		for side in [-1.0, 1.0]:
			var temple_lock: ArrayMesh = MB.build_curved_horn(0.18, 0.030, 0.005, side * 0.035, 0.025, 7, 8)
			MB.add_mesh(hair_root, temple_lock, black_hair_mat, Vector3(side * 0.156, 0.365, 0.048), Vector3(154.0, side * 12.0, side * 16.0))
			var back_wave: ArrayMesh = MB.build_curved_horn(0.24, 0.040, 0.007, side * 0.04, -0.08, 7, 8)
			MB.add_mesh(hair_root, back_wave, black_hair_mat, Vector3(side * 0.088, 0.340, -0.168), Vector3(-148.0, side * 10.0, side * 8.0))
		MB.add_mesh(hair_root, MB.build_curved_horn(0.25, 0.046, 0.007, -0.01, -0.09, 7, 8), black_hair_mat, Vector3(0.0, 0.345, -0.182), Vector3(-152.0, 0.0, 0.0))

	# --- TORSO: Fitted Coral Bead Necklace + Ace Cowboy Belt + "A" Buckle + Hip Sash/Pouch ---
	if torso != null:
		var neck_root := Node3D.new()
		neck_root.name = "AceBeadNecklace"
		torso.add_child(neck_root)

		var neck_beads: int = 16
		var cord_pts := PackedVector3Array()
		var cord_rads := PackedFloat32Array()
		for i in neck_beads:
			var ang: float = (float(i) / float(neck_beads)) * TAU
			var front_factor: float = maxf(0.0, sin(ang))
			var side_factor: float = absf(cos(ang))
			var rx: float = 0.128 + front_factor * 0.010
			var rz: float = (0.172 if sin(ang) >= 0.0 else 0.114)
			var ny: float = 0.482 - side_factor * 0.022 - front_factor * 0.072
			var pos := Vector3(cos(ang) * rx, ny, sin(ang) * rz - 0.004)
			cord_pts.append(pos)
			cord_rads.append(0.0055)
			var bead_r: float = 0.017 + front_factor * 0.006
			MB.add_sphere(neck_root, bead_r, pos, coral_mat)
		cord_pts.append(cord_pts[0])
		cord_rads.append(0.005)
		MB.add_mesh(neck_root, MB.build_lofted_tube(cord_pts, cord_rads, 6, false, false), ink_mat)

		var waist_belt := MB.build_curved_plate(0.152, 0.125, 355.0, 0.056, 0.014, 18, 2, 0.004)
		MB.add_mesh(torso, waist_belt, leather_mat, Vector3(0.0, 0.024, 0.0))
		MB.add_mesh(torso, MB.build_curved_plate(0.156, 0.129, 210.0, 0.036, 0.010, 14, 2, 0.004), ace_sash_mat, Vector3(0.0, 0.002, 0.0), Vector3(0.0, 125.0, 0.0))
		MB.add_sphere(torso, 0.030, Vector3(0.0, 0.024, 0.136), silver_mat, Vector3(1.15, 0.92, 0.42))
		MB.add_sphere(torso, 0.016, Vector3(0.0, 0.024, 0.144), coral_mat, Vector3(0.85, 0.85, 0.40))
		MB.add_capsule(torso, 0.032, 0.044, Vector3(0.158, 0.012, 0.020), leather_mat, Vector3(8.0, 0.0, 12.0))
		var sash_tail := PackedVector3Array([
			Vector3(-0.148, 0.010, 0.045),
			Vector3(-0.175, -0.095, 0.035),
			Vector3(-0.188, -0.205, 0.010),
		])
		MB.add_mesh(torso, MB.build_lofted_tube(sash_tail, PackedFloat32Array([0.024, 0.028, 0.012]), 7, true, true, Vector2(1.4, 0.4)), ace_sash_mat)

	# --- HANDS: Slim wrist bracers + Log Pose + sleek swirling Mera-Mera flame ribbons ---
	var flame_aura_mat: ShaderMaterial = MB.make_aura_mat(flame_core_col, Color(0.98, 0.78, 0.34), 0.68, 1.65, 2.5, 4.4)
	var flame_inner_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.98, 0.72, 0.22), 1.95, 0.84)
	var log_glass_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.46, 0.86, 0.96), 1.25, 0.82)

	var hands: Array[Node3D] = [left_hand, right_hand]
	for idx in 2:
		var hand: Node3D = hands[idx]
		if hand == null:
			continue
		var is_left: bool = (idx == 0)
		var side_sign: float = -1.0 if is_left else 1.0

		MB.add_cyl(hand, 0.048, 0.044, 0.102, Vector3(0.0, -0.102, -0.018), leather_mat, Vector3.ZERO, 14)
		MB.add_mesh(hand, MB.build_band_ring(0.048, 0.048, 0.015, 0.007, 14), brass_mat, Vector3(0.0, -0.056, -0.018))
		MB.add_mesh(hand, MB.build_band_ring(0.045, 0.045, 0.015, 0.007, 14), brass_mat, Vector3(0.0, -0.146, -0.018))

		if is_left:
			MB.add_cyl(hand, 0.022, 0.025, 0.016, Vector3(-0.054, -0.100, -0.018), brass_mat, Vector3(0.0, 0.0, 90.0), 12)
			MB.add_sphere(hand, 0.018, Vector3(-0.064, -0.100, -0.018), log_glass_mat)

		for r_idx in 2:
			var spiral_pts := PackedVector3Array()
			var spiral_rads := PackedFloat32Array()
			var phase: float = float(r_idx) * PI
			for k in 13:
				var u: float = float(k) / 12.0
				var ang: float = u * TAU * 1.15 * side_sign + phase
				var rad: float = lerpf(0.064, 0.052, u)
				spiral_pts.append(Vector3(cos(ang) * rad, lerpf(0.024, -0.145, u), sin(ang) * rad + 0.012))
				spiral_rads.append(maxf(0.004, 0.016 * sin(u * PI)))
			MB.add_mesh(hand, MB.build_lofted_tube(spiral_pts, spiral_rads, 6, true, true, Vector2(1.4, 0.45)), flame_aura_mat if r_idx == 0 else flame_inner_mat)
		MB.add_sphere(hand, 0.036, Vector3(0.0, 0.015, 0.038), flame_aura_mat, Vector3(1.1, 0.9, 0.85))


# =============================================================================
# 2. MONKEY D. LUFFY — RUBBER_FIST
# =============================================================================
static func _build_luffy(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, back: Node3D, torso: Node3D = null) -> void:
	var crimson_col: Color = color.lerp(Color(0.74, 0.10, 0.12), 0.68)
	var straw_mat: ShaderMaterial = MB.make_toon_mat(Color(0.88, 0.70, 0.24), Color(0.98, 0.88, 0.56), 0.34, 0.016)
	var red_cloth_mat: ShaderMaterial = MB.make_toon_mat(crimson_col, Color(0.92, 0.38, 0.34), 0.34, 0.015)
	var coat_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.68, 0.09, 0.11), Color(0.92, 0.36, 0.32), 0.34, 0.016)
	var sash_gold_mat: ShaderMaterial = MB.make_toon_mat(Color(0.88, 0.68, 0.16), Color(0.98, 0.88, 0.48), 0.38, 0.014)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.88, 0.70, 0.22), 0.82, 0.24, Color(-1.0, 0.0, 0.0), 0.0, 0.012)

	# --- HEAD: Procedural Sculpted Straw Hat + Jagged Black Anime Hair Spikes ---
	if head != null:
		var hat_root := Node3D.new()
		hat_root.name = "LuffyStrawHat"
		hat_root.position = Vector3(0.0, 0.458, -0.018)
		hat_root.rotation_degrees = Vector3(-11.0, 0.0, 0.0)
		head.add_child(hat_root)

		var brim_mesh: ArrayMesh = _build_sculpted_brim_mesh(0.24, 0.54, 0.024, -0.062, -0.062, 28)
		MB.add_mesh(hat_root, brim_mesh, straw_mat)
		var dome_mesh: ArrayMesh = _build_hat_dome_mesh(0.28, 0.29, 0.22, 22, 9, 0.03)
		MB.add_mesh(hat_root, dome_mesh, straw_mat, Vector3(0.0, 0.005, 0.0))
		var ribbon_mesh: ArrayMesh = MB.build_band_ring(0.27, 0.28, 0.078, 0.018, 24)
		MB.add_mesh(hat_root, ribbon_mesh, red_cloth_mat, Vector3(0.0, 0.042, 0.0))

		var elastic_hair_mat: ShaderMaterial = MB.make_toon_mat(Color(0.06, 0.06, 0.09), Color(0.22, 0.26, 0.38), 0.32, 0.013)
		var elastic_hair_specs: Array = [
			{"pos": Vector3(-0.110, -0.054, 0.160), "rot": Vector3(114.0, -18.0, -24.0), "len": 0.100, "r": 0.030, "cx": -0.02, "cz": 0.01},
			{"pos": Vector3(-0.040, -0.050, 0.184), "rot": Vector3(112.0, -8.0, -12.0), "len": 0.095, "r": 0.028, "cx": -0.01, "cz": 0.01},
			{"pos": Vector3(0.040, -0.050, 0.184), "rot": Vector3(112.0, 8.0, 12.0), "len": 0.095, "r": 0.028, "cx": 0.01, "cz": 0.01},
			{"pos": Vector3(0.110, -0.054, 0.160), "rot": Vector3(114.0, 18.0, 24.0), "len": 0.100, "r": 0.030, "cx": 0.02, "cz": 0.01},
			{"pos": Vector3(-0.150, -0.072, 0.055), "rot": Vector3(132.0, -40.0, -22.0), "len": 0.120, "r": 0.032, "cx": -0.02, "cz": 0.01},
			{"pos": Vector3(0.150, -0.072, 0.055), "rot": Vector3(132.0, 40.0, 22.0), "len": 0.120, "r": 0.032, "cx": 0.02, "cz": 0.01},
			{"pos": Vector3(0.0, -0.130, -0.180), "rot": Vector3(-136.0, 0.0, 0.0), "len": 0.170, "r": 0.044, "cx": 0.0, "cz": -0.04},
		]
		for sp: Dictionary in elastic_hair_specs:
			var sm: ArrayMesh = MB.build_curved_horn(float(sp["len"]), float(sp["r"]), 0.006, float(sp["cx"]), float(sp["cz"]), 6, 8)
			MB.add_mesh(hat_root, sm, elastic_hair_mat, sp["pos"] as Vector3, sp["rot"] as Vector3)

	# --- TORSO: Iconic Golden-Yellow Pleated Waist Sash (Obi) + Captain Chest Detail ---
	if torso != null:
		var obi_plate: ArrayMesh = MB.build_curved_plate(0.152, 0.126, 355.0, 0.112, 0.016, 18, 3, 0.006)
		MB.add_mesh(torso, obi_plate, sash_gold_mat, Vector3(0.0, 0.020, 0.0))
		MB.add_mesh(torso, MB.build_curved_plate(0.158, 0.132, 355.0, 0.028, 0.010, 18, 2, 0.003), coat_red_mat, Vector3(0.0, 0.068, 0.0))
		# Clean crimson tunic neckline + center placket trim so vest looks crisp above golden obi
		MB.add_mesh(torso, MB.build_band_ring(0.112, 0.112, 0.028, 0.012, 16), coat_red_mat, Vector3(0.0, 0.462, -0.004), Vector3(10.0, 0.0, 0.0), Vector3(1.02, 1.0, 1.06))
		var placket_pts := PackedVector3Array([
			Vector3(0.0, 0.455, 0.124),
			Vector3(0.0, 0.320, 0.158),
			Vector3(0.0, 0.175, 0.162),
			Vector3(0.0, 0.068, 0.146),
		])
		MB.add_mesh(torso, MB.build_lofted_tube(placket_pts, PackedFloat32Array([0.018, 0.022, 0.022, 0.018]), 7, true, true, Vector2(1.45, 0.34)), coat_red_mat)
		for side in [-1.0, 1.0]:
			var lapel_pts := PackedVector3Array([
				Vector3(side * 0.095, 0.445, 0.118),
				Vector3(side * 0.072, 0.325, 0.155),
				Vector3(side * 0.044, 0.185, 0.159),
				Vector3(side * 0.032, 0.075, 0.146),
			])
			MB.add_mesh(torso, MB.build_lofted_tube(lapel_pts, PackedFloat32Array([0.014, 0.016, 0.016, 0.013]), 7, true, true, Vector2(1.4, 0.40)), red_cloth_mat)
		for b_i in 3:
			MB.add_sphere(torso, 0.014, Vector3(0.020, 0.138 + float(b_i) * 0.088, 0.166), gold_mat, Vector3(1.0, 1.0, 0.52))

	# --- HANDS: Calm Deep-Obsidian Busoshoku Haki Fists + Slim Crimson Cuffs ---
	var haki_obsidian_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.08, 0.05, 0.10), 0.78, 0.22, Color(0.64, 0.10, 0.18), 0.34, 0.014
	)
	var haki_rim_aura: ShaderMaterial = MB.make_aura_mat(
		Color(0.78, 0.10, 0.18), Color(0.96, 0.40, 0.42), 0.62, 1.65, 2.2, 4.0
	)

	var hands: Array[Node3D] = [left_hand, right_hand]
	for idx in 2:
		var hand: Node3D = hands[idx]
		if hand == null:
			continue
		var side_sign: float = -1.0 if idx == 0 else 1.0

		var h_palm := BoxMesh.new()
		h_palm.size = Vector3(0.098, 0.088, 0.076)
		MB.add_mesh(hand, h_palm, haki_obsidian_mat, Vector3(0.0, 0.004, 0.008))
		for k in 4:
			var kx: float = lerpf(-0.034, 0.034, float(k) / 3.0)
			MB.add_capsule(hand, 0.014, 0.054, Vector3(kx, 0.042, 0.018), haki_obsidian_mat, Vector3(72.0, 0.0, 0.0))
			MB.add_sphere(hand, 0.016, Vector3(kx, 0.020, 0.040), haki_obsidian_mat)
		MB.add_capsule(hand, 0.016, 0.056, Vector3(-side_sign * 0.044, 0.026, 0.036), haki_obsidian_mat, Vector3(16.0, 0.0, -side_sign * 72.0))

		MB.add_cyl(hand, 0.058, 0.064, 0.108, Vector3(0.0, -0.088, -0.018), haki_obsidian_mat, Vector3.ZERO, 16)
		MB.add_cyl(hand, 0.064, 0.076, 0.044, Vector3(0.0, -0.142, -0.018), red_cloth_mat, Vector3.ZERO, 18)
		MB.add_mesh(hand, MB.build_band_ring(0.064, 0.064, 0.016, 0.010, 18), gold_mat, Vector3(0.0, -0.118, -0.018))

		var h_pts := PackedVector3Array()
		var h_rads := PackedFloat32Array()
		for k in 12:
			var u: float = float(k) / 11.0
			var ang: float = u * TAU * 1.25 * side_sign
			var rad: float = lerpf(0.068, 0.058, u)
			h_pts.append(Vector3(cos(ang) * rad, lerpf(0.025, -0.135, u), sin(ang) * rad))
			h_rads.append(maxf(0.004, 0.014 * sin(u * PI)))
		MB.add_mesh(hand, MB.build_lofted_tube(h_pts, h_rads, 6, true, true, Vector2(1.4, 0.45)), haki_rim_aura)

	# --- BACK: Sleek Billowing Onigashima Pirate Captain Coat (Natural Draped Sleeves!) ---
	if back != null:
		var coat_root := Node3D.new()
		coat_root.name = "LuffyCaptainCoat"
		back.add_child(coat_root)

		var cape_mesh: ArrayMesh = MB.build_curved_cape(0.56, 1.06, 1.08, 0.22, -0.36, 10, 8, 0.028)
		MB.add_mesh(coat_root, cape_mesh, coat_red_mat, Vector3(0.0, -0.12, -0.012))

		var collar_mesh: ArrayMesh = _build_open_collar_mesh(0.170, 0.215, 0.115, 0.020, 210.0, 16)
		MB.add_mesh(coat_root, collar_mesh, coat_red_mat, Vector3(0.0, 0.140, 0.135), Vector3(-6.0, 0.0, 0.0))

		for side in [-1.0, 1.0]:
			var ep := MB.add_capsule(
				coat_root, 0.032, 0.105,
				Vector3(side * 0.255, 0.148, 0.055), gold_mat,
				Vector3(0.0, 0.0, side * 78.0)
			)
			ep.scale = Vector3(1.0, 1.0, 0.64)
			var sleeve_pts := PackedVector3Array([
				Vector3(side * 0.255, 0.118, 0.005),
				Vector3(side * 0.285, -0.065, -0.105),
				Vector3(side * 0.305, -0.265, -0.205),
				Vector3(side * 0.315, -0.445, -0.285),
			])
			var sleeve_rads := PackedFloat32Array([0.060, 0.056, 0.058, 0.064])
			MB.add_mesh(coat_root, MB.build_lofted_tube(sleeve_pts, sleeve_rads, 10, true, true, Vector2(1.18, 0.50)), coat_red_mat)
			MB.add_mesh(
				coat_root,
				MB.build_band_ring(0.062, 0.062, 0.038, 0.011, 16),
				gold_mat,
				Vector3(side * 0.312, -0.432, -0.280),
				Vector3(-28.0, 0.0, side * 8.0),
				Vector3(1.15, 1.0, 0.52)
			)


# =============================================================================
# 3. RORONOA ZORO — WIND_KATANA (Santoryu / 3-Sword Style)
# =============================================================================
static func _build_zoro(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, torso: Node3D) -> void:
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.88, 0.70, 0.22), 0.86, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.011)
	var lilac_mat: ShaderMaterial = MB.make_toon_mat(Color(0.48, 0.28, 0.70), Color(0.76, 0.60, 0.92), 0.36, 0.013)
	var kitetsu_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.68, 0.12, 0.14), Color(0.92, 0.42, 0.40), 0.34, 0.013)
	var white_wrap_mat: ShaderMaterial = MB.make_toon_mat(Color(0.92, 0.93, 0.96), Color(0.84, 0.90, 0.96), 0.30, 0.013)
	var bandana_mat: ShaderMaterial = MB.make_toon_mat(Color(0.08, 0.22, 0.13), Color(0.24, 0.52, 0.32), 0.34, 0.015)

	var enma_gleam: Color = color.lerp(Color(0.42, 0.16, 0.76), 0.55)
	var enma_blade_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.86, 0.92, 0.96), 0.90, 0.16, enma_gleam, 0.34, 0.011
	)
	var enma_aura_mat: ShaderMaterial = MB.make_aura_mat(
		Color(0.50, 0.18, 0.84), Color(0.26, 0.86, 0.56), 0.34, 1.45, 2.0, 3.8
	)
	var kitetsu_blade_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.84, 0.88, 0.92), 0.90, 0.18, Color(0.62, 0.10, 0.16), 0.20, 0.011
	)
	var wado_blade_mat: StandardMaterial3D = MB.make_metal_mat(
		Color(0.92, 0.94, 0.98), 0.92, 0.14, Color(0.68, 0.84, 0.96), 0.14, 0.011
	)

	# --- RIGHT HAND: Procedural Curved Katana + Aligned Aura Blade Ribbon ---
	if right_hand != null:
		var enma := Node3D.new()
		enma.name = "ZoroEnma"
		right_hand.add_child(enma)

		MB.add_cyl(enma, 0.020, 0.019, 0.32, Vector3(0.0, 0.0, -0.10), lilac_mat, Vector3(90.0, -6.0, 0.0), 10)
		MB.add_cyl(enma, 0.062, 0.062, 0.018, Vector3(0.0, 0.0, 0.058), gold_mat, Vector3(90.0, -6.0, 0.0), 14)
		MB.add_mesh(enma, MB.build_blade_mesh(1.56, 0.082, 0.022, 0.08, 12, false), enma_blade_mat, Vector3(0.0, 0.0, 0.065), Vector3(0.0, -6.0, 0.0))
		MB.add_mesh(enma, MB.build_blade_mesh(1.04, 0.036, 0.008, 0.04, 8, false), enma_aura_mat, Vector3(0.0, 0.0, 0.18), Vector3(0.0, -6.0, 0.0))

	# --- LEFT HAND: Procedural Curved Katana ---
	if left_hand != null:
		var kitetsu := Node3D.new()
		kitetsu.name = "ZoroSandaiKitetsu"
		left_hand.add_child(kitetsu)

		MB.add_cyl(kitetsu, 0.020, 0.019, 0.32, Vector3(0.0, 0.0, -0.10), kitetsu_red_mat, Vector3(90.0, 10.0, 0.0), 10)
		MB.add_cyl(kitetsu, 0.062, 0.062, 0.018, Vector3(0.0, 0.0, 0.058), gold_mat, Vector3(90.0, 10.0, 0.0), 14)
		MB.add_mesh(kitetsu, MB.build_blade_mesh(1.56, 0.082, 0.022, 0.08, 12, false), kitetsu_blade_mat, Vector3(0.0, 0.0, 0.065), Vector3(0.0, 10.0, 0.0))

	# --- HEAD: Full Skull-Covering Emerald Moss Hair (ZERO Bald Back/Top!) + Bandana + Wado ---
	if head != null:
		var hair_root := Node3D.new()
		hair_root.name = "ZoroBandana"
		head.add_child(hair_root)

		var ronin_hair_mat: ShaderMaterial = MB.make_toon_mat(
			Color(0.14, 0.44, 0.22), Color(0.36, 0.78, 0.46), 0.38, 0.015
		)
		MB.add_sphere(hair_root, 0.194, Vector3(0.0, 0.398, -0.022), ronin_hair_mat, Vector3(1.04, 0.90, 1.15))
		MB.add_sphere(hair_root, 0.182, Vector3(0.0, 0.305, -0.092), ronin_hair_mat, Vector3(1.02, 1.02, 0.98))
		MB.add_sphere(hair_root, 0.146, Vector3(0.0, 0.215, -0.118), ronin_hair_mat, Vector3(0.96, 0.85, 0.86))
		var ronin_spikes: Array = [
			{"pos": Vector3(0.0, 0.505, -0.015), "rot": Vector3(-18.0, 0.0, 0.0), "len": 0.13, "r": 0.048, "cx": 0.0, "cz": -0.04},
			{"pos": Vector3(-0.078, 0.488, 0.020), "rot": Vector3(8.0, -14.0, 34.0), "len": 0.125, "r": 0.044, "cx": -0.03, "cz": -0.03},
			{"pos": Vector3(0.078, 0.488, 0.020), "rot": Vector3(8.0, 14.0, -34.0), "len": 0.125, "r": 0.044, "cx": 0.03, "cz": -0.03},
			{"pos": Vector3(-0.135, 0.452, -0.010), "rot": Vector3(4.0, -24.0, 56.0), "len": 0.13, "r": 0.040, "cx": -0.04, "cz": -0.03},
			{"pos": Vector3(0.135, 0.452, -0.010), "rot": Vector3(4.0, 24.0, -56.0), "len": 0.13, "r": 0.040, "cx": 0.04, "cz": -0.03},
			{"pos": Vector3(-0.068, 0.452, 0.130), "rot": Vector3(86.0, -10.0, 12.0), "len": 0.115, "r": 0.032, "cx": -0.015, "cz": 0.015},
			{"pos": Vector3(0.005, 0.458, 0.138), "rot": Vector3(88.0, 2.0, -3.0), "len": 0.12, "r": 0.034, "cx": 0.01, "cz": 0.015},
			{"pos": Vector3(0.072, 0.452, 0.128), "rot": Vector3(86.0, 12.0, -14.0), "len": 0.115, "r": 0.032, "cx": 0.015, "cz": 0.015},
			{"pos": Vector3(-0.158, 0.375, 0.055), "rot": Vector3(152.0, -14.0, -16.0), "len": 0.14, "r": 0.032, "cx": -0.01, "cz": 0.01},
			{"pos": Vector3(0.158, 0.375, 0.055), "rot": Vector3(152.0, 14.0, 16.0), "len": 0.14, "r": 0.032, "cx": 0.01, "cz": 0.01},
			{"pos": Vector3(0.0, 0.478, -0.118), "rot": Vector3(-44.0, 0.0, 0.0), "len": 0.19, "r": 0.048, "cx": 0.0, "cz": -0.06},
			{"pos": Vector3(-0.095, 0.445, -0.125), "rot": Vector3(-50.0, -20.0, 28.0), "len": 0.18, "r": 0.042, "cx": -0.03, "cz": -0.05},
			{"pos": Vector3(0.095, 0.445, -0.125), "rot": Vector3(-50.0, 20.0, -28.0), "len": 0.18, "r": 0.042, "cx": 0.03, "cz": -0.05},
			{"pos": Vector3(-0.065, 0.310, -0.188), "rot": Vector3(-118.0, -14.0, 12.0), "len": 0.17, "r": 0.038, "cx": -0.015, "cz": -0.03},
			{"pos": Vector3(0.065, 0.310, -0.188), "rot": Vector3(-118.0, 14.0, -12.0), "len": 0.17, "r": 0.038, "cx": 0.015, "cz": -0.03},
			{"pos": Vector3(0.0, 0.285, -0.198), "rot": Vector3(-124.0, 0.0, 0.0), "len": 0.18, "r": 0.042, "cx": 0.0, "cz": -0.04},
		]
		for zsp: Dictionary in ronin_spikes:
			var zm: ArrayMesh = MB.build_curved_horn(float(zsp["len"]) * 1.15, float(zsp["r"]) * 0.92, 0.0035, float(zsp["cx"]), float(zsp["cz"]), 7, 8)
			MB.add_mesh(hair_root, zm, ronin_hair_mat, zsp["pos"] as Vector3, zsp["rot"] as Vector3)

		MB.add_mesh(
			hair_root,
			MB.build_band_ring(0.206, 0.200, 0.048, 0.012, 24),
			bandana_mat,
			Vector3(0.0, 0.414, -0.012),
			Vector3(-8.0, 0.0, 0.0),
			Vector3(0.94, 1.0, 1.14)
		)
		MB.add_sphere(hair_root, 0.034, Vector3(0.0, 0.418, -0.238), bandana_mat)
		for side in [-1.0, 1.0]:
			var tail_pts := PackedVector3Array([
				Vector3(side * 0.014, 0.412, -0.242),
				Vector3(side * 0.072, 0.372, -0.345),
				Vector3(side * 0.135, 0.295, -0.455),
				Vector3(side * 0.180, 0.215, -0.550),
			])
			var tail_rads := PackedFloat32Array([0.024, 0.034, 0.028, 0.008])
			MB.add_mesh(
				hair_root,
				MB.build_lofted_tube(tail_pts, tail_rads, 8, true, true, Vector2(1.45, 0.42)),
				bandana_mat
			)

		var wado := Node3D.new()
		wado.name = "ZoroWadoIchimonji"
		wado.position = Vector3(-0.042, 0.172, 0.224)
		wado.rotation_degrees = Vector3(0.0, 16.0, -88.0)
		wado.scale = Vector3.ONE * 0.96
		head.add_child(wado)

		MB.add_cyl(wado, 0.020, 0.019, 0.30, Vector3(0.0, 0.0, -0.02), white_wrap_mat, Vector3(90.0, 0.0, 0.0), 10)
		MB.add_cyl(wado, 0.060, 0.060, 0.018, Vector3(0.0, 0.0, 0.140), gold_mat, Vector3(90.0, 0.0, 0.0), 14)
		MB.add_mesh(wado, MB.build_blade_mesh(1.65, 0.082, 0.022, 0.09, 12, false), wado_blade_mat, Vector3(0.0, 0.0, 0.148))

	# --- TORSO: Snug Ribbed Haramaki Waist Sash + Wano Yukata Collar + 3 Scabbards at Left Hip (+X) ---
	if torso != null:
		var hip_root := Node3D.new()
		hip_root.name = "ZoroScabbards"
		torso.add_child(hip_root)

		var yukata_mat: ShaderMaterial = MB.make_toon_mat(Color(0.10, 0.28, 0.16), Color(0.28, 0.54, 0.34), 0.30, 0.014)
		var collar_trim_mat: ShaderMaterial = MB.make_toon_mat(Color(0.05, 0.12, 0.08), Color(0.16, 0.30, 0.20), 0.24, 0.010)
		var neck_skin_mat: ShaderMaterial = MB.make_toon_mat(Color(0.84, 0.66, 0.54), Color(0.95, 0.78, 0.67), 0.10, 0.0)
		var neck_v := PackedVector3Array([
			Vector3(0.0, 0.472, 0.116),
			Vector3(0.0, 0.392, 0.150),
			Vector3(0.0, 0.305, 0.158),
		])
		MB.add_mesh(hip_root, MB.build_lofted_tube(neck_v, PackedFloat32Array([0.042, 0.026, 0.008]), 6, true, true, Vector2(1.25, 0.26)), neck_skin_mat)
		for side in [-1.0, 1.0]:
			var lapel_pts := PackedVector3Array([
				Vector3(side * 0.098, 0.460, 0.112),
				Vector3(side * 0.064, 0.362, 0.156),
				Vector3(0.0, 0.275, 0.166),
			])
			MB.add_mesh(hip_root, MB.build_lofted_tube(lapel_pts, PackedFloat32Array([0.018, 0.021, 0.016]), 7, true, true, Vector2(1.75, 0.34)), yukata_mat)
		var overlap_seam := PackedVector3Array([
			Vector3(0.0, 0.275, 0.166),
			Vector3(0.012, 0.180, 0.164),
			Vector3(0.018, 0.088, 0.148),
		])
		MB.add_mesh(hip_root, MB.build_lofted_tube(overlap_seam, PackedFloat32Array([0.016, 0.016, 0.013]), 7, true, true, Vector2(1.5, 0.35)), collar_trim_mat)

		var haramaki_mat: ShaderMaterial = MB.make_toon_mat(Color(0.22, 0.42, 0.24), Color(0.46, 0.68, 0.44), 0.30, 0.014)
		MB.add_mesh(hip_root, MB.build_curved_plate(0.152, 0.126, 355.0, 0.118, 0.014, 18, 3, 0.004), haramaki_mat, Vector3(0.0, 0.024, 0.0))
		MB.add_mesh(hip_root, MB.build_curved_plate(0.158, 0.132, 355.0, 0.028, 0.010, 18, 2, 0.003), kitetsu_red_mat, Vector3(0.0, 0.016, 0.0))

		var saya_mats: Array[Material] = [white_wrap_mat, kitetsu_red_mat, lilac_mat]
		for s_idx in 3:
			var scabbard := Node3D.new()
			scabbard.position = Vector3(0.164 + float(s_idx) * 0.014, 0.068 - float(s_idx) * 0.044, -0.010)
			scabbard.rotation_degrees = Vector3(-18.0 - float(s_idx) * 5.0, 16.0 + float(s_idx) * 3.0, 0.0)
			hip_root.add_child(scabbard)

			var saya_pts := PackedVector3Array([
				Vector3(0.0, 0.0, 0.16),
				Vector3(0.0, -0.008, -0.14),
				Vector3(0.0, -0.028, -0.48),
				Vector3(0.0, -0.060, -0.82),
			])
			var saya_rads := PackedFloat32Array([0.028, 0.026, 0.024, 0.020])
			MB.add_mesh(
				scabbard,
				MB.build_lofted_tube(saya_pts, saya_rads, 10, true, true, Vector2(0.58, 1.0)),
				saya_mats[s_idx]
			)
			MB.add_cyl(scabbard, 0.027, 0.027, 0.032, Vector3(0.0, 0.0, 0.155), gold_mat, Vector3(90.0, 0.0, 0.0), 10)
			MB.add_cyl(scabbard, 0.021, 0.019, 0.038, Vector3(0.0, -0.060, -0.82), gold_mat, Vector3(90.0, 0.0, 0.0), 10)


# =============================================================================
# 4. RED-HAIRED SHANKS — OP_SHANKS
# =============================================================================
static func _build_shanks(color: Color, right_hand: Node3D, head: Node3D, back: Node3D) -> void:
	var haki_crimson: Color = color.lerp(Color(0.88, 0.08, 0.16), 0.65)
	var gold_mat: StandardMaterial3D = MB.make_metal_mat(Color(0.96, 0.78, 0.24), 0.90, 0.18, Color(-1.0, 0.0, 0.0), 0.0, 0.012)
	var hair_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.78, 0.11, 0.14), Color(1.0, 0.46, 0.40), 0.38, 0.015)
	var cloak_black_mat: ShaderMaterial = MB.make_toon_mat(Color(0.09, 0.09, 0.12), Color(0.36, 0.32, 0.44), 0.32, 0.017)
	var lining_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.72, 0.09, 0.14), Color(0.98, 0.38, 0.36), 0.34, 0.012)

	# --- RIGHT HAND: Procedural Curved Sabre + subtle Crimson Energy Coil ---
	if right_hand != null:
		var gryphon := Node3D.new()
		gryphon.name = "ShanksGryphon"
		right_hand.add_child(gryphon)

		var haki_edge_mat: ShaderMaterial = MB.make_aura_mat(
			haki_crimson, Color(1.0, 0.46, 0.40), 0.34, 1.60, 2.2, 4.0
		)
		var saber_blade_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.90, 0.92, 0.96), 0.92, 0.15, haki_crimson, 0.20, 0.011
		)
		MB.add_cyl(gryphon, 0.020, 0.018, 0.30, Vector3(0.0, 0.0, -0.09), cloak_black_mat, Vector3(90.0, 0.0, 0.0), 10)
		MB.add_cyl(gryphon, 0.068, 0.064, 0.020, Vector3(0.0, 0.0, 0.062), gold_mat, Vector3(90.0, 0.0, 0.0), 14)
		MB.add_torus(gryphon, 0.052, 0.064, Vector3(0.0, -0.042, -0.045), gold_mat, Vector3(0.0, 90.0, 0.0))
		MB.add_mesh(gryphon, MB.build_blade_mesh(1.42, 0.082, 0.022, 0.065, 10, false), saber_blade_mat, Vector3(0.0, 0.0, 0.072))

		# Subtle crimson Conqueror's Haki tendril coiling near the blade root
		var coil_pts := PackedVector3Array()
		var coil_rads := PackedFloat32Array()
		for k in 11:
			var t: float = float(k) / 10.0
			var ang: float = t * TAU * 1.4
			var rad: float = lerpf(0.056, 0.022, t)
			coil_pts.append(Vector3(cos(ang) * rad, sin(ang) * rad + 0.03 * t * t, 0.16 + t * 0.86))
			coil_rads.append(lerpf(0.011, 0.003, t))
		MB.add_mesh(gryphon, MB.build_lofted_tube(coil_pts, coil_rads, 6, true, true), haki_edge_mat)

	# --- HEAD: Lush matte crimson Emperor hair (zero white bullseye bald spot, zero devil horns!) ---
	if head != null:
		var hair_root := Node3D.new()
		hair_root.name = "ShanksCrimsonHair"
		head.add_child(hair_root)

		var shanks_hair_mat: ShaderMaterial = MB.make_toon_mat(Color(0.64, 0.08, 0.10), Color(0.82, 0.22, 0.22), 0.04, 0.014)
		shanks_hair_mat.set_shader_parameter("specular_strength", 0.0)
		shanks_hair_mat.set_shader_parameter("rim_strength", 0.05)
		shanks_hair_mat.set_shader_parameter("material_surface_type", 0.0)
		shanks_hair_mat.set_shader_parameter("hair_angel_ring_strength", 0.0)
		shanks_hair_mat.set_shader_parameter("gradient_strength", 0.06)

		# Smooth single-volume full skull & nape hair coverage (slightly taller so Mannequin scalp NEVER pokes through!)
		MB.add_sphere(hair_root, 0.214, Vector3(0.0, 0.402, -0.020), shanks_hair_mat, Vector3(1.07, 0.94, 1.16))
		MB.add_sphere(hair_root, 0.188, Vector3(0.0, 0.308, -0.092), shanks_hair_mat, Vector3(1.04, 1.00, 1.02))

		# Center-parted windswept crimson side bangs framing temples clear of eyes & 3 scars
		for side in [-1.0, 1.0]:
			var inner_bang: ArrayMesh = MB.build_curved_horn(0.15, 0.036, 0.006, side * 0.08, 0.03, 7, 8)
			MB.add_mesh(hair_root, inner_bang, shanks_hair_mat, Vector3(side * 0.042, 0.468, 0.152), Vector3(134.0, side * 16.0, side * 22.0))

			var outer_bang: ArrayMesh = MB.build_curved_horn(0.20, 0.042, 0.007, side * 0.08, 0.02, 7, 8)
			MB.add_mesh(hair_root, outer_bang, shanks_hair_mat, Vector3(side * 0.125, 0.450, 0.122), Vector3(142.0, side * 24.0, side * 26.0))

			var cheek_lock: ArrayMesh = MB.build_curved_horn(0.22, 0.040, 0.007, side * 0.05, -0.04, 7, 8)
			MB.add_mesh(hair_root, cheek_lock, shanks_hair_mat, Vector3(side * 0.172, 0.402, 0.035), Vector3(154.0, side * 16.0, side * 18.0))

			# Swept-back flowing Emperor locks hugging nape & shoulders (laid back flat — NO upright devil horns!)
			var sweep_lock: ArrayMesh = MB.build_curved_horn(0.22, 0.042, 0.007, side * 0.06, -0.10, 7, 8)
			MB.add_mesh(hair_root, sweep_lock, shanks_hair_mat, Vector3(side * 0.112, 0.465, -0.075), Vector3(-118.0, side * 18.0, side * 14.0))

			var back_lock: ArrayMesh = MB.build_curved_horn(0.25, 0.048, 0.008, side * 0.05, -0.10, 7, 8)
			MB.add_mesh(hair_root, back_lock, shanks_hair_mat, Vector3(side * 0.095, 0.395, -0.185), Vector3(-138.0, side * 14.0, side * 12.0))

		# Center nape swept-back locks
		MB.add_mesh(hair_root, MB.build_curved_horn(0.24, 0.050, 0.008, 0.0, -0.11, 7, 8), shanks_hair_mat, Vector3(0.0, 0.465, -0.110), Vector3(-124.0, 0.0, 0.0))
		MB.add_mesh(hair_root, MB.build_curved_horn(0.26, 0.052, 0.008, -0.02, -0.11, 7, 8), shanks_hair_mat, Vector3(0.0, 0.405, -0.205), Vector3(-142.0, 0.0, 0.0))

	# --- BACK: Billowing black Pirate Emperor cloak + high standing collar + crimson inner lining trim ---
	if back != null:
		var cloak_root := Node3D.new()
		cloak_root.name = "ShanksEmperorCloak"
		back.add_child(cloak_root)

		# Outer obsidian-black cloak
		var outer_cloak: ArrayMesh = MB.build_curved_cape(0.70, 1.24, 1.12, 0.24, -0.36, 10, 8, 0.032)
		MB.add_mesh(cloak_root, outer_cloak, cloak_black_mat, Vector3(0.0, -0.13, -0.016))
		# Inset crimson inner lining peeking cleanly along front edges & hem
		var inner_lining: ArrayMesh = MB.build_curved_cape(0.66, 1.20, 1.10, 0.22, -0.33, 8, 7, 0.016)
		MB.add_mesh(cloak_root, inner_lining, lining_red_mat, Vector3(0.0, -0.13, 0.014))

		# High flared standing Emperor collar (black outer + crimson inner collar lining)
		var high_collar: ArrayMesh = _build_open_collar_mesh(0.205, 0.295, 0.215, 0.026, 235.0, 18)
		MB.add_mesh(cloak_root, high_collar, cloak_black_mat, Vector3(0.0, 0.145, 0.150), Vector3(-10.0, 0.0, 0.0))
		var collar_inner: ArrayMesh = _build_open_collar_mesh(0.194, 0.278, 0.198, 0.014, 228.0, 16)
		MB.add_mesh(cloak_root, collar_inner, lining_red_mat, Vector3(0.0, 0.150, 0.162), Vector3(-10.0, 0.0, 0.0))

		# Antique gold cloak shoulder clasps
		for side in [-1.0, 1.0]:
			MB.add_sphere(cloak_root, 0.044, Vector3(side * 0.285, 0.165, 0.145), gold_mat, Vector3(1.15, 0.85, 0.72))


# =============================================================================
# 5. TRAFALGAR LAW — OP_LAW
# =============================================================================
static func _build_law(color: Color, left_hand: Node3D, right_hand: Node3D, head: Node3D, back: Node3D) -> void:
	var room_cyan: Color = color.lerp(Color(0.16, 0.84, 1.0), 0.65)
	var fur_white_mat: ShaderMaterial = MB.make_toon_mat(Color(0.96, 0.97, 0.99), Color(0.86, 0.94, 1.0), 0.30, 0.015)
	var spot_ink_mat: ShaderMaterial = MB.make_toon_mat(Color(0.09, 0.10, 0.14), Color(0.24, 0.26, 0.34), 0.18, 0.008)
	var black_hair_mat: ShaderMaterial = MB.make_toon_mat(Color(0.07, 0.08, 0.12), Color(0.24, 0.28, 0.38), 0.34, 0.014)
	var tassel_red_mat: ShaderMaterial = MB.make_toon_mat(Color(0.86, 0.12, 0.18), Color(1.0, 0.48, 0.48), 0.36, 0.011)
	var black_coat_mat: ShaderMaterial = MB.make_toon_mat(Color(0.08, 0.09, 0.12), Color(0.26, 0.28, 0.34), 0.32, 0.016)
	var gold_heart_mat: ShaderMaterial = MB.make_toon_mat(Color(0.94, 0.74, 0.14), Color(1.0, 0.92, 0.50), 0.42, 0.013)

	# --- RIGHT HAND: Procedural Extra-long 1.68m Curved Odachi + fluttering crimson tassels ---
	if right_hand != null:
		var kikoku := Node3D.new()
		kikoku.name = "LawKikoku"
		right_hand.add_child(kikoku)

		var nodachi_mat: StandardMaterial3D = MB.make_metal_mat(
			Color(0.88, 0.91, 0.96), 0.92, 0.15, room_cyan, 0.16, 0.011
		)
		MB.add_cyl(kikoku, 0.022, 0.020, 0.56, Vector3(0.0, 0.0, -0.21), black_coat_mat, Vector3(90.0, 0.0, 0.0), 10)
		MB.add_cyl(kikoku, 0.076, 0.076, 0.032, Vector3(0.0, 0.0, 0.072), fur_white_mat, Vector3(90.0, 0.0, 0.0), 14)
		MB.add_mesh(kikoku, MB.build_blade_mesh(1.68, 0.074, 0.022, 0.095, 12, false), nodachi_mat, Vector3(0.0, 0.0, 0.088))

		# Flowing crimson tassels hanging cleanly from long pommel end (z = -0.49)
		for side in [-1.0, 1.0]:
			var pom_tassel := PackedVector3Array([
				Vector3(0.0, -0.010, -0.495),
				Vector3(side * 0.028, -0.075, -0.535),
				Vector3(side * 0.044, -0.155, -0.555),
			])
			var pom_rads := PackedFloat32Array([0.010, 0.013, 0.018])
			MB.add_mesh(kikoku, MB.build_lofted_tube(pom_tassel, pom_rads, 7, true, true), tassel_red_mat)

	# --- LEFT HAND: Crisp swirling translucent cyan ROOM miniature surgical sphere ---
	if left_hand != null:
		var room_root := Node3D.new()
		room_root.name = "LawMiniRoom"
		room_root.position = Vector3(0.0, 0.0, 0.105)
		left_hand.add_child(room_root)

		var room_aura_mat: ShaderMaterial = MB.make_aura_mat(
			room_cyan, Color(0.80, 0.99, 1.0), 0.44, 1.85, 2.2, 3.6
		)
		var room_core_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.72, 0.98, 1.0), 2.4, 0.72)
		var room_ring_mat: StandardMaterial3D = MB.make_glow_mat(Color(0.38, 0.94, 1.0), 2.6, 0.85)

		MB.add_sphere(room_root, 0.095, Vector3.ZERO, room_aura_mat)
		MB.add_sphere(room_root, 0.034, Vector3.ZERO, room_core_mat)
		MB.add_torus(room_root, 0.106, 0.114, Vector3.ZERO, room_ring_mat, Vector3(62.0, 24.0, 14.0))
		MB.add_torus(room_root, 0.100, 0.106, Vector3.ZERO, room_ring_mat, Vector3(-48.0, -32.0, 26.0))

	# --- HEAD: Proportioned white spotted fuzzy northern hat + dark temple/nape hair ---
	if head != null:
		var hat_root := Node3D.new()
		hat_root.name = "LawNorthernHat"
		hat_root.position = Vector3(0.0, 0.398, -0.012)
		hat_root.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
		head.add_child(hat_root)

		var dome_rx: float = 0.228
		var dome_rz: float = 0.244
		var dome_h: float = 0.215
		var dome_bulge: float = 0.10
		MB.add_mesh(hat_root, _build_hat_dome_mesh(dome_rx, dome_rz, dome_h, 24, 10, dome_bulge), fur_white_mat)

		# Smooth curved fuzzy brim roll hugging the lower hat crown
		var brim_roll: MeshInstance3D = MB.add_torus(hat_root, 0.175, 0.268, Vector3(0.0, 0.022, 0.0), fur_white_mat)
		brim_roll.scale = Vector3(1.0, 1.18, 1.06)

		# Fitted dark-ink curved spots hugging the dome & brim roll flush
		var dome_spots: Array = [
			[0.35, 0.34, 0.040, 0.031],
			[1.10, 0.42, 0.044, 0.034],
			[1.82, 0.30, 0.038, 0.032],
			[2.52, 0.46, 0.042, 0.034],
			[3.35, 0.36, 0.040, 0.032],
			[4.20, 0.48, 0.040, 0.034],
			[5.05, 0.34, 0.044, 0.032],
			[5.75, 0.56, 0.038, 0.030],
			[0.65, 0.72, 0.038, 0.034],
			[2.85, 0.74, 0.040, 0.034],
			[4.65, 0.70, 0.036, 0.032],
		]
		for sp_def in dome_spots:
			var ang: float = float(sp_def[0])
			var v: float = float(sp_def[1])
			var sx: float = float(sp_def[2])
			var sy: float = float(sp_def[3])
			var phi: float = v * PI * 0.5
			var r_scale: float = cos(phi) + dome_bulge * sin(v * PI)
			var pos := Vector3(cos(ang) * dome_rx * r_scale, sin(phi) * dome_h, sin(ang) * dome_rz * r_scale)
			var nrm := Vector3(cos(ang) * cos(phi), sin(phi) * 0.85, sin(ang) * cos(phi)).normalized()
			var spot := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 1.0
			sm.height = 2.0
			sm.radial_segments = 12
			sm.rings = 7
			spot.mesh = sm
			spot.material_override = spot_ink_mat
			spot.position = pos + nrm * 0.004
			var up_ref: Vector3 = Vector3.UP if absf(nrm.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
			var basis_z: Vector3 = nrm
			var basis_x: Vector3 = up_ref.cross(basis_z).normalized()
			var basis_y: Vector3 = basis_z.cross(basis_x).normalized()
			spot.basis = Basis(basis_x * sx, basis_y * sy, basis_z * 0.012)
			hat_root.add_child(spot)

		# 6 dark-ink spots along the outer face of the fuzzy brim roll
		for b_idx in 6:
			var ang: float = (float(b_idx) / 6.0) * TAU + 0.42
			var bpos := Vector3(cos(ang) * 0.264, 0.022, sin(ang) * 0.278)
			var bnrm := Vector3(cos(ang), 0.10, sin(ang)).normalized()
			var bspot := MeshInstance3D.new()
			var bsm := SphereMesh.new()
			bsm.radius = 1.0
			bsm.height = 2.0
			bsm.radial_segments = 10
			bsm.rings = 6
			bspot.mesh = bsm
			bspot.material_override = spot_ink_mat
			bspot.position = bpos + bnrm * 0.004
			var bx: Vector3 = Vector3.UP.cross(bnrm).normalized()
			var by: Vector3 = bnrm.cross(bx).normalized()
			bspot.basis = Basis(bx * 0.036, by * 0.028, bnrm * 0.012)
			hat_root.add_child(bspot)

		# Dark blue-black sideburns & nape hair peeking cleanly beneath the brim
		for side in [-1.0, 1.0]:
			var side_hair: ArrayMesh = MB.build_curved_horn(0.16, 0.030, 0.005, side * 0.03, 0.02, 6, 7)
			MB.add_mesh(head, side_hair, black_hair_mat, Vector3(side * 0.165, 0.355, 0.048), Vector3(154.0, side * 12.0, side * 14.0))
			var back_hair: ArrayMesh = MB.build_curved_horn(0.18, 0.034, 0.006, side * 0.03, -0.05, 6, 7)
			MB.add_mesh(head, back_hair, black_hair_mat, Vector3(side * 0.085, 0.335, -0.185), Vector3(-148.0, side * 8.0, 0.0))

	# --- BACK: Sleek black & golden-yellow Heart Pirates long coat + Jolly Roger back emblem ---
	if back != null:
		var coat_root := Node3D.new()
		coat_root.name = "LawHeartCoat"
		back.add_child(coat_root)

		var coat_mesh: ArrayMesh = MB.build_curved_cape(0.58, 0.94, 1.12, 0.19, -0.27, 10, 8, 0.028)
		MB.add_mesh(coat_root, coat_mesh, black_coat_mat, Vector3(0.0, -0.13, -0.012))

		# Golden-yellow hem trim strip hugging the coat's flared lower edge
		var hem_mesh: ArrayMesh = MB.build_curved_cape(0.87, 0.96, 0.13, 0.13, -0.04, 10, 3, 0.036)
		MB.add_mesh(coat_root, hem_mesh, gold_heart_mat, Vector3(0.0, -1.12, -0.258))

		# Sleek black high collar + contoured golden-yellow upper edge trim
		var collar_mesh: ArrayMesh = _build_open_collar_mesh(0.195, 0.248, 0.155, 0.024, 225.0, 16)
		MB.add_mesh(coat_root, collar_mesh, black_coat_mat, Vector3(0.0, 0.145, 0.155), Vector3(-8.0, 0.0, 0.0))
		var collar_gold: ArrayMesh = _build_open_collar_mesh(0.199, 0.252, 0.168, 0.016, 225.0, 16)
		MB.add_mesh(coat_root, collar_gold, gold_heart_mat, Vector3(0.0, 0.145, 0.155), Vector3(-8.0, 0.0, 0.0))

		# Iconic Golden Heart Pirates Smiley Jolly Roger Emblem flush on the back of the coat
		var emblem := Node3D.new()
		emblem.position = Vector3(0.0, -0.26, -0.174)
		emblem.rotation_degrees = Vector3(-16.0, 180.0, 0.0)
		coat_root.add_child(emblem)

		MB.add_cyl(emblem, 0.145, 0.145, 0.018, Vector3.ZERO, gold_heart_mat, Vector3(90.0, 0.0, 0.0), 20)
		# 8 radiating sun/gear notches around the Heart Pirates emblem
		for g in 8:
			var ang: float = (float(g) / 8.0) * TAU
			MB.add_cyl(
				emblem, 0.024, 0.030, 0.056,
				Vector3(cos(ang) * 0.158, sin(ang) * 0.158, 0.0),
				gold_heart_mat, Vector3(0.0, 0.0, rad_to_deg(ang) - 90.0), 8
			)
		# Dark navy eyes & iconic wide grin on the emblem
		for ex in [-0.048, 0.048]:
			MB.add_sphere(emblem, 0.020, Vector3(ex, 0.034, 0.010), spot_ink_mat, Vector3(1.0, 1.0, 0.45))
		var grin_pts := PackedVector3Array()
		var grin_rads := PackedFloat32Array()
		for m in 9:
			var mt: float = float(m) / 8.0
			var mx: float = lerpf(-0.078, 0.078, mt)
			var my: float = -0.016 - sin(mt * PI) * 0.052
			grin_pts.append(Vector3(mx, my, 0.012))
			grin_rads.append(0.012)
		MB.add_mesh(emblem, MB.build_lofted_tube(grin_pts, grin_rads, 6, true, true), spot_ink_mat)


# =============================================================================
# SHARED SCULPTED HAT & COLLAR SURFACETOOL HELPERS
# (All winding orders verified clockwise-front-face for Godot 4 SurfaceTool)
# =============================================================================

static func _build_hat_dome_mesh(
	rx: float,
	rz: float,
	height: float,
	segs_u: int = 22,
	segs_v: int = 8,
	bulge: float = 0.0
) -> ArrayMesh:
	var ckey := "sh_dome:%.4f:%.4f:%.4f:%d:%d:%.4f" % [rx, rz, height, segs_u, segs_v, bulge]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for iv in segs_v + 1:
		var v: float = float(iv) / float(segs_v)
		var phi: float = v * PI * 0.5
		var r_scale: float = maxf(0.002, cos(phi) + bulge * sin(v * PI))
		var y: float = sin(phi) * height
		var ring := PackedVector3Array()
		for iu in segs_u + 1:
			var a: float = (float(iu) / float(segs_u)) * TAU
			ring.append(Vector3(cos(a) * rx * r_scale, y, sin(a) * rz * r_scale))
		rings.append(ring)

	for iv in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		var r0: PackedVector3Array = rings[iv]
		var r1: PackedVector3Array = rings[iv + 1]
		for iu in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			var p00: Vector3 = r0[iu]
			var p10: Vector3 = r0[iu + 1]
			var p11: Vector3 = r1[iu + 1]
			var p01: Vector3 = r1[iu]
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

	# Watertight bottom cap facing -Y
	var base_ring: PackedVector3Array = rings[0]
	var center_bot := Vector3.ZERO
	for iu in segs_u:
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center_bot)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(base_ring[iu + 1])
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(base_ring[iu])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res


static func _build_cowboy_crown_mesh(
	base_r: float,
	top_r: float,
	height: float,
	crease_depth: float,
	segs_u: int = 24,
	segs_v: int = 8
) -> ArrayMesh:
	var ckey := "sh_cwb:%.4f:%.4f:%.4f:%.4f:%d:%d" % [base_r, top_r, height, crease_depth, segs_u, segs_v]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for iv in segs_v + 1:
		var v: float = float(iv) / float(segs_v)
		var ring := PackedVector3Array()
		for iu in segs_u + 1:
			var a: float = (float(iu) / float(segs_u)) * TAU
			var ca: float = cos(a)
			var sa: float = sin(a)
			var r_side: float
			var y: float
			if v <= 0.72:
				var sv: float = v / 0.72
				r_side = lerpf(base_r, top_r, sv)
				# Subtle front pinch dents characteristic of a cowboy hat crown
				var front_pinch: float = maxf(0.0, sa) * absf(ca) * 0.045 * sin(sv * PI)
				r_side -= front_pinch
				y = sv * height
			else:
				var tv: float = (v - 0.72) / 0.28
				r_side = lerpf(top_r, 0.004, tv)
				# Central longitudinal cattleman crease along Z (dips near X=0, ridges along ±X)
				var ridge: float = (1.0 - tv) * (ca * ca) * 0.018
				var crease: float = tv * crease_depth
				y = height + ridge - crease
			ring.append(Vector3(ca * r_side, y, sa * r_side * 1.04))
		rings.append(ring)

	for iv in segs_v:
		var v0: float = float(iv) / float(segs_v)
		var v1: float = float(iv + 1) / float(segs_v)
		var r0: PackedVector3Array = rings[iv]
		var r1: PackedVector3Array = rings[iv + 1]
		for iu in segs_u:
			var u0: float = float(iu) / float(segs_u)
			var u1: float = float(iu + 1) / float(segs_u)
			var p00: Vector3 = r0[iu]
			var p10: Vector3 = r0[iu + 1]
			var p11: Vector3 = r1[iu + 1]
			var p01: Vector3 = r1[iu]
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u0, v1)); st.add_vertex(p01)
			st.set_uv(Vector2(u1, v0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, v1)); st.add_vertex(p11)

	# Watertight bottom cap
	var base_ring: PackedVector3Array = rings[0]
	for iu in segs_u:
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3.ZERO)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(base_ring[iu + 1])
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(base_ring[iu])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res


static func _build_sculpted_brim_mesh(
	inner_r: float,
	outer_r: float,
	thickness: float,
	side_curl_y: float,
	front_dip_y: float,
	segs: int = 28
) -> ArrayMesh:
	var ckey := "sh_brim:%.4f:%.4f:%.4f:%.4f:%.4f:%d" % [inner_r, outer_r, thickness, side_curl_y, front_dip_y, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var radial_steps: int = 3
	var ht: float = thickness * 0.5
	var top_rings: Array = []
	var bot_rings: Array = []

	for ir in radial_steps + 1:
		var f: float = float(ir) / float(radial_steps)
		var r: float = lerpf(inner_r, outer_r, f)
		var t_ring := PackedVector3Array()
		var b_ring := PackedVector3Array()
		for iu in segs + 1:
			var a: float = (float(iu) / float(segs)) * TAU
			var ca: float = cos(a)
			var sa: float = sin(a)
			var y_off: float = (side_curl_y * ca * ca + front_dip_y * sa * sa) * f * f
			var x: float = ca * r
			var z: float = sa * r * 1.03
			t_ring.append(Vector3(x, y_off + ht, z))
			b_ring.append(Vector3(x, y_off - ht, z))
		top_rings.append(t_ring)
		bot_rings.append(b_ring)

	# Top surface (+Y) & bottom surface (-Y)
	for ir in radial_steps:
		var f0: float = float(ir) / float(radial_steps)
		var f1: float = float(ir + 1) / float(radial_steps)
		var tr0: PackedVector3Array = top_rings[ir]
		var tr1: PackedVector3Array = top_rings[ir + 1]
		var br0: PackedVector3Array = bot_rings[ir]
		var br1: PackedVector3Array = bot_rings[ir + 1]
		for iu in segs:
			var u0: float = float(iu) / float(segs)
			var u1: float = float(iu + 1) / float(segs)
			# Top
			st.set_uv(Vector2(u0, f0)); st.add_vertex(tr0[iu])
			st.set_uv(Vector2(u0, f1)); st.add_vertex(tr1[iu])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(tr1[iu + 1])
			st.set_uv(Vector2(u0, f0)); st.add_vertex(tr0[iu])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(tr1[iu + 1])
			st.set_uv(Vector2(u1, f0)); st.add_vertex(tr0[iu + 1])
			# Bottom
			st.set_uv(Vector2(u0, f0)); st.add_vertex(br0[iu])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(br1[iu + 1])
			st.set_uv(Vector2(u0, f1)); st.add_vertex(br1[iu])
			st.set_uv(Vector2(u0, f0)); st.add_vertex(br0[iu])
			st.set_uv(Vector2(u1, f0)); st.add_vertex(br0[iu + 1])
			st.set_uv(Vector2(u1, f1)); st.add_vertex(br1[iu + 1])

	# Outer rim (+radial outward) & inner edge (-radial inward)
	var t_out: PackedVector3Array = top_rings[radial_steps]
	var b_out: PackedVector3Array = bot_rings[radial_steps]
	var t_in: PackedVector3Array = top_rings[0]
	var b_in: PackedVector3Array = bot_rings[0]
	for iu in segs:
		var u0: float = float(iu) / float(segs)
		var u1: float = float(iu + 1) / float(segs)
		# Outer rim
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_out[iu])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b_out[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_out[iu + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_out[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_out[iu + 1])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t_out[iu + 1])
		# Inner edge
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_in[iu])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_in[iu + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(b_in[iu])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(t_in[iu])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(t_in[iu + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(b_in[iu + 1])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res


static func _build_open_collar_mesh(
	bot_r: float,
	top_r: float,
	height: float,
	thickness: float,
	arc_deg: float = 230.0,
	segs: int = 16
) -> ArrayMesh:
	var ckey := "sh_col:%.4f:%.4f:%.4f:%.4f:%.2f:%d" % [bot_r, top_r, height, thickness, arc_deg, segs]
	if MB._proc_mesh_cache.has(ckey):
		return MB._proc_mesh_cache[ckey]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_arc: float = deg_to_rad(arc_deg * 0.5)
	var center_ang: float = -PI * 0.5 # Centered around -Z (back of neck), open in front (+Z)

	var ob := PackedVector3Array()
	var ot := PackedVector3Array()
	var ib := PackedVector3Array()
	var it := PackedVector3Array()

	for i in segs + 1:
		var t: float = float(i) / float(segs)
		var a: float = center_ang - half_arc + t * (half_arc * 2.0)
		var ca: float = cos(a)
		var sa: float = sin(a)
		# Taper height slightly down at the open front lapels
		var lapel_h: float = height * (0.72 + 0.28 * sin(t * PI))
		ob.append(Vector3(ca * (bot_r + thickness), 0.0, sa * (bot_r + thickness)))
		ot.append(Vector3(ca * (top_r + thickness), lapel_h, sa * (top_r + thickness)))
		ib.append(Vector3(ca * bot_r, 0.0, sa * bot_r))
		it.append(Vector3(ca * top_r, lapel_h, sa * top_r))

	for i in segs:
		var u0: float = float(i) / float(segs)
		var u1: float = float(i + 1) / float(segs)
		# Outer surface (+radial)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ot[i])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ob[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ob[i + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ot[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ob[i + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ot[i + 1])
		# Inner surface (-radial)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ib[i + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ib[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(it[i + 1])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ib[i + 1])
		# Top rim (+Y)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ot[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ot[i + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(it[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ot[i + 1])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(it[i + 1])
		# Bottom rim (-Y)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ib[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ob[i + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(ob[i])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(ib[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(ib[i + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(ob[i + 1])

	# Front lapel end caps
	# Start cap (i = 0)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(it[0])
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ib[0])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ob[0])
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(it[0])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ob[0])
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(ot[0])
	# End cap (i = segs)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(ot[segs])
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(ob[segs])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ib[segs])
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(ot[segs])
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(ib[segs])
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(it[segs])

	st.generate_normals()
	var m_res := st.commit()
	MB._proc_mesh_cache[ckey] = m_res
	return m_res
