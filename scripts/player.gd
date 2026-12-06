class_name PlayerFighter
extends FighterBase

signal net_input_packet(pkt: Dictionary)

const DOUBLE_TAP_WINDOW := 0.28
const XC_CHORD_DEBOUNCE := 0.042
const ZXC_CHORD_DEBOUNCE := 0.095
const XC_GUARD_GRACE := 0.08
const ZXC_PROMOTE_GRACE := 0.165
const GUEST_X_CHARGE_HOLD_SEC := 0.135
const NET_INPUT_INTERVAL := 0.030
const NET_IDLE_INPUT_INTERVAL := 0.050
const NET_ALOG_KEEP_MS := 340
const NET_ALOG_MAX_LEN := 4
const PRED_HISTORY_MAX := 72

var input_blocked: bool = false
var _was_input_blocked: bool = false

var _last_tap_action: String = ""
var _last_tap_timer: float = 0.0
var _double_tap_dash_active: bool = false
var _dash_grace_timer: float = 0.0
var _xc_pending_key: String = "" # "", "c", "x"
var _xc_pending_timer: float = 0.0
var _xc_pending_aim: bool = false
var _xc_pending_strong_released: bool = false
var _xc_chord_consumed: bool = false
var _recent_aim_tap_key: String = ""
var _recent_aim_tap_timer: float = 0.0
var _charge_started_via_input: bool = false
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_dash_held: bool = false
var touch_guard_held: bool = false
var _touch_strong_held: bool = false
var _net_queued_acts: Array[String] = []
var _net_send_accum: float = 0.0

# Online Joiner client-side prediction, reconciliation & packet-loss-resilient action log
var _bound_net: NetManager = null
var _net_in_seq: int = 0
var _net_act_seq: int = 0
var _net_recent_acts: Array[Dictionary] = []
var _pred_history: Array[Dictionary] = []
var _pred_recon_offset: Vector3 = Vector3.ZERO
var _pred_vel_y: float = 0.0
var _pred_state_lock_timer: float = 0.0
var _pred_air_lock_timer: float = 0.0
var _pred_attack_elapsed: float = 0.0
var _pred_attack_dur: float = 0.32
var _pred_combo_step: int = 0
var _pred_combo_kind: String = ""
var _pred_combo_reset_timer: float = 0.0
var _pred_is_finisher: bool = false
var _pred_prev_combo_kind: String = ""
var _pred_prev_combo_step: int = 0
var _pred_prev_is_finisher: bool = false
var _pred_last_was_cx: bool = false
var _pred_buffered_kind: String = ""
var _pred_queued_x_after_c: bool = false  # guest mirror of FighterBase._queued_x_after_c (fast C,C,X)
var _guest_x_hold_active: bool = false
var _guest_x_hold_elapsed: float = 0.0
var _guest_x_charge_sent: bool = false
var _pred_last_c_elapsed: float = 99.0
var _pred_c_neutral_elapsed: float = 99.0
var _pred_last_snap_seq: int = -1
var _last_rx_host_snap_ts: int = 0

func _ready() -> void:
	accessory_id = CharacterStyleData.AccessoryId.FLAME_GAUNTLET
	style_id = CharacterStyleData.get_mercenary_native_style(int(accessory_id)) as CharacterStyleData.StyleId
	super._ready()

func bind_net_manager(nm: NetManager) -> void:
	_bound_net = nm

func _resolve_net_manager() -> NetManager:
	if is_instance_valid(_bound_net):
		return _bound_net
	var p := get_parent()
	if p != null:
		var cand = p.get("net")
		if cand is NetManager and is_instance_valid(cand):
			_bound_net = cand
			return _bound_net
	return null

func _get_current_rtt_ms() -> int:
	var nm := _resolve_net_manager()
	if nm != null and nm.current_ping_ms >= 0:
		return nm.current_ping_ms
	return 100

func _get_viewed_enemy_host_ts() -> int:
	if is_instance_valid(opponent) and opponent.has_method("get_rendered_host_ts"):
		var rts := int(opponent.call("get_rendered_host_ts"))
		if rts > 0:
			return rts
	var p := get_parent()
	if p != null:
		for ch in p.get_children():
			if ch != self and ch is FighterBase and ch.has_method("get_rendered_host_ts"):
				var cts := int(ch.call("get_rendered_host_ts"))
				if cts > 0:
					return cts
	return _last_rx_host_snap_ts

func _clear_combat_timers() -> void:
	super._clear_combat_timers()
	_last_tap_action = ""
	_last_tap_timer = 0.0
	_double_tap_dash_active = false
	_dash_grace_timer = 0.0
	_xc_pending_key = ""
	_xc_pending_timer = 0.0
	_xc_pending_aim = false
	_xc_pending_strong_released = false
	_xc_chord_consumed = false
	_recent_aim_tap_key = ""
	_recent_aim_tap_timer = 0.0
	_charge_started_via_input = false
	_touch_strong_held = false
	_net_queued_acts.clear()
	_net_recent_acts.clear()
	_pred_history.clear()
	_pred_recon_offset = Vector3.ZERO
	_pred_vel_y = 0.0
	_pred_state_lock_timer = 0.0
	_pred_air_lock_timer = 0.0
	_pred_attack_elapsed = 0.0
	_pred_combo_step = 0
	_pred_combo_kind = ""
	_pred_combo_reset_timer = 0.0
	_pred_is_finisher = false
	_pred_prev_combo_kind = ""
	_pred_prev_combo_step = 0
	_pred_prev_is_finisher = false
	_pred_last_was_cx = false
	_pred_buffered_kind = ""
	_pred_queued_x_after_c = false
	_guest_x_hold_active = false
	_guest_x_hold_elapsed = 0.0
	_guest_x_charge_sent = false
	_pred_last_snap_seq = -1

func touch_release_all() -> void:
	touch_move_vec = Vector2.ZERO
	touch_dash_held = false
	touch_guard_held = false
	if _touch_strong_held:
		_touch_strong_held = false
		if net_client_puppet:
			if _guest_x_hold_active:
				var was_chg := _guest_x_charge_sent
				_guest_x_hold_active = false
				_guest_x_charge_sent = false
				if was_chg:
					if state == State.CHARGING:
						state = State.IDLE
					_start_client_predicted_attack("x_charge")
					_queue_net_act("x_rel")
				else:
					_queue_net_act("x")
		elif state == State.CHARGING:
			release_charge_strong()
	if state == State.GUARD and not _is_xc_chord_held():
		if net_client_puppet:
			_queue_net_act("guard_off")
			state = State.IDLE
			_pred_state_lock_timer = 0.0
		else:
			try_guard(false)

func touch_set_joystick(vec: Vector2, dash_active: bool) -> void:
	touch_move_vec = vec
	var prev_d := touch_dash_held
	touch_dash_held = dash_active and vec.length_squared() > 0.04
	if touch_dash_held and not prev_d and not is_dead_or_respawning and not input_blocked:
		_dash_grace_timer = DASH_RELEASE_GRACE
		if net_client_puppet:
			_start_client_predicted_dash()
			_queue_net_act("dash")
		else:
			start_dash()

func touch_set_dash(held: bool) -> void:
	var prev_d := touch_dash_held
	touch_dash_held = held
	if held and not prev_d and not is_dead_or_respawning and not input_blocked:
		_dash_grace_timer = DASH_RELEASE_GRACE
		if net_client_puppet:
			_start_client_predicted_dash()
			_queue_net_act("dash")
		else:
			start_dash()

func touch_press_weak() -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		if state == State.ATTACK and _is_client_grounded() and not _is_aim_held():
			if _pred_is_finisher:
				return
			_queue_net_act("c")
			if _pred_attack_elapsed >= _pred_min_chain_cancel_sec():
				_pred_buffered_kind = ""
				_start_client_predicted_attack("c")
			else:
				_pred_buffered_kind = "c"
				_pred_queued_x_after_c = false
		else:
			_start_client_predicted_attack("c")
			_queue_net_act("c")
	else:
		try_weak_attack()

func touch_set_strong(held: bool) -> void:
	if is_dead_or_respawning or input_blocked:
		_touch_strong_held = false
		_guest_x_hold_active = false
		_guest_x_charge_sent = false
		return
	if held:
		_touch_strong_held = true
		if net_client_puppet:
			var can_hold_chg := _is_client_grounded() and not _is_aim_held() and not (state in [State.DASH, State.BRAKE, State.ATTACK]) and not (_pred_combo_step >= 1 and _pred_combo_reset_timer > 0.0)
			if state == State.ATTACK and _is_client_grounded() and not _is_aim_held():
				if _pred_is_finisher:
					return
				_queue_net_act("x")
				if _pred_attack_elapsed >= _pred_min_chain_cancel_sec():
					_pred_buffered_kind = ""
					_start_client_predicted_attack("x")
				else:
					_pred_buffered_kind = "x"
				return
			_start_client_predicted_attack("aim_x" if _is_aim_held() else "x")
			if can_hold_chg and not _pred_last_was_cx:
				_guest_x_hold_active = true
				_guest_x_hold_elapsed = 0.0
				_guest_x_charge_sent = false
			else:
				_queue_net_act("aim_x" if _is_aim_held() else "x")
			return
		if _guard_counter_timer > 0.0 and _has_enough_mp(_get_guard_counter_cost()) and state in [State.GUARD, State.IDLE, State.MOVE]:
			try_strong_attack()
		elif can_start_charge_strong():
			_charge_started_via_input = false
			start_charge_strong()
		else:
			try_strong_attack()
	else:
		_touch_strong_held = false
		if net_client_puppet:
			if _guest_x_hold_active:
				var was_chg := _guest_x_charge_sent
				_guest_x_hold_active = false
				_guest_x_charge_sent = false
				if was_chg:
					if state == State.CHARGING:
						state = State.IDLE
					_start_client_predicted_attack("x_charge")
					_queue_net_act("x_rel")
				else:
					_queue_net_act("x")
			elif state == State.CHARGING:
				state = State.IDLE
				_start_client_predicted_attack("x_charge")
				_queue_net_act("x_rel")
			return
		if state == State.CHARGING:
			release_charge_strong()

func touch_press_jump() -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		_start_client_predicted_jump()
		_queue_net_act("jump")
	else:
		try_jump()

func touch_set_guard(held: bool) -> void:
	touch_guard_held = held
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		if held:
			_start_client_predicted_guard()
			_queue_net_act("guard_on")
		else:
			if state == State.GUARD:
				state = State.IDLE
				_pred_state_lock_timer = 0.0
			_queue_net_act("guard_off")
		return
	if held:
		if state == State.GUARD and _guard_counter_timer > 0.0:
			try_guard_counter()
		elif not _is_airborne_now() and state in [State.IDLE, State.MOVE, State.BRAKE]:
			try_guard(true)
	elif state == State.GUARD and not _is_xc_chord_held():
		try_guard(false)

func touch_press_grab() -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if body_morph_id != "":
		return
	if net_client_puppet:
		_start_client_predicted_attack("grab")
		_queue_net_act("grab")
	else:
		try_grab()

func touch_press_skill(slot: String) -> void:
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		if slot == "zc":
			_start_client_predicted_attack("aim_c")
			_queue_net_act("aim_c")
		elif slot == "zx":
			_start_client_predicted_attack("aim_x")
			_queue_net_act("aim_x")
		else:
			_start_client_predicted_attack("special")
			_queue_net_act("special")
		return
	# Mobile 1-tap skills: lock an enemy in front only, like keyboard Z (never turn around to one behind)
	var near_t := _find_enemy_in_direction(facing_dir, 12.0)
	if is_instance_valid(near_t):
		var to_n := near_t.global_position - global_position
		to_n.y = 0.0
		if to_n.length_squared() > 0.01:
			facing_dir = to_n.normalized()
			_update_visual_facing()
		_aim_locked_target = near_t
		aim_cursor_pos = near_t.global_position
		_aim_was_active = true
	match slot:
		"zc":
			try_aim_weak()
		"zx":
			try_aim_strong()
		_:
			try_special_skill()

func _is_xc_chord_held() -> bool:
	return Input.is_action_pressed("attack_weak") and Input.is_action_pressed("attack_strong")

func _is_aim_held() -> bool:
	return not input_blocked and Input.is_action_pressed("skill_special")

func _resolve_taunt_emote_id(slot_index: int) -> String:
	var p := get_parent()
	if p != null:
		var prog: Variant = p.get("progression")
		if prog != null and prog.has_method("get_equipped_taunt_emote"):
			return str(prog.call("get_equipped_taunt_emote", slot_index))
	return "emote_yawn_stretch" if slot_index == 1 else "emote_dust_shoulder"

func trigger_taunt_slot(slot_index: int) -> bool:
	if is_dead_or_respawning or input_blocked:
		return false
	var vp := get_viewport()
	if vp != null:
		var foc := vp.gui_get_focus_owner()
		if foc is LineEdit or foc is TextEdit:
			return false
	if _get_desired_move_vector().length_squared() > 0.01 or _is_xc_chord_held() or _is_aim_held():
		return false
	var grounded := _is_client_grounded() if net_client_puppet else is_on_floor()
	if not grounded or not (state in [State.IDLE, State.MOVE]):
		return false
	var eid := _resolve_taunt_emote_id(clampi(slot_index, 0, 1))
	return start_emote(eid, false, true)

func _pred_lock_window_sec() -> float:
	var rtt_s := float(_get_current_rtt_ms()) / 1000.0
	return clampf(rtt_s * 2.0 + 0.12, 0.22, 0.52)

func _start_client_predicted_dash() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning or state in [State.STUNNED, State.DOWNED, State.DEAD, State.WAKEUP_ROLL]:
		return
	if not _is_client_grounded() or _is_aim_held():
		return
	var mv := _get_desired_move_vector()
	if mv.length_squared() > 0.01:
		facing_dir = mv.normalized()
		_update_visual_facing()
	state = State.DASH
	_pred_state_lock_timer = _pred_lock_window_sec()

func _start_client_predicted_jump() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning or state in [State.STUNNED, State.DOWNED, State.DEAD, State.WAKEUP_ROLL, State.ATTACK]:
		return
	if not _is_client_grounded():
		return
	_pred_vel_y = BASE_JUMP * get_jump_mult()
	velocity.y = _pred_vel_y
	if state in [State.IDLE, State.GUARD, State.BRAKE]:
		state = State.MOVE
	_pred_air_lock_timer = maxf(0.55, _pred_lock_window_sec())
	_pred_state_lock_timer = maxf(_pred_state_lock_timer, 0.28)

func _start_client_predicted_guard() -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning or state in [State.STUNNED, State.DOWNED, State.DEAD, State.WAKEUP_ROLL]:
		return
	if not _is_client_grounded():
		return
	_active_move = {}
	_attack_phase = ""
	state = State.GUARD
	_pred_state_lock_timer = _pred_lock_window_sec()

func _pred_min_chain_cancel_sec() -> float:
	var t := _get_attack_timings()
	return t.x + t.y * 0.88

func _start_client_predicted_attack(kind: String) -> void:
	if active_emote_id != "" and not active_emote_is_victory:
		cancel_emote()
	if is_dead_or_respawning or state in [State.STUNNED, State.DOWNED, State.DEAD, State.WAKEUP_ROLL]:
		return
	if kind == "grab" and body_morph_id != "":
		return
	if state == State.ATTACK and _pred_is_finisher and kind in ["c", "x", "x_charge"]:
		return
	_pred_prev_combo_kind = _pred_combo_kind
	_pred_prev_combo_step = _pred_combo_step
	_pred_prev_is_finisher = _pred_is_finisher
	_pred_last_was_cx = false
	var mv := _get_desired_move_vector()
	if mv.length_squared() > 0.01 and not _is_aim_held():
		facing_dir = mv.normalized()
		_update_visual_facing()

	var preview_move: Dictionary = {}
	var grounded := _is_client_grounded()
	var dashing := (state == State.DASH or (state == State.MOVE and _is_dash_held()))
	if kind == "c":
		if not grounded:
			var air_c_raw: Variant = style_cfg.get("air_c", {})
			if air_c_raw is Dictionary and not (air_c_raw as Dictionary).is_empty():
				preview_move = (air_c_raw as Dictionary).duplicate(false)
			_pred_is_finisher = false
		elif dashing and style_cfg.has("d_c"):
			preview_move = (style_cfg["d_c"] as Dictionary).duplicate(false)
			_pred_combo_kind = ""
			_pred_combo_step = 0
			_pred_combo_reset_timer = 0.0
			_pred_is_finisher = false
		else:
			var c_chain := _get_c_combo_chain()
			if not c_chain.is_empty():
				var step_idx := clampi(_pred_combo_step if (_pred_combo_kind == "c" and _pred_combo_reset_timer > 0.0) else 0, 0, c_chain.size() - 1)
				if c_chain[step_idx] is Dictionary:
					preview_move = (c_chain[step_idx] as Dictionary).duplicate(false)
				var is_last_c := (step_idx >= c_chain.size() - 1) or bool(preview_move.get("chain_finisher", false))
				_pred_is_finisher = is_last_c
				if is_last_c:
					_pred_combo_kind = ""
					_pred_combo_step = 0
					_pred_combo_reset_timer = 0.0
				else:
					_pred_combo_kind = "c"
					_pred_combo_step = step_idx + 1
					_pred_combo_reset_timer = 0.55 if body_morph_id != "" else 0.92
					_pred_last_c_elapsed = 0.0
					_pred_c_neutral_elapsed = 0.0
	elif kind == "x" or kind == "x_charge":
		if kind == "x_charge" and grounded and body_morph_id != "":
			var chg_mv := JUNGWON_PROFILE.get_jungwon_charge_move(body_morph_id, body_weapon_id, false) if JUNGWON_PROFILE.is_jungwon(self) else BODY_MORPH.get_charge_move(body_morph_id, body_weapon_id)
			if not chg_mv.is_empty():
				preview_move = chg_mv.duplicate(false)
			_pred_is_finisher = true
			_pred_combo_kind = ""
			_pred_combo_step = 0
			_pred_combo_reset_timer = 0.0
		elif not grounded:
			var air_x_raw: Variant = style_cfg.get("air_x", {})
			if air_x_raw is Dictionary and not (air_x_raw as Dictionary).is_empty():
				preview_move = (air_x_raw as Dictionary).duplicate(false)
			_pred_is_finisher = true
		elif dashing and style_cfg.has("d_x"):
			preview_move = (style_cfg["d_x"] as Dictionary).duplicate(false)
			_pred_is_finisher = false
		else:
			var allowed_cx: Array = style_cfg.get("cx_allowed_steps", [1]) as Array
			var can_pred_cx := (
				_pred_combo_kind == "c"
				and _pred_combo_reset_timer > 0.0
				and (_pred_combo_step in allowed_cx)
				and (state == State.ATTACK or (_pred_c_neutral_elapsed <= 0.16 and _pred_last_c_elapsed <= 0.44))
			)
			if body_morph_id != "" and state == State.ATTACK and _pred_combo_kind == "c" and not (_pred_combo_step in allowed_cx):
				return
			if can_pred_cx and style_cfg.has("cx_branch"):
				preview_move = (style_cfg["cx_branch"] as Dictionary).duplicate(false)
				_pred_last_was_cx = true
				_pred_is_finisher = true
				_pred_combo_kind = ""
				_pred_combo_step = 0
				_pred_combo_reset_timer = 0.0
			else:
				var x_chain := _get_x_combo_chain()
				if not x_chain.is_empty():
					var idx_x := clampi(_pred_combo_step if (_pred_combo_kind == "x" and _pred_combo_reset_timer > 0.0) else 0, 0, x_chain.size() - 1)
					if x_chain[idx_x] is Dictionary:
						preview_move = (x_chain[idx_x] as Dictionary).duplicate(false)
					var is_last_x := (idx_x >= x_chain.size() - 1) or bool(preview_move.get("chain_finisher", false))
					_pred_is_finisher = is_last_x
					if is_last_x:
						_pred_combo_kind = ""
						_pred_combo_step = 0
						_pred_combo_reset_timer = 0.0
					else:
						_pred_combo_kind = "x"
						_pred_combo_step = idx_x + 1
						_pred_combo_reset_timer = 0.88
	elif kind in ["aim_c", "aim_x", "special"]:
		var sp_map: Dictionary = style_cfg.get("specials", {}) as Dictionary
		var sp_slot := "a_s" if kind == "aim_c" else ("a_b" if kind == "aim_x" else ("j_x" if not grounded else ("d_x" if dashing else "a_x")))
		if sp_map.has(sp_slot) and sp_map[sp_slot] is Dictionary:
			preview_move = (sp_map[sp_slot] as Dictionary).duplicate(false)
		_pred_is_finisher = false

	if preview_move.is_empty():
		preview_move = {"id": "pred_" + kind}
	preview_move = _restore_net_move_dict(
		str(preview_move.get("id", "pred_" + kind)),
		str(preview_move.get("motion_style", "")),
		str(preview_move.get("emit_socket", "")),
		str(preview_move.get("hit_zone", ""))
	)

	_clear_blade_trails()
	_puppet_swing_fx_done = false
	if sd_rig != null:
		sd_rig._prev_attack_id = ""
	_active_move = preview_move
	_attack_phase = "windup"
	_pred_attack_elapsed = 0.0
	var t := _get_attack_timings()
	_pred_attack_dur = clampf(t.x + t.y + t.z, 0.24, 1.25)
	state = State.ATTACK
	_pred_state_lock_timer = _pred_attack_dur + clampf(float(_get_current_rtt_ms()) / 1000.0 + 0.08, 0.10, 0.30)

func _prune_recent_acts(now_ms: int) -> void:
	while not _net_recent_acts.is_empty():
		var oldest: Dictionary = _net_recent_acts[0]
		if now_ms - int(oldest.get("cts", now_ms)) > NET_ALOG_KEEP_MS:
			_net_recent_acts.pop_front()
		else:
			break

func _queue_net_act(act_name: String) -> void:
	var now_ms := Time.get_ticks_msec()
	_prune_recent_acts(now_ms)
	_net_act_seq += 1
	var mv := _get_desired_move_vector()
	var act_facing := mv.normalized() if (mv.length_squared() > 0.01 and not _is_aim_held()) else facing_dir
	_net_recent_acts.append({
		"i": _net_act_seq,
		"a": act_name,
		"fx": snappedf(act_facing.x, 0.01),
		"fz": snappedf(act_facing.z, 0.01),
		"px": snappedf(global_position.x, 0.01),
		"pz": snappedf(global_position.z, 0.01),
		"vts": _get_viewed_enemy_host_ts(),
		"cts": now_ms,
	})
	while _net_recent_acts.size() > NET_ALOG_MAX_LEN:
		_net_recent_acts.pop_front()
	if _net_queued_acts.size() < 16:
		_net_queued_acts.append(act_name)
	_flush_net_input()

func _flush_net_input() -> void:
	var now_ms := Time.get_ticks_msec()
	_prune_recent_acts(now_ms)
	_net_in_seq += 1
	var mv := _get_desired_move_vector()
	var pkt := {
		"k": "in",
		"seq": _net_in_seq,
		"cts": now_ms,
		"rtt": _get_current_rtt_ms(),
		"mx": snappedf(mv.x, 0.02),
		"mz": snappedf(mv.z, 0.02),
		"fx": snappedf(facing_dir.x, 0.01),
		"fz": snappedf(facing_dir.z, 0.01),
		"dash": _is_dash_held(),
		"guard": _is_guard_held(),
		"aim": _is_aim_held(),
	}
	if not _net_queued_acts.is_empty():
		pkt["acts"] = _net_queued_acts.duplicate()
	if not _net_recent_acts.is_empty():
		pkt["alog"] = _net_recent_acts.duplicate(false)
	_net_queued_acts.clear()
	_net_send_accum = 0.0
	net_input_packet.emit(pkt)

func _is_client_grounded() -> bool:
	return (is_on_floor() or global_position.y <= 0.30 or _has_ground_below(0.45)) and _pred_vel_y <= 0.5

func _sample_pred_history(target_ms: int) -> Vector3:
	var n := _pred_history.size()
	if n == 0:
		return global_position
	var first_e: Dictionary = _pred_history[0]
	if target_ms <= int(first_e["ms"]):
		return first_e["pos"] as Vector3
	var last_e: Dictionary = _pred_history[n - 1]
	if target_ms >= int(last_e["ms"]):
		return last_e["pos"] as Vector3
	for i in range(n - 2, -1, -1):
		var e0: Dictionary = _pred_history[i]
		var e1: Dictionary = _pred_history[i + 1]
		var t0 := int(e0["ms"])
		var t1 := int(e1["ms"])
		if target_ms >= t0 and target_ms <= t1:
			var span := maxf(1.0, float(t1 - t0))
			var alpha := clampf(float(target_ms - t0) / span, 0.0, 1.0)
			return (e0["pos"] as Vector3).lerp(e1["pos"] as Vector3, alpha)
	return last_e["pos"] as Vector3

func _shift_pred_history(delta_vec: Vector3) -> void:
	for i in _pred_history.size():
		var e: Dictionary = _pred_history[i]
		e["pos"] = (e["pos"] as Vector3) + delta_vec

func apply_net_snapshot(d: Dictionary) -> void:
	if not net_client_puppet:
		super.apply_net_snapshot(d)
		return

	var snap_seq := int(d.get("_snap_seq", 0))
	if snap_seq > 0 and _pred_last_snap_seq > 0 and snap_seq <= _pred_last_snap_seq:
		return
	if snap_seq > 0:
		_pred_last_snap_seq = snap_seq

	var host_ts := int(d.get("_snap_ts", 0))
	if host_ts > _last_rx_host_snap_ts:
		_last_rx_host_snap_ts = host_ts

	var had_prev := _net_has_snap
	var was_dead := is_dead_or_respawning
	var keep_pos := global_position
	var keep_vy := velocity.y
	var keep_facing := facing_dir
	var keep_state := state
	var keep_phase := _attack_phase
	var keep_move := _active_move.duplicate(false)
	var keep_net_apg := _net_atk_prog
	var keep_net_ppg := _net_phase_prog
	var keep_swing_fx := _puppet_swing_fx_done
	if _pred_state_lock_timer > 0.0:
		# Suppress Host echo swing VFX while local prediction owns the active swing
		_puppet_swing_fx_done = true

	super.apply_net_snapshot(d)

	var host_state := state
	var need_spawn_snap := (not had_prev) and keep_pos.distance_to(_net_target_pos) > 2.5
	var auth_forced := (
		need_spawn_snap
		or (was_dead and not is_dead_or_respawning)
		or is_dead_or_respawning
		or (host_state in [State.STUNNED, State.DOWNED, State.DEAD, State.WAKEUP_ROLL])
	)
	if auth_forced:
		_pred_state_lock_timer = 0.0
		_pred_air_lock_timer = 0.0
		_pred_is_finisher = false
		_pred_combo_kind = ""
		_pred_combo_step = 0
		_pred_combo_reset_timer = 0.0
		_pred_last_was_cx = false
		_pred_buffered_kind = ""
		_pred_queued_x_after_c = false
		_guest_x_hold_active = false
		_guest_x_charge_sent = false
		_pred_vel_y = velocity.y
		_pred_recon_offset = Vector3.ZERO
		_pred_history.clear()
		if not had_prev or (was_dead and not is_dead_or_respawning) or keep_pos.distance_to(_net_target_pos) > 4.2:
			global_position = _net_target_pos
		else:
			global_position = keep_pos.lerp(_net_target_pos, 0.55)
		return

	# Keep local predicted position & orientation instead of snapping backward toward RTT-old Host snapshot!
	global_position = keep_pos
	velocity.y = keep_vy
	facing_dir = keep_facing

	if _pred_state_lock_timer > 0.0:
		# Local prediction owns state/move/phase through full swing + RTT echo window so Host's delayed c1/IDLE never wipes c2/cx_branch!
		state = keep_state
		_attack_phase = keep_phase
		_active_move = keep_move
		_net_atk_prog = keep_net_apg
		_net_phase_prog = keep_net_ppg
		_puppet_swing_fx_done = keep_swing_fx

	# Compare Host's authoritative position against our own predicted position AT THE ACKED CLIENT TIMESTAMP!
	var ack_ms := int(d.get("ack", 0))
	var check_pos := keep_pos
	if ack_ms > 0 and not _pred_history.is_empty():
		check_pos = _sample_pred_history(ack_ms)
	elif not _pred_history.is_empty():
		var est_echo_ms := clampi(_get_current_rtt_ms() * 2, 50, 440)
		check_pos = _sample_pred_history(Time.get_ticks_msec() - est_echo_ms)

	var err := _net_target_pos - check_pos
	if _pred_air_lock_timer > 0.0:
		err.y = 0.0

	var err_len := err.length()
	var actively_moving := _get_desired_move_vector().length_squared() > 0.01
	var jitter_deadband := 0.68 if actively_moving else 0.06
	if err_len > 6.0:
		global_position = _net_target_pos
		_pred_recon_offset = Vector3.ZERO
		_pred_history.clear()
	elif err_len > jitter_deadband:
		var excess := err.normalized() * (err_len - jitter_deadband)
		_pred_recon_offset = _pred_recon_offset.lerp(excess, 0.45)
	else:
		_pred_recon_offset = _pred_recon_offset.move_toward(Vector3.ZERO, 0.04)

func _flush_xc_pending(was_released: bool = false) -> void:
	if _xc_pending_key == "":
		return
	var key := _xc_pending_key
	var use_aim := _xc_pending_aim or _is_aim_held()
	var strong_rel := _xc_pending_strong_released or was_released
	_xc_pending_key = ""
	_xc_pending_timer = 0.0
	_xc_pending_aim = false
	_xc_pending_strong_released = false
	if is_dead_or_respawning or input_blocked:
		return
	if net_client_puppet:
		if key == "c":
			_queue_net_act("aim_c" if use_aim else "c")
		elif key == "x":
			if use_aim:
				_queue_net_act("aim_x")
			elif strong_rel or not _is_client_grounded() or state in [State.DASH, State.BRAKE] or _pred_last_was_cx or (_pred_prev_combo_step >= 1 and _pred_combo_reset_timer > 0.0):
				_queue_net_act("x")
			else:
				_guest_x_hold_active = true
				_guest_x_hold_elapsed = XC_CHORD_DEBOUNCE
				_guest_x_charge_sent = false
		return
	if key == "c":
		if use_aim and _has_ground_below(0.38):
			_recent_aim_tap_key = "c"
			_recent_aim_tap_timer = ZXC_PROMOTE_GRACE
			try_aim_weak()
		else:
			try_weak_attack()
	elif key == "x":
		if state == State.CHARGING and not strong_rel:
			return
		if use_aim and _has_ground_below(0.38):
			_recent_aim_tap_key = "x"
			_recent_aim_tap_timer = ZXC_PROMOTE_GRACE
			try_aim_strong()
		elif _guard_counter_timer > 0.0 and _has_enough_mp(_get_guard_counter_cost()) and state in [State.GUARD, State.IDLE, State.MOVE]:
			try_strong_attack()
		elif not strong_rel and can_start_charge_strong():
			_charge_started_via_input = true
			start_charge_strong()
		else:
			try_strong_attack()

func _try_promote_aim_attack_to_zxc(pressed_key: String) -> bool:
	if net_client_puppet or not _is_aim_held():
		return false
	var complement_key := "x" if pressed_key == "c" else "c"
	var from_recent_tap: bool = (_recent_aim_tap_key == complement_key and _recent_aim_tap_timer > 0.0)
	var cur_slot := str(_active_move.get("slot", ""))
	var is_aim_starter: bool = (
		state == State.ATTACK
		and _attack_elapsed <= ZXC_PROMOTE_GRACE
		and (
			(pressed_key == "c" and (cur_slot == "a_b" or _special_mode.contains("_zx_") or _special_mode.begins_with("mypage_zx_")))
			or (pressed_key == "x" and (cur_slot == "a_s" or _special_mode in ["morph_agile_sand_kick", "morph_bal_duck_hook", "morph_heavy_hand_clap"] or _special_mode.begins_with("mypage_zc_")))
		)
	)
	if not is_aim_starter and not from_recent_tap:
		return false
	_xc_pending_key = ""
	_xc_pending_timer = 0.0
	_xc_pending_aim = false
	_xc_pending_strong_released = false
	_recent_aim_tap_key = ""
	_recent_aim_tap_timer = 0.0
	if state == State.ATTACK and _attack_elapsed <= ZXC_PROMOTE_GRACE:
		refund_recent_skew_mp()
		_active_move = {}
		_special_mode = ""
		_buffered_input = ""
		_combo_step = 0
		_combo_kind = ""
		state = State.AIMING if is_on_floor() else State.IDLE
	try_special_skill(true, "a_x")
	return true

func _trigger_xc_chord() -> void:
	_xc_chord_consumed = true
	_xc_pending_key = ""
	_xc_pending_timer = 0.0
	_xc_pending_aim = false
	_xc_pending_strong_released = false
	_recent_aim_tap_key = ""
	_recent_aim_tap_timer = 0.0
	if net_client_puppet:
		_pred_combo_kind = _pred_prev_combo_kind
		_pred_combo_step = _pred_prev_combo_step
		_pred_is_finisher = _pred_prev_is_finisher
		_pred_last_was_cx = false
		_pred_buffered_kind = ""
		_pred_queued_x_after_c = false
		_guest_x_hold_active = false
		_guest_x_charge_sent = false
		if _is_aim_held() or not _is_client_grounded() or state in [State.DASH, State.BRAKE]:
			_start_client_predicted_attack("special")
			_queue_net_act("special")
		else:
			_start_client_predicted_guard()
			_queue_net_act("guard_on")
		return
	if _is_aim_held():
		if state == State.ATTACK and _attack_elapsed <= ZXC_PROMOTE_GRACE:
			refund_recent_skew_mp()
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			_combo_step = 0
			_combo_kind = ""
			state = State.AIMING if is_on_floor() else State.IDLE
		try_special_skill(true, "a_x")
		return
	elif _is_airborne_now() or _recent_jump_timer > 0.0 or velocity.y > 1.5:
		if state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE:
			refund_recent_skew_mp()
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			_combo_step = 0
			_combo_kind = ""
			state = State.MOVE
		try_special_skill()
		return
	elif state in [State.DASH, State.BRAKE]:
		try_special_skill()
		return
	elif _is_dash_held() and not _is_airborne_now():
		if state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE and _special_mode == "dash_attack":
			refund_recent_skew_mp()
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			_combo_step = 0
			_combo_kind = ""
			state = State.DASH
		try_special_skill()
		return
	elif state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE and _special_mode == "dash_attack":
		refund_recent_skew_mp()
		_active_move = {}
		_special_mode = ""
		_buffered_input = ""
		_combo_step = 0
		_combo_kind = ""
		state = State.DASH
		try_special_skill()
		return
	else:
		if state == State.CHARGING and _charge_elapsed <= XC_GUARD_GRACE:
			state = State.IDLE
			try_guard(true)
			return
		elif state == State.ATTACK and _attack_elapsed <= XC_GUARD_GRACE:
			_active_move = {}
			_special_mode = ""
			_buffered_input = ""
			if _combo_step > 0:
				_combo_step = 0
				_combo_kind = ""
			state = State.IDLE
			try_guard(true)
			return
		elif state == State.ATTACK:
			# Mid-combo fast C+X overlap: never swallow the input into thin air! Route to C->X branch/combo cleanly.
			try_strong_attack()
			return
		elif state in [State.IDLE, State.MOVE]:
			try_guard(true)
			return

func _unhandled_input(event: InputEvent) -> void:
	if is_dead_or_respawning or input_blocked:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_G:
			if trigger_taunt_slot(0):
				return
		elif event.keycode == KEY_T:
			if trigger_taunt_slot(1):
				return

	# Double-tap any movement key (within 0.28s) to start classic GetAmped Dash (disabled while aiming!)
	if not _is_aim_held():
		for move_act in ["move_left", "move_right", "move_up", "move_down"]:
			if event.is_action_pressed(move_act, false):
				if _last_tap_action == move_act and _last_tap_timer > 0.0:
					_double_tap_dash_active = true
					_dash_grace_timer = DASH_RELEASE_GRACE
					_last_tap_timer = 0.0
					if net_client_puppet:
						_start_client_predicted_dash()
						_queue_net_act("dash")
					else:
						start_dash()
				else:
					_last_tap_action = move_act
					_last_tap_timer = DOUBLE_TAP_WINDOW
				break

	if event.is_action_pressed("dash", false):
		_dash_grace_timer = DASH_RELEASE_GRACE
		if net_client_puppet:
			_start_client_predicted_dash()
			_queue_net_act("dash")
		else:
			start_dash()

	# Z Aiming press / release (holding Z enters stationary aiming cursor mode; late-Z <= 0.055s promotes c1/x1 -> ZC/ZX!)
	if event.is_action_pressed("skill_special", false):
		if _is_xc_chord_held() or _xc_pending_key != "":
			if _is_xc_chord_held():
				_xc_pending_aim = true
				_trigger_xc_chord()
			else:
				_xc_pending_aim = true
		elif not net_client_puppet and state == State.ATTACK and _attack_elapsed <= 0.055 and _special_mode == "" and _has_ground_below(0.38):
			var late_id := str(_active_move.get("id", ""))
			if late_id in ["c1", "x1"]:
				_active_move = {}
				_special_mode = ""
				_buffered_input = ""
				_combo_step = 0
				_combo_kind = ""
				state = State.AIMING
				if late_id == "c1":
					try_aim_weak()
				else:
					try_aim_strong()
		elif not net_client_puppet and state == State.GUARD and _guard_counter_timer > 0.0:
			try_guard_counter()
		return
	elif event.is_action_released("skill_special"):
		return

	# Classic GetAmped X+C simultaneous chord (catches physical simultaneous press OR 1..2 frame skew via debounce!)
	if (event.is_action_pressed("attack_weak", false) or event.is_action_pressed("attack_strong", false)) and _is_xc_chord_held():
		if not _xc_chord_consumed:
			_trigger_xc_chord()
		return
	if event.is_action_released("attack_weak") or event.is_action_released("attack_strong"):
		_xc_chord_consumed = false

	if net_client_puppet:
		if event.is_action_pressed("jump", false):
			_start_client_predicted_jump()
			# Z+V is a plain jump, same as the local path below (Jungwon Phase 5 removed the Z+V aqua launch).
			_queue_net_act("jump")
		elif event.is_action_pressed("grab"):
			if body_morph_id == "":
				_start_client_predicted_attack("grab")
				_queue_net_act("grab")
		elif event.is_action_pressed("attack_weak"):
			if _xc_pending_key == "x":
				_trigger_xc_chord()
			elif state == State.ATTACK and _is_client_grounded() and not _is_aim_held() and _pred_attack_elapsed > XC_GUARD_GRACE:
				if _pred_is_finisher:
					return
				_xc_pending_key = ""
				_xc_pending_timer = 0.0
				_queue_net_act("c")
				if _pred_attack_elapsed >= _pred_min_chain_cancel_sec():
					_pred_buffered_kind = ""
					_start_client_predicted_attack("c")
				else:
					_pred_buffered_kind = "c"
					_pred_queued_x_after_c = false
			else:
				if _xc_pending_key == "c":
					_flush_xc_pending(false)
				# Start visual windup immediately on Frame 1 for 0ms local feel; X within 32ms cancels cleanly into Guard/Special!
				_start_client_predicted_attack("aim_c" if _is_aim_held() else "c")
				_xc_pending_key = "c"
				_xc_pending_timer = XC_CHORD_DEBOUNCE
				_xc_pending_aim = _is_aim_held()
				_xc_pending_strong_released = false
		elif event.is_action_released("attack_weak"):
			if _xc_pending_key == "c":
				_flush_xc_pending(true)
			elif state == State.GUARD and not _is_xc_chord_held() and not touch_guard_held:
				state = State.IDLE
				_pred_state_lock_timer = 0.0
				_queue_net_act("guard_off")
		elif event.is_action_pressed("attack_strong"):
			if _xc_pending_key == "c":
				_trigger_xc_chord()
			elif state == State.ATTACK and _is_client_grounded() and not _is_aim_held() and _pred_attack_elapsed > XC_GUARD_GRACE:
				if _pred_is_finisher:
					return
				if body_morph_id != "" and _pred_combo_kind == "c":
					var allowed_u: Array = style_cfg.get("cx_allowed_steps", [1]) as Array
					if not (_pred_combo_step in allowed_u):
						# Fast C,C,X: the 2nd C is still buffered, so judge against it (step + 1). Send X to the Host
						# (its try_strong_attack queues it behind that C) and replay it locally once the C starts.
						if _pred_buffered_kind == "c" and ((_pred_combo_step + 1) in allowed_u):
							_xc_pending_key = ""
							_xc_pending_timer = 0.0
							_queue_net_act("x")
							_pred_queued_x_after_c = true
						return
				_xc_pending_key = ""
				_xc_pending_timer = 0.0
				_queue_net_act("x")
				if _pred_attack_elapsed >= _pred_min_chain_cancel_sec():
					_pred_buffered_kind = ""
					_start_client_predicted_attack("x")
				else:
					_pred_buffered_kind = "x"
			else:
				if _xc_pending_key == "x":
					_flush_xc_pending(false)
				_start_client_predicted_attack("aim_x" if _is_aim_held() else "x")
				_xc_pending_key = "x"
				_xc_pending_timer = XC_CHORD_DEBOUNCE
				_xc_pending_aim = _is_aim_held()
				_xc_pending_strong_released = false
		elif event.is_action_released("attack_strong"):
			if _xc_pending_key == "x":
				_xc_pending_strong_released = true
				_flush_xc_pending(true)
			elif _guest_x_hold_active:
				var was_chg := _guest_x_charge_sent
				_guest_x_hold_active = false
				_guest_x_charge_sent = false
				if was_chg:
					if state == State.CHARGING:
						state = State.IDLE
					_start_client_predicted_attack("x_charge")
					_queue_net_act("x_rel")
				else:
					_queue_net_act("x")
			elif state == State.GUARD and not _is_xc_chord_held() and not touch_guard_held:
				state = State.IDLE
				_pred_state_lock_timer = 0.0
				_queue_net_act("guard_off")
			elif state == State.CHARGING:
				state = State.IDLE
				_start_client_predicted_attack("x_charge")
				_queue_net_act("x_rel")
		elif (InputMap.has_action("ultimate_skill") and event.is_action_pressed("ultimate_skill", false)) or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_E or event.physical_keycode == KEY_E)):
			_start_client_predicted_attack("special")
			_queue_net_act("special")
		elif event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_Q or event.physical_keycode == KEY_Q):
			if body_morph_id != "":
				_start_client_predicted_attack("special")
				_queue_net_act("special")
			else:
				_queue_net_act("awaken")
		return

	if (InputMap.has_action("ultimate_skill") and event.is_action_pressed("ultimate_skill", false)) or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_E or event.physical_keycode == KEY_E)):
		try_ultimate_special()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_Q or event.physical_keycode == KEY_Q):
		if not try_activate_awakening() and body_morph_id != "":
			try_ultimate_special()
		return
	if event.is_action_pressed("jump", false):
		try_jump()
	elif event.is_action_pressed("grab"):
		try_grab()
	elif event.is_action_pressed("attack_weak"):
		if _try_promote_aim_attack_to_zxc("c"):
			return
		if state == State.ATTACK and not _is_airborne_now() and not _is_aim_held() and not _is_dash_held() and _recent_jump_timer <= 0.0 and _attack_elapsed > XC_GUARD_GRACE:
			_xc_pending_key = ""
			_xc_pending_timer = 0.0
			try_weak_attack()
		elif _xc_pending_key == "x":
			_trigger_xc_chord()
		elif state == State.CHARGING and _charge_elapsed <= XC_GUARD_GRACE and Input.is_action_pressed("attack_strong"):
			_trigger_xc_chord()
		else:
			if _xc_pending_key == "c":
				_flush_xc_pending(false)
			_xc_pending_key = "c"
			_xc_pending_timer = ZXC_CHORD_DEBOUNCE if _is_aim_held() else XC_CHORD_DEBOUNCE
			_xc_pending_aim = _is_aim_held()
			_xc_pending_strong_released = false
	elif event.is_action_released("attack_weak"):
		if _xc_pending_key == "c":
			if not _is_aim_held():
				_flush_xc_pending(true)
			else:
				_xc_pending_timer = minf(_xc_pending_timer, 0.055)
	elif event.is_action_pressed("attack_strong"):
		if _try_promote_aim_attack_to_zxc("x"):
			return
		if state == State.ATTACK and not _is_airborne_now() and not _is_aim_held() and not _is_dash_held() and _recent_jump_timer <= 0.0 and _attack_elapsed > XC_GUARD_GRACE:
			_xc_pending_key = ""
			_xc_pending_timer = 0.0
			try_strong_attack()
		elif _xc_pending_key == "c":
			_trigger_xc_chord()
		else:
			if _xc_pending_key == "x":
				_flush_xc_pending(false)
			_xc_pending_key = "x"
			_xc_pending_timer = ZXC_CHORD_DEBOUNCE if _is_aim_held() else XC_CHORD_DEBOUNCE
			_xc_pending_aim = _is_aim_held()
			_xc_pending_strong_released = false
	elif event.is_action_released("attack_strong"):
		if _xc_pending_key == "x":
			_xc_pending_strong_released = true
			if not _is_aim_held():
				_flush_xc_pending(true)
			else:
				_xc_pending_timer = minf(_xc_pending_timer, 0.055)
		elif state == State.CHARGING:
			_charge_started_via_input = false
			release_charge_strong()

func _process_online_joiner_prediction(delta: float) -> void:
	if _net_ignore_bw_timer > 0.0:
		_net_ignore_bw_timer = maxf(0.0, _net_ignore_bw_timer - delta)
	if _pred_state_lock_timer > 0.0:
		_pred_state_lock_timer = maxf(0.0, _pred_state_lock_timer - delta)
	if _pred_air_lock_timer > 0.0:
		_pred_air_lock_timer = maxf(0.0, _pred_air_lock_timer - delta)
	if _pred_combo_reset_timer > 0.0:
		_pred_combo_reset_timer = maxf(0.0, _pred_combo_reset_timer - delta)
		if _pred_combo_reset_timer <= 0.0:
			_pred_combo_kind = ""
			_pred_combo_step = 0
	_pred_last_c_elapsed = minf(_pred_last_c_elapsed + delta, 99.0)
	if state != State.ATTACK:
		_pred_c_neutral_elapsed = minf(_pred_c_neutral_elapsed + delta, 99.0)

	var in_hit_lock := is_dead_or_respawning or (state in [State.STUNNED, State.DOWNED, State.DEAD, State.WAKEUP_ROLL])
	var pred_mv := Vector3.ZERO if in_hit_lock else _get_desired_move_vector()
	var is_moving := pred_mv.length_squared() > 0.01
	if active_emote_id != "" and not active_emote_is_victory and (in_hit_lock or is_moving or _is_guard_held() or _is_dash_held() or _is_aim_held()):
		cancel_emote()

	var anim_atk_prog := 0.0
	var anim_phase_prog := 0.0
	if not in_hit_lock:
		if state == State.ATTACK:
			if _pred_state_lock_timer > 0.0:
				_pred_attack_elapsed += delta
				var t := _get_attack_timings()
				var wind_t: float = t.x
				var act_t: float = t.y
				var rec_t: float = t.z
				var tot_t: float = maxf(wind_t + act_t + rec_t, 0.05)
				anim_atk_prog = clampf(_pred_attack_elapsed / tot_t, 0.0, 1.0)
				if _pred_attack_elapsed < wind_t:
					_attack_phase = "windup"
					anim_phase_prog = clampf(_pred_attack_elapsed / maxf(wind_t, 0.01), 0.0, 1.0)
				elif _pred_attack_elapsed < wind_t + act_t:
					_attack_phase = "active"
					anim_phase_prog = clampf((_pred_attack_elapsed - wind_t) / maxf(act_t, 0.01), 0.0, 1.0)
					if not _puppet_swing_fx_done and not (_guest_x_hold_active and not _guest_x_charge_sent):
						_spawn_puppet_attack_swing_fx()
				else:
					_attack_phase = "recovery"
					anim_phase_prog = clampf((_pred_attack_elapsed - wind_t - act_t) / maxf(rec_t, 0.01), 0.0, 1.0)
					if not _puppet_swing_fx_done and not (_guest_x_hold_active and not _guest_x_charge_sent):
						_spawn_puppet_attack_swing_fx()
				if _pred_buffered_kind != "" and _pred_attack_elapsed >= _pred_min_chain_cancel_sec():
					var bk := _pred_buffered_kind
					var carry_x_pred := (_pred_queued_x_after_c and bk == "c")
					_pred_buffered_kind = ""
					_pred_queued_x_after_c = false
					_start_client_predicted_attack(bk)
					if carry_x_pred and state == State.ATTACK and _pred_combo_kind == "c" and (_pred_combo_step in (style_cfg.get("cx_allowed_steps", [1]) as Array)):
						_pred_buffered_kind = "x"
				elif _pred_attack_elapsed >= _pred_attack_dur:
					state = State.MOVE if is_moving else State.IDLE
					_attack_phase = ""
					_active_move = {}
					_pred_is_finisher = false
					_pred_buffered_kind = ""
					_pred_queued_x_after_c = false
					_puppet_swing_fx_done = false
					anim_atk_prog = 0.0
					anim_phase_prog = 0.0
			else:
				_advance_net_attack_progress(delta)
				anim_atk_prog = _net_atk_prog
				anim_phase_prog = _net_phase_prog
			velocity.x = move_toward(velocity.x, 0.0, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, 0.0, GROUND_STOP_DECEL * delta)
		elif _is_guard_held() and _is_client_grounded():
			state = State.GUARD
			velocity.x = 0.0
			velocity.z = 0.0
		elif is_moving:
			var dash_now := _is_dash_held()
			state = State.DASH if dash_now else State.MOVE
			var dir := pred_mv.normalized()
			var spd := BASE_SPEED * get_speed_mult() * (DASH_SPEED_MULT if dash_now else 1.0)
			velocity.x = dir.x * spd
			velocity.z = dir.z * spd
			if not _is_aim_held():
				facing_dir = _turn_dir_toward(facing_dir, dir, TAU * 10.0 * delta)
		else:
			if state in [State.MOVE, State.DASH, State.GUARD] and not _is_guard_held():
				state = State.IDLE
			velocity.x = move_toward(velocity.x, 0.0, GROUND_STOP_DECEL * delta)
			velocity.z = move_toward(velocity.z, 0.0, GROUND_STOP_DECEL * delta)

		# Local vertical jump & gravity simulation for instant 0ms jump feel
		if not is_on_floor() or _pred_vel_y > 0.05:
			_pred_vel_y -= GRAVITY * pve_gravity_mult * delta
			velocity.y = _pred_vel_y
		else:
			_pred_vel_y = 0.0
			velocity.y = -0.5

		move_and_slide()
		if is_on_floor() and _pred_vel_y < 0.0:
			_pred_vel_y = 0.0
			_pred_air_lock_timer = 0.0

		# Apply gentle critically-damped drift reconciliation (shifting history in lockstep so zero oscillation!)
		if _pred_recon_offset.length_squared() > 0.0001:
			var max_step := 3.2 * delta
			var step := _pred_recon_offset.limit_length(max_step)
			global_position += step
			_pred_recon_offset -= step
			_shift_pred_history(step)
	else:
		if _net_has_snap and _net_target_pos.is_finite():
			var d_snap := global_position.distance_to(_net_target_pos)
			if d_snap > 4.2:
				global_position = _net_target_pos
			else:
				global_position = global_position.lerp(_net_target_pos, 1.0 - exp(-20.0 * delta))

	var now_ms := Time.get_ticks_msec()
	_pred_history.append({"ms": now_ms, "pos": global_position})
	while _pred_history.size() > PRED_HISTORY_MAX:
		_pred_history.pop_front()

	if is_instance_valid(_ground_shadow):
		_ground_shadow.visible = not is_dead_or_respawning
		_ground_shadow.global_position = Vector3(global_position.x, 0.02, global_position.z)

	visible = not is_dead_or_respawning
	guard_shield.visible = (state == State.GUARD)
	_set_invincible_visual(invincible_timer > 0.0)
	_update_visual_facing()
	var grounded := is_on_floor() or (global_position.y <= 0.30 and absf(velocity.y) < 1.2)
	var spd_ratio := 1.0 if (is_moving or state in [State.MOVE, State.DASH]) else 0.0
	_rig_update_pose(delta, int(state), grounded, spd_ratio, _attack_phase, str(_active_move.get("id", "")), anim_atk_prog, get_weapon_archetype(), anim_phase_prog)
	_update_blade_trails(delta)

func _physics_process(delta: float) -> void:
	if _last_tap_timer > 0.0:
		_last_tap_timer -= delta
		if _last_tap_timer <= 0.0:
			_last_tap_action = ""

	if not _is_xc_chord_held():
		_xc_chord_consumed = false

	if not is_dead_or_respawning and not input_blocked:
		if _recent_aim_tap_timer > 0.0:
			_recent_aim_tap_timer = maxf(0.0, _recent_aim_tap_timer - delta)
			if _recent_aim_tap_timer <= 0.0 or not _is_aim_held():
				_recent_aim_tap_key = ""
				_recent_aim_tap_timer = 0.0
		if _xc_pending_key != "":
			if _is_aim_held():
				_xc_pending_aim = true
			if _is_xc_chord_held():
				_trigger_xc_chord()
			else:
				_xc_pending_timer -= delta
				if _xc_pending_timer <= 0.0:
					_flush_xc_pending(false)
		if _is_aim_held():
			if state in [State.IDLE, State.MOVE, State.AIMING]:
				update_aim_lock_on(delta)
		else:
			set_aim_visual(false)

		var mv_len_sq := _get_desired_move_vector().length_squared()
		if _is_aim_held() or state in [State.STUNNED, State.DOWNED, State.DEAD, State.AIMING]:
			_double_tap_dash_active = false
			_dash_grace_timer = 0.0
		elif mv_len_sq > 0.01:
			_dash_grace_timer = DASH_RELEASE_GRACE
		elif _dash_grace_timer > 0.0:
			_dash_grace_timer = maxf(0.0, _dash_grace_timer - delta)
			if _dash_grace_timer <= 0.0:
				_double_tap_dash_active = false
		else:
			_double_tap_dash_active = false

		if net_client_puppet:
			if _guest_x_hold_active:
				if _is_xc_chord_held():
					_guest_x_hold_active = false
					_guest_x_charge_sent = false
				else:
					_guest_x_hold_elapsed += delta
					if not _guest_x_charge_sent and _guest_x_hold_elapsed >= GUEST_X_CHARGE_HOLD_SEC:
						_guest_x_charge_sent = true
						state = State.CHARGING
						_attack_phase = ""
						_active_move = {}
						_pred_combo_kind = ""
						_pred_combo_step = 0
						_pred_combo_reset_timer = 0.0
						_pred_is_finisher = false
						_pred_state_lock_timer = 1.65
						_queue_net_act("x_charge")
					elif _guest_x_charge_sent and _guest_x_hold_elapsed >= 1.55:
						_guest_x_hold_active = false
						_guest_x_charge_sent = false
						if state == State.CHARGING:
							state = State.IDLE
						_start_client_predicted_attack("x_charge")
						_queue_net_act("x_rel")
			_net_send_accum += delta
			var send_iv := NET_INPUT_INTERVAL if (mv_len_sq > 0.01 or not _net_recent_acts.is_empty()) else NET_IDLE_INPUT_INTERVAL
			if _net_send_accum >= send_iv:
				_flush_net_input()
		else:
			if state != State.CHARGING:
				_charge_started_via_input = false
				if (Input.is_action_pressed("attack_strong") or _touch_strong_held) and not _is_xc_chord_held() and (_jw_cmd_grab_bounced_timer > 0.0 or _jw_after_dx_timer > 0.0) and can_start_charge_strong():
					_xc_pending_key = ""
					_xc_pending_timer = 0.0
					_charge_started_via_input = true
					start_charge_strong()
			elif _charge_started_via_input and not Input.is_action_pressed("attack_strong") and not _is_xc_chord_held() and not _touch_strong_held:
				_charge_started_via_input = false
				release_charge_strong()
			if _is_guard_held():
				try_guard(true)
			elif state == State.GUARD:
				try_guard(false)
	else:
		_xc_pending_key = ""
		_xc_pending_timer = 0.0
		_xc_pending_aim = false
		_xc_pending_strong_released = false
		_guest_x_hold_active = false
		_guest_x_charge_sent = false
		_double_tap_dash_active = false
		_dash_grace_timer = 0.0
		_last_tap_action = ""
		_last_tap_timer = 0.0
		if (is_dead_or_respawning or (input_blocked and not _was_input_blocked)) and state == State.CHARGING:
			state = State.IDLE
		set_aim_visual(false)
	_was_input_blocked = input_blocked

	if net_client_puppet:
		_process_online_joiner_prediction(delta)
		return
	super._physics_process(delta)

func _get_desired_move_vector() -> Vector3:
	if input_blocked:
		return Vector3.ZERO
	var x := Input.get_axis("move_left", "move_right") + touch_move_vec.x
	var z := Input.get_axis("move_up", "move_down") + touch_move_vec.y
	if not (is_finite(x) and is_finite(z)):
		return Vector3.ZERO
	var dir := Vector3(x, 0.0, z)
	if dir.length_squared() > 1.0:
		dir = dir.normalized()
	return dir

func _is_aiming() -> bool:
	return _is_aim_held()

func _is_dash_held() -> bool:
	if input_blocked or _is_aim_held():
		return false
	var dash_intent := Input.is_action_pressed("dash") or _double_tap_dash_active or touch_dash_held
	if not dash_intent:
		return false
	if _get_desired_move_vector().length_squared() > 0.01:
		return true
	var in_dash_grace := (state == State.DASH or (net_client_puppet and _double_tap_dash_active))
	return in_dash_grace and _dash_grace_timer > 0.0

func _is_guard_held() -> bool:
	if input_blocked:
		return false
	if _recent_jump_timer > 0.0 or velocity.y > 1.5 or _is_dash_held():
		return false
	var grounded := _is_client_grounded() if net_client_puppet else (not _is_airborne_now())
	return grounded and not _is_aim_held() and not (state in [State.DASH, State.BRAKE]) and (_is_xc_chord_held() or touch_guard_held)
