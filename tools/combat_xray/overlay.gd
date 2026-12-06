extends SceneTree
## HeroCraft Combat X-Ray — Stage 2 Orthographic 2-Cut Overlay Renderer (Vulkan Forward+)
## Single Source of Truth: renders ALL 4 real hitbox shapes (`capsule`, `sphere`, `line`, `disk`)
## directly from `p.get_last_executed_hitbox_spec()` / `p.get_hitbox_xray_spec(mv, sm)`.
##
## Usage (user args after `--`):
##   --moves-tsv <path>           TSV listing threshold-exceeding moves (`body\tweapon\tmove[\tscen\tcast\toverlay_d]`)
##   --out-dir <path>             Output directory for 2-cut PNGs (default outside repo)
##   --selftest-missing-private   Fail-fast self-test
##   Or env var HEROCRAFT_XRAY_MOVES_FILTER (TSV path or newline-separated `body\tweapon\tmove` rows)
##   Or explicit positional items `"body,weapon,scen,cast,d"`

const DEFAULT_OUT_BASE := "C:/dev/emped_videos/combat_xray"
const SCENS := ["C", "X", "DC", "DX", "JC", "JX", "ZC", "ZX", "ZXC"]
const SOCKS := ["right_hand", "left_hand", "right_foot", "left_foot", "weapon_tip"]
const F := Vector3(1.0, 0.0, 0.0)

const REQUIRED_PLAYER_PRIVATES := [
	"_active_move",
	"_special_mode",
	"_attack_phase",
	"_attack_elapsed",
	"_attack_cast_seq",
	"_attack_hit_done",
	"_multi_hit_stage",
	"_attack_landed_this_move",
	"sd_rig",
]

const REQUIRED_RIG_PRIVATES := [
	"_current_anim",
	"_anim_player",
]

var p: CharacterBody3D
var e: CharacterBody3D
var base: Vector3
var cam: Camera3D
var markers: Array[Node] = []
var r_t := 0.33
var h_t := 1.72
var out_dir := ""
var _fatal_triggered := false
var _saved_png_count := 0
var _move_lookup_cache := {} # "body|weapon" -> {move_id: {"scen": ..., "cast": ..., "overlay_d": ...}}


func _init() -> void:
	_run()


func _find_all(n: Node, pred: Callable, acc: Array) -> Array:
	if pred.call(n):
		acc.append(n)
	for c in n.get_children():
		_find_all(c, pred, acc)
	return acc


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _ticks(n: int) -> void:
	for _i in n:
		await physics_frame


func _timestamp_tag() -> String:
	return Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")


func _normalize_body(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	if s == "agile":
		return "body_agile"
	if s == "balanced":
		return "body_balanced"
	if s == "heavy":
		return "body_heavy"
	return s


func _fail_fatal(msg: String) -> void:
	_fatal_triggered = true
	printerr(msg)
	quit(1)


func _prop_names_set(obj: Object) -> Dictionary:
	var out := {}
	if obj == null:
		return out
	for pd in obj.get_property_list():
		out[str(pd.get("name", ""))] = true
	return out


func _assert_required_privates(target: Object) -> bool:
	if target == null:
		_fail_fatal("XRAY_FATAL_MISSING_PRIVATE: player")
		return false
	var p_props := _prop_names_set(target)
	for field in REQUIRED_PLAYER_PRIVATES:
		if not p_props.has(field) or target.get(field) == null:
			_fail_fatal("XRAY_FATAL_MISSING_PRIVATE: %s" % field)
			return false
	var rig: Variant = target.get("sd_rig")
	if rig == null or not (rig is Object):
		_fail_fatal("XRAY_FATAL_MISSING_PRIVATE: sd_rig")
		return false
	var rig_obj := rig as Object
	var r_props := _prop_names_set(rig_obj)
	for rfield in REQUIRED_RIG_PRIVATES:
		if not r_props.has(rfield) or rig_obj.get(rfield) == null:
			_fail_fatal("XRAY_FATAL_MISSING_PRIVATE: sd_rig.%s" % rfield)
			return false
	return true


func _parse_moves_tsv_text(txt: String) -> Array[Dictionary]:
	var items: Array[Dictionary] = []
	for raw_line in txt.split("\n"):
		var line := raw_line.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var cols := line.split("\t")
		if cols.size() < 3:
			continue
		if cols[0].to_lower() in ["body", "rank"]:
			continue
		var body := _normalize_body(cols[0])
		var wep := cols[1].strip_edges()
		var mv_id := cols[2].strip_edges()
		var scen := cols[3].strip_edges() if cols.size() >= 4 else ""
		var cast_i := int(cols[4].strip_edges()) if (cols.size() >= 5 and cols[4].strip_edges().is_valid_int()) else -1
		var ov_d := float(cols[5].strip_edges()) if (cols.size() >= 6 and cols[5].strip_edges().is_valid_float()) else -1.0
		items.append({
			"body": body,
			"weapon": wep,
			"move": mv_id,
			"scen": scen,
			"cast": cast_i,
			"d": ov_d,
		})
	return items


func _load_items(args: PackedStringArray) -> Dictionary:
	var cfg := {
		"out_dir": "",
		"moves_tsv": "",
		"selftest_missing_private": false,
		"items": [] as Array[Dictionary],
	}
	var i := 0
	while i < args.size():
		var tok := str(args[i])
		if tok == "--selftest-missing-private":
			cfg["selftest_missing_private"] = true
		elif tok == "--moves-tsv" and i + 1 < args.size():
			i += 1
			cfg["moves_tsv"] = str(args[i]).replace("\\", "/")
		elif tok == "--out-dir" and i + 1 < args.size():
			i += 1
			cfg["out_dir"] = str(args[i]).replace("\\", "/")
		elif not tok.begins_with("--"):
			var parts := tok.split(",")
			if parts.size() >= 5:
				(cfg["items"] as Array[Dictionary]).append({
					"body": _normalize_body(parts[0]),
					"weapon": parts[1].strip_edges(),
					"move": "",
					"scen": parts[2].strip_edges(),
					"cast": int(parts[3].strip_edges()),
					"d": float(parts[4].strip_edges()),
				})
		i += 1

	var moves_tsv := str(cfg["moves_tsv"])
	if moves_tsv != "":
		var fa := FileAccess.open(moves_tsv, FileAccess.READ)
		if fa == null:
			_fail_fatal("XRAY_FATAL_IO: cannot open --moves-tsv %s" % moves_tsv)
			return cfg
		var parsed := _parse_moves_tsv_text(fa.get_as_text())
		fa.close()
		(cfg["items"] as Array[Dictionary]).append_array(parsed)
	else:
		var env_filter := OS.get_environment("HEROCRAFT_XRAY_MOVES_FILTER").strip_edges()
		if env_filter != "":
			if FileAccess.file_exists(env_filter):
				var fe := FileAccess.open(env_filter, FileAccess.READ)
				if fe != null:
					(cfg["items"] as Array[Dictionary]).append_array(_parse_moves_tsv_text(fe.get_as_text()))
					fe.close()
			else:
				(cfg["items"] as Array[Dictionary]).append_array(_parse_moves_tsv_text(env_filter))

	if str(cfg["out_dir"]) == "":
		cfg["out_dir"] = "%s/%s/overlays" % [DEFAULT_OUT_BASE, _timestamp_tag()]
	return cfg


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var cfg := _load_items(args)
	await process_frame

	if _fatal_triggered:
		return

	if bool(cfg["selftest_missing_private"]):
		var probe := Node.new()
		_assert_required_privates(probe)
		probe.free()
		return

	out_dir = str(cfg["out_dir"])
	var items: Array[Dictionary] = cfg["items"]
	if items.is_empty():
		print("XRAY_OVERLAY_DONE count=0 (no moves requested)")
		quit(0)
		return

	DirAccess.make_dir_recursive_absolute(out_dir)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))

	var btns: Array = []
	for _w in 240:
		await process_frame
		if _w >= 20:
			btns = _find_all(
				root,
				func(n: Node) -> bool: return n is Button and (n as Button).text.begins_with("▶ 바로 대전") and (n as Button).is_visible_in_tree(),
				[]
			)
			if not btns.is_empty():
				break
	if btns.is_empty():
		_fail_fatal("XRAY_FATAL_NO_BATTLE_BUTTON: Lobby battle button not found")
		return
	(btns[0] as Button).pressed.emit()
	await _frames(60)

	for f in _find_all(root, func(n: Node) -> bool: return n is CharacterBody3D and n.get("body_morph_id") != null, []):
		var scr: Script = (f as Node).get_script() as Script
		if scr != null and scr.resource_path.ends_with("player.gd"):
			p = f
		else:
			e = f
	if p == null or e == null:
		_fail_fatal("XRAY_FATAL_NO_FIGHTERS: player or dummy missing")
		return

	for ui in _find_all(root, func(n: Node) -> bool: return n is CanvasLayer, []):
		(ui as CanvasLayer).visible = false
	await _frames(30)

	if not _assert_required_privates(p):
		return

	for _s in 400:
		if p.is_on_floor() and int(p.state) == 0 and absf(p.velocity.y) < 0.05:
			break
		await physics_frame
	base = p.global_position

	for cs in _find_all(e, func(n: Node) -> bool: return n is CollisionShape3D, []):
		var sh: Shape3D = (cs as CollisionShape3D).shape
		if sh is CapsuleShape3D:
			r_t = (sh as CapsuleShape3D).radius
			h_t = (sh as CapsuleShape3D).height

	physics_interpolation = false
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.global_position = base + Vector3(0.0, 0.0, 30.0)

	cam = Camera3D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.8

	var active_body := ""
	var active_wep := ""
	for it in items:
		var body := str(it["body"])
		var wep := str(it["weapon"])
		if body != active_body or wep != active_wep:
			p.equip_body_morph(body, true)
			p.equip_body_weapon(wep, true)
			await _frames(30)
			if not _assert_required_privates(p):
				return
			active_body = body
			active_wep = wep

		var scen := str(it["scen"])
		var want_cast := int(it["cast"])
		var d := float(it["d"])
		var mv_id := str(it["move"])
		if scen == "" or want_cast < 1:
			var resolved := await _discover_move_binding(body, wep, mv_id)
			if _fatal_triggered:
				return
			if resolved.is_empty():
				print("XRAY_OVERLAY skip unresolved move %s/%s/%s" % [body, wep, mv_id])
				continue
			scen = str(resolved["scen"])
			want_cast = int(resolved["cast"])
			if d < 0.0:
				d = float(resolved["overlay_d"])
		if d < 0.0:
			d = 0.0

		await _render_item(body, wep, scen, want_cast, d, mv_id)
		if _fatal_triggered:
			return

	print("XRAY_OVERLAY_DONE pngs=%d out=%s" % [_saved_png_count, out_dir])
	quit(0)


func _discover_move_binding(body: String, wep: String, mv_id: String) -> Dictionary:
	var cache_key := "%s|%s" % [body, wep]
	if not _move_lookup_cache.has(cache_key):
		var map := {}
		for sc in SCENS:
			var info_tmp := {}
			var log_tmp: Array = await _play(sc, 0.0, 1, {}, "discover", info_tmp, true)
			var seen_casts: Dictionary = info_tmp.get("all_casts", {}) as Dictionary
			for c_idx in seen_casts.keys():
				var c_data := seen_casts[c_idx] as Dictionary
				var cid := str(c_data.get("id", ""))
				if cid != "" and not map.has(cid):
					map[cid] = {
						"scen": sc,
						"cast": int(c_idx),
						"overlay_d": float(c_data.get("overlay_d", 1.8)),
					}
			if log_tmp.is_empty():
				pass
		_move_lookup_cache[cache_key] = map
	var cached := _move_lookup_cache[cache_key] as Dictionary
	return cached.get(mv_id, {}) as Dictionary


func _reset_player() -> void:
	p._force_recover_to_idle("xray_overlay")
	p.global_position = base
	p.velocity = Vector3.ZERO
	p.knockback_vel = Vector3.ZERO
	p.facing_dir = F
	p._update_visual_facing()
	p.mp = p.max_mp
	p.hp = p.max_hp
	p._combo_step = 0
	p._combo_kind = ""
	p._combo_reset_timer = 0.0
	p._hitstop_timer = 0.0


func _reset_dummy(pos: Vector3) -> void:
	e._force_recover_to_idle("xray_overlay")
	e._reset_victim_combo_state()
	e.global_position = pos
	e.velocity = Vector3.ZERO
	e.knockback_vel = Vector3.ZERO
	e.facing_dir = -F
	e._update_visual_facing()
	e.hp = e.max_hp
	e.invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0


func _inputs(sc: String, k: int, st: int, mid: String, c_started: int) -> void:
	match sc:
		"C":
			if k == 0:
				p.try_weak_attack()
			elif k % 3 == 0 and st == 4 and mid in ["c1", "c2"] and c_started < 3:
				p.try_weak_attack()
		"X":
			if k == 0:
				p.try_strong_attack()
		"DC", "DX":
			if k == 0:
				Input.action_press("move_right")
				Input.action_press("dash")
				p.start_dash()
			elif k == 8:
				if sc == "DC":
					p.try_weak_attack()
				else:
					p.try_strong_attack()
			elif k == 9:
				Input.action_release("move_right")
				Input.action_release("dash")
		"JC":
			if k == 0:
				p.try_jump()
			elif k == 12:
				p.try_weak_attack()
		"JX":
			if k == 0:
				p.try_jump()
			elif k == 12:
				p.try_strong_attack()
		"ZC":
			if k == 0:
				p.try_aim_weak()
		"ZX":
			if k == 0:
				p.try_aim_strong()
		"ZXC":
			if k == 0:
				p.try_special_skill()


func _play(sc: String, d: float, want_cast: int, capture: Dictionary, tag: String, info: Dictionary, discover_only: bool = false) -> Array:
	_reset_player()
	if d > 0.0:
		_reset_dummy(base + F * (d + 3.5))
	else:
		e.global_position = base + Vector3(0.0, 0.0, 30.0)
	await _ticks(20)
	_reset_player()
	await _ticks(2)

	var log: Array = []
	var seq0: int = int(p._attack_cast_seq)
	var last_seq := seq0
	var c_started := 0
	var prev_hd := false
	var prev_ms := 0
	var idle_n := 0
	var cast_P := Vector3.ZERO
	var all_casts := {}

	for k in 240:
		await physics_frame
		var st := int(p.state)
		var mid := str(p._active_move.get("id", ""))
		var seq := int(p._attack_cast_seq)
		if seq != last_seq and st == 4:
			last_seq = seq
			c_started += 1
			prev_hd = false
			prev_ms = 0
			if discover_only:
				var tmp_spec: Dictionary = p.get_hitbox_xray_spec(p._active_move, str(p._special_mode))
				var ov_d := snappedf(clampf(float(tmp_spec.get("fwd_max", 2.0)) - 0.10, 0.80, 5.00), 0.1)
				all_casts[c_started] = {"id": mid, "overlay_d": ov_d}
			if c_started == want_cast:
				info["mv"] = (p._active_move as Dictionary).duplicate(true)
				info["sm"] = str(p._special_mode)
				info["tm"] = p._get_attack_timings()
				cast_P = p.global_position
				if d > 0.0:
					_reset_dummy(Vector3(cast_P.x, cast_P.y, cast_P.z) + F * d)

		var in_cast := (c_started == want_cast and seq == last_seq and st == 4)
		var hd := bool(p._attack_hit_done)
		var ms := int(p._multi_hit_stage)
		var fired := in_cast and ((hd and not prev_hd) or ms > prev_ms or (str(p._special_mode) == "air_dive" and str(p._attack_phase) == "active" and not prev_hd))

		var emit := str(p._active_move.get("emit_socket", ""))
		if emit == "":
			emit = str(p._get_active_limb_socket_name())
		if emit == "":
			emit = "weapon_tip" if str(p.body_weapon_id) == "blade_sword" else "right_hand"
		var ep: Vector3 = (p._get_attack_emit_transform(emit) as Transform3D).origin

		var exec_spec: Dictionary = {}
		if in_cast:
			var raw_ex: Dictionary = p.get_last_executed_hitbox_spec()
			if bool(raw_ex.get("valid", false)) and int(raw_ex.get("cast_seq", -1)) == seq:
				exec_spec = raw_ex

		log.append({
			"k": k,
			"in": in_cast,
			"fired": fired,
			"el": float(p._attack_elapsed),
			"P": p.global_position,
			"emit_pos": ep,
			"emit": emit,
			"ph": str(p._attack_phase),
			"ehp": float(e.hp),
			"exec_spec": exec_spec,
		})
		if in_cast:
			prev_hd = hd
			prev_ms = ms

		var captured := false
		if capture.has(k):
			paused = true
			var cap_labels: Array = capture[k] if capture[k] is Array else [str(capture[k])]
			for lbl in cap_labels:
				await _draw_and_capture(info, ep, k, str(lbl), tag, d)
			paused = false
			captured = true

		if st == 4:
			idle_n = 0
		else:
			idle_n += 1
		if k > 30 and idle_n >= 8 and p.is_on_floor() and last_seq != seq0:
			break
		_inputs(sc, k, st, mid, c_started)
		if captured:
			await physics_frame

	if discover_only:
		info["all_casts"] = all_casts
	return log


func _mat(col: Color, top: bool = true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if col.a < 0.999 else BaseMaterial3D.TRANSPARENCY_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = top
	m.render_priority = 10 if top else 0
	return m


func _add_mesh(mesh: Mesh, pos: Vector3, col: Color, top: bool = true, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(col, top)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos
	mi.rotation = rot
	markers.append(mi)
	return mi


func _add_label(txt: String, pos: Vector3, col: Color, px: int = 24) -> void:
	var l := Label3D.new()
	l.text = txt
	l.modulate = col
	l.outline_modulate = Color(0, 0, 0, 1)
	l.outline_size = 8
	l.font_size = px
	l.pixel_size = 0.0045
	l.no_depth_test = true
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.render_priority = 20
	root.add_child(l)
	l.global_position = pos
	markers.append(l)


func _draw_hitbox_volume(spec: Dictionary, P: Vector3, floor_y: float) -> void:
	var kind := str(spec.get("kind", "unknown"))
	var c_fwd := float(spec.get("c_fwd", 0.0))
	var c_h := float(spec.get("c_h", 0.90))
	var r := float(spec.get("r", 0.50))
	var fwd_lo := float(spec.get("fwd_lo", -0.10))
	var fwd_max := float(spec.get("fwd_max", 0.0))
	var seg0 := float(spec.get("seg0_local", 0.12))
	var seg1 := float(spec.get("seg1_local", 0.35))
	var tgt_h := float(spec.get("target_h", 0.80))

	var C := P + F * c_fwd + Vector3(0.0, c_h, 0.0)
	var vol_col := Color(1.0, 0.15, 0.1, 0.24)
	var edge_col := Color(1.0, 0.30, 0.18, 0.85)

	match kind:
		"sphere":
			var sm := SphereMesh.new()
			sm.radius = maxf(0.05, r)
			sm.height = maxf(0.10, r * 2.0)
			_add_mesh(sm, C, vol_col)
			if absf(c_h - tgt_h) > 0.05 and fwd_max > fwd_lo:
				var sl := BoxMesh.new()
				sl.size = Vector3(fwd_max - fwd_lo, 0.03, 0.12)
				_add_mesh(sl, P + F * ((fwd_lo + fwd_max) * 0.5) + Vector3(0.0, tgt_h, 0.0), edge_col)
		"capsule":
			var span := maxf(0.05, fwd_max - fwd_lo)
			var cap := CapsuleMesh.new()
			cap.radius = maxf(0.05, r)
			cap.height = maxf(cap.radius * 2.0, span)
			_add_mesh(cap, P + F * ((fwd_lo + fwd_max) * 0.5) + Vector3(0.0, c_h, 0.0), vol_col, true, Vector3(0.0, 0.0, PI * 0.5))
			# Inner swept segment spine [seg0_local .. seg1_local]
			var spine_len := maxf(0.05, seg1 - seg0)
			var spine := BoxMesh.new()
			spine.size = Vector3(spine_len, 0.045, 0.045)
			_add_mesh(spine, P + F * ((seg0 + seg1) * 0.5) + Vector3(0.0, c_h, 0.0), edge_col)
		"line":
			var l_span := maxf(0.05, fwd_max - fwd_lo)
			var bm := BoxMesh.new()
			bm.size = Vector3(l_span, 1.60, maxf(0.08, r * 2.0))
			var lc := P + F * ((fwd_lo + fwd_max) * 0.5) + Vector3(0.0, c_h, 0.0)
			_add_mesh(bm, lc, vol_col)
			var rail := BoxMesh.new()
			rail.size = Vector3(l_span, 0.04, 0.04)
			_add_mesh(rail, lc + Vector3(0.0, 0.80, 0.0), edge_col)
			_add_mesh(rail, lc + Vector3(0.0, -0.80, 0.0), edge_col)
		"disk":
			var cyl := CylinderMesh.new()
			cyl.top_radius = maxf(0.05, r)
			cyl.bottom_radius = maxf(0.05, r)
			cyl.height = 1.60
			_add_mesh(cyl, C, vol_col)
			var ring := CylinderMesh.new()
			ring.top_radius = maxf(0.05, r)
			ring.bottom_radius = maxf(0.05, r)
			ring.height = 0.05
			_add_mesh(ring, Vector3(C.x, floor_y + 0.03, C.z), edge_col)

	# Vertical red line at authoritative max hit distance (target ROOT may stand up to here)
	var ln := BoxMesh.new()
	ln.size = Vector3(0.03, 2.05, 0.03)
	_add_mesh(ln, Vector3(P.x + fwd_max, floor_y + 1.02, P.z), Color(1.0, 0.1, 0.1, 0.92))
	_add_label("max hit %.2fm (%s/%s)" % [fwd_max, kind, str(spec.get("source", ""))], Vector3(P.x + fwd_max, floor_y + 2.18, P.z), Color(1.0, 0.48, 0.42), 20)


func _draw_and_capture(info: Dictionary, emit_pos: Vector3, k: int, label: String, tag: String, d: float) -> void:
	var P1: Vector3 = info.get("P_hit", p.global_position)
	var drift: Vector3 = p.global_position - ((info["P1_by_k"] as Dictionary).get(k, p.global_position) as Vector3)
	var P: Vector3 = P1 + drift
	if label == "A_hitcheck":
		P = p.global_position

	var spec: Dictionary = info["spec"]
	var floor_y: float = base.y

	# 0.5m ground ruler anchored at hit-check root
	for i in 13:
		var x := float(i) * 0.5
		var bm := BoxMesh.new()
		bm.size = Vector3(0.025, 0.02 if i % 2 == 1 else 0.06, 0.6)
		_add_mesh(bm, Vector3(P.x + x, floor_y + 0.01, P.z), Color(1, 1, 1, 1))
		if i % 2 == 0:
			_add_label("%dm" % (i / 2), Vector3(P.x + x, floor_y - 0.18, P.z + 0.3), Color(1, 1, 1), 22)

	# Authoritative hitbox volume from combat_hitbox_xray.gd
	_draw_hitbox_volume(spec, P, floor_y)

	# Striking limb emit socket NOW (green)
	var sp := SphereMesh.new()
	sp.radius = 0.07
	sp.height = 0.14
	_add_mesh(sp, emit_pos, Color(0.1, 1.0, 0.2, 1.0))

	# Striking limb farthest-forward apex (yellow + pole)
	if info.has("apex_pos"):
		var ap: Vector3 = (info["apex_pos"] as Vector3) + drift
		var sp2 := SphereMesh.new()
		sp2.radius = 0.07
		sp2.height = 0.14
		_add_mesh(sp2, ap, Color(1.0, 0.9, 0.1, 1.0))
		var ln2 := BoxMesh.new()
		ln2.size = Vector3(0.03, maxf(0.05, ap.y - floor_y + 0.05), 0.03)
		_add_mesh(ln2, Vector3(ap.x, floor_y + (ap.y - floor_y) * 0.5, ap.z), Color(1.0, 0.9, 0.1, 0.8))

	# Most-forward limb socket NOW (cyan) when distinct from emit socket
	var bname := ""
	var bf := -99.0
	var bpos := emit_pos
	for sn in SOCKS:
		if sn == "weapon_tip" and str(p.body_weapon_id) != "blade_sword":
			continue
		var sq: Vector3 = (p._get_attack_emit_transform(sn) as Transform3D).origin
		var ff := (sq - P).dot(F)
		if ff > bf:
			bf = ff
			bname = sn
			bpos = sq
	if bpos.distance_to(emit_pos) > 0.05:
		var sp3 := SphereMesh.new()
		sp3.radius = 0.06
		sp3.height = 0.12
		_add_mesh(sp3, bpos, Color(0.1, 0.9, 1.0, 1.0))

	var mv: Dictionary = info["mv"]
	var tm: Vector3 = info["tm"]
	var el := float(p._attack_elapsed)
	var title := "%s  %s/%s  %s (%s)  t=%dms  [W %d | A %d | R %d ms]" % [
		label, str(p.body_morph_id), str(p.body_weapon_id), str(mv.get("id", "")),
		str(mv.get("motion_style", "")), int(el * 1000.0), int(tm.x * 1000), int(tm.y * 1000), int(tm.z * 1000)
	]
	var limb_fwd := (emit_pos - P).dot(F)
	var sub := "emit(%s) fwd %.2fm | max-limb(%s) %.2fm | dummy %.2fm gap %s | hp %d/%d | %s(%s)" % [
		str(info.get("emit", "")), limb_fwd, bname, bf,
		(e.global_position - P).dot(F) if d > 0.0 else -1.0,
		("%.2fm" % _gap(emit_pos)) if d > 0.0 else "-",
		int(e.hp), int(e.max_hp), str(spec.get("kind", "")), str(spec.get("source", ""))
	]
	cam.make_current()
	var look := P + F * 1.7 + Vector3(0.0, 0.95, 0.0)
	cam.global_position = look + Vector3(0.0, 0.0, 8.0)
	cam.look_at(look)
	_add_label(title, look + Vector3(0.0, 1.66, 0.0), Color(1, 1, 1), 24)
	_add_label(sub, look + Vector3(0.0, 1.44, 0.0), Color(0.75, 1.0, 0.75), 20)
	_add_label("red = actual combat hitbox  red line = max hit dist  green = emit limb now  cyan = most-fwd limb  yellow = emit apex", look + Vector3(0.0, -1.62, 0.0), Color(0.92, 0.92, 0.92), 16)

	await _frames(3)
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	var path := "%s/%s_%s.png" % [out_dir, tag, label.replace(" ", "_")]
	img.save_png(path)
	_saved_png_count += 1
	print("XRAY_OVERLAY saved ", path)

	for mk in markers:
		(mk as Node).queue_free()
	markers.clear()
	await process_frame


func _gap(S: Vector3) -> float:
	var q: Vector3 = e.global_position
	var a := q + Vector3(0.0, r_t, 0.0)
	var b := q + Vector3(0.0, h_t - r_t, 0.0)
	var ab := b - a
	var t := clampf((S - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return S.distance_to(a + ab * t) - r_t


func _render_item(body: String, wep: String, sc: String, want_cast: int, d: float, mv_hint: String) -> void:
	var info := {}
	var log1: Array = await _play(sc, d, want_cast, {}, "pass1", info)
	var k_hit := -1
	var k_apex := -1
	var best := -99.0
	var tm: Vector3 = info.get("tm", Vector3(0.1, 0.1, 0.1))
	var p1k := {}
	var e1k := {}
	info["P1_by_k"] = p1k
	info["el1_by_k"] = e1k
	var captured_exec_spec: Dictionary = {}

	for s in log1:
		var sd := s as Dictionary
		p1k[int(sd["k"])] = sd["P"]
		e1k[int(sd["k"])] = sd["el"]
		if not bool(sd["in"]):
			continue
		if not info.has("emit"):
			info["emit"] = str(sd.get("emit", ""))
		if bool(sd["fired"]) and k_hit < 0:
			k_hit = int(sd["k"])
			info["P_hit"] = sd["P"]
			var ex: Dictionary = sd.get("exec_spec", {}) as Dictionary
			if bool(ex.get("valid", false)):
				captured_exec_spec = ex
		if captured_exec_spec.is_empty():
			var ex2: Dictionary = sd.get("exec_spec", {}) as Dictionary
			if bool(ex2.get("valid", false)):
				captured_exec_spec = ex2
		if float(sd["el"]) >= tm.x * 0.5:
			var f := ((sd["emit_pos"] as Vector3) - (sd["P"] as Vector3)).dot(F)
			if f > best:
				best = f
				k_apex = int(sd["k"])
				info["apex_pos"] = sd["emit_pos"]

	if k_hit < 0 or not info.has("mv"):
		print("XRAY_OVERLAY no hit tick for %s/%s/%s c%d" % [body, wep, sc, want_cast])
		return
	if k_apex < 0:
		k_apex = k_hit

	var mv := info["mv"] as Dictionary
	var sm := str(info["sm"])
	var spec: Dictionary = captured_exec_spec if bool(captured_exec_spec.get("valid", false)) else p.get_hitbox_xray_spec(mv, sm)
	if not bool(spec.get("valid", false)):
		_fail_fatal("XRAY_FATAL_INVALID_SPEC: body=%s weapon=%s scen=%s move=%s sm=%s err=%s" % [body, wep, sc, str(mv.get("id", "")), sm, str(spec.get("error", "invalid"))])
		return
	if bool(spec.get("skip", false)):
		print("XRAY_OVERLAY skip non-melee spec for %s/%s/%s" % [body, wep, str(mv.get("id", ""))])
		return

	info["spec"] = spec
	var mv_label := mv_hint if mv_hint != "" else str(mv.get("id", "move"))
	var tag := "%s_%s_%s_c%d_%s_d%.1f" % [body.replace("body_", ""), wep, sc, want_cast, mv_label, d]
	print("XRAY_OVERLAY %s k_hit=%d k_apex=%d kind=%s(%s) fwd_max=%.2f" % [tag, k_hit, k_apex, str(spec["kind"]), str(spec["source"]), float(spec["fwd_max"])])

	var cap := {}
	if k_apex == k_hit:
		cap[k_hit] = ["A_hitcheck", "B_limb_apex"]
	else:
		cap[k_hit] = ["A_hitcheck"]
		cap[k_apex] = ["B_limb_apex"]
	await _play(sc, d, want_cast, cap, tag, info)
