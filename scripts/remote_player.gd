class_name RemotePlayerFighter
extends FighterBase

# Host-side authoritative fighter driven by a remote client's network inputs (with bounded lag compensation
# & redundant action-log deduplication), and Client-side smoothed puppet with monotonic snapshot buffer interpolation.

const REMOTE_XC_GRACE := 0.12
const REMOTE_INPUT_STALE_SEC := 0.38
const REMOTE_DASH_BURST_GRACE := 0.16
const REMOTE_DASH_BUFFER_SEC := 0.18
const REMOTE_AWAKEN_BUFFER_SEC := 0.90

const PUPPET_TARGET_BUFFER_MS := 58.0
const PUPPET_MAX_EXTRAP_MS := 40.0
const PUPPET_MAX_EST_SPEED := 24.0
const PUPPET_SNAP_TELEPORT_DIST := 4.5

const HOST_LAG_COMP_MAX_REWIND_MS := 460
const HOST_LAG_COMP_MAX_DIST := 1.95
const HOST_POS_SYNC_MAX_DIST := 0.85
const HOST_POS_SYNC_STEP_MAX := 0.55
const HOST_HISTORY_MAX_SAMPLES := 52

# Shared Host-side fighter hurtbox history: instance_id -> Array of {"ms": int, "f": int, "p": Vector3}
static var _host_hurtbox_history: Dictionary = {}
static var _host_history_last_frame: int = -1

# Host-side remote input state
var _rem_move: Vector3 = Vector3.ZERO
var _rem_dash_held: bool = false
var _rem_guard_held: bool = false
var _rem_aim_held: bool = false
var _rem_last_input_age: float = 0.0
var _rem_last_seq: int = -1
var _rem_last_act_id: int = 0
var _rem_last_client_ts: int = 0
var _rem_client_rtt_ms: int = 0
var _rem_attack_view_host_ts: int = 0
var _rem_attack_view_timer: float = 0.0
var _rem_dash_burst_timer: float = 0.0
var _rem_dash_buffer_timer: float = 0.0
var _rem_awaken_buffer_timer: float = 0.0
var _rem_awaken_target_stage: int = 0 # 0 = auto (stage 1 -> stage 2), 1 = stage 1 only, 2 = stage 2

# Client-side puppet snapshot timeline buffer & velocity state
var _puppet_snap_buf: Array[Dictionary] = []
var _puppet_last_seq: int = -1
var _puppet_render_ts: float = 0.0
var _puppet_render_inited: bool = false
var _puppet_est_vel: Vector3 = Vector3.ZERO
var _puppet_last_snap_ms: int = 0
var _puppet_time_since_snap: float = 0.0
var _puppet_snap_interval: float = 0.033

func _get_adaptive_puppet_buffer_ms() -> float:
	var jitter := 6.0
	var p := get_parent()
	if p != null:
		var nm: Variant = p.get("net")
		if nm != null and is_instance_valid(nm) and nm is NetManager:
			jitter = (nm as NetManager).ping_jitter_ms
	return clampf(36.0 + jitter * 1.2, 36.0, 72.0)

func _ready() -> void:
	super._ready()

func _clear_combat_timers() -> void:
	super._clear_combat_timers()
	_rem_move = Vector3.ZERO
	_rem_dash_held = false
	_rem_guard_held = false
	_rem_aim_held = false
	_rem_dash_burst_timer = 0.0
	_rem_dash_buffer_timer = 0.0
	_rem_awaken_buffer_timer = 0.0
	_rem_awaken_target_stage = 0
	_rem_last_client_ts = 0
	_rem_attack_view_host_ts = 0
	_rem_attack_view_timer = 0.0
	_puppet_snap_buf.clear()
	_puppet_last_seq = -1
	_puppet_render_inited = false
	_puppet_est_vel = Vector3.ZERO

func to_net_snapshot() -> Dictionary:
	var d := super.to_net_snapshot()
	if _rem_last_client_ts > 0:
		d["ack"] = _rem_last_client_ts
	return d

func get_rendered_host_ts() -> int:
	if _puppet_render_inited and _puppet_render_ts > 0.0:
		return int(round(_puppet_render_ts))
	if not _puppet_snap_buf.is_empty():
		return int(_puppet_snap_buf[_puppet_snap_buf.size() - 1].get("ts", 0))
	return 0

func apply_net_snapshot(d: Dictionary) -> void:
	var snap_seq := int(d.get("_snap_seq", 0))
	if snap_seq > 0 and _puppet_last_seq > 0 and snap_seq <= _puppet_last_seq:
		return
	if snap_seq > 0:
		_puppet_last_seq = snap_seq

	var keep_pos := global_position
	var had_prev := _net_has_snap
	var was_dead := is_dead_or_respawning
	var now_ms := Time.get_ticks_msec()
	var host_ts := int(d.get("_snap_ts", 0))
	if host_ts <= 0:
		host_ts = now_ms

	super.apply_net_snapshot(d)

	var prev_buf_pos := keep_pos
	if not _puppet_snap_buf.is_empty():
		prev_buf_pos = _puppet_snap_buf[_puppet_snap_buf.size() - 1].get("pos", keep_pos) as Vector3
	var is_hard_teleport := (
		(not had_prev)
		or (was_dead and not is_dead_or_respawning)
		or is_dead_or_respawning
		or keep_pos.distance_to(_net_target_pos) > PUPPET_SNAP_TELEPORT_DIST
		or (had_prev and prev_buf_pos.distance_to(_net_target_pos) > 2.4)
	)
	if net_client_puppet and not is_hard_teleport:
		# Prevent FighterBase's 4.5m snap from causing mid-dash teleports; let buffered timeline glide smoothly!
		global_position = keep_pos

	if is_hard_teleport:
		_puppet_snap_buf.clear()
		_puppet_est_vel = Vector3.ZERO
		_puppet_render_ts = float(host_ts) - _get_adaptive_puppet_buffer_ms()
		_puppet_render_inited = true
		global_position = _net_target_pos
	else:
		if not _puppet_snap_buf.is_empty():
			var prev_entry: Dictionary = _puppet_snap_buf[_puppet_snap_buf.size() - 1]
			var prev_ts := int(prev_entry.get("ts", host_ts - 22))
			if host_ts <= prev_ts:
				host_ts = prev_ts + 16
			var dt_host := clampf(float(host_ts - prev_ts) / 1000.0, 0.012, 0.25)
			var prev_pos: Vector3 = prev_entry.get("pos", _net_target_pos)
			var delta_pos := _net_target_pos - prev_pos
			if delta_pos.length() <= PUPPET_SNAP_TELEPORT_DIST:
				var raw_vel := delta_pos / dt_host
				if raw_vel.length() > PUPPET_MAX_EST_SPEED:
					raw_vel = raw_vel.normalized() * PUPPET_MAX_EST_SPEED
				_puppet_est_vel = _puppet_est_vel.lerp(raw_vel, 0.65)
				_puppet_snap_interval = lerpf(_puppet_snap_interval, dt_host, 0.25)
			else:
				_puppet_est_vel = Vector3.ZERO

	_puppet_snap_buf.append({
		"ts": host_ts,
		"pos": _net_target_pos,
		"facing": _net_target_facing,
		"st": int(state),
	})
	while _puppet_snap_buf.size() > 10:
		_puppet_snap_buf.pop_front()

	if not _puppet_render_inited:
		_puppet_render_ts = float(host_ts) - _get_adaptive_puppet_buffer_ms()
		_puppet_render_inited = true

	_puppet_last_snap_ms = now_ms
	_puppet_time_since_snap = 0.0

func apply_remote_input(pkt: Dictionary) -> void:
	if net_client_puppet or is_dead_or_respawning:
		return

	var cts := int(pkt.get("cts", 0))
	if cts > _rem_last_client_ts:
		_rem_last_client_ts = cts
	if pkt.has("rtt"):
		_rem_client_rtt_ms = clampi(int(pkt.get("rtt", 0)), 0, 500)

	# First process redundant reliable action log ("alog") BEFORE sequence-dropping older movement state,
	# so even out-of-order or retransmitted packets never lose discrete button presses!
	var used_alog := false
	if pkt.has("alog") and pkt["alog"] is Array:
		used_alog = true
		var alog: Array = pkt["alog"]
		for item in alog:
			if not (item is Dictionary):
				continue
			var entry: Dictionary = item
			var act_id := int(entry.get("i", 0))
			if act_id <= _rem_last_act_id:
				continue
			_rem_last_act_id = act_id
			_apply_action_context_and_dispatch(entry)

	# Drop strictly older out-of-order continuous movement states when sequence numbers are supplied
	if pkt.has("seq"):
		var seq := int(pkt.get("seq", -1))
		if seq >= 0 and _rem_last_seq >= 0 and seq < _rem_last_seq:
			return
		if seq >= 0:
			_rem_last_seq = seq

	_rem_last_input_age = 0.0

	var mx := float(pkt.get("mx", 0.0))
	var mz := float(pkt.get("mz", 0.0))
	_rem_move = Vector3(mx, 0.0, mz)
	if _rem_move.length_squared() > 1.0:
		_rem_move = _rem_move.normalized()
	_rem_dash_held = bool(pkt.get("dash", false))
	_rem_guard_held = bool(pkt.get("guard", false))
	_rem_aim_held = bool(pkt.get("aim", false))
	if active_emote_id != "" and not active_emote_is_victory and (_rem_move.length_squared() > 0.01 or _rem_dash_held or _rem_guard_held or _rem_aim_held):
		cancel_emote(false)

	if pkt.has("fx") and pkt.has("fz") and state in [State.IDLE, State.MOVE, State.AIMING]:
		var cf := Vector3(float(pkt.get("fx", 0.0)), 0.0, float(pkt.get("fz", 0.0)))
		if cf.length_squared() > 0.01:
			facing_dir = cf.normalized()

	if not used_alog:
		var acts: Array = pkt.get("acts", [])
		for act_raw in acts:
			_dispatch_remote_action(str(act_raw))

func _apply_action_context_and_dispatch(entry: Dictionary) -> void:
	var act := str(entry.get("a", ""))
	if act == "":
		return
	var is_combat_act := act in ["c", "x", "x_charge", "aim_c", "aim_x", "special", "grab"]
	var is_sync_act := is_combat_act or (act == "dash")
	if is_combat_act:
		if entry.has("fx") and entry.has("fz"):
			var af := Vector3(float(entry.get("fx", 0.0)), 0.0, float(entry.get("fz", 0.0)))
			if af.length_squared() > 0.01:
				facing_dir = af.normalized()
				_update_visual_facing()
		var vts := int(entry.get("vts", 0))
		if vts > 0:
			_rem_attack_view_host_ts = vts
			_rem_attack_view_timer = 0.60
	if is_sync_act and entry.has("px") and entry.has("pz") and is_on_floor() and state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.ATTACK]:
		var client_flat := Vector3(float(entry.get("px", global_position.x)), global_position.y, float(entry.get("pz", global_position.z)))
		var diff := client_flat - global_position
		diff.y = 0.0
		var dist := diff.length()
		if dist > 0.02 and dist <= HOST_POS_SYNC_MAX_DIST:
			var step := diff.normalized() * minf(dist, HOST_POS_SYNC_STEP_MAX)
			if not test_move(global_transform, step):
				global_position += step
	_dispatch_remote_action(act)

func _dispatch_remote_action(act: String) -> void:
	match act:
		"dash":
			_rem_dash_burst_timer = REMOTE_DASH_BURST_GRACE
			if not _try_remote_dash():
				_rem_dash_buffer_timer = REMOTE_DASH_BUFFER_SEC
		"jump", "aim_jump":
			# "aim_jump" (Z+V) only comes from older joiner builds; it is a plain jump like offline/host.
			try_jump()
		"grab":
			try_grab()
		"c":
			try_weak_attack()
		"x":
			try_strong_attack()
		"x_charge":
			# Match local player.gd priority: Guard Counter first, then Charge Strong, else Strong Attack
			if _guard_counter_timer > 0.0 and mp >= GUARD_COUNTER_MP_COST and state in [State.GUARD, State.IDLE, State.MOVE]:
				try_strong_attack()
			elif can_start_charge_strong():
				start_charge_strong()
			else:
				try_strong_attack()
		"x_rel":
			if state == State.CHARGING:
				release_charge_strong()
		"aim_c":
			try_aim_weak()
		"aim_x":
			try_aim_strong()
		"special":
			_cancel_early_for_xc_chord(true)
			try_special_skill()
		"guard_on":
			_cancel_early_for_xc_chord(false)
			_rem_guard_held = true
			try_guard(true)
		"guard_off":
			_rem_guard_held = false
			if state == State.GUARD:
				try_guard(false)
		"awaken":
			_handle_remote_awaken(0)
		"awaken_1", "awaken_stage1":
			_handle_remote_awaken(1)
		"awaken_2", "awaken_stage2":
			_handle_remote_awaken(2)

func _try_remote_dash() -> bool:
	if is_dead_or_respawning or not is_on_floor() or _is_aiming():
		return false
	if state == State.DASH:
		_dash_release_grace = DASH_RELEASE_GRACE
		if _rem_move.length_squared() > 0.01:
			var target_dir := _rem_move.normalized()
			if facing_dir.dot(target_dir) < -0.5:
				_dash_turn_timer = DASH_TURN_LAG_TIME
			facing_dir = target_dir
		return true
	if not (state in [State.IDLE, State.MOVE, State.BRAKE]):
		return false
	start_dash()
	return state == State.DASH

func _cancel_early_for_xc_chord(for_special: bool) -> void:
	# Mirrors player.gd X+C simultaneous chord grace so 1-frame network split doesn't drop guard/special
	if state == State.CHARGING and _charge_elapsed <= REMOTE_XC_GRACE:
		state = State.IDLE
		return
	if state == State.ATTACK and _attack_elapsed <= REMOTE_XC_GRACE:
		var was_dash_atk := (_special_mode == "dash_attack")
		_active_move = {}
		_special_mode = ""
		_buffered_input = ""
		if for_special and was_dash_atk:
			state = State.DASH
		elif for_special and not is_on_floor():
			state = State.MOVE
		else:
			state = State.IDLE

func _handle_remote_awaken(target_stage: int) -> void:
	if is_dead_or_respawning:
		return
	if target_stage == 1 and is_awakened:
		return
	if target_stage == 2:
		if is_awakened and awakening_stage >= 2:
			return
		if not is_awakened:
			if try_activate_awakening():
				_rem_awaken_target_stage = 2
				_rem_awaken_buffer_timer = maxf(REMOTE_AWAKEN_BUFFER_SEC, _awakening_stage_lock + 0.25)
			elif awakening_gauge >= 100.0 or training_infinite_mp:
				_rem_awaken_target_stage = 2
				_rem_awaken_buffer_timer = REMOTE_AWAKEN_BUFFER_SEC
			return

	var activated := try_activate_awakening()
	if activated:
		_rem_awaken_buffer_timer = 0.0
		_rem_awaken_target_stage = 0
		return

	var can_eventually_stage1 := (not is_awakened) and (awakening_gauge >= 100.0 or training_infinite_mp)
	var can_eventually_stage2 := (
		is_awakened
		and awakening_stage < 2
		and not RIG_DISPATCHER.get_stage2_awakening_info(int(accessory_id)).is_empty()
	)
	if (target_stage != 2 and can_eventually_stage1) or (target_stage != 1 and can_eventually_stage2):
		_rem_awaken_target_stage = target_stage
		_rem_awaken_buffer_timer = maxf(REMOTE_AWAKEN_BUFFER_SEC, _awakening_stage_lock + 0.20)

func _record_host_hurtbox_history(now_ms: int) -> void:
	var pframe := Engine.get_physics_frames()
	if _host_history_last_frame == pframe:
		return
	_host_history_last_frame = pframe
	var tree := get_tree()
	if tree == null:
		return
	var alive_ids: Dictionary = {}
	for node in tree.get_nodes_in_group("fighters"):
		if not is_instance_valid(node) or not (node is FighterBase):
			continue
		var fb := node as FighterBase
		if fb.net_client_puppet:
			continue
		var fid := fb.get_instance_id()
		alive_ids[fid] = true
		var buf: Array = _host_hurtbox_history.get(fid, [])
		buf.append({"ms": now_ms, "p": fb.global_position})
		while buf.size() > HOST_HISTORY_MAX_SAMPLES:
			buf.pop_front()
		_host_hurtbox_history[fid] = buf

	if pframe % 120 == 0:
		for k in _host_hurtbox_history.keys():
			if not alive_ids.has(k):
				_host_hurtbox_history.erase(k)

static func _sample_hurtbox_history(fid: int, target_ms: int, fallback_pos: Vector3) -> Vector3:
	if not _host_hurtbox_history.has(fid):
		return fallback_pos
	var buf: Array = _host_hurtbox_history[fid]
	if buf.is_empty():
		return fallback_pos
	if target_ms <= int((buf[0] as Dictionary)["ms"]):
		return (buf[0] as Dictionary)["p"] as Vector3
	var last_idx := buf.size() - 1
	if target_ms >= int((buf[last_idx] as Dictionary)["ms"]):
		return (buf[last_idx] as Dictionary)["p"] as Vector3
	for i in range(last_idx - 1, -1, -1):
		var e0: Dictionary = buf[i]
		var e1: Dictionary = buf[i + 1]
		var t0 := int(e0["ms"])
		var t1 := int(e1["ms"])
		if target_ms >= t0 and target_ms <= t1:
			var span := maxf(1.0, float(t1 - t0))
			var alpha := clampf(float(target_ms - t0) / span, 0.0, 1.0)
			return (e0["p"] as Vector3).lerp(e1["p"] as Vector3, alpha)
	return fallback_pos

func _begin_lag_compensated_rewind(now_ms: int) -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	if state != State.ATTACK or _attack_hit_done or _rem_attack_view_timer <= 0.0:
		return saved
	var target_ms := 0
	if _rem_attack_view_host_ts > 0:
		target_ms = _rem_attack_view_host_ts + int(round(_attack_elapsed * 1000.0))
	elif _rem_client_rtt_ms > 20:
		target_ms = now_ms - _rem_client_rtt_ms - 45
	else:
		return saved

	var rewind_ms := clampi(now_ms - target_ms, 0, HOST_LAG_COMP_MAX_REWIND_MS)
	if rewind_ms < 12:
		return saved
	var clamped_target_ms := now_ms - rewind_ms
	var tree := get_tree()
	if tree == null:
		return saved

	for node in tree.get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node) or is_allied_with(node):
			continue
		var ef := node as FighterBase
		if ef == null or ef.net_client_puppet or ef.is_dead_or_respawning or ef.is_invincible():
			continue
		var cur_pos := ef.global_position
		var hist_pos := _sample_hurtbox_history(ef.get_instance_id(), clamped_target_ms, cur_pos)
		var delta_v := hist_pos - cur_pos
		if delta_v.length() > HOST_LAG_COMP_MAX_DIST:
			hist_pos = cur_pos + delta_v.normalized() * HOST_LAG_COMP_MAX_DIST
		# Favor historical position when it brings a retreating target back to where the attacker genuinely saw them
		if hist_pos.distance_to(global_position) < cur_pos.distance_to(global_position):
			saved.append({"f": ef, "pos": cur_pos})
			ef.global_position = hist_pos
	return saved

func _end_lag_compensated_rewind(saved: Array[Dictionary]) -> void:
	for item in saved:
		var ef: FighterBase = item.get("f", null)
		if is_instance_valid(ef):
			ef.global_position = item["pos"] as Vector3

func _physics_process(delta: float) -> void:
	if net_client_puppet:
		_process_client_puppet(delta)
		return

	var now_ms := Time.get_ticks_msec()
	_record_host_hurtbox_history(now_ms)

	if _rem_attack_view_timer > 0.0:
		_rem_attack_view_timer = maxf(0.0, _rem_attack_view_timer - delta)
		if _rem_attack_view_timer <= 0.0:
			_rem_attack_view_host_ts = 0

	if not is_dead_or_respawning:
		_rem_last_input_age += delta
		if _rem_dash_burst_timer > 0.0:
			_rem_dash_burst_timer = maxf(0.0, _rem_dash_burst_timer - delta)

		if _rem_last_input_age > REMOTE_INPUT_STALE_SEC:
			_rem_move = _rem_move.move_toward(Vector3.ZERO, delta * 5.0)
			_rem_dash_held = false
			if _rem_last_input_age > REMOTE_INPUT_STALE_SEC + 0.25:
				_rem_guard_held = false

		if _rem_dash_buffer_timer > 0.0:
			_rem_dash_buffer_timer = maxf(0.0, _rem_dash_buffer_timer - delta)
			if _try_remote_dash():
				_rem_dash_buffer_timer = 0.0

		if _rem_awaken_buffer_timer > 0.0:
			_rem_awaken_buffer_timer = maxf(0.0, _rem_awaken_buffer_timer - delta)
			var want_s := _rem_awaken_target_stage
			if want_s == 1 and is_awakened:
				_rem_awaken_buffer_timer = 0.0
				_rem_awaken_target_stage = 0
			elif want_s == 2 and is_awakened and awakening_stage >= 2:
				_rem_awaken_buffer_timer = 0.0
				_rem_awaken_target_stage = 0
			elif try_activate_awakening():
				if want_s == 2 and awakening_stage < 2:
					_rem_awaken_buffer_timer = maxf(REMOTE_AWAKEN_BUFFER_SEC, _awakening_stage_lock + 0.25)
				else:
					_rem_awaken_buffer_timer = 0.0
					_rem_awaken_target_stage = 0

		if _rem_aim_held:
			update_aim_lock_on(delta)
		else:
			set_aim_visual(false)
		if _rem_guard_held:
			try_guard(true)
		elif state == State.GUARD:
			try_guard(false)
	else:
		_rem_dash_buffer_timer = 0.0
		_rem_awaken_buffer_timer = 0.0
		_rem_awaken_target_stage = 0

	var rewound := _begin_lag_compensated_rewind(now_ms)
	super._physics_process(delta)
	if not rewound.is_empty():
		_end_lag_compensated_rewind(rewound)

func _sample_puppet_timeline(render_ts: float) -> Dictionary:
	var n := _puppet_snap_buf.size()
	if n == 0:
		return {"pos": _net_target_pos, "facing": _net_target_facing}
	if n == 1:
		return {"pos": _puppet_snap_buf[0]["pos"], "facing": _puppet_snap_buf[0]["facing"]}

	var first_e: Dictionary = _puppet_snap_buf[0]
	if render_ts <= float(first_e["ts"]):
		return {"pos": first_e["pos"], "facing": first_e["facing"]}

	var last_e: Dictionary = _puppet_snap_buf[n - 1]
	var last_ts := float(last_e["ts"])
	if render_ts >= last_ts:
		var stationary := is_dead_or_respawning or active_emote_id != "" or (state in [State.IDLE, State.GUARD, State.DEAD, State.DOWNED, State.AIMING])
		var out_pos: Vector3 = last_e["pos"]
		if not stationary and _puppet_est_vel.length_squared() > 0.04:
			var over_sec := minf((render_ts - last_ts) / 1000.0, PUPPET_MAX_EXTRAP_MS / 1000.0)
			out_pos += _puppet_est_vel * (over_sec * 0.65)
		return {"pos": out_pos, "facing": last_e["facing"]}

	for i in range(n - 2, -1, -1):
		var e0: Dictionary = _puppet_snap_buf[i]
		var e1: Dictionary = _puppet_snap_buf[i + 1]
		var t0 := float(e0["ts"])
		var t1 := float(e1["ts"])
		if render_ts >= t0 and render_ts <= t1:
			var span := maxf(1.0, t1 - t0)
			var alpha := clampf((render_ts - t0) / span, 0.0, 1.0)
			var p0: Vector3 = e0["pos"]
			var p1: Vector3 = e1["pos"]
			var f1: Vector3 = e1["facing"]
			return {"pos": p0.lerp(p1, alpha), "facing": f1}
	return {"pos": last_e["pos"], "facing": last_e["facing"]}

func _process_client_puppet(delta: float) -> void:
	if _net_has_snap and not _puppet_snap_buf.is_empty():
		_puppet_time_since_snap += delta
		var last_e: Dictionary = _puppet_snap_buf[_puppet_snap_buf.size() - 1]
		var latest_ts := float(last_e["ts"])
		var desired_ts := latest_ts - _get_adaptive_puppet_buffer_ms()

		# Smooth monotonic PLL clock tracking: never steps backward, absorbing +-30ms jitter & 2% packet loss cleanly!
		var err_ms := desired_ts - _puppet_render_ts
		if absf(err_ms) > 260.0:
			_puppet_render_ts = desired_ts
		else:
			var rate_scale := clampf(1.0 + err_ms * 0.0055, 0.80, 1.25)
			_puppet_render_ts = minf(_puppet_render_ts + delta * 1000.0 * rate_scale, latest_ts + PUPPET_MAX_EXTRAP_MS)

		var sampled := _sample_puppet_timeline(_puppet_render_ts)
		var target_pos: Vector3 = sampled["pos"]
		var dist := global_position.distance_to(target_pos)
		if dist > PUPPET_SNAP_TELEPORT_DIST:
			global_position = target_pos
		else:
			var smooth_rate := clampf(24.0 + dist * 5.5, 22.0, 38.0)
			var alpha := 1.0 - exp(-smooth_rate * clampf(delta, 0.001, 0.0175))
			var step_vec := (target_pos - global_position) * alpha
			var max_step := 20.4 * clampf(delta, 0.001, 0.0172)
			if step_vec.length() > max_step and max_step > 0.0001:
				step_vec = step_vec.normalized() * max_step
			if _puppet_est_vel.length_squared() > 1.0:
				var vel_dir := _puppet_est_vel.normalized()
				var fwd_step := step_vec.dot(vel_dir)
				var fwd_err := (target_pos - global_position).dot(vel_dir)
				if fwd_step < 0.0 and fwd_err > -0.45:
					step_vec -= vel_dir * fwd_step
			global_position += step_vec

		var target_f: Vector3 = sampled["facing"]
		if target_f.length_squared() > 0.001:
			facing_dir = _turn_dir_toward(facing_dir, target_f, TAU * 7.0 * delta)

	visible = not is_dead_or_respawning
	guard_shield.visible = (state == State.GUARD)
	_set_invincible_visual(invincible_timer > 0.0)
	_update_visual_facing()
	var grounded := global_position.y <= 0.28 and absf(velocity.y) < 1.2
	var move_ratio := clampf(_puppet_est_vel.length() / BASE_SPEED, 0.0, 1.4)
	if state != State.MOVE and state != State.DASH:
		move_ratio = 0.0
	elif move_ratio < 0.15:
		move_ratio = 1.0
	_advance_net_attack_progress(delta)
	_rig_update_pose(
		delta,
		int(state),
		grounded,
		move_ratio,
		_attack_phase,
		str(_active_move.get("id", "")),
		_net_atk_prog,
		get_weapon_archetype(),
		_net_phase_prog
	)
	_update_blade_trails(delta)

func _get_desired_move_vector() -> Vector3:
	return _rem_move

func _is_aiming() -> bool:
	return _rem_aim_held

func _is_dash_held() -> bool:
	if _rem_aim_held:
		return false
	if _rem_dash_burst_timer > 0.0:
		return true
	if _rem_move.length_squared() > 0.01:
		return _rem_dash_held
	return state == State.DASH and _rem_dash_held and _dash_release_grace > 0.0

func _is_guard_held() -> bool:
	return is_on_floor() and not _rem_aim_held and not (state in [State.DASH, State.BRAKE]) and _rem_guard_held
