extends SceneTree

# Deterministic Headless WAN Latency / Jitter / Packet-Loss QA Gate (#11 Netcode & Stability)
# Self-spawns and tears down isolated relay_server/server.mjs + tools/latency_proxy.mjs processes
# so it runs identically standalone OR inside tools/run_qa_parallel.ps1:
#   Godot_v4.7.2-stable_win64_console.exe --headless --rendering-method gl_compatibility --path C:\dev\emped -s tests/verify_netcode_latency.gd

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

var _passed: int = 0
var _failed: int = 0
var _relay_port: int = 28765
var _proxy_port: int = 28766
var _relay_pid: int = -1
var _proxy_pid: int = -1
var _http: HTTPRequest = null

func _initialize() -> void:
	var ext_r := OS.get_environment("EMPED_LATENCY_RELAY_PORT")
	if ext_r != "":
		_relay_port = int(ext_r)
	var ext_p := OS.get_environment("EMPED_LATENCY_PROXY_PORT")
	if ext_p != "":
		_proxy_port = int(ext_p)
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s%s" % [label, (" (" + detail + ")") if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [label, (": " + detail) if detail != "" else ""])

func _cleanup_daemons() -> void:
	if _proxy_pid > 0:
		OS.kill(_proxy_pid)
		_proxy_pid = -1
	if _relay_pid > 0:
		OS.kill(_relay_pid)
		_relay_pid = -1

func _wait_until(cond_fn: Callable, timeout_ms: int = 5000) -> bool:
	var start := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start < timeout_ms:
		if cond_fn.call():
			return true
		OS.delay_msec(8)
		await physics_frame
	return cond_fn.call()

func _http_json(method: int, path: String, body_dict: Dictionary = {}) -> Dictionary:
	if _http == null:
		_http = HTTPRequest.new()
		root.add_child(_http)
	var st := {"done": false, "code": 0, "data": {}}
	_http.request_completed.connect(func(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
		st["code"] = code
		if res == HTTPRequest.RESULT_SUCCESS and code == 200:
			var parsed = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Dictionary:
				st["data"] = parsed
		st["done"] = true
	, CONNECT_ONE_SHOT)
	var url := "http://127.0.0.1:%d%s" % [_proxy_port, path]
	var err := OK
	if method == HTTPClient.METHOD_POST:
		err = _http.request(url, ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(body_dict))
	else:
		err = _http.request(url)
	if err != OK:
		return {}
	await _wait_until(func() -> bool: return bool(st["done"]), 4000)
	return st["data"]

func _boot_isolated_relay_and_proxy() -> bool:
	if OS.get_environment("EMPED_LATENCY_EXTERNAL_PROXY") != "1":
		var relay_js := ProjectSettings.globalize_path("res://relay_server/server.mjs")
		var proxy_js := ProjectSettings.globalize_path("res://tools/latency_proxy.mjs")
		OS.set_environment("HOST", "127.0.0.1")
		OS.set_environment("PORT", str(_relay_port))
		_relay_pid = OS.create_process("node", PackedStringArray([relay_js]))
		OS.delay_msec(350)
		_proxy_pid = OS.create_process("node", PackedStringArray([
			proxy_js,
			"--host", "127.0.0.1",
			"--listen", str(_proxy_port),
			"--target-host", "127.0.0.1",
			"--target", str(_relay_port),
			"--rtt", "100",
			"--jitter", "30",
			"--loss", "2",
			"--seed", "20261203",
		]))

	for _attempt in 16:
		OS.delay_msec(200)
		await physics_frame
		var resp := await _http_json(HTTPClient.METHOD_GET, "/proxy-stats")
		if bool(resp.get("ok", false)):
			return true
	return false

func _build_isolated_arena(vp_name: String) -> Dictionary:
	var vp := SubViewport.new()
	vp.name = vp_name
	vp.own_world_3d = true
	vp.size = Vector2i(320, 180)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(vp)

	var world_root := Node3D.new()
	vp.add_child(world_root)

	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(60.0, 1.0, 60.0)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	world_root.add_child(floor_body)

	var vfx_node := Node3D.new()
	var proj_node := Node3D.new()
	world_root.add_child(vfx_node)
	world_root.add_child(proj_node)
	return {"vp": vp, "root": world_root, "vfx": vfx_node, "proj": proj_node}

func _emit_action_event(target_player: PlayerFighter, action_name: String, pressed: bool) -> void:
	if pressed:
		Input.action_press(action_name)
	else:
		Input.action_release(action_name)
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = pressed
	target_player._unhandled_input(ev)

func _release_all_inputs(p: PlayerFighter) -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "dash", "jump", "attack_weak", "attack_strong", "skill_special", "grab"]:
		if Input.is_action_pressed(act):
			Input.action_release(act)
	for rel_act in ["attack_weak", "attack_strong"]:
		var ev := InputEventAction.new()
		ev.action = rel_act
		ev.pressed = false
		p._unhandled_input(ev)

func _verify_latency_profile(tag: String, rtt_ms: int, jitter_ms: int, loss_pct: float, seed_val: int) -> void:
	await _http_json(HTTPClient.METHOD_POST, "/proxy-config", {
		"rtt_ms": rtt_ms,
		"jitter_ms": jitter_ms,
		"loss_pct": loss_pct,
		"seed": seed_val,
		"reset_stats": true,
	})

	var ws_url := "ws://127.0.0.1:%d" % _proxy_port
	var host_net := NetManager.new()
	var joiner_net := NetManager.new()
	root.add_child(host_net)
	root.add_child(joiner_net)

	var net_st := {"code": "", "joined": false}
	host_net.room_created.connect(func(c: String, _p: Array) -> void: net_st["code"] = c)
	joiner_net.room_joined.connect(func(_c: String, _pid: int, _p: Array) -> void: net_st["joined"] = true)

	host_net.create_room(ws_url, "방장", "지연검증방", "1v1", 4, true)
	await _wait_until(func() -> bool: return str(net_st["code"]) != "", 5000)
	joiner_net.join_room(ws_url, str(net_st["code"]), "참가자")
	await _wait_until(func() -> bool: return bool(net_st["joined"]) and host_net.peers.size() == 2, 5000)

	for _i in 2:
		host_net.send_ping()
		joiner_net.send_ping()
		for _f in 8:
			OS.delay_msec(15)
			await physics_frame

	_assert(
		host_net.is_online() and joiner_net.is_online() and host_net.current_ping_ms >= rtt_ms - 35 and joiner_net.current_ping_ms >= rtt_ms - 35,
		"%s_connected_and_rtt_measured" % tag,
		"host_ping=%dms joiner_ping=%dms" % [host_net.current_ping_ms, joiner_net.current_ping_ms]
	)

	var host_env := _build_isolated_arena("HostVP_%s" % tag)
	var joiner_env := _build_isolated_arena("JoinerVP_%s" % tag)

	var h_p1 := PlayerFighter.new()
	h_p1.net_peer_id = 1
	h_p1.net_client_puppet = false
	h_p1.input_blocked = true
	h_p1.vfx_parent = host_env["vfx"]
	h_p1.projectiles_parent = host_env["proj"]
	(host_env["root"] as Node3D).add_child(h_p1)
	h_p1.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)

	var h_p2 := RemotePlayerFighter.new()
	h_p2.net_peer_id = 2
	h_p2.net_client_puppet = false
	h_p2.vfx_parent = host_env["vfx"]
	h_p2.projectiles_parent = host_env["proj"]
	(host_env["root"] as Node3D).add_child(h_p2)
	h_p2.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	h_p1.opponent = h_p2
	h_p2.opponent = h_p1

	var j_p1 := RemotePlayerFighter.new()
	j_p1.net_peer_id = 1
	j_p1.net_client_puppet = true
	j_p1.vfx_parent = joiner_env["vfx"]
	j_p1.projectiles_parent = joiner_env["proj"]
	(joiner_env["root"] as Node3D).add_child(j_p1)
	j_p1.remove_from_group("fighters")
	j_p1.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)

	var j_p2 := PlayerFighter.new()
	j_p2.net_peer_id = 2
	j_p2.net_client_puppet = true
	j_p2.input_blocked = true
	j_p2.vfx_parent = joiner_env["vfx"]
	j_p2.projectiles_parent = joiner_env["proj"]
	j_p2.bind_net_manager(joiner_net)
	(joiner_env["root"] as Node3D).add_child(j_p2)
	j_p2.remove_from_group("fighters")
	j_p2.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	j_p1.opponent = j_p2
	j_p2.opponent = j_p1

	j_p2.net_input_packet.connect(func(pkt: Dictionary) -> void: joiner_net.send_to_host(pkt))
	host_net.game_packet.connect(func(from_peer: int, data: Dictionary) -> void:
		if from_peer == 2 and str(data.get("k", "")) == "in":
			h_p2.apply_remote_input(data)
	)
	joiner_net.game_packet.connect(func(from_peer: int, data: Dictionary) -> void:
		if from_peer == 1 and str(data.get("k", "")) == "snap":
			var arr: Array = data.get("f", [])
			if arr.size() >= 2:
				j_p1.apply_net_snapshot(arr[0])
				j_p2.apply_net_snapshot(arr[1])
	)

	var snap_accum := {"t": 0.0}
	var reset_pair := func(p1_pos: Vector3, p2_pos: Vector3) -> void:
		_release_all_inputs(h_p1)
		_release_all_inputs(j_p2)
		h_p1.touch_release_all()
		j_p2.touch_release_all()
		h_p1.input_blocked = true
		j_p2.input_blocked = true
		h_p1.reset_for_match(p1_pos, Vector3.RIGHT)
		h_p2.reset_for_match(p2_pos, Vector3.LEFT)
		j_p1.reset_for_match(p1_pos, Vector3.RIGHT)
		j_p2.reset_for_match(p2_pos, Vector3.LEFT)
		j_p1._net_has_snap = false
		j_p2._net_has_snap = false
		host_net.reset_snapshot_compression()
		joiner_net.reset_snapshot_compression()

	var tick_frames := func(frames: int, host_move_x: float = 0.0) -> void:
		for _f in frames:
			if host_move_x != 0.0 and not h_p1.is_dead_or_respawning:
				h_p1.input_blocked = false
				h_p1.touch_set_joystick(Vector2(clampf(host_move_x, -1.0, 1.0), 0.0), absf(host_move_x) > 1.1)
			elif h_p1.touch_move_vec != Vector2.ZERO or h_p1.touch_dash_held:
				h_p1.touch_release_all()
			OS.delay_msec(15)
			await physics_frame
			snap_accum["t"] = float(snap_accum["t"]) + (1.0 / 60.0)
			if float(snap_accum["t"]) >= 0.033:
				snap_accum["t"] = 0.0
				host_net.send_to_all({"k": "snap", "f": [h_p1.to_net_snapshot(), h_p2.to_net_snapshot()]})

	var settle_frames := int(ceil(float(rtt_ms * 2 + jitter_ms * 2) / 15.0)) + 8

	# 1) Local Input -> Screen Response Time (frames <= 2 -> <= 55ms on both Host & Joiner!)
	reset_pair.call(Vector3(-4.0, 0.25, 0.0), Vector3(4.0, 0.25, 0.0))
	await tick_frames.call(settle_frames)

	h_p1.input_blocked = false
	var h_x0 := h_p1.global_position.x
	var t0 := Time.get_ticks_usec()
	_emit_action_event(h_p1, "move_right", true)
	await tick_frames.call(1)
	# With Jungwon ground accel (GROUND_TURN_ACCEL=48 m/s^2), 1 physics tick moves ~0.0133m at 0.8 m/s.
	var h_move_ms := float(Time.get_ticks_usec() - t0) / 1000.0 if (h_p1.global_position.x - h_x0 >= 0.01 and h_p1.velocity.x >= 0.5) else 999.0
	_emit_action_event(h_p1, "move_right", false)
	h_p1.input_blocked = true

	j_p2.input_blocked = false
	var j_x0 := j_p2.global_position.x
	t0 = Time.get_ticks_usec()
	_emit_action_event(j_p2, "move_right", true)
	await tick_frames.call(1)
	var j_move_ms := float(Time.get_ticks_usec() - t0) / 1000.0 if (j_p2.global_position.x - j_x0 >= 0.02) else 999.0
	_emit_action_event(j_p2, "move_right", false)

	var j_y0 := j_p2.global_position.y
	t0 = Time.get_ticks_usec()
	_emit_action_event(j_p2, "jump", true)
	_emit_action_event(j_p2, "jump", false)
	await tick_frames.call(1)
	var j_jump_ms := float(Time.get_ticks_usec() - t0) / 1000.0 if (j_p2.global_position.y - j_y0 >= 0.04) else 999.0
	j_p2.input_blocked = true

	reset_pair.call(Vector3(-4.0, 0.25, 0.0), Vector3(4.0, 0.25, 0.0))
	await tick_frames.call(16)
	j_p2.input_blocked = false
	t0 = Time.get_ticks_usec()
	_emit_action_event(j_p2, "attack_weak", true)
	_emit_action_event(j_p2, "attack_weak", false)
	var j_atk_ms := 999.0
	if j_p2.state == FighterBase.State.ATTACK:
		await tick_frames.call(1)
		if j_p2.state == FighterBase.State.ATTACK:
			j_atk_ms = float(Time.get_ticks_usec() - t0) / 1000.0
	j_p2.input_blocked = true

	_assert(
		h_move_ms <= 55.0 and j_move_ms <= 55.0 and j_jump_ms <= 55.0 and j_atk_ms <= 55.0,
		"%s_instant_local_input_response_host_and_joiner" % tag,
		"h_move=%.1fms j_move=%.1fms j_jump=%.1fms j_atk=%.1fms" % [h_move_ms, j_move_ms, j_jump_ms, j_atk_ms]
	)

	# 2) Zero Rubber-Banding during continuous dash (Joiner self + Joiner view of Host + Host view of Joiner)
	reset_pair.call(Vector3(-9.0, 0.25, -3.0), Vector3(-9.0, 0.25, 3.0))
	await tick_frames.call(settle_frames)
	j_p2.input_blocked = false
	_emit_action_event(j_p2, "move_right", true)
	_emit_action_event(j_p2, "dash", true)

	var self_rb := 0
	var j_opp_rb := 0
	var h_opp_rb := 0
	var prev_self_x := j_p2.global_position.x
	var prev_j_opp_x := j_p1.global_position.x
	var prev_h_opp_x := h_p2.global_position.x
	var j_opp_moving := false
	var h_opp_moving := false

	for f_idx in 85:
		await tick_frames.call(1, 1.38)
		var ds := j_p2.global_position.x - prev_self_x
		var djo := j_p1.global_position.x - prev_j_opp_x
		var dho := h_p2.global_position.x - prev_h_opp_x
		if f_idx >= 3 and (ds < -0.004 or ds > 0.36):
			self_rb += 1
		if j_p1.global_position.x > -8.6:
			j_opp_moving = true
		if j_opp_moving and f_idx < 78 and (djo < -0.004 or djo > 0.36):
			j_opp_rb += 1
		if h_p2.global_position.x > -8.6:
			h_opp_moving = true
		if h_opp_moving and f_idx < 78 and (dho < -0.004 or dho > 0.36):
			h_opp_rb += 1
		prev_self_x = j_p2.global_position.x
		prev_j_opp_x = j_p1.global_position.x
		prev_h_opp_x = h_p2.global_position.x

	_emit_action_event(j_p2, "dash", false)
	_emit_action_event(j_p2, "move_right", false)
	j_p2._flush_net_input()
	j_p2.input_blocked = true
	# Drain in-flight dash packets from proxy delay queue before starting combat precision spacing trials!
	await tick_frames.call(settle_frames)

	_assert(
		self_rb == 0 and j_opp_rb == 0 and h_opp_rb == 0,
		"%s_zero_rubberbanding_self_and_puppets" % tag,
		"self_rb=%d joiner_opp_rb=%d host_opp_rb=%d" % [self_rb, j_opp_rb, h_opp_rb]
	)

	# 3) Hit Registration Consistency (5 in-range retreating strikes + 2 out-of-range anti-magnet whiff checks + 4 Host strikes)
	var j_mismatches := 0
	var j_fail_detail := ""
	var test_spacings: Array[float] = [0.82, 0.90, 0.98, 0.86, 0.94, 3.45, 3.60]
	for t_i in test_spacings.size():
		var bx: float = test_spacings[t_i]
		var expect_hit := (bx < 2.0)
		reset_pair.call(Vector3(bx, 0.25, 0.0), Vector3(0.0, 0.25, 0.0))
		h_p1.facing_dir = Vector3.RIGHT
		h_p2.facing_dir = Vector3.RIGHT
		j_p1.facing_dir = Vector3.RIGHT
		j_p2.facing_dir = Vector3.RIGHT
		await tick_frames.call(settle_frames)
		h_p1.hp = h_p1.max_hp
		await tick_frames.call(6, 0.72)

		j_p2.input_blocked = false
		var vis_d := Vector2(j_p1.global_position.x - j_p2.global_position.x, j_p1.global_position.z - j_p2.global_position.z).length()
		_emit_action_event(j_p2, "attack_weak", true)
		_emit_action_event(j_p2, "attack_weak", false)
		for f_w in 28:
			await tick_frames.call(1, 0.72 if f_w < 11 else 0.0)
		j_p2.input_blocked = true

		var auth_hit := (h_p1.hp < h_p1.max_hp - 0.1)
		if expect_hit != auth_hit:
			j_mismatches += 1
			j_fail_detail += "[t=%d vis_d=%.2f exp=%s auth=%s] " % [t_i, vis_d, str(expect_hit), str(auth_hit)]

	var h_mismatches := 0
	for t_i in 4:
		var sx := 1.42 + float(t_i % 2) * 0.08
		reset_pair.call(Vector3(0.0, 0.25, 0.0), Vector3(sx, 0.25, 0.0))
		h_p1.facing_dir = Vector3.RIGHT
		h_p2.facing_dir = Vector3.RIGHT
		await tick_frames.call(settle_frames)
		h_p2.hp = h_p2.max_hp
		j_p2.hp = j_p2.max_hp
		h_p1.input_blocked = false
		_emit_action_event(h_p1, "attack_weak", true)
		_emit_action_event(h_p1, "attack_weak", false)
		await tick_frames.call(28)
		h_p1.input_blocked = true
		if (h_p2.hp >= h_p2.max_hp - 0.1) or (j_p2.hp >= j_p2.max_hp - 0.1):
			h_mismatches += 1

	_assert(
		j_mismatches == 0 and h_mismatches == 0,
		"%s_hit_registration_consistent_under_loss" % tag,
		"joiner_mismatch=%d/7 host_mismatch=%d/4 %s" % [j_mismatches, h_mismatches, j_fail_detail]
	)

	# 4) Snapshot 4-Fighter Delta Compression check (on 150ms profile)
	if rtt_ms == 150:
		await _http_json(HTTPClient.METHOD_POST, "/proxy-config", {
			"rtt_ms": 20,
			"jitter_ms": 0,
			"loss_pct": 0.0,
			"seed": seed_val,
			"reset_stats": true,
		})
		var b3 := EnemyAIFighter.new()
		b3.vfx_parent = host_env["vfx"]
		b3.projectiles_parent = host_env["proj"]
		(host_env["root"] as Node3D).add_child(b3)
		b3.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
		b3.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

		var b4 := EnemyAIFighter.new()
		b4.vfx_parent = host_env["vfx"]
		b4.projectiles_parent = host_env["proj"]
		(host_env["root"] as Node3D).add_child(b4)
		b4.equip_body_morph(BODY_MORPH.BODY_HEAVY, true)
		b4.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

		host_net.reset_snapshot_compression()
		joiner_net.reset_snapshot_compression()
		for s_i in 45:
			h_p1.global_position.x = -3.0 + float(s_i) * 0.06
			h_p1.state = FighterBase.State.MOVE
			h_p2.global_position.x = 3.0 - float(s_i) * 0.05
			h_p2.state = FighterBase.State.MOVE
			host_net.send_to_all({
				"k": "snap",
				"f": [h_p1.to_net_snapshot(), h_p2.to_net_snapshot(), b3.to_net_snapshot(), b4.to_net_snapshot()],
			})
			OS.delay_msec(6)
			await physics_frame
		await tick_frames.call(6)
		var st_resp := await _http_json(HTTPClient.METHOD_GET, "/proxy-stats")
		var pst: Dictionary = st_resp.get("stats", {})
		var s_cnt := maxi(1, int(pst.get("snap_frames", 1)))
		var avg_bytes := float(pst.get("snap_bytes", 99999)) / float(s_cnt)
		_assert(
			avg_bytes < 300.0,
			"snapshot_4p_delta_compressed_wire_size",
			"avg=%.1f bytes/pkt (baseline ~928B)" % avg_bytes
		)

	host_net.disconnect_room(false)
	joiner_net.disconnect_room(false)
	host_net.queue_free()
	joiner_net.queue_free()
	(host_env["vp"] as Node).queue_free()
	(joiner_env["vp"] as Node).queue_free()
	for _c in 4:
		await physics_frame

func _verify_cold_start_fast_handoff() -> void:
	var nm := NetManager.new()
	root.add_child(nm)
	nm.connection_state = "reconnecting"
	nm._retry_delay_timer = 3.5
	nm._on_warmup_completed(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
	_assert(
		nm._retry_delay_timer <= 0.02 and NetManager.PUBLIC_COLD_START_BUDGET_SEC >= 65.0,
		"cold_start_warmup_200_accelerates_reconnect",
		"retry_timer=%.3fs budget=%.1fs" % [nm._retry_delay_timer, NetManager.PUBLIC_COLD_START_BUDGET_SEC]
	)
	nm.queue_free()

func _run() -> void:
	var booted := await _boot_isolated_relay_and_proxy()
	_assert(booted, "isolated_relay_and_latency_proxy_booted", "proxy_port=%d relay_port=%d" % [_proxy_port, _relay_port])
	if booted:
		await _verify_latency_profile("wan_100ms_j30_loss2", 100, 30, 2.0, 20261203)
		await _verify_latency_profile("wan_150ms_j30_loss2", 150, 30, 2.0, 20261204)
	_verify_cold_start_fast_handoff()
	_assert(_passed == 11, "all_11_latency_gates_executed", "passed=%d" % _passed)

	_cleanup_daemons()
	print("=== NETCODE LATENCY VERIFY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
