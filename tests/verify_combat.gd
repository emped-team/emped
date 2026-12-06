extends SceneTree

# Headless deterministic verification suite for EMPED GAME.md spec cases.
# Run with: godot --headless --path <emped> --script res://tests/verify_combat.gd

var _failures: Array[String] = []
var _passed: int = 0

func _initialize() -> void:
	call_deferred("_run_all")

func _assert(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		var msg := "[FAIL] %s%s" % [name, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)

func _step(frames: int) -> void:
	for _i in frames:
		await physics_frame

func _sim_action(target: FighterBase, action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	target._unhandled_input(ev)

func _release_all_dash_inputs() -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "dash"]:
		Input.action_release(act)

func _sim_double_tap_dash(target: FighterBase, action: String) -> void:
	_sim_action(target, action, true)
	await _step(2)
	_sim_action(target, action, false)
	await _step(2)
	_sim_action(target, action, true)

func _run_all() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await _step(18)

	var player: FighterBase = main.get_node("Player")
	var enemy: FighterBase = main.get_node("EnemyAI")

	# 1) SD Rig & Hand Attachment sanity check
	_assert(player.sd_rig != null and player.left_hand_attach == player.sd_rig.left_hand_attach, "sd_rig_attached")

	# 2) B4: Loadout swap blocked during STUNNED
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.state = FighterBase.State.STUNNED
	player._hitstun_timer = 0.5
	_assert(not player.can_swap_loadout(), "b4_swap_blocked_during_stun")
	player.state = FighterBase.State.IDLE
	player._hitstun_timer = 0.0
	_assert(player.can_swap_loadout(), "b4_swap_allowed_when_idle")

	# 3) Dash state & Dash Attacks (D+X) + Dash Special (D+Z Eruption)
	player.reset_for_match(Vector3(-3.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(3.0, 0.05, 0.0), Vector3.LEFT)
	await _step(12)
	player.start_dash()
	_assert(player.state == FighterBase.State.DASH, "dash_enters_dash_state", "state=%d" % player.state)
	player.try_strong_attack()
	_assert(player.state == FighterBase.State.ATTACK and player._active_move.get("id", "") == "d_x", "dash_strong_triggers_d_x")

	player.reset_for_match(Vector3(-3.0, 0.05, 0.0), Vector3.RIGHT)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.mp = 100.0
	await _step(12)
	player.start_dash()
	player.try_special_skill()
	_assert(player._active_move.get("id", "") == "d_z_eruption", "dash_special_triggers_flame_eruption", "move=%s" % str(player._active_move.get("id", "")))

	# 4) Directional front guard + Guard Counter + Back Hit bypass
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.5, 0.05, 0.0), Vector3.LEFT)
	player.mp = 50.0
	enemy._ai_attack_cooldown = 99.0
	await _step(12)
	player.facing_dir = Vector3.RIGHT
	player.try_guard(true)
	var hp_before := player.hp
	var blocked := player.receive_hit(enemy, 20.0, Vector3.LEFT, 12.0, 2.0, 0.5, Color.RED)
	_assert(blocked and is_equal_approx(player.hp, hp_before - 4.0) and player._guard_counter_timer > 0.0, "front_guard_blocks_and_opens_counter", "state=%d hp=%.1f (before %.1f) ct=%.2f" % [player.state, player.hp, hp_before, player._guard_counter_timer])
	player.try_weak_attack()
	_assert(player._active_move.get("id", "") == "guard_counter" and player.invincible_timer > 0.1, "guard_counter_triggers_invincible_blast")

	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	enemy._ai_attack_cooldown = 99.0
	await _step(12)
	player.facing_dir = Vector3.RIGHT
	player.try_guard(true)
	hp_before = player.hp
	player.receive_hit(enemy, 20.0, Vector3.RIGHT, 10.0, 1.0, 0.4, Color.ORANGE)
	_assert(player.state == FighterBase.State.STUNNED and player.hp < hp_before - 20.0, "back_hit_pierces_guard", "state=%d hp=%.1f (before %.1f)" % [player.state, player.hp, hp_before])

	# 5) Grab & Directional Throw bypasses Guard!
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.4, 0.05, 0.0), Vector3.LEFT)
	await _step(12)
	enemy.try_guard(true)
	var grabbed := player.try_grab()
	_assert(grabbed and player.state == FighterBase.State.GRAB_HOLD, "grab_bypasses_guard_and_lifts")
	var e_hp_pre_throw := enemy.hp
	await _step(25)
	_assert(enemy.hp < e_hp_pre_throw and enemy._pending_knockdown, "grab_throw_damages_and_knocks_down", "hp=%.1f kd=%s" % [enemy.hp, str(enemy._pending_knockdown)])

	# 6) Charge Strong (X hold) triggers GUARD BREAK!
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.6, 0.05, 0.0), Vector3.LEFT)
	await _step(12)
	enemy.try_guard(true)
	player.start_charge_strong()
	await _step(22) # > 0.30s charge
	player.release_charge_strong()
	_assert(player._active_move.get("id", "") == "charge_break", "charge_strong_releases_guard_break")
	await _step(16)
	_assert(enemy.state == FighterBase.State.STUNNED, "charge_break_shatters_guard", "enemy_state=%d" % enemy.state)

	# 7) Downed + Ukemi tech-roll (>=0.60s invuln, WAKEUP_ROLL escape, +5 MP bonus) + OTG Down Hit
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	await _step(12)
	player.mp = 40.0
	var pre_ukemi_mp := player.mp
	player.state = FighterBase.State.DOWNED
	player._hitstun_timer = 1.0
	player._ukemi_timer = 0.25
	player.try_jump()
	_assert(player.state == FighterBase.State.WAKEUP_ROLL and player.invincible_timer >= 0.60 and player.mp >= pre_ukemi_mp + 4.9, "ukemi_springs_out_of_downed", "st=%d inv=%.2f mp=%.1f->%.1f" % [int(player.state), player.invincible_timer, pre_ukemi_mp, player.mp])

	# 8) Single-Fighter Purity Gate (Zero F1~F4 / Zero Tag Swap / Zero equip_* Actions)
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	var single_fighter_pure := (
		not InputMap.has_action("style_brawler")
		and not InputMap.has_action("style_spy")
		and not InputMap.has_action("style_esper")
		and not InputMap.has_action("style_wind")
		and not InputMap.has_action("equip_gauntlet")
		and not InputMap.has_action("equip_light")
		and not player.has_method("try_tag_switch_mercenary")
		and not player.has_method("set_mercenary_squad")
		and not player.has_method("try_tag_style")
		and not ("mercenary_squad" in player)
		and not player.to_net_snapshot().has("sq")
	)
	_assert(single_fighter_pure, "single_fighter_purity_zero_tag_swap_and_input_actions")

	# 9) B1: Flame Gauntlet Z fires all 4 hits including explosive finisher!
	player.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.5, 0.05, 0.0), Vector3.LEFT)
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.mp = 100.0
	await _step(12)
	var e_hp_start := enemy.hp
	player.try_special_skill()
	await _step(60)
	_assert(player._multi_hit_stage == 4 and enemy.hp <= e_hp_start - 9.0, "b1_flame_rush_all_4_hits_and_finisher", "stages=%d hp=%.1f" % [player._multi_hit_stage, enemy.hp])

	# 10) B2: FieldItem lands on elevated side platform
	var item := FieldItem.new()
	main.add_child(item)
	item.setup(FieldItem.ItemType.POWER_BAT)
	item.global_position = Vector3(-8.0, 4.5, 0.0)
	await _step(45)
	_assert(item.global_position.y > 1.8, "b2_item_lands_on_elevated_platform", "item_y=%.2f" % item.global_position.y)

	# 11) Gravity Hammer + Z+C / Z+X Aim Attacks + 5-Stat scaling
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.0, 0.05, 0.0), Vector3.LEFT)
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.GRAVITY_HAMMER)
	player.mp = 100.0
	await _step(12)
	var eff := player.get_effective_stats()
	_assert(int(eff["str"]) == 9 and int(eff["spd"]) == 4, "five_stat_hammer_modifiers", "stats=%s" % str(eff))
	player.try_aim_weak()
	_assert(player._active_move.get("id", "") == "a_s_pull", "z_c_gravity_pull_triggers", "move=%s" % str(player._active_move.get("id", "")))

	# 12) Waiting Room Modes: 4P FFA, 2v2 Teams (friendly fire off), Stage 2 Rooftop!
	main.selected_stage = ArenaBuilder.StageId.ROOFTOP_RING
	main.start_mode(MainGame.GameMode.FFA_4P)
	await _step(10)
	_assert(main._all_fighters.size() == 4 and ArenaBuilder.current_stage == ArenaBuilder.StageId.ROOFTOP_RING, "ffa_4p_and_rooftop_stage")

	main.start_mode(MainGame.GameMode.TEAM_2V2)
	await _step(10)
	var blue_ally: FighterBase = main._all_fighters[2]
	_assert(player.is_allied_with(blue_ally) and not player.is_allied_with(enemy), "team_2v2_allies_and_enemies")

	# 13) Challenge Mode (3-Wave PVE) + One Piece/Naruto Accessory Head/Back Costumes
	main.start_mode(MainGame.GameMode.CHALLENGE)
	await _step(10)
	player.equip_accessory(CharacterStyleData.AccessoryId.RUBBER_FIST)
	var hat_node := player.sd_rig.accessory_head_attach.get_node_or_null("LuffyStrawHat")
	var has_straw_hat := (hat_node != null and hat_node.get_child_count() >= 3) or player.sd_rig.accessory_head_attach.get_child_count() >= 3
	_assert(
		main.current_mode == MainGame.GameMode.CHALLENGE and main.challenge_wave == 1 and main._all_fighters.size() == 3 and has_straw_hat,
		"challenge_mode_and_strawhat_costume",
		"mode=%d wave=%d fighters=%d hat=%s" % [int(main.current_mode), main.challenge_wave, main._all_fighters.size(), str(has_straw_hat)]
	)

	# 14) Authentic GetAmped Z Lock-On: holding Z enters stationary AIMING stance (feet locked!), hides range-ring/dots, & direction keys cleanly turn/switch aim!
	for f in main._all_fighters:
		if f is EnemyAIFighter:
			(f as EnemyAIFighter)._ai_attack_cooldown = 99.0
	var rem := RemotePlayerFighter.new()
	main.add_child(rem)
	rem.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	await _step(12)
	var start_pos := rem.global_position
	rem.apply_remote_input({"mx": 0.0, "mz": 0.0, "aim": true, "dash": false, "guard": false, "acts": []})
	await _step(4)
	var clean_visuals := (not rem.aim_range_ring.visible) and rem.aim_ring.visible
	var facing_before := rem.facing_dir
	rem.apply_remote_input({"mx": 0.0, "mz": 1.0, "aim": true, "dash": false, "guard": false, "acts": []})
	await _step(12)
	var moved_dist := start_pos.distance_to(rem.global_position)
	var turned := facing_before.distance_to(rem.facing_dir) > 0.25 or rem.aim_cursor_pos.distance_to(start_pos) > 0.5
	_assert(moved_dist < 0.08 and rem.state == FighterBase.State.AIMING and clean_visuals and turned, "z_aim_stationary_clean_lock_on", "moved=%.3f state=%d clean=%s" % [moved_dist, rem.state, str(clean_visuals)])
	rem.queue_free()

	# 15) One Piece Zoro 3-Sword (mouth blade!) & Naruto Rasengan [7] Scroll
	player.equip_accessory(CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
	var has_rasengan_orb := player.right_hand_attach.get_child_count() >= 2
	_assert(player.accessory_id == CharacterStyleData.AccessoryId.RASENGAN_SCROLL and has_rasengan_orb, "spiral_vortex_scroll_equipped")

	# 16) One Piece 3 Marine Admirals (Akainu Magma [8], Aokiji Ice + Freeze [9], Kizaru Light [0])!
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(10)
	player = main.get_node("Player")
	enemy = main.get_node("EnemyAI")
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.0, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.mp = 100.0
	player.equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_MAGMA)
	var has_admiral_coat := player.sd_rig.accessory_back_attach.get_child_count() >= 4
	player.try_aim_weak()
	var magma_ok: bool = (str(player._active_move.get("id", "")) == "a_s_meigo") and has_admiral_coat
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	player.mp = 100.0
	player.equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_ICE)
	player.try_special_skill()
	await _step(18)
	var ice_freeze_ok: bool = enemy.freeze_timer > 0.8 and enemy.state == FighterBase.State.STUNNED
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	player.mp = 100.0
	player.equip_accessory(CharacterStyleData.AccessoryId.ADMIRAL_LIGHT)
	player.try_aim_strong()
	var light_ok: bool = str(player._active_move.get("id", "")) == "a_b_murakumo"
	_assert(magma_ok and ice_freeze_ok and light_ok, "one_piece_three_admirals_and_freeze", "magma=%s freeze=%.2f light=%s" % [str(magma_ok), enemy.freeze_timer, str(light_ok)])

	# 17) Crossover One Piece / Naruto / LoL Roster (8 new accessories: costumes + Z+C / Z+X / XC moves + Remote acc_10..17!)
	var crossover_cases: Array = [
		[CharacterStyleData.AccessoryId.OP_LAW, "a_s_shambles", "a_b_radio", "z_gamma"],
		[CharacterStyleData.AccessoryId.OP_SHANKS, "a_s_shanks_slash", "a_b_shanks_haki", "z_kamusari"],
		[CharacterStyleData.AccessoryId.NARUTO_ITACHI, "a_s_itachi_fireball", "a_b_amaterasu", "z_susanoo"],
		[CharacterStyleData.AccessoryId.NARUTO_PAIN, "a_s_bansho", "a_b_shinra", "z_chibaku"],
		[CharacterStyleData.AccessoryId.LOL_YASUO, "a_s_yasuo_q3", "a_b_yasuo_e", "z_last_breath"],
		[CharacterStyleData.AccessoryId.LOL_LEESIN, "a_s_leesin_q", "a_b_leesin_e", "z_dragon_kick"],
		[CharacterStyleData.AccessoryId.LOL_ZED, "a_s_zed_q", "a_b_zed_e", "z_death_mark"],
		[CharacterStyleData.AccessoryId.LOL_LUX, "a_s_lux_q", "a_b_lux_e", "z_final_spark"],
	]
	var crossover_all_ok := true
	var crossover_detail := ""
	var lux_snare_ok := false
	var leesin_kb_ok := false
	for entry in crossover_cases:
		var acc_id: CharacterStyleData.AccessoryId = entry[0]
		var exp_c: String = entry[1]
		var exp_x: String = entry[2]
		var exp_xc: String = entry[3]

		player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(1.5, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.equip_accessory(acc_id)
		await _step(2)

		var has_costume := (
			player.sd_rig.accessory_head_attach.get_child_count() >= 1
			and player.sd_rig.accessory_back_attach.get_child_count() >= 1
			and (player.right_hand_attach.get_child_count() >= 2 or player.left_hand_attach.get_child_count() >= 1)
		)

		player.mp = 100.0
		player.try_aim_weak()
		var got_c: String = str(player._active_move.get("id", ""))
		await _step(16)
		if acc_id == CharacterStyleData.AccessoryId.LOL_LUX:
			lux_snare_ok = enemy.freeze_timer > 0.5 and enemy.state == FighterBase.State.STUNNED

		player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(1.5, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.mp = 100.0
		player.try_aim_strong()
		var got_x: String = str(player._active_move.get("id", ""))
		await _step(16)

		if is_instance_valid(player.projectiles_parent):
			for pc in player.projectiles_parent.get_children():
				if pc is CombatProjectile:
					pc.queue_free()
		player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(1.5, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.mp = 100.0
		player.try_special_skill()
		var got_xc: String = str(player._active_move.get("id", ""))
		if acc_id == CharacterStyleData.AccessoryId.LOL_LEESIN:
			leesin_kb_ok = float(player._active_move.get("kb_horiz", 0.0)) >= 27.0
		await _step(20)

		if not (has_costume and got_c == exp_c and got_x == exp_x and got_xc == exp_xc):
			crossover_all_ok = false
			crossover_detail += "[acc=%d costume=%s c=%s/%s x=%s/%s xc=%s/%s] " % [int(acc_id), str(has_costume), got_c, exp_c, got_x, exp_x, got_xc, exp_xc]

	# Verify RemotePlayerFighter snapshot loadout sync & mid-match acc_/tag_ action immunity
	if is_instance_valid(player.projectiles_parent):
		for pc in player.projectiles_parent.get_children():
			if pc is CombatProjectile:
				pc.queue_free()
	player.reset_for_match(Vector3(-4.0, 0.05, 0.0), Vector3.LEFT)
	enemy.reset_for_match(Vector3(4.0, 0.05, 0.0), Vector3.RIGHT)
	enemy._ai_attack_cooldown = 99.0
	var rem_acc := RemotePlayerFighter.new()
	main.add_child(rem_acc)
	rem_acc.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	await _step(2)
	var remote_acc_ok := true
	for idx in range(10, 18):
		rem_acc.apply_net_snapshot({"p": [0.0, 0.05, 0.0], "f": [1.0, 0.0], "sy": CharacterStyleData.get_mercenary_native_style(idx), "ac": idx})
		rem_acc.apply_remote_input({"mx": 0.0, "mz": 0.0, "aim": false, "dash": false, "guard": false, "acts": ["acc_0", "tag_1"]})
		if int(rem_acc.accessory_id) != idx:
			remote_acc_ok = false
	rem_acc.queue_free()

	_assert(
		crossover_all_ok and lux_snare_ok and leesin_kb_ok and remote_acc_ok,
		"crossover_onepiece_naruto_lol_roster",
		"ok=%s lux_snare=%s leesin_kb=%s rem_acc=%s %s" % [str(crossover_all_ok), str(lux_snare_ok), str(leesin_kb_ok), str(remote_acc_ok), crossover_detail]
	)

	# 27) OP_KAIDO 19th accessory & all 5 signature moves
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.5, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	await _step(3)
	player.mp = 100.0
	player.try_aim_weak()
	var k_c: String = str(player._active_move.get("id", ""))
	await _step(18)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	await _step(3)
	player.mp = 100.0
	player.try_aim_strong()
	var k_x: String = str(player._active_move.get("id", ""))
	await _step(20)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	await _step(3)
	player.mp = 100.0
	player.try_special_skill()
	var k_xc: String = str(player._active_move.get("id", ""))
	await _step(24)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	await _step(3)
	player.mp = 100.0
	player.state = FighterBase.State.DASH
	player.try_special_skill()
	var k_dxc: String = str(player._active_move.get("id", ""))
	await _step(24)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	await _step(3)
	player.mp = 100.0
	player.try_jump()
	await _step(3)
	player.try_special_skill()
	var k_vxc: String = str(player._active_move.get("id", ""))
	await _step(18)
	_assert(
		k_c == "a_s_kaido_bolo" and k_x == "a_b_kaido_gust" and k_xc == "z_kaido_flaming_dragon" and k_dxc == "d_z_kaido_ragnaraku" and k_vxc == "j_z_kaido_twister",
		"drake_accessory_and_5_moves",
		"c=%s x=%s xc=%s dxc=%s vxc=%s" % [k_c, k_x, k_xc, k_dxc, k_vxc]
	)

	# 28) Awakening Kurama 9-Tails & Kaido Dragon form transformations
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	player.equip_accessory(CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
	await _step(4)
	player.awakening_gauge = 100.0
	player.mp = 100.0
	var aw_ok: bool = player.try_activate_awakening()
	var kurama_children: int = player.sd_rig.awakening_rig_root.get_child_count()
	player.try_special_skill()
	var bijuu_id: String = str(player._active_move.get("id", ""))
	await _step(20)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	await _step(4)
	player.awakening_gauge = 100.0
	var drake_aw_ok: bool = player.try_activate_awakening()
	var dragon_children: int = player.sd_rig.awakening_rig_root.get_child_count()
	await _step(4)
	_assert(
		aw_ok and kurama_children > 0 and bijuu_id == "z_bijuu_beam" and drake_aw_ok and dragon_children > 0,
		"awakening_kurama_and_kaido_forms",
		"aw=%s kc=%d bijuu=%s kaw=%s dc=%d" % [str(aw_ok), kurama_children, bijuu_id, str(drake_aw_ok), dragon_children]
	)

	# 29) Accessory-matched basic C1 attacks differ per equipped accessory
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	player.try_weak_attack()
	var drake_c1_tag: String = str(player._active_move.get("acc_vfx_tag", ""))
	await _step(18)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	player.equip_accessory(CharacterStyleData.AccessoryId.CYBER_BLADE)
	player.try_weak_attack()
	var cyber_c1_tag: String = str(player._active_move.get("acc_vfx_tag", ""))
	await _step(18)
	_assert(
		drake_c1_tag == "drake_thunder_strike" and cyber_c1_tag == "cyber_slash" and drake_c1_tag != cyber_c1_tag,
		"accessory_matched_basic_attacks",
		"kaido=%s cyber=%s" % [drake_c1_tag, cyber_c1_tag]
	)

	# 30) Sticky knockback on basic C1 while Dragon's Rage keeps full ring-out velocity
	player.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.4, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	enemy.receive_hit(player, 4.0, Vector3.RIGHT, 1.5, 0.0, 0.25, Color.WHITE)
	var sticky_kb: float = enemy.knockback_vel.length()
	enemy.reset_for_match(Vector3(0.4, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	enemy.receive_hit(player, 25.0, Vector3.RIGHT, 27.0, 7.5, 1.0, Color(1.0, 0.5, 0.1), true, true)
	var leesin_kb: float = enemy.knockback_vel.length()
	_assert(
		sticky_kb < 2.5 and leesin_kb >= 25.0,
		"sticky_knockback_combo_range",
		"sticky=%.2f leesin=%.2f" % [sticky_kb, leesin_kb]
	)

	# 31) Reworked C multi-hit flurry & X stagger+launcher contract
	var brawler_cfg := CharacterStyleData.get_style_config(CharacterStyleData.StyleId.BRAWLER)
	var bc_list: Array = brawler_cfg.get("c_combo", [])
	var bx_list: Array = brawler_cfg.get("x_combo", [])
	var has_multihit := false
	for mv in bc_list:
		if int(mv.get("hits", 1)) >= 2:
			has_multihit = true
	var x1_mv: Dictionary = bx_list[0] if bx_list.size() >= 1 else {}
	_assert(
		bc_list.size() >= 4 and has_multihit and float(x1_mv.get("kb_vert", 0.0)) >= 8.5 and float(x1_mv.get("hitstun", 0.0)) >= 0.90 and bool(x1_mv.get("opens_chase", false)),
		"c_multihit_and_x_stagger_launcher",
		"c_cnt=%d multi=%s x1=%s" % [bc_list.size(), str(has_multihit), str(x1_mv)]
	)

	# 32) Kaido Hell Kite Full Azure Dragon Awakening + Super Armor
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.5, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	await _step(3)
	player.awakening_gauge = 100.0
	var drake_aw := player.try_activate_awakening()
	var dragon_rig_count := 0
	var d_stack: Array[Node] = [player.sd_rig.awakening_rig_root]
	while not d_stack.is_empty():
		var dn: Node = d_stack.pop_back()
		for ch in dn.get_children():
			dragon_rig_count += 1
			d_stack.push_back(ch)
	player.try_weak_attack()
	var dragon_c1_tag: String = str(player._active_move.get("acc_vfx_tag", ""))
	await _step(4)
	player.invincible_timer = 0.0
	var pre_sa_state := player.state
	player.receive_hit(enemy, 2.8, Vector3.LEFT, 5.0, 0.0, 0.5, Color.WHITE)
	var sa_kept_attack := (player.state == pre_sa_state and player.state != FighterBase.State.STUNNED)
	_assert(
		drake_aw and dragon_rig_count >= 10 and dragon_c1_tag == "drake_dragon_claw" and sa_kept_attack,
		"drake_dragon_form_hellkite_kit",
		"aw=%s rig_cnt=%d c1=%s sa=%s state=%d" % [str(drake_aw), dragon_rig_count, dragon_c1_tag, str(sa_kept_attack), player.state]
	)

	# 33) Floor decal renders well above flattened arena center medallion rings
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.HQ_TRAINING)
	await _step(4)
	var ring_inner := main.find_child("CenterRingInner", true, false) as MeshInstance3D
	var ring_top_y := 999.0
	if ring_inner and ring_inner.mesh is CylinderMesh:
		ring_top_y = ring_inner.global_position.y + float((ring_inner.mesh as CylinderMesh).height) * 0.5
	VfxHelper.spawn_floor_decal(main.effects_node, Vector3.ZERO, 3.5, "magma", 1.2)
	var decal_node := main.effects_node.get_node_or_null("FloorDecal") as Node3D
	var decal_y := decal_node.global_position.y if decal_node else -1.0
	_assert(
		ring_top_y < 0.025 and decal_y >= 0.06 and decal_y > ring_top_y + 0.03,
		"floor_decal_above_arena_rings",
		"ring_top=%.4f decal_y=%.4f" % [ring_top_y, decal_y]
	)

	# 34) Performance optimizations: zero-shadow VFX, cached arena reuse, style cache, and VFX cap
	var floor_before := main.find_child("CenterRingInner", true, false)
	var floor_id_before := floor_before.get_instance_id() if floor_before != null else -1
	main.start_mode(MainGame.GameMode.HQ_TRAINING)
	await _step(2)
	var floor_after := main.find_child("CenterRingInner", true, false)
	var floor_reused := (floor_after != null and floor_after.get_instance_id() == floor_id_before)
	for vc in main.effects_node.get_children():
		vc.queue_free()
	await _step(2)
	VfxHelper.spawn_slash_arc(main.effects_node, Vector3.ZERO, Vector3.RIGHT, Color.CYAN)
	VfxHelper.spawn_punch_thrust(main.effects_node, Vector3(1.0, 1.0, 0.0), Vector3.RIGHT, Color.ORANGE)
	VfxHelper.spawn_shockwave_ring(main.effects_node, Vector3.ZERO, Color.YELLOW)
	var pre_haki_children: int = main.effects_node.get_child_count()
	VfxHelper.spawn_haki_lightning(main.effects_node, Vector3(0.0, 1.0, 0.0), 3.0, 6, 0.30)
	var haki_ban_ok: bool = (main.effects_node.get_child_count() == pre_haki_children) if not VfxQualityFlags.ENABLE_ANIME_HAKI_AND_LIGHTNING else true
	for _b in 3:
		VfxHelper.spawn_slash_arc(main.effects_node, Vector3(float(_b) * 0.2, 0.5, 0.0), Vector3.RIGHT, Color.ORANGE)
		VfxHelper.spawn_punch_thrust(main.effects_node, Vector3(1.0, 1.0 + float(_b) * 0.1, 0.0), Vector3.RIGHT, Color.ORANGE)
		VfxHelper.spawn_shockwave_ring(main.effects_node, Vector3(0.0, 0.1 * float(_b), 0.0), Color.YELLOW)
	var vfx_shadow_off := true
	var vfx_mesh_count := 0
	var stack: Array[Node] = [main.effects_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for ch in cur.get_children():
			stack.push_back(ch)
			if ch is MeshInstance3D:
				vfx_mesh_count += 1
				if (ch as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
					vfx_shadow_off = false
	var sky_island := main.find_child("SkyIslandTop_0", true, false) as MeshInstance3D
	var bg_shadow_off := (sky_island != null and sky_island.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var sun := main.find_child("SunLight", true, false) as DirectionalLight3D
	var sun_ortho := (sun != null and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL)
	SfxHelper.prewarm()
	var st_cfg_1 := CharacterStyleData.get_style_config(CharacterStyleData.StyleId.BRAWLER)
	var st_cfg_2 := CharacterStyleData.get_style_config(CharacterStyleData.StyleId.BRAWLER)
	var style_ok := (st_cfg_1.size() > 0 and st_cfg_1 == st_cfg_2)
	for _k in 80:
		VfxHelper.spawn_burst(main.effects_node, Vector3.ZERO, Color.WHITE, 0.2, 1.2, 0.4)
	var cap_ok: bool = main.effects_node.get_child_count() <= VfxHelper.MAX_ACTIVE_VFX + 4
	_assert(
		floor_reused and vfx_shadow_off and haki_ban_ok and vfx_mesh_count >= 10 and bg_shadow_off and sun_ortho and style_ok and cap_ok,
		"perf_optimizations_and_zero_shadow_vfx",
		"reused=%s vfx_shad_off=%s haki_ban=%s cnt=%d bg_off=%s ortho=%s style=%s cap=%s(%d)" % [str(floor_reused), str(vfx_shadow_off), str(haki_ban_ok), vfx_mesh_count, str(bg_shadow_off), str(sun_ortho), str(style_ok), str(cap_ok), main.effects_node.get_child_count()]
	)

	# 35) 5-tier hitstop + victim micro-shake, Ground Bounce, and Wall Bounce
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)
	player = main.get_node("Player")
	enemy = main.get_node("EnemyAI")
	var hs_order_ok: bool = (
		FighterBase.HITSTOP_GUARD < FighterBase.HITSTOP_LIGHT
		and FighterBase.HITSTOP_LIGHT < FighterBase.HITSTOP_HEAVY
		and FighterBase.HITSTOP_HEAVY < FighterBase.HITSTOP_FINISHER
		and FighterBase.HITSTOP_FINISHER < FighterBase.HITSTOP_ULTIMATE
	)
	# Every fighter is a 3-body morph now (match start re-applies the My Page body); pin it so the
	# 3-body bounce/wall rules below are exercised deterministically.
	player.equip_body_morph(BodyMorphData.BODY_BALANCED, true)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.5, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	await _step(6)
	enemy.receive_hit(player, 16.0, Vector3.RIGHT, 12.0, -5.5, 0.85, Color.ORANGE, false, true, false, true, 8.2)
	var shake_armed: bool = enemy._hitstop_shake_amp > 0.02 and enemy._hitstop_timer >= FighterBase.HITSTOP_HEAVY
	# d7be20d 2-stage ground bound: Phase A holds velocity.y = 0 on the floor for
	# BOUND_COMPRESS_HOLD_SEC, Phase B rebounds at clamp(bounce_vy, 9.0, 11.8).
	var bounce_phase_a: bool = enemy._ground_bounce_done and enemy._bound_rebound_pending and absf(enemy.velocity.y) < 0.01 and enemy._airborne_chase_grace_timer > 0.0
	var bounce_rebound_vy := 0.0
	for _bf in 30:
		await _step(1)
		bounce_rebound_vy = maxf(bounce_rebound_vy, enemy.velocity.y)
		if bounce_rebound_vy > 0.5 and not enemy._bound_rebound_pending:
			break
	var bounce_ok: bool = bounce_phase_a and bounce_rebound_vy >= 9.0 and bounce_rebound_vy <= 11.8
	await _step(12)
	var shake_reset_ok: bool = enemy.visual_root.position.length() < 0.001
	# Wall hit against NorthRailWall (dynamic ArenaBuilder.ARENA_HALF_Z). d7be20d: a 3-body
	# attacker's wall hit is a WALL SPLAT (stick 0.16s at zero velocity, then peel off the wall
	# with velocity.y 5.4 into a knockdown), not the old instant wall-bounce rebound.
	var north_wall_z := -ArenaBuilder.ARENA_HALF_Z + 0.35
	player.reset_for_match(Vector3(0.0, 0.05, north_wall_z + 2.95), Vector3.FORWARD)
	enemy.reset_for_match(Vector3(0.0, 0.05, north_wall_z + 1.35), Vector3.BACK)
	enemy._ai_attack_cooldown = 99.0
	await _step(6)
	var wb_hp_pre: float = enemy.hp
	enemy.receive_hit(player, 18.0, Vector3.FORWARD, 18.0, 4.0, 0.90, Color.ORANGE, false, true)
	var ws_stuck := false
	var ws_peeled := false
	var ws_peel_kz := 0.0
	var ws_peel_vy := 0.0
	for _wf in 48:
		await _step(1)
		if enemy._wall_splat_stick_timer > 0.0 and enemy.velocity.length() < 0.01 and enemy.knockback_vel.length() < 0.01:
			ws_stuck = true
		elif ws_stuck and enemy._wall_splat_stick_timer <= 0.0:
			ws_peeled = true
			ws_peel_kz = enemy.knockback_vel.z
			ws_peel_vy = enemy.velocity.y
			break
	var wb_ok: bool = (
		enemy._wall_bounce_cd > 0.0 and enemy._victim_combo_ext_kind == "wall_splat"
		and ws_stuck and ws_peeled and ws_peel_kz >= 2.5 and ws_peel_vy > 3.5
		and enemy._pending_knockdown and enemy.hp < wb_hp_pre
	)
	_assert(
		hs_order_ok and shake_armed and bounce_ok and shake_reset_ok and wb_ok,
		"hitstop_tiers_2stage_bounce_and_wall_splat",
		"hs=%s shake=%s bounce=%s(A=%s vyB=%.2f) reset=%s ws=%s(cd=%.2f kind=%s stuck=%s peel=%s kz=%.2f vy=%.2f)" % [str(hs_order_ok), str(shake_armed), str(bounce_ok), str(bounce_phase_a), bounce_rebound_vy, str(shake_reset_ok), str(wb_ok), enemy._wall_bounce_cd, enemy._victim_combo_ext_kind, str(ws_stuck), str(ws_peeled), ws_peel_kz, ws_peel_vy]
	)

	# 36) Flagship 5 (Kaido, Luffy, Naruto, Itachi, Yasuo): C->C->C->X, cx->Z+XC cancel, D+C->X, V+X->Z+XC
	var flagship_cases: Array = [
		[CharacterStyleData.AccessoryId.OP_KAIDO, "z_kaido_flaming_dragon"],
		[CharacterStyleData.AccessoryId.RUBBER_FIST, "z_gatling"],
		[CharacterStyleData.AccessoryId.RASENGAN_SCROLL, "z_rasenshuriken"],
		[CharacterStyleData.AccessoryId.NARUTO_ITACHI, "z_susanoo"],
		[CharacterStyleData.AccessoryId.LOL_YASUO, "z_last_breath"],
	]
	var flagship_all_ok := true
	var flagship_detail := ""
	var prev_brain := (enemy as EnemyAIFighter).brain_mode if enemy is EnemyAIFighter else EnemyAIFighter.BrainMode.FIGHT
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	for fc in flagship_cases:
		var acc_id: CharacterStyleData.AccessoryId = fc[0]
		var exp_ult: String = fc[1]
		var prof := CharacterStyleData.get_flagship_combo_profile(acc_id)
		var prof_ok: bool = CharacterStyleData.is_flagship_accessory(acc_id) and not prof.is_empty()

		# (a) C1 -> C2 -> C3 -> X (cx_branch) -> Z+XC hit-cancel!
		player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
		player.equip_accessory(acc_id)
		player.mp = 100.0
		enemy.max_hp = 300.0
		enemy.hp = 300.0
		await _step(6)
		player.try_weak_attack() # C1
		var saw_c2 := false
		var saw_c3 := false
		var saw_cx := false
		var saw_ult := false
		for _f in 120:
			await _step(1)
			var mid: String = str(player._active_move.get("id", ""))
			if mid == "c1" and player._attack_landed_this_move and not saw_c2:
				player.try_weak_attack()
			elif mid == "c2":
				saw_c2 = true
				if player._attack_landed_this_move and not saw_c3:
					player.try_weak_attack()
			elif mid == "c3":
				saw_c3 = true
				if player._attack_landed_this_move and not saw_cx:
					player.try_strong_attack()
			elif mid == "cx_branch":
				saw_cx = true
				if player._attack_landed_this_move and not saw_ult:
					player.try_special_skill()
			elif mid == exp_ult:
				saw_ult = true
				break
		await _step(46)
		var ult_end_hp: float = enemy.hp
		var ult_dmg_ok: bool = ult_end_hp <= 288.0

		# (b) D+C non-knockdown starter -> X (cx_branch) cancel
		player.reset_for_match(Vector3(-1.4, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(0.6, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		enemy.hp = 300.0
		await _step(6)
		player.start_dash()
		player.try_weak_attack() # D+C
		var dc_no_kd := false
		var dc_to_cx := false
		for _f in 60:
			await _step(1)
			var mid: String = str(player._active_move.get("id", ""))
			if mid == "d_c" and player._attack_landed_this_move and not dc_to_cx:
				dc_no_kd = (enemy.state == FighterBase.State.STUNNED and not enemy._pending_knockdown)
				player.try_strong_attack()
			elif mid == "cx_branch":
				dc_to_cx = true
				break

		# (c) V+X (air_dive) bounce -> Z+XC cancel
		player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(0.5, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 99.0
		player.mp = 100.0
		enemy.hp = 300.0
		await _step(6)
		player.try_jump()
		await _step(5)
		player.try_strong_attack() # V+X
		var vx_bounce := false
		var vx_to_ult := false
		for _f in 70:
			await _step(1)
			var mid: String = str(player._active_move.get("id", ""))
			if enemy._ground_bounce_done:
				vx_bounce = true
			if mid == "air_x" and player._attack_hit_done and not vx_to_ult:
				player.try_special_skill()
			elif mid == exp_ult:
				vx_to_ult = true
				break

		if not (prof_ok and saw_c2 and saw_c3 and saw_cx and saw_ult and ult_dmg_ok and dc_no_kd and dc_to_cx and vx_bounce and vx_to_ult):
			flagship_all_ok = false
			flagship_detail += "[acc=%d prof=%s c2=%s c3=%s cx=%s ult=%s hp=%.1f dc=%s/%s vx=%s/%s] " % [
				int(acc_id), str(prof_ok), str(saw_c2), str(saw_c3), str(saw_cx), str(saw_ult), ult_end_hp, str(dc_no_kd), str(dc_to_cx), str(vx_bounce), str(vx_to_ult)
			]

	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(prev_brain)
	enemy.max_hp = 100.0
	_assert(flagship_all_ok, "flagship_5_combo_chains_and_cancels", flagship_detail)

	# 37) SfxHelper punchy layered waveforms for light/heavy/critical/guard/awakening/bounce
	var sfx_keys := [
		"hit_light", "hit_heavy", "hit_critical", "guard", "guard_break",
		"awakening", "awakening_stage2", "ground_bounce", "wall_bounce", "cancel_flash"
	]
	var sfx_all_ok := true
	var sfx_detail := ""
	var sfx_sizes: Dictionary = {}
	for k in sfx_keys:
		var wav := SfxHelper._get_stream(k)
		var peak := 0
		if wav != null and wav.data.size() >= 4:
			var n_samp := wav.data.size() / 2
			for i in range(0, n_samp, 4):
				var lo := int(wav.data[i * 2])
				var hi := int(wav.data[i * 2 + 1])
				var val := lo | (hi << 8)
				if val >= 32768:
					val -= 65536
				peak = maxi(peak, absi(val))
			sfx_sizes[k] = wav.data.size()
		if wav == null or wav.format != AudioStreamWAV.FORMAT_16_BITS or wav.mix_rate != SfxHelper.SAMPLE_RATE or peak < 8000:
			sfx_all_ok = false
			sfx_detail += "[%s peak=%d size=%d] " % [k, peak, wav.data.size() if wav else -1]
	var dur_order_ok: bool = (
		int(sfx_sizes.get("hit_light", 0)) < int(sfx_sizes.get("hit_heavy", 0))
		and int(sfx_sizes.get("hit_heavy", 0)) < int(sfx_sizes.get("hit_critical", 0))
		and int(sfx_sizes.get("hit_critical", 0)) < int(sfx_sizes.get("awakening", 0))
	)
	_assert(sfx_all_ok and dur_order_ok, "sfx_helper_punchy_waveforms", "%s order=%s sizes=%s" % [sfx_detail, str(dur_order_ok), str(sfx_sizes)])

	# 38) MP non-perpetual-motion, per-move MP gain cap, and defender MP gain on hit
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(6)
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false
	player.reset_for_match(Vector3(-0.9, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.9, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.mp = 50.0
	enemy.mp = 50.0
	enemy.max_hp = 200.0
	enemy.hp = 200.0
	await _step(4)
	var exp_spec_cost: float = player._get_special_cost(false, false)
	player.try_special_skill() # Flame Rush (4-hit special, ZERO MP refund!)
	var mp_after_cast: float = player.mp
	await _step(45)
	var mp_after_special_hits: float = player.mp
	var enemy_mp_after_hit: float = enemy.mp
	_assert(
		absf(mp_after_cast - (50.0 - exp_spec_cost)) < 0.35 and mp_after_special_hits <= mp_after_cast + 0.01 and enemy.hp <= 193.5 and is_equal_approx(enemy_mp_after_hit, 50.0),
		"mp_special_no_refund_and_defender_zero_gain",
		"cast=%.2f exp=%.2f after=%.2f enemy_hp=%.1f enemy_mp=%.2f" % [mp_after_cast, 50.0 - exp_spec_cost, mp_after_special_hits, enemy.hp, enemy_mp_after_hit]
	)

	# Multi-hit basic move (Zoro C2 = 2 hits) grants MP at most once per attack (+2.5 weak hit)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	player.mp = 40.0
	enemy.hp = 200.0
	await _step(4)
	player.try_weak_attack() # C1 (+2.5 MP)
	for _f in 25:
		await _step(1)
		if player._attack_landed_this_move:
			break
	var mp_pre_c2: float = player.mp
	player.try_weak_attack() # C2 (2 hits -> should gain +2.5 once, NOT +5.0)
	for _f in 30:
		await _step(1)
		if str(player._active_move.get("id", "")) == "c2" and player._multi_hit_stage >= 2:
			break
	await _step(4)
	var mp_post_c2: float = player.mp
	_assert(
		mp_post_c2 >= mp_pre_c2 + 2.4 and mp_post_c2 < mp_pre_c2 + 3.2,
		"mp_multihit_basic_capped_once_per_move",
		"pre=%.2f post=%.2f stage=%d" % [mp_pre_c2, mp_post_c2, player._multi_hit_stage]
	)

	# 39) HQ Training guarantees true instant infinite MP across specials & aim skills
	main.start_mode(MainGame.GameMode.HQ_TRAINING)
	await _step(4)
	player.reset_for_match(Vector3(-1.5, 0.05, 0.0), Vector3.RIGHT)
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	player.try_special_skill()
	var train_mp_after_ult: float = player.mp
	await _step(4)
	player.state = FighterBase.State.IDLE
	player.try_aim_strong()
	var train_mp_after_aimx: float = player.mp
	_assert(
		player.training_infinite_mp and is_equal_approx(train_mp_after_ult, 100.0) and is_equal_approx(train_mp_after_aimx, 100.0),
		"hq_training_true_infinite_mp",
		"inf=%s ult_mp=%.1f aimx_mp=%.1f" % [str(player.training_infinite_mp), train_mp_after_ult, train_mp_after_aimx]
	)

	# Switch back to 1v1 Duel for remaining combat checks
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(4)
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

	# 40) MP shortfall feedback & no mid-combo cancel + misfire / fallback
	player.reset_for_match(Vector3(-0.8, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.8, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.mp = 5.0
	await _step(4)
	player.try_weak_attack()
	var c1_before := str(player._active_move.get("id", ""))
	player.try_special_skill() # Low MP must NOT cancel active C1!
	var stayed_c1 := str(player._active_move.get("id", "")) == "c1"
	var got_feedback := player._no_mp_feedback_cd > 0.0
	await _step(54)
	player.mp = 5.0
	player.try_special_skill() # From neutral with low MP -> explicit misfire (not silent idle, not real ult)
	var misfire_ok := str(player._active_move.get("id", "")) == "mp_misfire"
	await _step(38)
	player._combo_step = 0
	player._combo_kind = ""
	player._combo_reset_timer = 0.0
	player.mp = 2.0
	player.try_aim_weak() # Low MP Z+C safe fallback to C1
	var aimc_fallback_ok := str(player._active_move.get("id", "")) == "c1"
	_assert(
		c1_before == "c1" and stayed_c1 and got_feedback and misfire_ok and aimc_fallback_ok,
		"mp_insufficient_feedback_and_no_cancel",
		"stayed=%s fb=%s misfire=%s aimc=%s" % [str(stayed_c1), str(got_feedback), str(misfire_ok), str(aimc_fallback_ok)]
	)

	# 41) Z+XC 1-frame skew debounce avoids double MP spend + X+C avoids combo/item pollution + client platform guard
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.0, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.mp = 100.0
	player.input_blocked = false
	await _step(4)
	# (a) Z held + C on frame 0 + X on frame 1 -> single Z+XC spend (70 MP left, NOT 58 MP!)
	Input.action_press("skill_special")
	var ev_z := InputEventAction.new()
	ev_z.action = "skill_special"
	ev_z.pressed = true
	player._unhandled_input(ev_z)
	Input.action_press("attack_weak")
	var ev_c1 := InputEventAction.new()
	ev_c1.action = "attack_weak"
	ev_c1.pressed = true
	player._unhandled_input(ev_c1)
	await _step(1)
	Input.action_press("attack_strong")
	var ev_x1 := InputEventAction.new()
	ev_x1.action = "attack_strong"
	ev_x1.pressed = true
	player._unhandled_input(ev_x1)
	await _step(2)
	var zxc_id := str(player._active_move.get("id", ""))
	var zxc_mp := player.mp
	Input.action_release("skill_special")
	Input.action_release("attack_weak")
	Input.action_release("attack_strong")
	await _step(40)

	# (b) X+C 1-frame skew beside FieldItem -> enters GUARD without advancing _combo_step or picking up item!
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	player.mp = 100.0
	var item_skew := FieldItem.new()
	main.add_child(item_skew)
	item_skew.setup(FieldItem.ItemType.POWER_BAT)
	item_skew.global_position = Vector3(-1.7, 0.45, 0.0)
	item_skew._grounded = true
	await _step(3)
	Input.action_press("attack_weak")
	var ev_c2 := InputEventAction.new()
	ev_c2.action = "attack_weak"
	ev_c2.pressed = true
	player._unhandled_input(ev_c2)
	await _step(1)
	Input.action_press("attack_strong")
	var ev_x2 := InputEventAction.new()
	ev_x2.action = "attack_strong"
	ev_x2.pressed = true
	player._unhandled_input(ev_x2)
	await _step(2)
	var xc_guarded := (player.state == FighterBase.State.GUARD)
	var xc_no_combo := (player._combo_step == 0)
	var xc_no_pickup := (player.held_item_type == -1)
	Input.action_release("attack_weak")
	Input.action_release("attack_strong")
	if is_instance_valid(item_skew):
		item_skew.queue_free()

	# (c) Client platform ground raycast works on elevated platform (y > 0.35) and fails in mid-air
	player.reset_for_match(Vector3(-8.0, 4.0, 0.0), Vector3.RIGHT)
	await _step(35)
	var plat_grounded: bool = (player as PlayerFighter)._is_client_grounded() and player.global_position.y > 0.5
	player.global_position = Vector3(0.0, 3.8, 0.0)
	player.velocity = Vector3.ZERO
	await _step(1)
	var air_not_grounded: bool = not (player as PlayerFighter)._is_client_grounded()
	var exp_zxc_left: float = 100.0 - player._get_special_cost(false, false)
	_assert(
		zxc_id == "z_emperor" and zxc_mp >= exp_zxc_left - 0.1 and zxc_mp <= exp_zxc_left + 1.0 and xc_guarded and xc_no_combo and xc_no_pickup and plat_grounded and air_not_grounded,
		"chord_debounce_and_platform_guard",
		"zxc=%s mp=%.1f exp=%.1f xc=%s/%s/%s plat=%s air=%s" % [zxc_id, zxc_mp, exp_zxc_left, str(xc_guarded), str(xc_no_combo), str(xc_no_pickup), str(plat_grounded), str(air_not_grounded)]
	)

	# 42) Strict 1-hit OTG down-hit limit (no infinite OTG loops!)
	# d7be20d strict OTG gate: only a DOWNED victim in hit_state DOWNED_OTG_PICKUP with an open
	# _otg_window_timer takes ONE hit, and only from an otg_capable/hits_downed move (Heavy C3 etc).
	# So knock down through the real _enter_downed_state path (heavy attacker -> 0.90s window).
	player.equip_body_morph(BodyMorphData.BODY_HEAVY, true)
	player.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.5, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	await _step(6)
	var otg_c_chain: Array = player._get_c_combo_chain()
	var otg_plain_mv: Dictionary = otg_c_chain[0]
	var otg_move: Dictionary = otg_c_chain[2]
	enemy.hp = 100.0
	enemy._last_attacker = player
	enemy._enter_downed_state(false, enemy.global_position)
	var otg_gate_open: bool = enemy.state == FighterBase.State.DOWNED and enemy.hit_state == FighterBase.HitState.DOWNED_OTG_PICKUP and is_equal_approx(enemy._otg_window_timer, FighterBase.HEAVY_OTG_PICKUP_WINDOW_SEC)
	player._active_move = otg_plain_mv
	var otg0_plain := enemy.receive_hit(player, 10.0, Vector3.RIGHT, 4.0, 2.0, 0.4, Color.RED)
	player._active_move = otg_move
	var otg1 := enemy.receive_hit(player, 10.0, Vector3.RIGHT, 4.0, 2.0, 0.4, Color.RED)
	var otg2_imm := enemy.receive_hit(player, 10.0, Vector3.RIGHT, 4.0, 2.0, 0.4, Color.RED)
	await _step(28)
	var otg3_after := enemy.receive_hit(player, 10.0, Vector3.RIGHT, 4.0, 2.0, 0.4, Color.RED)
	player._active_move = {}
	_assert(
		otg_gate_open and bool(otg_move.get("otg_capable", false) or otg_move.get("hits_downed", false)) and not otg0_plain and otg1 and not otg2_imm and not otg3_after,
		"strict_single_hit_otg_limit",
		"gate=%s(hs=%d win=%.2f) plain=%s h1=%s h2=%s h3=%s state=%d" % [str(otg_gate_open), int(enemy.hit_state), enemy._otg_window_timer, str(otg0_plain), str(otg1), str(otg2_imm), str(otg3_after), enemy.state]
	)

	# 43) Void Ukemi blocked & blink cliff clamp keeps blinker over ground
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	player.global_position = Vector3(40.0, 0.4, 0.0)
	player.velocity = Vector3(0.0, -4.0, 0.0)
	player.state = FighterBase.State.STUNNED
	player._pending_knockdown = true
	player._ukemi_timer = 0.25
	player.try_jump()
	var void_ukemi_blocked := (player.state == FighterBase.State.STUNNED)

	player.reset_for_match(Vector3(ArenaBuilder.ARENA_HALF_X - 3.5, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(ArenaBuilder.ARENA_HALF_X - 0.3, 0.05, 0.0), Vector3.LEFT)
	await _step(4)
	var cliff_behind := enemy.global_position - enemy.facing_dir * 1.45
	var clamped_blink := player._find_safe_blink_pos(enemy.global_position, cliff_behind)
	_assert(
		void_ukemi_blocked and clamped_blink.x <= ArenaBuilder.ARENA_HALF_X + 0.1,
		"void_ukemi_blocked_and_safe_blink",
		"void_blocked=%s blink_x=%.2f half=%.2f" % [str(void_ukemi_blocked), clamped_blink.x, ArenaBuilder.ARENA_HALF_X]
	)

	# 44) Ranged/AoE guard direction uses incoming travel vector + locked aim point matches telegraph
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-3.0, 0.05, 0.0), Vector3.RIGHT)
	await _step(4)
	player.facing_dir = Vector3.RIGHT
	player.try_guard(true)
	var hp_guard_pre := player.hp
	# Attacker body is behind player, but projectile/AoE strikes from the front (kb_dir LEFT => -flat_dir RIGHT)
	var blocked_ranged := player.receive_hit(enemy, 15.0, Vector3.LEFT, 10.0, 2.0, 0.5, Color.CYAN, false, false, false, false, 8.0, true)
	var ranged_guard_ok := blocked_ranged and player.state == FighterBase.State.GUARD and is_equal_approx(player.hp, hp_guard_pre - 3.0)

	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(3.0, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
	player.mp = 100.0
	await _step(4)
	player._aim_locked_target = enemy
	player._aim_was_active = true
	player.aim_cursor_pos = enemy.global_position
	var expected_lock := enemy.global_position
	player.try_special_skill() # windup snapshot!
	enemy.global_position = Vector3(11.0, 0.05, 0.0)
	await _step(2)
	var aim_locked_ok := player._get_locked_aim_point(6.0).distance_to(expected_lock) < 0.25
	_assert(
		ranged_guard_ok and aim_locked_ok,
		"ranged_guard_and_locked_aim_point",
		"r_guard=%s aim_lock=%s" % [str(ranged_guard_ok), str(aim_locked_ok)]
	)

	# 45) Item pickup priority ignores combo >= 1, SPD/JMP reflect stats, and character bible showcase updates
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	var combo_item := FieldItem.new()
	main.add_child(combo_item)
	combo_item.setup(FieldItem.ItemType.POWER_BAT)
	combo_item.global_position = Vector3(0.35, 0.45, 0.0)
	combo_item._grounded = true
	await _step(3)
	player._combo_kind = "c"
	player._combo_step = 1
	player._combo_reset_timer = 0.6
	player.try_weak_attack()
	var combo_no_steal := (player.held_item_type == -1 and player.state == FighterBase.State.ATTACK)
	if is_instance_valid(combo_item):
		combo_item.queue_free()

	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	var high_spd := player.get_speed_mult()
	var high_jmp := player.get_jump_mult()
	player.equip_accessory(CharacterStyleData.AccessoryId.GRAVITY_HAMMER)
	var low_spd := player.get_speed_mult()
	var low_jmp := player.get_jump_mult()
	var spd_jmp_ok := (high_spd > low_spd and high_jmp > low_jmp and low_spd > 0.5)

	var esper_cfg := CharacterStyleData.get_style_config(CharacterStyleData.StyleId.ESPER)
	var esper_x_chase_ok := not (esper_cfg.get("x_chase", []) as Array).is_empty()

	player.apply_style(CharacterStyleData.StyleId.WIND_SAMURAI, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	var wind_c4 := player._get_accessory_basic_move(player.style_cfg["c_combo"][3], "c", 3)
	var ronin_x_chain := player._get_x_combo_chain()
	var ronin_ok := bool(wind_c4.get("opens_chase", false)) and bool(ronin_x_chain[2].get("causes_bounce", false)) and float(ronin_x_chain[2].get("kb_horiz", 0.0)) >= 5.5

	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	var drake_c5 := player._get_accessory_basic_move(player.style_cfg["c_combo"][4], "c", 4)
	player.is_awakened = true
	player.awakening_stage = 2
	var drake_s2_c2 := player._get_accessory_basic_move(player.style_cfg["c_combo"][1], "c", 1)
	var drake_s2_x3: Dictionary = player._get_x_combo_chain()[2]
	var drake_bible_ok := bool(drake_c5.get("causes_bounce", false)) and int(drake_s2_c2.get("hits", 1)) >= 2 and bool(drake_s2_x3.get("breaks_guard", false))
	player.is_awakened = false
	player.awakening_stage = 0

	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	var ls_c5 := player._get_accessory_basic_move(player.style_cfg["c_combo"][4], "c", 4)
	var ls_dx := player._get_accessory_basic_move(player.style_cfg["d_x"], "d_x", 0)
	var leesin_ok := bool(ls_c5.get("opens_chase", false)) and float(ls_c5.get("kb_horiz", 0.0)) >= 5.0 and bool(ls_dx.get("opens_chase", false)) and float(ls_dx.get("kb_vert", 0.0)) >= 8.4 and float(ls_dx.get("kb_horiz", 0.0)) <= 1.0

	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 99.0
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_YASUO)
	player.mp = 100.0
	await _step(4)
	player.try_weak_attack()
	for _f in 22:
		await _step(1)
		if player._yasuo_q_stacks >= 1:
			break
	player.try_weak_attack()
	for _f in 25:
		await _step(1)
		if player._yasuo_q_stacks >= 2:
			break
	var yasuo_stacked := (player._yasuo_q_stacks == 2)
	await _step(14)
	player.state = FighterBase.State.IDLE
	player.try_aim_weak()
	var yasuo_q3_consumed := (player._yasuo_q_stacks == 0 and str(player._active_move.get("label", "")).find("Q3") != -1)
	var mp_tiered_ok := float(CharacterStyleData.get_accessory_config(CharacterStyleData.AccessoryId.OP_KAIDO).get("mp_cost", 0.0)) >= 32.0

	_assert(
		combo_no_steal and spd_jmp_ok and esper_x_chase_ok and ronin_ok and drake_bible_ok and leesin_ok and yasuo_stacked and yasuo_q3_consumed and mp_tiered_ok,
		"pickup_stats_and_bible_enhancements",
		"pick=%s stat=%s esp=%s zoro=%s kai=%s ls=%s y=%s/%s mp=%s" % [str(combo_no_steal), str(spd_jmp_ok), str(esper_x_chase_ok), str(ronin_ok), str(drake_bible_ok), str(leesin_ok), str(yasuo_stacked), str(yasuo_q3_consumed), str(mp_tiered_ok)]
	)

	# 47) Enhancement + PVE bonus vs PVP 1.0x Fair Play neutralization
	var mg: MainGame = main as MainGame
	mg.progression.add_currencies({"gold": 5000, "enhance_stones": 50, "boss_cores": 20}, false)
	# Match start re-applies the My Page 3-body loadout (7dbce76 / ui.gd bind_fighters_list), so the
	# gear that counts in a match is that body's backing accessory, not the legacy roster accessory
	# the earlier cases left equipped. Start the duel first and enhance what the fighter carries.
	mg.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(2)
	var enh_body_ok: bool = player.body_morph_id != ""
	var acc_for_enh := int(player.accessory_id)
	while mg.progression.get_enhance_level(acc_for_enh) < 4:
		var er: Dictionary = mg.progression.try_enhance_accessory(acc_for_enh, 0.0, false)
		if not bool(er.get("ok", false)):
			break
	var enh_lv: int = mg.progression.get_enhance_level(acc_for_enh)
	mg.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(2)
	var base_duel_hp := player.max_hp
	var pvp_fair_ok: bool = (enh_body_ok and enh_lv == 4 and int(player.accessory_id) == acc_for_enh and is_equal_approx(player.pve_atk_mult, 1.0) and is_equal_approx(player.pve_incoming_dmg_mult, 1.0))
	mg.start_story_chapter(PveManager.get_chapter_ids()[0])
	await _step(2)
	var pve_boost_ok: bool = (mg.pve.run_active and int(player.accessory_id) == acc_for_enh and player.pve_atk_mult > 1.08 and player.max_hp > base_duel_hp)
	_assert(
		pvp_fair_ok and pve_boost_ok,
		"pve_enhancement_and_pvp_fair_play_contract",
		"body=%s acc=%d->%d enh=%d fair=%s atk=%.2f hp=%.1f>%.1f" % [player.body_morph_id, acc_for_enh, int(player.accessory_id), enh_lv, str(pvp_fair_ok), player.pve_atk_mult, player.max_hp, base_duel_hp]
	)

	# 48) All 4 story chapters spawn Wave 4 Boss + Phase 2 transition + stagger cleanly
	var chapters_ok := true
	var ch_fail := ""
	for cid in ["ch1_pirate_raid", "ch2_kaido_descent", "ch3_akatsuki_susanoo", "ch4_lol_rift"]:
		mg.start_story_chapter(cid)
		await _step(2)
		for _w in 3:
			mg.pve.advance_story_wave()
		mg._spawn_current_pve_wave()
		await _step(2)
		var bs: Dictionary = mg.pve.get_boss_state()
		if not is_instance_valid(mg._pve_boss_fighter) or not mg._pve_boss_fighter.fighter_name.begins_with("[BOSS]") or str(bs.get("id", "")) == "":
			chapters_ok = false
			ch_fail = "%s:no_boss" % cid
			break
		if cid == "ch4_lol_rift":
			mg._pve_boss_fighter.hp = mg._pve_boss_fighter.max_hp * 0.45
			mg.pve.apply_boss_hit(mg._pve_boss_fighter.max_hp * 0.55, 18.0)
			mg._pve_boss_fighter.invincible_timer = 0.0
			await _step(2)
			var bs2: Dictionary = mg.pve.get_boss_state()
			if not bool(bs2.get("is_phase2", false)):
				chapters_ok = false
				ch_fail = "ch4:phase2_not_triggered"
				break
	_assert(chapters_ok, "pve_chapters_4_boss_and_phase2_stagger", ch_fail)

	# 49) Endless Tower wave clear -> 3-choice roguelite buff modal -> KEY_1 hotkey -> Floor 2 -> early cashout settlement
	var pre_gold: int = mg.progression.gold
	mg.start_endless_tower(1)
	await _step(3)
	for f in mg._all_fighters:
		if f != player and is_instance_valid(f):
			f.invincible_timer = 0.0
			f.stocks = 1
			f.hp = 1.0
			f.receive_hit(player, 50.0, Vector3.RIGHT, 8.0, 2.0, 0.5, Color.RED, true, true)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2800:
		await process_frame
		if mg._pve_awaiting_buff and mg.hud._pve_buff_overlay.visible:
			break
		OS.delay_msec(15)
	var modal_shown: bool = (mg._pve_awaiting_buff and mg.hud._pve_buff_overlay.visible and mg.hud._pve_buff_choices_cache.size() >= 1)
	var ev_k1 := InputEventKey.new()
	ev_k1.keycode = KEY_1
	ev_k1.pressed = true
	mg.hud._unhandled_input(ev_k1)
	await _step(3)
	var floor2_ok: bool = (not mg._pve_awaiting_buff and not mg.hud._pve_buff_overlay.visible and mg.pve.current_floor == 2 and int(mg.pve.get_aggregated_modifiers().get("buff_count", 0)) >= 1)
	for f in mg._all_fighters:
		if f != player and is_instance_valid(f):
			f.invincible_timer = 0.0
			f.stocks = 1
			f.hp = 1.0
			f.receive_hit(player, 50.0, Vector3.RIGHT, 8.0, 2.0, 0.5, Color.RED, true, true)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 2200:
		await process_frame
		if mg._pve_awaiting_buff:
			break
		OS.delay_msec(15)
	mg.finish_endless_tower_early()
	await _step(3)
	var settled_ok: bool = (mg.hud._pve_result_overlay.visible and mg.progression.gold > pre_gold and mg.progression.best_tower_floor >= 2)
	_assert(
		modal_shown and floor2_ok and settled_ok,
		"pve_tower_buff_choice_hotkey_and_settlement",
		"modal=%s f2=%s settle=%s floor=%d gold=%d->%d best=%d" % [str(modal_shown), str(floor2_ok), str(settled_ok), mg.pve.current_floor, pre_gold, mg.progression.gold, mg.progression.best_tower_floor]
	)

	# 50) All 19 accessories C1->C2->C3 actual hits + bespoke specs + windup buffer + nearby-enemy item priority
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(6)
	player = main.get_node("Player")
	enemy = main.get_node("EnemyAI")
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	var c19_all_ok := true
	var c19_fail := ""
	for acc_id in CharacterStyleData.get_all_accessory_ids():
		player.reset_for_match(Vector3(-0.65, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(0.65, 0.05, 0.0), Vector3.LEFT)
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		enemy._ai_attack_cooldown = 999.0
		player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
		player.equip_accessory(acc_id)
		enemy.max_hp = 300.0
		enemy.hp = 300.0
		await _step(6)

		var c_chain: Array = player._get_c_combo_chain()
		if c_chain.size() != 5 or str(c_chain[0].get("acc_vfx_tag", "")) == "":
			c19_all_ok = false
			c19_fail += "[acc=%d chain=%d]" % [int(acc_id), c_chain.size()]
			continue
		if str(c_chain[0].get("label", "")) == str(c_chain[1].get("label", "")) or str(c_chain[1].get("label", "")) == str(c_chain[2].get("label", "")):
			c19_all_ok = false
			c19_fail += "[acc=%d dup_lbl]" % int(acc_id)
			continue

		player.try_weak_attack() # C1
		var first_mid: String = str(player._active_move.get("id", ""))
		var first_state: int = int(player.state)
		var got_c1_hit := false
		var sent_c2 := false
		var saw_c2 := false
		var sent_c3 := false
		var saw_c3 := false
		var got_c3_hit := false
		for _f in 120:
			await _step(1)
			var mid: String = str(player._active_move.get("id", ""))
			if mid == "c1" and player._attack_landed_this_move and not sent_c2:
				got_c1_hit = true
				sent_c2 = true
				player.try_weak_attack() # C2
			elif mid == "c2":
				saw_c2 = true
				if player._attack_landed_this_move and player._multi_hit_stage >= maxi(1, int(player._active_move.get("hits", 1))) and not sent_c3:
					sent_c3 = true
					player.try_weak_attack() # C3
			elif mid == "c3":
				saw_c3 = true
				if player._attack_landed_this_move and player._multi_hit_stage >= maxi(1, int(player._active_move.get("hits", 1))):
					got_c3_hit = true
					break
		if not (got_c1_hit and saw_c2 and saw_c3 and got_c3_hit and enemy.hp <= 295.5):
			c19_all_ok = false
			c19_fail += "[acc=%d m0=%s st=%d c1=%s c2=%s c3=%s c3hit=%s hp=%.1f]" % [int(acc_id), first_mid, first_state, str(got_c1_hit), str(saw_c2), str(saw_c3), str(got_c3_hit), enemy.hp]

	# Also check ESPER/WIND_SAMURAI produce full 5-move C chains and C mashing in windup buffers into C2, plus brawl C1 beats item pickup
	player.apply_style(CharacterStyleData.StyleId.ESPER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LUX)
	var lux_esper_chain := player._get_c_combo_chain()
	player.reset_for_match(Vector3(-0.65, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.65, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy._ai_attack_cooldown = 999.0
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	var brawl_item := FieldItem.new()
	main.add_child(brawl_item)
	brawl_item.setup(FieldItem.ItemType.POWER_BAT)
	brawl_item.global_position = Vector3(-0.45, 0.45, 0.0)
	brawl_item._grounded = true
	await _step(3)
	player.try_weak_attack() # Should attack enemy instead of picking up item!
	var brawl_no_steal := (player.held_item_type == -1 and player.state == FighterBase.State.ATTACK)
	await _step(1)
	player.try_weak_attack() # Buffer during windup!
	var windup_buffered_c2 := false
	for _f in 40:
		await _step(1)
		if str(player._active_move.get("id", "")) == "c2":
			windup_buffered_c2 = true
			break
	if is_instance_valid(brawl_item):
		brawl_item.queue_free()

	_assert(
		c19_all_ok and lux_esper_chain.size() == 5 and brawl_no_steal and windup_buffered_c2,
		"all_19_accessories_c1_c2_c3_unique_and_hitting",
		"19=%s(%s) lux5=%d no_steal=%s buf_c2=%s" % [str(c19_all_ok), c19_fail, lux_esper_chain.size(), str(brawl_no_steal), str(windup_buffered_c2)]
	)

	# 51) Lee Sin authentic Q1 miss (no dash) -> Q1 hit mark (4.0s) -> Q2 recast flying kick -> E slow (3.0s 40%, no magma) -> R bowling
	player.reset_for_match(Vector3(-4.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.0, 0.05, 4.2), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy._ai_attack_cooldown = 999.0
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	player.mp = 100.0
	await _step(3)
	# (a) Manual straight Q1 aim off-target -> shoots wave, misses, NEVER dashes!
	player._aim_was_active = true
	player._aim_locked_target = null
	player.aim_cursor_pos = Vector3(4.0, 0.05, 0.0)
	player.try_aim_weak()
	var q1_id_miss: String = str(player._active_move.get("id", ""))
	await _step(24)
	var q1_miss_pos_x: float = player.global_position.x
	var q1_miss_no_dash: bool = (q1_id_miss == "a_s_leesin_q" and player.sonic_mark_target == null and player.sonic_mark_timer == 0.0 and q1_miss_pos_x < -3.0)

	# (b) Q1 hits target -> grants 4.0s mark -> Q2 recast (even at 0 MP!) chases marked target + missing HP bonus + consumes mark!
	player.reset_for_match(Vector3(-3.2, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.5, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy._ai_attack_cooldown = 999.0
	player.mp = 50.0
	enemy.max_hp = 200.0
	enemy.hp = 100.0
	await _step(3)
	player.try_aim_weak()
	for _f in 32:
		await _step(1)
		if player.sonic_mark_target == enemy and player.sonic_mark_timer > 0.0:
			break
	var q1_marked_ok: bool = (player.sonic_mark_target == enemy and player.sonic_mark_timer >= 3.2 and enemy.hp < 100.0)
	await _step(14)
	player.state = FighterBase.State.IDLE
	player.mp = 0.0 # Q2 recast costs 0 MP!
	var hp_pre_q2: float = enemy.hp
	player.try_aim_weak()
	var q2_id: String = str(player._active_move.get("id", ""))
	for _f in 32:
		await _step(1)
		if enemy.hp < hp_pre_q2 - 4.0 and player.sonic_mark_target == null:
			break
	await _step(3)
	var hp_post_q2: float = enemy.hp
	var q2_pos_x: float = player.global_position.x
	var q2_mark_left: Variant = player.sonic_mark_target
	var q2_tmr_left: float = player.sonic_mark_timer
	var q2_chased_and_consumed: bool = (
		q2_id == "a_s_leesin_q2"
		and q2_mark_left == null
		and q2_tmr_left == 0.0
		and q2_pos_x > -0.5
		and (hp_pre_q2 - hp_post_q2) >= 4.5
		and (hp_pre_q2 - hp_post_q2) <= 9.0
	)

	# (c) E Tempest / Cripple -> 3.0s 40% movement slow & NO magma decal
	player.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.2, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy._ai_attack_cooldown = 999.0
	player.mp = 100.0
	await _step(3)
	var spd_before_e: float = enemy.get_speed_mult()
	for vc in main.effects_node.get_children():
		vc.queue_free()
	await _step(1)
	player.try_aim_strong()
	await _step(14)
	var e_has_magma_decal := (main.effects_node.get_node_or_null("FloorDecal") != null)
	var spd_after_e: float = enemy.get_speed_mult()
	var e_slow_ok: bool = (
		enemy.slow_timer >= 2.2
		and is_equal_approx(enemy.slow_mult, 0.60)
		and spd_after_e <= spd_before_e * 0.62
		and not e_has_magma_decal
	)

	# (d) R Dragon's Rage -> high knockback launches primary target into bystander along flight path
	main.start_mode(MainGame.GameMode.FFA_4P)
	await _step(6)
	player = main.get_node("Player")
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	player.mp = 100.0
	var r_v1: FighterBase = main._all_fighters[1]
	var bystander: FighterBase = main._all_fighters[2]
	var f_far: FighterBase = main._all_fighters[3]
	for af in main._all_fighters:
		if af is EnemyAIFighter:
			(af as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
			(af as EnemyAIFighter)._ai_attack_cooldown = 999.0
	r_v1.reset_for_match(Vector3(-0.2, 0.05, 0.0), Vector3.LEFT)
	r_v1.max_hp = 250.0
	r_v1.hp = 250.0
	bystander.reset_for_match(Vector3(1.8, 0.05, 0.0), Vector3.LEFT)
	bystander.max_hp = 250.0
	bystander.hp = 250.0
	f_far.reset_for_match(Vector3(0.0, 0.05, -18.0), Vector3.LEFT)
	for _s in 10:
		await _step(1)
		if player.is_on_floor():
			break
	player.try_special_skill()
	await _step(34)
	var r_bowling_ok: bool = (bystander.hp < 250.0 and bystander.knockback_vel.length() > 6.0)

	_assert(
		q1_miss_no_dash and q1_marked_ok and q2_chased_and_consumed and e_slow_ok and r_bowling_ok,
		"leesin_authentic_q1_mark_q2_e_slow_and_r_bowling",
		"q1_miss=%s(pos=%.2f) mark=%s q2=%s(id=%s %.1f->%.1f pos=%.2f tmr=%.2f) e_slow=%s(%.2f->%.2f mag=%s) r_bowl=%s(v1=%.1f,pos=%s,bt=%.2f by_hp=%.1f,kb=%.1f,pos=%s)" % [
			str(q1_miss_no_dash), q1_miss_pos_x, str(q1_marked_ok), str(q2_chased_and_consumed),
			q2_id, hp_pre_q2, hp_post_q2, q2_pos_x, q2_tmr_left,
			str(e_slow_ok), spd_before_e, spd_after_e, str(e_has_magma_decal), str(r_bowling_ok),
			r_v1.hp, str(r_v1.global_position), r_v1._dragon_kick_bowling_timer,
			bystander.hp, bystander.knockback_vel.length(), str(bystander.global_position)
		]
	)

	# 52) Dash 180-degree instant reversal (+X -> 2-frame zero gap -> -X) & opposite-key overlap keep is_dashing() and D+C combo
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(6)
	player = main.get_node("Player")
	enemy = main.get_node("EnemyAI")
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		(enemy as EnemyAIFighter)._ai_attack_cooldown = 999.0
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.input_blocked = false
	_release_all_dash_inputs()
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.0, 0.05, -6.5), Vector3.BACK)
	await _step(4)

	await _sim_double_tap_dash(player, "move_right")
	await _step(6)
	var exp_dash_spd: float = FighterBase.BASE_SPEED * player.get_speed_mult() * FighterBase.DASH_SPEED_MULT
	var fwd_dash_ok: bool = player.is_dashing() and player.velocity.x >= exp_dash_spd * 0.90
	_sim_action(player, "move_right", false)
	await _step(2) # 2 frames (~0.033s) zero input while finger moves +X -> -X
	var gap_kept_dash: bool = player.is_dashing()
	_sim_action(player, "move_left", true)
	await _step(5)
	var rev_dash_ok: bool = (
		player.is_dashing()
		and player.state == FighterBase.State.DASH
		and player.facing_dir.x < -0.95
		and player.velocity.x <= -exp_dash_spd * 0.95
	)
	var rev_vel_x: float = player.velocity.x
	var rev_face_x: float = player.facing_dir.x
	player.try_weak_attack()
	var rev_dc_ok: bool = (player.state == FighterBase.State.ATTACK and str(player._active_move.get("id", "")) == "d_c" and player.facing_dir.x < -0.95)
	_release_all_dash_inputs()
	await _step(24)

	# Also verify simultaneous opposite key overlap (holding +X and pressing -X -> 2 frames zero axis -> releasing +X) while dashing
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	await _step(3)
	await _sim_double_tap_dash(player, "move_right")
	await _step(5)
	_sim_action(player, "move_left", true) # both +X and -X held => Input.get_axis == 0
	await _step(2)
	_sim_action(player, "move_right", false)
	await _step(5)
	var overlap_rev_ok: bool = player.is_dashing() and player.velocity.x <= -exp_dash_spd * 0.95
	_release_all_dash_inputs()
	_assert(
		fwd_dash_ok and gap_kept_dash and rev_dash_ok and rev_dc_ok and overlap_rev_ok,
		"dash_180_reversal_and_gap_grace",
		"fwd=%s gap=%s rev=%s(vx=%.2f/%.2f fx=%.2f) dc=%s overlap=%s" % [
			str(fwd_dash_ok), str(gap_kept_dash), str(rev_dash_ok), rev_vel_x, -exp_dash_spd, rev_face_x, str(rev_dc_ok), str(overlap_rev_ok)
		]
	)

	# 53) Dash 90-degree continuous turns (Up -> Right -> Down -> Left) & RemotePlayer 180-degree sync
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.FORWARD)
	await _step(3)
	await _sim_double_tap_dash(player, "move_up")
	await _step(6)
	var turn90_ok: bool = player.is_dashing() and player.velocity.z <= -exp_dash_spd * 0.90
	var turn90_fail := "" if turn90_ok else "up(st=%d vz=%.2f)" % [player.state, player.velocity.z]
	var turn_steps := [
		["move_up", "move_right", Vector3.RIGHT],
		["move_right", "move_down", Vector3.BACK],
		["move_down", "move_left", Vector3.LEFT],
	]
	for ts in turn_steps:
		_sim_action(player, ts[0], false)
		await _step(2)
		_sim_action(player, ts[1], true)
		await _step(5)
		var exp_dir: Vector3 = ts[2]
		var proj_spd: float = Vector3(player.velocity.x, 0.0, player.velocity.z).dot(exp_dir)
		if not (player.is_dashing() and proj_spd >= exp_dash_spd * 0.90):
			turn90_ok = false
			turn90_fail += " %s(st=%d proj=%.2f)" % [ts[1], player.state, proj_spd]
	_release_all_dash_inputs()

	var rem_dash := RemotePlayerFighter.new()
	main.add_child(rem_dash)
	rem_dash.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	await _step(4)
	rem_dash.apply_remote_input({"mx": 1.0, "mz": 0.0, "dash": true, "guard": false, "aim": false, "acts": ["dash"]})
	await _step(6)
	rem_dash.apply_remote_input({"mx": 0.0, "mz": 0.0, "dash": false, "guard": false, "aim": false, "acts": []})
	await _step(2)
	rem_dash.apply_remote_input({"mx": -1.0, "mz": 0.0, "dash": true, "guard": false, "aim": false, "acts": []})
	await _step(5)
	var rem_rev_ok: bool = rem_dash.is_dashing() and rem_dash.velocity.x <= -exp_dash_spd * 0.90
	var rem_vx: float = rem_dash.velocity.x
	var rem_st: int = int(rem_dash.state)
	rem_dash.queue_free()
	_assert(
		turn90_ok and rem_rev_ok,
		"dash_90_continuous_turns_and_remote_sync",
		"turn90=%s(%s) rem=%s(st=%d vx=%.2f)" % [str(turn90_ok), turn90_fail, str(rem_rev_ok), rem_st, rem_vx]
	)

	# 54) Releasing all direction keys for 0.15s+ cleanly exits dash into BRAKE -> IDLE
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	await _step(3)
	await _sim_double_tap_dash(player, "move_right")
	await _step(6)
	var was_dashing_pre_rel: bool = player.is_dashing()
	_release_all_dash_inputs()
	await _step(10) # 10 * 1/60 = 0.167s >= 0.15s
	var exited_dash_ok: bool = not player.is_dashing() and player.state != FighterBase.State.DASH
	var st_after_150ms: int = int(player.state)
	await _step(12)
	var settled_idle_ok: bool = player.state == FighterBase.State.IDLE and Vector2(player.velocity.x, player.velocity.z).length() < 0.5
	_assert(
		was_dashing_pre_rel and exited_dash_ok and settled_idle_ok,
		"dash_full_release_stops_cleanly",
		"pre=%s exited=%s(st=%d) idle=%s(st=%d spd=%.2f)" % [
			str(was_dashing_pre_rel), str(exited_dash_ok), st_after_150ms, str(settled_idle_ok), int(player.state), Vector2(player.velocity.x, player.velocity.z).length()
		]
	)

	# 55) Exhaustive 19-accessory combo/motion/socket/hit-reaction synchronization regression
	var sync_failures := []
	for acc_id_sync in CharacterStyleData.AccessoryId.values():
		player.reset_for_match(Vector3(-0.45, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(0.45, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 999.0
		player.equip_accessory(acc_id_sync)
		await _step(2)
		var cc: Array = player._get_c_combo_chain()
		if cc.size() != 5:
			sync_failures.append("acc%d:c_len=%d" % [int(acc_id_sync), cc.size()])
			continue
		var s0: String = str(cc[0].get("motion_style", ""))
		var s1: String = str(cc[1].get("motion_style", ""))
		var s2: String = str(cc[2].get("motion_style", ""))
		if s0 == "" or s0 == s1 or s1 == s2 or s0 == s2:
			sync_failures.append("acc%d:c1_c3=%s/%s/%s" % [int(acc_id_sync), s0, s1, s2])
		# Live C1 hit -> verify defender hit_reaction syncs to c1.hit_reaction_kind
		player._start_move(cc[0], "c")
		var xf_c1: Transform3D = player._get_attack_emit_transform()
		if not xf_c1.origin.is_finite():
			sync_failures.append("acc%d:c1_emit_nan" % int(acc_id_sync))
		await _step(6)
		enemy.receive_hit(player, float(cc[0].get("damage", 10.0)), Vector3.RIGHT, float(cc[0].get("kb_horiz", 2.0)), float(cc[0].get("kb_vert", 0.0)), float(cc[0].get("hitstun", 0.45)), Color.WHITE, false, false, false, false, 8.0, false)
		var got_r1: String = str(enemy.sd_rig._hit_reaction_kind)
		var exp_r1: String = str(cc[0].get("hit_reaction_kind", "light"))
		if got_r1 != exp_r1:
			sync_failures.append("acc%d:c1_react=%s!=%s" % [int(acc_id_sync), got_r1, exp_r1])
		# Live X2 launch hit -> verify defender hit_reaction syncs to launch
		enemy.reset_for_match(Vector3(0.45, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 999.0
		var xc: Array = player._get_x_combo_chain()
		player._start_move(xc[1], "x")
		await _step(6)
		enemy.receive_hit(player, float(xc[1].get("damage", 13.0)), Vector3.RIGHT, 1.6, 9.6, 0.98, Color.WHITE, false, false, true, false, 8.0, false)
		var got_x2: String = str(enemy.sd_rig._hit_reaction_kind)
		if got_x2 != "launch":
			sync_failures.append("acc%d:x2_react=%s!=launch" % [int(acc_id_sync), got_x2])
	_assert(sync_failures.is_empty(), "all_19_chars_combo_and_hit_sync", ", ".join(sync_failures))

	# 56) Mission 2 & 3: Damage bands (3-body kit anchors + order, ult 10.5~16.0) & calmed tempo
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(6)
	player = main.get_node("Player")
	enemy = main.get_node("EnemyAI")
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		(enemy as EnemyAIFighter)._ai_attack_cooldown = 999.0
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false
	# The per-accessory 1.5~3.0 / 4.0~6.5 bands and the 16~20 accessory ult described the removed
	# 19-mercenary roster. Every fighter is now a Jungwon 3-body kit (3 bodies x 3 weapons) whose
	# damage scales with the body, so the contract is: tempo constants unchanged, HP = the body
	# config HP, C1 < C2 < C3 inside the 3-hit chain, C2 below X1, the ZXC ult (specials.a_x) is
	# the biggest move of the kit, and per weapon C1 and HP grow agile < balanced < heavy.
	var tempo_ok: bool = (
		is_equal_approx(FighterBase.BASE_SPEED, 4.65)
		and is_equal_approx(FighterBase.DASH_SPEED_MULT, 1.38)
		and player.body_morph_id != ""
		and is_equal_approx(player.max_hp, float(BodyMorphData.get_body_weapon_config(player.body_morph_id, player.body_weapon_id)["max_hp"]))
	)
	var band_failures := []
	var band_c1 := {}
	# Absolute anchors so a uniform rescale of a kit cannot hide behind the relative order checks:
	# bare-fist C1 / X1 / ZXC ult (specials.a_x) / ZC poke (specials.a_s) per body, as written in
	# the Jungwon reference patch (docs/jungwon/local_scripts_reference.patch "+" rows). Weapons may
	# add on top of bare (C1 and X1 within bare .. bare * 1.25) but share the body's ult and poke,
	# every non-ult kit move stays <= 10.0 and the HP stays within 80..140.
	var band_anchor := {
		BodyMorphData.BODY_AGILE: {"c1": 1.8, "x1": 3.4, "a_x": 11.4, "a_s": 2.2},
		BodyMorphData.BODY_BALANCED: {"c1": 2.0, "x1": 4.2, "a_x": 12.2, "a_s": 2.6},
		BodyMorphData.BODY_HEAVY: {"c1": 4.0, "x1": 7.8, "a_x": 13.8, "a_s": 2.8},
	}
	for band_bm in BodyMorphData.BODY_ORDER:
		for band_w in BodyMorphData.WEAPON_ORDER:
			player.equip_body_morph(band_bm, true)
			player.equip_body_weapon(band_w, true)
			var band_tag := "%s/%s" % [band_bm, band_w]
			var cc_band: Array = player._get_c_combo_chain()
			var xc_band: Array = player._get_x_combo_chain()
			var sp_band: Dictionary = player.style_cfg.get("specials", {})
			if cc_band.size() != 3 or xc_band.is_empty() or not sp_band.has("a_x"):
				band_failures.append("%s:shape(c=%d x=%d)" % [band_tag, cc_band.size(), xc_band.size()])
				continue
			var c1d := float(cc_band[0].get("damage", 0.0))
			var c2d := float(cc_band[1].get("damage", 0.0))
			var c3d := float(cc_band[2].get("damage", 0.0))
			var x1d := float(xc_band[0].get("damage", 0.0))
			if not (c1d > 0.0 and c1d < c2d and c2d < c3d and c2d < x1d):
				band_failures.append("%s:c=%.2f/%.2f/%.2f x1=%.2f" % [band_tag, c1d, c2d, c3d, x1d])
			var kit_moves: Array = cc_band + xc_band
			for band_k in ["cx_branch", "d_c", "d_x", "air_c", "air_x"]:
				if player.style_cfg.get(band_k) is Dictionary:
					kit_moves.append(player.style_cfg[band_k])
			for band_sk in sp_band.keys():
				if band_sk != "a_x" and sp_band[band_sk] is Dictionary:
					kit_moves.append(sp_band[band_sk])
			var kit_max := 0.0
			for band_mv in kit_moves:
				kit_max = maxf(kit_max, float((band_mv as Dictionary).get("damage", 0.0)))
			var ult_cfg_dmg := float((sp_band["a_x"] as Dictionary).get("damage", 0.0))
			if ult_cfg_dmg <= kit_max:
				band_failures.append("%s:ult=%.2f<=kit_max=%.2f" % [band_tag, ult_cfg_dmg, kit_max])
			var anc: Dictionary = band_anchor.get(band_bm, {})
			if anc.is_empty():
				band_failures.append("%s:no_anchor" % band_tag)
			else:
				var a_c1 := float(anc["c1"])
				var a_x1 := float(anc["x1"])
				var poke_dmg := float((sp_band.get("a_s", {}) as Dictionary).get("damage", -1.0))
				if band_w == BodyMorphData.WEAPON_BARE and not (is_equal_approx(c1d, a_c1) and is_equal_approx(x1d, a_x1)):
					band_failures.append("%s:bare c1=%.2f(!=%.2f) x1=%.2f(!=%.2f)" % [band_tag, c1d, a_c1, x1d, a_x1])
				if c1d < a_c1 - 0.001 or c1d > a_c1 * 1.25 + 0.001 or x1d < a_x1 - 0.001 or x1d > a_x1 * 1.25 + 0.001:
					band_failures.append("%s:abs c1=%.2f x1=%.2f out of bare..+25%%" % [band_tag, c1d, x1d])
				if not is_equal_approx(ult_cfg_dmg, float(anc["a_x"])) or not is_equal_approx(poke_dmg, float(anc["a_s"])):
					band_failures.append("%s:abs ult=%.2f(!=%.2f) zc=%.2f(!=%.2f)" % [band_tag, ult_cfg_dmg, float(anc["a_x"]), poke_dmg, float(anc["a_s"])])
				if kit_max > 10.0:
					band_failures.append("%s:kit_max=%.2f>10" % [band_tag, kit_max])
			var band_hp := float(BodyMorphData.get_body_weapon_config(band_bm, band_w)["max_hp"])
			if band_hp < 80.0 or band_hp > 140.0:
				band_failures.append("%s:hp=%.0f out of 80..140" % [band_tag, band_hp])
			band_c1[band_tag] = c1d
	for band_w in BodyMorphData.WEAPON_ORDER:
		var c1_ag := float(band_c1.get("%s/%s" % [BodyMorphData.BODY_AGILE, band_w], 0.0))
		var c1_bl := float(band_c1.get("%s/%s" % [BodyMorphData.BODY_BALANCED, band_w], 0.0))
		var c1_hv := float(band_c1.get("%s/%s" % [BodyMorphData.BODY_HEAVY, band_w], 0.0))
		if not (c1_ag < c1_bl and c1_bl < c1_hv):
			band_failures.append("%s:c1_order=%.2f/%.2f/%.2f" % [band_w, c1_ag, c1_bl, c1_hv])
	var hp_ag := float(BodyMorphData.get_body_weapon_config(BodyMorphData.BODY_AGILE, BodyMorphData.WEAPON_BARE)["max_hp"])
	var hp_bl := float(BodyMorphData.get_body_weapon_config(BodyMorphData.BODY_BALANCED, BodyMorphData.WEAPON_BARE)["max_hp"])
	var hp_hv := float(BodyMorphData.get_body_weapon_config(BodyMorphData.BODY_HEAVY, BodyMorphData.WEAPON_BARE)["max_hp"])
	if not (hp_ag < hp_bl and hp_bl < hp_hv):
		band_failures.append("hp_order=%.0f/%.0f/%.0f" % [hp_ag, hp_bl, hp_hv])
	# Live grounded Z+XC fires the body's ZXC ult (specials.a_x) at ultimate-class damage (>= 10.5,
	# the receive_hit is_ultimate_move threshold).
	player.equip_body_morph(BodyMorphData.BODY_BALANCED, true)
	player.equip_body_weapon(BodyMorphData.WEAPON_BARE, true)
	player.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.5, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 999.0
	player.mp = 100.0
	await _step(4)
	var ult_cfg_id := str(((player.style_cfg["specials"] as Dictionary)["a_x"] as Dictionary).get("id", ""))
	player.try_special_skill()
	var ult_move_dmg: float = float(player._active_move.get("damage", 0.0))
	var ult_band_ok: bool = str(player._active_move.get("id", "")) == ult_cfg_id and ult_move_dmg >= 10.5 and ult_move_dmg <= 16.0
	await _step(25)
	_assert(
		tempo_ok and band_failures.is_empty() and ult_band_ok,
		"damage_bands_and_tempo_tuning",
		"tempo=%s ult=%.2f fails=%s" % [str(tempo_ok), ult_move_dmg, ", ".join(band_failures)]
	)

	# 57) Mission 4: Anti-Infinite IPS (proration + stun decay + Tag Cancel preserves count + forced KD + 0.75s wakeup invuln)
	player.reset_for_match(Vector3(-0.8, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.8, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 999.0
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	var hit_losses: Array[float] = []
	for hi in 4:
		var hp_b := enemy.hp
		enemy.receive_hit(player, 4.0, Vector3.RIGHT, 0.4, 0.0, 0.50, Color.WHITE)
		hit_losses.append(hp_b - enemy.hp)
		await _step(2)
	var proration_ok: bool = (
		hit_losses.size() == 4
		and absf(hit_losses[1] / maxf(hit_losses[0], 0.01) - 0.88) < 0.03
		and absf(hit_losses[2] / maxf(hit_losses[0], 0.01) - 0.76) < 0.03
		and absf(hit_losses[3] / maxf(hit_losses[0], 0.01) - 0.65) < 0.03
	)
	# Single-fighter dash/cancel state transitions mid-combo must NEVER reset victim's IPS counter!
	player.state = FighterBase.State.DASH
	await _step(1)
	player.state = FighterBase.State.ATTACK
	var chain_kept_ips: bool = (enemy._victim_combo_hits == 4 and enemy._victim_stun_accum > 0.5)
	# 5th & 6th hit trigger forced Hard Knockdown + >= 0.75s wakeup invincibility
	enemy.receive_hit(player, 4.0, Vector3.RIGHT, 0.4, 0.0, 0.50, Color.WHITE)
	await _step(2)
	enemy.receive_hit(player, 4.0, Vector3.RIGHT, 0.4, 0.0, 0.50, Color.WHITE)
	var ips_kd_triggered: bool = enemy._victim_ips_kd_forced and enemy._pending_knockdown
	var saw_downed_ips := false
	var saw_wakeup_invuln := false
	for _f in 200:
		await _step(1)
		if enemy.state == FighterBase.State.DOWNED:
			saw_downed_ips = true
		if saw_downed_ips and enemy.state == FighterBase.State.IDLE:
			if enemy.wakeup_invincible_timer >= 0.65:
				saw_wakeup_invuln = true
			break
	await _step(2)
	var ips_reset_on_neutral: bool = (enemy.state == FighterBase.State.IDLE and enemy._victim_combo_hits == 0)
	_assert(
		proration_ok and chain_kept_ips and ips_kd_triggered and saw_downed_ips and saw_wakeup_invuln and ips_reset_on_neutral,
		"anti_infinite_ips_proration_cap_and_single_fighter_chain",
		"pro=%s(%s) chain_ips=%s kd=%s downed=%s inv=%s rst=%s" % [
			str(proration_ok), str(hit_losses), str(chain_kept_ips), str(ips_kd_triggered),
			str(saw_downed_ips), str(saw_wakeup_invuln), str(ips_reset_on_neutral)
		]
	)

	# 58) Mission 5: Zero Auto-Aim + Clear Z Lock-On 3D Reticle (show on Z hold, hide on Z release)
	Input.action_release("skill_special")
	player.set_aim_visual(false)
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-1.25, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 999.0
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	await _step(4)
	# Attacking with enemy strictly behind player NEVER auto-snaps facing_dir
	player.try_weak_attack()
	var no_soft_lock_facing: bool = (player.facing_dir.x > 0.90)
	await _step(22)
	# Non-Z projectile flies straight without curving toward off-axis enemy
	player.reset_for_match(Vector3(-3.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.0, 0.05, 2.5), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
	player.mp = 100.0
	await _step(4)
	player._aim_was_active = false
	player._aim_locked_target = null
	player.try_aim_weak()
	await _step(6)
	var free_proj_straight := true
	for pr_node in main.projectiles_node.get_children():
		if pr_node is CombatProjectile:
			var cp := pr_node as CombatProjectile
			if is_instance_valid(cp.locked_target) or absf(cp.velocity.z) > 0.45:
				free_proj_straight = false
	await _step(22)
	# Holding Z activates 3D lock-on reticle over nearest enemy; releasing Z immediately hides all 3 nodes
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.0, 0.05, 0.0), Vector3.LEFT)
	await _step(4)
	Input.action_press("skill_special")
	player.update_aim_lock_on(0.016)
	var z_locked_ok: bool = (player._aim_locked_target == enemy)
	var z_ring_on: bool = (player.aim_ring != null and player.aim_ring.visible)
	var z_cross_on: bool = (player.aim_crosshair != null and player.aim_crosshair.visible and player.aim_crosshair.global_position.distance_to(enemy.global_position + Vector3(0.0, 2.45, 0.0)) < 0.45)
	var z_line_on: bool = (player._aim_line != null and player._aim_line.visible)
	Input.action_release("skill_special")
	player.set_aim_visual(false)
	var z_off_hidden: bool = (
		player._aim_locked_target == null
		and (player.aim_ring == null or not player.aim_ring.visible)
		and (player.aim_crosshair == null or not player.aim_crosshair.visible)
		and (player._aim_line == null or not player._aim_line.visible)
	)
	_assert(
		no_soft_lock_facing and free_proj_straight and z_locked_ok and z_ring_on and z_cross_on and z_line_on and z_off_hidden,
		"zero_auto_aim_and_z_lockon_3d_reticle",
		"no_snap=%s proj_str=%s lock=%s ring=%s cross=%s line=%s off=%s" % [
			str(no_soft_lock_facing), str(free_proj_straight), str(z_locked_ok),
			str(z_ring_on), str(z_cross_on), str(z_line_on), str(z_off_hidden)
		]
	)

	# 59) Mission 6: Awakening charges ONLY when taking/blocking hits + max 1 activation per round
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 999.0
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false
	player.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.awakening_gauge = 0.0
	enemy.awakening_gauge = 0.0
	await _step(3)
	player.on_attack_landed(true, enemy, false, true, false)
	var atk_no_awk_gain: bool = is_equal_approx(player.awakening_gauge, 0.0)
	enemy.receive_hit(player, 10.0, Vector3.RIGHT, 2.0, 0.0, 0.25, Color.WHITE)
	var unguard_gain_ok: bool = is_equal_approx(enemy.awakening_gauge, 15.5)
	enemy.awakening_gauge = 0.0
	enemy.state = FighterBase.State.GUARD
	enemy.guard_hp = 100.0
	enemy.receive_hit(player, 10.0, Vector3.RIGHT, 2.0, 0.0, 0.25, Color.WHITE)
	var guard_gain_ok: bool = is_equal_approx(enemy.awakening_gauge, 6.5)
	enemy.state = FighterBase.State.IDLE
	# Activate Stage 1 -> Stage 2 (same 1/round budget), then end awakening and verify reuse blocked until reset
	player.awakening_gauge = 100.0
	player.awakening_used_this_round = false
	var first_awk_ok: bool = player.try_activate_awakening() and player.awakening_used_this_round
	player._awakening_stage_lock = 0.0
	var drake_s2_chain_ok: bool = player.try_activate_awakening() and player.awakening_stage == 2
	player._end_awakening()
	player.awakening_gauge = 100.0
	var second_awk_blocked: bool = not player.try_activate_awakening()
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	player.awakening_gauge = 100.0
	var reset_reallows_awk: bool = not player.awakening_used_this_round and player.try_activate_awakening()
	_assert(
		atk_no_awk_gain and unguard_gain_ok and guard_gain_ok and first_awk_ok and drake_s2_chain_ok and second_awk_blocked and reset_reallows_awk,
		"awakening_charges_only_on_hit_taken_and_once_per_round",
		"no_atk=%s unguard=%.1f guard=%.1f 1st=%s s2=%s blk=%s rst=%s" % [
			str(atk_no_awk_gain), enemy.awakening_gauge, 6.5 if guard_gain_ok else -1.0,
			str(first_awk_ok), str(drake_s2_chain_ok), str(second_awk_blocked), str(reset_reallows_awk)
		]
	)

	# 60) Single-Fighter Archetype Auto-Map + Zero Squad Tag Swap + IPS Preservation Under F-Key Input
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy._ai_attack_cooldown = 999.0
	player.training_infinite_mp = false
	player.equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	var katana_native_ok: bool = (player.style_id == CharacterStyleData.StyleId.WIND_SAMURAI)
	var csd_script: Script = CharacterStyleData
	var no_default_squad_fn: bool = true
	for m_dict in csd_script.get_script_method_list():
		if str((m_dict as Dictionary).get("name", "")) == "get_default_mercenary_squad":
			no_default_squad_fn = false
	player.input_blocked = false
	player.mp = 100.0
	enemy.receive_hit(player, 4.0, Vector3.RIGHT, 0.4, 0.0, 0.35, Color.WHITE)
	player.state = FighterBase.State.ATTACK
	player._state_timer = 0.25
	var pre_ips: int = enemy._victim_combo_hits
	for fk_code in [KEY_F1, KEY_F2, KEY_F3, KEY_F4]:
		var ev_fk := InputEventKey.new()
		ev_fk.keycode = fk_code
		ev_fk.physical_keycode = fk_code
		ev_fk.pressed = true
		player._unhandled_input(ev_fk)
	await _step(2)
	var fkey_no_swap_ok: bool = (
		pre_ips >= 1
		and player.accessory_id == CharacterStyleData.AccessoryId.WIND_KATANA
		and player.style_id == CharacterStyleData.StyleId.WIND_SAMURAI
		and enemy._victim_combo_hits == pre_ips
	)
	_assert(
		no_default_squad_fn and katana_native_ok and fkey_no_swap_ok,
		"single_fighter_native_archetype_and_zero_squad_tag_swap",
		"no_def_sq=%s native=%s fkey_no_swap=%s (ips=%d/%d)" % [
			str(no_default_squad_fn), str(katana_native_ok), str(fkey_no_swap_ok), enemy._victim_combo_hits, pre_ips
		]
	)

	# 61) Wave 8A: Fair Z+X counterplay (zero underfoot teleport, dodgeable projectiles, reliable close-mid hits)
	var front_zx_accs: Array[CharacterStyleData.AccessoryId] = [
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET,
		CharacterStyleData.AccessoryId.WIND_KATANA,
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER,
		CharacterStyleData.AccessoryId.RUBBER_FIST,
		CharacterStyleData.AccessoryId.OP_SHANKS,
		CharacterStyleData.AccessoryId.NARUTO_PAIN,
		CharacterStyleData.AccessoryId.LOL_LEESIN,
		CharacterStyleData.AccessoryId.LOL_ZED,
	]
	var front_no_tele_ok := true
	var front_err := ""
	for facc in front_zx_accs:
		player.reset_for_match(Vector3(-3.25, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(3.25, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 999.0
		player.equip_accessory(facc)
		enemy.max_hp = 300.0
		enemy.hp = 300.0
		await _step(2)
		player._aim_locked_target = enemy
		player._aim_was_active = true
		player.aim_cursor_pos = enemy.global_position
		player.mp = 100.0
		player.try_aim_strong()
		await _step(24)
		if enemy.hp < 299.9:
			front_no_tele_ok = false
			front_err += "[front_hit_at_6.5m acc=%d hp=%.1f] " % [int(facc), enemy.hp]

	var proj_zx_accs: Array[CharacterStyleData.AccessoryId] = [
		CharacterStyleData.AccessoryId.NARUTO_ITACHI,
		CharacterStyleData.AccessoryId.LOL_LUX,
		CharacterStyleData.AccessoryId.OP_KAIDO,
		CharacterStyleData.AccessoryId.ADMIRAL_MAGMA,
		CharacterStyleData.AccessoryId.CYBER_BLADE,
	]
	var proj_dodge_ok := true
	var proj_err := ""
	for pacc in proj_zx_accs:
		for pr in main.projectiles_node.get_children().duplicate():
			main.projectiles_node.remove_child(pr)
			pr.queue_free()
		player.reset_for_match(Vector3(-3.25, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(3.25, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 999.0
		player.equip_accessory(pacc)
		enemy.max_hp = 300.0
		enemy.hp = 300.0
		await _step(2)
		player._aim_locked_target = enemy
		player._aim_was_active = true
		player.aim_cursor_pos = enemy.global_position
		player.mp = 100.0
		player.try_aim_strong()
		# Wait until projectile spawns (with deliberate Wave 16 windup tempo), ensuring it did NOT hit instantaneously; then sidestep!
		for _ps in 22:
			await _step(1)
			if main.projectiles_node.get_child_count() >= 1:
				break
		if enemy.hp < 299.9:
			proj_dodge_ok = false
			proj_err += "[instant_proj acc=%d] " % int(pacc)
		var spawned_cnt: int = main.projectiles_node.get_child_count()
		if spawned_cnt < 1:
			proj_dodge_ok = false
			proj_err += "[no_proj acc=%d] " % int(pacc)
		# Simulate sidestepping straight projectile cleanly out of its path
		enemy.global_position = Vector3(3.25, 0.05, 3.8)
		await _step(28)
		if enemy.hp < 299.9:
			proj_dodge_ok = false
			proj_err += "[failed_sidestep_dodge acc=%d hp=%.1f] " % [int(pacc), enemy.hp]

	# Close-mid reliability check (2.4m range)
	var close_hit_accs: Array[CharacterStyleData.AccessoryId] = [
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET,
		CharacterStyleData.AccessoryId.WIND_KATANA,
		CharacterStyleData.AccessoryId.RUBBER_FIST,
		CharacterStyleData.AccessoryId.ADMIRAL_MAGMA,
		CharacterStyleData.AccessoryId.NARUTO_ITACHI,
		CharacterStyleData.AccessoryId.LOL_LUX,
		CharacterStyleData.AccessoryId.OP_KAIDO,
		CharacterStyleData.AccessoryId.CYBER_BLADE,
	]
	var close_zx_ok := true
	var close_err := ""
	for cacc in close_hit_accs:
		for pr in main.projectiles_node.get_children():
			pr.queue_free()
		player.reset_for_match(Vector3(-1.2, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(1.2, 0.05, 0.0), Vector3.LEFT)
		enemy._ai_attack_cooldown = 999.0
		player.equip_accessory(cacc)
		enemy.max_hp = 300.0
		enemy.hp = 300.0
		await _step(2)
		player.mp = 100.0
		player.try_aim_strong()
		await _step(28)
		if enemy.hp >= 299.9:
			close_zx_ok = false
			close_err += "[miss_2.4m acc=%d] " % int(cacc)

	for pr in main.projectiles_node.get_children():
		pr.queue_free()
	_assert(
		front_no_tele_ok and proj_dodge_ok and close_zx_ok,
		"zx_fair_counterplay_no_underfoot_teleport_and_dodgeable_projectiles",
		"front=%s(%s) proj=%s(%s) close=%s(%s)" % [
			str(front_no_tele_ok), front_err, str(proj_dodge_ok), proj_err, str(close_zx_ok), close_err
		]
	)

	# 62) Wave 19: 3-Body Morph Roster (날렵이/평범이/뚱이) × Universal ZC Poke Morphing
	const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
	# The old "19 internal accessories preserved" pin belonged to the removed 19-mercenary roster, so
	# only the 3 playable body ids are pinned now.
	var w15_playable := CharacterStyleData.get_playable_roster_ids()
	var w15_ids: Array[int] = []
	for aid in w15_playable:
		w15_ids.append(int(aid))
	# Live test: SAME Z+C input morphs into each body's own ZC poke. d7be20d redesigned ZC from
	# launcher / bounce / knockback into low-damage pokes (PATCH_INTEGRATION_GUIDE Phase 5 "ZC 견제기
	# 3종": agile sand kick 2.2, balanced duck hook 2.6, heavy hand clap 2.8): weak-band damage, light
	# stagger only (no launch, no bounce, no knockdown, the target stays in place) and a short
	# recovery (_get_attack_timings keeps the 3 pokes on the non-strong clamps; measured free at
	# 30 / 32 / 41 frames, a strong-clamped heavy special is ~55+).
	var morph_dmg_by_body := {}
	var w19_errs: Array[String] = []
	var w19_poke_ids: Array[String] = []
	for bm_id in BODY_MORPH.BODY_ORDER:
		player.equip_body_morph(bm_id, true)
		enemy.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
		player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		enemy._ai_attack_cooldown = 999.0
		player.mp = 100.0
		enemy.max_hp = 300.0
		enemy.hp = 300.0
		await _step(4)
		var poke_cfg: Dictionary = (player.style_cfg["specials"] as Dictionary)["a_s"]
		var poke_cfg_dmg := float(poke_cfg.get("damage", 0.0))
		var poke_ex0 := enemy.global_position.x
		player.try_aim_weak() # Universal ZC poke (Z+C)
		var poke_id := str(player._active_move.get("id", ""))
		var peak_vy := 0.0
		var poke_push := 0.0
		var poke_free_f := -1
		var saw_bounce := false
		var saw_down := false
		for _mf in 56:
			await _step(1)
			peak_vy = maxf(peak_vy, enemy.velocity.y)
			poke_push = maxf(poke_push, absf(enemy.global_position.x - poke_ex0))
			if poke_free_f < 0 and player.state in [FighterBase.State.IDLE, FighterBase.State.MOVE]:
				poke_free_f = _mf + 1
			if enemy.hit_reaction_kind == "ground_bounce" or enemy._ground_bounce_done:
				saw_bounce = true
			if enemy._pending_knockdown or enemy.state == FighterBase.State.DOWNED:
				saw_down = true
		var poke_dealt := 300.0 - enemy.hp
		morph_dmg_by_body[bm_id] = poke_dealt
		w19_poke_ids.append(poke_id)
		if poke_id != str(poke_cfg.get("id", "")) or poke_cfg_dmg > 3.0 or poke_dealt < poke_cfg_dmg * 0.8 or poke_dealt > poke_cfg_dmg + 0.05 or peak_vy >= 1.5 or poke_push > 0.6 or poke_free_f < 0 or poke_free_f > 48 or saw_bounce or saw_down:
			w19_errs.append("%s(id=%s dmg=%.2f/%.2f vy=%.2f push=%.2f free=%df bnc=%s kd=%s)" % [bm_id, poke_id, poke_dealt, poke_cfg_dmg, peak_vy, poke_push, poke_free_f, str(saw_bounce), str(saw_down)])
	var w19_distinct := w19_poke_ids.size() == 3 and w19_poke_ids[0] != w19_poke_ids[1] and w19_poke_ids[1] != w19_poke_ids[2] and w19_poke_ids[0] != w19_poke_ids[2]
	_assert(
		w15_ids == [15, 5, 18]
		and w19_distinct
		and w19_errs.is_empty(),
		"wave19_3body_morph_roster_and_universal_zc_poke_morphing",
		"playable=%s ids=%s errs=%s dmgs=%s" % [
			str(w15_ids), str(w19_poke_ids), " | ".join(w19_errs), str(morph_dmg_by_body)
		]
	)

	# 62B) Wave 20: No Mid-Match Swap + High Jump & Floor-Pinned Shadow + Aqua V Air-Launch + Heavy Savage D꾹 Ground Slam
	player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
	enemy.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	var no_swap_ok: bool = (
		not player.has_method("try_tag_switch_mercenary")
		and not InputMap.has_action("style_brawler")
		and (player.body_morph_id == BODY_MORPH.BODY_AGILE)
	)
	player.reset_for_match(Vector3(-2.5, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.5, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy._ai_attack_cooldown = 999.0
	await _step(4)
	player.try_jump()
	var jump_peak_y := 0.0
	var shadow_pinned := true
	for _jf in 30:
		await _step(1)
		jump_peak_y = maxf(jump_peak_y, player.global_position.y)
		if player._ground_shadow == null or player._ground_shadow.global_position.y > 0.25:
			shadow_pinned = false
	# Agile Aqua V Air-Launch lifts BOTH player and enemy skyward together!
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	await _step(4)
	player.try_aqua_rising_launch()
	var both_p_y := 0.0
	var both_e_y := 0.0
	for _af in 32:
		await _step(1)
		both_p_y = maxf(both_p_y, player.global_position.y)
		both_e_y = maxf(both_e_y, enemy.global_position.y)
	# Heavy Savage Berserker D꾹 (X hold -> release) breaks guard & slams for massive damage!
	player.equip_body_morph(BODY_MORPH.BODY_HEAVY, true)
	player.reset_for_match(Vector3(-0.8, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.8, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 200.0
	enemy.hp = 200.0
	await _step(4)
	enemy.try_guard(true)
	player.start_charge_strong()
	await _step(24)
	player.release_charge_strong()
	await _step(32)
	var heavy_d_dmg := 200.0 - enemy.hp
	var heavy_d_crushed := enemy._is_guard_crushed or enemy.state in [FighterBase.State.STUNNED, FighterBase.State.DOWNED]
	_assert(
		no_swap_ok
		and jump_peak_y >= 2.2
		and shadow_pinned
		and both_p_y >= 1.2
		and both_e_y >= 1.2
		and heavy_d_dmg >= 9.0
		and heavy_d_crushed,
		"wave20_single_hero_jump_shadow_aqua_launch_and_savage_d_slam",
		"no_swap=%s jump_y=%.2f sh_pin=%s aqua_p=%.2f aqua_e=%.2f hvy_d_dmg=%.1f crush=%s" % [
			str(no_swap_ok), jump_peak_y, str(shadow_pinned), both_p_y, both_e_y, heavy_d_dmg, str(heavy_d_crushed)
		]
	)

	# 62C) Wave 21: 1 Shared Weapon x 3 Bodies (Gloves & Sword) + Grounded Launch -> Manual V Aqua Chase + Tekken Air Bound + Zero IP Awakening Leak
	# (a) Agile + Boxing Gloves: grounded D-hold launcher blasts enemy skyward while Agile stays grounded -> manual V chases up!
	player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
	player.equip_body_weapon(BODY_MORPH.WEAPON_GLOVES, true)
	enemy.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	enemy.equip_body_weapon(BODY_MORPH.WEAPON_GLOVES, true)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy._ai_attack_cooldown = 999.0
	enemy.max_hp = 200.0
	enemy.hp = 200.0
	await _step(4)
	var gloves_agile_cfg: Dictionary = BODY_MORPH.get_body_weapon_config(BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_GLOVES)
	var gloves_agile_c3: Dictionary = gloves_agile_cfg["c_combo"][2]
	var gloves_agile_launch_style: String = str(gloves_agile_cfg["dash_x"]["motion_style"])
	var gloves_bal_style: String = str(BODY_MORPH.get_body_weapon_config(BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES)["c_combo"][2]["motion_style"])
	var gloves_hvy_style: String = str(BODY_MORPH.get_body_weapon_config(BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_GLOVES)["c_combo"][2]["motion_style"])
	var sword_hvy_arch: String = str(BODY_MORPH.get_body_weapon_config(BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_SWORD)["weapon_archetype"])
	var morph_3x3_distinct: bool = (
		gloves_agile_cfg["c_combo"].size() == 3
		and str(gloves_agile_c3["motion_style"]) == "mixamo_spinning_back_kick"
		and bool(gloves_agile_c3.get("causes_knockdown", false))
		and gloves_agile_launch_style == "mixamo_armada_kick"
		and gloves_bal_style == "mixamo_hook_punch"
		and gloves_hvy_style == "heavy_two_hand_swing" # v4 Jungwon motion upgrade
		and sword_hvy_arch == "heavy"
	)
	player.start_charge_strong()
	await _step(22)
	player.release_charge_strong()
	var launch_enemy_peak_y := 0.0
	var stayed_grounded_on_launch := true
	var manual_v_fired := false
	var manual_v_peak_y := 0.0
	for _lf in 44:
		await _step(1)
		launch_enemy_peak_y = maxf(launch_enemy_peak_y, enemy.global_position.y)
		if not manual_v_fired:
			if player.global_position.y > 0.35:
				stayed_grounded_on_launch = false
			if enemy.global_position.y >= 0.95 and player._attack_landed_this_move:
				player.try_jump() # Manual [V] Aqua Gear Chase!
				manual_v_fired = true
		else:
			manual_v_peak_y = maxf(manual_v_peak_y, player.global_position.y)

	# (b) Balanced + Blade Sword: Tekken Tag Air-to-Floor Bound!
	player.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	player.equip_body_weapon(BODY_MORPH.WEAPON_SWORD, true)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.hp = 200.0
	# (b) Balanced C -> C -> X (sole 2220 ground bounce) bounces opponent!
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.hp = 200.0
	await _step(4)
	player.try_weak_attack()
	await _step(16)
	player.try_weak_attack()
	await _step(16)
	player.try_strong_attack()
	var tekken_air_bound_ok := false
	for _bf in 42:
		await _step(1)
		if enemy._ground_bounce_done and enemy.velocity.y >= 5.0:
			tekken_air_bound_ok = true
			break

	# (c) Heavy + Blade Sword: Savage Berserker D-hold crushes guard + Q pressed twice NEVER leaks Kaido Stage 2!
	player.equip_body_morph(BODY_MORPH.BODY_HEAVY, true)
	player.equip_body_weapon(BODY_MORPH.WEAPON_SWORD, true)
	player.reset_for_match(Vector3(-0.85, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.85, 0.05, 0.0), Vector3.LEFT)
	enemy.hp = 200.0
	await _step(4)
	enemy.try_guard(true)
	player.start_charge_strong()
	await _step(24)
	player.release_charge_strong()
	await _step(32)
	var hvy_sword_d_dmg := 200.0 - enemy.hp
	player.state = FighterBase.State.IDLE
	player.awakening_gauge = 100.0
	player.awakening_used_this_round = false
	# Wave 22: Awakening is completely disabled in 3-Body mode!
	var bm_awk_disabled_ok := (not player.try_activate_awakening()) and (not player.is_awakened)
	player.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	_assert(
		morph_3x3_distinct
		and stayed_grounded_on_launch
		and launch_enemy_peak_y >= 1.2
		and manual_v_fired
		and manual_v_peak_y >= 1.2
		and tekken_air_bound_ok
		and hvy_sword_d_dmg >= 10.5
		and bm_awk_disabled_ok,
		"wave21_shared_weapons_manual_v_aqua_chase_tekken_bound_and_no_ip_awk_leak",
		"3x3=%s grnd=%s foe_y=%.2f mv=%s/%.2f bnd=%s hvy_sw=%.1f awk_off=%s" % [
			str(morph_3x3_distinct), str(stayed_grounded_on_launch), launch_enemy_peak_y,
			str(manual_v_fired), manual_v_peak_y, str(tekken_air_bound_ok),
			hvy_sword_d_dmg, str(bm_awk_disabled_ok)
		]
	)

	# 62D) Wave 22 Live-Bug Regressions:
	# (a) Agile C-C-C-C across all 3 weapons = crisp ground flurry (NO launch, NO knockdown!)
	var agile_cccc_clean := true
	var agile_cccc_dbg := ""
	for w_id in BODY_MORPH.WEAPON_ORDER:
		player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
		player.equip_body_weapon(w_id, true)
		enemy.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
		enemy.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
		player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		enemy._ai_attack_cooldown = 999.0
		enemy.max_hp = 200.0
		enemy.hp = 200.0
		await _step(4)
		var peak_ey := 0.0
		for _hit_i in 4:
			player.try_weak_attack()
			for _sf in 16:
				await _step(1)
				peak_ey = maxf(peak_ey, enemy.global_position.y)
		await _step(18)
		var dmg_4 := 200.0 - enemy.hp
		var ok_w := (dmg_4 >= 5.0 and (enemy.state == FighterBase.State.DOWNED or enemy._pending_knockdown) and peak_ey < 1.15)
		if not ok_w:
			agile_cccc_clean = false
			agile_cccc_dbg += "%s(dmg=%.1f,st=%d,kd=%s,ey=%.2f) " % [w_id, dmg_4, int(enemy.state), str(enemy._pending_knockdown), peak_ey]

	# (b) Agile D+X Sanji Sky-Kick -> rapid X mash NEVER crashes/locks in CHASE_DASH or CHARGING + manual V -> V+C 3-hit air kicks!
	player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
	player.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	player.reset_for_match(Vector3(-1.2, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.hp = 200.0
	await _step(4)
	player.state = FighterBase.State.DASH
	player.try_strong_attack() # D+X sky_kick_launch!
	var dx_peak_y := 0.0
	var air_c_dmg_before := 200.0
	var air_c_fired := false
	for _df in 46:
		await _step(1)
		dx_peak_y = maxf(dx_peak_y, enemy.global_position.y)
		if not air_c_fired and enemy.global_position.y >= 1.05 and player._attack_landed_this_move:
			player.try_jump()
			await _step(10)
			air_c_dmg_before = enemy.hp
			player.try_weak_attack() # V+C brawler_air_c 3-hit kick flurry!
			air_c_fired = true
	await _step(18)
	var air_c_landed := air_c_fired and (enemy.hp < air_c_dmg_before - 0.5)
	# Rapid X mash right after launch NEVER locks in CHASE_DASH or CHARGING
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.hp = 200.0
	await _step(4)
	player.state = FighterBase.State.DASH
	player.try_strong_attack()
	var x_mash_stuck := false
	for _xm in 18:
		await _step(3)
		player.try_strong_attack()
		if player.state == FighterBase.State.CHASE_DASH:
			x_mash_stuck = true
	await _step(36)
	if player.state in [FighterBase.State.CHASE_DASH, FighterBase.State.CHARGING]:
		x_mash_stuck = true

	# (c) Balanced C-C-C-C across Bare Fist has ZERO Luffy rubber arm / Gear-2 steam leak!
	player.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	player.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.hp = 200.0
	await _step(4)
	var rubber_arm_leaked := false
	var bal_bounced := false
	for _bh in 2:
		player.try_weak_attack()
		for _bf2 in 16:
			await _step(1)
			if player.sd_rig != null and player.sd_rig._hero_gimmick_rig != null:
				var hg = player.sd_rig._hero_gimmick_rig
				if (hg._luffy_root != null and hg._luffy_root.visible) or (hg._gear2_root != null and hg._gear2_root.visible):
					rubber_arm_leaked = true
	player.try_strong_attack()
	# Jungwon tempo (d7be20d): the buffered X dispatches at the C2 cancel and the cx_branch bound lands
	# ~0.95s + hitstop after the first C, past the old 28f window; watch 44f like TC-03 / Trial 3.
	for _bf3 in 44:
		await _step(1)
		if player.sd_rig != null and player.sd_rig._hero_gimmick_rig != null:
			var hg2 = player.sd_rig._hero_gimmick_rig
			if (hg2._luffy_root != null and hg2._luffy_root.visible) or (hg2._gear2_root != null and hg2._gear2_root.visible):
				rubber_arm_leaked = true
		if enemy._ground_bounce_done or enemy._pending_ground_bounce:
			bal_bounced = true
	_assert(
		agile_cccc_clean
		and dx_peak_y >= 1.2
		and air_c_landed
		and not x_mash_stuck
		and not rubber_arm_leaked
		and bal_bounced,
		"wave22_agile_sanji_kicks_zero_x_crash_and_zero_balanced_rubber_arm",
		"cccc=%s(%s) dx_y=%.2f airc=%s xstuck=%s rub=%s bnd=%s" % [
			str(agile_cccc_clean), agile_cccc_dbg, dx_peak_y, str(air_c_landed),
			str(x_mash_stuck), str(rubber_arm_leaked), str(bal_bounced)
		]
	)

	# 62E) Wave 23: Strict Per-Jump Air-Attack Cap (ZERO infinite V+C hovering!) + Faithful LS/GA Reference Models
	var air_cap_all_ok := true
	var air_cap_dbg := ""
	for bm_id in BODY_MORPH.BODY_ORDER:
		player.equip_body_morph(bm_id, true)
		player.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
		player.reset_for_match(Vector3(-3.0, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(3.0, 0.05, 0.0), Vector3.LEFT)
		await _step(4)
		var seq0 := player._attack_cast_seq
		player.try_jump()
		await _step(5)
		# Mash C 6 times while airborne -> MUST cast strictly ONCE and fall cleanly to floor (NO infinite hovering!)
		for _ac in 6:
			if not player.is_on_floor():
				player.try_weak_attack()
			await _step(4)
		var casts_c := player._attack_cast_seq - seq0
		var landed_clean := false
		for _lf2 in 65:
			await _step(1)
			if player.is_on_floor():
				landed_clean = true
				break
		# Next jump: V+C -> V+X -> mash C/X: Agile allows max 2 (V+C -> V+X), Balanced/Heavy allow strictly 1!
		await _step(4)
		var seq1 := player._attack_cast_seq
		player.try_jump()
		await _step(4)
		player.try_weak_attack()
		await _step(12)
		if not player.is_on_floor():
			player.try_strong_attack()
		await _step(6)
		if not player.is_on_floor():
			player.try_weak_attack()
			player.try_strong_attack()
		await _step(4)
		var casts_cx := player._attack_cast_seq - seq1
		var expected_cx := 2 if bm_id == BODY_MORPH.BODY_AGILE else 1
		if casts_c != 1 or not landed_clean or casts_cx != expected_cx:
			air_cap_all_ok = false
			air_cap_dbg += "%s(c=%d,land=%s,cx=%d/%d) " % [bm_id, casts_c, str(landed_clean), casts_cx, expected_cx]

	# Heavy Mighty Paladin / Savage Berserker: C1 -> C2 (kneel!) -> C3 (savage slam!)
	player.equip_body_morph(BODY_MORPH.BODY_HEAVY, true)
	player.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	player.reset_for_match(Vector3(-0.85, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.85, 0.05, 0.0), Vector3.LEFT)
	enemy.hp = 200.0
	await _step(4)
	player.try_weak_attack() # C1
	await _step(15)
	player.try_weak_attack() # C2 Paladin Kneel!
	var paladin_c2_kneel := false
	# d7be20d: a 3-body kneel_stagger hit reports the standing "body_crumple" reaction (receive_hit:
	# "3-Body Mode uses crisp standing body_crumple"), not the old LEG_KNEEL "kneel"; it must stay a
	# stagger (no knockdown). Window widened for the slower Jungwon heavy tempo (the buffered C2 starts at
	# the C1 hit-cancel ~29f after C1 and lands ~16f later). C2 itself must have landed, so a reaction left
	# over from C1 cannot satisfy it.
	for _pk in 44:
		await _step(1)
		if enemy.hit_reaction_kind == "body_crumple" and str(player._active_move.get("id", "")) == "c2" and player._attack_landed_this_move and bool(player._active_move.get("kneel_stagger", false)) and not enemy._pending_knockdown and enemy.state == FighterBase.State.STUNNED:
			paladin_c2_kneel = true
			break
	_assert(
		air_cap_all_ok and paladin_c2_kneel,
		"wave23_strict_per_jump_air_cap_zero_infinite_air_c_and_paladin_kneel",
		"air=%s(%s) paladin_c2_kneel=%s" % [str(air_cap_all_ok), air_cap_dbg, str(paladin_c2_kneel)]
	)

	# 63) Wave 15A: Kneel Stagger (balanced X1) + Crisp 3-Beat Phase Telemetry
	# Ported off a removed IP accessory (its Z+X kneel sub-check is deleted with it) onto the
	# Jungwon balanced X1 ("kneel_stagger": true). d7be20d: 3-body kneel hits report "body_crumple".
	player.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	player.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy._ai_attack_cooldown = 999.0
	player.mp = 100.0
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	var saw_windup := false
	var saw_active := false
	var saw_recovery := false
	player.try_strong_attack() # X1 (kneel)
	var x1_is_kneel_move := false
	for _f in 45:
		await _step(1)
		if player.attack_phase_name == "windup":
			saw_windup = true
		elif player.attack_phase_name == "active":
			saw_active = true
		elif player.attack_phase_name == "recovery":
			saw_recovery = true
		if str(player._active_move.get("id", "")) == "x1" and bool(player._active_move.get("kneel_stagger", false)):
			x1_is_kneel_move = true
		if enemy.state == FighterBase.State.STUNNED and enemy.hit_reaction_kind == "body_crumple":
			break
	var x1_kneel_ok := (
		x1_is_kneel_move
		and enemy.state == FighterBase.State.STUNNED
		and enemy.hit_reaction_kind == "body_crumple"
		and not enemy._pending_knockdown
		and enemy._hitstun_timer >= 0.65
		and enemy._hitstun_timer <= 0.90
		and enemy.knockback_vel.length() <= 0.65
	)
	for _f in 60:
		await _step(1)
		if player.attack_phase_name == "recovery":
			saw_recovery = true
		if player.state == FighterBase.State.IDLE:
			break
	var phase_idle_clear := (player.state == FighterBase.State.IDLE and player.attack_phase_name == "")
	_assert(
		x1_kneel_ok and saw_windup and saw_active and saw_recovery and phase_idle_clear,
		"kneel_stagger_and_three_beat_phase_telemetry",
		"x1=%s(mv=%s %s,st=%.2f,kb=%.2f) ph=%s/%s/%s clr=%s" % [
			str(x1_kneel_ok), str(x1_is_kneel_move), enemy.hit_reaction_kind, enemy._hitstun_timer, enemy.knockback_vel.length(),
			str(saw_windup), str(saw_active), str(saw_recovery), str(phase_idle_clear)
		]
	)

	# 64) Wave 15A: Elite 6 Tight Directional Reach & Real 3D Gimmicks (Luffy / Zed / Law / LeeSin / Kaido)
	# (a) Luffy narrow line_stretch + Gear 3 + miss on sidestep
	player.reset_for_match(Vector3(-1.3, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.3, 0.05, 0.0), Vector3.LEFT) # 2.6m straight
	player.equip_accessory(CharacterStyleData.AccessoryId.RUBBER_FIST)
	enemy.hp = 300.0
	await _step(3)
	player.try_weak_attack()
	var saw_luffy_stretch := false
	for _f in 36:
		await _step(1)
		if player.active_rubber_stretch_len > 1.2:
			saw_luffy_stretch = true
	var elastic_line_hit := (enemy.hp < 300.0 and saw_luffy_stretch)
	# Sidestep > 55 deg off axis (-1.3 + 0.9, z=1.8 -> 63 deg, 2.0m close) -> Luffy narrow line misses!
	player.reset_for_match(Vector3(-1.3, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-0.4, 0.05, 1.8), Vector3.LEFT)
	enemy.hp = 300.0
	await _step(3)
	player.try_weak_attack()
	await _step(22)
	var elastic_sidestep_miss := is_equal_approx(enemy.hp, 300.0)
	player.state = FighterBase.State.IDLE
	player.try_strong_attack()
	await _step(2)
	var elastic_titan_tele := player.active_gear3_inflate

	# (b) Lee Sin tight CQC miss @2.2m & Q1 mark -> Z+X recast Q2!
	player.reset_for_match(Vector3(-1.1, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.1, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	enemy.hp = 300.0
	await _step(3)
	player.try_weak_attack()
	await _step(16)
	var leesin_tight_miss := is_equal_approx(enemy.hp, 300.0)
	player.mp = 100.0
	player.try_aim_weak() # Sonic Wave Q1
	for _f in 24:
		await _step(1)
		if player.active_leesin_mark_timer > 0.5:
			break
	var ls_mark_ok := (player.active_leesin_mark_timer >= 3.0 and player.active_leesin_mark_target_pos.distance_to(enemy.global_position) < 0.6)
	player.state = FighterBase.State.IDLE
	player.try_aim_strong() # Recasting Z+X also triggers Resonating Strike Q2!
	var ls_zx_q2_id := str(player._active_move.get("id", ""))
	await _step(26)
	var ls_zx_q2_ok := (ls_zx_q2_id == "a_s_leesin_q2" and player.active_leesin_mark_timer == 0.0)

	# (c) Zed Living Shadow mirror hit & Z+X Shadow Swap
	player.reset_for_match(Vector3(-2.5, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.5, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_ZED)
	player.mp = 100.0
	enemy.hp = 300.0
	await _step(3)
	player.try_aim_weak() # Z+C deploys Living Shadow
	await _step(18)
	var zed_shadow_up := (player.active_zed_shadow_timer >= 3.0)
	var pre_sw_x := player.global_position.x
	var pre_sh_x := player.active_zed_shadow_pos.x
	player.state = FighterBase.State.IDLE
	player.mp = 100.0
	player.try_aim_strong() # Z+X Shadow Swap + slash
	await _step(14)
	var zed_swap_ok := (zed_shadow_up and player.active_zed_shadow_attack_timer > 0.0 and absf(player.global_position.x - pre_sh_x) < 0.8 and absf(player.active_zed_shadow_pos.x - pre_sw_x) < 0.8)

	# (d) Law persistent ROOM dome + X ranged Amputate + Z+X Shambles swap
	player.reset_for_match(Vector3(-2.4, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.6, 0.05, 0.0), Vector3.LEFT) # 4.0m apart
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_LAW)
	player.mp = 100.0
	await _step(3)
	player.try_aim_weak() # Z+C deploys ROOM (~5.2m)
	await _step(20)
	var law_room_up := (player.active_law_room_timer >= 4.0 and is_equal_approx(player.active_law_room_radius, 5.2))
	# Move back slightly inside ROOM (> 2.3m away) and press X -> spatial Amputate cuts enemy inside ROOM!
	player.global_position = player.active_law_room_pos + Vector3(-1.5, 0.0, 0.0)
	enemy.global_position = player.active_law_room_pos + Vector3(1.8, 0.0, 0.0)
	player.state = FighterBase.State.IDLE
	enemy.state = FighterBase.State.IDLE
	enemy.hp = 300.0
	player.try_strong_attack()
	await _step(18)
	var law_amputate_ok := (enemy.hp < 300.0)
	var pre_law_x := player.global_position.x
	var pre_law_ex := enemy.global_position.x
	player.state = FighterBase.State.IDLE
	player.mp = 100.0
	player.try_aim_strong() # Z+X Shambles swap inside ROOM!
	await _step(16)
	var law_shambles_ok := (absf(player.global_position.x - pre_law_x) > 1.0 and absf(enemy.global_position.x - pre_law_ex) > 1.0)

	# (e) Kaido slow heavy kanabo ~0.11s hitstop & c2 kneel
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
	await _step(3)
	var drake_c2 := player._get_accessory_basic_move(player.style_cfg["c_combo"][1], "c", 1)
	var drake_c2_kneel := bool(drake_c2.get("kneel_stagger", false)) and float(drake_c2.get("hitstop_bonus", 0.0)) >= 0.02
	enemy.hp = 300.0
	player.try_strong_attack()
	await _step(18)
	var drake_hitstop_ok := drake_c2_kneel and (FighterBase.HITSTOP_HEAVY + float(drake_c2.get("hitstop_bonus", 0.0)) >= 0.108)

	_assert(
		elastic_line_hit and elastic_sidestep_miss and elastic_titan_tele
		and leesin_tight_miss and ls_mark_ok and ls_zx_q2_ok
		and zed_swap_ok and law_room_up and law_amputate_ok and law_shambles_ok and drake_hitstop_ok,
		"elite6_tight_reach_and_3d_gimmicks",
		"luffy=%s/%s/%s ls=%s/%s/%s zed=%s law=%s/%s/%s kaido=%s" % [
			str(elastic_line_hit), str(elastic_sidestep_miss), str(elastic_titan_tele),
			str(leesin_tight_miss), str(ls_mark_ok), str(ls_zx_q2_ok),
			str(zed_swap_ok), str(law_room_up), str(law_amputate_ok), str(law_shambles_ok), str(drake_hitstop_ok)
		]
	)

	# 65) P1-1 Cliff OTG/Melee Elevation Gate (|dy| <= 0.65m) & P2-1 Anime Hex Guard Crest (0 SphereMesh / 0 Wakeup CapsuleMesh)
	var no_sphere_guard: bool = (
		player.guard_shield != null
		and player.guard_shield.mesh is ArrayMesh
		and not (player.guard_shield.mesh is SphereMesh)
	)
	var gr_p := player.sd_rig.get_hero_gimmick_rig() if player.sd_rig != null else null
	var gr_e := enemy.sd_rig.get_hero_gimmick_rig() if enemy.sd_rig != null else null
	var no_wakeup_capsule: bool = (gr_p != null and gr_p._wakeup_shell == null and gr_e != null and gr_e._wakeup_shell == null)

	player.equip_body_morph(BodyMorphData.BODY_HEAVY, true)
	enemy.equip_body_morph(BodyMorphData.BODY_BALANCED, true)
	player.reset_for_match(Vector3(6.35, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(8.52, 1.44, 0.0), Vector3.LEFT)
	await _step(6)
	enemy.state = FighterBase.State.DOWNED
	enemy.hit_reaction_kind = "downed"
	enemy._hitstun_timer = 3.0
	enemy._down_otg_used = false
	enemy.invincible_timer = 0.0
	enemy.wakeup_invincible_timer = 0.0
	enemy.hp = 200.0
	player.state = FighterBase.State.DASH
	player.try_strong_attack() # d_x across 1.40m cliff
	await _step(22)
	var cliff_otg_blocked_c: bool = is_equal_approx(enemy.hp, 200.0) and not enemy._down_otg_used
	_assert(
		no_sphere_guard and no_wakeup_capsule and cliff_otg_blocked_c,
		"p1_cliff_otg_gate_and_p2_anime_hex_guard_crest",
		"guard_hex=%s no_wakeup_cap=%s cliff_blk=%s" % [str(no_sphere_guard), str(no_wakeup_capsule), str(cliff_otg_blocked_c)]
	)

	print("=== VERIFY SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
