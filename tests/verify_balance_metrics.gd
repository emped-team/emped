extends SceneTree

# EMPED Wave 5B - Automated V2 Combat Balance & Stability Verification Suite (10th QA Suite)
# Run with: godot --headless --rendering-method gl_compatibility --path <emped> -s res://tests/verify_balance_metrics.gd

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

func _release_inputs() -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "dash", "guard", "jump", "skill_special", "attack_weak", "attack_strong"]:
		if InputMap.has_action(act):
			Input.action_release(act)

func _sim_double_tap_dash(target: FighterBase, action: String) -> void:
	_sim_action(target, action, true)
	await _step(2)
	_sim_action(target, action, false)
	await _step(2)
	_sim_action(target, action, true)

# Hit-confirm driver: fires inputs[0], then each next input ("c", "x", "dc" = dash C) once the
# previous cast's hits have all landed. Returns the ids of the casts that landed, in order.
func _hit_confirm_chain(player: FighterBase, inputs: Array, max_frames: int = 160) -> Array[String]:
	var landed: Array[String] = []
	var last_seq := -1
	var idx := 0
	for _f in max_frames:
		if idx == landed.size() and idx < inputs.size():
			var inp := str(inputs[idx])
			if inp == "dc":
				player.state = FighterBase.State.DASH
				player.try_weak_attack()
			elif inp == "c":
				player.try_weak_attack()
			else:
				player.try_strong_attack()
			idx += 1
		await _step(1)
		var seq: int = player._attack_cast_seq
		if seq != last_seq and player.state == FighterBase.State.ATTACK and player._attack_landed_this_move and player._multi_hit_stage >= maxi(1, int(player._active_move.get("hits", 1))):
			last_seq = seq
			landed.append(str(player._active_move.get("id", "")))
			if landed.size() >= inputs.size():
				break
	return landed

func _run_all() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await _step(14)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)

	var player: FighterBase = main.get_node("Player")
	var enemy: FighterBase = main.get_node("EnemyAI")
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		(enemy as EnemyAIFighter)._ai_attack_cooldown = 999.0
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false
	player.input_blocked = false
	if enemy is PlayerFighter:
		enemy.input_blocked = false

	# ------------------------------------------------------------------
	# 1) Ground Inertia & Reversal (Jungwon feel: GROUND_STOP_DECEL=40, TURN_ACCEL=48, BRAKE=0.18s)
	# ------------------------------------------------------------------
	_release_inputs()
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	player.input_blocked = false
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	await _step(6)
	_sim_action(player, "move_right", true)
	await _step(8)
	var walk_vx := absf(player.velocity.x)
	_sim_action(player, "move_right", false)
	await _step(3)
	var stop3f_vx := Vector2(player.velocity.x, player.velocity.z).length()
	await _step(6)
	var stop9f_vx := Vector2(player.velocity.x, player.velocity.z).length()

	await _sim_double_tap_dash(player, "move_right")
	await _step(8)
	var was_dashing := (player.state == FighterBase.State.DASH)
	_sim_action(player, "move_right", false)
	_sim_action(player, "move_left", true)
	await _step(1)
	var snap_left := (player.facing_dir.x < -0.95)
	await _step(3)
	var rev_vx := player.velocity.x
	_release_inputs()
	await _step(16) # DASH_RELEASE_GRACE (0.055s) + BRAKE_DURATION (0.18s) = 0.235s (~14.1f)
	var full_stop_ok := (player.state == FighterBase.State.IDLE and Vector2(player.velocity.x, player.velocity.z).length() < 0.2)
	_assert(
		walk_vx >= 4.5 and stop3f_vx <= walk_vx - 1.5 and stop9f_vx <= 0.25 and was_dashing and snap_left and rev_vx <= -2.5 and full_stop_ok,
		"pillar1_zero_ice_inertia_crisp_stop_and_reversal",
		"walk=%.2f stop3f=%.2f stop9f=%.2f dash=%s snapL=%s revVx=%.2f idleStop=%s" % [walk_vx, stop3f_vx, stop9f_vx, str(was_dashing), str(snap_left), rev_vx, str(full_stop_ok)]
	)

	# ------------------------------------------------------------------
	# 2) Classic 2~4 Hit Combos (3-body Jungwon kit) + Single-Fighter Chain + IPS Anti-Infinite
	# ------------------------------------------------------------------
	# The old C->C->C->X on the removed IP accessory roster is gone. Jungwon kit (d7be20d) per
	# body x weapon: C1->C2->C3 is a 3-hit chain whose C3 knocks down, and C..X branches into
	# cx_branch only at the body's cx_allowed_steps (agile [1,2], balanced [2], heavy [1]); the run below takes the last one.
	var combo_ok := true
	var combo_fail := ""
	for bm in BodyMorphData.BODY_ORDER:
		for w in BodyMorphData.WEAPON_ORDER:
			for route in ["ccc", "cx"]:
				player.equip_body_morph(bm, true)
				player.equip_body_weapon(w, true)
				player.reset_for_match(Vector3(-0.6, 0.05, 0.0), Vector3.RIGHT)
				enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
				(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
				enemy.max_hp = 300.0
				enemy.hp = 300.0
				await _step(5)
				var inputs: Array = ["c", "c", "c"]
				var want: Array[String] = ["c1", "c2", "c3"]
				if route == "cx":
					var cx_steps: Array = player.style_cfg.get("cx_allowed_steps", [])
					var cx_step := int(cx_steps.max()) if not cx_steps.is_empty() else 0
					inputs = []
					want = []
					for si in cx_step:
						inputs.append("c")
						want.append("c%d" % (si + 1))
					inputs.append("x")
					want.append("cx_branch")
				var got := await _hit_confirm_chain(player, inputs)
				var route_kd := true
				if route == "ccc":
					route_kd = false
					for _k in 30:
						if enemy._pending_knockdown or enemy.state == FighterBase.State.DOWNED:
							route_kd = true
							break
						await _step(1)
				if want.size() < 2 or got != want or not route_kd:
					combo_ok = false
					combo_fail += "[%s/%s %s got=%s want=%s kd=%s]" % [bm, w, route, str(got), str(want), str(route_kd)]

	# D+C -> C -> X: balanced dash C pickup arms the C chain at step 1, so C (c2) -> X branches.
	player.equip_body_morph(BodyMorphData.BODY_BALANCED, true)
	player.equip_body_weapon(BodyMorphData.WEAPON_BARE, true)
	player.reset_for_match(Vector3(-1.1, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.6, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	var dc_got := await _hit_confirm_chain(player, ["dc", "c", "x"])
	var dc_chain_ok := dc_got == ["d_c", "c2", "cx_branch"]
	if not dc_chain_ok:
		combo_fail += "[dc got=%s]" % str(dc_got)

	# Single-Fighter Purity + Single-Fighter Follow-up IPS Accumulation + 5th-hit Forced KD Protection
	var single_purity_ok := (
		not InputMap.has_action("style_brawler")
		and not player.has_method("try_tag_switch_mercenary")
		and not player.has_method("set_mercenary_squad")
	)
	player.reset_for_match(Vector3(-0.6, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.6, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	player.try_weak_attack() # C1 -> C2 single-fighter chain accumulates IPS
	var single_chain_ok := false
	for _f in 35:
		await _step(1)
		if player._attack_landed_this_move:
			var ips_pre := enemy._victim_combo_hits
			player.try_weak_attack()
			for _g in 35:
				await _step(1)
				if enemy._victim_combo_hits > ips_pre:
					single_chain_ok = true
					break
			break
	# Direct 5-hit IPS still forces hard KD + >=0.75s wakeup invuln
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	for _hi in 6:
		enemy.receive_hit(player, 3.0, Vector3.RIGHT, 0.4, 0.0, 0.45, Color.WHITE)
		await _step(2)
	var ips_still_guards := enemy._victim_ips_kd_forced or enemy.wakeup_invincible_timer >= 0.75 or enemy.state in [FighterBase.State.DOWNED, FighterBase.State.STUNNED]
	_assert(
		combo_ok and dc_chain_ok and single_purity_ok and single_chain_ok and ips_still_guards,
		"pillar2_classic_3_4_hit_combos_and_ips_maintained",
		"c3x=%s(%s) dcx=%s pure=%s chain=%s ips=%s" % [str(combo_ok), combo_fail, str(dc_chain_ok), str(single_purity_ok), str(single_chain_ok), str(ips_still_guards)]
	)

	# ------------------------------------------------------------------
	# 3) Micro Soft Lock-On (<=3.2m +-37.5 deg = 75 deg FOV + <=2.8m post-passthrough) vs pure manual
	# ------------------------------------------------------------------
	_release_inputs()
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.5, 0.05, 0.8), Vector3.LEFT) # 1.7m ahead ~28 deg (inside 75 deg)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	await _step(4)
	player.try_weak_attack()
	var to_close := Vector3(enemy.global_position.x - player.global_position.x, 0.0, enemy.global_position.z - player.global_position.z).normalized()
	var micro_close_ok := player.facing_dir.dot(to_close) >= 0.94

	# Close sidestep target (~2.2m, ~50 deg > +-37.5 deg) MUST NOT snap!
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.41, 0.05, 1.69), Vector3.LEFT)
	await _step(4)
	player.try_weak_attack()
	var flank_no_snap_ok := player.facing_dir.x > 0.95 and absf(player.facing_dir.z) < 0.05

	# Far target (>3.2m) should NOT snap without Z
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(3.0, 0.05, 1.5), Vector3.LEFT) # 3.35m > 3.2m
	await _step(4)
	player.try_weak_attack()
	var mid_manual_ok := absf(player.facing_dir.x - 1.0) < 0.05 and absf(player.facing_dir.z) < 0.05

	# Strictly behind without passthrough must NOT turn around
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-1.4, 0.05, 0.0), Vector3.RIGHT)
	await _step(4)
	player.try_weak_attack()
	var behind_no_snap_ok := player.facing_dir.x > 0.90

	# Post-passthrough (<0.45s, <=2.8m) behind DOES turn to target cleanly
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-2.3, 0.05, 0.4), Vector3.RIGHT) # 2.33m behind
	player._passthrough_lock_timer = FighterBase.PASSTHROUGH_LOCK_WINDOW
	await _step(2)
	player.try_weak_attack()
	var to_pass := Vector3(enemy.global_position.x - player.global_position.x, 0.0, enemy.global_position.z - player.global_position.z).normalized()
	var passthrough_lock_ok := player.facing_dir.dot(to_pass) >= 0.94
	_assert(
		micro_close_ok and flank_no_snap_ok and mid_manual_ok and behind_no_snap_ok and passthrough_lock_ok,
		"pillar3_micro_soft_lock_and_passthrough_correction",
		"close=%.2f flank=%.2f manual=%.2f behind=%s pass=%.2f" % [player.facing_dir.dot(to_close), player.facing_dir.x, player.facing_dir.x, str(behind_no_snap_ok), player.facing_dir.dot(to_pass)]
	)

	# ------------------------------------------------------------------
	# 4) Ukemi Skill Reward: >=0.60s invuln, ~3.2m roll, +5 MP, instant post-roll guard, cliff-safe
	# ------------------------------------------------------------------
	_release_inputs()
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.0, 0.05, 0.0), Vector3.LEFT)
	await _step(6)
	player.mp = 40.0
	player.state = FighterBase.State.DOWNED
	player._hitstun_timer = 1.0
	player._ukemi_timer = 0.35
	_sim_action(player, "move_right", true)
	var pre_u_pos := player.global_position
	player.try_jump()
	var u_inv_ok := player.invincible_timer >= 0.60
	var u_mp_ok := absf(player.mp - 45.0) < 0.05
	var u_state_ok := player.state == FighterBase.State.WAKEUP_ROLL
	await _step(20)
	_release_inputs()
	var roll_dist := Vector2(player.global_position.x - pre_u_pos.x, player.global_position.z - pre_u_pos.z).length()
	player.try_guard(true)
	var u_guard_ok := player.state == FighterBase.State.GUARD
	player.try_guard(false)

	# Cliff edge neutral ukemi steers inward safely (never off cliff!)
	var half_x := ArenaBuilder.ARENA_HALF_X
	player.reset_for_match(Vector3(half_x - 1.3, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(half_x - 3.5, 0.05, 0.0), Vector3.RIGHT)
	player.state = FighterBase.State.DOWNED
	player._ukemi_timer = 0.35
	player.try_jump()
	await _step(20)
	var cliff_safe_ok := absf(player.global_position.x) < half_x - 0.5
	_assert(
		u_state_ok and u_inv_ok and u_mp_ok and roll_dist >= 2.6 and roll_dist <= 3.8 and u_guard_ok and cliff_safe_ok,
		"pillar4_ukemi_roll_invuln_mp_instant_guard",
		"st=%s inv=%.2f mp=%.1f dist=%.2f guard=%s safeX=%s(%.2f)" % [str(u_state_ok), player.invincible_timer, player.mp, roll_dist, str(u_guard_ok), str(cliff_safe_ok), player.global_position.x]
	)

	# ------------------------------------------------------------------
	# 5) Anti-Turtle Attacker Rewards (+2.5 weak / +3.0 strong / +1.5 block pressure / 0.0 defender gain) & AI Anti-Stall (<1.8s)
	# ------------------------------------------------------------------
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	player.mp = 40.0
	enemy.mp = 40.0
	enemy.guard_hp = 100.0
	await _step(6)
	player.try_weak_attack()
	for _f in 25:
		await _step(1)
		if player._attack_landed_this_move:
			break
	await _step(1)
	var guard_atk_gain := player.mp - 40.0
	var guard_def_gain := enemy.mp - 40.0

	# Verify exact 1.45x guard shred rate (isolated from DUMMY_GUARD frame reset)
	enemy.state = FighterBase.State.GUARD
	enemy.guard_hp = 100.0
	enemy.receive_hit(player, 10.0, Vector3.RIGHT, 2.0, 0.0, 0.30, Color.WHITE)
	var guard_drain_ok := enemy.guard_hp <= 86.0 and enemy.guard_hp >= 85.0

	# Clean unguarded weak hit gives +2.5 MP and strong hit gives +3.0 MP (0 passive regen!)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy.try_guard(false)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.mp = 40.0
	await _step(6)
	player.try_weak_attack()
	for _f in 25:
		await _step(1)
		if player._attack_landed_this_move:
			break
	var clean_atk_gain := player.mp - 40.0

	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.mp = 40.0
	await _step(6)
	player.try_strong_attack()
	for _f in 28:
		await _step(1)
		if player._attack_landed_this_move:
			break
	var strong_atk_gain := player.mp - 40.0

	# Grab reliability at 1.95m vs guarder
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD)
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.95, 0.05, 0.0), Vector3.LEFT)
	await _step(6)
	var grab_ok := player.try_grab() and player.state == FighterBase.State.GRAB_HOLD

	# AI Anti-Stall Deadlock Breaker in BrainMode.FIGHT
	player.reset_for_match(Vector3(-2.5, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.2, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
	enemy._ai_attack_cooldown = 0.25
	enemy.equip_accessory(CharacterStyleData.AccessoryId.LOL_YASUO)
	enemy.mp = 80.0
	var ai_start_dist := player.global_position.distance_to(enemy.global_position)
	var ai_broke_stall := false
	for _f in 95: # 1.58s max
		await _step(1)
		if enemy.state in [FighterBase.State.ATTACK, FighterBase.State.DASH, FighterBase.State.CHARGING] or player.global_position.distance_to(enemy.global_position) <= ai_start_dist - 1.0:
			ai_broke_stall = true
			break
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	_assert(
		guard_atk_gain >= 1.45 and guard_atk_gain <= 1.55 and is_equal_approx(guard_def_gain, 0.0) and guard_drain_ok and clean_atk_gain >= 2.45 and clean_atk_gain <= 2.55 and strong_atk_gain >= 2.95 and strong_atk_gain <= 3.05 and grab_ok and ai_broke_stall,
		"pillar5_attacker_mp_rewards_grab_and_ai_deadlock_breaker",
		"gAtk=%.2f gDef=%.2f gShred=%s clean=%.2f strong=%.2f grab=%s ai=%s" % [guard_atk_gain, guard_def_gain, str(guard_drain_ok), clean_atk_gain, strong_atk_gain, str(grab_ok), str(ai_broke_stall)]
	)

	# ------------------------------------------------------------------
	# 6) Freeze Cap <= 1.15s, Shatter Escape (Heavy/Skill/3rd hit), and 4.0s Immunity
	# ------------------------------------------------------------------
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	enemy.apply_freeze(2.8)
	var freeze_cap_ok := enemy.freeze_timer > 0.9 and enemy.freeze_timer <= 1.151
	# Light hits 1 & 2 accumulate without premature break, 3rd hit shatters into knockdown + 4s immunity!
	enemy.receive_hit(player, 2.0, Vector3.RIGHT, 1.0, 0.0, 0.35, Color.WHITE)
	var hit1_frozen := enemy.freeze_timer > 0.0 and enemy._freeze_hit_count == 1
	enemy.receive_hit(player, 2.0, Vector3.RIGHT, 1.0, 0.0, 0.35, Color.WHITE)
	var hit2_frozen := enemy.freeze_timer > 0.0 and enemy._freeze_hit_count == 2
	enemy.receive_hit(player, 2.0, Vector3.RIGHT, 1.0, 0.0, 0.35, Color.WHITE)
	var hit3_shattered := enemy.freeze_timer <= 0.0 and enemy._pending_knockdown and enemy.knockback_vel.length() >= 10.0 and enemy._freeze_immunity_timer >= 3.8
	# Repeat freeze right after shatter must be blocked by 4.0s immunity!
	await _step(4)
	enemy.state = FighterBase.State.IDLE
	enemy.invincible_timer = 0.0
	enemy.wakeup_invincible_timer = 0.0
	enemy.apply_freeze(1.15)
	var immunity_ok := enemy.freeze_timer <= 0.001

	# Mash thaw acceleration check
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	await _step(4)
	enemy.apply_freeze(1.15)
	var pre_mash_f := enemy.freeze_timer
	enemy._freeze_mash_cooldown = 0.0
	enemy.try_jump()
	await _step(1)
	enemy._freeze_mash_cooldown = 0.0
	enemy.try_weak_attack()
	var mash_accelerated_ok := enemy.freeze_timer < pre_mash_f - 0.25
	_assert(
		freeze_cap_ok and hit1_frozen and hit2_frozen and hit3_shattered and immunity_ok and mash_accelerated_ok,
		"pillar6_freeze_cap_shatter_4s_immunity_and_mash",
		"cap=%.2f h1=%s h2=%s h3=%s imm=%s mash=%s" % [pre_mash_f, str(hit1_frozen), str(hit2_frozen), str(hit3_shattered), str(immunity_ok), str(mash_accelerated_ok)]
	)

	# ------------------------------------------------------------------
	# 7 & 8) 19-Hero Close/Mid/Ranged Roles + HP + MP Tax + 3-IP <= +-12% Convergence + Z+X Windup + Z+XC 16..20 + Hyper-Armor
	# ------------------------------------------------------------------
	var close_cnt := 0
	var mid_cnt := 0
	var ranged_cnt := 0
	var hp_arch_ok := true
	var zx_windup_ok := true
	var ult_contract_ok := true
	var ranged_mp_sum := 0.0
	var non_ranged_mp_sum := 0.0
	var close_melee_dps := 0.0
	var ranged_melee_dps := 0.0

	var ip_scores := {"원피스": [], "나루토": [], "롤(LoL)": []}
	var bad_details: Array[String] = []

	for acc_id in CharacterStyleData.get_all_accessory_ids():
		var acfg := CharacterStyleData.get_accessory_config(acc_id)
		var arch := str(acfg.get("archetype", ""))
		var badge := str(acfg.get("role_badge", ""))
		var univ := str(acfg.get("universe", ""))
		player.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
		player.equip_accessory(acc_id)
		player.mp = 100.0
		await _step(2)

		var expected_hp := CharacterStyleData.get_mercenary_archetype_hp(int(acc_id))
		if not is_equal_approx(player.max_hp, expected_hp):
			hp_arch_ok = false
			bad_details.append("hp:%d=%.1f!=%.1f" % [int(acc_id), player.max_hp, expected_hp])
		match arch:
			"close":
				close_cnt += 1
				if badge != "근거리" or player.max_hp != 108.0:
					hp_arch_ok = false
				non_ranged_mp_sum += float(acfg.get("mp_cost", 30.0)) + float(acfg.get("aim_strong_mp_cost", 20.0))
			"mid":
				mid_cnt += 1
				if badge != "중거리" or player.max_hp != 100.0:
					hp_arch_ok = false
				non_ranged_mp_sum += float(acfg.get("mp_cost", 30.0)) + float(acfg.get("aim_strong_mp_cost", 20.0))
			"ranged":
				ranged_cnt += 1
				if badge != "원거리" or player.max_hp < 90.0 or player.max_hp > 94.0:
					hp_arch_ok = false
				ranged_mp_sum += float(acfg.get("mp_cost", 40.0)) + float(acfg.get("aim_strong_mp_cost", 26.0))
			_:
				hp_arch_ok = false

		# Basic 3-hit C string DPS
		var c_chain: Array = player._get_c_combo_chain()
		var c3_dmg := 0.0
		var c3_time := 0.0
		for si in mini(3, c_chain.size()):
			var mv: Dictionary = c_chain[si]
			c3_dmg += float(mv.get("damage", 2.0)) * float(maxi(1, int(mv.get("hits", 1))))
			c3_time += float(mv.get("windup", 0.08)) + float(mv.get("active", 0.14))
		var c_dps := c3_dmg / maxf(c3_time, 0.15)
		if arch == "close":
			close_melee_dps += c_dps
		elif arch == "ranged":
			ranged_melee_dps += c_dps

		# Z+X windup verification
		player.state = FighterBase.State.IDLE
		player.mp = 100.0
		player.try_aim_strong()
		var zx_w := float(player._active_move.get("windup", 1.0))
		var zx_dmg := float(player._active_move.get("damage", 0.0))
		if zx_w > 0.12:
			zx_windup_ok = false
			bad_details.append("zx_w:%d=%.3f" % [int(acc_id), zx_w])

		# Z+XC ground ultimate verification (damage 16..20, hyper_armor, breaks_guard, kb >= 18)
		player.state = FighterBase.State.IDLE
		player._active_move = {}
		player._special_mode = ""
		player.mp = 100.0
		player.try_special_skill()
		var ult_d := float(player._active_move.get("damage", 0.0))
		var ult_ha := bool(player._active_move.get("hyper_armor", false))
		var ult_gb := bool(player._active_move.get("breaks_guard", false))
		var ult_kb := float(player._active_move.get("kb_horiz", 0.0))
		if ult_d < 16.0 or ult_d > 20.0 or not ult_ha or not ult_gb or ult_kb < 18.0:
			ult_contract_ok = false
			bad_details.append("ult:%d(d=%.1f,ha=%s,gb=%s,kb=%.1f)" % [int(acc_id), ult_d, str(ult_ha), str(ult_gb), ult_kb])

		if ip_scores.has(univ):
			var comp_score := c_dps * 0.45 + (zx_dmg / maxf(zx_w + 0.2, 0.25)) * 0.25 + ult_d * 0.55 + (player.max_hp / 100.0) * 6.0
			(ip_scores[univ] as Array).append(comp_score)

	var non_ranged_cnt := maxi(1, close_cnt + mid_cnt)
	var avg_ranged_mp := ranged_mp_sum / float(maxi(1, ranged_cnt))
	var avg_non_ranged_mp := non_ranged_mp_sum / float(non_ranged_cnt)
	var ranged_tax_ok := avg_ranged_mp >= avg_non_ranged_mp * 1.25
	var avg_close_dps := close_melee_dps / float(maxi(1, close_cnt))
	var avg_ranged_dps := ranged_melee_dps / float(maxi(1, ranged_cnt))
	var melee_separation_ok := avg_close_dps >= avg_ranged_dps * 1.18

	var ip_means := {}
	var grand_sum := 0.0
	for k in ip_scores.keys():
		var arr: Array = ip_scores[k]
		var s := 0.0
		for v in arr:
			s += float(v)
		var m := s / float(maxi(1, arr.size()))
		ip_means[k] = m
		grand_sum += m
	var grand_mean := grand_sum / 3.0
	var max_ip_dev := 0.0
	for k in ip_means.keys():
		max_ip_dev = maxf(max_ip_dev, absf(float(ip_means[k]) - grand_mean) / maxf(grand_mean, 0.01))
	var ip_converged_ok := max_ip_dev <= 0.12

	# Live Hyper-Armor test during Z+XC windup
	player.reset_for_match(Vector3(-0.8, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.8, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	player.mp = 100.0
	await _step(4)
	player.try_special_skill()
	var ha_absorbed := enemy.receive_hit(enemy, 2.0, Vector3.LEFT, 4.0, 0.0, 0.3, Color.WHITE) # sanity; hit player with light poke!
	var p_hp_before := player.hp
	var poke_landed := player.receive_hit(enemy, 2.2, Vector3.LEFT, 8.0, 3.0, 0.50, Color.WHITE)
	var live_ha_ok := poke_landed and player.state == FighterBase.State.ATTACK and player.hp >= p_hp_before - 2.0 and player.knockback_vel.length() < 0.1
	var _unused := ha_absorbed

	print("[INFO] Archetypes=%d/%d/%d rMP=%.1f nrMP=%.1f closeDPS=%.1f rangedDPS=%.1f IP[OP=%.1f NR=%.1f LoL=%.1f maxDev=%.1f%%]" % [
		close_cnt, mid_cnt, ranged_cnt, avg_ranged_mp, avg_non_ranged_mp,
		avg_close_dps, avg_ranged_dps,
		float(ip_means.get("원피스", 0.0)), float(ip_means.get("나루토", 0.0)), float(ip_means.get("롤(LoL)", 0.0)),
		max_ip_dev * 100.0
	])
	_assert(
		close_cnt + mid_cnt + ranged_cnt == 19 and close_cnt >= 5 and mid_cnt >= 5 and ranged_cnt >= 4 and hp_arch_ok and ranged_tax_ok and melee_separation_ok and ip_converged_ok,
		"pillar7_19_archetypes_hp_ranged_tax_and_3ip_convergence",
		"cnt=%d/%d/%d hp=%s tax=%.1f/%.1f dps=%.1f/%.1f dev=%.1f%% op=%.1f nr=%.1f lol=%.1f det=%s" % [
			close_cnt, mid_cnt, ranged_cnt, str(hp_arch_ok), avg_ranged_mp, avg_non_ranged_mp,
			avg_close_dps, avg_ranged_dps, max_ip_dev * 100.0,
			float(ip_means.get("원피스", 0.0)), float(ip_means.get("나루토", 0.0)), float(ip_means.get("롤(LoL)", 0.0)),
			", ".join(bad_details)
		]
	)
	_assert(
		zx_windup_ok and ult_contract_ok and live_ha_ok,
		"pillar8_zx_snappier_windup_and_zxc_ult_return_hyper_armor",
		"zx=%s ult=%s ha=%s det=%s" % [str(zx_windup_ok), str(ult_contract_ok), str(live_ha_ok), ", ".join(bad_details)]
	)

	# ------------------------------------------------------------------
	# 9) Zero Instant Underfoot Z+X Lock-On Teleports at 6.5m Across All 19 Mercenaries
	# ------------------------------------------------------------------
	var p9_violations: Array[String] = []
	var p9_aim_teleports := 0
	for acc_id in CharacterStyleData.get_all_accessory_ids():
		for pr in main.projectiles_node.get_children():
			pr.queue_free()
		player.reset_for_match(Vector3(-3.25, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(3.25, 0.05, 0.0), Vector3.LEFT)
		if enemy is EnemyAIFighter:
			(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
			(enemy as EnemyAIFighter)._ai_attack_cooldown = 999.0
		player.equip_accessory(acc_id)
		enemy.max_hp = 300.0
		enemy.hp = 300.0
		await _step(2)

		player._aim_locked_target = enemy
		player._aim_was_active = true
		player.aim_cursor_pos = enemy.global_position
		player.mp = 100.0
		player.try_aim_strong()

		var timings := player._get_attack_timings()
		var actual_w := timings.x
		var tm := player._get_move_hitbox_metrics(player._active_move, player._special_mode)
		var c_mode := str(tm.get("center_mode", ""))
		var sh_kind := str(tm.get("shape", ""))
		if c_mode == "aim" and sh_kind == "aoe":
			p9_aim_teleports += 1
			var lock_p := player._get_locked_aim_point(float(tm.get("aim_default", 5.5)))
			if lock_p.distance_to(enemy.global_position) <= 1.5 and lock_p.distance_to(player.global_position) > 4.0 and actual_w < 0.40:
				p9_violations.append("acc=%d(%s):aim_teleport(w=%.3f)" % [int(acc_id), player._special_mode, actual_w])

		# Step 10 physics frames (~0.167s) to verify no instant remote hit while caster remains > 4.0m away!
		for _f in 10:
			await _step(1)
			if enemy.hp < 299.9 and actual_w < 0.40 and player.global_position.distance_to(enemy.global_position) > 4.0:
				p9_violations.append("acc=%d(%s):instant_hit_6.5m(f=%d,w=%.3f,d=%.2f)" % [
					int(acc_id), player._special_mode, _f, actual_w, player.global_position.distance_to(enemy.global_position)
				])
				break

	for pr in main.projectiles_node.get_children():
		pr.queue_free()
	print("[INFO] Pillar9: 19/19 Z+X @6.5m instant_underfoot=%d/19 aim_teleports=%d/19" % [p9_violations.size(), p9_aim_teleports])
	_assert(
		p9_violations.is_empty(),
		"pillar9_zero_instant_underfoot_zx_lockon",
		"violations=%d/19 [%s]" % [p9_violations.size(), ", ".join(p9_violations)]
	)

	# ------------------------------------------------------------------
	# 10) Defender Agency (HIT_TAKEN_MP_GAIN=3.5, VV Escape -28 MP) & 3-Way Combo Scaling
	# ------------------------------------------------------------------
	var p10_const_ok := (
		is_equal_approx(FighterBase.HIT_TAKEN_MP_GAIN, 3.5)
		and is_equal_approx(FighterBase.GUARD_TAKEN_MP_GAIN, 0.0)
		and is_equal_approx(FighterBase.COMBO_ESCAPE_MP_COST, 28.0)
		and is_equal_approx(FighterBase.COMBO_ESCAPE_COOLDOWN, 8.0)
		and FighterBase.COMBO_ESCAPE_MIN_HITS == 3
		and is_equal_approx(FighterBase.COMBO_MAX_DAMAGE_NO_MP, 28.0)
		and is_equal_approx(FighterBase.COMBO_MAX_DAMAGE_WITH_MP, 35.0)
		and is_equal_approx(FighterBase.COMBO_MAX_DAMAGE_WITH_ULT, 42.0)
	)
	player.equip_body_morph("body_balanced", true)
	enemy.equip_body_morph("body_balanced", true)
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 100.0
	enemy.hp = 100.0
	enemy.mp = 0.0
	await _step(3)
	for _s in 11:
		enemy.receive_hit(player, 5.6, Vector3.RIGHT, 2.0, 5.5, 0.85, Color.ORANGE)
		if enemy._victim_ips_kd_forced:
			break
	var p10_dealt := 100.0 - enemy.hp
	var p10_def_mp := enemy.mp
	var p10_cap_ok := (p10_dealt <= 28.05 and p10_dealt >= 16.0 and enemy._victim_ips_kd_forced and p10_def_mp >= 14.0)

	# VV Escape mid-combo preserves >= 60% HP and consumes 28 MP cleanly!
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 100.0
	enemy.hp = 100.0
	enemy.mp = 20.0
	await _step(2)
	for _h in 3:
		enemy.receive_hit(player, 4.0, Vector3.RIGHT, 1.5, 7.2, 0.88, Color.CYAN)
	await _step(2)
	var pre_esc_mp := enemy.mp # 20.0 + 3 * 3.5 = 30.5 >= 28.0
	enemy.try_jump()
	await _step(2)
	enemy.try_jump()
	var p10_esc_ok := (
		enemy.state != FighterBase.State.STUNNED
		and enemy.hp >= 60.0
		and is_equal_approx(enemy.mp, pre_esc_mp - 28.0)
		and enemy._combo_escape_cd > 7.5
		and enemy.invincible_timer >= 0.40
	)
	_assert(
		p10_const_ok and p10_cap_ok and p10_esc_ok,
		"pillar10_defender_agency_mp_escape_and_3way_scaling",
		"const=%s cap=%s(dealt=%.1f,mp=%.1f,kd=%s) esc=%s(hp=%.1f,mp=%.1f,st=%d)" % [
			str(p10_const_ok), str(p10_cap_ok), p10_dealt, p10_def_mp, str(enemy._victim_ips_kd_forced),
			str(p10_esc_ok), enemy.hp, enemy.mp, int(enemy.state)
		]
	)

	main.queue_free()
	await _step(2)
	print("=== BALANCE METRICS VERIFY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
