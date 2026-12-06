extends SceneTree
## Single-Boot Vulkan Forward+ 72-Clip Move Matrix + Showcase Clips Batch Capturer.
## Scratch outputs go strictly outside the git repo to C:/dev/emped_videos/move_matrix_raw/.
## NEVER modifies override.cfg or writes to user://.
##
## Usage:
##   Godot_v4.7.2-stable_win64_console.exe --path C:\dev\emped --rendering-method forward_plus ^
##     --windowed --resolution 640x360 --fixed-fps 60 --disable-vsync -s tools/capture_move_matrix_batch.gd
## Optional CLI flags (after -- or directly; combinable):
##   --only-matrix   Capture the 72 matrix clips (640x360)
##   --only-after    Capture studio_after_3s (640x360)
##   --only-hero     Capture v4_hero_gameplay_3s (960x540, HUD visible)
##   --only-10s      Capture v4_full_combat_10s (960x540, HUD visible)
##   --clip=<id>     Capture only the matching matrix clip id (e.g. --clip=agile_sword_air_route)
##   --filter=<list> Capture comma-separated subset(s): body:weapon:cmd or clip_key
##                   (e.g. --filter=agile:sword:zxc,heavy:bare:dash_cx; also env SHOOT_STUDIO_FILTER)

const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")
const COMBAT_HUD_POLISH := preload("res://scripts/modules/ui_panels/combat_hud_polish.gd")

const OUT_ROOT := "C:/dev/emped_videos/move_matrix_raw"
const CAPTURE_STRIDE := 2  # 60Hz physics -> 30fps output
const TICKS_SHORT := 168   # 84 frames @ 30fps = 2.80s
const TICKS_3S := 180      # 90 frames @ 30fps = 3.00s
const TICKS_DASH := 192    # 96 frames @ 30fps = 3.20s
const TICKS_AIR := 204     # 102 frames @ 30fps = 3.40s
const TICKS_10S := 600     # 300 frames @ 30fps = 10.00s
const FIXED_DT_MS := 1000.0 / 60.0

const BODIES: Array[Dictionary] = [
	{"id": "body_agile", "short": "agile", "engine_name": "날렵이"},
	{"id": "body_balanced", "short": "balanced", "engine_name": "평범이"},
	{"id": "body_heavy", "short": "heavy", "engine_name": "뚱이"},
]

const WEAPONS: Array[Dictionary] = [
	{"id": "bare_fist", "short": "bare", "label": "맨손"},
	{"id": "boxing_gloves", "short": "gloves", "label": "복싱 글러브"},
	{"id": "blade_sword", "short": "sword", "label": "한 자루의 검"},
]

const CMD_SLOTS: Array[Dictionary] = [
	{"slot_order": 1, "cmd_id": "ccc", "ticks": TICKS_SHORT},
	{"slot_order": 2, "cmd_id": "xx_ccx", "ticks": TICKS_SHORT},
	{"slot_order": 3, "cmd_id": "air_route", "ticks": TICKS_AIR},
	{"slot_order": 4, "cmd_id": "dash_atk", "ticks": TICKS_DASH},
	{"slot_order": 5, "cmd_id": "zc", "ticks": TICKS_SHORT},
	{"slot_order": 6, "cmd_id": "zx", "ticks": TICKS_SHORT},
	{"slot_order": 7, "cmd_id": "zxc", "ticks": TICKS_3S},
	{"slot_order": 8, "cmd_id": "xc_guard", "ticks": TICKS_3S},
]

var _held_keys: Dictionary = {}
var _bracket_re: RegEx = null
var _trail_hint_re: RegEx = null
var _audit_cam: Camera3D = null


func _init() -> void:
	_bracket_re = RegEx.new()
	_bracket_re.compile("^\\[[^\\]]+\\]\\s*")
	_trail_hint_re = RegEx.new()
	_trail_hint_re.compile("\\s*\\((?:→[^)]*|다운 피니시|띄우기→[^)]*)\\)")
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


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


func _release_all_inputs() -> void:
	for k in _held_keys.keys().duplicate():
		_key(k as Key, false)
	_held_keys.clear()
	for act in [
		"move_left", "move_right", "move_up", "move_down",
		"jump", "attack_weak", "attack_strong", "skill_special",
		"dash", "grab", "guard", "ultimate_skill"
	]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


func _set_action(action_name: String, pressed: bool) -> void:
	if not InputMap.has_action(action_name):
		return
	if pressed:
		Input.action_press(action_name)
	else:
		Input.action_release(action_name)


func _release_move_actions() -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "dash"]:
		_set_action(act, false)


func _clear_dir(abs_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var d := DirAccess.open(abs_dir)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while fn != "":
		if not d.current_is_dir() and fn.ends_with(".png"):
			d.remove(fn)
		fn = d.get_next()
	d.list_dir_end()


func _write_json(abs_path: String, data: Variant) -> void:
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f == null:
		printerr("[MATRIX_CAP] Failed to open json for write: %s" % abs_path)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	f.close()


func _clean_move_label(raw: String) -> String:
	var s := raw.strip_edges()
	if s.is_empty():
		return ""
	s = _bracket_re.sub(s, "", true)
	s = _trail_hint_re.sub(s, "", true)
	return s.strip_edges()


func _attacker_look(body_morph_id: String, weapon_id: String) -> Dictionary:
	match body_morph_id:
		"body_agile":
			return {
				"body_id": "body_female_agile",
				"head_id": "head_female_03_sharp",
				"outfit_id": "base",
				"face_preset_idx": 3,
				"hair_id": "hair_03_high_ponytail",
				"wig_id": "wig_03_high_ponytail",
				"eye_style": "eye_female_01_anime",
				"hair_tint": "cobalt",
				"weapon_id": weapon_id,
			}
		"body_heavy":
			return {
				"body_id": "body_male_heavy",
				"head_id": "head_male_03_broad",
				"outfit_id": "base",
				"face_preset_idx": 2,
				"hair_id": "hair_05_wolf_cut",
				"wig_id": "wig_06_wolf_cut",
				"eye_style": "eye_male_03_fierce",
				"hair_tint": "obsidian",
				"weapon_id": weapon_id,
			}
		_:
			return {
				"body_id": "body_male_balanced",
				"head_id": "head_male_01_standard",
				"outfit_id": "base",
				"face_preset_idx": 0,
				"hair_id": "hair_01_spiky_short",
				"wig_id": "wig_01_spiky_short",
				"eye_style": "eye_male_01_hero",
				"hair_tint": "vermilion",
				"weapon_id": weapon_id,
			}


func _dummy_look(attacker_body_id: String) -> Dictionary:
	if attacker_body_id == "body_balanced":
		return {
			"body_id": "body_female_agile",
			"head_id": "head_female_01_standard",
			"outfit_id": "base",
			"face_preset_idx": 1,
			"hair_id": "hair_02_bob_cut",
			"wig_id": "wig_02_bob_cut",
			"eye_style": "eye_female_02_soft",
			"hair_tint": "natural",
			"weapon_id": "bare_fist",
		}
	return {
		"body_id": "body_male_balanced",
		"head_id": "head_male_02_sharp",
		"outfit_id": "base",
		"face_preset_idx": 0,
		"hair_id": "hair_05_wolf_cut",
		"wig_id": "wig_06_wolf_cut",
		"eye_style": "eye_male_04_calm",
		"hair_tint": "natural",
		"weapon_id": "bare_fist",
	}


func _count_visible_meshes(root_node: Node) -> int:
	if not is_instance_valid(root_node):
		return 0
	var count := 0
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur.is_queued_for_deletion():
			continue
		if cur is Node3D and not (cur as Node3D).visible:
			continue
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null and mi.visible:
				count += 1
		for ch in cur.get_children():
			stack.append(ch)
	return count


func _apply_full_look(f: FighterBase, cfg_dict: Dictionary, clear_mypage_skills: bool = true) -> void:
	var clean := MY_PAGE_STORE.sanitize_loadout(cfg_dict)
	var bmeta := MY_PAGE_STORE.get_body_meta(String(clean["body_id"]))
	var morph_id := String(bmeta.get("body_morph_id", "body_balanced"))
	var wep_id := String(clean.get("weapon_id", "bare_fist"))
	f.body_weapon_id = ""
	if is_instance_valid(f.sd_rig) and f.sd_rig.has_method("apply_modular_v2_loadout"):
		f.sd_rig.apply_modular_v2_loadout(MY_PAGE_STORE.to_assembler_config(clean))
	f.equip_body_morph(morph_id, true)
	f.equip_body_weapon(wep_id, true)
	if is_instance_valid(f.sd_rig) and wep_id == "blade_sword":
		if _count_visible_meshes(f.sd_rig.right_hand_attach) <= 0:
			f.sd_rig._build_body_shared_blade_sword(morph_id)
			f.sd_rig._sync_bone_attachments()
	if is_instance_valid(f.sd_rig):
		EYE_PROJECTOR.apply_to_rig(
			f.sd_rig,
			String(clean.get("eye_style", "eye_female_01_anime")),
			MY_PAGE_STORE.get_eye_transform(clean)
		)
	if clear_mypage_skills:
		f.set_mypage_skill_loadout({})


func _get_fighters(main: MainGame) -> Array:
	var p: FighterBase = main.player
	var e: FighterBase = null
	for f in main._all_fighters:
		if is_instance_valid(f) and f != p:
			e = f
			break
	return [p, e]


func _face_target(a: FighterBase, b: FighterBase) -> void:
	if not is_instance_valid(a) or not is_instance_valid(b):
		return
	var d := b.global_position - a.global_position
	d.y = 0.0
	if d.length_squared() > 0.0004:
		a.facing_dir = d.normalized()
		if a.has_method("_update_visual_facing"):
			a._update_visual_facing()


func _starting_spacing(body_id: String, weapon_id: String, cmd_id: String = "") -> float:
	if cmd_id == "dash_atk":
		return 2.65
	if cmd_id == "xc_guard":
		return 1.40
	if body_id == "body_heavy":
		return 1.38 if weapon_id == "blade_sword" else 1.28
	if weapon_id == "blade_sword":
		return 1.56
	return 1.38


func _update_matrix_camera(p: FighterBase, e: FighterBase) -> void:
	if not is_instance_valid(_audit_cam):
		return
	var mid := (p.global_position + e.global_position) * 0.5
	mid.y = clampf(maxf(p.global_position.y, e.global_position.y) * 0.52 + 0.96, 0.96, 2.40)
	_audit_cam.fov = 33.5
	_audit_cam.make_current()
	_audit_cam.global_position = mid + Vector3(0.0, 2.15, 4.75)
	_audit_cam.look_at(mid)


func _reset_bout(main: MainGame, p: FighterBase, e: FighterBase, spacing: float, guard_dummy: bool) -> void:
	_release_all_inputs()
	if p is PlayerFighter:
		(p as PlayerFighter).touch_release_all()
		(p as PlayerFighter).touch_guard_held = false
	for pr in main.projectiles_node.get_children():
		pr.queue_free()
	VfxHelper.recycle_children(main.effects_node)

	p.training_infinite_mp = true
	e.training_infinite_mp = false
	p.reset_for_match(Vector3(-spacing * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(spacing * 0.5, 0.05, 0.0), Vector3.LEFT)
	p.max_hp = 120.0
	p.hp = 120.0
	p.max_mp = 100.0
	p.mp = 100.0
	e.max_hp = 500.0
	e.hp = 500.0
	e.max_mp = 100.0
	e.mp = 100.0
	e._down_otg_used = false
	e._victim_jw_bounce_count = 0
	e.invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0
	if e is EnemyAIFighter:
		var ai := e as EnemyAIFighter
		ai.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD if guard_dummy else EnemyAIFighter.BrainMode.DUMMY_IDLE)
		ai._ai_attack_cooldown = 999.0
	SfxHelper.set_muted(false)
	SfxHelper.set_master_volume_linear(1.0)


func _save_frame(abs_dir: String, idx: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		printerr("[MATRIX_CAP] null image idx=%d dir=%s" % [idx, abs_dir])
		return
	var path := "%s/f_%04d.png" % [abs_dir, idx]
	var err := img.save_png(path)
	if err != OK:
		printerr("[MATRIX_CAP] save_png err=%d path=%s" % [err, path])


func _slot_meta_info(body_id: String, cmd_id: String, style_cfg: Dictionary, executed_labels: Array[String]) -> Dictionary:
	var c_arr: Array = style_cfg.get("c_combo", [])
	var x_arr: Array = style_cfg.get("x_combo", [])
	var specials: Dictionary = style_cfg.get("specials", {}) as Dictionary
	var cx_mv: Dictionary = style_cfg.get("cx_branch", {}) as Dictionary
	var air_c_mv: Dictionary = style_cfg.get("air_c", {}) as Dictionary
	var air_x_mv: Dictionary = style_cfg.get("air_x", {}) as Dictionary
	var dc_mv: Dictionary = style_cfg.get("d_c", {}) as Dictionary
	var dx_mv: Dictionary = style_cfg.get("d_x", {}) as Dictionary

	var c1_l := _clean_move_label(str((c_arr[0] as Dictionary).get("label", "약타 1")) if c_arr.size() >= 1 else "약타 1")
	var c2_l := _clean_move_label(str((c_arr[1] as Dictionary).get("label", "약타 2")) if c_arr.size() >= 2 else "약타 2")
	var c3_l := _clean_move_label(str((c_arr[2] as Dictionary).get("label", "약타 3")) if c_arr.size() >= 3 else "약타 3")
	var x1_l := _clean_move_label(str((x_arr[0] as Dictionary).get("label", "강타 1")) if x_arr.size() >= 1 else "강타 1")
	var x2_l := _clean_move_label(str((x_arr[1] as Dictionary).get("label", "강타 2")) if x_arr.size() >= 2 else "강타 2")
	var cx_l := _clean_move_label(str(cx_mv.get("label", "브랜치 강타")))
	var ac_l := _clean_move_label(str(air_c_mv.get("label", "공중 약타")))
	var ax_l := _clean_move_label(str(air_x_mv.get("label", "공중 강타")))
	var dc_l := _clean_move_label(str(dc_mv.get("label", "대시 약타")))
	var dx_l := _clean_move_label(str(dx_mv.get("label", "대시 강타")))

	var keycaps: Array[String] = []
	var role := ""
	var title := ""

	match cmd_id:
		"ccc":
			keycaps = ["C", "·", "C", "·", "C"]
			role = "기본 약타 3연타"
			title = "%s → %s → %s" % [c1_l, c2_l, c3_l]
		"xx_ccx":
			if body_id == "body_balanced":
				keycaps = ["C", "·", "C", "·", "X"]
				role = "강타 / 1차 바운딩 연계"
				title = "%s → %s → %s" % [c1_l, c2_l, cx_l]
			else:
				keycaps = ["X", "·", "X"]
				role = "강타 / 띄우기·땅찍 연계"
				title = "%s → %s" % [x1_l, x2_l]
		"air_route":
			if body_id == "body_agile":
				keycaps = ["C", "·", "X", "→", "V", "·", "C", "·", "X"]
				role = "공중 / 주력 콤보"
				title = "%s → %s → %s → %s" % [c1_l, cx_l, ac_l, ax_l]
			elif body_id == "body_balanced":
				keycaps = ["C", "·", "C", "·", "X", "→", "→→C", "·", "X"]
				role = "공중 / 주력 콤보"
				title = "%s → %s → %s → 밀쳐내기 피니시!" % [c1_l, cx_l, dc_l]
			else:
				keycaps = ["C", "·", "X", "→", "V", "·", "X"]
				role = "공중 / 주력 콤보"
				title = "%s → %s → %s" % [c1_l, cx_l, ax_l]
		"dash_atk":
			keycaps = ["→→", "C", "·", "→→", "X"]
			role = "대시 약타 · 대시 강타"
			title = "%s → %s" % [dc_l, dx_l]
		"zc":
			keycaps = ["Z", "+", "C"]
			role = "특수기 1 (견제·접근)"
			title = _clean_move_label(str((specials.get("a_s", {}) as Dictionary).get("label", "특수기 1")))
		"zx":
			keycaps = ["Z", "+", "X"]
			role = "특수기 2 (띄우기·바운드·강타)"
			title = _clean_move_label(str((specials.get("a_b", {}) as Dictionary).get("label", "특수기 2")))
		"zxc":
			keycaps = ["Z", "+", "X", "+", "C"]
			role = "30MP 초필살기 (Z+XC / E)"
			title = _clean_move_label(str((specials.get("a_x", {}) as Dictionary).get("label", "30MP 초필살기")))
		"xc_guard":
			keycaps = ["X", "+", "C", "→", "반격 C"]
			role = "전방 가드 & 가드 반격"
			title = "전방 가드(X+C) → 가드 반격(C)"

	if title.is_empty() and not executed_labels.is_empty():
		title = " → ".join(executed_labels)
	return {"keycaps": keycaps, "cmd_role": role, "title_ko": title}


func _capture_single_matrix_clip(
	main: MainGame,
	p: FighterBase,
	e: FighterBase,
	body_info: Dictionary,
	wep_info: Dictionary,
	slot_info: Dictionary,
	force_idle_for_xc: bool = false
) -> Dictionary:
	var body_id := String(body_info["id"])
	var body_short := String(body_info["short"])
	var wep_id := String(wep_info["id"])
	var wep_short := String(wep_info["short"])
	var cmd_id := String(slot_info["cmd_id"])
	var slot_order := int(slot_info["slot_order"])
	var total_ticks := int(slot_info["ticks"])

	var clip_id := "%s_%s_%s" % [body_short, wep_short, cmd_id]
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	var spacing := _starting_spacing(body_id, wep_id, cmd_id)
	var use_guard_dummy := false
	_reset_bout(main, p, e, spacing, use_guard_dummy)
	await _frames(8)
	_face_target(p, e)
	_face_target(e, p)
	_update_matrix_camera(p, e)
	await _frames(4)

	var sword_ok := _count_visible_meshes(p.right_hand_attach) > 0
	if wep_id == "blade_sword" and not sword_ok and is_instance_valid(p.sd_rig):
		p.sd_rig._build_body_shared_blade_sword(body_id)
		p.sd_rig._sync_bone_attachments()
		await _frames(2)
		sword_ok = _count_visible_meshes(p.right_hand_attach) > 0

	var frame_idx := 0
	var hits_landed := 0
	var total_damage := 0.0
	var prev_e_hp := e.hp
	var prev_guard_broken := false
	var executed_labels: Array[String] = []
	var last_cast_seq := -1

	# Adaptive state-machine choreography driver
	var stage := 0
	var wait_ticks := 0
	var hold_release_tick := -1
	var hold_keys_pending: Array[Key] = []
	var dir_release_tick := -1
	var dir_release_key: Key = KEY_NONE
	var dash_phase := 0
	var active_dash_key: Key = KEY_RIGHT
	var guard_blocked := false

	SfxHelper.begin_event_capture()

	for tick in total_ticks:
		p.mp = p.max_mp
		if e.hp < 120.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0

		if hold_release_tick == tick:
			for hk in hold_keys_pending:
				_key(hk, false)
			hold_keys_pending.clear()
		if dir_release_tick == tick and dir_release_key != KEY_NONE:
			_key(dir_release_key, false)
			dir_release_key = KEY_NONE

		match cmd_id:
			"ccc":
				if stage == 0 and tick == 6:
					_face_target(p, e)
					_key(KEY_C, true)
					hold_release_tick = tick + 2
					hold_keys_pending = [KEY_C]
					stage = 1
					wait_ticks = 0
				elif stage == 1:
					wait_ticks += 1
					if wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("c") or p.state != FighterBase.State.ATTACK):
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 2
						wait_ticks = 0
					elif wait_ticks >= 48:
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 2
						wait_ticks = 0
				elif stage == 2:
					wait_ticks += 1
					if wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("c") or p.state != FighterBase.State.ATTACK):
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 3
					elif wait_ticks >= 52:
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 3

			"xx_ccx":
				if body_id == "body_balanced":
					if stage == 0 and tick == 6:
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 1
						wait_ticks = 0
					elif stage == 1:
						wait_ticks += 1
						if (wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("c") or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 44:
							_face_target(p, e)
							_key(KEY_C, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_C]
							stage = 2
							wait_ticks = 0
					elif stage == 2:
						wait_ticks += 1
						if (wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("x") or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 46:
							_face_target(p, e)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 3
				else:
					if stage == 0 and tick == 6:
						_face_target(p, e)
						_key(KEY_X, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_X]
						stage = 1
						wait_ticks = 0
					elif stage == 1:
						wait_ticks += 1
						var ready_x2 := false
						if body_id == "body_heavy":
							ready_x2 = (wait_ticks >= 6 and p._attack_landed_this_move and (p._can_bounce_followup_cancel_now() or p._can_chain_cancel_now("x") or p.state != FighterBase.State.ATTACK))
						else:
							ready_x2 = (wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("x") or p.state != FighterBase.State.ATTACK))
						if ready_x2 or wait_ticks >= 54:
							_face_target(p, e)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 2

			"air_route":
				if body_id == "body_agile":
					if stage == 0 and tick == 6:
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 1
						wait_ticks = 0
					elif stage == 1:
						wait_ticks += 1
						if (wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("x") or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 36:
							_face_target(p, e)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 2
							wait_ticks = 0
					elif stage == 2:
						wait_ticks += 1
						if (wait_ticks >= 8 and p._attack_landed_this_move and e.global_position.y >= 0.85 and (p._can_jump_cancel_now() or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 44:
							_face_target(p, e)
							_key(KEY_V, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_V]
							stage = 3
							wait_ticks = 0
					elif stage == 3:
						wait_ticks += 1
						if (wait_ticks >= 6 and p.state != FighterBase.State.CHASE_DASH and p.global_position.y >= 0.55) or wait_ticks >= 16:
							_face_target(p, e)
							_key(KEY_C, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_C]
							stage = 4
							wait_ticks = 0
					elif stage == 4:
						wait_ticks += 1
						if (wait_ticks >= 5 and p._attack_landed_this_move and (p._attack_hit_done or p._can_chain_cancel_now("x"))) or wait_ticks >= 24:
							_face_target(p, e)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 5

				elif body_id == "body_balanced":
					if stage == 0 and tick == 6:
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 1
						wait_ticks = 0
					elif stage == 1:
						wait_ticks += 1
						if (wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("c") or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 36:
							_face_target(p, e)
							_key(KEY_C, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_C]
							stage = 2
							wait_ticks = 0
					elif stage == 2:
						wait_ticks += 1
						if (wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("x") or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 40:
							_face_target(p, e)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 3
							wait_ticks = 0
					elif stage == 3:
						wait_ticks += 1
						if (wait_ticks >= 8 and (e._ground_bounce_done or e._victim_jw_bounce_count >= 1) and (p._can_dash_cancel_now() or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 52:
							stage = 4
							dash_phase = 0
							wait_ticks = 0
					elif stage == 4:
						# Double-tap dash toward enemy -> Dash C pickup!
						dash_phase += 1
						if dash_phase == 1:
							_key(KEY_RIGHT, true)
						elif dash_phase == 3:
							_key(KEY_RIGHT, false)
						elif dash_phase == 5:
							_key(KEY_RIGHT, true)
						elif dash_phase >= 7:
							var gap_x := e.global_position.x - p.global_position.x
							if gap_x <= 1.80 or dash_phase >= 14:
								_key(KEY_C, true)
								hold_release_tick = tick + 2
								hold_keys_pending = [KEY_C, KEY_RIGHT]
								stage = 5
								wait_ticks = 0
					elif stage == 5:
						wait_ticks += 1
						if (wait_ticks >= 5 and p._attack_landed_this_move and (p._can_chain_cancel_now("x") or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 38:
							_face_target(p, e)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 6

				else:
					# Heavy: C -> X (knockdown) -> step/jump right V -> Air X OTG meteor slam!
					if stage == 0 and tick == 6:
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 1
						wait_ticks = 0
					elif stage == 1:
						wait_ticks += 1
						if (wait_ticks >= 4 and p._attack_landed_this_move and (p._can_chain_cancel_now("x") or p.state != FighterBase.State.ATTACK)) or wait_ticks >= 46:
							_face_target(p, e)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 2
							wait_ticks = 0
					elif stage == 2:
						wait_ticks += 1
						if (wait_ticks >= 10 and e.state == FighterBase.State.DOWNED and p.state != FighterBase.State.ATTACK) or wait_ticks >= 56:
							var dx := e.global_position.x - p.global_position.x
							if dx > 0.75:
								_key(KEY_RIGHT, true)
							_key(KEY_V, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_V]
							stage = 3
							wait_ticks = 0
					elif stage == 3:
						wait_ticks += 1
						var dist_otg := absf(e.global_position.x - p.global_position.x)
						if dist_otg <= 0.85 or wait_ticks >= 13:
							_key(KEY_RIGHT, false)
						if (wait_ticks >= 9 and dist_otg <= 1.25) or wait_ticks >= 14:
							_key(KEY_RIGHT, false)
							_key(KEY_X, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_X]
							stage = 4

			"dash_atk":
				if stage == 0 and tick == 6:
					_face_target(p, e)
					_key(KEY_RIGHT, true)
					stage = 1
					wait_ticks = 0
				elif stage == 1:
					wait_ticks += 1
					if wait_ticks == 2:
						_key(KEY_RIGHT, false)
					elif wait_ticks == 4:
						_key(KEY_RIGHT, true)
					elif wait_ticks >= 6:
						var hgap1 := Vector2(e.global_position.x - p.global_position.x, e.global_position.z - p.global_position.z).length()
						if (p.state == FighterBase.State.DASH and hgap1 <= 2.15) or wait_ticks >= 12:
							_face_target(p, e)
							_key(KEY_C, true)
							hold_release_tick = tick + 2
							hold_keys_pending = [KEY_C]
							dir_release_tick = tick + 3
							dir_release_key = KEY_RIGHT
							stage = 2
							wait_ticks = 0
				elif stage == 2:
					wait_ticks += 1
					var p_free := (
						wait_ticks >= 10
						and p.state != FighterBase.State.ATTACK
						and p.state != FighterBase.State.DASH
						and p.state != FighterBase.State.BRAKE
					)
					if body_id == "body_balanced":
						if (wait_ticks >= 3 and p._attack_landed_this_move and p._can_dash_cancel_now()) or p_free or wait_ticks >= 24:
							_release_all_inputs()
							_face_target(p, e)
							stage = 4
							wait_ticks = 2
							dash_phase = 0
					else:
						var dx_w := e.global_position.x - p.global_position.x
						var hsep_w := Vector2(dx_w, e.global_position.z - p.global_position.z).length()
						if p_free and hsep_w < 2.10:
							var away_w := KEY_LEFT if dx_w >= 0.0 else KEY_RIGHT
							_key(away_w, true)
						else:
							_key(KEY_LEFT, false)
							_key(KEY_RIGHT, false)
						var e_hittable := (
							e.state != FighterBase.State.DOWNED
							and e.state != FighterBase.State.WAKEUP_ROLL
							and not e.is_invincible()
							and e.global_position.y <= 0.35
						)
						if (p_free and e_hittable) or wait_ticks >= 48:
							_release_all_inputs()
							_face_target(p, e)
							stage = 3
							wait_ticks = 0
							dash_phase = 0
				elif stage == 3:
					wait_ticks += 1
					var dx_sep := e.global_position.x - p.global_position.x
					var hsep := Vector2(dx_sep, e.global_position.z - p.global_position.z).length()
					if wait_ticks == 1 and hsep >= 1.95:
						stage = 4
						wait_ticks = 0
						dash_phase = 0
					else:
						var away_key := KEY_LEFT if dx_sep >= 0.0 else KEY_RIGHT
						if hsep < 2.12 and wait_ticks <= 14:
							_key(away_key, true)
						else:
							_key(away_key, false)
							if wait_ticks >= 18 or (wait_ticks >= 4 and hsep >= 2.12):
								_key(away_key, false)
								stage = 4
								wait_ticks = 0
								dash_phase = 0
				elif stage == 4:
					wait_ticks += 1
					if wait_ticks >= 3:
						dash_phase += 1
						if dash_phase == 1:
							active_dash_key = KEY_RIGHT if (e.global_position.x - p.global_position.x) >= 0.0 else KEY_LEFT
							_face_target(p, e)
							_key(active_dash_key, true)
						elif dash_phase == 3:
							_key(active_dash_key, false)
						elif dash_phase == 5:
							_key(active_dash_key, true)
						elif dash_phase >= 6:
							var hgap2 := Vector2(e.global_position.x - p.global_position.x, e.global_position.z - p.global_position.z).length()
							if (p.state == FighterBase.State.DASH and hgap2 <= 2.25) or dash_phase >= 14:
								_face_target(p, e)
								_key(KEY_X, true)
								hold_release_tick = tick + 2
								hold_keys_pending = [KEY_X]
								dir_release_tick = tick + 3
								dir_release_key = active_dash_key
								stage = 5

			"zc":
				if stage == 0 and tick == 6:
					_face_target(p, e)
					_key(KEY_Z, true)
					stage = 1
				elif stage == 1 and tick == 8:
					_key(KEY_C, true)
					stage = 2
				elif stage == 2 and tick == 10:
					_key(KEY_C, false)
					stage = 3
				elif stage == 3 and tick == 12:
					_key(KEY_Z, false)
					stage = 4

			"zx":
				if stage == 0 and tick == 6:
					_face_target(p, e)
					_key(KEY_Z, true)
					stage = 1
				elif stage == 1 and tick == 8:
					_key(KEY_X, true)
					stage = 2
				elif stage == 2 and tick == 10:
					_key(KEY_X, false)
					stage = 3
				elif stage == 3 and tick == 12:
					_key(KEY_Z, false)
					stage = 4

			"zxc":
				if stage == 0 and tick == 6:
					_face_target(p, e)
					_key(KEY_Z, true)
					stage = 1
				elif stage == 1 and tick == 8:
					_key(KEY_X, true)
					_key(KEY_C, true)
					stage = 2
				elif stage == 2 and tick == 11:
					_key(KEY_X, false)
					_key(KEY_C, false)
					stage = 3
				elif stage == 3 and tick == 14:
					_key(KEY_Z, false)
					stage = 4
				elif stage == 4 and tick == 16:
					if p.state != FighterBase.State.ATTACK:
						_face_target(p, e)
						_key(KEY_E, true)
						hold_release_tick = 18
						hold_keys_pending = [KEY_E]
					stage = 5

			"xc_guard":
				if stage == 0 and tick == 6:
					_face_target(p, e)
					_face_target(e, p)
					_key(KEY_X, true)
					_key(KEY_C, true)
					stage = 1
				elif stage == 1 and tick == 14:
					_face_target(e, p)
					e.try_weak_attack()
					stage = 2
					wait_ticks = 0
				elif stage == 2:
					wait_ticks += 1
					if p._guard_counter_timer > 0.0:
						guard_blocked = true
					if guard_blocked or wait_ticks >= 22:
						_key(KEY_X, false)
						_key(KEY_C, false)
						stage = 3
						wait_ticks = 0
					elif wait_ticks == 14 and e.state != FighterBase.State.ATTACK:
						_face_target(e, p)
						e.try_weak_attack()
				elif stage == 3:
					wait_ticks += 1
					if wait_ticks == 1:
						_face_target(p, e)
						_key(KEY_C, true)
						hold_release_tick = tick + 2
						hold_keys_pending = [KEY_C]
						stage = 4

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if p.state == FighterBase.State.ATTACK and p._attack_cast_seq != last_cast_seq and not p._active_move.is_empty():
			last_cast_seq = p._attack_cast_seq
			var lbl := _clean_move_label(str(p._active_move.get("label", "")))
			if not lbl.is_empty() and (executed_labels.is_empty() or executed_labels[executed_labels.size() - 1] != lbl):
				executed_labels.append(lbl)

		var hp_drop := prev_e_hp - e.hp
		var gb_now := e._is_guard_crushed
		if hp_drop > 0.1 or (gb_now and not prev_guard_broken):
			hits_landed += 1
			total_damage += maxf(0.0, hp_drop)
		prev_e_hp = e.hp
		prev_guard_broken = gb_now

		_update_matrix_camera(p, e)

		if tick % CAPTURE_STRIDE == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	_release_all_inputs()
	var events := SfxHelper.end_event_capture()

	var slot_meta := _slot_meta_info(body_id, cmd_id, p.style_cfg, executed_labels)
	var first_whoosh_ms := -1
	var first_hit_ms := -1
	for ev in events:
		var rp := String(ev.get("res_path", ""))
		var ms := int(ev.get("ms", 0))
		if first_whoosh_ms < 0 and ("whoosh" in rp or "slash.ogg" in rp or "awakening.ogg" in rp):
			first_whoosh_ms = ms
		if first_hit_ms < 0 and ("hit" in rp or "heavy" in rp or "guard_block" in rp or "guard_counter" in rp or "guard_break" in rp or "special_burst" in rp or "ground_bounce" in rp):
			first_hit_ms = ms
	if first_whoosh_ms < 0 and not events.is_empty():
		first_whoosh_ms = int((events[0] as Dictionary).get("ms", 0))
	if first_hit_ms < 0 and events.size() >= 2:
		first_hit_ms = int((events[1] as Dictionary).get("ms", first_whoosh_ms))
	elif first_hit_ms < 0:
		first_hit_ms = maxi(0, first_whoosh_ms)

	var dur_sec := snappedf(float(frame_idx) / 30.0, 0.01)
	var meta := {
		"id": "mtx_%s" % clip_id,
		"clip_key": clip_id,
		"body_id": body_id,
		"body_short": body_short,
		"weapon_id": wep_id,
		"weapon_short": wep_short,
		"slot_order": slot_order,
		"cmd_id": cmd_id,
		"keycaps": slot_meta["keycaps"],
		"cmd_role": slot_meta["cmd_role"],
		"title_ko": slot_meta["title_ko"],
		"executed_moves": executed_labels,
		"video_path": "assets/clips/matrix/%s.mp4" % clip_id,
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"duration_sec": dur_sec,
		"hits_landed": hits_landed,
		"total_damage": snappedf(total_damage, 0.1),
		"sfx_material": p.resolve_sfx_material(),
		"sfx_event_count": events.size(),
		"first_whoosh_ms": first_whoosh_ms,
		"first_hit_ms": first_hit_ms,
		"guard_dummy": use_guard_dummy,
		"sword_mesh_verified": sword_ok,
		"weapon_mesh_visible": sword_ok,
	}

	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[MATRIX_CLIP] %-26s frames=%3d hits=%d dmg=%5.1f sfx=%2d sw=%s mat=%s title=%s" % [
		clip_id, frame_idx, hits_landed, total_damage, events.size(), str(sword_ok), meta["sfx_material"], meta["title_ko"]
	])
	return meta


func _capture_full_combat_10s(main: MainGame) -> void:
	print("[MATRIX_10S] === Capturing v4_full_combat_10s (960x540, 300 frames @ 30fps, HUD ON) ===")
	DisplayServer.window_set_size(Vector2i(960, 540))
	await _frames(6)

	var out_dir := "%s/v4_full_combat_10s" % OUT_ROOT
	_clear_dir(out_dir)
	_release_all_inputs()

	var ui: GameHUD = main.hud
	ui.visible = true
	ui.close_all_modals()
	ui.set_command_sheet_open(false)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.items_enabled = false
	main.match_stocks = 3
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.visible = true
	ui.close_all_modals()
	ui.set_command_sheet_open(false)
	await _frames(18)

	var pair := _get_fighters(main)
	var p: FighterBase = pair[0]
	var e: FighterBase = pair[1]
	p.training_infinite_mp = true
	e.training_infinite_mp = true

	_apply_full_look(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"outfit_id": "base",
		"face_preset_idx": 3,
		"hair_id": "hair_03_high_ponytail",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "blade_sword",
	}, false)
	_apply_full_look(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"outfit_id": "base",
		"face_preset_idx": 0,
		"hair_id": "hair_01_spiky_short",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "natural",
		"weapon_id": "boxing_gloves",
	}, false)
	if e is EnemyAIFighter:
		var ai := e as EnemyAIFighter
		ai.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		ai._ai_attack_cooldown = 999.0

	await _frames(16)
	for _w in range(28):
		var cstate: Dictionary = COMBAT_HUD_POLISH._get_cache_state()
		var q_arr: Array = cstate.get("queue", []) as Array
		if not bool(cstate.get("busy", false)) and q_arr.is_empty():
			break
		await process_frame
	await _frames(6)

	p.reset_for_match(Vector3(-1.70, 0.05, 0.25), Vector3.RIGHT)
	e.reset_for_match(Vector3(0.55, 0.05, 0.25), Vector3.LEFT)
	p.max_hp = 120.0
	p.hp = 120.0
	p.mp = p.max_mp
	e.max_hp = 240.0
	e.hp = 240.0
	e.mp = e.max_mp
	e.invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0
	SfxHelper.set_muted(false)
	SfxHelper.set_master_volume_linear(1.0)

	if is_instance_valid(main.camera_rig):
		var rig := main.camera_rig
		ProjectSettings.set_setting("herocraft/camera_dynamic_tracking", true)
		rig.base_offset = Vector3(0.0, 5.15, 7.55)
		rig._active_base_offset = Vector3(0.0, 5.15, 7.55)
		rig.base_fov = 35.5
		rig._active_base_fov = 35.5
		var mid := (p.global_position + e.global_position) * 0.5
		mid.y = 1.05
		rig.global_position = mid + rig.base_offset
		if is_instance_valid(rig.camera):
			rig.camera.fov = 35.5
			rig.camera.make_current()
	await _frames(10)

	var frame_idx := 0
	var prev_e_hp := e.hp
	var hits_landed := 0
	var guard_counter_fired := false
	var e_clash_swings := 0

	var press_toward := func(with_dash: bool) -> void:
		_release_move_actions()
		var d := e.global_position - p.global_position
		d.y = 0.0
		if d.length_squared() < 0.01:
			return
		if absf(d.x) > 0.15:
			_set_action("move_right" if d.x > 0.0 else "move_left", true)
		if absf(d.z) > 0.15:
			_set_action("move_down" if d.z > 0.0 else "move_up", true)
		if with_dash:
			_set_action("dash", true)
			if p.has_method("start_dash"):
				p.start_dash()

	SfxHelper.begin_event_capture()

	for tick in TICKS_10S:
		if e.hp < 52.0:
			prev_e_hp += (210.0 - e.hp)
			e.hp = 210.0
		if p.hp < 50.0:
			p.hp = 110.0
		p.mp = p.max_mp
		e.mp = e.max_mp

		var horiz_vec := e.global_position - p.global_position
		horiz_vec.y = 0.0
		var hdist := horiz_vec.length()

		if tick == 0:
			_face_target(p, e)
			press_toward.call(true)
		elif tick == 13:
			_release_move_actions()
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 31:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 49:
			_face_target(p, e)
			p.try_strong_attack()
		elif tick == 73:
			_face_target(p, e)
			p.try_jump()
		elif tick == 87:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 105:
			_face_target(p, e)
			p.try_strong_attack()

		elif tick == 150:
			_release_all_inputs()
			if e.state == FighterBase.State.DOWNED or e.state == FighterBase.State.STUNNED:
				e._force_recover_to_idle("seg2_ready")
			_face_target(p, e)
			_face_target(e, p)
		elif tick >= 152 and tick <= 168:
			if hdist > 1.38:
				var to_p := p.global_position - e.global_position
				to_p.y = 0.0
				if to_p.length_squared() > 0.01:
					var dir_p := to_p.normalized()
					e.facing_dir = dir_p
					e.velocity.x = dir_p.x * 5.8
					e.velocity.z = dir_p.z * 5.8
					if e.has_method("_update_visual_facing"):
						e._update_visual_facing()
			else:
				e.velocity.x *= 0.2
				e.velocity.z *= 0.2
		elif tick == 170:
			e.velocity.x = 0.0
			e.velocity.z = 0.0
			_face_target(p, e)
			_face_target(e, p)
			if p is PlayerFighter:
				(p as PlayerFighter).touch_guard_held = true
			p.try_guard(true)
		elif tick == 175:
			_face_target(e, p)
			e.try_weak_attack()
			e_clash_swings += 1
		elif tick >= 179 and tick <= 202 and not guard_counter_fired:
			if p._guard_counter_timer > 0.0:
				if p is PlayerFighter:
					(p as PlayerFighter).touch_guard_held = false
				_face_target(p, e)
				if p.try_guard_counter():
					guard_counter_fired = true
			elif tick == 190 and e_clash_swings < 2:
				_face_target(e, p)
				e.try_strong_attack()
				e_clash_swings += 1
		elif tick == 206:
			if p is PlayerFighter:
				(p as PlayerFighter).touch_guard_held = false
			p.try_guard(false)
		elif tick == 222:
			_face_target(p, e)
			press_toward.call(true)
		elif tick == 238:
			_release_move_actions()
			_face_target(p, e)
			p.try_strong_attack()
		elif tick == 266:
			_face_target(p, e)
			p.try_weak_attack()

		elif tick == 298:
			_release_all_inputs()
			if e.state == FighterBase.State.DOWNED or e.state == FighterBase.State.STUNNED or e.state == FighterBase.State.WAKEUP_ROLL:
				e._force_recover_to_idle("seg3_ready")
			e.invincible_timer = 0.0
			_face_target(p, e)
			_face_target(e, p)
			_set_action("skill_special", true)
		elif tick == 312:
			if e.state == FighterBase.State.DOWNED or e.state == FighterBase.State.WAKEUP_ROLL:
				e._force_recover_to_idle("seg3_stand")
			e.invincible_timer = 0.0
			_face_target(e, p)
		elif tick >= 302 and tick <= 324:
			if hdist > 2.15:
				press_toward.call(false)
			else:
				_release_move_actions()
		elif tick == 328:
			_release_move_actions()
			e.invincible_timer = 0.0
			_face_target(p, e)
			p.try_aim_weak()
		elif tick >= 354 and tick <= 368:
			if hdist > 1.95:
				press_toward.call(false)
			else:
				_release_move_actions()
		elif tick == 372:
			_release_move_actions()
			e.invincible_timer = 0.0
			_face_target(p, e)
			p.try_aim_strong()
		elif tick == 416:
			_set_action("skill_special", false)
			_release_move_actions()

		elif tick == 444:
			if e.state == FighterBase.State.DOWNED or e.state == FighterBase.State.WAKEUP_ROLL:
				e._force_recover_to_idle("seg4_ready")
			e.invincible_timer = 0.0
			_face_target(p, e)
			if hdist > 1.75:
				press_toward.call(true)
		elif tick == 460:
			_release_move_actions()
			e.invincible_timer = 0.0
			_face_target(p, e)
			p.try_ultimate_special()
		elif tick == 518:
			if e.state == FighterBase.State.DOWNED or e.state == FighterBase.State.WAKEUP_ROLL:
				e._force_recover_to_idle("seg4_followup")
			e.invincible_timer = 0.0
			_face_target(p, e)
			if hdist > 1.55:
				press_toward.call(true)
		elif tick == 534:
			_release_move_actions()
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 552:
			_face_target(p, e)
			p.try_strong_attack()
		elif tick == 574:
			_face_target(p, e)
			p.try_jump()

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
		prev_e_hp = e.hp

		if tick % CAPTURE_STRIDE == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	_release_all_inputs()
	var events_10s := SfxHelper.end_event_capture()
	_write_json("%s/v4_full_combat_10s.events.json" % OUT_ROOT, events_10s)
	_write_json("%s/v4_full_combat_10s.meta.json" % OUT_ROOT, {
		"id": "v4_full_combat_10s",
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"duration_sec": snappedf(float(frame_idx) / 30.0, 0.01),
		"hits_landed": hits_landed,
		"guard_counter_fired": guard_counter_fired,
		"sfx_event_count": events_10s.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	})
	print("[MATRIX_10S] DONE frames=%d hits=%d gc=%s sfx_events=%d" % [
		frame_idx, hits_landed, str(guard_counter_fired), events_10s.size()
	])


func _capture_hero_3s(main: MainGame) -> void:
	print("[SHOWCASE_HERO] === Capturing v4_hero_gameplay_3s (960x540, 90 frames @ 30fps, HUD ON) ===")
	DisplayServer.window_set_size(Vector2i(960, 540))
	await _frames(6)

	var out_dir := "%s/v4_hero_gameplay_3s" % OUT_ROOT
	_clear_dir(out_dir)
	_release_all_inputs()

	var ui: GameHUD = main.hud
	ui.visible = true
	ui.close_all_modals()
	ui.set_command_sheet_open(false)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.items_enabled = false
	main.match_stocks = 3
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.visible = true
	ui.close_all_modals()
	ui.set_command_sheet_open(false)
	await _frames(18)

	var pair := _get_fighters(main)
	var p: FighterBase = pair[0]
	var e: FighterBase = pair[1]
	p.training_infinite_mp = true
	e.training_infinite_mp = false

	_apply_full_look(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"outfit_id": "base",
		"face_preset_idx": 3,
		"hair_id": "hair_03_high_ponytail",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "blade_sword",
	}, true)
	_apply_full_look(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"outfit_id": "base",
		"face_preset_idx": 0,
		"hair_id": "hair_01_spiky_short",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "natural",
		"weapon_id": "boxing_gloves",
	}, true)
	if e is EnemyAIFighter:
		var ai := e as EnemyAIFighter
		ai.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		ai._ai_attack_cooldown = 999.0

	await _frames(16)
	for _w in range(28):
		var cstate: Dictionary = COMBAT_HUD_POLISH._get_cache_state()
		var q_arr: Array = cstate.get("queue", []) as Array
		if not bool(cstate.get("busy", false)) and q_arr.is_empty():
			break
		await process_frame
	await _frames(6)

	p.reset_for_match(Vector3(-1.55, 0.05, 0.25), Vector3.RIGHT)
	e.reset_for_match(Vector3(0.55, 0.05, 0.25), Vector3.LEFT)
	p.max_hp = 120.0
	p.hp = 120.0
	p.mp = p.max_mp
	e.max_hp = 500.0
	e.hp = 500.0
	e.mp = e.max_mp
	e.invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0
	SfxHelper.set_muted(false)
	SfxHelper.set_master_volume_linear(1.0)

	if is_instance_valid(main.camera_rig):
		var rig := main.camera_rig
		ProjectSettings.set_setting("herocraft/camera_dynamic_tracking", true)
		rig.base_offset = Vector3(0.0, 5.4, 7.8)
		rig._active_base_offset = Vector3(0.0, 5.4, 7.8)
		rig.base_fov = 35.5
		rig._active_base_fov = 35.5
		var mid := (p.global_position + e.global_position) * 0.5
		mid.y = 1.05
		rig.global_position = mid + rig.base_offset
		if is_instance_valid(rig.camera):
			rig.camera.fov = 35.5
			rig.camera.make_current()
	await _frames(12)

	var frame_idx := 0
	var prev_e_hp := e.hp
	var hits_landed := 0
	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		if e.hp < 120.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0
		p.mp = p.max_mp

		if tick == 0:
			_face_target(p, e)
			_set_action("move_right", true)
			_set_action("dash", true)
			if p.has_method("start_dash"):
				p.start_dash()
		elif tick == 14:
			_release_move_actions()
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 32:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 50:
			_face_target(p, e)
			p.try_strong_attack()
		elif tick == 76:
			_face_target(p, e)
			p.try_jump()
		elif tick == 90:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 108:
			_face_target(p, e)
			p.try_strong_attack()

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
		prev_e_hp = e.hp

		if tick % CAPTURE_STRIDE == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	_release_all_inputs()
	var events_hero := SfxHelper.end_event_capture()
	_write_json("%s/v4_hero_gameplay_3s.events.json" % OUT_ROOT, events_hero)
	_write_json("%s/v4_hero_gameplay_3s.meta.json" % OUT_ROOT, {
		"id": "v4_hero_gameplay_3s",
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"duration_sec": snappedf(float(frame_idx) / 30.0, 0.01),
		"hits_landed": hits_landed,
		"sfx_event_count": events_hero.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	})
	print("[SHOWCASE_HERO] DONE frames=%d hits=%d sfx_events=%d" % [frame_idx, hits_landed, events_hero.size()])


func _capture_studio_after_3s(main: MainGame) -> void:
	print("[SHOWCASE_AFTER] === Capturing studio_after_3s (640x360, 90 frames @ 30fps, HUD OFF) ===")
	DisplayServer.window_set_size(Vector2i(640, 360))
	await _frames(6)

	var out_dir := "%s/studio_after_3s" % OUT_ROOT
	_clear_dir(out_dir)
	_release_all_inputs()

	var ui: GameHUD = main.hud
	ui.close_all_modals()
	ui.set_command_sheet_open(false)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.items_enabled = false
	main.match_stocks = 3
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.close_all_modals()
	ui.set_command_sheet_open(false)
	ui.visible = false
	await _frames(18)

	var pair := _get_fighters(main)
	var p: FighterBase = pair[0]
	var e: FighterBase = pair[1]
	p.training_infinite_mp = true
	e.training_infinite_mp = false

	_apply_full_look(p, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"outfit_id": "base",
		"face_preset_idx": 0,
		"hair_id": "hair_01_spiky_short",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "vermilion",
		"weapon_id": "boxing_gloves",
	}, true)
	_apply_full_look(e, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"outfit_id": "base",
		"face_preset_idx": 3,
		"hair_id": "hair_03_high_ponytail",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "natural",
		"weapon_id": "bare_fist",
	}, true)
	if e is EnemyAIFighter:
		var ai := e as EnemyAIFighter
		ai.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		ai._ai_attack_cooldown = 999.0
	await _frames(12)

	p.reset_for_match(Vector3(-0.78, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(0.46, 0.05, 0.0), Vector3.LEFT)
	p.max_hp = 120.0
	p.hp = 120.0
	p.mp = p.max_mp
	e.max_hp = 500.0
	e.hp = 500.0
	e.mp = e.max_mp
	e.invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0
	SfxHelper.set_muted(false)
	SfxHelper.set_master_volume_linear(1.0)

	var side_cam := Camera3D.new()
	side_cam.fov = 36.0
	root.add_child(side_cam)
	side_cam.make_current()
	var smooth_mid := (p.global_position + e.global_position) * 0.5
	side_cam.global_position = smooth_mid + Vector3(0.0, 1.35, 4.15)
	side_cam.look_at(smooth_mid + Vector3(0.0, 0.95, 0.0))
	await _frames(10)

	var frame_idx := 0
	var prev_e_hp := e.hp
	var hits_landed := 0
	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		if e.hp < 120.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0
		p.mp = p.max_mp

		if tick == 10:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 32:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 54:
			_face_target(p, e)
			p.try_strong_attack()
		elif tick == 102:
			var d_vec := e.global_position - p.global_position
			d_vec.y = 0.0
			if d_vec.length() > 1.15:
				_set_action("move_right" if d_vec.x >= 0.0 else "move_left", true)
				_set_action("dash", true)
				if p.has_method("start_dash"):
					p.start_dash()
		elif tick == 114:
			_release_move_actions()
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 134:
			_face_target(p, e)
			p.try_strong_attack()

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		var target_mid := (p.global_position + e.global_position) * 0.5
		target_mid.y = clampf(target_mid.y, 0.0, 1.4)
		smooth_mid = smooth_mid.lerp(target_mid, 0.16)
		var sep := p.global_position.distance_to(e.global_position)
		var cam_dist := clampf(3.85 + maxf(0.0, sep - 1.4) * 0.62, 3.85, 5.4)
		side_cam.make_current()
		side_cam.global_position = smooth_mid + Vector3(0.0, 1.38 + smooth_mid.y * 0.35, cam_dist)
		side_cam.look_at(smooth_mid + Vector3(0.0, 0.96, 0.0))

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
		prev_e_hp = e.hp

		if tick % CAPTURE_STRIDE == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	_release_all_inputs()
	var events_after := SfxHelper.end_event_capture()
	if is_instance_valid(side_cam):
		side_cam.queue_free()
	ui.visible = true
	_write_json("%s/studio_after_3s.events.json" % OUT_ROOT, events_after)
	_write_json("%s/studio_after_3s.meta.json" % OUT_ROOT, {
		"id": "studio_after_3s",
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"duration_sec": snappedf(float(frame_idx) / 30.0, 0.01),
		"hits_landed": hits_landed,
		"sfx_event_count": events_after.size(),
	})
	print("[SHOWCASE_AFTER] DONE frames=%d hits=%d sfx_events=%d" % [frame_idx, hits_landed, events_after.size()])


func _normalize_cmd_alias(cmd_raw: String) -> String:
	var c := cmd_raw.strip_edges().to_lower()
	match c:
		"dash_cx", "dash":
			return "dash_atk"
		"xc", "guard":
			return "xc_guard"
		"xx", "ccx":
			return "xx_ccx"
		"air":
			return "air_route"
		_:
			return c


func _normalize_body_alias(body_raw: String) -> String:
	var b := body_raw.strip_edges().to_lower()
	if b.begins_with("body_"):
		return b.substr("body_".length())
	return b


func _normalize_weapon_alias(wep_raw: String) -> String:
	var w := wep_raw.strip_edges().to_lower()
	match w:
		"bare_fist":
			return "bare"
		"boxing_gloves":
			return "gloves"
		"blade_sword":
			return "sword"
		_:
			return w


func _parse_filter_tokens(raw_filter: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for part in raw_filter.split(",", false):
		var tok := part.strip_edges()
		if tok.is_empty():
			continue
		if ":" in tok:
			var segs := tok.split(":")
			var b := _normalize_body_alias(segs[0]) if segs.size() >= 1 else ""
			var w := _normalize_weapon_alias(segs[1]) if segs.size() >= 2 else ""
			var c := _normalize_cmd_alias(segs[2]) if segs.size() >= 3 else ""
			if b == "*":
				b = ""
			if w == "*":
				w = ""
			if c == "*":
				c = ""
			out.append({"mode": "tuple", "body": b, "weapon": w, "cmd": c})
		else:
			out.append({"mode": "clip_key", "key": tok.to_lower()})
	return out


func _matches_subset_filters(filters: Array[Dictionary], body_short: String, wep_short: String, cmd_id: String) -> bool:
	if filters.is_empty():
		return true
	var ck := ("%s_%s_%s" % [body_short, wep_short, cmd_id]).to_lower()
	for f in filters:
		if String(f.get("mode", "")) == "clip_key":
			if ck == String(f.get("key", "")):
				return true
		else:
			var fb := String(f.get("body", ""))
			var fw := String(f.get("weapon", ""))
			var fc := String(f.get("cmd", ""))
			if (fb.is_empty() or fb == body_short) and (fw.is_empty() or fw == wep_short) and (fc.is_empty() or fc == cmd_id):
				return true
	return false


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_ROOT)
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		args = OS.get_cmdline_args()
	var only_matrix := false
	var only_after := false
	var only_hero := false
	var only_10s := false
	var subset_filters: Array[Dictionary] = []
	for a in args:
		if a == "--only-matrix":
			only_matrix = true
		elif a == "--only-after":
			only_after = true
		elif a == "--only-hero":
			only_hero = true
		elif a == "--only-10s":
			only_10s = true
		elif a.begins_with("--clip="):
			subset_filters.append_array(_parse_filter_tokens(a.substr("--clip=".length())))
		elif a.begins_with("--filter="):
			subset_filters.append_array(_parse_filter_tokens(a.substr("--filter=".length())))

	var env_filter := OS.get_environment("SHOOT_STUDIO_FILTER").strip_edges()
	if not env_filter.is_empty():
		subset_filters.append_array(_parse_filter_tokens(env_filter))

	var has_subset := not subset_filters.is_empty()
	var any_only := only_matrix or only_after or only_hero or only_10s
	var run_matrix := has_subset or (not any_only) or only_matrix
	var run_after := (not has_subset) and ((not any_only) or only_after)
	var run_hero := (not has_subset) and ((not any_only) or only_hero)
	var run_10s := (not has_subset) and ((not any_only) or only_10s)

	if run_matrix or run_after:
		DisplayServer.window_set_size(Vector2i(640, 360))
		await _frames(4)
	else:
		DisplayServer.window_set_size(Vector2i(960, 540))
		await _frames(4)

	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate() as MainGame
	root.add_child(main)
	await _frames(24)

	var ui: GameHUD = main.hud
	ui.close_all_modals()
	ui.set_command_sheet_open(false)
	if main.tutorial != null and main.tutorial.active:
		main.tutorial.stop_tutorial(false)

	if run_matrix:
		main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
		main.items_enabled = false
		main.match_stocks = 3
		main.start_mode(MainGame.GameMode.DUEL_1V1)
		ui.close_all_modals()
		ui.set_command_sheet_open(false)
		ui.visible = false
		if main.tutorial != null and main.tutorial.active:
			main.tutorial.stop_tutorial(false)
		await _frames(16)

		var pair := _get_fighters(main)
		var p: FighterBase = pair[0]
		var e: FighterBase = pair[1]

		_audit_cam = Camera3D.new()
		_audit_cam.fov = 33.5
		root.add_child(_audit_cam)
		_audit_cam.make_current()

		var all_meta: Array[Dictionary] = []
		for body_info in BODIES:
			var body_id := String(body_info["id"])
			var body_short := String(body_info["short"])
			for wep_info in WEAPONS:
				var wep_id := String(wep_info["id"])
				var wep_short := String(wep_info["short"])
				var matching_slots: Array[Dictionary] = []
				for slot_info in CMD_SLOTS:
					var cmd_id := String(slot_info["cmd_id"])
					if _matches_subset_filters(subset_filters, body_short, wep_short, cmd_id):
						matching_slots.append(slot_info)
				if matching_slots.is_empty():
					continue

				_apply_full_look(p, _attacker_look(body_id, wep_id), true)
				_apply_full_look(e, _dummy_look(body_id), true)
				await _frames(8)

				for slot_info in matching_slots:
					var m := await _capture_single_matrix_clip(main, p, e, body_info, wep_info, slot_info)
					all_meta.append(m)

		if not has_subset:
			_write_json("%s/batch_manifest.json" % OUT_ROOT, {
				"total_clips": all_meta.size(),
				"clips": all_meta,
			})
		else:
			_write_json("%s/batch_subset_manifest.json" % OUT_ROOT, {
				"total_clips": all_meta.size(),
				"clips": all_meta,
			})
		if is_instance_valid(_audit_cam):
			_audit_cam.queue_free()
			_audit_cam = null
		print("[MATRIX_BATCH] Matrix capture complete: %d clips" % all_meta.size())

	if run_after:
		await _capture_studio_after_3s(main)
	if run_hero:
		await _capture_hero_3s(main)
	if run_10s:
		await _capture_full_combat_10s(main)

	print("CAPTURE_MOVE_MATRIX_BATCH_DONE")
	quit(0)
