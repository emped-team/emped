extends SceneTree

# Headless verification suite #14 for Wave 9B 3D/CC0 Projectile VFX Remake (`scripts/projectile.gd` + `shaders/vfx_projectile_core.gdshader`).
# Run with: godot --headless --rendering-method gl_compatibility --path <emped> --script res://tests/verify_projectiles.gd

var _failures: Array[String] = []
var _passed: int = 0


func _init() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, check_name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % check_name)
	else:
		var msg := "[FAIL] %s%s" % [check_name, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)


func _step(frames: int) -> void:
	for _i in frames:
		await physics_frame


func _collect_subtree(node: Node) -> Array[Node]:
	var out: Array[Node] = []
	for ch in node.get_children():
		out.append(ch)
		out.append_array(_collect_subtree(ch))
	return out


func _vec3_is_finite(v: Vector3) -> bool:
	return is_finite(v.x) and is_finite(v.y) and is_finite(v.z)


func _validate_projectile_structure(proj: CombatProjectile, label: String) -> void:
	var nodes := _collect_subtree(proj)
	var mesh_count := 0
	var box_count := 0
	var light_count := 0
	var bad_shadow := 0
	var bad_shader := 0

	for n in nodes:
		if n is OmniLight3D or n is SpotLight3D or n is DirectionalLight3D:
			light_count += 1
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh == null:
				continue
			mesh_count += 1
			if mi.mesh is BoxMesh:
				box_count += 1
			if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				bad_shadow += 1
			var mat: Material = mi.material_override
			if mat == null and mi.mesh.get_surface_count() > 0:
				mat = mi.mesh.surface_get_material(0)
			if not (mat is ShaderMaterial):
				bad_shader += 1
			else:
				var sm := mat as ShaderMaterial
				if sm.shader == null:
					bad_shader += 1

	_assert(
		proj._visual_root != null and proj._spin_pivot != null and mesh_count >= 2,
		"proj_multilayer_3d[%s]" % label,
		"meshes=%d visual=%s pivot=%s" % [mesh_count, str(proj._visual_root != null), str(proj._spin_pivot != null)]
	)
	_assert(box_count == 0, "proj_no_box_mesh[%s]" % label, "box_count=%d" % box_count)
	_assert(light_count == 0, "proj_zero_lights[%s]" % label, "light_count=%d" % light_count)
	_assert(bad_shadow == 0, "proj_shadows_off[%s]" % label, "bad_shadow=%d" % bad_shadow)
	_assert(bad_shader == 0, "proj_shader_applied[%s]" % label, "bad_shader=%d" % bad_shader)


func _run_all() -> void:
	var test_root := Node3D.new()
	test_root.name = "ProjectileTestRoot"
	root.add_child(test_root)

	var vfx_layer := Node3D.new()
	vfx_layer.name = "Effects"
	test_root.add_child(vfx_layer)

	var proj_layer := Node3D.new()
	proj_layer.name = "Projectiles"
	test_root.add_child(proj_layer)

	var all_kinds: Array = CombatProjectile.ProjKind.values()
	_assert(all_kinds.size() == 11, "proj_enum_11_kinds", "got=%d" % all_kinds.size())

	# 0) Prewarm & 19-Hero Signature VFX Resolution checks (Wave 11B)
	CombatProjectile.prewarm()
	CombatProjectile.prewarm()
	_assert(not CombatProjectile._mesh_cache.is_empty(), "proj_prewarm_populates_mesh_cache", "meshes=%d" % CombatProjectile._mesh_cache.size())

	var hero_primary_styles: Dictionary = {}
	for acc_i in 19:
		var st_resolved := CombatProjectile.resolve_hero_vfx_style(acc_i, CombatProjectile.ProjKind.FIRE_BALL, "", false)
		_assert(st_resolved != "", "hero_style_nonempty[%d]" % acc_i, "style=%s" % st_resolved)
		hero_primary_styles[st_resolved] = acc_i
	_assert(hero_primary_styles.size() == 19, "all_19_heroes_resolve_to_19_distinct_styles", "unique=%d" % hero_primary_styles.size())

	_assert(CombatProjectile.resolve_hero_vfx_style(6, CombatProjectile.ProjKind.SHURIKEN, "rasenshuriken", false) == "spiral_shuriken", "spiral_variant_shuriken")
	_assert(CombatProjectile.resolve_hero_vfx_style(6, CombatProjectile.ProjKind.ESPER_WAVE, "", false) == "spiral_vortex", "spiral_variant_vortex")
	_assert(CombatProjectile.resolve_hero_vfx_style(6, CombatProjectile.ProjKind.FIRE_BALL, "awk_bijuu", true) == "spiral_beast", "spiral_variant_beast")
	_assert(CombatProjectile.resolve_hero_vfx_style(12, CombatProjectile.ProjKind.FIRE_BALL, "aim_fireball", false) == "raven_crow_fire", "raven_variant_crow_fire")
	_assert(CombatProjectile.resolve_hero_vfx_style(12, CombatProjectile.ProjKind.SHURIKEN, "awk_a_s_itachi_yasaka", true) == "raven_magatama", "raven_variant_magatama")
	_assert(CombatProjectile.resolve_hero_vfx_style(12, CombatProjectile.ProjKind.FIRE_BALL, "aim_amaterasu", false) == "raven_obsidian", "raven_variant_obsidian")
	_assert(CombatProjectile.resolve_hero_vfx_style(18, CombatProjectile.ProjKind.FIRE_BALL, "drake_flame_breath", false) == "drake_flame_breath", "drake_variant_flame_breath")
	_assert(CombatProjectile.resolve_hero_vfx_style(18, CombatProjectile.ProjKind.TORNADO_MINI, "aim_kaido_gust", false) == "drake_gust", "drake_variant_gust")
	_assert(CombatProjectile.resolve_hero_vfx_style(0, CombatProjectile.ProjKind.BAT_THROWN, "", false) == "", "bat_thrown_excluded_from_hero_style")
	_assert(CombatProjectile.resolve_hero_vfx_style(0, CombatProjectile.ProjKind.BOMB_THROWN, "", false) == "", "bomb_thrown_excluded_from_hero_style")
	_assert(CombatProjectile.resolve_hero_vfx_style(0, CombatProjectile.ProjKind.FIRE_BALL, "a_s_custom_flame_shot", false) == "", "custom_skill_excluded_from_hero_style")

	# 1) Exhaustive structure, shader, light, spin & flight finite checks across all 11 ProjKinds + vfx_style variants
	var specs: Array[Dictionary] = [
		{"kind": CombatProjectile.ProjKind.FIRE_BALL, "col": Color(1.0, 0.36, 0.08), "style": "", "rad": 1.15, "lbl": "fire_flame"},
		{"kind": CombatProjectile.ProjKind.FIRE_BALL, "col": Color(1.0, 0.22, 0.04), "style": "magma_eruption", "rad": 1.15, "lbl": "fire_magma"},
		{"kind": CombatProjectile.ProjKind.FIRE_BALL, "col": Color(0.95, 0.14, 0.24), "style": "amaterasu", "rad": 1.15, "lbl": "fire_amaterasu"},
		{"kind": CombatProjectile.ProjKind.ICE_SPEAR, "col": Color(0.42, 0.92, 1.0), "style": "", "rad": 1.05, "lbl": "ice_spear"},
		{"kind": CombatProjectile.ProjKind.LIGHT_BOLT, "col": Color(1.0, 0.88, 0.18), "style": "", "rad": 1.00, "lbl": "light_kizaru"},
		{"kind": CombatProjectile.ProjKind.LIGHT_BOLT, "col": Color(0.32, 0.84, 1.0), "style": "", "rad": 1.00, "lbl": "light_chidori"},
		{"kind": CombatProjectile.ProjKind.SHURIKEN, "col": Color(0.88, 0.16, 0.46), "style": "shadow", "rad": 1.05, "lbl": "shuriken_zed"},
		{"kind": CombatProjectile.ProjKind.SHURIKEN, "col": Color(0.42, 0.92, 1.0), "style": "wind_rasen", "rad": 1.05, "lbl": "shuriken_rasen"},
		{"kind": CombatProjectile.ProjKind.SHURIKEN, "col": Color(1.0, 0.42, 0.10), "style": "yasaka", "rad": 1.05, "lbl": "shuriken_yasaka"},
		{"kind": CombatProjectile.ProjKind.SPY_KUNAI, "col": Color(1.0, 0.88, 0.22), "style": "", "rad": 1.05, "lbl": "spy_kunai"},
		{"kind": CombatProjectile.ProjKind.CYBER_WAVE, "col": Color(0.20, 0.88, 1.0), "style": "", "rad": 1.45, "lbl": "cyber_wave"},
		{"kind": CombatProjectile.ProjKind.CYBER_WAVE, "col": Color(0.92, 0.10, 0.22), "style": "", "rad": 1.45, "lbl": "cyber_shanks"},
		{"kind": CombatProjectile.ProjKind.ESPER_WAVE, "col": Color(0.24, 0.76, 1.0), "style": "rasengan", "rad": 1.10, "lbl": "esper_rasengan"},
		{"kind": CombatProjectile.ProjKind.ESPER_WAVE, "col": Color(1.0, 0.90, 0.36), "style": "lux_singularity", "rad": 1.15, "lbl": "esper_lux"},
		{"kind": CombatProjectile.ProjKind.ESPER_WAVE, "col": Color(0.68, 0.38, 1.0), "style": "gravity", "rad": 1.15, "lbl": "esper_gravity"},
		{"kind": CombatProjectile.ProjKind.SONIC_WAVE, "col": Color(0.60, 0.95, 1.0), "style": "", "rad": 1.15, "lbl": "sonic_wave"},
		{"kind": CombatProjectile.ProjKind.TORNADO_MINI, "col": Color(0.20, 0.86, 1.0), "style": "", "rad": 1.25, "lbl": "tornado_yasuo"},
		{"kind": CombatProjectile.ProjKind.TORNADO_MINI, "col": Color(0.56, 0.30, 1.0), "style": "drake_gust", "rad": 1.25, "lbl": "tornado_kaido"},
		{"kind": CombatProjectile.ProjKind.BAT_THROWN, "col": Color(0.6, 0.35, 0.15), "style": "", "rad": 0.95, "lbl": "bat_thrown"},
		{"kind": CombatProjectile.ProjKind.BOMB_THROWN, "col": Color(1.0, 0.4, 0.1), "style": "", "rad": 0.95, "lbl": "bomb_thrown"},
	]

	var kinds_seen: Dictionary = {}
	var active_projs: Array[Dictionary] = []

	for i in specs.size():
		var sp: Dictionary = specs[i]
		kinds_seen[int(sp["kind"])] = true
		var p := CombatProjectile.new()
		proj_layer.add_child(p)
		p.global_position = Vector3(float(i % 5) * 3.0, 1.5, float(i / 5) * 3.0)
		p.setup({
			"kind": sp["kind"],
			"velocity": Vector3(0.0, 0.0, 14.0),
			"gravity": 0.0,
			"hit_radius": sp["rad"],
			"explode_radius": 0.0,
			"vfx_style": sp["style"],
			"color": sp["col"],
			"lifetime": 3.0,
		})
		_validate_projectile_structure(p, str(sp["lbl"]))
		active_projs.append({
			"proj": p,
			"lbl": str(sp["lbl"]),
			"init_pos": p.global_position,
			"init_spin": p._spin_pivot.rotation,
		})

	_assert(kinds_seen.size() == 11, "all_11_kinds_instantiated", "covered=%d" % kinds_seen.size())

	# Step physics frames and inspect motion, rotation, upright tornado alignment, and NaN safety
	await _step(18)

	var all_finite_ok := true
	var all_moved_ok := true
	var spin_moved_ok := true
	var tornado_upright_ok := true
	var scale_pop_ok := true
	var proj_container_pure := true

	for ch in proj_layer.get_children():
		if not (ch is CombatProjectile):
			proj_container_pure = false

	for entry in active_projs:
		var pr := entry["proj"] as CombatProjectile
		var lbl := str(entry["lbl"])
		if not is_instance_valid(pr):
			all_finite_ok = false
			continue
		if not _vec3_is_finite(pr.global_position) or not _vec3_is_finite(pr.velocity) or not _vec3_is_finite(pr._visual_root.scale):
			all_finite_ok = false
		var init_pos: Vector3 = entry["init_pos"]
		if pr.global_position.z <= init_pos.z + 1.0:
			all_moved_ok = false
			printerr("Move failed on %s: start=%s end=%s" % [lbl, str(init_pos), str(pr.global_position)])
		if absf(pr.spin_speed) > 0.1:
			var init_spin: Vector3 = entry["init_spin"]
			if pr._spin_pivot.rotation.distance_to(init_spin) < 0.05:
				spin_moved_ok = false
				printerr("Spin failed on %s" % lbl)
		if pr._keep_upright:
			if absf(pr.rotation.x) > 0.01 or absf(pr.rotation.z) > 0.01:
				tornado_upright_ok = false
		if pr._visual_root.scale.x < pr._target_visual_scale * 0.90:
			scale_pop_ok = false

	_assert(all_finite_ok, "flight_all_vectors_finite")
	_assert(all_moved_ok, "flight_all_11_kinds_advance")
	_assert(spin_moved_ok, "flight_spin_pivots_rotate")
	_assert(tornado_upright_ok, "flight_tornado_stays_upright")
	_assert(scale_pop_ok, "flight_pop_in_converges_to_hit_radius_scale")
	_assert(proj_container_pure, "projectiles_container_has_zero_stray_vfx_nodes")

	for pr in proj_layer.get_children():
		pr.queue_free()
	await _step(2)

	# 1b) All 24 Hero Signature Projectile Silhouette build + flight checks (auto-resolved via hero_acc_id + explicit vfx_style)
	var hero_showcase_specs: Array[Dictionary] = [
		{"acc": 0, "kind": CombatProjectile.ProjKind.FIRE_BALL, "mid": "", "awk": false, "exp": "ace_fire_fist"},
		{"acc": 1, "kind": CombatProjectile.ProjKind.CYBER_WAVE, "mid": "", "awk": false, "exp": "cyber_plasma_slash"},
		{"acc": 2, "kind": CombatProjectile.ProjKind.ESPER_WAVE, "mid": "", "awk": false, "exp": "gravity_singularity"},
		{"acc": 3, "kind": CombatProjectile.ProjKind.LIGHT_BOLT, "mid": "", "awk": false, "exp": "sasuke_chidori"},
		{"acc": 4, "kind": CombatProjectile.ProjKind.CYBER_WAVE, "mid": "", "awk": false, "exp": "ronin_triple_slash"},
		{"acc": 5, "kind": CombatProjectile.ProjKind.ESPER_WAVE, "mid": "", "awk": false, "exp": "elastic_rubber_fist"},
		{"acc": 6, "kind": CombatProjectile.ProjKind.SHURIKEN, "mid": "rasenshuriken", "awk": false, "exp": "spiral_shuriken"},
		{"acc": 6, "kind": CombatProjectile.ProjKind.ESPER_WAVE, "mid": "", "awk": false, "exp": "spiral_vortex"},
		{"acc": 6, "kind": CombatProjectile.ProjKind.FIRE_BALL, "mid": "bijuu", "awk": true, "exp": "spiral_beast"},
		{"acc": 7, "kind": CombatProjectile.ProjKind.FIRE_BALL, "mid": "", "awk": false, "exp": "akainu_magma_fist"},
		{"acc": 8, "kind": CombatProjectile.ProjKind.ICE_SPEAR, "mid": "", "awk": false, "exp": "aokiji_ice_partisan"},
		{"acc": 9, "kind": CombatProjectile.ProjKind.LIGHT_BOLT, "mid": "", "awk": false, "exp": "kizaru_yasakani"},
		{"acc": 10, "kind": CombatProjectile.ProjKind.CYBER_WAVE, "mid": "", "awk": false, "exp": "law_room_slash"},
		{"acc": 11, "kind": CombatProjectile.ProjKind.CYBER_WAVE, "mid": "", "awk": false, "exp": "shanks_haki_slash"},
		{"acc": 12, "kind": CombatProjectile.ProjKind.FIRE_BALL, "mid": "", "awk": false, "exp": "raven_crow_fire"},
		{"acc": 12, "kind": CombatProjectile.ProjKind.SHURIKEN, "mid": "awk_yasaka", "awk": true, "exp": "raven_magatama"},
		{"acc": 12, "kind": CombatProjectile.ProjKind.FIRE_BALL, "mid": "amaterasu", "awk": false, "exp": "raven_obsidian"},
		{"acc": 13, "kind": CombatProjectile.ProjKind.ESPER_WAVE, "mid": "", "awk": false, "exp": "astra_gravity"},
		{"acc": 14, "kind": CombatProjectile.ProjKind.TORNADO_MINI, "mid": "", "awk": false, "exp": "yasuo_tornado"},
		{"acc": 15, "kind": CombatProjectile.ProjKind.SONIC_WAVE, "mid": "", "awk": false, "exp": "leesin_sonic"},
		{"acc": 16, "kind": CombatProjectile.ProjKind.SHURIKEN, "mid": "", "awk": false, "exp": "zed_shuriken"},
		{"acc": 17, "kind": CombatProjectile.ProjKind.ESPER_WAVE, "mid": "", "awk": false, "exp": "lux_starlight"},
		{"acc": 18, "kind": CombatProjectile.ProjKind.FIRE_BALL, "mid": "boro_breath", "awk": false, "exp": "drake_flame_breath"},
		{"acc": 18, "kind": CombatProjectile.ProjKind.TORNADO_MINI, "mid": "gust", "awk": false, "exp": "drake_gust"},
	]
	var sig_built: Array[CombatProjectile] = []
	for h_i in hero_showcase_specs.size():
		var hsp: Dictionary = hero_showcase_specs[h_i]
		var hp := CombatProjectile.new()
		proj_layer.add_child(hp)
		hp.global_position = Vector3(float(h_i % 6) * 3.0, 1.5, float(h_i / 6) * 3.0)
		hp.setup({
			"kind": hsp["kind"],
			"hero_acc_id": hsp["acc"],
			"move_id": hsp["mid"],
			"is_awakened": hsp["awk"],
			"vfx_style": "",
			"velocity": Vector3(0.0, 0.0, 12.0),
			"hit_radius": 1.15,
			"lifetime": 2.5,
		})
		_assert(hp.vfx_style == str(hsp["exp"]), "auto_resolve_hero_style[%s]" % str(hsp["exp"]), "got=%s" % hp.vfx_style)
		_validate_projectile_structure(hp, "hero_%s" % str(hsp["exp"]))
		sig_built.append(hp)
	await _step(6)
	var all_sig_ok := true
	for hp in sig_built:
		if not is_instance_valid(hp) or not _vec3_is_finite(hp.global_position) or not _vec3_is_finite(hp._visual_root.scale):
			all_sig_ok = false
	_assert(all_sig_ok, "all_24_hero_signature_projectiles_fly_cleanly")
	for hp in sig_built:
		if is_instance_valid(hp):
			hp.queue_free()
	await _step(2)

	# 2) Hitbox-to-visual scale intuition: larger hit_radius -> strictly larger visual scale
	var small_p := CombatProjectile.new()
	var big_p := CombatProjectile.new()
	proj_layer.add_child(small_p)
	proj_layer.add_child(big_p)
	small_p.setup({"kind": CombatProjectile.ProjKind.FIRE_BALL, "velocity": Vector3(0, 0, 10), "hit_radius": 0.72, "lifetime": 2.0})
	big_p.setup({"kind": CombatProjectile.ProjKind.FIRE_BALL, "velocity": Vector3(0, 0, 10), "hit_radius": 1.65, "lifetime": 2.0})
	await _step(6)
	_assert(
		big_p._visual_root.scale.x > small_p._visual_root.scale.x * 1.25,
		"hitbox_radius_scales_visual_intuitively",
		"small=%.3f big=%.3f" % [small_p._visual_root.scale.x, big_p._visual_root.scale.x]
	)
	small_p.queue_free()
	big_p.queue_free()
	await _step(2)

	# 3) No passive auto-aim vs Z-locked homing
	var dummy_target := Node3D.new()
	dummy_target.name = "DummyLockTarget"
	test_root.add_child(dummy_target)
	dummy_target.global_position = Vector3(4.5, 1.0, 6.0)

	var free_p := CombatProjectile.new()
	proj_layer.add_child(free_p)
	free_p.global_position = Vector3(0.0, 1.0, 0.0)
	free_p.setup({
		"kind": CombatProjectile.ProjKind.ESPER_WAVE,
		"velocity": Vector3(0.0, 0.0, 14.0),
		"homing": 5.5,
		"locked_target": null,
		"lifetime": 2.0,
	})

	var locked_p := CombatProjectile.new()
	proj_layer.add_child(locked_p)
	locked_p.global_position = Vector3(0.0, 1.0, 0.0)
	locked_p.setup({
		"kind": CombatProjectile.ProjKind.ESPER_WAVE,
		"velocity": Vector3(0.0, 0.0, 14.0),
		"homing": 5.5,
		"locked_target": dummy_target,
		"lifetime": 2.0,
	})

	await _step(14)
	_assert(absf(free_p.global_position.x) < 0.02, "no_passive_auto_aim_without_z_lock", "x=%.4f" % free_p.global_position.x)
	_assert(locked_p.global_position.x > 0.45, "z_locked_homing_curves_toward_target", "x=%.4f" % locked_p.global_position.x)
	free_p.queue_free()
	locked_p.queue_free()
	await _step(2)

	# 4) Clean expiration & self-destruction on lifetime <= 0
	var exp_p := CombatProjectile.new()
	proj_layer.add_child(exp_p)
	exp_p.global_position = Vector3(0.0, 1.0, 0.0)
	exp_p.setup({
		"kind": CombatProjectile.ProjKind.SHURIKEN,
		"velocity": Vector3(0.0, 0.0, 8.0),
		"lifetime": 0.08,
	})
	await _step(12)
	_assert(not is_instance_valid(exp_p), "expired_projectile_frees_cleanly")

	test_root.queue_free()
	await _step(2)

	# 5) Real MainGame + FighterBase ranged skill integration & direct impact explosion check
	var main_scene := load("res://main.tscn") as PackedScene
	var main := main_scene.instantiate()
	root.add_child(main)
	await _step(10)

	var player: FighterBase = main.get_node("Player")
	var enemy: FighterBase = main.get_node("EnemyAI")
	var spawned_from_skills := 0
	var stray_children := 0

	var hero_main_projs_checked := 0
	for acc_i in 19:
		var acc_enum := acc_i as CharacterStyleData.AccessoryId
		for ch in main.projectiles_node.get_children():
			ch.queue_free()
		await _step(2)
		player.reset_for_match(Vector3(-6.0, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(6.0, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 999.0
		player.equip_accessory(acc_enum)
		player.is_awakened = false
		player.mp = 100.0
		player.try_aim_weak()
		await _step(10)
		var saw_for_hero := false
		for ch in main.projectiles_node.get_children():
			if ch is CombatProjectile:
				var cp := ch as CombatProjectile
				if cp.owner_fighter == player and cp.hero_acc_id == acc_i and cp.vfx_style != "":
					saw_for_hero = true
					_validate_projectile_structure(cp, "main_hero_%d_weak" % acc_i)
		if not saw_for_hero:
			player.reset_for_match(Vector3(-6.0, 0.05, 0.0), Vector3.RIGHT)
			player.mp = 100.0
			player.try_aim_strong()
			await _step(10)
			for ch in main.projectiles_node.get_children():
				if ch is CombatProjectile:
					var cp2 := ch as CombatProjectile
					if cp2.owner_fighter == player and cp2.hero_acc_id == acc_i and cp2.vfx_style != "":
						saw_for_hero = true
						_validate_projectile_structure(cp2, "main_hero_%d_strong" % acc_i)
		if saw_for_hero:
			hero_main_projs_checked += 1

	_assert(hero_main_projs_checked >= 10, "main_scene_heroes_spawn_character_matched_projectiles", "matched=%d" % hero_main_projs_checked)

	var skill_accs: Array[CharacterStyleData.AccessoryId] = [
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET,
		CharacterStyleData.AccessoryId.LOL_LUX,
		CharacterStyleData.AccessoryId.OP_KAIDO,
		CharacterStyleData.AccessoryId.ADMIRAL_MAGMA,
		CharacterStyleData.AccessoryId.LOL_LEESIN,
	]
	for acc in skill_accs:
		for ch in main.projectiles_node.get_children():
			ch.queue_free()
		await _step(2)
		player.reset_for_match(Vector3(-4.0, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(4.0, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 999.0
		player.equip_accessory(acc)
		player.mp = 100.0
		player.try_aim_strong()
		await _step(10)
		for ch in main.projectiles_node.get_children():
			if ch is CombatProjectile:
				var cp := ch as CombatProjectile
				if not cp._done:
					spawned_from_skills += 1
					_validate_projectile_structure(cp, "main_acc_%d" % int(acc))
			else:
				stray_children += 1

	_assert(spawned_from_skills >= 3, "main_scene_skills_spawn_remade_projectiles", "count=%d" % spawned_from_skills)
	_assert(stray_children == 0, "main_projectiles_node_strictly_pure", "stray=%d" % stray_children)

	# Direct hit + AoE impact damage check
	for ch in main.projectiles_node.get_children():
		ch.queue_free()
	await _step(2)
	player.reset_for_match(Vector3(-1.4, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.4, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 999.0
	enemy.max_hp = 200.0
	enemy.hp = 200.0
	await _step(2)
	var hp_before: float = enemy.hp
	var hit_p := CombatProjectile.new()
	main.projectiles_node.add_child(hit_p)
	hit_p.global_position = Vector3(0.2, 1.0, 0.0)
	hit_p.setup({
		"kind": CombatProjectile.ProjKind.FIRE_BALL,
		"owner": player,
		"velocity": Vector3(16.0, 0.0, 0.0),
		"damage": 14.0,
		"hit_radius": 1.15,
		"explode_radius": 2.1,
		"vfx_style": "magma_eruption",
		"color": Color(1.0, 0.25, 0.05),
		"lifetime": 1.5,
	})
	await _step(16)
	_assert(enemy.hp < hp_before, "projectile_direct_hit_deals_damage_and_burst", "before=%.1f after=%.1f" % [hp_before, enemy.hp])
	_assert(not is_instance_valid(hit_p), "impacted_projectile_frees_cleanly")

	main.queue_free()
	await _step(2)

	print("=== VERIFY_PROJECTILES SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
