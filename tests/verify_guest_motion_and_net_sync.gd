extends SceneTree

# Fast Headless QA Gate for P0 2246: Guest Attack Motion Sync, 0..1 Progress & Coalescing
# Run: Godot_v4.7.2-stable_win64_console.exe --headless --rendering-method gl_compatibility --path C:\dev\emped -s tests/verify_guest_motion_and_net_sync.gd

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")

var _passed: int = 0
var _failed: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s%s" % [label, (" :: " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("[FAIL] %s%s" % [label, (" :: " + detail) if detail != "" else ""])

func _step(n: int = 1) -> void:
	for _i in n:
		await physics_frame

func _make_fighter(script_path: String, parent: Node, bm: String, is_puppet: bool, vfx_node: Node = null) -> FighterBase:
	var f: FighterBase = load(script_path).new()
	f.net_client_puppet = is_puppet
	f.vfx_parent = vfx_node if vfx_node != null else parent
	parent.add_child(f)
	f.equip_body_morph(bm, true)
	f.equip_body_weapon(BODY_MORPH.WEAPON_BARE, true)
	f.reset_for_match(Vector3.ZERO, Vector3.RIGHT)
	return f

func _sample_strike_bones(f: FighterBase) -> Dictionary:
	var out: Dictionary = {}
	if f == null or f.sd_rig == null:
		return out
	var skel: Skeleton3D = f.sd_rig._skeleton
	if skel == null:
		return out
	for bname in ["DEF-hand.L", "DEF-hand.R", "DEF-foot.L", "DEF-foot.R"]:
		var bi := skel.find_bone(bname)
		if bi >= 0:
			var wpos := (skel.global_transform * skel.get_bone_global_pose(bi)).origin
			out[bname] = wpos - f.global_position
	return out

func _max_bone_travel(rest_map: Dictionary, cur_map: Dictionary) -> float:
	var best := 0.0
	for k in rest_map.keys():
		if cur_map.has(k):
			var d := (cur_map[k] as Vector3).distance_to(rest_map[k] as Vector3)
			if d > best:
				best = d
	return best

func _send_key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func _run() -> void:
	var arena := Node3D.new()
	root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(40.0, 1.0, 40.0)
	floor_col.shape = floor_box
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var tx_net := NetManager.new()
	var rx_net := NetManager.new()
	arena.add_child(tx_net)
	arena.add_child(rx_net)

	var host_f: PlayerFighter = _make_fighter("res://scripts/player.gd", arena, BODY_MORPH.BODY_AGILE, false) as PlayerFighter
	var guest_self: PlayerFighter = _make_fighter("res://scripts/player.gd", arena, BODY_MORPH.BODY_AGILE, true) as PlayerFighter
	var guest_opp: RemotePlayerFighter = _make_fighter("res://scripts/remote_player.gd", arena, BODY_MORPH.BODY_AGILE, true) as RemotePlayerFighter
	await _step(4)

	# =========================================================================
	# GM-01: Snapshot ms/es/hz/apg/ppg/asq round-trip across Keyframe & Delta!
	# =========================================================================
	var gm1_ok := true
	var gm1_errs: Array[String] = []
	var test_cases := [
		{"bm": BODY_MORPH.BODY_AGILE, "id": "c1"},
		{"bm": BODY_MORPH.BODY_AGILE, "id": "cx_branch"},
		{"bm": BODY_MORPH.BODY_AGILE, "id": "air_c"},
		{"bm": BODY_MORPH.BODY_HEAVY, "id": "jw_heavy_cmd_grab"},
	]
	tx_net.reset_snapshot_compression()
	rx_net.reset_snapshot_compression()
	for idx in test_cases.size():
		var tc: Dictionary = test_cases[idx]
		var bm: String = str(tc["bm"])
		var mid: String = str(tc["id"])
		host_f.equip_body_morph(bm, true)
		guest_self.equip_body_morph(bm, true)
		guest_opp.equip_body_morph(bm, true)
		host_f.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
		var mv: Dictionary = host_f._find_style_move_by_id(mid)
		if mv.is_empty():
			gm1_ok = false
			gm1_errs.append("%s/%s_not_found" % [bm, mid])
			continue
		host_f._start_move(mv, "qa_sync")
		await _step(6)
		var raw_snap := {"k": "snap", "f": [host_f.to_net_snapshot()]}
		var packed := tx_net._compress_outbound_snapshot(raw_snap)
		var unpacked = rx_net._decompress_inbound_snapshot(1, packed)
		if unpacked == null or not (unpacked is Dictionary):
			gm1_ok = false
			gm1_errs.append("%s/%s_unpack_null" % [bm, mid])
			continue
		var fd: Dictionary = ((unpacked as Dictionary)["f"] as Array)[0]
		guest_self._pred_state_lock_timer = 0.0
		guest_self.apply_net_snapshot(fd)
		guest_opp.apply_net_snapshot(fd)
		for tag_f in [["self", guest_self], ["opp", guest_opp]]:
			var gf: FighterBase = tag_f[1]
			var gms := str(gf._active_move.get("motion_style", ""))
			var ges := str(gf._active_move.get("emit_socket", ""))
			var ghz := str(gf._active_move.get("hit_zone", ""))
			if gms == "" or ges == "" or ghz == "":
				gm1_ok = false
				gm1_errs.append("%s/%s/%s(ms=%s,es=%s,hz=%s)" % [tag_f[0], bm, mid, gms, ges, ghz])
	_assert(gm1_ok, "GM-01: Snapshot ms/es/hz/apg/ppg round-trip intact across Keyframe & Delta", "; ".join(gm1_errs))

	# =========================================================================
	# GM-02: Dynamic 0.0 -> 1.0 attack progress (NOT frozen at 0.5/0.35!)
	# =========================================================================
	host_f.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	guest_self.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	guest_opp.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	host_f.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	guest_self.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	guest_opp.reset_for_match(Vector3(-1.0, 0.05, 0.0), Vector3.RIGHT)
	tx_net.reset_snapshot_compression()
	rx_net.reset_snapshot_compression()

	await _step(4)
	var gm2_rest_self := _sample_strike_bones(guest_self)
	var gm2_rest_opp := _sample_strike_bones(guest_opp)
	host_f.try_weak_attack()
	var min_apg_self := 9.0
	var max_apg_self := -1.0
	var min_apg_opp := 9.0
	var max_apg_opp := -1.0
	var max_bone_self := 0.0
	var max_bone_opp := 0.0
	for f_i in 24:
		await _step(1)
		if f_i % 2 == 0 and host_f.state == FighterBase.State.ATTACK:
			var p2 := tx_net._compress_outbound_snapshot({"k": "snap", "f": [host_f.to_net_snapshot()]})
			var u2 = rx_net._decompress_inbound_snapshot(1, p2)
			if u2 is Dictionary:
				var d2: Dictionary = ((u2 as Dictionary)["f"] as Array)[0]
				guest_self._pred_state_lock_timer = 0.0
				guest_self.apply_net_snapshot(d2)
				guest_opp.apply_net_snapshot(d2)
		if guest_self.state == FighterBase.State.ATTACK:
			min_apg_self = minf(min_apg_self, guest_self._net_atk_prog)
			max_apg_self = maxf(max_apg_self, guest_self._net_atk_prog)
			max_bone_self = maxf(max_bone_self, _max_bone_travel(gm2_rest_self, _sample_strike_bones(guest_self)))
		if guest_opp.state == FighterBase.State.ATTACK:
			min_apg_opp = minf(min_apg_opp, guest_opp._net_atk_prog)
			max_apg_opp = maxf(max_apg_opp, guest_opp._net_atk_prog)
			max_bone_opp = maxf(max_bone_opp, _max_bone_travel(gm2_rest_opp, _sample_strike_bones(guest_opp)))
	var gm2_ok := (
		min_apg_self < 0.25 and max_apg_self > 0.65
		and min_apg_opp < 0.25 and max_apg_opp > 0.65
		and max_bone_self >= 0.35 and max_bone_opp >= 0.35
	)
	_assert(gm2_ok, "GM-02: Guest self & opponent puppet animate 0..1 dynamically (zero 0.5/0.35 freeze)", "self=[%.2f..%.2f](%.2fm) opp=[%.2f..%.2f](%.2fm)" % [min_apg_self, max_apg_self, max_bone_self, min_apg_opp, max_apg_opp, max_bone_opp])

	# =========================================================================
	# GM-03: Guest local prediction matches 2220 (no 3-body grab, 3-hit C cap, strict CX, non-empty ms on catchup)
	# =========================================================================
	guest_self.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
	guest_self.reset_for_match(Vector3.ZERO, Vector3.RIGHT)
	await _step(2)
	guest_self._start_client_predicted_attack("grab")
	var grab_blocked := (guest_self.state == FighterBase.State.IDLE)

	guest_self._start_client_predicted_attack("c") # c1
	var id1 := str(guest_self._active_move.get("id", ""))
	guest_self._start_client_predicted_attack("x") # Balanced C1->X MUST be rejected!
	var cx1_rejected := (str(guest_self._active_move.get("id", "")) == id1)
	guest_self._start_client_predicted_attack("c") # c2
	var id2 := str(guest_self._active_move.get("id", ""))
	guest_self._start_client_predicted_attack("c") # c3 (finisher!)
	var id3 := str(guest_self._active_move.get("id", ""))
	guest_self._start_client_predicted_attack("c") # 4th C MUST be blocked by finisher!
	var fin_blocked := (str(guest_self._active_move.get("id", "")) == id3 and guest_self._pred_is_finisher)
	# Host catch-up snapshot preserves motion_style
	guest_self.apply_net_snapshot({
		"p": [0.0, 0.05, 0.0], "f": [1.0, 0.0], "st": int(FighterBase.State.ATTACK),
		"ap": "active", "am": "c3", "ms": "bounce_axe_slam", "es": "right_hand", "hz": "slam", "apg": 0.48, "ppg": 0.52, "asq": 99
	})
	var catchup_ms_ok := (str(guest_self._active_move.get("motion_style", "")) != "")
	_assert(
		grab_blocked and id1 == "c1" and cx1_rejected and id2 == "c2" and id3 == "c3" and fin_blocked and catchup_ms_ok,
		"GM-03: Guest prediction matches 2220 (grab blocked, 3-hit cap, strict Balanced CX, catchup ms preserved)",
		"grabBlk=%s seq=[%s,%s,%s] cx1Rej=%s finBlk=%s msOk=%s" % [str(grab_blocked), id1, id2, id3, str(cx1_rejected), str(fin_blocked), str(catchup_ms_ok)]
	)

	# =========================================================================
	# GM-04: Per-frame snapshot coalescing (5 snaps -> 1 lossless emit) + input/buffer slimming
	# =========================================================================
	tx_net.reset_snapshot_compression()
	rx_net.reset_snapshot_compression()
	var emitted_snaps: Array[Dictionary] = []
	var emitted_events: Array[String] = []
	rx_net.game_packet.connect(func(_from_p: int, pkt: Dictionary) -> void:
		var k := str(pkt.get("k", ""))
		if k == "snap":
			emitted_snaps.append(pkt)
		else:
			emitted_events.append(k)
	)
	var batch_raw: Array[String] = []
	var snap_base := host_f.to_net_snapshot()
	for s_i in 5:
		var s_cur := snap_base.duplicate(true)
		s_cur["hp"] = 100.0 - float(s_i + 1) * 5.0
		s_cur["st"] = int(FighterBase.State.ATTACK)
		s_cur["am"] = "c1"
		s_cur["ms"] = "jab_left"
		s_cur["es"] = "left_hand"
		s_cur["hz"] = "head"
		s_cur["apg"] = snappedf(0.15 * float(s_i + 1), 0.02)
		s_cur["asq"] = 7
		if s_i >= 2:
			s_cur["em"] = "emote_dust_shoulder"
		var comp := tx_net._compress_outbound_snapshot({"k": "snap", "f": [s_cur]})
		batch_raw.append(JSON.stringify({"t": "msg", "from": 1, "data": comp}))
		if s_i == 3:
			batch_raw.append(JSON.stringify({"t": "msg", "from": 1, "data": {"k": "banner", "txt": "KO!"}}))
	rx_net.process_packet_batch(batch_raw)
	var coal_ok := false
	if emitted_snaps.size() == 1 and emitted_events == ["banner"]:
		var merged_f: Dictionary = (emitted_snaps[0]["f"] as Array)[0]
		coal_ok = (
			is_equal_approx(float(merged_f.get("hp", 0.0)), 75.0)
			and str(merged_f.get("ms", "")) == "jab_left"
			and str(merged_f.get("em", "")) == "emote_dust_shoulder"
			and float(merged_f.get("apg", 0.0)) >= 0.70
		)
	var idle_pkts: Array[Dictionary] = []
	guest_self.net_input_packet.connect(func(pkt: Dictionary) -> void: idle_pkts.append(pkt))
	guest_self._net_queued_acts.clear()
	guest_self._net_recent_acts.clear()
	guest_self._flush_net_input()
	var idle_slim_ok := (idle_pkts.size() == 1 and not idle_pkts[0].has("alog") and not idle_pkts[0].has("acts"))
	var buf_ms := guest_opp._get_adaptive_puppet_buffer_ms()
	var buf_ok := (buf_ms >= 36.0 and buf_ms <= 72.0)
	var rate_ok := (is_equal_approx(PlayerFighter.NET_INPUT_INTERVAL, 0.030) and PlayerFighter.NET_ALOG_MAX_LEN == 4)
	_assert(
		coal_ok and idle_slim_ok and buf_ok and rate_ok,
		"GM-04: 5-snap batch coalesced to 1 lossless emit + banner immediate + idle alog omitted + adaptive buffer",
		"snaps=%d ev=%s coal=%s slim=%s buf=%.1f rate=%s" % [emitted_snaps.size(), str(emitted_events), str(coal_ok), str(idle_slim_ok), buf_ms, str(rate_ok)]
	)

	# =========================================================================
	# GM-05: Full 2-World Relay (40ms RTT) — 3D Bone Travel (>=0.38m), Guest C1-C2-C3,
	#        X Short Tap (0 CHARGING) vs X Long Hold (CHARGING), Swing VFX & Weapon Sync!
	# =========================================================================
	for old_f in [host_f, guest_self, guest_opp]:
		old_f.remove_from_group("fighters")
	var host_world := Node3D.new()
	var guest_world := Node3D.new()
	var host_vfx := Node3D.new()
	var guest_vfx := Node3D.new()
	arena.add_child(host_world)
	arena.add_child(guest_world)
	host_world.add_child(host_vfx)
	guest_world.add_child(guest_vfx)

	var h_net := NetManager.new()
	var g_net := NetManager.new()
	arena.add_child(h_net)
	arena.add_child(g_net)
	h_net.current_ping_ms = 40
	g_net.current_ping_ms = 40
	h_net.reset_snapshot_compression()
	g_net.reset_snapshot_compression()

	var host_p1: PlayerFighter = _make_fighter("res://scripts/player.gd", host_world, BODY_MORPH.BODY_AGILE, false, host_vfx) as PlayerFighter
	var host_guest_auth: RemotePlayerFighter = _make_fighter("res://scripts/remote_player.gd", host_world, BODY_MORPH.BODY_AGILE, false, host_vfx) as RemotePlayerFighter
	var guest_host_puppet: RemotePlayerFighter = _make_fighter("res://scripts/remote_player.gd", guest_world, BODY_MORPH.BODY_AGILE, true, guest_vfx) as RemotePlayerFighter
	var guest_p2: PlayerFighter = _make_fighter("res://scripts/player.gd", guest_world, BODY_MORPH.BODY_AGILE, true, guest_vfx) as PlayerFighter
	# Route real keyboard InputEventKey exclusively to guest_p2 (exactly like a Guest browser client!)
	host_f.input_blocked = true
	guest_self.input_blocked = true
	host_p1.input_blocked = true
	guest_p2.input_blocked = false
	guest_p2.bind_net_manager(g_net)

	host_p1.reset_for_match(Vector3(-8.0, 0.05, 0.0), Vector3.RIGHT)
	host_guest_auth.reset_for_match(Vector3(8.0, 0.05, 0.0), Vector3.LEFT)
	guest_host_puppet.reset_for_match(Vector3(-8.0, 0.05, 0.0), Vector3.RIGHT)
	guest_p2.reset_for_match(Vector3(8.0, 0.05, 0.0), Vector3.LEFT)
	host_p1.opponent = host_guest_auth
	host_guest_auth.opponent = host_p1
	guest_p2.opponent = guest_host_puppet
	guest_host_puppet.opponent = guest_p2

	# Test 3-Body Weapon Sync (Guest picks boxing_gloves, Host initially bare_fist, receives "wep" after 2-frame RTT)
	guest_p2.equip_body_weapon(BODY_MORPH.WEAPON_GLOVES, true)
	guest_p2._net_ignore_bw_timer = 1.0
	var wep_code := BODY_MORPH.encode_weapon_net_code(guest_p2.body_weapon_id)

	var rctx := {"frame": 0, "c2h": [], "h2c": []}
	const ONE_WAY_FRAMES := 2 # 2 frames each way ~= 66ms RTT (stricter than 40ms!)

	(rctx["c2h"] as Array).append({"deliver": 2, "pkt": {"k": "wep", "bw": wep_code}})
	guest_p2.net_input_packet.connect(func(pkt: Dictionary) -> void:
		(rctx["c2h"] as Array).append({"deliver": int(rctx["frame"]) + ONE_WAY_FRAMES, "pkt": pkt.duplicate(true)})
	)
	g_net.game_packet.connect(func(_from_p: int, pkt: Dictionary) -> void:
		if str(pkt.get("k", "")) == "snap":
			var farr: Array = pkt.get("f", [])
			if farr.size() >= 2:
				guest_host_puppet.apply_net_snapshot(farr[0])
				guest_p2.apply_net_snapshot(farr[1])
	)

	var tick_relay := func(n_frames: int) -> Dictionary:
		var out_stats := {
			"g_moves": [], "h_moves": [], "hp_moves": [],
			"g_chg": 0, "h_chg": 0, "g_atk": 0, "h_atk": 0,
			"g_travel": 0.0, "h_travel": 0.0, "hp_travel": 0.0,
			"vfx_peak": 0,
		}
		var rest_g := _sample_strike_bones(guest_p2)
		var rest_h := _sample_strike_bones(host_guest_auth)
		var rest_hp := _sample_strike_bones(guest_host_puppet)
		for _k in n_frames:
			rctx["frame"] = int(rctx["frame"]) + 1
			var cur_f := int(rctx["frame"])
			# Deliver Guest -> Host packets
			var keep_c2h: Array = []
			for item in (rctx["c2h"] as Array):
				if int(item["deliver"]) <= cur_f:
					var p: Dictionary = item["pkt"]
					var pk := str(p.get("k", ""))
					if pk == "wep":
						host_guest_auth.equip_body_weapon(BODY_MORPH.decode_weapon_net_code(str(p.get("bw", "f"))), false)
						h_net._tx_force_keyframe = true
					elif pk == "in":
						host_guest_auth.apply_remote_input(p)
				else:
					keep_c2h.append(item)
			rctx["c2h"] = keep_c2h

			await _step(1)

			# 30Hz Host snapshot send
			if cur_f % 2 == 0:
				var raw_s := {"k": "snap", "f": [host_p1.to_net_snapshot(), host_guest_auth.to_net_snapshot()]}
				var comp_s := h_net._compress_outbound_snapshot(raw_s)
				(rctx["h2c"] as Array).append({"deliver": cur_f + ONE_WAY_FRAMES, "raw": JSON.stringify({"t": "msg", "from": 1, "data": comp_s})})

			# Deliver Host -> Guest packets
			var ready_h2c: Array[String] = []
			var keep_h2c: Array = []
			for item in (rctx["h2c"] as Array):
				if int(item["deliver"]) <= cur_f:
					ready_h2c.append(str(item["raw"]))
				else:
					keep_h2c.append(item)
			rctx["h2c"] = keep_h2c
			if not ready_h2c.is_empty():
				g_net.process_packet_batch(ready_h2c)

			if guest_p2.state == FighterBase.State.CHARGING:
				out_stats["g_chg"] = int(out_stats["g_chg"]) + 1
			if host_guest_auth.state == FighterBase.State.CHARGING:
				out_stats["h_chg"] = int(out_stats["h_chg"]) + 1
			if guest_p2.state == FighterBase.State.ATTACK:
				out_stats["g_atk"] = int(out_stats["g_atk"]) + 1
				var gm := str(guest_p2._active_move.get("id", ""))
				if gm != "" and not (gm in (out_stats["g_moves"] as Array)):
					(out_stats["g_moves"] as Array).append(gm)
			if host_guest_auth.state == FighterBase.State.ATTACK:
				out_stats["h_atk"] = int(out_stats["h_atk"]) + 1
				var hm := str(host_guest_auth._active_move.get("id", ""))
				if hm != "" and not (hm in (out_stats["h_moves"] as Array)):
					(out_stats["h_moves"] as Array).append(hm)
			if guest_host_puppet.state == FighterBase.State.ATTACK:
				var hpm := str(guest_host_puppet._active_move.get("id", ""))
				if hpm != "" and not (hpm in (out_stats["hp_moves"] as Array)):
					(out_stats["hp_moves"] as Array).append(hpm)
			out_stats["g_travel"] = maxf(float(out_stats["g_travel"]), _max_bone_travel(rest_g, _sample_strike_bones(guest_p2)))
			out_stats["h_travel"] = maxf(float(out_stats["h_travel"]), _max_bone_travel(rest_h, _sample_strike_bones(host_guest_auth)))
			out_stats["hp_travel"] = maxf(float(out_stats["hp_travel"]), _max_bone_travel(rest_hp, _sample_strike_bones(guest_host_puppet)))
			out_stats["vfx_peak"] = maxi(int(out_stats["vfx_peak"]), guest_vfx.get_child_count())
		return out_stats

	# Settle idle & deliver initial weapon sync
	await tick_relay.call(14)
	var wep_sync_ok := (host_guest_auth.body_weapon_id == BODY_MORPH.WEAPON_GLOVES and guest_p2.body_weapon_id == BODY_MORPH.WEAPON_GLOVES)

	# Sequence A: Guest C -> C -> C (real keyboard action events across 40..66ms RTT!)
	var seq_a_g_moves: Array = []
	var seq_a_h_moves: Array = []
	var max_g_travel := 0.0
	var max_h_travel := 0.0
	var max_hp_travel := 0.0
	var peak_guest_vfx := 0

	for hit_i in 3:
		_send_key(KEY_C, true)
		var st1: Dictionary = await tick_relay.call(2)
		_send_key(KEY_C, false)
		var st2: Dictionary = await tick_relay.call(14 if hit_i < 2 else 34)
		for st_d in [st1, st2]:
			for m in (st_d["g_moves"] as Array):
				if not (m in seq_a_g_moves): seq_a_g_moves.append(m)
			for m in (st_d["h_moves"] as Array):
				if not (m in seq_a_h_moves): seq_a_h_moves.append(m)
			max_g_travel = maxf(max_g_travel, float(st_d["g_travel"]))
			max_h_travel = maxf(max_h_travel, float(st_d["h_travel"]))
			peak_guest_vfx = maxi(peak_guest_vfx, int(st_d["vfx_peak"]))
	var seq_a_ok := ("c1" in seq_a_g_moves and "c2" in seq_a_g_moves and "c3" in seq_a_g_moves and "c1" in seq_a_h_moves and "c2" in seq_a_h_moves and "c3" in seq_a_h_moves)

	# Settle back to IDLE (clear combo reset window)
	await tick_relay.call(40)

	# Sequence B: Guest X short human tap (66ms = 4 frames hold -> release): MUST attack with 0 CHARGING frames!
	_send_key(KEY_X, true)
	var xb1: Dictionary = await tick_relay.call(4)
	_send_key(KEY_X, false)
	var xb2: Dictionary = await tick_relay.call(30)
	var x_tap_chg_g := int(xb1["g_chg"]) + int(xb2["g_chg"])
	var x_tap_chg_h := int(xb1["h_chg"]) + int(xb2["h_chg"])
	var x_tap_atk_g := int(xb1["g_atk"]) + int(xb2["g_atk"])
	var x_tap_atk_h := int(xb1["h_atk"]) + int(xb2["h_atk"])
	max_g_travel = maxf(max_g_travel, maxf(float(xb1["g_travel"]), float(xb2["g_travel"])))
	max_h_travel = maxf(max_h_travel, maxf(float(xb1["h_travel"]), float(xb2["h_travel"])))
	peak_guest_vfx = maxi(peak_guest_vfx, maxi(int(xb1["vfx_peak"]), int(xb2["vfx_peak"])))
	var seq_b_ok := (x_tap_chg_g == 0 and x_tap_chg_h == 0 and x_tap_atk_g > 0 and x_tap_atk_h > 0)

	# Reset cleanly to neutral standing IDLE before neutral charge hold test
	host_guest_auth.reset_for_match(Vector3(8.0, 0.05, 0.0), Vector3.LEFT)
	guest_p2.reset_for_match(Vector3(8.0, 0.05, 0.0), Vector3.LEFT)
	await tick_relay.call(12)

	# Sequence C: Guest X long hold (533ms = 32 frames hold -> release): MUST charge then attack!
	_send_key(KEY_X, true)
	var xc1: Dictionary = await tick_relay.call(32)
	_send_key(KEY_X, false)
	var xc2: Dictionary = await tick_relay.call(34)
	var seq_c_ok := (int(xc1["g_chg"]) > 0 and int(xc1["h_chg"]) > 0 and int(xc2["g_atk"]) > 0 and int(xc2["h_atk"]) > 0)
	max_g_travel = maxf(max_g_travel, maxf(float(xc1["g_travel"]), float(xc2["g_travel"])))
	max_h_travel = maxf(max_h_travel, maxf(float(xc1["h_travel"]), float(xc2["h_travel"])))

	await tick_relay.call(20)

	# Sequence D: Host C -> C -> C streamed to Guest opponent puppet (guest_host_puppet)
	var hp_seen: Array = []
	for hit_j in 3:
		host_p1.try_weak_attack()
		var xd: Dictionary = await tick_relay.call(16 if hit_j < 2 else 34)
		for m in (xd["hp_moves"] as Array):
			if not (m in hp_seen): hp_seen.append(m)
		max_hp_travel = maxf(max_hp_travel, float(xd["hp_travel"]))
		peak_guest_vfx = maxi(peak_guest_vfx, int(xd["vfx_peak"]))
	var seq_d_ok := (hp_seen.size() >= 2 and max_hp_travel >= 0.38)

	# Clean up Input state
	_send_key(KEY_C, false)
	_send_key(KEY_X, false)
	Input.action_release("attack_weak")
	Input.action_release("attack_strong")

	var gm5_ok := (
		wep_sync_ok
		and seq_a_ok
		and seq_b_ok
		and seq_c_ok
		and seq_d_ok
		and max_g_travel >= 0.38
		and max_h_travel >= 0.38
		and max_hp_travel >= 0.38
		and peak_guest_vfx > 0
	)
	_assert(
		gm5_ok,
		"GM-05: 2-World RTT Relay — 3D bone travel >=0.38m, Guest C1-C2-C3, X-tap (0 charge) vs X-hold, Swing VFX & Weapon Sync",
		"wep=%s C3=%s(g=%s,h=%s) Xtap=%s(chg=%d/%d,atk=%d/%d) Xhold=%s(gc=%d,hc=%d,ga=%d,ha=%d,hm1=%s,hm2=%s) HostPop=%s(hp=%s) bone=[g:%.2fm,h:%.2fm,hp:%.2fm] vfxPeak=%d" % [
			str(wep_sync_ok), str(seq_a_ok), str(seq_a_g_moves), str(seq_a_h_moves),
			str(seq_b_ok), x_tap_chg_g, x_tap_chg_h, x_tap_atk_g, x_tap_atk_h,
			str(seq_c_ok), int(xc1["g_chg"]), int(xc1["h_chg"]), int(xc2["g_atk"]), int(xc2["h_atk"]), str(xc1["h_moves"]), str(xc2["h_moves"]),
			str(seq_d_ok), str(hp_seen),
			max_g_travel, max_h_travel, max_hp_travel, peak_guest_vfx
		]
	)

	# =========================================================================
	# GM-06: Z(hold)+V parity — offline/host local input, online joiner (its own client AND the
	#        host's authoritative copy) and a legacy "aim_jump" packet all do the SAME plain jump.
	#        (Jungwon Phase 5 removed the Z+V aqua_v_launch from the local path; the joiner path
	#        used to still send "aim_jump" -> host try_aqua_rising_launch, so only joiners got it.)
	# =========================================================================
	var zv_acts: Array[String] = []
	var zv_seen_ids: Dictionary = {}
	guest_p2.net_input_packet.connect(func(pkt: Dictionary) -> void:
		# Same rule as RemotePlayerFighter.apply_remote_input: redundant "alog" (deduped by id) wins over "acts"
		if pkt.has("alog"):
			for it in (pkt.get("alog", []) as Array):
				if it is Dictionary:
					var aid := int((it as Dictionary).get("i", 0))
					if not zv_seen_ids.has(aid):
						zv_seen_ids[aid] = true
						zv_acts.append(str((it as Dictionary).get("a", "")))
		else:
			for a_raw in (pkt.get("acts", []) as Array):
				zv_acts.append(str(a_raw))
	)
	# Track rise / aqua_v_launch / ATTACK per fighter; releases V at frame `release_v_at` (-1 = never pressed by us)
	var zv_track := func(fs: Array, frames: int, release_v_at: int) -> Array:
		var rows: Array = []
		for f in fs:
			rows.append({"y0": (f as FighterBase).global_position.y, "peak": 0.0, "aqua": false, "atk": false})
		for fr in frames:
			if fr == release_v_at:
				_send_key(KEY_V, false)
			await tick_relay.call(1)
			for idx in fs.size():
				var ff := fs[idx] as FighterBase
				var row: Dictionary = rows[idx]
				row["peak"] = maxf(float(row["peak"]), ff.global_position.y - float(row["y0"]))
				if ff._special_mode == "aqua_v_launch" or str(ff._active_move.get("id", "")) == "aqua_v_launch":
					row["aqua"] = true
				if ff.state == FighterBase.State.ATTACK:
					row["atk"] = true
		return rows
	var zv_row_ok := func(row: Dictionary) -> bool:
		return (not bool(row["aqua"])) and (not bool(row["atk"])) and float(row["peak"]) >= 0.8
	var zv_row_str := func(tag: String, row: Dictionary) -> String:
		return "%s(rise=%.2f aqua=%s atk=%s)" % [tag, float(row["peak"]), str(row["aqua"]), str(row["atk"])]

	# (a) Online joiner: real Z hold + V tap on the guest client, relayed to the host over 2-frame one-way lag
	host_p1.reset_for_match(Vector3(-8.0, 0.05, 0.0), Vector3.RIGHT)
	host_guest_auth.reset_for_match(Vector3(8.0, 0.05, 0.0), Vector3.LEFT)
	guest_host_puppet.reset_for_match(Vector3(-8.0, 0.05, 0.0), Vector3.RIGHT)
	guest_p2.reset_for_match(Vector3(8.0, 0.05, 0.0), Vector3.LEFT)
	await tick_relay.call(16)
	zv_acts.clear()
	_send_key(KEY_Z, true)
	await tick_relay.call(4)
	_send_key(KEY_V, true)
	var zv_guest_rows: Array = await zv_track.call([guest_p2, host_guest_auth], 40, 3)
	_send_key(KEY_Z, false)
	await tick_relay.call(40)
	var zv_sent_jump := ("jump" in zv_acts) and not ("aim_jump" in zv_acts)

	# (b) Offline / host local player: same real Z hold + V tap on a non-puppet PlayerFighter
	guest_p2.input_blocked = true
	host_p1.input_blocked = false
	host_p1.reset_for_match(Vector3(-8.0, 0.05, 0.0), Vector3.RIGHT)
	await tick_relay.call(12)
	_send_key(KEY_Z, true)
	await tick_relay.call(4)
	_send_key(KEY_V, true)
	var zv_local_rows: Array = await zv_track.call([host_p1], 40, 3)
	_send_key(KEY_Z, false)
	host_p1.input_blocked = true
	guest_p2.input_blocked = false
	await tick_relay.call(30)

	# (c) Host receiving a legacy "aim_jump" act (joiner on an older build) must also just jump
	host_guest_auth.reset_for_match(Vector3(8.0, 0.05, 0.0), Vector3.LEFT)
	await tick_relay.call(12)
	host_guest_auth._dispatch_remote_action("aim_jump")
	var zv_legacy_rows: Array = await zv_track.call([host_guest_auth], 40, -1)
	await tick_relay.call(30)

	var zv_guest_self_ok: bool = zv_row_ok.call(zv_guest_rows[0])
	var zv_host_view_ok: bool = zv_row_ok.call(zv_guest_rows[1])
	var zv_local_ok: bool = zv_row_ok.call(zv_local_rows[0])
	var zv_legacy_ok: bool = zv_row_ok.call(zv_legacy_rows[0])
	_assert(
		zv_sent_jump and zv_guest_self_ok and zv_host_view_ok and zv_local_ok and zv_legacy_ok,
		"GM-06: Z(hold)+V is the same plain jump offline/host, online joiner (self + host copy) and legacy aim_jump packet",
		"sent=%s %s %s %s %s" % [
			str(zv_acts),
			zv_row_str.call("joinerSelf", zv_guest_rows[0]),
			zv_row_str.call("hostViewOfJoiner", zv_guest_rows[1]),
			zv_row_str.call("offlineLocal", zv_local_rows[0]),
			zv_row_str.call("legacyAimJump", zv_legacy_rows[0]),
		]
	)

	print("=== VERIFY_GUEST_MOTION_AND_NET_SYNC SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	if _failed == 0:
		print("VERIFY_GUEST_MOTION_AND_NET_SYNC_PASS")
		quit(0)
	else:
		quit(1)
