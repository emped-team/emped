extends SceneTree

const CUSTOM_LAB := preload("res://scripts/custom_fighter_lab.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

var _passed := 0
var _failed := 0

func _initialize() -> void:
	call_deferred("_run_all")

func _step(frames: int = 8) -> void:
	for _i in frames:
		await physics_frame

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		push_error("[FAIL] %s (%s)" % [label, detail])
		print("[FAIL] %s (%s)" % [label, detail])

func _run_all() -> void:
	# 1) Verify slot-tier enforcement and ZERO buff skills in CustomFighterLab pools
	var all_skills := CUSTOM_LAB.get_all_skills()
	var buff_count := 0
	for sk_id in all_skills.keys():
		var sk: Dictionary = all_skills[sk_id]
		if bool(sk.get("is_buff", false)):
			buff_count += 1
	_assert(buff_count == 0, "zero_buff_skills_in_custom_lab", "buff_count=%d" % buff_count)
	_assert(CUSTOM_LAB.get_tier_skills("zc").size() == 5, "zc_tier_has_5_skills")
	_assert(CUSTOM_LAB.get_tier_skills("zx").size() == 5, "zx_tier_has_5_skills")
	_assert(CUSTOM_LAB.get_tier_skills("zxc").size() == 5, "zxc_tier_has_5_skills")

	var tier_cfg := CUSTOM_LAB.get_barebones_config()
	_assert(not CUSTOM_LAB.is_skill_allowed_for_slot("zc", "zx_elastic_flurry"), "tier_rejects_zx_in_zc")
	_assert(not CUSTOM_LAB.is_skill_allowed_for_slot("zc", "zxc_meteor_slam"), "tier_rejects_zxc_in_zc")
	_assert(not CUSTOM_LAB.is_skill_allowed_for_slot("zx", "zc_elastic_punch"), "tier_rejects_zc_in_zx")
	_assert(not CUSTOM_LAB.is_skill_allowed_for_slot("zx", "zxc_energy_orb"), "tier_rejects_zxc_in_zx")
	_assert(not CUSTOM_LAB.is_skill_allowed_for_slot("zxc", "zc_flame_bullet"), "tier_rejects_zc_in_zxc")
	_assert(not CUSTOM_LAB.is_skill_allowed_for_slot("zxc", "zx_ice_wave"), "tier_rejects_zx_in_zxc")

	_assert(not CUSTOM_LAB.set_slot_skill(tier_cfg, "zc", "zx_flame_pillar"), "set_slot_skill_blocks_cross_tier_zc")
	_assert(tier_cfg["skill_zc"] == "zc_none", "zc_remains_unchanged_after_rejected_set")
	var tampered := {
		"enabled": true,
		"body_type": "invalid_body",
		"skill_zc": "zxc_meteor_slam",
		"skill_zx": "zc_elastic_punch",
		"skill_zxc": "zx_gale_slash",
	}
	var sanitized := CUSTOM_LAB.validate_and_sanitize_config(tampered)
	_assert(
		sanitized["body_type"] == "standard"
		and sanitized["skill_zc"] == "zc_none"
		and sanitized["skill_zx"] == "zx_none"
		and sanitized["skill_zxc"] == "zxc_none",
		"validate_and_sanitize_blocks_cross_tier_injection",
		"sanitized=%s" % [sanitized]
	)

	# 2) Boot MainGame and test Barebones + 4 Body Presets + Modular Parts + Skills in real combat
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	root.add_child(vp)

	var main: MainGame = load("res://main.tscn").instantiate()
	vp.add_child(main)
	await _step(18)

	var player: FighterBase = main.player
	var enemy: FighterBase = main.get_node("EnemyAI")
	_assert(is_instance_valid(player) and is_instance_valid(enemy), "main_scene_fighters_spawned")

	# Apply barebones config via MainGame HQ test mode
	var bare_cfg := CUSTOM_LAB.get_barebones_config()
	_assert(CUSTOM_LAB.is_barebones(bare_cfg), "barebones_preset_detected")
	main.start_custom_lab_test(bare_cfg, MainGame.GameMode.HQ_TRAINING)
	await _step(14)

	_assert(
		player.custom_lab_active
		and player.sd_rig != null
		and player.sd_rig.is_custom_modular_active()
		and player.get_weapon_archetype() == "fist"
		and is_equal_approx(player.max_hp, 100.0),
		"barebones_applied_cleanly",
		"active=%s hp=%.1f arch=%s" % [str(player.custom_lab_active), player.max_hp, player.get_weapon_archetype()]
	)
	var rh_extra := 0
	for rh_ch in player.sd_rig.right_hand_attach.get_children():
		if rh_ch != player.held_item_visual:
			rh_extra += 1
	_assert(
		player.sd_rig.accessory_head_attach.get_child_count() == 0
		and player.sd_rig.accessory_torso_attach.get_child_count() == 0
		and rh_extra == 0
		and player.sd_rig.left_foot_attach.get_child_count() == 0,
		"barebones_zero_extra_mesh_parts",
		"head=%d torso=%d rh_extra=%d foot=%d" % [
			player.sd_rig.accessory_head_attach.get_child_count(),
			player.sd_rig.accessory_torso_attach.get_child_count(),
			rh_extra,
			player.sd_rig.left_foot_attach.get_child_count()
		]
	)

	# Barehand C -> X -> Guard -> Grab checks
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.65, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	await _step(6)
	var e_hp0 := enemy.hp
	player.try_weak_attack()
	await _step(14)
	_assert(enemy.hp < e_hp0, "barebones_weak_attack_hits_dummy", "hp_before=%.1f after=%.1f" % [e_hp0, enemy.hp])

	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.65, 0.05, 0.0), Vector3.LEFT)
	await _step(6)
	player.try_guard(true)
	var p_hp0 := player.hp
	var blocked := player.receive_hit(enemy, 15.0, Vector3.LEFT, 10.0, 1.0, 0.5, Color.WHITE)
	_assert(blocked and player.hp > p_hp0 - 10.0, "barebones_guard_works")

	# 3) Test 4 Body Presets: HP, Stats, Rig Scale & Knockback Resistance differences
	var kb_by_body := {}
	var hp_expected := {"slim": 94.0, "standard": 100.0, "tall": 102.0, "heavy": 112.0}
	var scale_by_body := {}
	for bid in CUSTOM_LAB.BODY_PRESET_ORDER:
		var bcfg := CUSTOM_LAB.get_barebones_config()
		bcfg["body_type"] = bid
		player.apply_custom_lab_loadout(bcfg, true)
		player.sd_rig.update_pose(0.016, 0, true, 0.0, "", "", 0.0, "fist")
		await _step(4)
		_assert(
			is_equal_approx(player.max_hp, float(hp_expected[bid])),
			"body_preset_hp_%s" % bid,
			"expected=%.1f got=%.1f" % [float(hp_expected[bid]), player.max_hp]
		)
		scale_by_body[bid] = player.sd_rig._glb_root.scale
		player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
		player.apply_custom_lab_loadout(bcfg, true)
		player.receive_hit(enemy, 10.0, Vector3.LEFT, 14.0, 2.0, 0.4, Color.ORANGE)
		kb_by_body[bid] = absf(player.knockback_vel.x)

	_assert(
		scale_by_body["tall"].y > scale_by_body["standard"].y
		and scale_by_body["slim"].x < scale_by_body["standard"].x
		and scale_by_body["heavy"].x > scale_by_body["standard"].x,
		"body_presets_3d_rig_scales_distinct",
		"scales=%s" % [scale_by_body]
	)
	_assert(
		float(kb_by_body["heavy"]) < float(kb_by_body["standard"])
		and float(kb_by_body["slim"]) > float(kb_by_body["standard"]),
		"body_presets_knockback_resistance_distinct",
		"kb=%s" % [kb_by_body]
	)

	# Reach comparison: tall > slim
	var slim_cfg := CUSTOM_LAB.get_barebones_config()
	slim_cfg["body_type"] = "slim"
	player.apply_custom_lab_loadout(slim_cfg, true)
	var reach_slim := float(player.style_cfg.get("reach_mult", 1.0))
	var tall_cfg := CUSTOM_LAB.get_barebones_config()
	tall_cfg["body_type"] = "tall"
	player.apply_custom_lab_loadout(tall_cfg, true)
	var reach_tall := float(player.style_cfg.get("reach_mult", 1.0))
	_assert(reach_tall >= reach_slim + 0.14, "tall_preset_reach_bonus", "slim=%.2f tall=%.2f" % [reach_slim, reach_tall])

	# 4) Verify all Faces, Heads, Tops, Bottoms, Weapons swap cleanly without errors
	for fid in CUSTOM_LAB.FACE_PRESET_ORDER:
		var fc := CUSTOM_LAB.get_barebones_config()
		fc["face_id"] = fid
		player.apply_custom_lab_loadout(fc, true)
		_assert(
			FileAccess.file_exists(str(CUSTOM_LAB.get_face_presets()[fid]["tex_path"])),
			"face_preset_texture_exists_%s" % fid
		)
	_assert(player.sd_rig.accessory_head_attach.get_node_or_null("CustomSportGoggles") != null, "goggles_3d_frame_attached")

	for hid in CUSTOM_LAB.HEAD_PRESET_ORDER:
		var hc := CUSTOM_LAB.get_barebones_config()
		hc["head_id"] = hid
		player.apply_custom_lab_loadout(hc, true)
		if hid == "straw_hat":
			_assert(player.sd_rig.accessory_head_attach.get_node_or_null("CustomStrawHat") != null, "head_straw_hat_attached")
		elif hid == "red_bandana":
			_assert(player.sd_rig.accessory_head_attach.get_node_or_null("CustomRedBandana") != null, "head_red_bandana_attached")
		elif hid == "ninja_hood":
			_assert(player.sd_rig.accessory_head_attach.get_node_or_null("CustomNinjaHood") != null, "head_ninja_hood_attached")

	for tid in CUSTOM_LAB.TOP_PRESET_ORDER:
		var tc := CUSTOM_LAB.get_barebones_config()
		tc["top_id"] = tid
		player.apply_custom_lab_loadout(tc, true)
		if tid == "red_vest":
			_assert(player.sd_rig.accessory_torso_attach.get_node_or_null("CustomRedVest") != null, "top_red_vest_attached")
		elif tid == "martial_gi":
			_assert(player.sd_rig.accessory_torso_attach.get_node_or_null("CustomMartialGi") != null, "top_martial_gi_attached")
		elif tid == "street_jacket":
			_assert(player.sd_rig.accessory_torso_attach.get_node_or_null("CustomStreetJacket") != null, "top_street_jacket_attached")

	for wid in CUSTOM_LAB.WEAPON_PRESET_ORDER:
		var wc := CUSTOM_LAB.get_barebones_config()
		wc["weapon_id"] = wid
		player.apply_custom_lab_loadout(wc, true)
		var expected_arch: String = str(CUSTOM_LAB.get_weapon_presets()[wid]["archetype"])
		_assert(player.get_weapon_archetype() == expected_arch, "weapon_archetype_%s" % wid, "got=%s" % player.get_weapon_archetype())

	# 5) Test 3 Demo Presets + Live Z+C / Z+X / Z+XC skill damage in arena
	for pid in CUSTOM_LAB.DEMO_PRESET_ORDER:
		var dcfg := CUSTOM_LAB.get_demo_preset_config(pid)
		main.start_custom_lab_test(dcfg, MainGame.GameMode.HQ_TRAINING)
		await _step(10)
		_assert(player.custom_lab_active, "demo_preset_deploy_%s" % pid)

		# Test Z+C
		player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(2.4, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.mp = 100.0
		await _step(4)
		var hp_zc0 := enemy.hp
		player.try_aim_weak()
		await _step(22)
		_assert(enemy.hp < hp_zc0, "skill_zc_hits_%s" % pid, "before=%.1f after=%.1f" % [hp_zc0, enemy.hp])

		# Test Z+X
		player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(2.1, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.mp = 100.0
		await _step(4)
		var hp_zx0 := enemy.hp
		player.try_aim_strong()
		await _step(26)
		_assert(enemy.hp < hp_zx0, "skill_zx_hits_%s" % pid, "before=%.1f after=%.1f" % [hp_zx0, enemy.hp])

		# Test Z+XC
		player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(2.4, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.mp = 100.0
		await _step(4)
		var hp_zxc0 := enemy.hp
		player.try_special_skill()
		await _step(30)
		_assert(enemy.hp < hp_zxc0, "skill_zxc_hits_%s" % pid, "before=%.1f after=%.1f" % [hp_zxc0, enemy.hp])

	# 6) Verify UI Custom Lab Overlay bounds + Deploy -> 1v1 Duel -> back to the My Page body
	main.hud.toggle_custom_lab()
	await process_frame
	await process_frame
	main.hud.apply_custom_lab_demo_preset("shadow_ninja")
	await process_frame
	_assert(main.hud._custom_lab_overlay.visible, "custom_lab_ui_opens_cleanly")

	var screen_rect := Rect2(Vector2(-1, -1), Vector2(vp.size) + Vector2(2, 2))
	var out_of_bounds := _count_oob_controls(main.hud._custom_lab_overlay, screen_rect)
	_assert(out_of_bounds == 0, "custom_lab_ui_zero_oob_controls", "oob=%d" % out_of_bounds)

	main.hud.deploy_custom_lab(MainGame.GameMode.DUEL_1V1)
	await _step(12)
	_assert(
		main.current_mode == MainGame.GameMode.DUEL_1V1
		and main.player.custom_lab_active
		and main.player.sd_rig.accessory_head_attach.get_node_or_null("CustomNinjaHood") != null,
		"custom_lab_deploys_1v1_duel"
	)

	# Leaving the lab (what every lobby start button does) puts the saved My Page body back on
	main.clear_custom_lab_mode()
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(12)
	var mp_lo: Dictionary = main.hud._active_mypage_loadout
	var mp_morph := String(MY_PAGE_STORE.get_body_meta(String(mp_lo.get("body_id", ""))).get("body_morph_id", ""))
	_assert(
		not main.player.custom_lab_active
		and not main.player.sd_rig.is_custom_modular_active()
		and mp_morph != ""
		and main.player.body_morph_id == mp_morph,
		"leaving_custom_lab_restores_mypage_body",
		"active=%s bm=%s want=%s" % [str(main.player.custom_lab_active), main.player.body_morph_id, mp_morph]
	)
	# The 19-mercenary roster is permanently removed: the restored body morph must carry its own backing accessory.
	var restored_bm: String = main.player.body_morph_id
	_assert(
		BODY_MORPH.is_valid_body_id(restored_bm) and main.player.accessory_id == BODY_MORPH.get_backing_accessory_id(restored_bm),
		"custom_lab_cleared_back_to_3body_fighter",
		"bm=%s acc=%d" % [restored_bm, int(main.player.accessory_id)]
	)

	vp.queue_free()
	await process_frame

	print("=== VERIFY_CUSTOM_LAB: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)

func _count_oob_controls(node: Node, screen_rect: Rect2) -> int:
	var bad := 0
	if node is Control:
		var c := node as Control
		if not c.visible:
			return 0
		var r := c.get_global_rect()
		if r.size.x > 1.0 and r.size.y > 1.0 and not screen_rect.encloses(r):
			bad += 1
	for ch in node.get_children():
		bad += _count_oob_controls(ch, screen_rect)
	return bad
