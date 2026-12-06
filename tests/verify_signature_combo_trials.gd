extends SceneTree

# ==============================================================================
# EMPED #17 예시콤보·실전검수팀 (Combo Trial & Combat Polish Inspection Suite)
# Suite #18:
#  1) Agile Aqua Gear signature air combo (Dash -> D+X -> [V] Chase -> V+C -> V+X) x 3 weapons
#  2) Agile Ground->Launch->Air combo (C1->C2->C3->X -> [V] Chase -> V+C -> V+X)
#  3) Balanced Sol/Taekwondo ground bounce combo (C1->C2->C3->C4 BOUNCE -> C1->C2->X) x 3 weapons
#  4) Balanced Guard-Crush D-hold combo (Guarding foe -> X hold -> C1->C2->X)
#  5) Heavy Paladin/Savage Berserker Kneel->Slam->OTG combo (C1->C2 kneel -> C3 slam -> X OTG) x 3 weapons
#  6) Pose Quality Gate (No wooden hit-reactions, standing kneel-stagger crumple, upright slam hoist, frame-1 impact snap)
#  7) Mobile Touch Pad Layout (1280x720 + Phone 844x390, 0 overlap, 0 OOB) & Simultaneous Multi-Touch Execution
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const CHOREO_SCRIPT := preload("res://scripts/rig/combat_motion_choreographer.gd")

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

func _tap(code: Key, hold_frames: int = 2) -> void:
	_key(code, true)
	await _step(hold_frames)
	_key(code, false)

func _release_all_keys() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	for act in ["move_left", "move_right", "move_up", "move_down", "jump", "attack_weak", "attack_strong", "skill_special", "dash", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)

func _reset_trial(p: PlayerFighter, e: EnemyAIFighter, bm: String, w: String, dist: float = 1.45, guard_dummy: bool = false) -> void:
	_release_all_keys()
	p.touch_release_all()
	p.equip_body_morph(bm, true)
	p.equip_body_weapon(w, true)
	e.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	e.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	p.training_infinite_mp = false
	e.training_infinite_mp = false
	p.input_blocked = false
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD if guard_dummy else EnemyAIFighter.BrainMode.DUMMY_IDLE)
	e._ai_attack_cooldown = 999.0
	e.max_hp = 300.0
	e.hp = 300.0
	p.max_hp = 300.0
	p.hp = 300.0
	await _step(5)

func _touch(idx: int, pressed: bool, pos: Vector2) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = pos
	Input.parse_input_event(ev)

func _drag(idx: int, pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = pos
	Input.parse_input_event(ev)

func _bone_w(f: FighterBase, bone_name: String) -> Vector3:
	if f != null and f.sd_rig != null and f.sd_rig._skeleton != null:
		var sk: Skeleton3D = f.sd_rig._skeleton
		var bi := sk.find_bone(bone_name)
		if bi >= 0:
			return (sk.global_transform * sk.get_bone_global_pose(bi)).origin
	return f.global_position if f != null else Vector3.ZERO

func _knee_bend_rad(f: FighterBase, side_suffix: String) -> float:
	if f == null or f.sd_rig == null or f.sd_rig._skeleton == null:
		return 0.0
	var h := _bone_w(f, "DEF-thigh." + side_suffix)
	var k := _bone_w(f, "DEF-shin." + side_suffix)
	var a := _bone_w(f, "DEF-foot." + side_suffix)
	var v1 := (k - h)
	var v2 := (a - k)
	if v1.length_squared() < 1e-6 or v2.length_squared() < 1e-6:
		return 0.0
	return v1.normalized().angle_to(v2.normalized())

# Kneel-stagger hit as 3-Body plays it since d7be20d: the 1-knee "kneel" reaction is gone, every kneel_stagger
# hit is a standing body_crumple (fighter_base.gd is_kneel_hit -> react_kind). Call on the frame hit_reaction_seq
# changes: the hit came from the attacker's kneel_stagger move, landed on a grounded victim, and did not knock down
# (is_kneel_hit forces causes_knockdown=false, kb <= 0.55).
func _is_kneel_stagger_hit(atk: FighterBase, vic: FighterBase, move_id: String) -> bool:
	return (
		atk.state == FighterBase.State.ATTACK
		and str(atk._active_move.get("id", "")) == move_id
		and bool(atk._active_move.get("kneel_stagger", false))
		and vic.hit_reaction_kind == "body_crumple"
		and vic.is_grounded_for_hit_reaction()
		and vic.state != FighterBase.State.DOWNED
		and not vic._pending_knockdown
	)

# Torso pitch from bones (+ = leaning toward facing_dir, - = bending backward).
func _torso_pitch(f: FighterBase) -> float:
	var v := _bone_w(f, "DEF-head") - _bone_w(f, "DEF-hips")
	return atan2(v.dot(f.facing_dir), v.y)

# Free flight of the victim launched straight up from the trial start pose (no attacker input): per tick
# Vector2(y, vy) sampled after each physics tick, until it lands.
func _victim_flight(p: PlayerFighter, e: EnemyAIFighter, vy0: float) -> Array[Vector2]:
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	e.state = FighterBase.State.IDLE
	e.velocity = Vector3(0.0, vy0, 0.0)
	var track: Array[Vector2] = []
	for i in 60:
		await _step(1)
		track.append(Vector2(e.global_position.y, e.velocity.y))
		if i > 3 and e.is_on_floor():
			break
	return track

# Real KEY_X (2-frame tap) against a victim launched with vy0, scheduled so X1's single hit check lands on flight tick
# hit_tick (1-based). x1_delay = measured ticks from key press to the hit. The press goes first when the delay is longer
# than hit_tick. Returns the reaction plus the victim's y/vy sampled right before the hit tick.
func _x1_vs_airborne(p: PlayerFighter, e: EnemyAIFighter, vy0: float, hit_tick: int, x1_delay: int) -> Dictionary:
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	var launch_t := maxi(0, x1_delay - hit_tick)
	var press_t := launch_t + hit_tick - x1_delay
	var seq0 := e.hit_reaction_seq
	var res := {"react": "", "y": 0.0, "vy": 99.0, "tick": -1}
	for t in launch_t + hit_tick + 12:
		if t == launch_t:
			e.state = FighterBase.State.IDLE
			e.velocity = Vector3(0.0, vy0, 0.0)
		if t == press_t:
			_key(KEY_X, true)
		elif t == press_t + 2:
			_key(KEY_X, false)
		var pre_y := e.global_position.y
		var pre_vy := e.velocity.y
		await _step(1)
		if e.hit_reaction_seq != seq0:
			res = {"react": e.hit_reaction_kind, "y": pre_y, "vy": pre_vy, "tick": t + 1 - launch_t}
			break
	if _held_keys.has(KEY_X):
		_key(KEY_X, false)
	return res

# Puts the victim down the way a real knockdown landing does (fighter_base.gd _enter_downed_state, non-hard branch):
# State.DOWNED + HitState.DOWNED_OTG_PICKUP with the pickup window open (0.90s when the last attacker is Heavy).
func _open_down_otg_window(atk: FighterBase, vic: FighterBase) -> void:
	vic._last_attacker = atk
	vic._down_otg_used = false
	vic._down_hit_recovery = false
	vic._force_hard_kd_on_land = false
	vic._victim_ips_kd_forced = false
	vic._enter_downed_state(false, vic.global_position)

# Steps n frames while holding the victim's OTG pickup window open (and keeping it down), so a blocked hit can only
# have been blocked by something other than the 5-state gate. live_moves collects every attacker move that reached
# its active phase while the window was open, mapped to its smallest horizontal slack (attacker->victim x gap minus the
# move's own hitbox reach_len; <= 0 means the victim was inside the move's horizontal reach).
func _step_otg_open(atk: FighterBase, vic: FighterBase, n: int, live_moves: Dictionary) -> void:
	for _i in n:
		if vic.state == FighterBase.State.DOWNED and vic.hit_state == FighterBase.HitState.DOWNED_OTG_PICKUP and not vic._down_otg_used:
			vic._otg_window_timer = FighterBase.HEAVY_OTG_PICKUP_WINDOW_SEC
			vic._hitstun_timer = maxf(vic._hitstun_timer, 2.0)
		await _step(1)
		var window_open := vic.state == FighterBase.State.DOWNED and vic.hit_state == FighterBase.HitState.DOWNED_OTG_PICKUP and vic._otg_window_timer > 0.0
		if window_open and atk.state == FighterBase.State.ATTACK and atk._attack_phase == "active":
			var mv_id := str(atk._active_move.get("id", ""))
			var reach := float(atk._get_move_hitbox_metrics(atk._active_move).get("reach_len", 0.0))
			var slack := absf(vic.global_position.x - atk.global_position.x) - reach
			live_moves[mv_id] = minf(float(live_moves.get(mv_id, 99.0)), slack)

func _torso_clearance_x(atk: FighterBase, vic: FighterBase) -> float:
	var atk_front := maxf(_bone_w(atk, "DEF-spine.003").x, _bone_w(atk, "DEF-head").x)
	var vic_front := minf(_bone_w(vic, "DEF-spine.002").x, _bone_w(vic, "DEF-head").x)
	return vic_front - atk_front

func _has_capsule_mesh_in_subtree(n: Node) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh is CapsuleMesh and mi.is_visible_in_tree():
			return true
	for ch in n.get_children():
		if _has_capsule_mesh_in_subtree(ch):
			return true
	return false

func _verify_pad_layout(pad: Control, vp_sz: Vector2, tag: String) -> void:
	root.size = Vector2i(int(vp_sz.x), int(vp_sz.y))
	await _step(3)
	pad._relayout()
	await _step(2)
	# Godot canvas_items + expand scales wide phone viewports (e.g. 844x390 -> ~1558x720 canvas coords)
	var canvas_sz: Vector2 = pad.get_viewport_rect().size
	var rects: Dictionary = pad.get_button_rects()
	var keys := rects.keys()
	var oob: Array[String] = []
	var overlaps: Array[String] = []
	for k in keys:
		var r: Rect2 = rects[k]
		if r.position.x < -2.0 or r.position.y < -2.0 or r.end.x > canvas_sz.x + 2.0 or r.end.y > canvas_sz.y + 2.0:
			oob.append("%s=%s (vp=%s)" % [str(k), str(r), str(canvas_sz)])
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var ka := str(keys[i])
			var kb := str(keys[j])
			var ra: Rect2 = rects[ka]
			var rb: Rect2 = rects[kb]
			var ca: Vector2 = ra.get_center()
			var cb: Vector2 = rb.get_center()
			var rad_sum: float = (ra.size.x + rb.size.x) * 0.5
			if ca.distance_to(cb) < rad_sum - 2.0:
				overlaps.append("%s<->%s (d=%.1f < %.1f)" % [ka, kb, ca.distance_to(cb), rad_sum])
	_assert(oob.is_empty(), "MobileTouchPad bounds clean (%s)" % tag, "OOB: %s" % ", ".join(oob))
	_assert(overlaps.is_empty(), "MobileTouchPad 0 circular overlaps (%s)" % tag, "Overlaps: %s" % ", ".join(overlaps))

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
	# TRIAL 1: AGILE AQUA GEAR AIR COMBO (Dash -> D+X -> [V] -> V+C -> V+X) x 3 Weapons
	# ==========================================================================
	var t1_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, w, 2.35)
		var hp0 := e.hp
		var peak_ey := 0.0
		var saw_air_chase := false
		var saw_bounce := false
		var hit_events := 0
		var last_seq := e.hit_reaction_seq

		# Double-tap RIGHT -> Dash
		await _tap(KEY_RIGHT, 2)
		await _step(2)
		_key(KEY_RIGHT, true)
		await _step(8)
		# D+X Sky Kick Launch!
		await _tap(KEY_X, 2)
		_key(KEY_RIGHT, false)
		for _f in 22:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				hit_events += 1
				last_seq = e.hit_reaction_seq
			peak_ey = maxf(peak_ey, e.global_position.y)
		# Press [V] Aqua Air Chase!
		await _tap(KEY_V, 2)
		for _f in 7:
			await _step(1)
			if not p.is_on_floor() and p.global_position.y >= 0.45:
				saw_air_chase = true
			peak_ey = maxf(peak_ey, e.global_position.y)
		# V+C Air C1 -> Air C2!
		await _tap(KEY_C, 2)
		for _f in 12:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				hit_events += 1
				last_seq = e.hit_reaction_seq
			peak_ey = maxf(peak_ey, e.global_position.y)
		await _tap(KEY_C, 2)
		for _f in 12:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				hit_events += 1
				last_seq = e.hit_reaction_seq
			peak_ey = maxf(peak_ey, e.global_position.y)
		# V+X Air slam finish (crisp 1-hit knockdown)!
		await _tap(KEY_X, 2)
		for _f in 32:
			await _step(1)
			if e.hit_reaction_seq != last_seq:
				hit_events += 1
				last_seq = e.hit_reaction_seq
			if e._ground_bounce_done or e._pending_ground_bounce:
				saw_bounce = true
		var dmg := hp0 - e.hp
		if peak_ey < 1.35 or not saw_air_chase or hit_events < 3 or dmg < 9.5:
			t1_errs.append("%s(peak=%.2f chase=%s hits=%d dmg=%.1f bounce=%s)" % [w, peak_ey, str(saw_air_chase), hit_events, dmg, str(saw_bounce)])
	_assert(t1_errs.is_empty(), "Trial 1: Agile Aqua Gear Dash->D+X->[V]->V+C->V+C->V+X (3 weapons)", " | ".join(t1_errs))

	# ==========================================================================
	# TRIAL 2: AGILE GROUND->LAUNCH->AIR (C->X -> [V] -> V+C -> V+C -> V+X)
	# ==========================================================================
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40)
	var t2_hp0 := e.hp
	var t2_peak := 0.0
	var t2_hits := 0
	var t2_seq := e.hit_reaction_seq
	await _tap(KEY_C, 2)
	for _f in 13:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
	# Strict C->X Somersault Sky Kick Launch
	await _tap(KEY_X, 2)
	for _f in 24:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
		t2_peak = maxf(t2_peak, e.global_position.y)
	# [V] Chase -> V+C -> V+C -> V+X
	await _tap(KEY_V, 2)
	for _fv in 6:
		await _step(1)
		t2_peak = maxf(t2_peak, e.global_position.y)
	await _tap(KEY_C, 2)
	for _f in 14:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
		t2_peak = maxf(t2_peak, e.global_position.y)
	await _tap(KEY_C, 2)
	for _f in 14:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
		t2_peak = maxf(t2_peak, e.global_position.y)
	await _tap(KEY_X, 2)
	for _f in 32:
		await _step(1)
		if e.hit_reaction_seq != t2_seq:
			t2_hits += 1
			t2_seq = e.hit_reaction_seq
		t2_peak = maxf(t2_peak, e.global_position.y)
	var t2_dmg := t2_hp0 - e.hp
	_assert(
		t2_peak >= 1.35 and t2_hits >= 4 and t2_dmg >= 8.5,
		"Trial 2: Agile Ground->Launch->Air (C->X->V->V+C->V+C->V+X)",
		"peak=%.2f hits=%d dmg=%.1f" % [t2_peak, t2_hits, t2_dmg]
	)

	# ==========================================================================
	# TRIAL 3: BALANCED UNIFIED BOUNCE COMBO (C1->C2->X BOUNCE -> Dash C -> X) x 3 Weapons
	# ==========================================================================
	var t3_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, w, 1.38)
		var hp0 := e.hp
		var saw_bounce := false
		var hits := 0
		var seq := e.hit_reaction_seq
		for _c in 2:
			await _tap(KEY_C, 2)
			for _f in 16:
				await _step(1)
				if e.hit_reaction_seq != seq:
					hits += 1
					seq = e.hit_reaction_seq
		await _tap(KEY_X, 2) # Strict C->C->X 1st Ground Bounce!
		for _f in 38:
			await _step(1)
			if e.hit_reaction_seq != seq:
				hits += 1
				seq = e.hit_reaction_seq
			if e._ground_bounce_done or e._pending_ground_bounce:
				saw_bounce = true
			if saw_bounce and e._ground_bounce_done and (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE] or p._can_dash_cancel_now()):
				break
		# Dash C (Pickup) -> X (Blowback Finish)!
		await _tap(KEY_RIGHT, 2)
		await _step(2)
		_key(KEY_RIGHT, true)
		await _step(2)
		await _tap(KEY_C, 2)
		_key(KEY_RIGHT, false)
		for _f in 18:
			await _step(1)
			if e.hit_reaction_seq != seq:
				hits += 1
				seq = e.hit_reaction_seq
		await _tap(KEY_X, 2)
		for _f in 32:
			await _step(1)
			if e.hit_reaction_seq != seq:
				hits += 1
				seq = e.hit_reaction_seq
		var dmg := hp0 - e.hp
		if not saw_bounce or hits < 4 or dmg < 9.5:
			t3_errs.append("%s(bounce=%s hits=%d dmg=%.1f)" % [w, str(saw_bounce), hits, dmg])
	_assert(t3_errs.is_empty(), "Trial 3: Balanced C1->C2->X BOUNCE -> Dash C -> X (3 weapons)", " | ".join(t3_errs))

	# ==========================================================================
	# TRIAL 4: BALANCED GUARD-CRUSH D-HOLD COMBO (Guarding Foe -> X Hold -> C1->C2->X)
	# ==========================================================================
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, 1.55, true)
	var t4_hp0 := e.hp
	var t4_broke_guard := false
	_key(KEY_X, true)
	await _step(34)
	_key(KEY_X, false)
	for _f in 32:
		await _step(1)
		if e.state == FighterBase.State.STUNNED or e.state == FighterBase.State.DOWNED:
			t4_broke_guard = true
	# Follow up into stunned/bounced enemy!
	_key(KEY_RIGHT, true)
	await _step(6)
	_key(KEY_RIGHT, false)
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_C, 2)
	await _step(16)
	await _tap(KEY_X, 2)
	await _step(30)
	var t4_dmg := t4_hp0 - e.hp
	_assert(
		t4_broke_guard and t4_dmg >= 10.0,
		"Trial 4: Balanced Guard-Crush D-Hold -> Follow-up Combo",
		"broke_guard=%s dmg=%.1f" % [str(t4_broke_guard), t4_dmg]
	)

	# ==========================================================================
	# TRIAL 5 (QA-02): HEAVY PALADIN/SAVAGE STRICT CAUSAL SEQUENCE
	#   C1 -> C2 (Grounded Kneel-Stagger) -> C3 (Slam -> Actual State.DOWNED) -> X1 (Actual OTG while DOWNED)
	#   -> 2nd OTG Strictly Blocked -> Full Grounded Neutral Recovery + Zero Heavy Torso Overlap (3 Weapons)
	#   d7be20d (Jungwon patch): 3-Body plays every kneel_stagger hit as a standing body_crumple
	#   (fighter_base.gd is_kneel_hit -> react_kind), so the C2 stagger is identified by the C2 hit itself.
	# ==========================================================================
	var t5_errs: Array[String] = []
	for w in BODY_MORPH.WEAPON_ORDER:
		await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, w, 1.54)
		var hp0 := e.hp
		var tick := 0
		var t_kneel := -1
		var t_down := -1
		var t_otg := -1
		var hits := 0
		var min_heavy_clear := 99.0
		var seq := e.hit_reaction_seq
		for _c in 3:
			await _tap(KEY_C, 2)
			for _f in 24:
				await _step(1)
				tick += 1
				if p.state == FighterBase.State.ATTACK and e.state != FighterBase.State.DOWNED:
					min_heavy_clear = minf(min_heavy_clear, _torso_clearance_x(p, e))
				if e.hit_reaction_seq != seq:
					hits += 1
					seq = e.hit_reaction_seq
					if t_kneel < 0 and _is_kneel_stagger_hit(p, e, "c2"):
						t_kneel = tick
				if t_down < 0 and e.state == FighterBase.State.DOWNED:
					t_down = tick
		# Wait for Heavy C3 recovery to finish and victim to actually enter State.DOWNED!
		for _rec in 48:
			if p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE] and t_down >= 0:
				break
			await _step(1)
			tick += 1
			if t_down < 0 and e.state == FighterBase.State.DOWNED:
				t_down = tick
		await _tap(KEY_RIGHT, 1)
		await _step(1)
		_key(KEY_RIGHT, true)
		for _f in 66:
			await _step(1)
			tick += 1
			if t_down < 0 and e.state == FighterBase.State.DOWNED:
				t_down = tick
			if t_down >= 0 and e.state == FighterBase.State.DOWNED and (e.global_position.x - p.global_position.x) <= (2.32 if w == BODY_MORPH.WEAPON_SWORD else 1.78):
				break
		_key(KEY_RIGHT, false)
		await _step(1)
		tick += 1
		for _f2 in 24:
			if e.state == FighterBase.State.DOWNED:
				if t_down < 0:
					t_down = tick
				break
			await _step(1)
			tick += 1
		var hp_before_otg := e.hp
		var was_downed_before_x := (e.state == FighterBase.State.DOWNED and not e._down_otg_used and not e._down_hit_recovery)
		var otg_dist := e.global_position.x - p.global_position.x
		await _tap(KEY_X, 2)
		var otg_flags_seen := false
		var second_otg_blocked := false
		var second_otg_tested := false
		for _f in 54:
			await _step(1)
			tick += 1
			if e.hit_reaction_seq != seq:
				hits += 1
				seq = e.hit_reaction_seq
				if t_otg < 0 and was_downed_before_x and e._down_otg_used and e._down_hit_recovery and e.hp < hp_before_otg - 0.5:
					t_otg = tick
					otg_flags_seen = true
			# Once victim lands back into DOWNED or is in down-hit recovery with wakeup invul cleared, verify 2nd OTG is strictly rejected!
			if otg_flags_seen and not second_otg_tested and (e.state == FighterBase.State.DOWNED or e._down_hit_recovery):
				second_otg_tested = true
				var saved_inv := e.wakeup_invincible_timer
				e.wakeup_invincible_timer = 0.0
				var hp_pre_2nd := e.hp
				var landed_2nd := e.receive_hit(p, 5.0, Vector3.RIGHT, 2.0, 0.0, 0.5, Color.ORANGE)
				e.wakeup_invincible_timer = saved_inv
				second_otg_blocked = (not landed_2nd and is_equal_approx(e.hp, hp_pre_2nd))
		# Advance until victim fully recovers to grounded neutral IDLE!
		var recovered_neutral := false
		for _rec2 in 95:
			await _step(1)
			tick += 1
			if otg_flags_seen and not second_otg_tested and (e.state == FighterBase.State.DOWNED or e._down_hit_recovery):
				second_otg_tested = true
				var saved_inv2 := e.wakeup_invincible_timer
				e.wakeup_invincible_timer = 0.0
				var hp_pre_2nd2 := e.hp
				var landed_2nd2 := e.receive_hit(p, 5.0, Vector3.RIGHT, 2.0, 0.0, 0.5, Color.ORANGE)
				e.wakeup_invincible_timer = saved_inv2
				second_otg_blocked = (not landed_2nd2 and is_equal_approx(e.hp, hp_pre_2nd2))
			if e.state == FighterBase.State.IDLE and e.is_on_floor() and not e._down_otg_used and not e._down_hit_recovery and e.hit_reaction_kind == "":
				recovered_neutral = true
				break
		var dmg := hp0 - e.hp
		var seq_ok := (
			t_kneel > 0
			and t_down > t_kneel
			and was_downed_before_x
			and t_otg > t_down
			and otg_flags_seen
			and second_otg_blocked
			and recovered_neutral
			and min_heavy_clear >= 0.08
			and hits >= 4
			and dmg >= 14.0
		)
		if not seq_ok:
			t5_errs.append("%s(t_k=%d t_d=%d t_o=%d down_pre=%s otg_f=%s 2nd_blk=%s rec=%s clr=%.2f hits=%d dmg=%.1f dx=%.2f)" % [
				w, t_kneel, t_down, t_otg, str(was_downed_before_x), str(otg_flags_seen), str(second_otg_blocked), str(recovered_neutral), min_heavy_clear, hits, dmg, otg_dist
			])
	_assert(t5_errs.is_empty(), "Trial 5 (QA-02): Heavy Strict Causal C2(Kneel-Stagger Crumple)->C3(Downed)->X(OTG)->2ndOTGBlock->Recover (3 weapons)", " | ".join(t5_errs))

	# ==========================================================================
	# TRIAL 6 (QA-01 / HIT-01..03 / MOT-01..05): REAL TWO-FIGHTER BOUND-SKELETON CAUSALITY CONTRACTS
	# ==========================================================================
	# 6A) Jab = Grounded In-Place Short Flinch (FULL reaction window sampling + head-height glove + BOTH feet planted!)
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40)
	var jab_peak_vy := 0.0
	var jab_downed := false
	var jab_react := ""
	var jab_max_rot_x := 0.0
	var jab_min_hip_drop := 0.0
	var jab_hand_max_y := 0.0
	var jab_atk_lf_max_y := 0.0
	var jab_atk_rf_max_y := 0.0
	var jab_recovered := false
	var jab_seq := e.hit_reaction_seq
	await _tap(KEY_C, 2)
	for _f in 36:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and p._attack_phase == "active":
			jab_hand_max_y = maxf(jab_hand_max_y, _bone_w(p, "DEF-hand.L").y - p.global_position.y)
			jab_atk_lf_max_y = maxf(jab_atk_lf_max_y, _bone_w(p, "DEF-foot.L").y - p.global_position.y)
			jab_atk_rf_max_y = maxf(jab_atk_rf_max_y, _bone_w(p, "DEF-foot.R").y - p.global_position.y)
		if e.hit_reaction_seq != jab_seq:
			jab_seq = e.hit_reaction_seq
			jab_react = e.hit_reaction_kind
		if jab_react != "" and e.state == FighterBase.State.STUNNED:
			if e.sd_rig != null and e.sd_rig.body_pivot != null and e.sd_rig._choreographer != null:
				jab_max_rot_x = maxf(jab_max_rot_x, maxf(absf(e.sd_rig.body_pivot.rotation.x), absf(e.sd_rig._choreographer.out_body_rot.x)))
				jab_min_hip_drop = minf(jab_min_hip_drop, e.sd_rig._choreographer._tgt_hips_y_offset)
		if jab_react != "" and e.state == FighterBase.State.IDLE and e.hit_reaction_kind == "":
			jab_recovered = true
		jab_peak_vy = maxf(jab_peak_vy, e.velocity.y)
		if e.state == FighterBase.State.DOWNED:
			jab_downed = true
	_assert(
		jab_react == "light" and jab_peak_vy <= 0.25 and not jab_downed and jab_max_rot_x <= 0.16 and jab_min_hip_drop >= -0.05 and jab_hand_max_y >= 0.78 and jab_hand_max_y <= 1.45 and jab_atk_lf_max_y <= 0.26 and jab_atk_rf_max_y <= 0.26 and jab_recovered,
		"Trial 6A (HIT-02): Jab full-window crisp light flinch + natural Mixamo jab fist + both feet planted",
		"react=%s vy=%.2f down=%s max_rot_x=%.2f min_drop=%.3f hand_y=%.2f lf=%.2f rf=%.2f rec=%s" % [
			jab_react, jab_peak_vy, str(jab_downed), jab_max_rot_x, jab_min_hip_drop, jab_hand_max_y, jab_atk_lf_max_y, jab_atk_rf_max_y, str(jab_recovered)
		]
	)

	# 6B-1) Body Hook motion contract (MOT-03 / HIT-02): planted feet, zero torso overlap, standing body_crumple + visible knee buckle!
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.40)
	var c3_react := ""
	var c3_spine_x := 0.0
	var c3_knee_bend := 0.0
	var c3_grounded := false
	var hook_rf_max_y := 0.0
	var hook_lf_max_y := 0.0
	var hook_min_clear := 99.0
	var c3_seq := e.hit_reaction_seq
	p._start_move(BODY_MORPH._make_move("c3_hook_qa", "UFC 바디 미들훅", 2.5, 0.092, 0.13, 0.22, 0.30, 0.0, 0.44, 2.02, Color.ORANGE_RED, {
		"motion_style": "body_hook_left", "emit_socket": "left_hand", "step_in_impulse": 4.9, "melee_reach": 2.02,
		"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
	}), "ground_c")
	for _f in 22:
		await _step(1)
		if p.state == FighterBase.State.ATTACK:
			hook_min_clear = minf(hook_min_clear, _torso_clearance_x(p, e))
			if p._attack_phase == "active":
				hook_lf_max_y = maxf(hook_lf_max_y, _bone_w(p, "DEF-foot.L").y - p.global_position.y)
				hook_rf_max_y = maxf(hook_rf_max_y, _bone_w(p, "DEF-foot.R").y - p.global_position.y)
		if e.hit_reaction_seq != c3_seq:
			c3_seq = e.hit_reaction_seq
			c3_react = e.hit_reaction_kind
			c3_grounded = e.is_grounded_for_hit_reaction()
		if c3_react == "body_crumple":
			if e.sd_rig != null and e.sd_rig._choreographer != null:
				c3_spine_x = maxf(c3_spine_x, e.sd_rig._choreographer._tgt_spine.x)
			c3_knee_bend = maxf(c3_knee_bend, maxf(_knee_bend_rad(e, "L"), _knee_bend_rad(e, "R")))
	_assert(
		c3_react == "body_crumple" and c3_grounded and c3_spine_x >= 0.45 and c3_knee_bend >= 0.55 and hook_rf_max_y <= 0.26 and hook_lf_max_y <= 0.26 and hook_min_clear >= 0.08,
		"Trial 6B-1 (HIT-02): Body Hook -> planted feet, 0 torso overlap, body_crumple + knee buckle",
		"react=%s flr=%s spine_x=%.2f knee_bend=%.2f lf=%.2f rf=%.2f clr=%.2f" % [
			c3_react, str(c3_grounded), c3_spine_x, c3_knee_bend, hook_lf_max_y, hook_rf_max_y, hook_min_clear
		]
	)

	# 6B-2) Abdominal Knee Strike motion contract (MOT-03 + P1-3): gut-height bent right knee + 0.34..0.64m non-overlapping clinch clearance + body_crumple!
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40)
	var knee_react := ""
	var knee_shin_bend := 0.0
	var knee_sock := ""
	var knee_contact_y := 0.0
	var knee_min_gut_gap := 99.0
	var knee_min_clear := 99.0
	var knee_vic_bend := 0.0
	var knee_seq := e.hit_reaction_seq
	p._start_move(BODY_MORPH._make_move("c3_knee_qa", "복부 회전 니킥", 2.0, 0.082, 0.12, 0.20, 0.30, 0.0, 0.44, 2.02, Color.CYAN, {
		"motion_style": "knee_strike", "emit_socket": "right_knee", "step_in_impulse": 5.6, "melee_reach": 2.02,
		"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
	}), "ground_c")
	for _f in 22:
		await _step(1)
		if p.state == FighterBase.State.ATTACK:
			if p._attack_phase in ["active", "recovery"]:
				knee_min_clear = minf(knee_min_clear, _torso_clearance_x(p, e))
			if p._attack_phase == "active":
				knee_sock = str(p._active_move.get("emit_socket", ""))
				if p.sd_rig != null and p.sd_rig._choreographer != null:
					knee_shin_bend = maxf(knee_shin_bend, p.sd_rig._choreographer._tgt_sn_r.x)
				var rk_w := _bone_w(p, "DEF-shin.R")
				var gut_w := _bone_w(e, "DEF-spine.001")
				var gap_x := absf(gut_w.x - rk_w.x)
				if gap_x < knee_min_gut_gap:
					knee_min_gut_gap = gap_x
					knee_contact_y = rk_w.y - p.global_position.y
		if e.hit_reaction_seq != knee_seq:
			knee_seq = e.hit_reaction_seq
			knee_react = e.hit_reaction_kind
		if knee_react == "body_crumple":
			knee_vic_bend = maxf(knee_vic_bend, maxf(_knee_bend_rad(e, "L"), _knee_bend_rad(e, "R")))
	_assert(
		knee_sock == "right_knee" and knee_shin_bend >= 1.45 and knee_react == "body_crumple" and knee_contact_y >= 0.66 and knee_contact_y <= 1.02 and knee_min_gut_gap <= 0.28 and knee_min_clear >= 0.34 and knee_min_clear <= 0.64 and knee_vic_bend >= 0.55,
		"Trial 6B-2 (MOT-03/P1-3): Abdominal Knee Strike -> gut contact + torso_clearance>=0.34m + body_crumple",
		"sock=%s shin_bend=%.2f react=%s rk_y=%.2f gut_dx=%.2f clr=%.3f vic_bend=%.2f" % [
			knee_sock, knee_shin_bend, knee_react, knee_contact_y, knee_min_gut_gap, knee_min_clear, knee_vic_bend
		]
	)

	# 6C) HIT-01 + Grounded Stagger Gate (100% Real End-to-End KEY_X Collision — ZERO receive_hit injection!):
	#   1) Airborne rising, mid-air apex (|vy|<=1.15), & falling victims hit by real KEY_X NEVER get a grounded reaction (air_hit!)
	#   2) Colosseum dais platform (y=1.40m) & stair (y=0.54m) victims ARE treated as grounded (ZERO y<=0.26 regression!)
	#   3) Grounded X1 kneel-stagger: standing body_crumple (spine fold + knee buckle), no knockdown, full recovery.
	#   d7be20d (Jungwon patch) changed two things this case used to encode:
	#   - 3-Body plays every kneel_stagger hit as a standing body_crumple (fighter_base.gd is_kneel_hit -> react_kind);
	#     the 1-knee "kneel" pose with its hip-drop / knee-on-floor silhouette no longer exists in 3-Body.
	#   - Balanced X1 windup went 0.096s -> 0.248s (body_morph_data x1 + strong-balanced clamp in _get_attack_timings),
	#     so a fixed "tap X then wait" no longer hits the victim at the intended point of its flight. The air cases now
	#     schedule the tap from the measured press->hit delay and the victim's measured free flight.
	# 0) Main floor grounded neutral target first: grounded stagger contract + calibrates X1's press->hit delay.
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45)
	var gnd_seq0 := e.hit_reaction_seq
	var gnd_ex0 := e.global_position.x
	var x1_delay := -1
	var gnd_react := ""
	var gnd_grounded := false
	var gnd_stagger := false
	var gnd_spine_x := 0.0
	var gnd_knee_bend := 0.0
	var gnd_downed := false
	var gnd_max_dx := 0.0
	var gnd_recovered := false
	_key(KEY_X, true)
	for i_g in 110:
		if i_g == 2:
			_key(KEY_X, false)
		await _step(1)
		if x1_delay < 0 and e.hit_reaction_seq != gnd_seq0:
			x1_delay = i_g + 1
			gnd_react = e.hit_reaction_kind
			gnd_grounded = e.is_grounded_for_hit_reaction()
			gnd_stagger = _is_kneel_stagger_hit(p, e, "x1")
		if x1_delay > 0:
			if e.hit_reaction_kind == "body_crumple":
				if e.sd_rig != null and e.sd_rig._choreographer != null:
					gnd_spine_x = maxf(gnd_spine_x, e.sd_rig._choreographer._tgt_spine.x)
				gnd_knee_bend = maxf(gnd_knee_bend, maxf(_knee_bend_rad(e, "L"), _knee_bend_rad(e, "R")))
			if e.state == FighterBase.State.DOWNED or e._pending_knockdown:
				gnd_downed = true
			gnd_max_dx = maxf(gnd_max_dx, absf(e.global_position.x - gnd_ex0))
			if e.state == FighterBase.State.IDLE and e.hit_reaction_kind == "":
				gnd_recovered = true
				break
	var air_delay := x1_delay if x1_delay > 0 else 20
	# 1a) Rising airborne target: hit while still climbing (vy between the 1.5 m/s "clearly rising" floor and the
	#     4.0 m/s launch threshold of receive_hit, and >= 0.80m up).
	var rise_track := await _victim_flight(p, e, 7.8)
	var rise_tick := -1
	for j in rise_track.size():
		if rise_track[j].x >= 0.80 and rise_track[j].y >= 1.5:
			rise_tick = j + 2
			break
	var rise := await _x1_vs_airborne(p, e, 7.8, rise_tick, air_delay)
	# 1b) Mid-air apex target (|vy| <= 1.15 so velocity alone cannot mask grounding!):
	var apex_track := await _victim_flight(p, e, 7.6)
	var apex_tick := -1
	var apex_best := 99.0
	for j in apex_track.size():
		if apex_track[j].x >= 0.45 and absf(apex_track[j].y) < apex_best:
			apex_best = absf(apex_track[j].y)
			apex_tick = j + 2
	var apex := await _x1_vs_airborne(p, e, 7.6, apex_tick, air_delay)
	# 1c) Falling airborne target (vy <= -1.8 while still >= 0.65m up):
	var fall_track := await _victim_flight(p, e, 8.2)
	var fall_tick := -1
	for j in fall_track.size():
		if fall_track[j].y <= -1.8 and fall_track[j].x >= 0.65:
			fall_tick = j + 2
			break
	var fall := await _x1_vs_airborne(p, e, 8.2, fall_tick, air_delay)
	# Elevated Colosseum Platform_1 (top y = 1.40m) victim MUST be treated as grounded (standing body_crumple)!
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45)
	p.global_position = Vector3(-12.15, 1.44, -1.0)
	e.global_position = Vector3(-10.70, 1.44, -1.0)
	p.velocity = Vector3.ZERO
	e.velocity = Vector3.ZERO
	await _step(6)
	var plat_y := e.global_position.y
	var plat_seq0 := e.hit_reaction_seq
	await _tap(KEY_X, 2)
	var plat_react := ""
	var plat_grounded := false
	for _fp in 34:
		await _step(1)
		if e.hit_reaction_seq != plat_seq0:
			plat_react = e.hit_reaction_kind
			plat_grounded = e.is_grounded_for_hit_reaction()
			break
	# Elevated Stair-Height Tier (y = 0.54m) victim MUST also be treated as grounded!
	var stair_body := StaticBody3D.new()
	var stair_col := CollisionShape3D.new()
	var stair_box := BoxShape3D.new()
	stair_box.size = Vector3(3.6, 0.54, 2.6)
	stair_col.shape = stair_box
	stair_body.position = Vector3(5.5, 0.27, 0.0)
	stair_body.add_child(stair_col)
	main.add_child(stair_body)
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.45)
	p.global_position = Vector3(4.80, 0.58, 0.0)
	e.global_position = Vector3(6.22, 0.58, 0.0)
	p.velocity = Vector3.ZERO
	e.velocity = Vector3.ZERO
	await _step(6)
	var stair_y := e.global_position.y
	var stair_seq0 := e.hit_reaction_seq
	await _tap(KEY_X, 2)
	var stair_react := ""
	var stair_grounded := false
	for _fs in 34:
		await _step(1)
		if e.hit_reaction_seq != stair_seq0:
			stair_react = e.hit_reaction_kind
			stair_grounded = e.is_grounded_for_hit_reaction()
			break
	stair_body.queue_free()
	_assert(
		str(rise["react"]) == "air_hit"
		and float(rise["y"]) >= 0.45
		and float(rise["vy"]) >= 1.15
		and str(apex["react"]) == "air_hit"
		and absf(float(apex["vy"])) <= 1.15
		and str(fall["react"]) == "air_hit"
		and float(fall["vy"]) <= -1.15
		and plat_y >= 1.35 and plat_react == "body_crumple" and plat_grounded
		and stair_y >= 0.30 and stair_react == "body_crumple" and stair_grounded
		and gnd_react == "body_crumple"
		and gnd_grounded
		and gnd_stagger
		and gnd_spine_x >= 0.45
		and gnd_knee_bend >= 0.55
		and not gnd_downed
		and gnd_max_dx <= 0.60
		and gnd_recovered,
		"Trial 6C (HIT-01 + Grounded Stagger Gate): Platform/Stair grounded crumple OK, Real-X1 Air(rise/apex/fall) -> air_hit, X1 kneel-stagger body_crumple + recover",
		"x1_delay=%d rise=%s(t=%d y=%.2f vy=%.2f) apex=%s(t=%d y=%.2f vy=%.2f) fall=%s(t=%d y=%.2f vy=%.2f) plat(y=%.2f,%s,gr=%s) stair(y=%.2f,%s,gr=%s) gnd=%s(gr=%s stagger=%s spine_x=%.2f knee=%.2f down=%s dx=%.2f rec=%s)" % [
			x1_delay, str(rise["react"]), int(rise["tick"]), float(rise["y"]), float(rise["vy"]),
			str(apex["react"]), int(apex["tick"]), float(apex["y"]), float(apex["vy"]),
			str(fall["react"]), int(fall["tick"]), float(fall["y"]), float(fall["vy"]),
			plat_y, plat_react, str(plat_grounded), stair_y, stair_react, str(stair_grounded),
			gnd_react, str(gnd_grounded), str(gnd_stagger), gnd_spine_x, gnd_knee_bend, str(gnd_downed), gnd_max_dx, str(gnd_recovered)
		]
	)

	# 6D) MOT-01, MOT-02 & Launcher Contact Regression on Bound Skeleton3D!
	# 1) Agile C3 (Roundhouse High Kick Finisher, emit_socket=right_foot): RIGHT foot kicks high (> left foot by >= 0.35m)
	#    Sampled by move id: since d7be20d's slower C chain (c1 windup 0.114s, chain cancel at windup+active+max(rec*0.22,0.065),
	#    c3 windup 0.204s) C3 goes active ~frame 54, outside the old fixed 3rd-tap window that now caught C2 (left-foot martelo).
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40)
	var c4_rf_y := 0.0
	var c4_lf_y := 0.0
	var c4_sock := ""
	var c4_seen_active := false
	for step_c3 in 3:
		await _tap(KEY_C, 2)
		for _f in (14 if step_c3 < 2 else 60):
			await _step(1)
			var in_c3_active := p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "c3" and p._attack_phase == "active"
			if in_c3_active:
				c4_seen_active = true
				c4_sock = str(p._active_move.get("emit_socket", ""))
				var ry := _bone_w(p, "DEF-foot.R").y - p.global_position.y
				var ly := _bone_w(p, "DEF-foot.L").y - p.global_position.y
				if ly > c4_lf_y:
					c4_lf_y = ly
					c4_rf_y = ry
			elif c4_seen_active:
				break
	_assert(
		c4_seen_active and c4_sock == "left_foot" and c4_lf_y > c4_rf_y + 0.35,
		"Trial 6D-1 (MOT-01): Agile C3 spinning back high kick left_foot",
		"c3(active=%s %s R=%.2f L=%.2f)" % [str(c4_seen_active), c4_sock, c4_rf_y, c4_lf_y]
	)
	# 2) Agile X1 (발목 스윕 킥 / mixamo_bencao_kick, emit_socket=left_foot): left_foot sweeps FAR FORWARD & LOWER than support foot!
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.45)
	var x1_hips_y0 := _bone_w(p, "DEF-hips").y - p.global_position.y
	var x1_hips_min_y := 99.0
	var x1_lf_peak_fwd := -99.0
	var x1_rf_at_peak_fwd := 0.0
	var x1_lf_y_at_peak := 99.0
	var x1_rf_y_at_peak := 0.0
	var x1_sock := ""
	await _tap(KEY_X, 2)
	for _f in 26:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and p._attack_phase == "active":
			x1_sock = str(p._active_move.get("emit_socket", ""))
			var hy := _bone_w(p, "DEF-hips").y - p.global_position.y
			x1_hips_min_y = minf(x1_hips_min_y, hy)
			var lfw := _bone_w(p, "DEF-foot.L")
			var rfw := _bone_w(p, "DEF-foot.R")
			var lf_fwd := lfw.x - p.global_position.x
			if lf_fwd > x1_lf_peak_fwd:
				x1_lf_peak_fwd = lf_fwd
				x1_rf_at_peak_fwd = rfw.x - p.global_position.x
				x1_lf_y_at_peak = lfw.y - p.global_position.y
				x1_rf_y_at_peak = rfw.y - p.global_position.y
	_assert(
		x1_sock == "left_foot"
		and x1_lf_peak_fwd >= 0.52
		and (x1_lf_peak_fwd - x1_rf_at_peak_fwd) >= 0.32
		and x1_lf_y_at_peak <= 0.22
		and x1_lf_y_at_peak < x1_rf_y_at_peak - 0.03,
		"Trial 6D-2 (MOT-02): Agile X1 forward left_foot low kick (mixamo_bencao_kick)",
		"x1(%s dHips=%.2f fwd=%.2f/%.2f y=%.2f<%.2f)" % [
			x1_sock, x1_hips_y0 - x1_hips_min_y, x1_lf_peak_fwd, x1_rf_at_peak_fwd, x1_lf_y_at_peak, x1_rf_y_at_peak
		]
	)
	# 3) Agile C1 -> X (sky_kick_launch): kicking foot meets victim chest/jaw (no 1m air-whiff, no 1.9m overhead, no plank lean!)
	#    Read on the frame the launch actually lands (hit_reaction_seq changes): the old "toe height at min |dx| to the chest"
	#    picked whichever frame the toe crossed the chest plane, not the contact frame.
	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.40)
	await _tap(KEY_C, 2)
	await _step(9)
	var cx_seq := e.hit_reaction_seq
	await _tap(KEY_X, 2)
	var cx_contact_foot_y := 0.0
	var cx_contact_gap_x := 99.0
	var cx_max_atk_lean := 0.0
	var cx_launched := false
	var cx_peak_foot_y := 0.0
	for _fcx in 40:
		await _step(1)
		var in_cx := p.state == FighterBase.State.ATTACK and p._attack_phase == "active" and str(p._active_move.get("motion_style", "")) == "sky_kick_launch"
		if in_cx:
			cx_max_atk_lean = maxf(cx_max_atk_lean, absf(p.sd_rig.body_pivot.rotation.x))
			cx_peak_foot_y = maxf(cx_peak_foot_y, _bone_w(p, "DEF-toe.R").y - p.global_position.y)
		if not cx_launched and e.hit_reaction_seq != cx_seq and e.hit_reaction_kind == "launch":
			cx_launched = true
			var ft_w := _bone_w(p, "DEF-toe.R")
			var ch_w := _bone_w(e, "DEF-spine.002")
			cx_contact_gap_x = absf(ch_w.x - ft_w.x)
			cx_contact_foot_y = ft_w.y - p.global_position.y
		if cx_launched and not in_cx and p._attack_phase != "active":
			break
	_assert(
		cx_launched and cx_contact_gap_x <= 0.34 and cx_contact_foot_y >= 1.00 and cx_contact_foot_y <= 1.68 and cx_max_atk_lean <= 0.22,
		"Trial 6D-3 (Launcher): Agile C+X sky kick launch lands with the toe at chest/jaw height",
		"cx(lnch=%s contact_dx=%.2f contact_toe_y=%.2f active_peak_toe_y=%.2f lean=%.2f)" % [
			str(cx_launched), cx_contact_gap_x, cx_contact_foot_y, cx_peak_foot_y, cx_max_atk_lean
		]
	)

	# 6E) HIT-03 & MOT-04 Regression: Full-Arc 0..1 Cumulative Launch Spin Check + Smooth Recovery!
	var ch = CHOREO_SCRIPT.new()
	var launch_peak_yaw := 0.0
	var launch_cum_yaw := 0.0
	var prev_l_yaw := 0.0
	for i_l in 41:
		var prog_l := float(i_l) / 40.0
		ch._eval_hit_reaction("launch", prog_l, Vector3(0.0, 0.0, -1.0), 1.0, float(i_l) * 0.016)
		var y_now: float = ch.out_body_rot.y
		launch_peak_yaw = maxf(launch_peak_yaw, absf(y_now))
		if i_l > 0:
			launch_cum_yaw += absf(y_now - prev_l_yaw)
		prev_l_yaw = y_now
	var rec_u_35: float = CHOREO_SCRIPT._recovery_snap_u(0.35)
	var jab_win: Vector4 = CHOREO_SCRIPT._get_mocap_timing_window("cmu/Jab")
	_assert(
		launch_peak_yaw <= 0.35 and launch_cum_yaw <= 0.65 and rec_u_35 >= 0.08 and jab_win.y <= 0.16 and jab_win.z >= 0.25,
		"Trial 6E (HIT-03/MOT-04): Full 0..1 launch cumulative yaw <=0.65rad (no 388-deg spin), smooth recovery & jab peak",
		"peak_yaw=%.2f cum_yaw=%.2f rec_u_35=%.2f jab_win=%s" % [launch_peak_yaw, launch_cum_yaw, rec_u_35, str(jab_win)]
	)

	# 6F) Restored Regression (Bound Skeleton3D): Heavy X1 ground slam upright hoist (NO -57 deg limbo!) + Frame-1 active snap!
	#   d7be20d (Jungwon Phase 5) re-mapped Heavy X1 from the procedural "savage_ground_slam" to the Mixamo clip
	#   "mixamo_heavy_slam"; savage_ground_slam is now only in BODY_MORPH.get_charge_move, which 3-Body never picks
	#   (JungwonComboProfile.is_jungwon() is always true). The old filter never matched, so this samples Heavy X1 by
	#   move id, with bone metrics only (the choreographer's procedural targets do not drive a Mixamo clip):
	#   striking hand (emit_socket) above the head during windup, torso never bent back past -0.35 rad,
	#   and the striking hand already coming down on the first active frame (the hit + hitstop freeze frame).
	await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_BARE, 1.55)
	var slam_sock := ""
	var slam_windup_seen := false
	var slam_windup_back_min := 99.0
	var slam_windup_hand_overhead := false
	var slam_windup_hand_peak_y := 0.0
	var slam_f1_captured := false
	var slam_f1_hand_y := 0.0
	var slam_f1_hand_drop := 0.0
	var slam_active_min_hand_y := 99.0
	var slam_seq0 := e.hit_reaction_seq
	var slam_hit_hand_y := -1.0
	await _tap(KEY_X, 2)
	for _fs2 in 44:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("id", "")) == "x1":
			slam_sock = str(p._active_move.get("emit_socket", "right_hand"))
			var hand_bone := "DEF-hand.L" if slam_sock == "left_hand" else "DEF-hand.R"
			var hand_y := _bone_w(p, hand_bone).y - p.global_position.y
			var hd_y := _bone_w(p, "DEF-head").y - p.global_position.y
			if p._attack_phase == "windup":
				slam_windup_seen = true
				slam_windup_back_min = minf(slam_windup_back_min, _torso_pitch(p))
				slam_windup_hand_peak_y = maxf(slam_windup_hand_peak_y, hand_y)
				if hand_y > hd_y:
					slam_windup_hand_overhead = true
			elif p._attack_phase == "active":
				if not slam_f1_captured:
					slam_f1_captured = true
					slam_f1_hand_y = hand_y
					slam_f1_hand_drop = slam_windup_hand_peak_y - hand_y
				slam_active_min_hand_y = minf(slam_active_min_hand_y, hand_y)
			if slam_hit_hand_y < 0.0 and e.hit_reaction_seq != slam_seq0:
				slam_hit_hand_y = hand_y
		elif slam_f1_captured:
			break
	_assert(
		slam_windup_seen and slam_windup_hand_overhead and slam_windup_back_min >= -0.35,
		"Trial 6F-1 (Restored Regression): Heavy X1 upright overhead hoist (striking hand over head, no limbo)",
		"sock=%s windup=%s overhead=%s peak_hand_y=%.2f windup_pitch_min=%.2f" % [
			slam_sock, str(slam_windup_seen), str(slam_windup_hand_overhead), slam_windup_hand_peak_y, slam_windup_back_min
		]
	)
	_assert(
		slam_f1_captured and slam_f1_hand_drop >= 0.45,
		"Trial 6F-2 (Restored Regression): Heavy X1 frame-1 crushing snap (striking hand >=0.45m down on the first active/hit frame)",
		"f1=%s f1_hand_y=%.2f f1_drop=%.2f hit_hand_y=%.2f active_min_hand_y=%.2f windup_peak=%.2f" % [
			str(slam_f1_captured), slam_f1_hand_y, slam_f1_hand_drop, slam_hit_hand_y, slam_active_min_hand_y, slam_windup_hand_peak_y
		]
	)

	# 6G) Restored Regression (Bound Skeleton3D): Sword Slash frame-1 >=65% snap-through (no mid-chamber freeze)!
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_SWORD, 1.55)
	var sw_windup_hand_z := 0.0
	var sw_f1_captured := false
	var sw_f1_ua_y := 0.0
	var sw_f1_spine_y := 0.0
	var sw_f1_hand_travel := 0.0
	var sw_windup_pos := Vector3.ZERO
	await _tap(KEY_C, 2)
	for _fsw in 20:
		await _step(1)
		if p.state == FighterBase.State.ATTACK and str(p._active_move.get("motion_style", "")) == "sword_slash_right":
			var sc_sw: CombatMotionChoreographer = p.sd_rig._choreographer
			var hw := _bone_w(p, "DEF-hand.R") - p.global_position
			if p._attack_phase == "windup":
				sw_windup_pos = hw
				sw_windup_hand_z = hw.z
			elif p._attack_phase == "active" and not sw_f1_captured:
				sw_f1_captured = true
				sw_f1_ua_y = sc_sw._tgt_ua_r.y
				sw_f1_spine_y = sc_sw._tgt_spine.y
				sw_f1_hand_travel = hw.distance_to(sw_windup_pos)
	_assert(
		sw_f1_captured and sw_f1_ua_y >= 1.25 and sw_f1_spine_y >= 0.55 and sw_f1_hand_travel >= 0.35,
		"Trial 6G (Restored Regression): Bound Sword Slash frame-1 >=65% snap-through across body",
		"ua_y=%.2f spine_y=%.2f hand_travel=%.2f windup_z=%.2f" % [sw_f1_ua_y, sw_f1_spine_y, sw_f1_hand_travel, sw_windup_hand_z]
	)

	# 6H) P1-1 & P2-1 Regression:
	#   1) Downed victim on Colosseum 1.40m stone platform NEVER gets hit by grounded D+X / X1 / D-Hold across vertical cliff (|dy| > 0.65m)!
	#   2) Same-floor flat OTG DOES connect cleanly, spawns ZERO C-grade CapsuleMesh pills, & wakes up upright on frame 1 of IDLE!
	#   3) GuardShield uses crisp anime hex ArrayMesh (ZERO C-grade SphereMesh soap bubble)!
	#   d7be20d added the strict 5-state OTG gate: receive_hit rejects every hit on a DOWNED target unless
	#   hit_state == DOWNED_OTG_PICKUP and _otg_window_timer > 0. A victim forged by setting state = DOWNED is OTG-immune,
	#   so the cliff case passed for the wrong reason and the flat OTG never landed. Both victims are now put down through
	#   the game's own landing transition (_enter_downed_state, which opens the pickup window), and the cliff victim's
	#   window is held open so only the vertical cliff gate can stop those attacks.
	#   Each attempt gets its own freshly downed victim: the state watchdog wakes any fighter that stays DOWNED for 3.0s
	#   (fighter_base.gd `state == State.DOWNED and _state_stuck_timer > 3.0`), and the slower Jungwon Heavy recoveries
	#   no longer fit all three attempts inside one down.
	#   The cliff victim now lies 0.35m inside the dais edge (x=7.75; Platform_1 spans x 7.4..15.4) instead of x=8.52.
	#   The attacker is stopped by the dais wall at x~6.49, and Jungwon Phase 4 cut Heavy's reach to 1:1 (d_x/x1 reach_len
	#   1.80m), so from x=8.52 (2.03m away) every attempt whiffed on range alone: with the vertical gate disabled
	#   (CLIFF_MELEE_MAX_DY check in _can_hit_target_vertically) the old setup still lost 0 HP, while at x=7.75 (1.26m) the
	#   ungated d_x and x1 land the OTG (8.4 / 7.8 dmg). The slack check below keeps the victim inside each move's reach.
	var cliff_live: Dictionary = {}
	var cliff_hp_lost := 0.0
	var cliff_otg_spent := false
	var cliff_stayed_down := true
	var cliff_dy := 99.0
	for cliff_try in 3:
		await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_BARE, 1.55)
		p.global_position = Vector3(5.95 if cliff_try == 0 else 6.42, 0.05, 0.0)
		e.global_position = Vector3(7.75, 1.44, 0.0)
		p.facing_dir = Vector3.RIGHT
		e.facing_dir = Vector3.LEFT
		p.velocity = Vector3.ZERO
		e.velocity = Vector3.ZERO
		await _step(6)
		_open_down_otg_window(p, e)
		var try_hp0 := e.hp
		cliff_dy = minf(cliff_dy, absf(e.global_position.y - p.global_position.y))
		if cliff_try == 0:
			# Attempt 1: Dash + X (Heavy d_x leaping slam against the vertical stone wall)
			_key(KEY_RIGHT, true)
			await _step_otg_open(p, e, 2, cliff_live)
			_key(KEY_RIGHT, false)
			await _step_otg_open(p, e, 2, cliff_live)
			_key(KEY_RIGHT, true)
			await _step_otg_open(p, e, 6, cliff_live)
			_key(KEY_X, true)
			await _step_otg_open(p, e, 2, cliff_live)
			_key(KEY_X, false)
			_key(KEY_RIGHT, false)
			await _step_otg_open(p, e, 50, cliff_live)
		elif cliff_try == 1:
			# Attempt 2: Standing X1 (Heavy ground slam)
			await _step_otg_open(p, e, 3, cliff_live)
			_key(KEY_X, true)
			await _step_otg_open(p, e, 2, cliff_live)
			_key(KEY_X, false)
			await _step_otg_open(p, e, 60, cliff_live)
		else:
			# Attempt 3: D-Hold Charge
			await _step_otg_open(p, e, 3, cliff_live)
			_key(KEY_X, true)
			await _step_otg_open(p, e, 34, cliff_live)
			_key(KEY_X, false)
			await _step_otg_open(p, e, 44, cliff_live)
		cliff_hp_lost += try_hp0 - e.hp
		cliff_otg_spent = cliff_otg_spent or e._down_otg_used
		cliff_stayed_down = cliff_stayed_down and e.state == FighterBase.State.DOWNED
	# d_x and x1 are otg_capable and the victim is inside their horizontal reach, so with the window held open only the
	# vertical cliff gate can have stopped them.
	var cliff_otg_blocked := (
		is_zero_approx(cliff_hp_lost) and not cliff_otg_spent and cliff_stayed_down and cliff_dy > 1.25
		and float(cliff_live.get("d_x", 99.0)) <= 0.0 and float(cliff_live.get("x1", 99.0)) <= 0.0
	)

	# Same-floor flat ground OTG + zero CapsuleMesh + upright frame-1 IDLE wakeup:
	# "Upright" = hips back inside the victim's own standing range. The fixed 0.86m floor dates from the pre-Tripo rig
	# (07b59fe); the merged tripo_v2 Balanced body bobs its hips 0.81..0.91m in Fighting_Idle, so 0.86 was mid-bob.
	await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_BARE, 1.50)
	var stand_hips_min := 99.0
	for _si in 120:
		await _step(1)
		stand_hips_min = minf(stand_hips_min, _bone_w(e, "DEF-hips").y - e.global_position.y)
	_open_down_otg_window(p, e)
	var flat_window_open := e.state == FighterBase.State.DOWNED and e.hit_state == FighterBase.HitState.DOWNED_OTG_PICKUP and e._otg_window_timer > 0.0
	await _step(3)
	var flat_otg_hp0 := e.hp
	await _tap(KEY_X, 2)
	var flat_otg_hit := false
	var saw_any_capsule := false
	var f1_idle_checked := false
	var f1_idle_rot_x := 99.0
	var f1_idle_rot_z := 99.0
	var f1_idle_hips_y := 0.0
	for _fo in 160:
		await _step(1)
		if _has_capsule_mesh_in_subtree(e) or _has_capsule_mesh_in_subtree(p):
			saw_any_capsule = true
		if e._down_otg_used and e.hp < flat_otg_hp0 - 0.5:
			flat_otg_hit = true
		if flat_otg_hit and not f1_idle_checked and e.state == FighterBase.State.IDLE and e.hit_reaction_kind == "":
			f1_idle_checked = true
			f1_idle_rot_x = absf(e.sd_rig.body_pivot.rotation.x)
			f1_idle_rot_z = absf(e.sd_rig.body_pivot.rotation.z)
			f1_idle_hips_y = _bone_w(e, "DEF-hips").y - e.global_position.y
			break
	var guard_crest_clean := (p.guard_shield != null and (p.guard_shield.mesh is ArrayMesh) and not (p.guard_shield.mesh is SphereMesh))
	_assert(
		cliff_otg_blocked and flat_window_open and flat_otg_hit and not saw_any_capsule and f1_idle_checked and f1_idle_rot_x <= 0.14 and f1_idle_rot_z <= 0.10 and f1_idle_hips_y >= stand_hips_min - 0.03 and guard_crest_clean,
		"Trial 6H (P1-1/P2-1): Cliff OTG blocked (dy>0.65m), flat OTG hits, 0 CapsuleMesh/SphereMesh, upright frame-1 IDLE",
		"cliff_blk=%s(dy=%.2f lost=%.1f spent=%s down=%s live_move_slack=%s) flat_open=%s flat_hit=%s cap=%s f1_idle=%s(rx=%.3f rz=%.3f hips_y=%.2f stand_min=%.2f) crest=%s" % [
			str(cliff_otg_blocked), cliff_dy, cliff_hp_lost, str(cliff_otg_spent), str(cliff_stayed_down), str(cliff_live), str(flat_window_open), str(flat_otg_hit), str(saw_any_capsule),
			str(f1_idle_checked), f1_idle_rot_x, f1_idle_rot_z, f1_idle_hips_y, stand_hips_min, str(guard_crest_clean)
		]
	)

	# ==========================================================================
	# TRIAL 7: MOBILE VIRTUAL TOUCH PAD LAYOUT (1280x720 + 844x390) & MULTI-TOUCH EXECUTION
	# ==========================================================================
	var pad: Control = main.hud.get_touch_pad()
	_assert(pad != null, "Trial 7A: MobileTouchPad mounted in GameHUD")
	main.hud.set_touch_pad_enabled(true)
	await _step(3)
	_assert(pad.visible and not main.hud._cmd_sheet_wrap.visible, "Trial 7B: Pad toggle ON hides desktop cheat-sheet cleanly")

	await _verify_pad_layout(pad, Vector2(1280.0, 720.0), "1280x720 Desktop")
	await _verify_pad_layout(pad, Vector2(844.0, 390.0), "844x390 Phone Landscape")
	# Restore standard 1280x720 for touch execution checks
	await _verify_pad_layout(pad, Vector2(1280.0, 720.0), "1280x720 Restore")

	var rects: Dictionary = pad.get_button_rects()
	var joy_c: Vector2 = (rects["joystick"] as Rect2).get_center()
	var joy_r: float = (rects["joystick"] as Rect2).size.x * 0.5
	var c_pos: Vector2 = (rects["c"] as Rect2).get_center()
	var x_pos: Vector2 = (rects["x"] as Rect2).get_center()
	var v_pos: Vector2 = (rects["v"] as Rect2).get_center()
	var g_pos: Vector2 = (rects["guard"] as Rect2).get_center()
	var zc_pos: Vector2 = (rects["zc"] as Rect2).get_center()
	var f_pos: Vector2 = (rects["grab"] as Rect2).get_center()

	# 7C) Simultaneous Multi-Touch: Finger 0 moves+auto-dashes right while Finger 1 taps C combo!
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.85)
	var x0 := p.global_position.x
	var hp_touch0 := e.hp
	var saw_touch_dash := false
	_touch(0, true, joy_c)
	_drag(0, joy_c + Vector2(joy_r * 0.96, 0.0)) # Outer ring auto-dash right!
	for _f in 10:
		await _step(1)
		if p.is_dashing:
			saw_touch_dash = true
	var moved_dx := p.global_position.x - x0
	# Keep Finger 0 holding Joystick while Finger 1 taps C twice!
	_touch(1, true, c_pos)
	await _step(2)
	_touch(1, false, c_pos)
	await _step(10)
	_touch(1, true, c_pos)
	await _step(2)
	_touch(1, false, c_pos)
	await _step(14)
	_touch(0, false, joy_c)
	_assert(
		moved_dx >= 0.45 and saw_touch_dash and (hp_touch0 - e.hp) > 1.0,
		"Trial 7C: Multi-Touch Joystick Auto-Dash + Simultaneous C Combo",
		"dx=%.2f dash=%s dmg=%.1f" % [moved_dx, str(saw_touch_dash), hp_touch0 - e.hp]
	)

	# 7D) Touch X Hold (D-Hold Charge) -> Release, V Jump, Guard Hold, Z+C Skill, F Grab
	await _reset_trial(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.50)
	var saw_charge := false
	var hp_chg0 := e.hp
	_touch(2, true, x_pos)
	for _f in 30:
		await _step(1)
		if p.state == FighterBase.State.CHARGING:
			saw_charge = true
	_touch(2, false, x_pos)
	await _step(20)
	var chg_dmg := hp_chg0 - e.hp
	_assert(saw_charge and chg_dmg > 2.0, "Trial 7D: Touch X Hold D-Charge & Release", "charge=%s dmg=%.1f" % [str(saw_charge), chg_dmg])

	await _reset_trial(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 2.20)
	_touch(3, true, v_pos)
	await _step(4)
	var jumped_touch := (not p.is_on_floor()) or p.velocity.y > 1.0
	_touch(3, false, v_pos)
	for _land in 90:
		await _step(1)
		if p.is_on_floor():
			break
	await _step(3)

	_touch(4, true, g_pos)
	await _step(4)
	var guarded_touch := (p.state == FighterBase.State.GUARD)
	var g_dbg := "st=%d flr=%s th=%s y=%.2f" % [int(p.state), str(p.is_on_floor()), str(p.touch_guard_held), p.global_position.y]
	_touch(4, false, g_pos)
	await _step(4)

	p.mp = p.max_mp
	_touch(5, true, zc_pos)
	await _step(4)
	var zc_fired := (p.state == FighterBase.State.ATTACK)
	_touch(5, false, zc_pos)
	await _step(22)

	await _reset_trial(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.WEAPON_BARE, 1.15)
	_touch(6, true, f_pos)
	await _step(4)
	var grab_blocked_3body := (p.state in [FighterBase.State.IDLE, FighterBase.State.MOVE])
	_touch(6, false, f_pos)
	await _step(4)

	p.apply_style(CharacterStyleData.StyleId.BRAWLER, true)
	p.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	p.reset_for_match(Vector3(-0.55, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(0.55, 0.05, 0.0), Vector3.LEFT)
	await _step(4)
	_touch(6, true, f_pos)
	await _step(4)
	var grab_fired_legacy := (p.state == FighterBase.State.THROW_WINDUP or p.state == FighterBase.State.GRAB_HOLD or p.state == FighterBase.State.ATTACK)
	_touch(6, false, f_pos)
	await _step(6)
	p.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
	_assert(
		jumped_touch and guarded_touch and zc_fired and grab_blocked_3body and grab_fired_legacy,
		"Trial 7E: Touch V-Jump, Guard, Z+C Skill functional + F-Grab blocked in 3-Body & active in Legacy",
		"v=%s g=%s(%s) zc=%s f3blk=%s fleg=%s" % [str(jumped_touch), str(guarded_touch), g_dbg, str(zc_fired), str(grab_blocked_3body), str(grab_fired_legacy)]
	)

	# 7F) Modal opens -> Touch Pad auto-hides & resets touches cleanly
	main.hud.show_lobby()
	await _step(3)
	var hidden_on_lobby := not pad.visible
	main.hud.close_all_modals()
	await _step(3)
	var restored_on_close := pad.visible
	main.hud.set_touch_pad_enabled(false)
	await _step(2)
	_assert(hidden_on_lobby and restored_on_close and not pad.visible, "Trial 7F: Touch Pad auto-hides on modals & toggles OFF cleanly")

	print("=== #17 COMBO TRIALS SUMMARY: PASSED=%d FAILED=%d ===" % [_passed, _failures.size()])
	if _failures.is_empty():
		print("VERIFY_SIGNATURE_COMBO_TRIALS_PASS")
		quit(0)
	else:
		for f in _failures:
			print("  FAIL: %s" % f)
		quit(1)
