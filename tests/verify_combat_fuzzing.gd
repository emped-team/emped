extends SceneTree

# ==============================================================================
# BioForge x HeroCraft — Gate 1: Adversarial Combat Input Fuzzing QA
# Verifies 6 strict adversarial invariants (CEO 2346 P0 §6 + AX Pre-Flight Hook):
#   FZ-01: Balanced C x 20 rapid mash (3..6f) -> max 3-hit chain (c1->c2->c3) + hard reset, 0 loop/freeze
#   FZ-02: Balanced X x 20 rapid mash -> max chain cap + reset, 0 unintended CHARGING lock
#   FZ-03: CCCCCCCC X (8 rapid C -> X) -> 0 unspecified combo / infinite extension, clean KD & IPS <= 12
#   FZ-04: C1 -> wait 1.3s (78f) -> C -> combo counter strictly resets to neutral c1
#   FZ-05: 3 bodies (Agile/Balanced/Heavy) F-key grab x 15 mash -> 0 grab executions
#   FZ-06: Fixed-seed 600-frame random key fuzz across all 3 bodies -> 0 crash, 0 NaN/inf,
#          0 permanent STUNNED/ATTACK/CHARGING lock, 0 "JUST!" text spawn (3D + 2D HUD)
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

var _passed: int = 0
var _failures: Array[String] = []
var _held_keys: Dictionary = {}
var _just_text_hits: Array[String] = []
var _connected_vfx_roots: Dictionary = {}

func _init() -> void:
	call_deferred("_run")

func _step(n: int = 1) -> void:
	for _i in n:
		await physics_frame

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s%s" % [label, (" :: " + detail) if detail != "" else ""])
	else:
		var msg := "%s :: %s" % [label, detail] if detail != "" else label
		_failures.append(msg)
		printerr("[FAIL] %s" % msg)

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

func _tap(code: Key, hold_frames: int = 1) -> void:
	_key(code, true)
	await _step(hold_frames)
	_key(code, false)

func _release_all_keys() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	for act in [
		"move_left", "move_right", "move_up", "move_down",
		"jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"
	]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _record_just_if_present(node: Node, tag: String) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node is Label3D:
		var t3 := (node as Label3D).text
		if t3.to_upper().contains("JUST"):
			if _just_text_hits.size() < 12:
				_just_text_hits.append("%s:Label3D(%s)" % [tag, t3])
	elif node is Label:
		var l2 := node as Label
		if l2.is_visible_in_tree() and l2.text.to_upper().contains("JUST"):
			if _just_text_hits.size() < 12:
				_just_text_hits.append("%s:Label(%s:%s)" % [tag, l2.name, l2.text])
	elif node is RichTextLabel:
		var r2 := node as RichTextLabel
		if r2.is_visible_in_tree() and r2.text.to_upper().contains("JUST"):
			if _just_text_hits.size() < 12:
				_just_text_hits.append("%s:RichText(%s:%s)" % [tag, r2.name, r2.text])

func _scan_tree_for_just(node: Node, tag: String) -> void:
	if node == null or not is_instance_valid(node):
		return
	_record_just_if_present(node, tag)
	for ch in node.get_children():
		_scan_tree_for_just(ch, tag)

func _watch_vfx_root(vfx_node: Node) -> void:
	if vfx_node == null or not is_instance_valid(vfx_node):
		return
	var iid := vfx_node.get_instance_id()
	if _connected_vfx_roots.has(iid):
		return
	_connected_vfx_roots[iid] = true
	vfx_node.child_entered_tree.connect(func(ch: Node) -> void:
		_record_just_if_present(ch, "vfx_spawn")
	)

func _reset_pair(p: PlayerFighter, e: EnemyAIFighter, bm: String, wep: String = BODY_MORPH.WEAPON_BARE, dist: float = 1.40, guard_dummy: bool = false) -> void:
	_release_all_keys()
	p.touch_release_all()
	p.equip_body_morph(bm, true)
	p.equip_body_weapon(wep, true)
	e.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	e.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	p.training_infinite_mp = false
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD if guard_dummy else EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	p.max_hp = 500.0
	p.hp = 500.0
	e.max_hp = 500.0
	e.hp = 500.0
	p.mp = 0.0
	e.mp = 0.0
	await _step(6)

func _is_finite_fighter(ftr: FighterBase) -> bool:
	if not ftr.global_position.is_finite() or not ftr.velocity.is_finite() or not ftr.knockback_vel.is_finite():
		return false
	if absf(ftr.global_position.x) > 200.0 or absf(ftr.global_position.y) > 200.0 or absf(ftr.global_position.z) > 200.0:
		return false
	return true

func _sample_chain_state(p: PlayerFighter, e: EnemyAIFighter, st: Dictionary, allowed_ids: Array[String], finisher_id: String) -> void:
	if p.state == FighterBase.State.CHARGING:
		st["consec_chg"] = int(st["consec_chg"]) + 1
		st["max_consec_chg"] = maxi(int(st["max_consec_chg"]), int(st["consec_chg"]))
	else:
		st["consec_chg"] = 0

	if p.state == FighterBase.State.ATTACK:
		var mid := str(p._active_move.get("id", ""))
		if p._attack_cast_seq != int(st["last_seq"]):
			st["last_seq"] = p._attack_cast_seq
			var cast_hist: Array = st["cast_moves"]
			var prev_mid := str(cast_hist[cast_hist.size() - 1]) if not cast_hist.is_empty() else ""
			cast_hist.append(mid)
			var restart_id := str(st.get("restart_id", ""))
			if restart_id != "" and mid == restart_id and int(st["cur_chain"]) > 0 and prev_mid == finisher_id:
				# A fresh chain opener straight out of the finisher (no neutral frame in between) is a
				# legal restart only through the bounce follow-up cancel (fighter_base
				# _can_bounce_followup_cancel_now, BOUNCE_FOLLOWUP_CANCEL_DELAY, Jungwon kit d7be20d),
				# i.e. only when the victim really bounced after that finisher started. on_attack_landed
				# also opens the cancel when the finisher merely has causes_bounce in its config, so a
				# restart without a bounce event is NOT reset here: it keeps counting toward the chain
				# length cap (and is logged as an illegal restart).
				if int(st.get("bounce_events", 0)) > int(st.get("fin_bounce_mark", 0)):
					st["restarts"] = int(st.get("restarts", 0)) + 1
					st["cur_chain"] = 0
				else:
					st["illegal_restarts"] = int(st.get("illegal_restarts", 0)) + 1
			if mid == finisher_id:
				st["fin_bounce_mark"] = int(st.get("bounce_events", 0))
			st["cur_chain"] = int(st["cur_chain"]) + 1
			st["max_chain"] = maxi(int(st["max_chain"]), int(st["cur_chain"]))
			if not allowed_ids.is_empty() and not (mid in allowed_ids):
				(st["bad_moves"] as Array).append(mid)
			if mid == finisher_id:
				st["saw_finisher"] = true
				if p._combo_step != 0 or p._combo_kind != "" or not bool(p._active_move.get("chain_finisher", false)):
					st["fin_reset_ok"] = false
	elif p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE]:
		st["cur_chain"] = 0

	if p.state in [FighterBase.State.ATTACK, FighterBase.State.CHARGING, FighterBase.State.STUNNED, FighterBase.State.GRAB_HOLD]:
		st["consec_busy"] = int(st["consec_busy"]) + 1
		st["max_busy"] = maxi(int(st["max_busy"]), int(st["consec_busy"]))
	else:
		st["consec_busy"] = 0

	st["max_vic_hits"] = maxi(int(st["max_vic_hits"]), e._victim_combo_hits)
	# Bounce EVENTS per victim combo (rising edge of the 2-stage bound / airborne pending bounce).
	# _victim_jw_bounce_count alone is re-set to 1 by every 0-MP bounce, so it cannot see repeats.
	var bnc_now := e._bound_rebound_pending or e._pending_ground_bounce
	if e._victim_combo_hits == 0:
		st["combo_bounces"] = 0
	if bnc_now and not bool(st.get("bnc_prev", false)):
		st["combo_bounces"] = int(st.get("combo_bounces", 0)) + 1
		st["bounce_events"] = int(st.get("bounce_events", 0)) + 1
	st["bnc_prev"] = bnc_now
	st["max_bounces"] = maxi(int(st.get("max_bounces", 0)), maxi(int(st.get("combo_bounces", 0)), e._victim_jw_bounce_count))
	if e.state == FighterBase.State.DOWNED or e._pending_knockdown:
		st["saw_kd"] = true
	if e._ground_bounce_done:
		st["saw_bounce"] = true

func _new_chain_tracker(initial_seq: int, restart_id: String = "") -> Dictionary:
	return {
		"restart_id": restart_id,
		"restarts": 0,
		"illegal_restarts": 0,
		"bounce_events": 0,
		"fin_bounce_mark": 0,
		"max_bounces": 0,
		"last_seq": initial_seq,
		"cast_moves": [],
		"bad_moves": [],
		"cur_chain": 0,
		"max_chain": 0,
		"max_vic_hits": 0,
		"saw_kd": false,
		"saw_bounce": false,
		"saw_finisher": false,
		"fin_reset_ok": true,
		"consec_chg": 0,
		"max_consec_chg": 0,
		"consec_busy": 0,
		"max_busy": 0,
	}

func _run() -> void:
	var main: MainGame = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _step(8)
	if is_instance_valid(main.hud):
		main.hud.close_all_modals()
	if main.tutorial != null and main.tutorial.active:
		main.tutorial.stop_tutorial(false)
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)

	var p: PlayerFighter = main.player
	var e: EnemyAIFighter = main.enemy_ai
	_watch_vfx_root(p.vfx_parent)
	_watch_vfx_root(e.vfx_parent)

	# ==========================================================================
	# FZ-01: Balanced C x 20 rapid mash (every 3..6 frames)
	#        -> Max 3-hit chain (c1->c2->c3) + hard reset, 0 loop/4+ hits, 0 freeze
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40, false)
	var fz1_gaps: Array[int] = [2, 3, 4, 3, 5, 2, 4, 3, 2, 5, 3, 4, 2, 3, 5, 2, 4, 3, 2, 4] # +1f hold = 3..6f cadence
	var fz1_allowed: Array[String] = ["c1", "c2", "c3"]
	var fz1_st := _new_chain_tracker(p._attack_cast_seq)

	for i in 20:
		_key(KEY_C, true)
		await _step(1)
		_sample_chain_state(p, e, fz1_st, fz1_allowed, "c3")
		_key(KEY_C, false)
		for _g in fz1_gaps[i]:
			await _step(1)
			_sample_chain_state(p, e, fz1_st, fz1_allowed, "c3")

	for _tail in 50:
		await _step(1)
		_sample_chain_state(p, e, fz1_st, fz1_allowed, "c3")

	var fz1_moves: Array = fz1_st["cast_moves"]
	var fz1_bad: Array = fz1_st["bad_moves"]
	var fz1_recovered := p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE]
	var fz1_ok := (
		fz1_bad.is_empty()
		and ("c1" in fz1_moves)
		and ("c2" in fz1_moves)
		and bool(fz1_st["saw_finisher"])
		and bool(fz1_st["fin_reset_ok"])
		and int(fz1_st["max_chain"]) <= 3
		and int(fz1_st["max_vic_hits"]) <= 3
		and bool(fz1_st["saw_kd"])
		and int(fz1_st["max_busy"]) <= 120
		and fz1_recovered
	)
	_assert(
		fz1_ok,
		"FZ-01: Balanced C x 20 mash (3..6f) caps at <=3-hit c1->c2->c3 + hard reset, 0 loop/freeze",
		"moves=%s bad=%s maxChain=%d maxVicHits=%d kd=%s c3Reset=%s maxBusy=%d endSt=%d" % [
			str(fz1_moves), str(fz1_bad), int(fz1_st["max_chain"]), int(fz1_st["max_vic_hits"]),
			str(fz1_st["saw_kd"]), str(fz1_st["fin_reset_ok"]), int(fz1_st["max_busy"]), int(p.state)
		]
	)

	# ==========================================================================
	# FZ-02: Balanced X x 20 rapid mash -> max chain cap (x1->x2) + reset,
	#        0 unintended infinite CHARGING lock
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45, false)
	var x_chain_cfg: Array = p._get_x_combo_chain()
	var x_cfg_len: int = clampi(x_chain_cfg.size(), 1, 3)
	var x_allowed_ids: Array[String] = []
	var x_cfg_total_hits: int = 0
	for mv_d in x_chain_cfg:
		if mv_d is Dictionary:
			x_allowed_ids.append(str((mv_d as Dictionary).get("id", "")))
			x_cfg_total_hits += maxi(1, int((mv_d as Dictionary).get("hits", 1)))
	var x_finisher_id: String = x_allowed_ids[x_allowed_ids.size() - 1] if not x_allowed_ids.is_empty() else "x2"
	var x_opener_id: String = x_allowed_ids[0] if not x_allowed_ids.is_empty() else "x1"
	var fz2_st := _new_chain_tracker(p._attack_cast_seq, x_opener_id)
	var fz2_gaps: Array[int] = [3, 4, 3, 5, 4, 3, 4, 5, 3, 4, 3, 5, 4, 3, 4, 5, 3, 4, 3, 4]

	for i in 20:
		var hold_f := 1 if (i % 2 == 0) else 2
		_key(KEY_X, true)
		for _h in hold_f:
			await _step(1)
			_sample_chain_state(p, e, fz2_st, x_allowed_ids, x_finisher_id)
		_key(KEY_X, false)
		for _g in fz2_gaps[i]:
			await _step(1)
			_sample_chain_state(p, e, fz2_st, x_allowed_ids, x_finisher_id)

	for _tail in 55:
		await _step(1)
		_sample_chain_state(p, e, fz2_st, x_allowed_ids, x_finisher_id)

	# Also test a slightly longer human tap (4f = ~67ms) -> must NOT lock in CHARGING
	_key(KEY_X, true)
	for _h4 in 4:
		await _step(1)
		_sample_chain_state(p, e, fz2_st, x_allowed_ids, x_finisher_id)
	_key(KEY_X, false)
	for _t4 in 45:
		await _step(1)
		_sample_chain_state(p, e, fz2_st, x_allowed_ids, x_finisher_id)

	var fz2_moves: Array = fz2_st["cast_moves"]
	var fz2_bad: Array = fz2_st["bad_moves"]
	var fz2_recovered := p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE]
	var x_fin_bounces: bool = (not x_chain_cfg.is_empty() and x_chain_cfg[x_chain_cfg.size() - 1] is Dictionary and bool((x_chain_cfg[x_chain_cfg.size() - 1] as Dictionary).get("causes_bounce", false)))
	var max_allowed_x_vic_hits: int = (x_cfg_total_hits * 2 + 1) if x_fin_bounces else x_cfg_total_hits
	# Jungwon kit (d7be20d): Balanced X->X(bounce) may restart a new chain through the bounce
	# follow-up cancel (BOUNCE_FOLLOWUP_CANCEL_DELAY 0.12s, "X->X(bounce) -> C / DC / DXC"), so
	# the per-chain cap is measured per restart. The anti-infinite guards stay: a restart only
	# counts when the victim actually bounced after that finisher started (else it keeps counting
	# toward the chain cap and is an illegal restart), at most 1 restart (the 0-MP mash has a single
	# bound: <= 1 bounce, the 2nd bounce needs jw_mp_second_bounce), the victim hit cap, and the
	# busy cap covers the slower Jungwon frame data (x1 -> x2(bounce) -> x1 restart measured at 142f
	# busy; was 140f before the restart existed) while still catching a lock for the ~215f mash.
	var fz2_restarts: int = int(fz2_st["restarts"])
	var fz2_illegal_restarts: int = int(fz2_st["illegal_restarts"])
	# The mash itself never lands a 2nd X2 (the restarted X1 juggles and the victim is DOWNED
	# before X2 is active), so the "<= 1 bounce on 0 MP" guard is also pinned directly: a 0-MP
	# bouncing X finisher on a victim whose ground_bound extension is already spent must turn
	# into a knockdown, never a 2nd bounce (fighter_base receive_hit, 3-body bounce gate).
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45, false)
	var fz2_fin_cfg: Dictionary = (x_chain_cfg[x_chain_cfg.size() - 1] as Dictionary).duplicate() if x_fin_bounces else {}
	var fz2_gate_ok := true
	if x_fin_bounces:
		e._victim_combo_ext_used = true
		e._victim_combo_ext_kind = "ground_bound"
		e._victim_jw_bounce_count = 1
		p._active_move = fz2_fin_cfg
		e.receive_hit(p, float(fz2_fin_cfg.get("damage", 4.0)), Vector3.RIGHT, float(fz2_fin_cfg.get("kb_horiz", 1.0)), float(fz2_fin_cfg.get("kb_vert", 0.0)), float(fz2_fin_cfg.get("hitstun", 0.6)), Color.ORANGE, false, true, false, true, float(fz2_fin_cfg.get("bounce_vy", 9.4)))
		fz2_gate_ok = (
			not bool(fz2_fin_cfg.get("jw_mp_second_bounce", false))
			and e._victim_jw_bounce_count == 1
			and e._pending_knockdown
			and not e._bound_rebound_pending
			and not e._pending_ground_bounce
		)
		p._active_move = {}
	var fz2_ok := (
		x_cfg_len >= 2 and x_cfg_len <= 3
		and fz2_bad.is_empty()
		and ("x1" in fz2_moves)
		and ("x2" in fz2_moves)
		and bool(fz2_st["saw_finisher"])
		and bool(fz2_st["fin_reset_ok"])
		and int(fz2_st["max_chain"]) <= x_cfg_len
		and (fz2_restarts == 0 or x_fin_bounces)
		and fz2_restarts <= 1
		and fz2_illegal_restarts == 0
		and int(fz2_st["max_bounces"]) <= 1
		and fz2_gate_ok
		and int(fz2_st["max_vic_hits"]) <= max_allowed_x_vic_hits
		and int(fz2_st["max_vic_hits"]) <= 12
		and int(fz2_st["max_consec_chg"]) <= 12
		and int(fz2_st["max_busy"]) <= 160
		and fz2_recovered
	)
	_assert(
		fz2_ok,
		"FZ-02: Balanced X x 20 mash caps at x_chain (%d hits) per bounce follow-up restart + <=1 bounce, 0 CHARGING lock" % x_cfg_len,
		"cfgLen=%d moves=%s bad=%s maxChain=%d restarts=%d illegalRestarts=%d bounces=%d(events=%d) gate2nd=%s(jwb=%d kd=%s) maxVicHits=%d finReset=%s maxChgF=%d maxBusy=%d endSt=%d" % [
			x_cfg_len, str(fz2_moves), str(fz2_bad), int(fz2_st["max_chain"]), fz2_restarts, fz2_illegal_restarts, int(fz2_st["max_bounces"]), int(fz2_st.get("bounce_events", 0)), str(fz2_gate_ok), e._victim_jw_bounce_count, str(e._pending_knockdown), int(fz2_st["max_vic_hits"]),
			str(fz2_st["fin_reset_ok"]), int(fz2_st["max_consec_chg"]), int(fz2_st["max_busy"]), int(p.state)
		]
	)

	# ==========================================================================
	# FZ-03: CCCCCCCC X (8 rapid C taps immediately followed by X)
	#        -> 0 unspecified combo / infinite extension, clean KD & IPS <= 12
	# ==========================================================================
	var fz3_errs: Array[String] = []
	# Jungwon kit (d7be20d): Agile cx_allowed_steps [1] -> [1, 2], so a fast Agile mash whose X
	# lands during C2 is a legal C->C->X branch (same as bal_fast4f). A cx_branch after C3,
	# a C4/C5 or an endless extension is still an error on every cadence.
	for cadence_cfg in [
		{"tag": "bal_med6f", "bm": BODY_MORPH.BODY_BALANCED, "hold": 2, "gap": 4, "forbid_cx": true},
		{"tag": "bal_slow8f", "bm": BODY_MORPH.BODY_BALANCED, "hold": 2, "gap": 6, "forbid_cx": true},
		{"tag": "bal_fast4f", "bm": BODY_MORPH.BODY_BALANCED, "hold": 1, "gap": 3, "forbid_cx": false},
		{"tag": "agi_fast4f", "bm": BODY_MORPH.BODY_AGILE, "hold": 1, "gap": 3, "forbid_cx": false},
	]:
		var tag := str(cadence_cfg["tag"])
		var bm := str(cadence_cfg["bm"])
		var h_f := int(cadence_cfg["hold"])
		var g_f := int(cadence_cfg["gap"])
		var forbid_cx := bool(cadence_cfg["forbid_cx"])
		await _reset_pair(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.40, false)
		var c8_st := _new_chain_tracker(p._attack_cast_seq)
		var empty_allow: Array[String] = []

		for _c8 in 8:
			_key(KEY_C, true)
			for _hf in h_f:
				await _step(1)
				_sample_chain_state(p, e, c8_st, empty_allow, "c3")
			_key(KEY_C, false)
			for _gf in g_f:
				await _step(1)
				_sample_chain_state(p, e, c8_st, empty_allow, "c3")

		_key(KEY_X, true)
		for _hx in 2:
			await _step(1)
			_sample_chain_state(p, e, c8_st, empty_allow, "c3")
		_key(KEY_X, false)
		for _tx in 45:
			await _step(1)
			_sample_chain_state(p, e, c8_st, empty_allow, "c3")

		var c8_moves: Array = c8_st["cast_moves"]
		var saw_cx: bool = ("cx_branch" in c8_moves)
		var saw_c4: bool = ("c4" in c8_moves) or ("c5" in c8_moves)
		var cx_after_c3: bool = false
		var seen_c3_flag := false
		for m_id in c8_moves:
			if str(m_id) == "c3":
				seen_c3_flag = true
			elif str(m_id) == "cx_branch" and seen_c3_flag:
				cx_after_c3 = true
		var ended_cleanly: bool = bool(c8_st["saw_kd"]) or bool(c8_st["saw_bounce"])
		var max_h: int = int(c8_st["max_vic_hits"])
		var max_ch: int = int(c8_st["max_chain"])
		if (forbid_cx and saw_cx) or cx_after_c3 or saw_c4 or not ended_cleanly or max_h > 4 or max_ch > 3:
			fz3_errs.append("%s(moves=%s cx=%s c4=%s kd=%s bnc=%s maxCh=%d maxH=%d)" % [
				tag, str(c8_moves), str(saw_cx), str(saw_c4), str(c8_st["saw_kd"]), str(c8_st["saw_bounce"]), max_ch, max_h
			])

	# Verify IPS forced knockdown caps strictly at <= 12 hits
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40, false)
	p._active_move = {"id": "c1", "damage": 1.0}
	var ips_kd_hit: int = -1
	for hi in range(1, 15):
		p._attack_cast_seq += 1
		e._victim_combo_damage_accum = 0.0
		e.receive_hit(p, 0.5, Vector3.RIGHT, 0.2, 0.0, 0.45, Color.CYAN, false, false)
		if e._victim_ips_kd_forced:
			ips_kd_hit = hi
			break
	var ips_ok := (ips_kd_hit > 0 and ips_kd_hit <= 12 and e._victim_combo_hits <= 12 and e._pending_knockdown)

	_assert(
		fz3_errs.is_empty() and ips_ok,
		"FZ-03: CCCCCCCC X fires 0 unspecified cx_branch/c4 extension + clean KD/bounce & IPS <= 12",
		"errs=%s ipsKdAt=%d ipsHits=%d" % [" | ".join(fz3_errs), ips_kd_hit, e._victim_combo_hits]
	)

	# ==========================================================================
	# FZ-04: C1 -> wait 1.3s (78 frames) -> C MUST reset combo counter to c1!
	#        Also C1->C2 -> wait 1.3s (78 frames) -> C MUST reset to c1!
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	var fz4_first_id: String = ""
	for _f in 14:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and fz4_first_id == "":
			fz4_first_id = str(p._active_move.get("id", ""))
			break
	await _step(78) # 1.30s @ 60Hz
	var fz4_neutral_clean := (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE] and p._combo_step == 0 and p._combo_kind == "" and p._combo_reset_timer <= 0.0)
	await _tap(KEY_C, 2)
	var fz4_second_id: String = ""
	for _f in 16:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and fz4_second_id == "":
			fz4_second_id = str(p._active_move.get("id", ""))
			break

	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40, false)
	await _tap(KEY_C, 2)
	await _step(12)
	await _tap(KEY_C, 2)
	var fz4_saw_c2: bool = false
	for _f in 18:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "c2":
			fz4_saw_c2 = true
			break
	await _step(78)
	await _tap(KEY_C, 2)
	var fz4_after_c2_id: String = ""
	for _f in 16:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and fz4_after_c2_id == "":
			fz4_after_c2_id = str(p._active_move.get("id", ""))
			break

	_assert(
		fz4_first_id == "c1" and fz4_neutral_clean and fz4_second_id == "c1" and fz4_saw_c2 and fz4_after_c2_id == "c1",
		"FZ-04: C1 (and C1->C2) -> wait 1.3s (78f) -> C strictly resets to neutral c1",
		"first=%s neutral=%s second=%s sawC2=%s afterC2=%s" % [
			fz4_first_id, str(fz4_neutral_clean), fz4_second_id, str(fz4_saw_c2), fz4_after_c2_id
		]
	)

	# ==========================================================================
	# FZ-05: 3 bodies (Agile / Balanced / Heavy) F-key grab x 15 mash -> 0 grabs
	# ==========================================================================
	var fz5_grab_hits: Array[String] = []
	for bm in BODY_MORPH.BODY_ORDER:
		await _reset_pair(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.25, true)
		if p.try_grab():
			fz5_grab_hits.append("%s:try_grab_true" % bm)
		for _fi in 15:
			_key(KEY_F, true)
			await _step(1)
			if p.state == FighterBase.State.GRAB_HOLD or e.state == FighterBase.State.GRAB_HOLD or p.state == FighterBase.State.THROW_WINDUP:
				fz5_grab_hits.append("%s:key_f_grab_hold(p=%d,e=%d)" % [bm, int(p.state), int(e.state)])
			_key(KEY_F, false)
			for _gf in 2:
				await _step(1)
				if p.state == FighterBase.State.GRAB_HOLD or e.state == FighterBase.State.GRAB_HOLD:
					fz5_grab_hits.append("%s:post_f_grab_hold(p=%d,e=%d)" % [bm, int(p.state), int(e.state)])
	_assert(
		fz5_grab_hits.is_empty(),
		"FZ-05: F-key grab x 15 mash across Agile/Balanced/Heavy executes 0 grabs",
		" | ".join(fz5_grab_hits)
	)

	# ==========================================================================
	# FZ-06: Fixed-seed 600-frame random key fuzz across all 3 bodies
	#        -> 0 crash, 0 NaN/inf, 0 permanent STUNNED/ATTACK/CHARGING lock,
	#           0 "JUST!" text spawn (3D floating text + 2D HUD)
	# ==========================================================================
	_just_text_hits.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	var fuzz_keys: Array[Key] = [
		KEY_C, KEY_X, KEY_V, KEY_Z, KEY_F,
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_SHIFT
	]
	var total_fuzz_frames: int = 0
	var nan_errs: Array[String] = []
	var stuck_errs: Array[String] = []
	var empty_atk_errs: Array[String] = []
	var post_lock_errs: Array[String] = []
	var last_state_map: Dictionary = {}
	var stuck_frame_map: Dictionary = {}

	for bm in BODY_MORPH.BODY_ORDER:
		await _reset_pair(p, e, bm, BODY_MORPH.WEAPON_BARE, 1.75, false)
		e.set_brain_mode(EnemyAIFighter.BrainMode.FIGHT)
		e.set_difficulty(EnemyAIFighter.Difficulty.EASY)
		e._ai_attack_cooldown = 0.25
		last_state_map.clear()
		stuck_frame_map.clear()

		for f in 200:
			total_fuzz_frames += 1
			for af in [p, e]:
				if af.is_dead_or_respawning:
					af.respawn_at_center(Vector3(-1.0 if af == p else 1.0, 0.05, 0.0))
				if af.hp < 120.0:
					af.hp = 500.0
			if f % 40 == 0:
				p.mp = maxf(p.mp, 40.0)

			var ops := rng.randi_range(2, 3)
			for _o in ops:
				var kc: Key = fuzz_keys[rng.randi_range(0, fuzz_keys.size() - 1)]
				var pr: bool = rng.randf() < 0.56
				_key(kc, pr)
			if f % 23 == 0:
				_key(KEY_RIGHT, true)
			elif f % 23 == 1:
				_key(KEY_RIGHT, false)
			elif f % 23 == 3:
				_key(KEY_RIGHT, true)
			elif f % 23 == 7:
				_key(KEY_RIGHT, false)

			await _step(1)

			if is_instance_valid(main.hud):
				_scan_tree_for_just(main.hud, "hud:%s:f%d" % [bm, f])
			if is_instance_valid(p.vfx_parent):
				_scan_tree_for_just(p.vfx_parent, "vfx:%s:f%d" % [bm, f])

			for af_node in main._all_fighters:
				if not is_instance_valid(af_node):
					continue
				var ftr := af_node as FighterBase
				if ftr == null:
					continue
				var fid := ftr.get_instance_id()
				if not _is_finite_fighter(ftr):
					if nan_errs.size() < 8:
						nan_errs.append("%s:f%d:%s pos=%s vel=%s" % [bm, f, ftr.name, str(ftr.global_position), str(ftr.velocity)])
				if ftr.state == FighterBase.State.ATTACK and ftr._active_move.is_empty():
					if empty_atk_errs.size() < 8:
						empty_atk_errs.append("%s:f%d:%s" % [bm, f, ftr.name])

				var st_i := int(ftr.state)
				var prev_i := int(last_state_map.get(fid, -1))
				if st_i == prev_i and st_i in [
					FighterBase.State.ATTACK,
					FighterBase.State.CHARGING,
					FighterBase.State.STUNNED,
					FighterBase.State.GRAB_HOLD,
					FighterBase.State.CHASE_DASH,
				]:
					stuck_frame_map[fid] = int(stuck_frame_map.get(fid, 0)) + 1
					var max_allow := 196 if st_i == FighterBase.State.CHARGING else 160
					if int(stuck_frame_map[fid]) > max_allow and stuck_errs.size() < 8:
						stuck_errs.append("%s:f%d:%s st=%d frames=%d move=%s" % [bm, f, ftr.name, st_i, int(stuck_frame_map[fid]), str(ftr._active_move.get("id", ""))])
				else:
					stuck_frame_map[fid] = 0
					last_state_map[fid] = st_i

		_release_all_keys()
		p.touch_release_all()
		e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		e._ai_attack_cooldown = 999.0
		await _step(90)
		if p.state in [FighterBase.State.STUNNED, FighterBase.State.ATTACK, FighterBase.State.CHARGING, FighterBase.State.GRAB_HOLD]:
			post_lock_errs.append("%s:post_lock_st=%d(mv=%s)" % [bm, int(p.state), str(p._active_move.get("id", ""))])

	var time_scale_ok := is_finite(Engine.time_scale) and Engine.time_scale >= 0.99
	var fz6_ok := (
		total_fuzz_frames == 600
		and nan_errs.is_empty()
		and stuck_errs.is_empty()
		and empty_atk_errs.is_empty()
		and post_lock_errs.is_empty()
		and _just_text_hits.is_empty()
		and time_scale_ok
	)
	_assert(
		fz6_ok,
		"FZ-06: Fixed-seed 600f 3-body random fuzz -> 0 NaN, 0 state locks, 0 empty-attack, 0 JUST! text",
		"frames=%d nan=%s stuck=%s emptyAtk=%s postLock=%s justHits=%s ts=%.2f" % [
			total_fuzz_frames, str(nan_errs), str(stuck_errs), str(empty_atk_errs),
			str(post_lock_errs), str(_just_text_hits), Engine.time_scale
		]
	)

	_release_all_keys()
	main.queue_free()
	await process_frame
	print("=== VERIFY_COMBAT_FUZZING SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("VERIFY_COMBAT_FUZZING_PASS")
		quit(0)
	else:
		quit(1)
