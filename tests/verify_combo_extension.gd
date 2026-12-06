extends SceneTree

# ==============================================================================
# EMPED Combo Extension, Defender Agency (VV Escape) & 3-Way Scaling QA Suite
# Implements TC-01 .. TC-14 + TC-03F Static Restraint Audit + TC-05W live wall-splat gate from
# docs/combat/VERIFY_COMBO_EXTENSION_SPEC.md
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _held_keys: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _step(n: int) -> void:
	for _i in n:
		await physics_frame

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		var msg := "%s :: %s" % [label, detail] if detail != "" else label
		_failures.append(msg)
		print("[FAIL] %s" % msg)

func _key(code: Key, pressed: bool, is_echo: bool = false) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = is_echo
	if not is_echo:
		if pressed:
			_held_keys[code] = true
		else:
			_held_keys.erase(code)
	Input.parse_input_event(ev)

func _tap(code: Key, hold_frames: int = 2) -> void:
	_key(code, true)
	await _step(hold_frames)
	_key(code, false)

func _tap_xc(hold_frames: int = 2) -> void:
	_key(KEY_C, true)
	_key(KEY_X, true)
	await _step(hold_frames)
	_key(KEY_C, false)
	_key(KEY_X, false)

func _touch(idx: int, pressed: bool, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = pos
	Input.parse_input_event(ev)

func _release_all_keys() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _bone_w(f: FighterBase, bone_name: String) -> Vector3:
	if f != null and f.sd_rig != null and f.sd_rig._skeleton != null:
		var sk: Skeleton3D = f.sd_rig._skeleton
		var bi := sk.find_bone(bone_name)
		if bi >= 0:
			return (sk.global_transform * sk.get_bone_global_pose(bi)).origin
	return f.global_position if f != null else Vector3.ZERO

func _reset_pair(p: PlayerFighter, e: EnemyAIFighter, bm_p: String, wep_p: String, dist: float = 1.42, guard_dummy: bool = false, bm_e: String = BODY_MORPH.BODY_BALANCED) -> void:
	_release_all_keys()
	p.touch_release_all()
	JUNGWON_PROFILE.set_active_profile(JUNGWON_PROFILE.PROFILE_JUNGWON)
	p.set_fighter_combat_profile(JUNGWON_PROFILE.PROFILE_JUNGWON, false)
	e.set_fighter_combat_profile(JUNGWON_PROFILE.PROFILE_JUNGWON, false)
	p.equip_body_morph(bm_p, true)
	p.equip_body_weapon(wep_p, true)
	e.equip_body_morph(bm_e, true)
	e.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	p.training_infinite_mp = false
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD if guard_dummy else EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	p.max_hp = 100.0
	p.hp = 100.0
	e.max_hp = 100.0
	e.hp = 100.0
	p.mp = 0.0
	e.mp = 0.0
	await _step(5)

# Balanced DC -> X (jw_bal_blowback) toward a test wall placed `gap` m beyond the victim.
# Records whether the blowback landed, the victim's flat knockback, the first frame the victim
# touched the wall (and its knockback right then), and whether a wall splat happened.
func _tc05w_blowback_into_wall(p: PlayerFighter, e: EnemyAIFighter, wall: StaticBody3D, gap: float = 1.3) -> Dictionary:
	wall.global_position = Vector3(e.global_position.x + gap, 2.0, 0.0)
	await _step(1)
	await _tap(KEY_RIGHT, 2)
	await _step(2)
	_key(KEY_RIGHT, true)
	await _step(2)
	await _tap(KEY_C, 2)
	_key(KEY_RIGHT, false)
	await _step(18)
	var r := {
		"kind_before": e._victim_combo_ext_kind, "bb_landed": false, "seq_delta": 0, "max_kb": 0.0,
		"contact": false, "contact_kb": 0.0, "kind_at_contact": "", "splat": false, "kind_at_splat": "",
	}
	var seq0 := e.hit_reaction_seq
	await _tap(KEY_X, 2)
	var prev_kb := 0.0
	for _f in 60:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "jw_bal_blowback" and p._attack_landed_this_move:
			r["bb_landed"] = true
		var kb_now := Vector2(e.knockback_vel.x, e.knockback_vel.z).length()
		if bool(r["bb_landed"]):
			r["max_kb"] = maxf(float(r["max_kb"]), kb_now)
		if not bool(r["splat"]) and (e._victim_combo_ext_kind == "wall_splat" or e._wall_splat_stick_timer > 0.0):
			r["splat"] = true
			r["kind_at_splat"] = e._victim_combo_ext_kind
		if bool(r["bb_landed"]) and not bool(r["contact"]):
			for i in e.get_slide_collision_count():
				if e.get_slide_collision(i).get_collider() == wall:
					r["contact"] = true
					r["contact_kb"] = maxf(prev_kb, kb_now)
					r["kind_at_contact"] = e._victim_combo_ext_kind
					break
		prev_kb = kb_now
	r["seq_delta"] = e.hit_reaction_seq - seq0
	return r

func _run() -> void:
	# ==========================================================================
	# TC-03F: STATIC MOVE-TABLE RESTRAINT AUDIT (3 BODIES x 3 WEAPONS)
	# ==========================================================================
	# Jungwon kit (d7be20d, PATCH_INTEGRATION_GUIDE "컨셉 순수 분리"): Agile = air only
	# (no bounce / wall / OTG), Balanced = ground bounce (cx_branch) + MP extensions, Heavy =
	# ground pound + OTG on downed: X1 is its only bounce, the XC command grab is gone, X2 lost
	# can_wall_splat (low-knockback ground crush) and DX is a no-bounce slam knockback.
	var audit_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		for w in BODY_MORPH.WEAPON_ORDER:
			var cfg := JUNGWON_PROFILE.apply_jungwon_overrides(BODY_MORPH.get_body_weapon_config(bm, w), bm, w)
			var cmv := JUNGWON_PROFILE.get_jungwon_charge_move(bm, w, false)
			var bounce_ids: Array[String] = []
			var screw_ids: Array[String] = []
			var wall_ids: Array[String] = []
			var otg_ids: Array[String] = []
			var all_moves: Array[Dictionary] = []
			var c_list: Array = cfg.get("c_combo", [])
			if c_list.size() != 3:
				audit_errs.append("%s/%s:c_len=%d" % [bm, w, c_list.size()])
			for m in c_list:
				all_moves.append(m)
			for m in cfg.get("x_combo", []):
				all_moves.append(m)
			for k in ["cx_branch", "dash_c", "dash_x", "air_c", "air_x"]:
				if cfg.has(k) and cfg[k] is Dictionary:
					all_moves.append(cfg[k])
			all_moves.append(cmv)
			var sp_dict: Dictionary = cfg.get("specials", {})
			for sk in sp_dict.keys():
				if sp_dict[sk] is Dictionary:
					all_moves.append(sp_dict[sk])
			for mv in all_moves:
				var mid := str(mv.get("id", ""))
				if bool(mv.get("causes_bounce", false)):
					bounce_ids.append(mid)
				if bool(mv.get("causes_screw", false)):
					screw_ids.append(mid)
				if bool(mv.get("can_wall_splat", false)):
					wall_ids.append(mid)
				if bool(mv.get("otg_capable", false)) or bool(mv.get("hits_downed", false)):
					otg_ids.append(mid)
			var all_ids: Array[String] = []
			for mv2 in all_moves:
				all_ids.append(str(mv2.get("id", "")))
			if bm == BODY_MORPH.BODY_AGILE:
				# d7be20d also replaced the agile VXC screw (morph_agile_air_fin) with jw_agile_air_upper.
				var agile_upper_ok := str((sp_dict.get("j_x", {}) as Dictionary).get("id", "")) == "jw_agile_air_upper"
				if not bounce_ids.is_empty() or not screw_ids.is_empty() or not wall_ids.is_empty() or not otg_ids.is_empty() or not agile_upper_ok:
					audit_errs.append("%s/%s(b=%s,s=%s,w=%s,otg=%s)" % [bm, w, str(bounce_ids), str(screw_ids), str(wall_ids), str(otg_ids)])
			elif bm == BODY_MORPH.BODY_BALANCED:
				if (not bounce_ids.has("cx_branch")) or bounce_ids.has("c3") or bounce_ids.has("c4") or not screw_ids.is_empty() or not wall_ids.is_empty():
					audit_errs.append("%s/%s(b=%s,s=%s,w=%s)" % [bm, w, str(bounce_ids), str(screw_ids), str(wall_ids)])
			elif bm == BODY_MORPH.BODY_HEAVY:
				var heavy_otg_ok := otg_ids.has("c3") and otg_ids.has("x2") and otg_ids.has("d_x")
				if bounce_ids != ["x1"] or all_ids.has("jw_heavy_cmd_grab") or not screw_ids.is_empty() or not wall_ids.is_empty() or not heavy_otg_ok:
					audit_errs.append("%s/%s(b=%s,s=%s,w=%s,otg=%s)" % [bm, w, str(bounce_ids), str(screw_ids), str(wall_ids), str(otg_ids)])
	_assert(audit_errs.is_empty(), "TC-03F: Unified Jungwon move-table restraint audit (3 bodies x 3 weapons)", " | ".join(audit_errs))

	# Boot full MainGame scene for live physics, Skeleton3D & input verification
	var main: MainGame = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _step(8)
	main.hud.close_all_modals()
	if main.tutorial != null and main.tutorial.active:
		main.tutorial.stop_tutorial(false)
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)

	var p: PlayerFighter = main.player
	var e: EnemyAIFighter = main.enemy_ai

	# ==========================================================================
	# TC-01: AGILE UNIFIED JUNGWON AIR MP RE-JUMP EXTENSION (3 WEAPONS)
	#   C, X(Somersault), V, Air C, Air C, Air XC(MP Upper), V(2nd rejump!), Air C, Air C
	# ==========================================================================
	var tc01_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, w, 1.38)
		e.max_hp = 100.0
		e.hp = 100.0
		p.mp = 60.0
		var air_frames := 0
		var saw_rejump := false
		var saw_ext_c2 := false
		var third_jump_blocked := true
		var seen_moves: Array[String] = []

		# 1) C -> 2) X (Somersault Sky Kick Launcher)
		await _tap(KEY_C, 2)
		await _step(9)
		await _tap(KEY_X, 2)
		for _f in 18:
			await _step(1)
			if e.global_position.y >= 0.95 and p._attack_landed_this_move:
				break
		# 3) [V] Aqua Chase takeoff!
		await _tap(KEY_V, 2)
		for _f in 6:
			await _step(1)
			if not p.is_on_floor():
				air_frames += 1

		# 4..5) Air C -> Air C
		for _ac in 2:
			await _tap(KEY_C, 2)
			for _f in 11:
				await _step(1)
				if not p.is_on_floor():
					air_frames += 1
				if p.state == FighterBase.State.ATTACK:
					var mid := str(p._active_move.get("id", ""))
					if mid != "" and (seen_moves.is_empty() or seen_moves[seen_moves.size() - 1] != mid):
						seen_moves.append(mid)

		# 6) Air XC (MP Uppercut -> unlocks 2nd V!)
		_key(KEY_C, true)
		_key(KEY_X, true)
		await _step(2)
		_key(KEY_C, false)
		_key(KEY_X, false)
		for _f in 18:
			await _step(1)
			if not p.is_on_floor():
				air_frames += 1
			if p._jw_air_xc_landed:
				break

		# 7) 2nd Air [V] Re-Jump Extension (1/1)!
		await _tap(KEY_V, 2)
		for _f in 5:
			await _step(1)
			if not p.is_on_floor():
				air_frames += 1
			if p._air_rejump_used and e._victim_combo_ext_kind == "air_jump_cancel":
				saw_rejump = true

		# 8..9) Post-extension Air C -> C finisher!
		for _pe in 2:
			await _tap(KEY_C, 2)
			for _f in 11:
				await _step(1)
				if not p.is_on_floor():
					air_frames += 1
				if p.state == FighterBase.State.ATTACK:
					var mid2 := str(p._active_move.get("id", ""))
					if mid2 != "" and (seen_moves.is_empty() or seen_moves[seen_moves.size() - 1] != mid2):
						seen_moves.append(mid2)
					if mid2 == "air_c_ext2":
						saw_ext_c2 = true

		# Attempt illegal 3rd air V jump — MUST be rejected!
		var vy_before_v3 := p.velocity.y
		await _tap(KEY_V, 1)
		if p.velocity.y > vy_before_v3 + 1.0:
			third_jump_blocked = false

		for _land in 60:
			await _step(1)
			if not p.is_on_floor():
				air_frames += 1
			else:
				break

		var dealt := 100.0 - e.hp
		if not saw_rejump or not saw_ext_c2 or not third_jump_blocked or air_frames > 130 or dealt < 13.0 or dealt > 34.05:
			tc01_errs.append("%s(rej=%s ext2=%s v3ok=%s af=%d dmg=%.1f seq=%s)" % [
				w, str(saw_rejump), str(saw_ext_c2), str(third_jump_blocked), air_frames, dealt, str(seen_moves)
			])
	_assert(tc01_errs.is_empty(), "TC-01: Agile unified Jungwon MP air re-jump combo (C,X,V,C,C,XC,V,C,C) x 3 weapons", " | ".join(tc01_errs))

	# ==========================================================================
	# TC-02: AGILE AIR RE-JUMP BLOCKED ON WHIFF & GUARD
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 6.0)
	await _tap(KEY_V, 2)
	await _step(4)
	await _tap(KEY_C, 2)
	await _step(6)
	await _tap(KEY_V, 2)
	var whiff_rejump_blocked := (not p._air_rejump_used)
	await _step(45)

	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.30, true)
	await _tap(KEY_V, 2)
	await _step(5)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_V, 2)
	var guard_rejump_blocked := (not p._air_rejump_used)
	_assert(whiff_rejump_blocked and guard_rejump_blocked, "TC-02: Agile air re-jump strictly blocked on whiff & guarded hit", "whiff=%s guard=%s" % [str(whiff_rejump_blocked), str(guard_rejump_blocked)])

	# ==========================================================================
	# TC-03: BALANCED SOLE 0-MP C->C->X FRONT-OF-FEET GROUND BOUND + DASH C -> X
	# ==========================================================================
	# Jungwon kit (d7be20d) slowed the tempo on purpose (C1 hit-cancel now waits windup + active +
	# max(rec * 0.22, 0.065), balanced cx_branch windup 0.250s) and made the ground bound 2-stage
	# (Phase A: velocity.y = 0 floor compression for BOUND_COMPRESS_HOLD_SEC, Phase B: rebound at
	# clamp(bounce_vy, 9.0, 11.8)). The old 12f gaps / 22f watch ended before the bound, and the old
	# 5.5~7.4 vy band described the removed instant rebound. Cadence below mirrors
	# verify_signature_combo_trials Trial 3 (C, 16f, C, 16f, X, >= 38f watch).
	var tc03_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, w, 1.38)
		var saw_cx_bound := false
		var bound_dist_x := 99.0
		var compress_vy := 99.0
		var rebound_vy := 0.0
		var ik_clean := true
		await _tap(KEY_C, 2)
		await _step(16)
		await _tap(KEY_C, 2)
		await _step(16)
		await _tap(KEY_X, 2)
		for _f in 44:
			await _step(1)
			if e._ground_bounce_done and not saw_cx_bound:
				saw_cx_bound = true
				bound_dist_x = absf(e.global_position.x - p.global_position.x)
				compress_vy = e.velocity.y
			if saw_cx_bound:
				rebound_vy = maxf(rebound_vy, e.velocity.y)
			if e.hit_reaction_kind == "ground_bounce" and e.sd_rig != null and e.sd_rig._choreographer != null and e.sd_rig._choreographer.out_leg_ik_w > 0.01:
				ik_clean = false
			if saw_cx_bound and rebound_vy > 0.5 and (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE] or p._can_dash_cancel_now()):
				break
		await _tap(KEY_RIGHT, 2)
		await _step(2)
		_key(KEY_RIGHT, true)
		await _step(2)
		await _tap(KEY_C, 2)
		_key(KEY_RIGHT, false)
		await _step(18)
		await _tap(KEY_X, 2)
		await _step(32)
		var dealt := 100.0 - e.hp
		if not saw_cx_bound or bound_dist_x > 1.95 or compress_vy > 0.5 or rebound_vy < 9.0 or rebound_vy > 11.8 or not ik_clean or dealt < 10.0 or dealt > 28.05:
			tc03_errs.append("%s(bnd=%s dx=%.2f vyA=%.2f vyB=%.2f ik=%s dmg=%.1f)" % [w, str(saw_cx_bound), bound_dist_x, compress_vy, rebound_vy, str(ik_clean), dealt])
	_assert(tc03_errs.is_empty(), "TC-03: Balanced sole 0-MP C->C->X front-of-feet 2-stage ground bound + Dash C->X followup (3 weapons)", " | ".join(tc03_errs))

	# ==========================================================================
	# TC-04: BALANCED D-HOLD GUARD CRUSH = 0 BOUNCE -> C->C->X CONSUMES SOLE BOUND
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, 1.48, true)
	_key(KEY_X, true)
	await _step(28)
	_key(KEY_X, false)
	var dhold_landed := false
	for _f in 60:
		await _step(1)
		if e._is_guard_crushed:
			dhold_landed = true
		if dhold_landed and p.state != FighterBase.State.ATTACK:
			break
	var no_bounce_on_gb := dhold_landed and (not e._ground_bounce_done) and (not e._victim_combo_ext_used)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	_key(KEY_RIGHT, true)
	for _st in 12:
		await _step(1)
		if absf(e.global_position.x - p.global_position.x) <= 1.38:
			break
	_key(KEY_RIGHT, false)
	# Same Jungwon-tempo cadence as TC-03 (C, 16f, C, 16f, X, watch up to 44f for the bound).
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_X, 2)
	var ccx_bounced_after_gb := false
	for _f in 44:
		await _step(1)
		if e._ground_bounce_done and (e._victim_combo_ext_kind == "ground_bound"):
			ccx_bounced_after_gb = true
			break
	_assert(no_bounce_on_gb and ccx_bounced_after_gb, "TC-04: Balanced D-Hold guard break does NOT bounce; C->C->X consumes bound afterward", "no_b_gb=%s ccx_after=%s" % [str(no_bounce_on_gb), str(ccx_bounced_after_gb)])

	# ==========================================================================
	# TC-05: HEAVY X1 GROUND-BOUND + X2 GROUND-CRUSH KNOCKDOWN (NO WALL-SPLAT)
	#   Jungwon kit (d7be20d) turned Heavy X2 into "대지 분쇄 땅찍기 (묵직 약넉백 · OTG 추가타)":
	#   causes_knockdown + otg_capable, and removed its "can_wall_splat": true. So standalone X2
	#   into a wall now knocks down without a wall splat. The 1-extension wall gate itself is
	#   driven live in TC-05W (X2 is too slow to reach the wall-splat speed any more).
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_BARE, 1.45)
	await _tap(KEY_X, 2)
	var heavy_x1_bounced := false
	for _f in 44:
		await _step(1)
		if e._ground_bounce_done and e._victim_combo_ext_kind == "ground_bound":
			heavy_x1_bounced = true
			break

	# Build temporary vertical StaticBody3D test wall at x = 2.15 for deterministic KinematicCollision3D wall-splat QA!
	var test_wall := StaticBody3D.new()
	test_wall.collision_layer = 1
	test_wall.collision_mask = 1
	var wall_cs := CollisionShape3D.new()
	var wall_box := BoxShape3D.new()
	wall_box.size = Vector3(0.6, 5.0, 6.0)
	wall_cs.shape = wall_box
	test_wall.add_child(wall_cs)
	main.add_child(test_wall)
	test_wall.global_position = Vector3(2.15, 2.0, 0.0)
	await _step(2)

	# Standalone X2 (ground crush, no can_wall_splat) into wall -> knockdown, NO wall_splat!
	await _reset_pair(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_BARE, 1.45)
	p.global_position = Vector3(-0.35, 0.05, 0.0)
	e.global_position = Vector3(1.05, 0.05, 0.0)
	await _step(3)
	var x2_cfg: Dictionary = p._get_x_combo_chain()[1]
	p._combo_kind = "x"
	p._combo_step = 1
	p._combo_reset_timer = 0.85
	await _tap(KEY_X, 2) # Fires x2 directly!
	var saw_x2 := false
	var saw_wall_splat := false
	var x2_kd := false
	for _f in 50:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "x2":
			saw_x2 = true
		if e._victim_combo_ext_kind == "wall_splat" or e._wall_splat_stick_timer > 0.0:
			saw_wall_splat = true
		if saw_x2 and (e._pending_knockdown or e.state == FighterBase.State.DOWNED):
			x2_kd = true
	var x2_contract := (
		saw_x2 and x2_kd and not saw_wall_splat
		and not bool(x2_cfg.get("can_wall_splat", false))
		and bool(x2_cfg.get("causes_knockdown", false))
		and bool(x2_cfg.get("otg_capable", false))
		and not bool(x2_cfg.get("causes_bounce", false))
	)
	_assert(heavy_x1_bounced and x2_contract, "TC-05: Heavy X1 ground bound + standalone X2 ground-crush knockdown into a wall (no wall-splat)", "x1=%s x2=%s(hit=%s kd=%s ws=%s)" % [str(heavy_x1_bounced), str(x2_contract), str(saw_x2), str(x2_kd), str(saw_wall_splat)])

	# ==========================================================================
	# TC-05W: 1-EXTENSION GATE ON WALL SPLAT, LIVE (fighter_base _check_wall_bounce)
	#   A 3-body hit wall-splats only at >= WALL_BOUNCE_MIN_SPEED (11.5 flat) unless the move has
	#   can_wall_splat (no Jungwon kit move has it, TC-03F). Heavy X2 now flies ~8.9 and heavy DX
	#   11.8 * 0.84 (knockdown kb scale) * 1.14 = 11.3, so the old "X1 bound -> X2 into the wall"
	#   leg could never splat even with the gate removed. The live hit that does reach the speed is
	#   the balanced DC -> X blowback (jw_bal_blowback, kb 13.4 * 0.84) on an agile victim
	#   (kb_taken_mult 1.14) = ~12.8. Same route and wall gap in both legs:
	#     control: fresh victim -> blowback into the wall = wall_splat (spends the extension)
	#     gated:   C,16f,C,16f,X ground bound first -> blowback lands and reaches the wall at
	#              >= 11.5, but must NOT wall-splat; the extension kind stays ground_bound.
	# ==========================================================================
	test_wall.global_position = Vector3(30.0, 2.0, 0.0)
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.90, false, BODY_MORPH.BODY_AGILE)
	var w_ctrl := await _tc05w_blowback_into_wall(p, e, test_wall)
	var ctrl_ok := (
		str(w_ctrl["kind_before"]) == ""
		and bool(w_ctrl["bb_landed"])
		and float(w_ctrl["max_kb"]) >= FighterBase.WALL_BOUNCE_MIN_SPEED
		and bool(w_ctrl["splat"])
		and str(w_ctrl["kind_at_splat"]) == "wall_splat"
	)

	test_wall.global_position = Vector3(30.0, 2.0, 0.0)
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.38, false, BODY_MORPH.BODY_AGILE)
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_X, 2)
	var w_bound := false
	var w_rebound_vy := 0.0
	for _f in 44:
		await _step(1)
		if e._ground_bounce_done and e._victim_combo_ext_kind == "ground_bound":
			w_bound = true
		if w_bound:
			w_rebound_vy = maxf(w_rebound_vy, e.velocity.y)
		if w_bound and w_rebound_vy > 0.5 and (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE] or p._can_dash_cancel_now()):
			break
	var w_gate := await _tc05w_blowback_into_wall(p, e, test_wall)
	var gate_ok := (
		w_bound
		and str(w_gate["kind_before"]) == "ground_bound"
		and bool(w_gate["bb_landed"])
		and int(w_gate["seq_delta"]) >= 1
		and bool(w_gate["contact"])
		and float(w_gate["contact_kb"]) >= FighterBase.WALL_BOUNCE_MIN_SPEED
		and not bool(w_gate["splat"])
		and str(w_gate["kind_at_contact"]) == "ground_bound"
	)
	test_wall.queue_free()
	await _step(2)
	print("  TC-05W ctrl=%s" % str(w_ctrl))
	print("  TC-05W gate=%s bound=%s" % [str(w_gate), str(w_bound)])
	_assert(ctrl_ok and gate_ok, "TC-05W: Wall splat obeys the 1-extension gate (live balanced DC->X blowback vs agile: fresh -> splat, after C,C,X bound -> no splat)", "ctrl=%s gate=%s bound=%s" % [str(w_ctrl), str(w_gate), str(w_bound)])

	# ==========================================================================
	# TC-07 (QA-01 screw spin -> feet-up slide -> dash pickup) REMOVED: Jungwon kit d7be20d replaced
	# the agile VXC screw (morph_agile_air_fin, causes_screw) with jw_agile_air_upper and no move table
	# sets causes_screw any more (TC-03F pins that). The live air relaunch is covered by TC-01.
	# TC-06 below still pins the engine gate: an injected causes_screw hit after an extension is denied.
	# ==========================================================================
	# TC-06: Screw attempted AFTER extension already used -> strictly denied!
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.35)
	p.mp = 60.0
	e._consume_combo_extension("air_jump_cancel")
	e.state = FighterBase.State.STUNNED
	e._hitstun_timer = 0.8
	e.global_position.y = 1.2
	p._active_move = {"id": "morph_agile_air_fin", "causes_screw": true}
	e.receive_hit(p, 5.0, Vector3.RIGHT, 4.0, 2.0, 0.8, Color.CYAN)
	_assert(e._pending_knockdown and not e._pending_screw_slide and e._victim_combo_ext_kind == "air_jump_cancel", "TC-06: 2nd combo extension (Screw after air_jump_cancel) strictly denied")

	# ==========================================================================
	# TC-08: 3-WAY SCALING (GRAVITY, PUSHBACK & CORNER ATTACKER RECOIL)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	e.state = FighterBase.State.STUNNED
	e.global_position.y = 1.5
	e._victim_combo_hits = 2
	var g0 := e._get_juggle_gravity_mult()
	var pb0 := e._get_combo_pushback_params()
	e._consume_combo_extension("air_jump_cancel")
	e._victim_post_ext_hits = 1
	var g1 := e._get_juggle_gravity_mult()
	var pb1 := e._get_combo_pushback_params()
	e._victim_post_ext_hits = 3
	var g3 := e._get_juggle_gravity_mult()
	var pb3 := e._get_combo_pushback_params()
	var monotonic_ok := (g0 < g1 and g1 < g3 and pb0.x < pb1.x and pb1.x < pb3.x)

	# Corner Attacker Recoil check
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.20)
	var c_wall_x := ArenaBuilder.ARENA_HALF_X - 0.65
	p.global_position = Vector3(c_wall_x - 1.15, 0.05, 0.0)
	e.global_position = Vector3(c_wall_x, 0.05, 0.0)
	e.max_hp = 200.0
	e.hp = 200.0
	p.knockback_vel = Vector3.ZERO
	for _ch in 6:
		e.receive_hit(p, 2.5, Vector3.RIGHT, 2.0, 0.0, 0.65, Color.WHITE)
	var corner_recoil_ok := (p.knockback_vel.x < -1.2)
	_assert(monotonic_ok and corner_recoil_ok, "TC-08: Monotonic juggle gravity/pushback + Corner Attacker Recoil", "g=%.2f/%.2f/%.2f recoil_vx=%.2f" % [g0, g1, g3, p.knockback_vel.x])

	# ==========================================================================
	# TC-09: TIER DAMAGE HARD CAPS (28 / 35 / 42) & 4.60s DURATION CAP
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	e.max_hp = 100.0
	e.hp = 100.0
	p._active_move = {"id": "c1", "mp_cost": 0.0}
	for _i in 10:
		e.receive_hit(p, 6.0, Vector3.RIGHT, 1.5, 4.0, 0.80, Color.WHITE)
		if e._victim_ips_kd_forced:
			break
	var cap28_ok := is_equal_approx(100.0 - e.hp, 28.0) and e._victim_ips_kd_forced

	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	e.max_hp = 100.0
	e.hp = 100.0
	p._active_move = {"id": "morph_agile_air_fin", "mp_cost": 20.0, "is_special_skill": true}
	for _i in 10:
		e.receive_hit(p, 7.5, Vector3.RIGHT, 1.5, 4.0, 0.80, Color.CYAN)
		if e._victim_ips_kd_forced:
			break
	var cap35_ok := is_equal_approx(100.0 - e.hp, 35.0) and e._victim_ips_kd_forced

	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	e.max_hp = 100.0
	e.hp = 100.0
	p._active_move = {"id": "z_ult_test", "mp_cost": 30.0, "is_special_skill": true}
	for _i in 10:
		e.receive_hit(p, 11.0, Vector3.RIGHT, 2.0, 4.0, 0.80, Color.GOLD)
		if e._victim_ips_kd_forced:
			break
	var cap42_ok := is_equal_approx(100.0 - e.hp, 42.0) and e._victim_ips_kd_forced and e._hit_by_ultimate_lock

	# 4.60s duration cap check (well before 5.20s watchdog!)
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	e.state = FighterBase.State.STUNNED
	e._hitstun_timer = 3.0
	e._victim_combo_hits = 2
	e._victim_combo_elapsed = 4.58
	await _step(3)
	var dur_cap_ok := e._victim_ips_kd_forced and (e._pending_knockdown or e.state == FighterBase.State.DOWNED)
	_assert(cap28_ok and cap35_ok and cap42_ok and dur_cap_ok, "TC-09: Tier damage caps (28/35/42) + Ult escape lock + 4.60s duration cap", "28=%s 35=%s 42=%s dur=%s" % [str(cap28_ok), str(cap35_ok), str(cap42_ok), str(dur_cap_ok)])

	# ==========================================================================
	# TC-10: DEFENDER MP GAIN (3.5/SWING, SUBHIT 0.35x <=5.5, 0 GUARD, 0.5x POST-EXT)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.35)
	p.mp = 0.0
	e.mp = 0.0
	# Simulate 2 subhits of the same attack cast
	p.state = FighterBase.State.ATTACK
	p._attack_cast_seq = 77
	p._active_move = {"id": "air_x", "gains_mp": true}
	e.receive_hit(p, 2.5, Vector3.RIGHT, 1.0, 2.0, 0.5, Color.WHITE)
	var mp_hit1 := e.mp # 3.5
	e.receive_hit(p, 2.5, Vector3.RIGHT, 1.0, 2.0, 0.5, Color.WHITE)
	var mp_subhit2 := e.mp # 3.5 + 1.225 = 4.725
	p.state = FighterBase.State.IDLE
	p._active_move = {}

	# Post-extension attacker MP gain = 0.50x
	p.mp = 0.0
	p._mp_gained_this_move = false
	p._active_move = {"id": "c1", "gains_mp": true}
	e._consume_combo_extension("ground_bound")
	p.on_attack_landed(false, e, false, true, false, false, false)
	var post_ext_atk_mp_ok := is_equal_approx(p.mp, FighterBase.ATTACK_HIT_MP_GAIN * FighterBase.POST_EXT_ATTACK_MP_MULT)
	_assert(
		is_equal_approx(mp_hit1, 3.5) and is_equal_approx(mp_subhit2, 3.5 + 3.5 * 0.35) and post_ext_atk_mp_ok,
		"TC-10: Defender hit MP (+3.5, subhit 0.35x) & post-ext attacker 0.50x MP",
		"h1=%.3f h2=%.3f atkPost=%.3f" % [mp_hit1, mp_subhit2, p.mp]
	)

	# ==========================================================================
	# TC-11: AIRBORNE VV BACKFLIP ESCAPE (HITSTOP PIERCE, ECHO REJECT, CLIFF SAFE, BONES)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	# Player is the defender near left arena cliff!
	var cliff_x := -ArenaBuilder.ARENA_HALF_X + 0.90
	p.global_position = Vector3(cliff_x, 1.65, 0.0)
	e.global_position = Vector3(cliff_x + 1.30, 0.05, 0.0)
	p.mp = 20.0 # After 3 hits: 20 + 10.5 = 30.5 >= 28.0!

	# 2 hits (< 3 without extension): VV MUST NOT fire!
	p.receive_hit(e, 3.0, Vector3.LEFT, 1.0, 6.5, 0.90, Color.ORANGE)
	p.receive_hit(e, 3.0, Vector3.LEFT, 1.0, 6.5, 0.90, Color.ORANGE)
	await _tap(KEY_V, 1)
	await _step(1)
	await _tap(KEY_V, 1)
	var blocked_under_3 := (p.state == FighterBase.State.STUNNED and p.combo_escapes_used == 0)

	# 3rd hit lands AND applies heavy hitstop (0.14s)! First test echo rejection, then real 2nd tap during hitstop!
	p._vv_tap_armed = false
	p._vv_tap_timer = 0.0
	p.receive_hit(e, 3.0, Vector3.LEFT, 1.0, 6.5, 0.95, Color.ORANGE)
	p._hitstop_timer = 0.14
	var mp_before_vv := p.mp
	_key(KEY_V, true, false) # Tap 1
	await _step(1)
	_key(KEY_V, true, true) # OS key-repeat echo — MUST be ignored!
	var echo_ignored := (p.state == FighterBase.State.STUNNED and p.combo_escapes_used == 0)
	_key(KEY_V, false, false)
	await _step(1) # Still inside _hitstop_timer > 0.08s!
	_key(KEY_V, true, false) # Real Tap 2 pierces hitstop!
	await _step(1)
	_key(KEY_V, false, false)

	var pierced_hitstop := (p._hitstop_timer == 0.0 and p.state != FighterBase.State.STUNNED and p.combo_escapes_used == 1)
	var mp_deducted_ok := is_equal_approx(p.mp, mp_before_vv - 28.0)
	var iframes_ok := (p.invincible_timer >= 0.42 and p._combo_escape_cd >= 7.7)
	var saw_backflip_inversion := false
	var fell_off := false
	for _bf in 26:
		await _step(1)
		var fy := maxf(_bone_w(p, "DEF-foot.L").y, _bone_w(p, "DEF-foot.R").y)
		var hy := _bone_w(p, "DEF-head").y
		if fy > hy + 0.08:
			saw_backflip_inversion = true
		if p.is_dead_or_respawning or p.global_position.y < -1.0:
			fell_off = true
	_assert(
		blocked_under_3 and echo_ignored and pierced_hitstop and mp_deducted_ok and iframes_ok and saw_backflip_inversion and not fell_off,
		"TC-11: Airborne VV backflip escape (3-hit gate, echo reject, hitstop pierce, inverted bones, cliff safe)",
		"u3=%s echo=%s prc=%s mp=%s if=%s inv=%s cliff=%s" % [
			str(blocked_under_3), str(echo_ignored), str(pierced_hitstop), str(mp_deducted_ok), str(iframes_ok), str(saw_backflip_inversion), str(not fell_off)
		]
	)

	# ==========================================================================
	# TC-12: GROUND-BOUND VV TECH-STAND (-28 MP) VS STATE.DOWNED FREE UKEMI (+5 MP)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.38)
	p.mp = 30.0
	e._active_move = {"id": "c4", "causes_bounce": true}
	p.receive_hit(e, 4.0, Vector3.LEFT, 0.5, -7.0, 1.05, Color.ORANGE, false, false, true, true, 6.2)
	var was_bound_win := (p._bound_escape_window_timer > 0.0)
	var mp_pre_bnd := p.mp
	await _tap(KEY_V, 1)
	await _step(1)
	await _tap(KEY_V, 1)
	var bound_esc_ok := (
		was_bound_win
		and p.state == FighterBase.State.IDLE
		and p.hit_reaction_kind == "escape_tech_stand"
		and is_equal_approx(p.mp, mp_pre_bnd - 28.0)
		and p.invincible_timer >= 0.40
	)

	# State.DOWNED single [V] Ukemi MUST remain FREE (+5 MP) and NOT trigger _combo_escape_cd!
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 2.0)
	p.mp = 10.0
	p.state = FighterBase.State.DOWNED
	p._hitstun_timer = 1.0
	p._ukemi_timer = 0.35
	await _tap(KEY_V, 1)
	var free_ukemi_ok := (
		p.state == FighterBase.State.WAKEUP_ROLL
		and is_equal_approx(p.mp, 15.0)
		and is_equal_approx(p._combo_escape_cd, 0.0)
	)
	_assert(bound_esc_ok and free_ukemi_ok, "TC-12: Ground-bound VV tech-stand (-28 MP) cleanly separated from free DOWNED Ukemi (+5 MP)", "bnd=%s ukemi=%s" % [str(bound_esc_ok), str(free_ukemi_ok)])

	# ==========================================================================
	# TC-13: MOBILE TOUCH PAD "v" BUTTON "VV탈출!" CUE & SCREEN-TOUCH 2-TAP ESCAPE
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40)
	root.size = Vector2i(1280, 720)
	main.hud.set_touch_pad_enabled(true)
	await _step(3)
	var pad: Control = main.hud.get_touch_pad()
	pad._relayout()
	await _step(2)
	p.mp = 30.0
	for _h in 3:
		p.receive_hit(e, 3.0, Vector3.LEFT, 1.0, 6.8, 0.92, Color.CYAN)
	await _step(2)
	var v_sub_lbl := str((pad._btns["v"] as Dictionary).get("sub", "")) if (pad != null and "_btns" in pad and pad._btns.has("v")) else ""
	var v_rect: Rect2 = pad.get_button_rects()["v"]
	var v_center := v_rect.get_center()
	_touch(1, true, v_center)
	await _step(2)
	_touch(1, false, v_center)
	await _step(2)
	_touch(1, true, v_center)
	await _step(2)
	_touch(1, false, v_center)
	await _step(1)
	var touch_vv_ok := (v_sub_lbl == "VV탈출!" and p.state != FighterBase.State.STUNNED and p.combo_escapes_used == 1)
	main.hud.set_touch_pad_enabled(false)
	_assert(touch_vv_ok, "TC-13: MobileTouchPad 'v' button 'VV탈출!' cue + 2-tap screen-touch escape", "sub=%s st=%d esc=%d" % [v_sub_lbl, int(p.state), p.combo_escapes_used])

	# ==========================================================================
	# TC-14: TWO-SIDED 1v1 ROUND INTERACTION (COMBO -> DEFENDER VV -> COUNTER!)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, 1.38)
	p.mp = 18.0
	# E combos P -> P accumulates MP from taking hits -> P triggers VV escape -> P counter-combos E with C1..C4 -> C1..X!
	for _eh in 3:
		p.receive_hit(e, 3.8, Vector3.LEFT, 0.8, 6.2, 0.90, Color.CRIMSON)
	await _step(2)
	await _tap(KEY_V, 1)
	await _step(1)
	await _tap(KEY_V, 1) # P escapes!
	for _wait_land in 38:
		await _step(1)
		if p.is_on_floor():
			break
	# P dashes back in and counter-combos E!
	await _tap(KEY_RIGHT, 2)
	await _step(2)
	_key(KEY_RIGHT, true)
	for _d2 in 24:
		await _step(1)
		if absf(e.global_position.x - p.global_position.x) <= 1.42:
			break
	_key(KEY_RIGHT, false)
	# Counter = the Jungwon balanced 0-MP route (d7be20d: C chain is 3 hits, C3 knocks down, so the
	# old C1..C4 mash at 12f spacing ended in a knockdown whiff). Same cadence as TC-03:
	# C, 16f, C, 16f, X (ground bound) -> dash C -> X.
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_X, 2)
	for _bw in 44:
		await _step(1)
		if e._ground_bounce_done and e.velocity.y > 0.5 and (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE] or p._can_dash_cancel_now()):
			break
	await _tap(KEY_RIGHT, 2)
	await _step(2)
	_key(KEY_RIGHT, true)
	await _step(2)
	await _tap(KEY_C, 2)
	_key(KEY_RIGHT, false)
	await _step(18)
	await _tap(KEY_X, 2)
	await _step(32)
	var tc14_ok := (p.combo_escapes_used == 1 and p.hp >= 80.0 and (100.0 - e.hp) >= 10.0 and p.state != FighterBase.State.STUNNED)
	_assert(tc14_ok, "TC-14: Two-sided 1v1 sequence (Defender VV escape -> Counter-combo)", "pHP=%.1f eHP=%.1f esc=%d" % [p.hp, e.hp, p.combo_escapes_used])

	_release_all_keys()
	main.queue_free()
	await _step(2)
	if _failures.is_empty():
		print("=== VERIFY_COMBO_EXTENSION_PASS: %d passed, 0 failed ===" % _passed)
		quit(0)
	else:
		printerr("=== VERIFY_COMBO_EXTENSION_FAIL: %d passed, %d failed ===" % [_passed, _failures.size()])
		quit(1)
