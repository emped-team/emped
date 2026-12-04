extends SceneTree

var _passed: int = 0
var _failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _assert(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		_failures.append(name + ((" (" + detail + ")") if detail != "" else ""))
		print("[FAIL] %s: %s" % [name, detail])

func _sim_key_event(target: PlayerFighter, action: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action)
	else:
		Input.action_release(action)
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	target._unhandled_input(ev)

func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	for _i in 10:
		await physics_frame

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.FFA_4P)
	for _i in 10:
		await physics_frame

	var p: PlayerFighter = main.player
	p.training_infinite_mp = false
	var combat_actions: Array[String] = [
		"attack_weak", "attack_strong", "jump", "grab",
		"skill_special", "dash", "move_left", "move_right", "move_up", "move_down"
	]
	var dead_fkeys: Array[Key] = [KEY_F1, KEY_F2, KEY_F3, KEY_F4, KEY_1, KEY_2, KEY_3, KEY_4]
	_assert(
		not InputMap.has_action("style_brawler")
		and not InputMap.has_action("style_spy")
		and not InputMap.has_action("style_esper")
		and not InputMap.has_action("style_wind")
		and not InputMap.has_action("equip_gauntlet")
		and not p.has_method("try_tag_switch_mercenary"),
		"single_fighter_zero_tag_input_actions"
	)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261202

	var accs: Array = CharacterStyleData.get_all_accessory_ids()
	var total_frames: int = 0
	var nan_errors: Array[String] = []
	var stuck_errors: Array[String] = []
	var hitstop_errors: Array[String] = []
	var time_scale_errors: int = 0
	var empty_atk_errors: Array[String] = []
	var unexpected_swap_errors: Array[String] = []

	var fighter_last_state: Dictionary = {}
	var fighter_stuck_frames: Dictionary = {}

	for acc_idx in accs.size():
		p.equip_accessory(accs[acc_idx])
		var expected_acc := p.accessory_id
		# Periodic mid-combat recovery / awakening test window inside the fuzz storm
		p.mp = 100.0
		if acc_idx % 4 == 0:
			p.awakening_used_this_round = false
			p.awakening_gauge = 100.0
		var spawn_pts: Array[Vector3] = [
			Vector3(-2.5, 0.05, 0.0), Vector3(2.5, 0.05, 0.0),
			Vector3(0.0, 0.05, -2.5), Vector3(0.0, 0.05, 2.5)
		]
		for f_idx in main._all_fighters.size():
			var af = main._all_fighters[f_idx]
			if is_instance_valid(af) and af.is_dead_or_respawning:
				af.respawn_at_center(spawn_pts[f_idx % 4])
			if is_instance_valid(af) and af.hp < 25.0:
				af.hp = af.max_hp

		for f in 75:
			total_frames += 1
			# Mash 2..4 rapid actions per physics tick
			var ops := rng.randi_range(2, 4)
			for _o in ops:
				var act: String = combat_actions[rng.randi_range(0, combat_actions.size() - 1)]
				var press: bool = rng.randf() < 0.58
				_sim_key_event(p, act, press)
			if rng.randf() < 0.08:
				var evq := InputEventKey.new()
				evq.keycode = KEY_Q
				evq.pressed = true
				p._unhandled_input(evq)
			if rng.randf() < 0.07:
				var fk: Key = dead_fkeys[rng.randi_range(0, dead_fkeys.size() - 1)]
				var evf := InputEventKey.new()
				evf.keycode = fk
				evf.physical_keycode = fk
				evf.pressed = true
				p._unhandled_input(evf)
			# Deliberate burst of rapid weak+strong+special micro-mashing (chord + cancel edge cases)
			if f % 19 == 0:
				_sim_key_event(p, "attack_weak", true)
				_sim_key_event(p, "attack_strong", true)
				_sim_key_event(p, "skill_special", true)
			elif f % 19 == 2:
				_sim_key_event(p, "skill_special", false)
				_sim_key_event(p, "attack_strong", false)
				_sim_key_event(p, "attack_weak", false)
			if f % 30 == 15:
				p.mp = maxf(p.mp, 60.0)

			await physics_frame

			if p.accessory_id != expected_acc and unexpected_swap_errors.size() < 4:
				unexpected_swap_errors.append("acc=%d swapped_to=%d" % [int(expected_acc), int(p.accessory_id)])

			if Engine.time_scale < 0.99 or not is_finite(Engine.time_scale):
				time_scale_errors += 1

			for af_node in main._all_fighters:
				if not is_instance_valid(af_node):
					continue
				var ftr := af_node as FighterBase
				if ftr == null:
					continue
				var fid := ftr.get_instance_id()
				if not ftr.global_position.is_finite() or not ftr.velocity.is_finite() or not ftr.knockback_vel.is_finite():
					if nan_errors.size() < 8:
						nan_errors.append("acc=%d f=%d ftr=%s pos=%s vel=%s" % [acc_idx, f, ftr.name, str(ftr.global_position), str(ftr.velocity)])
				if ftr._hitstop_timer > FighterBase.HITSTOP_MAX_CAP + 0.001:
					if hitstop_errors.size() < 8:
						hitstop_errors.append("acc=%d f=%d ftr=%s hs=%.3f" % [acc_idx, f, ftr.name, ftr._hitstop_timer])
				if ftr.state == FighterBase.State.ATTACK and ftr._active_move.is_empty():
					if empty_atk_errors.size() < 8:
						empty_atk_errors.append("acc=%d f=%d ftr=%s" % [acc_idx, f, ftr.name])

				var st_int := int(ftr.state)
				var prev_st := int(fighter_last_state.get(fid, -1))
				if st_int == prev_st and st_int in [
					FighterBase.State.ATTACK, FighterBase.State.CHARGING,
					FighterBase.State.CHASE_DASH, FighterBase.State.GRAB_HOLD,
					FighterBase.State.STUNNED, FighterBase.State.THROW_WINDUP
				]:
					fighter_stuck_frames[fid] = int(fighter_stuck_frames.get(fid, 0)) + 1
					var max_allowed := 196 if st_int == FighterBase.State.CHARGING else 156
					if int(fighter_stuck_frames[fid]) > max_allowed and stuck_errors.size() < 8:
						stuck_errors.append("acc=%d f=%d ftr=%s st=%d frames=%d move=%s" % [
							acc_idx, f, ftr.name, st_int, int(fighter_stuck_frames[fid]), str(ftr._active_move.get("id", ""))
						])
				else:
					fighter_stuck_frames[fid] = 0
					fighter_last_state[fid] = st_int

	for act in combat_actions:
		Input.action_release(act)
	await physics_frame
	await physics_frame

	# Verify post-mash clean recovery and reticle hide on Z release
	p.set_aim_visual(false)
	var reticle_hidden_ok := (p.aim_ring == null or not p.aim_ring.visible) and (p.aim_crosshair == null or not p.aim_crosshair.visible) and (p._aim_line == null or not p._aim_line.visible)
	_assert(accs.size() == 19 and total_frames >= 1200, "all_19_accs_over_1200_frames", "accs=%d frames=%d" % [accs.size(), total_frames])
	_assert(unexpected_swap_errors.is_empty(), "zero_midmatch_loadout_swaps_under_fkey_mash", ", ".join(unexpected_swap_errors))
	_assert(nan_errors.is_empty(), "zero_nan_positions_and_velocities", ", ".join(nan_errors))
	_assert(stuck_errors.is_empty(), "zero_watchdog_state_freezes", ", ".join(stuck_errors))
	_assert(hitstop_errors.is_empty() and time_scale_errors == 0, "zero_hitstop_or_timescale_locks", "hs=%s ts=%d" % [", ".join(hitstop_errors), time_scale_errors])
	_assert(empty_atk_errors.is_empty(), "zero_empty_active_move_in_attack", ", ".join(empty_atk_errors))
	_assert(reticle_hidden_ok, "post_mash_reticle_clean_hidden", "")

	# Also directly verify Watchdog recovery if a fighter somehow enters frozen ATTACK/CHARGING/CHASE_DASH/GRAB_HOLD/STUNNED
	p.reset_for_match(Vector3.ZERO, Vector3.RIGHT)
	p.state = FighterBase.State.ATTACK
	p._active_move = {}
	await physics_frame
	var rec_empty_ok := (p.state == FighterBase.State.IDLE)

	p.state = FighterBase.State.STUNNED
	p._last_watched_state = int(FighterBase.State.STUNNED)
	p._hitstun_timer = -0.1
	p._state_stuck_timer = 0.40
	await physics_frame
	var rec_stun_ok := (p.state == FighterBase.State.IDLE)

	p.state = FighterBase.State.CHASE_DASH
	p._last_watched_state = int(FighterBase.State.CHASE_DASH)
	p._state_stuck_timer = 1.45
	await physics_frame
	var rec_chase_ok := (p.state == FighterBase.State.IDLE)

	p.state = FighterBase.State.GRAB_HOLD
	p._last_watched_state = int(FighterBase.State.GRAB_HOLD)
	p._state_timer = 1.0
	p._state_stuck_timer = 2.25
	await physics_frame
	var rec_grab_ok := (p.state == FighterBase.State.IDLE)

	_assert(rec_empty_ok and rec_stun_ok and rec_chase_ok and rec_grab_ok, "watchdog_explicit_recovery_all_states", "empty=%s stun=%s chase=%s grab=%s" % [str(rec_empty_ok), str(rec_stun_ok), str(rec_chase_ok), str(rec_grab_ok)])

	print("=== KEY MASH STABILITY SUMMARY: %d passed, %d failed (frames=%d) ===" % [_passed, _failures.size(), total_frames])
	quit(0 if _failures.is_empty() else 1)
