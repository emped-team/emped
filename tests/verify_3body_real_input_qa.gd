extends SceneTree

# ==============================================================================
# EMPED Ruthless Real-Keyboard 3-Body x 3-Weapon (9-Combo) QA Suite
# Sends REAL InputEventKey events through PlayerFighter._unhandled_input()
# so fast C-C-C-C, direction-held C mash, C->X, X tap/charge, jump V+C/V+X mash,
# double-tap dash -> D+X -> Aqua [V] -> V+C -> V+X, and 30s chaotic AI brawls
# are verified on the EXACT input path real human players hit!
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _held_keys: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _step(n: int) -> void:
	for _i in n:
		await physics_frame

func _assert(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		var msg := "%s: %s" % [name, detail] if detail != "" else name
		_failures.append(msg)
		print("[FAIL] %s" % msg)

func _key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	if pressed:
		_held_keys[code] = true
	else:
		_held_keys.erase(code)
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _tap(code: Key, hold_frames: int = 2) -> void:
	_key(code, true)
	await _step(hold_frames)
	_key(code, false)

func _release_all_keys() -> void:
	var ks := _held_keys.keys().duplicate()
	for k in ks:
		_key(k as Key, false)
	_held_keys.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _has_legacy_gimmick_leak(f: FighterBase) -> bool:
	if f == null or f.sd_rig == null or f.sd_rig._hero_gimmick_rig == null:
		return false
	var hg = f.sd_rig._hero_gimmick_rig
	if hg._luffy_root != null and hg._luffy_root.visible:
		return true
	if hg._gear2_root != null and hg._gear2_root.visible:
		return true
	return false

# Heavy C2 kneel-stagger as 3-Body plays it since d7be20d (Jungwon patch): no 1-knee "kneel" reaction any more,
# every kneel_stagger hit is a standing body_crumple (fighter_base.gd is_kneel_hit -> react_kind). Call on the frame
# hit_reaction_seq changes: C2's kneel_stagger hit landed on a grounded victim without a knockdown.
func _is_c2_kneel_stagger_hit(p: FighterBase, e: FighterBase) -> bool:
	return (
		p.state == FighterBase.State.ATTACK
		and str(p._active_move.get("id", "")) == "c2"
		and bool(p._active_move.get("kneel_stagger", false))
		and e.hit_reaction_kind == "body_crumple"
		and e.is_grounded_for_hit_reaction()
		and e.state != FighterBase.State.DOWNED
		and not e._pending_knockdown
	)

# Tip range for the C-C-C whiff check: 1.85m, or 0.10m inside the opener's own hitbox reach when the opener cannot
# reach 1.85m at all. Jungwon Phase 4 (d7be20d) cut Heavy's reach to 1:1 with the fist (c1 melee_reach 1.50~1.54,
# "1.45m 명중 / 2.40m 100% 헛침" in docs/jungwon/PATCH_INTEGRATION_GUIDE.md), so 1.85m is now a real, visible whiff
# for Heavy (-> 1.40~1.44m). Agile/Balanced openers reach 1.94~2.30m and keep the 1.85m tip range.
func _tip_range_for(p: FighterBase) -> float:
	var cc: Array = p.style_cfg.get("c_combo", [])
	if cc.is_empty():
		return 1.85
	# "qa_plain_c1" has no SPECIAL_HITBOX_SPECS entry, so this is c1's plain melee box whatever _special_mode is left over.
	var reach_len := float(p._get_move_hitbox_metrics(cc[0] as Dictionary, "qa_plain_c1").get("reach_len", 1.85))
	return 1.85 if reach_len >= 1.85 else reach_len - 0.10

func _reset_duel(p: FighterBase, e: FighterBase, bm: String, w: String, dist: float = 1.45, e_bm: String = BODY_MORPH.BODY_BALANCED) -> void:
	_release_all_keys()
	p.equip_body_morph(bm, true)
	p.equip_body_weapon(w, true)
	e.equip_body_morph(e_bm, true)
	e.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	p.training_infinite_mp = false
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	if e is EnemyAIFighter:
		(e as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		e._ai_attack_cooldown = 999.0
	e.max_hp = 300.0
	e.hp = 300.0
	p.max_hp = 300.0
	p.hp = 300.0
	await _step(4)

func _run() -> void:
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
	p.input_blocked = false

	# ==========================================================================
	# 1) REAL KEYBOARD C-C-C ACROSS ALL 9 COMBOS x 3 HUMAN SPEEDS (3-HIT KNOCKDOWN!)
	# ==========================================================================
	var cccc_ok := true
	var cccc_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		var expected_len := 3
		for w in BODY_MORPH.WEAPON_ORDER:
			for mode_i in 3:
				# mode 0 = fast mash (9f), mode 1 = normal (14f), mode 2 = hold RIGHT + fast tap (10f)
				await _reset_duel(p, e, bm, w, 1.45)
				if mode_i == 2:
					_key(KEY_RIGHT, true)
					await _step(2)
				var seen_ids: Array[String] = []
				var peak_ey := 0.0
				var saw_bounce := false
				var saw_kneel := false
				var saw_guard := false
				var saw_leak := false
				var gap := 9 if mode_i == 0 else (14 if mode_i == 1 else 10)
				var kneel_seq := e.hit_reaction_seq
				for _t in expected_len:
					_key(KEY_C, true)
					await _step(2)
					_key(KEY_C, false)
					for _f in gap:
						await _step(1)
						if p.state == FighterBase.State.ATTACK:
							var mid := str(p._active_move.get("id", ""))
							if mid != "" and (seen_ids.is_empty() or seen_ids[seen_ids.size() - 1] != mid):
								seen_ids.append(mid)
						if p.state == FighterBase.State.GUARD:
							saw_guard = true
						peak_ey = maxf(peak_ey, e.global_position.y)
						if e._ground_bounce_done or e._pending_ground_bounce:
							saw_bounce = true
						if e.hit_reaction_seq != kneel_seq:
							kneel_seq = e.hit_reaction_seq
							if _is_c2_kneel_stagger_hit(p, e):
								saw_kneel = true
						if _has_legacy_gimmick_leak(p):
							saw_leak = true
				# Let final move finish
				for _tail in 34:
					await _step(1)
					if p.state == FighterBase.State.ATTACK:
						var mid2 := str(p._active_move.get("id", ""))
						if mid2 != "" and (seen_ids.is_empty() or seen_ids[seen_ids.size() - 1] != mid2):
							seen_ids.append(mid2)
					peak_ey = maxf(peak_ey, e.global_position.y)
					if e._ground_bounce_done or e._pending_ground_bounce:
						saw_bounce = true
					if e.hit_reaction_seq != kneel_seq:
						kneel_seq = e.hit_reaction_seq
						if _is_c2_kneel_stagger_hit(p, e):
							saw_kneel = true
					if _has_legacy_gimmick_leak(p):
						saw_leak = true
				_release_all_keys()
				await _step(8)
				var dmg := 300.0 - e.hp
				var want_seq: Array = ["c1", "c2", "c3"]
				var seq_match := (seen_ids.size() >= expected_len)
				if seq_match:
					for si in expected_len:
						if seen_ids[si] != want_seq[si]:
							seq_match = false
				var body_rule_ok := true
				var rule_reason := ""
				var saw_kd := (e.state == FighterBase.State.DOWNED or e._pending_knockdown or e._down_hit_recovery or e.wakeup_invincible_timer > 0.0)
				if bm == BODY_MORPH.BODY_AGILE:
					if not saw_kd:
						body_rule_ok = false
						rule_reason = "agile_c3_no_kd(st=%d,kd=%s)" % [int(e.state), str(e._pending_knockdown)]
				elif bm == BODY_MORPH.BODY_BALANCED:
					if saw_bounce or not saw_kd:
						body_rule_ok = false
						rule_reason = "bal_c3_rule(bnd=%s,kd=%s)" % [str(saw_bounce), str(saw_kd)]
				elif bm == BODY_MORPH.BODY_HEAVY:
					if not saw_kneel:
						body_rule_ok = false
						rule_reason = "heavy_no_c2_kneel"
				if not seq_match or dmg < 5.0 or saw_guard or saw_leak or not body_rule_ok or p.state == FighterBase.State.CHARGING:
					cccc_ok = false
					cccc_errs.append("%s/%s/m%d(seq=%s dmg=%.1f gd=%s lk=%s %s)" % [bm, w, mode_i, str(seen_ids), dmg, str(saw_guard), str(saw_leak), rule_reason])
	_assert(cccc_ok, "real_key_ccc_fast_normal_and_dir_held_all_9_combos", "; ".join(cccc_errs.slice(0, 6)))

	# ==========================================================================
	# 2) REAL KEYBOARD C x 8 CONTINUOUS MASH (Finisher blocks infinite loop, zero stuck!)
	# ==========================================================================
	var c8_ok := true
	var c8_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		await _reset_duel(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.45)
		var saw_stuck := false
		var casts0 := p._attack_cast_seq
		for _m8 in 8:
			await _tap(KEY_C, 2)
			await _step(8)
		await _step(64)
		var casts_done := p._attack_cast_seq - casts0
		if p.state in [FighterBase.State.ATTACK, FighterBase.State.CHARGING, FighterBase.State.CHASE_DASH]:
			saw_stuck = true
		if casts_done < 3 or casts_done > 5 or saw_stuck:
			c8_ok = false
			c8_errs.append("%s(casts=%d st=%d)" % [bm, casts_done, int(p.state)])
	_assert(c8_ok, "real_key_c8_continuous_mash_finisher_caps_cleanly_all_3_bodies", "; ".join(c8_errs))

	# ==========================================================================
	# 2B) REAL KEYBOARD PANIC-MASH C + WHIFF C-C-C + 3 DISTANCES ALL 9 COMBOS
	# ==========================================================================
	var cc_deep_ok := true
	var cc_deep_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		var exp_len := 3
		for w in BODY_MORPH.WEAPON_ORDER:
			# (a) Panic-mash C + Whiff C-C-C (far enemy 8m away)
			await _reset_duel(p, e, bm, w, 8.0)
			var w_seq: Array[String] = []
			for _pw in 12:
				_key(KEY_C, true)
				await _step(1)
				_key(KEY_C, false)
				for _pf in 5:
					await _step(1)
					if p.state == FighterBase.State.ATTACK:
						var wm := str(p._active_move.get("id", ""))
						if wm != "" and (w_seq.is_empty() or w_seq[w_seq.size() - 1] != wm):
							w_seq.append(wm)
			for _pw2 in 45:
				await _step(1)
				if p.state == FighterBase.State.ATTACK:
					var wm2 := str(p._active_move.get("id", ""))
					if wm2 != "" and (w_seq.is_empty() or w_seq[w_seq.size() - 1] != wm2):
						w_seq.append(wm2)
			var whiff_reached := w_seq.has("c1") and w_seq.has("c2") and w_seq.has("c3")
			if not whiff_reached or p.state == FighterBase.State.CHARGING:
				cc_deep_ok = false
				cc_deep_errs.append("%s/%s_whiff(%s st=%d)" % [bm, w, str(w_seq), int(p.state)])

			# (b) Point-blank (0.65m) & Tip-range (1.85m, or just inside a shorter opener reach): C-C-C MUST NOT overshoot behind enemy or whiff final hit!
			var tip_range := _tip_range_for(p)
			for dist_test in [0.65, tip_range]:
				await _reset_duel(p, e, bm, w, dist_test)
				var hits_landed := 0
				var prev_hp := 300.0
				for _dt in exp_len:
					await _tap(KEY_C, 2)
					for _df2 in 16:
						await _step(1)
						if e.hp < prev_hp - 0.1:
							hits_landed += 1
							prev_hp = e.hp
				for _dt2 in 34:
					await _step(1)
					if e.hp < prev_hp - 0.1:
						hits_landed += 1
						prev_hp = e.hp
				var overshot := (p.global_position.x > e.global_position.x + 0.65)
				if hits_landed < exp_len or overshot:
					cc_deep_ok = false
					cc_deep_errs.append("%s/%s_d%.2f(hits=%d/%d over=%s px=%.2f ex=%.2f)" % [bm, w, dist_test, hits_landed, exp_len, str(overshot), p.global_position.x, e.global_position.x])
	_assert(cc_deep_ok, "real_key_panic_whiff_pointblank_and_tip_range_ccc_all_9_combos", "; ".join(cc_deep_errs.slice(0, 6)))

	# ==========================================================================
	# 2C) BALANCED C1->C2->X (BOUNCE!) -> DASH C -> X FOLLOWUP + GUARD CRUSH D-HOLD
	# ==========================================================================
	var bal_fu_ok := true
	var bal_fu_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_duel(p, e, BODY_MORPH.BODY_BALANCED, w, 1.38)
		await _tap(KEY_C, 2)
		await _step(16)
		await _tap(KEY_C, 2)
		await _step(16)
		await _tap(KEY_X, 2)
		var bounced := false
		for _bw in 38:
			await _step(1)
			if e._ground_bounce_done:
				bounced = true
			if bounced and (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE] or p._can_dash_cancel_now()):
				break
		var hp_after_cx := e.hp
		# Follow-up bounced foe with Dash C -> X!
		await _tap(KEY_RIGHT, 2)
		await _step(2)
		_key(KEY_RIGHT, true)
		await _step(2)
		await _tap(KEY_C, 2)
		_key(KEY_RIGHT, false)
		await _step(17)
		await _tap(KEY_X, 2)
		await _step(30)
		var fu_dmg := hp_after_cx - e.hp
		if not bounced or fu_dmg < 1.0:
			bal_fu_ok = false
			bal_fu_errs.append("%s(bnd=%s fu_dmg=%.1f)" % [w, str(bounced), fu_dmg])
	# Guarding enemy: D-Hold SHATTERS guard on all 3 bodies!
	var gd_crush_ok := true
	var gd_crush_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		await _reset_duel(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.45)
		e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD)
		await _step(6)
		_key(KEY_X, true)
		await _step(28)
		_key(KEY_X, false)
		var crushed := false
		for _gc in 36:
			await _step(1)
			if e._is_guard_crushed or e.state in [FighterBase.State.STUNNED, FighterBase.State.DOWNED]:
				crushed = true
				break
		if not crushed:
			gd_crush_ok = false
			gd_crush_errs.append("%s(st=%d ghp=%.1f)" % [bm, int(e.state), e.guard_hp])
	_assert(bal_fu_ok and gd_crush_ok, "real_key_balanced_bounce_followup_and_guard_shatter_dhold", "fu=%s(%s) gc=%s(%s)" % [str(bal_fu_ok), "; ".join(bal_fu_errs), str(gd_crush_ok), "; ".join(gd_crush_errs)])

	# ==========================================================================
	# 3) STRICT REAL KEYBOARD CX_BRANCH (Agile/Heavy C->X, Balanced C->C->X) + STANDING X+C GUARD
	# ==========================================================================
	var cx_ok := true
	var cx_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		for w in BODY_MORPH.WEAPON_ORDER:
			for gap_f in [6, 10]:
				await _reset_duel(p, e, bm, w, 1.42)
				await _tap(KEY_C, 2)
				if bm == BODY_MORPH.BODY_BALANCED:
					await _step(12)
					await _tap(KEY_C, 2)
				await _step(gap_f)
				await _tap(KEY_X, 2)
				var saw_cx := false
				var saw_gd := false
				for _f in 36:
					await _step(1)
					if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "cx_branch":
						saw_cx = true
					if p.state == FighterBase.State.GUARD:
						saw_gd = true
				if not saw_cx or saw_gd or p.state == FighterBase.State.CHARGING:
					cx_ok = false
					cx_errs.append("%s/%s/g%d(cx=%s gd=%s st=%d)" % [bm, w, gap_f, str(saw_cx), str(saw_gd), int(p.state)])
	# Standing simultaneous X+C MUST still enter GUARD!
	await _reset_duel(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 2.0)
	_key(KEY_C, true)
	_key(KEY_X, true)
	await _step(6)
	var xc_guard_ok := (p.state == FighterBase.State.GUARD)
	_release_all_keys()
	await _step(4)
	var xc_guard_rel_ok := (p.state != FighterBase.State.GUARD)
	_assert(cx_ok and xc_guard_ok and xc_guard_rel_ok, "real_key_cx_branch_and_standing_xc_guard", "cx=%s(%s) gd=%s/%s" % [str(cx_ok), "; ".join(cx_errs.slice(0, 5)), str(xc_guard_ok), str(xc_guard_rel_ok)])

	# ==========================================================================
	# 4) REAL KEYBOARD X TAP / RAPID X-X / X HOLD (D-HOLD) / DROPPED KEYUP SAFETY
	# ==========================================================================
	var x_ok := true
	var x_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		for w in BODY_MORPH.WEAPON_ORDER:
			# (a) Rapid X-X tap (observe from frame 0 so fast x1 -> x2 cancel is properly recorded!)
			await _reset_duel(p, e, bm, w, 1.45)
			var saw_x1 := false
			var saw_x2 := false
			var bad_state := false
			_key(KEY_X, true)
			await _step(2)
			_key(KEY_X, false)
			for _x1f in 8:
				await _step(1)
				if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "x1":
					saw_x1 = true
			_key(KEY_X, true)
			await _step(2)
			_key(KEY_X, false)
			for _xf in 45:
				await _step(1)
				if p.state == FighterBase.State.ATTACK:
					var midx := str(p._active_move.get("id", ""))
					if midx == "x1": saw_x1 = true
					elif midx == "x2": saw_x2 = true
				if p.state == FighterBase.State.CHASE_DASH:
					bad_state = true
			if p.state == FighterBase.State.CHARGING:
				bad_state = true
			if not saw_x1 or not saw_x2 or bad_state:
				x_ok = false
				x_errs.append("%s/%s_xx(x1=%s x2=%s bad=%s st=%d)" % [bm, w, str(saw_x1), str(saw_x2), str(bad_state), int(p.state)])

			# (b) Real D-Hold (hold KEY_X 26f -> release)
			await _reset_duel(p, e, bm, w, 1.45)
			_key(KEY_X, true)
			await _step(26)
			var in_charge := (p.state == FighterBase.State.CHARGING)
			_key(KEY_X, false)
			var saw_d_move := false
			for _df in 36:
				await _step(1)
				if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")).find("charge") >= 0:
					saw_d_move = true
			var d_dmg := 300.0 - e.hp
			if not in_charge or not saw_d_move or d_dmg < 4.0 or p.state == FighterBase.State.CHARGING:
				x_ok = false
				x_errs.append("%s/%s_dhold(chg=%s mv=%s dmg=%.1f st=%d)" % [bm, w, str(in_charge), str(saw_d_move), d_dmg, int(p.state)])

	# (c) Dropped browser keyup safety while charging
	await _reset_duel(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 2.5)
	_key(KEY_X, true)
	await _step(10)
	var entered_chg := (p.state == FighterBase.State.CHARGING)
	# Simulate browser dropping keyup event (action becomes unpressed without _unhandled_input release)
	Input.action_release("attack_strong")
	_held_keys.erase(KEY_X)
	await _step(4)
	var dropped_keyup_recovered := entered_chg and (p.state != FighterBase.State.CHARGING)
	_assert(x_ok and dropped_keyup_recovered, "real_key_x_tap_xx_dhold_and_dropped_keyup_all_9_combos", "x=%s(%s) drop=%s" % [str(x_ok), "; ".join(x_errs.slice(0, 5)), str(dropped_keyup_recovered)])

	# ==========================================================================
	# 5) REAL KEYBOARD JUMP + AIR MASH (C x 8, instant 0f V+C, V x 5) ALL 9 COMBOS
	# ==========================================================================
	var air_ok := true
	var air_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		for w in BODY_MORPH.WEAPON_ORDER:
			await _reset_duel(p, e, bm, w, 5.0)
			var air_c_casts := 0
			var last_seen_seq := p._attack_cast_seq
			await _tap(KEY_V, 2)
			await _step(3)
			var peak_py := 0.0
			for _am in 8:
				if p._is_airborne_now():
					_key(KEY_C, true)
					await _step(1)
					_key(KEY_C, false)
				for _af3 in 3:
					await _step(1)
					peak_py = maxf(peak_py, p.global_position.y)
					if p._attack_cast_seq != last_seen_seq:
						last_seen_seq = p._attack_cast_seq
						if str(p._active_move.get("id", "")) == "air_c":
							air_c_casts += 1
			var landed := false
			for _lf in 65:
				await _step(1)
				peak_py = maxf(peak_py, p.global_position.y)
				if p.is_on_floor() and p.state != FighterBase.State.ATTACK:
					landed = true
					break
			# Instant 0f-1f V+C simultaneous press MUST fire air_c (NEVER ground c1 mid-jump!) and lock _air_weak_used!
			await _step(4)
			var inst_air_c := false
			_key(KEY_V, true)
			_key(KEY_C, true)
			await _step(2)
			_key(KEY_V, false)
			_key(KEY_C, false)
			for _iv in 18:
				await _step(1)
				if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "air_c":
					inst_air_c = true
			for _lf3 in 65:
				await _step(1)
				if p.is_on_floor() and p.state != FighterBase.State.ATTACK:
					break
			# Double-jump mash check (V x 5 mid-air)
			await _step(4)
			await _tap(KEY_V, 2)
			var peak_v := 0.0
			for _vm in 5:
				await _step(4)
				if not p.is_on_floor():
					await _tap(KEY_V, 1)
				peak_v = maxf(peak_v, p.global_position.y)
			for _lf2 in 65:
				await _step(1)
				peak_v = maxf(peak_v, p.global_position.y)
				if p.is_on_floor():
					break
			# Normal single jump peak is <= 5.4m (and >= 1.5m to prove jump actually fired!); double jump would exceed 6.5m!
			if air_c_casts != 1 or not landed or not inst_air_c or peak_py > 5.4 or peak_v < 1.5 or peak_v > 5.4:
				air_ok = false
				air_errs.append("%s/%s(c=%d land=%s inst=%s py=%.2f pv=%.2f)" % [bm, w, air_c_casts, str(landed), str(inst_air_c), peak_py, peak_v])
	_assert(air_ok, "real_key_jump_vc_mash_instant_vc_and_no_double_jump_all_9_combos", "; ".join(air_errs.slice(0, 5)))

	# ==========================================================================
	# 6) REAL KEYBOARD DOUBLE-TAP DASH -> D+X -> AQUA [V] CHASE -> V+C -> V+X!
	# ==========================================================================
	var aqua_ok := true
	var aqua_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_duel(p, e, BODY_MORPH.BODY_AGILE, w, 2.2)
		# Real GetAmped double-tap RIGHT
		await _tap(KEY_RIGHT, 2)
		await _step(2)
		_key(KEY_RIGHT, true)
		await _step(5)
		var dashed := (p.state == FighterBase.State.DASH)
		await _tap(KEY_X, 2) # D+X sky_kick_launch!
		_key(KEY_RIGHT, false)
		var foe_air_peak := 0.0
		var v_chased := false
		var vc_fired := false
		var vx_fired := false
		var pre_vc_hp := 300.0
		for _af in 65:
			await _step(1)
			foe_air_peak = maxf(foe_air_peak, e.global_position.y)
			if not v_chased and e.global_position.y >= 1.05 and p._attack_landed_this_move:
				await _tap(KEY_V, 2) # Manual Aqua [V]!
				v_chased = true
				await _step(8)
				pre_vc_hp = e.hp
				await _tap(KEY_C, 2) # V+C 1x!
				vc_fired = true
				await _step(14)
				if not p.is_on_floor():
					await _tap(KEY_X, 2) # V+X 1x!
					vx_fired = true
		var air_dmg := pre_vc_hp - e.hp
		var landed_a := false
		for _la in 60:
			await _step(1)
			if p.is_on_floor():
				landed_a = true
				break
		if not dashed or foe_air_peak < 1.2 or not v_chased or not vc_fired or air_dmg < 1.0 or not landed_a:
			aqua_ok = false
			aqua_errs.append("%s(d=%s ey=%.2f v=%s vc=%s vx=%s admg=%.1f land=%s)" % [w, str(dashed), foe_air_peak, str(v_chased), str(vc_fired), str(vx_fired), air_dmg, str(landed_a)])
	_assert(aqua_ok, "real_key_double_tap_dash_dx_aqua_v_vc_vx_all_3_agile_weapons", "; ".join(aqua_errs))

	# ==========================================================================
	# 7) REAL KEYBOARD Z+C / Z+X / Z+XC (100 MP & 0 MP) + Q BLOCKED + NO F1~F4/1~4 SWAP
	# ==========================================================================
	var zq_ok := true
	var zq_errs: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		await _reset_duel(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.8)
		p.mp = 100.0
		_key(KEY_Z, true)
		await _step(3)
		await _tap(KEY_C, 2)
		await _step(28)
		var dmg_zc := 300.0 - e.hp
		# 0 MP check (must NOT freeze!)
		p.mp = 0.0
		await _tap(KEY_X, 2)
		await _step(10)
		_key(KEY_Z, false)
		# Q key 3x -> NEVER awakens!
		p.awakening_gauge = 100.0
		for _qi in 3:
			await _tap(KEY_Q, 2)
			await _step(2)
		# F2 / KEY_2 -> NEVER swaps body mid-match!
		var prev_bm := p.body_morph_id
		await _tap(KEY_F2, 2)
		await _tap(KEY_2, 2)
		await _step(4)
		if dmg_zc < 1.0 or p.is_awakened or p.body_morph_id != prev_bm or p.state in [FighterBase.State.CHARGING, FighterBase.State.CHASE_DASH]:
			zq_ok = false
			zq_errs.append("%s(zc=%.1f awk=%s bm=%s/%s st=%d)" % [bm, dmg_zc, str(p.is_awakened), p.body_morph_id, prev_bm, int(p.state)])
	_assert(zq_ok, "real_key_z_skills_zero_mp_q_blocked_and_no_midmatch_swap", "; ".join(zq_errs))

	# ==========================================================================
	# 8) REAL KEYBOARD TURNAROUND C-C-C (Manual Facing Flip Mid-Combo!)
	# ==========================================================================
	await _reset_duel(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_SWORD, 3.0)
	_key(KEY_RIGHT, true)
	await _step(3)
	await _tap(KEY_C, 2)
	await _step(25)
	_key(KEY_RIGHT, false)
	_key(KEY_LEFT, true)
	await _step(4)
	await _tap(KEY_C, 2)
	await _step(6)
	var flipped_left := (p.facing_dir.x < -0.5)
	_release_all_keys()
	await _step(28)
	_assert(flipped_left and p.state != FighterBase.State.ATTACK, "real_key_turnaround_ccc_manual_facing_clean", "fx=%.2f st=%d" % [p.facing_dir.x, int(p.state)])

	# ==========================================================================
	# 9) 1,800-FRAME (30 SECONDS) CHAOTIC HUMAN KEY-MASH vs ACTIVE NORMAL AI
	#    ACROSS ALL 9 COMBINATIONS (200 frames each!)
	# ==========================================================================
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261203
	var brawl_ok := true
	var brawl_errs: Array[String] = []
	var all_keys: Array[Key] = [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_C, KEY_X, KEY_V, KEY_Z, KEY_F, KEY_Q, KEY_SHIFT]
	var total_brawl_frames := 0
	for bm in BODY_MORPH.BODY_ORDER:
		for w in BODY_MORPH.WEAPON_ORDER:
			await _reset_duel(p, e, bm, w, 2.6)
			e.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
			e.difficulty = EnemyAIFighter.Difficulty.NORMAL
			e._ai_attack_cooldown = 0.25
			p.max_hp = 500.0
			p.hp = 500.0
			e.max_hp = 500.0
			e.hp = 500.0
			var cont_air := 0
			var max_air := 0
			var same_lock_f := 0
			var max_lock_f := 0
			var prev_lock_sig := ""
			var had_chase := false
			var prev_p_state: int = p.state
			var had_nan := false
			var had_awk := false
			var had_leak := false
			var had_swap := false
			for f_i in 200:
				total_brawl_frames += 1
				# Human-like chaotic key toggles every 2..4 frames
				if f_i % 3 == 0:
					var rk: Key = all_keys[rng.randi() % all_keys.size()]
					_key(rk, not _held_keys.has(rk))
				if f_i % 7 == 0:
					var rk2: Key = [KEY_C, KEY_X, KEY_V][rng.randi() % 3]
					_key(rk2, true)
				if f_i % 7 == 2:
					for ak in [KEY_C, KEY_X, KEY_V]:
						if _held_keys.has(ak):
							_key(ak, false)
				await _step(1)
				if not p.global_position.is_finite() or not e.global_position.is_finite():
					had_nan = true
				if p.is_awakened:
					had_awk = true
				if _has_legacy_gimmick_leak(p) or _has_legacy_gimmick_leak(e):
					had_leak = true
				if p.body_morph_id != bm:
					had_swap = true
				# d7be20d put the Agile manual [V] air chase on State.CHASE_DASH (_is_manual_v_air_chase); that is the
				# designed move. Any other CHASE_DASH entry is still the legacy auto-teleport follow-up.
				if p.state == FighterBase.State.CHASE_DASH and prev_p_state != FighterBase.State.CHASE_DASH:
					if not p._is_manual_v_air_chase or bm != BODY_MORPH.BODY_AGILE:
						had_chase = true
				prev_p_state = p.state
				if not p.is_on_floor() and p.state != FighterBase.State.STUNNED and not p.is_dead_or_respawning:
					cont_air += 1
					max_air = maxi(max_air, cont_air)
				else:
					cont_air = 0
				if p.state in [FighterBase.State.ATTACK, FighterBase.State.CHARGING, FighterBase.State.CHASE_DASH, FighterBase.State.GRAB_HOLD]:
					var lock_sig := "%d:%d" % [int(p.state), p._attack_cast_seq if p.state == FighterBase.State.ATTACK else 0]
					if lock_sig == prev_lock_sig:
						same_lock_f += 1
					else:
						same_lock_f = 1
						prev_lock_sig = lock_sig
					max_lock_f = maxi(max_lock_f, same_lock_f)
				else:
					same_lock_f = 0
					prev_lock_sig = ""
			_release_all_keys()
			await _step(50)
			var post_stuck := p.state in [FighterBase.State.CHARGING, FighterBase.State.CHASE_DASH, FighterBase.State.GRAB_HOLD]
			if had_nan or had_awk or had_leak or had_swap or had_chase or max_air > 105 or max_lock_f > 98 or post_stuck:
				brawl_ok = false
				brawl_errs.append("%s/%s(nan=%s awk=%s lk=%s sw=%s ch=%s air=%d lock=%d post=%d)" % [bm, w, str(had_nan), str(had_awk), str(had_leak), str(had_swap), str(had_chase), max_air, max_lock_f, int(p.state)])
	_assert(brawl_ok, "real_key_chaotic_active_ai_brawl_1800f_all_9_combos", "frames=%d errs=%s" % [total_brawl_frames, "; ".join(brawl_errs.slice(0, 5))])

	# ==========================================================================
	# 10) POST-RESPAWN CLEAN STATE (No stale air/charge/chord flags!)
	# ==========================================================================
	await _reset_duel(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_GLOVES, 1.45)
	_key(KEY_X, true)
	await _step(6)
	p.respawn_at_center(Vector3(-0.7, 1.2, 0.0))
	_release_all_keys()
	await _step(25)
	await _tap(KEY_C, 2)
	await _step(8)
	await _tap(KEY_C, 2)
	await _step(12)
	var respawn_dmg := 300.0 - e.hp
	var respawn_clean := (p.state != FighterBase.State.CHARGING and not p._air_weak_used and respawn_dmg >= 1.0)
	_assert(respawn_clean, "real_key_post_respawn_zero_stale_flags", "st=%d air=%s dmg=%.1f" % [int(p.state), str(p._air_weak_used), respawn_dmg])

	main.queue_free()
	await process_frame
	print("=== 3-BODY REAL-KEYBOARD QA SUMMARY: %d passed, %d failed (brawl_frames=%d) ===" % [_passed, _failures.size(), total_brawl_frames])
	quit(0 if _failures.is_empty() else 1)
