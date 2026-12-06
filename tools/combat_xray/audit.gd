extends SceneTree
## HeroCraft Combat X-Ray — Stage 1 Headless Hitbox & Reach Audit
## Single Source of Truth: reads authoritative hitbox specs ONLY via `p.get_hitbox_xray_spec(mv, sm)`
## and `p.get_last_executed_hitbox_spec()` from `scripts/modules/combat/combat_hitbox_xray.gd`.
##
## Usage (user args after `--`):
##   --body <body_agile|body_balanced|body_heavy|all>
##   --weapon <bare_fist|boxing_gloves|blade_sword|all>
##   --out-dir <absolute_path_outside_repo>
##   --mode <measure|sweep>
##   --selftest-missing-private

const COMBAT_HITBOX_XRAY := preload("res://scripts/modules/combat/combat_hitbox_xray.gd")

const DEFAULT_OUT_BASE := "C:/dev/emped_videos/combat_xray"
const BODIES := ["body_agile", "body_balanced", "body_heavy"]
const WEAPONS := ["bare_fist", "boxing_gloves", "blade_sword"]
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
var vis_skel: Skeleton3D
var r_t := 0.33
var h_t := 1.72

var f_all_moves: FileAccess
var f_sweep: FileAccess
var ranked_entries: Array[Dictionary] = []
var _last_far_hit := false
var _fatal_triggered := false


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


func _v(v: Vector3) -> String:
	return "%.3f,%.3f,%.3f" % [v.x, v.y, v.z]


func _timestamp_tag() -> String:
	return Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")


func _normalize_body(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	if s == "" or s == "all":
		return "all"
	if s == "agile":
		return "body_agile"
	if s == "balanced":
		return "body_balanced"
	if s == "heavy":
		return "body_heavy"
	return s


func _normalize_weapon(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	if s == "" or s == "all":
		return "all"
	return s


func _close_files() -> void:
	if f_all_moves != null:
		f_all_moves.close()
		f_all_moves = null
	if f_sweep != null:
		f_sweep.close()
		f_sweep = null


func _fail_fatal(msg: String) -> void:
	_fatal_triggered = true
	printerr(msg)
	_close_files()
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


func _parse_args(raw_args: PackedStringArray) -> Dictionary:
	var cfg := {
		"mode": "measure",
		"body": "all",
		"weapon": "all",
		"out_dir": "",
		"selftest_missing_private": false,
	}
	var positional: Array[String] = []
	var i := 0
	while i < raw_args.size():
		var tok := str(raw_args[i])
		if tok == "--selftest-missing-private":
			cfg["selftest_missing_private"] = true
		elif tok == "--body" and i + 1 < raw_args.size():
			i += 1
			cfg["body"] = _normalize_body(raw_args[i])
		elif tok == "--weapon" and i + 1 < raw_args.size():
			i += 1
			cfg["weapon"] = _normalize_weapon(raw_args[i])
		elif tok == "--out-dir" and i + 1 < raw_args.size():
			i += 1
			cfg["out_dir"] = str(raw_args[i]).replace("\\", "/")
		elif tok == "--mode" and i + 1 < raw_args.size():
			i += 1
			cfg["mode"] = str(raw_args[i]).strip_edges().to_lower()
		elif not tok.begins_with("--"):
			positional.append(tok)
		i += 1

	if positional.size() >= 1 and cfg["body"] == "all" and cfg["weapon"] == "all":
		if positional[0] in ["measure", "sweep"]:
			cfg["mode"] = positional[0]
			if positional.size() >= 2:
				cfg["body"] = _normalize_body(positional[1])
			if positional.size() >= 3:
				cfg["weapon"] = _normalize_weapon(positional[2])
		else:
			cfg["body"] = _normalize_body(positional[0])
			if positional.size() >= 2:
				cfg["weapon"] = _normalize_weapon(positional[1])

	if str(cfg["out_dir"]) == "":
		cfg["out_dir"] = "%s/%s" % [DEFAULT_OUT_BASE, _timestamp_tag()]
	return cfg


func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var cfg := _parse_args(args)
	await process_frame

	if bool(cfg["selftest_missing_private"]):
		var probe := Node.new()
		_assert_required_privates(probe)
		probe.free()
		return

	var mode: String = str(cfg["mode"])
	var body_f: String = str(cfg["body"])
	var wep_f: String = str(cfg["weapon"])
	var out_dir: String = str(cfg["out_dir"])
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
		_fail_fatal("XRAY_FATAL_NO_BATTLE_BUTTON: Lobby battle button not found (check tutorial flag isolation)")
		return
	(btns[0] as Button).pressed.emit()
	await _frames(60)

	var fighters := _find_all(root, func(n: Node) -> bool: return n is CharacterBody3D and n.get("body_morph_id") != null, [])
	for f in fighters:
		var scr: Script = (f as Node).get_script() as Script
		if scr != null and scr.resource_path.ends_with("player.gd"):
			p = f
		else:
			e = f
	if p == null or e == null:
		_fail_fatal("XRAY_FATAL_NO_FIGHTERS: player or dummy missing after battle start")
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

	print("XRAY_AUDIT start mode=%s body=%s weapon=%s out=%s base=%s dummy_r=%.2f dummy_h=%.2f" % [mode, body_f, wep_f, out_dir, _v(base), r_t, h_t])
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.global_position = base + Vector3(0.0, 0.0, 30.0)

	if mode == "measure":
		f_all_moves = FileAccess.open("%s/all_moves.tsv" % out_dir, FileAccess.WRITE)
		if f_all_moves == null:
			_fail_fatal("XRAY_FATAL_IO: cannot open %s/all_moves.tsv" % out_dir)
			return
		f_all_moves.store_line("\t".join(PackedStringArray([
			"body", "weapon", "scen", "cast", "move", "sm", "motion", "emit",
			"spec_source", "spec_kind", "vol_c_fwd", "vol_c_h", "vol_r", "vol_len",
			"hit_fwd_max", "limb_fwd_at_check", "limb_h_at_check", "limb_apex_fwd", "limb_apex_h",
			"apex_from_ck", "d_hit", "d_touch", "phantom_m", "gap_at_hit_m",
			"check_ms", "apex_ms", "dt_ms", "apex_inside_vol", "limb_at_check_inside_vol",
			"best_sock", "best_sock_fwd", "best_bone", "best_bone_fwd", "lunge_total",
			"n_checks", "clip_at_check", "u_at_check", "clip_at_apex", "u_at_apex",
		])))
	else:
		f_sweep = FileAccess.open("%s/sweep_%s_%s.tsv" % [out_dir, body_f, wep_f], FileAccess.WRITE)
		if f_sweep == null:
			_fail_fatal("XRAY_FATAL_IO: cannot open sweep output")
			return
		f_sweep.store_line("body\tweapon\tscen\td\tcast\tmove\tsm\thit\thit_ms\troot_dist_at_hit\temit_gap_at_hit\tany_gap_at_hit\temit_min_gap\temit_min_gap_ms\tany_min_gap\tlanded_flag\tcheck_ms")

	for body in BODIES:
		if body_f != "all" and body != body_f:
			continue
		for wep in WEAPONS:
			if wep_f != "all" and wep != wep_f:
				continue
			p.equip_body_morph(body, true)
			p.equip_body_weapon(wep, true)
			await _frames(30)
			if not _assert_required_privates(p):
				return
			_bind_skel()
			if mode == "measure":
				for sc in SCENS:
					await _measure(body, wep, sc)
					if _fatal_triggered:
						return
			else:
				var ds: Array[float] = []
				var d := 0.6
				while d <= 3.01:
					ds.append(d)
					d += 0.2
				for sc in SCENS:
					for di in ds:
						await _sweep_one(body, wep, sc, di)
						if _fatal_triggered:
							return
					var dd := 3.2
					while dd <= 5.01 and _last_far_hit:
						await _sweep_one(body, wep, sc, dd)
						if _fatal_triggered:
							return
						dd += 0.2
			print("XRAY_AUDIT done %s %s" % [body, wep])

	if mode == "measure":
		_write_ranked_tsv(out_dir)

	_close_files()
	print("XRAY_AUDIT_DONE moves=%d out=%s" % [ranked_entries.size(), out_dir])
	quit(0)


func _write_ranked_tsv(out_dir: String) -> void:
	ranked_entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: float = float(a["phantom_m"])
		var pb: float = float(b["phantom_m"])
		if absf(pa - pb) > 0.0005:
			return pa > pb
		return absf(float(a["dt_ms"])) > absf(float(b["dt_ms"]))
	)
	var f_rank := FileAccess.open("%s/ranked.tsv" % out_dir, FileAccess.WRITE)
	if f_rank == null:
		_fail_fatal("XRAY_FATAL_IO: cannot open %s/ranked.tsv" % out_dir)
		return
	f_rank.store_line("\t".join(PackedStringArray([
		"rank", "body", "weapon", "scen", "cast", "move", "sm",
		"spec_kind", "spec_source", "d_hit", "d_touch", "phantom_m",
		"gap_at_hit_m", "check_ms", "apex_ms", "dt_ms", "overlay_d",
	])))
	var rank_idx := 0
	for item in ranked_entries:
		rank_idx += 1
		f_rank.store_line("\t".join(PackedStringArray([
			str(rank_idx),
			str(item["body"]),
			str(item["weapon"]),
			str(item["scen"]),
			str(item["cast"]),
			str(item["move"]),
			str(item["sm"]),
			str(item["spec_kind"]),
			str(item["spec_source"]),
			"%.2f" % float(item["d_hit"]),
			"%.2f" % float(item["d_touch"]),
			"%.2f" % float(item["phantom_m"]),
			"%.2f" % float(item["gap_at_hit_m"]),
			"%.0f" % float(item["check_ms"]),
			"%.0f" % float(item["apex_ms"]),
			"%.0f" % float(item["dt_ms"]),
			"%.1f" % float(item["overlay_d"]),
		])))
	f_rank.close()


func _bind_skel() -> void:
	vis_skel = null
	for s in _find_all(p, func(n: Node) -> bool: return n is Skeleton3D, []):
		var sk := s as Skeleton3D
		if sk.is_visible_in_tree() and str(p.get_path_to(sk)).contains("ModularAvatarV3"):
			vis_skel = sk


func _reset_player() -> void:
	p._force_recover_to_idle("xray_audit")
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
	e._force_recover_to_idle("xray_audit")
	e._reset_victim_combo_state()
	e.global_position = pos
	e.velocity = Vector3.ZERO
	e.knockback_vel = Vector3.ZERO
	e.facing_dir = -F
	e.hp = e.max_hp
	e.invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0
	e._hitstop_timer = 0.0


func _inputs(sc: String, k: int, s: Dictionary, c_started: int) -> void:
	match sc:
		"C":
			if k == 0:
				p.try_weak_attack()
			elif k % 3 == 0 and int(s["st"]) == 4 and str(s["id"]) in ["c1", "c2"] and c_started < 3:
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


func _sample(k: int) -> Dictionary:
	var fd := Vector3(p.facing_dir.x, 0.0, p.facing_dir.z)
	fd = fd.normalized() if fd.length_squared() > 0.0001 else F
	var P: Vector3 = p.global_position
	var socks := {}
	for sn in SOCKS:
		var xf: Transform3D = p._get_attack_emit_transform(sn)
		socks[sn] = xf.origin
	var emit := str(p._active_move.get("emit_socket", ""))
	if emit == "":
		emit = str(p._get_active_limb_socket_name())
	if emit == "":
		emit = "weapon_tip" if str(p.body_weapon_id) == "blade_sword" else "right_hand"
	var emit_pos: Vector3 = (p._get_attack_emit_transform(emit) as Transform3D).origin

	var b_best := -99.0
	var b_name := ""
	var b_pos := P
	if vis_skel:
		var sxf := vis_skel.global_transform
		for i in vis_skel.get_bone_count():
			var bp: Vector3 = sxf * vis_skel.get_bone_global_pose(i).origin
			var bf := (bp - P).dot(fd)
			if bf > b_best:
				b_best = bf
				b_name = vis_skel.get_bone_name(i)
				b_pos = bp

	var clip := ""
	var u := -1.0
	var rig: Object = p.get("sd_rig")
	if rig != null:
		clip = str(rig.get("_current_anim"))
		var ap: AnimationPlayer = rig.get("_anim_player") as AnimationPlayer
		if ap != null and clip != "" and ap.has_animation(clip):
			u = ap.current_animation_position / maxf(ap.get_animation(clip).length, 0.001)

	var seq_now: int = int(p._attack_cast_seq)
	var exec_spec: Dictionary = p.get_last_executed_hitbox_spec()
	if not bool(exec_spec.get("valid", false)) or int(exec_spec.get("cast_seq", -1)) != seq_now:
		exec_spec = {}

	return {
		"clip": clip,
		"u": u,
		"k": k,
		"seq": seq_now,
		"st": int(p.state),
		"id": str(p._active_move.get("id", "")),
		"sm": str(p._special_mode),
		"ph": str(p._attack_phase),
		"el": float(p._attack_elapsed),
		"P": P,
		"f": fd,
		"hd": bool(p._attack_hit_done),
		"ms": int(p._multi_hit_stage),
		"landed": bool(p._attack_landed_this_move),
		"socks": socks,
		"emit": emit,
		"emit_pos": emit_pos,
		"bone_fwd": b_best,
		"bone": b_name,
		"bone_pos": b_pos,
		"floor": p.is_on_floor(),
		"ehp": float(e.hp),
		"exec_spec": exec_spec,
	}


func _seg_dist(pt: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((pt - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return pt.distance_to(a + ab * t)


func _gap_to_dummy(S: Vector3) -> float:
	var q: Vector3 = e.global_position
	return _seg_dist(S, q + Vector3(0.0, r_t, 0.0), q + Vector3(0.0, h_t - r_t, 0.0)) - r_t


func _run_frames(sc: String, d: float) -> Array:
	_reset_player()
	if d > 0.0:
		_reset_dummy(base + F * (d + 3.5))
	await _ticks(20)
	_reset_player()
	await _ticks(2)
	var frames: Array = []
	var seq0: int = int(p._attack_cast_seq)
	var c_started := 0
	var idle_n := 0
	var last_seq := seq0
	for k in 260:
		await physics_frame
		var s := _sample(k)
		if int(s["seq"]) != last_seq and int(s["st"]) == 4:
			last_seq = int(s["seq"])
			c_started += 1
			s["new_cast"] = true
			s["mv"] = (p._active_move as Dictionary).duplicate(true)
			s["timings"] = p._get_attack_timings()
			if d > 0.0:
				var Pd: Vector3 = s["P"]
				_reset_dummy(Vector3(Pd.x, Pd.y, Pd.z) + (s["f"] as Vector3) * d)
				s["ehp"] = float(e.hp)
		if d > 0.0:
			var skd := s["socks"] as Dictionary
			var blade_gap := 99.0
			if str(p.body_weapon_id) == "blade_sword":
				for bi in 7:
					blade_gap = minf(blade_gap, _gap_to_dummy((skd["right_hand"] as Vector3).lerp(skd["weapon_tip"] as Vector3, float(bi) / 6.0)))
			s["gap_emit"] = blade_gap if str(s["emit"]) == "weapon_tip" else _gap_to_dummy(s["emit_pos"])
			var g_any := blade_gap
			for sn in SOCKS:
				if sn == "weapon_tip":
					continue
				g_any = minf(g_any, _gap_to_dummy(skd[sn]))
			s["gap_any"] = g_any
			s["Q"] = e.global_position
		frames.append(s)
		if int(s["st"]) == 4:
			idle_n = 0
		else:
			idle_n += 1
		var min_k := 30 if sc.begins_with("J") or sc.begins_with("D") else 6
		if k > min_k and idle_n >= 8 and (bool(s["floor"]) or k > 200) and last_seq != seq0:
			break
		if k > 120 and last_seq == seq0:
			break
		_inputs(sc, k, s, c_started)
	return frames


func _split_casts(frames: Array) -> Array:
	var casts: Array = []
	var cur: Array = []
	for s in frames:
		var sd := s as Dictionary
		if sd.has("new_cast"):
			if not cur.is_empty():
				casts.append(cur)
			cur = [sd]
		elif not cur.is_empty():
			if int(sd["seq"]) == int((cur[0] as Dictionary)["seq"]):
				cur.append(sd)
	if not cur.is_empty():
		casts.append(cur)
	return casts


func _check_ticks(cast: Array) -> Array:
	var out: Array = []
	var c0 := cast[0] as Dictionary
	var sm := str(c0["sm"])
	var prev_hd := false
	var prev_ms := 0
	for i in cast.size():
		var s := cast[i] as Dictionary
		if int(s["st"]) != 4:
			break
		var fired := false
		if sm == "air_dive":
			fired = (str(s["ph"]) == "active" and not prev_hd)
		else:
			fired = ((bool(s["hd"]) and not prev_hd) or int(s["ms"]) > prev_ms)
		if fired:
			out.append(i)
		prev_hd = bool(s["hd"])
		prev_ms = int(s["ms"])
	return out


func _resolve_cast_spec(cast: Array, checks: Array, mv: Dictionary, sm: String) -> Dictionary:
	# Prefer the authoritative executed hitbox recorded during the actual hit check of this cast.
	for ix in checks:
		var sx := cast[ix] as Dictionary
		var ex: Dictionary = sx.get("exec_spec", {}) as Dictionary
		if bool(ex.get("valid", false)):
			return ex
	for s in cast:
		var ex2: Dictionary = (s as Dictionary).get("exec_spec", {}) as Dictionary
		if bool(ex2.get("valid", false)):
			return ex2
	# Fallback to combat module analytical geometry (strictly validated; unknown mode fails loudly).
	return p.get_hitbox_xray_spec(mv, sm)


func _effective_limb_pos(s: Dictionary, wep: String) -> Vector3:
	var emit := str(s["emit"])
	var ep: Vector3 = s["emit_pos"]
	if wep == "blade_sword" and emit == "weapon_tip":
		var skd := s["socks"] as Dictionary
		var rh: Vector3 = skd["right_hand"]
		var tip: Vector3 = skd["weapon_tip"]
		var P: Vector3 = s["P"]
		var fd: Vector3 = s["f"]
		return tip if (tip - P).dot(fd) >= (rh - P).dot(fd) else rh
	return ep


func _measure(body: String, wep: String, sc: String) -> void:
	var frames: Array = await _run_frames(sc, -1.0)
	var casts := _split_casts(frames)
	if casts.is_empty():
		print("XRAY_AUDIT %s %s %s NO_CAST" % [body, wep, sc])
		return

	var ci := 0
	for cast in casts:
		ci += 1
		var c0 := cast[0] as Dictionary
		var mv := c0["mv"] as Dictionary
		var sm := str(c0["sm"])
		var mv_id := str(mv.get("id", ""))
		var tm: Vector3 = c0["timings"]
		var checks := _check_ticks(cast)
		var spec := _resolve_cast_spec(cast, checks, mv, sm)
		if not bool(spec.get("valid", false)):
			_fail_fatal("XRAY_FATAL_INVALID_SPEC: body=%s weapon=%s scen=%s move=%s sm=%s err=%s" % [body, wep, sc, mv_id, sm, str(spec.get("error", "invalid"))])
			return

		var emit := str(c0["emit"])
		var apex_i := 0
		var apex_fwd := -99.0
		var best_sock := ""
		var best_sock_fwd := -99.0
		var best_bone := ""
		var best_bone_fwd := -99.0
		var p_first: Vector3 = c0["P"]
		var f_first: Vector3 = c0["f"]
		var apex_from_cast0 := -99.0

		for i in cast.size():
			var s := cast[i] as Dictionary
			if int(s["st"]) != 4 or float(s["el"]) < tm.x * 0.5:
				continue
			var P: Vector3 = s["P"]
			var fd: Vector3 = s["f"]
			var lp := _effective_limb_pos(s, wep)
			var ef := (lp - P).dot(fd)
			if ef > apex_fwd:
				apex_fwd = ef
				apex_i = i
			apex_from_cast0 = maxf(apex_from_cast0, (lp - p_first).dot(f_first))
			for sn in SOCKS:
				if sn == "weapon_tip" and wep != "blade_sword":
					continue
				var sf := (((s["socks"] as Dictionary)[sn] as Vector3) - P).dot(fd)
				if sf > best_sock_fwd:
					best_sock_fwd = sf
					best_sock = sn
			if float(s["bone_fwd"]) > best_bone_fwd:
				best_bone_fwd = float(s["bone_fwd"])
				best_bone = str(s["bone"])

		if apex_fwd < -50.0:
			apex_fwd = ((_effective_limb_pos(c0, wep)) - p_first).dot(f_first)
			apex_from_cast0 = apex_fwd
			apex_i = 0

		var sa := cast[apex_i] as Dictionary
		var apex_pos := _effective_limb_pos(sa, wep)
		var apex_h: float = apex_pos.y - (sa["P"] as Vector3).y
		var p_last: Vector3 = (cast[cast.size() - 1] as Dictionary)["P"]
		var lunge: float = (p_last - p_first).dot(f_first)

		var spec_kind := str(spec.get("kind", "unknown"))
		var spec_src := str(spec.get("source", "computed"))
		var hit_fwd_max := float(spec.get("fwd_max", 0.0))
		var is_skip := bool(spec.get("skip", false))

		if checks.is_empty() or is_skip:
			var row_nc := PackedStringArray([
				body, wep, sc, str(ci), mv_id, sm, str(mv.get("motion_style", "")), emit,
				spec_src, spec_kind,
				"%.2f" % float(spec.get("c_fwd", 0.0)), "%.2f" % float(spec.get("c_h", 0.9)),
				"%.2f" % float(spec.get("r", 0.0)), "%.2f" % float(spec.get("length", 0.0)),
				"%.2f" % hit_fwd_max, "", "", "%.2f" % apex_fwd, "%.2f" % apex_h,
				"", "", "%.2f" % maxf(0.0, apex_from_cast0 + r_t), "0.00", "",
				"", "%.0f" % (float(sa["el"]) * 1000.0), "0", "false", "false",
				best_sock, "%.2f" % best_sock_fwd, best_bone, "%.2f" % best_bone_fwd, "%.2f" % lunge,
				str(checks.size()), "", "", str(sa["clip"]), "%.3f" % float(sa["u"]),
			])
			f_all_moves.store_line("\t".join(row_nc))
			print("XRAY_AUDIT %s %s %s c%d id=%s kind=%s SKIP_OR_NO_CHECK" % [body, wep, sc, ci, mv_id, spec_kind])
			continue

		var s_ck := cast[int(checks[0])] as Dictionary
		var Pc: Vector3 = s_ck["P"]
		var fc: Vector3 = s_ck["f"]
		var limb_ck := _effective_limb_pos(s_ck, wep)
		var limb_ck_fwd := (limb_ck - Pc).dot(fc)
		var limb_ck_h := limb_ck.y - Pc.y

		var apex_from_ck := -99.0
		for i in cast.size():
			var s := cast[i] as Dictionary
			if int(s["st"]) != 4 or float(s["el"]) < tm.x * 0.5:
				continue
			var lp := _effective_limb_pos(s, wep)
			apex_from_ck = maxf(apex_from_ck, (lp - Pc).dot(fc))
		if apex_from_ck < -50.0:
			apex_from_ck = limb_ck_fwd

		var lunge_to_ck := (Pc - p_first).dot(f_first)
		var d_hit := lunge_to_ck + hit_fwd_max
		var d_touch := maxf(0.0, apex_from_cast0 + r_t)
		var phantom_m := hit_fwd_max - (apex_from_ck + r_t)
		var gap_at_hit_m := maxf(0.0, hit_fwd_max - r_t - limb_ck_fwd)
		var check_ms := float(s_ck["el"]) * 1000.0
		var apex_ms := float(sa["el"]) * 1000.0
		var dt_ms := apex_ms - check_ms
		var overlay_d := snappedf(clampf(d_hit - 0.10, 0.80, 5.00), 0.1)

		var apex_inside := COMBAT_HITBOX_XRAY.is_point_inside_spec(spec, Pc, fc, apex_pos)
		var ck_inside := COMBAT_HITBOX_XRAY.is_point_inside_spec(spec, Pc, fc, limb_ck)

		var row := PackedStringArray([
			body, wep, sc, str(ci), mv_id, sm, str(mv.get("motion_style", "")), emit,
			spec_src, spec_kind,
			"%.2f" % float(spec.get("c_fwd", 0.0)), "%.2f" % float(spec.get("c_h", 0.9)),
			"%.2f" % float(spec.get("r", 0.0)), "%.2f" % float(spec.get("length", 0.0)),
			"%.2f" % hit_fwd_max, "%.2f" % limb_ck_fwd, "%.2f" % limb_ck_h,
			"%.2f" % apex_fwd, "%.2f" % apex_h, "%.2f" % apex_from_ck,
			"%.2f" % d_hit, "%.2f" % d_touch, "%.2f" % phantom_m, "%.2f" % gap_at_hit_m,
			"%.0f" % check_ms, "%.0f" % apex_ms, "%.0f" % dt_ms,
			str(apex_inside), str(ck_inside),
			best_sock, "%.2f" % best_sock_fwd, best_bone, "%.2f" % best_bone_fwd, "%.2f" % lunge,
			str(checks.size()), str(s_ck["clip"]), "%.3f" % float(s_ck["u"]), str(sa["clip"]), "%.3f" % float(sa["u"]),
		])
		f_all_moves.store_line("\t".join(row))

		ranked_entries.append({
			"body": body,
			"weapon": wep,
			"scen": sc,
			"cast": ci,
			"move": mv_id,
			"sm": sm,
			"spec_kind": spec_kind,
			"spec_source": spec_src,
			"d_hit": d_hit,
			"d_touch": d_touch,
			"phantom_m": phantom_m,
			"gap_at_hit_m": gap_at_hit_m,
			"check_ms": check_ms,
			"apex_ms": apex_ms,
			"dt_ms": dt_ms,
			"overlay_d": overlay_d,
		})
		print("XRAY_AUDIT %s %s %s c%d id=%s kind=%s(%s) fwd_max=%.2f apex_ck=%.2f phantom=%.2fm dt=%.0fms" % [body, wep, sc, ci, mv_id, spec_kind, spec_src, hit_fwd_max, apex_from_ck, phantom_m, dt_ms])


func _sweep_one(body: String, wep: String, sc: String, d: float) -> void:
	var frames: Array = await _run_frames(sc, d)
	var casts := _split_casts(frames)
	var any_hit_or_touch := false
	var ci := 0
	for cast in casts:
		ci += 1
		var c0 := cast[0] as Dictionary
		var mv := c0["mv"] as Dictionary
		var sm := str(c0["sm"])
		var checks := _check_ticks(cast)
		var spec := _resolve_cast_spec(cast, checks, mv, sm)
		if not bool(spec.get("valid", false)):
			_fail_fatal("XRAY_FATAL_INVALID_SPEC: body=%s weapon=%s scen=%s move=%s sm=%s err=%s" % [body, wep, sc, str(mv.get("id", "")), sm, str(spec.get("error", "invalid"))])
			return
		var hp0 := float(c0["ehp"])
		var hit := false
		var hit_i := -1
		var emin := 99.0
		var emin_el := 0.0
		var amin := 99.0
		for i in cast.size():
			var s := cast[i] as Dictionary
			if not hit and float(s["ehp"]) < hp0 - 0.001:
				hit = true
				hit_i = i
			if int(s["st"]) == 4:
				if float(s["gap_emit"]) < emin:
					emin = float(s["gap_emit"])
					emin_el = float(s["el"])
				amin = minf(amin, float(s["gap_any"]))
		var ck_ms := PackedStringArray()
		for ix in checks:
			ck_ms.append("%.0f" % (float((cast[ix] as Dictionary)["el"]) * 1000.0))
		var row := PackedStringArray([body, wep, sc, "%.1f" % d, str(ci), str(mv.get("id", "")), sm, str(hit)])
		if hit:
			var sh := cast[hit_i] as Dictionary
			var Pq: Vector3 = sh["P"]
			var Qq: Vector3 = sh["Q"]
			row.append_array(PackedStringArray([
				"%.0f" % (float(sh["el"]) * 1000.0),
				"%.2f" % Vector2(Qq.x - Pq.x, Qq.z - Pq.z).length(),
				"%.2f" % float(sh["gap_emit"]),
				"%.2f" % float(sh["gap_any"]),
			]))
		else:
			row.append_array(PackedStringArray(["", "", "", ""]))
		row.append_array(PackedStringArray([
			"%.2f" % emin,
			"%.0f" % (emin_el * 1000.0),
			"%.2f" % amin,
			str(bool((cast[cast.size() - 1] as Dictionary)["landed"]) or hit),
			"|".join(ck_ms),
		]))
		f_sweep.store_line("\t".join(row))
		if hit or emin <= 0.0:
			any_hit_or_touch = true
	_last_far_hit = any_hit_or_touch
	print("XRAY_SWEEP %s %s %s d=%.1f casts=%d hit_or_touch=%s" % [body, wep, sc, d, casts.size(), str(any_hit_or_touch)])
