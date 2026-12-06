extends SceneTree
## RFC-006 Step 3 Single-Boot Vulkan Forward+ 60fps Candidate & Before/After Capturer.
## Captures real avatar_v3 gameplay & CC0 1.0 motion showcase sequences to:
##   C:/dev/emped_videos/rfc006_pilot/raw/<clip_id>/f_%04d.png
##   C:/dev/emped_videos/rfc006_pilot/raw/<clip_id>.events.json
##   C:/dev/emped_videos/rfc006_pilot/raw/<clip_id>.meta.json
## NEVER modifies override.cfg or writes to user://.
##
## Usage:
##   Godot_v4.7.2-stable_win64_console.exe --path C:\dev\emped --rendering-method forward_plus ^
##     --windowed --resolution 640x360 --fixed-fps 60 --disable-vsync -s tools/capture_rfc006_candidates.gd

const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")
const RFC006_VFX := preload("res://scripts/modules/vfx/vfx_rfc006_pilot.gd")

const OUT_ROOT := "C:/dev/emped_videos/rfc006_pilot/raw"
const TICKS_3S := 180
const FIXED_DT_MS := 1000.0 / 60.0

var _audit_cam: Camera3D = null
var _legacy_slash_tex: Texture2D = null
var _legacy_star_tex: Texture2D = null
var _held_actions: Array[String] = []


class _LegacyStaticPngRunner extends Node3D:
	var duration: float = 0.20
	var elapsed: float = 0.0

	func _process(delta: float) -> void:
		elapsed += maxf(0.0, delta)
		if elapsed >= duration:
			queue_free()


func _init() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _set_action(action_name: String, pressed: bool) -> void:
	if not InputMap.has_action(action_name):
		return
	if pressed:
		Input.action_press(action_name)
		if not (action_name in _held_actions):
			_held_actions.append(action_name)
	else:
		Input.action_release(action_name)
		_held_actions.erase(action_name)


func _release_all_inputs() -> void:
	for act in _held_actions.duplicate():
		if InputMap.has_action(act):
			Input.action_release(act)
	_held_actions.clear()
	for act in [
		"move_left", "move_right", "move_up", "move_down",
		"jump", "attack_weak", "attack_strong", "skill_special",
		"dash", "grab", "guard", "ultimate_skill",
	]:
		if InputMap.has_action(act) and Input.is_action_pressed(act):
			Input.action_release(act)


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
	var parent_dir := abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(parent_dir)
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f == null:
		printerr("[RFC006_CAP] Failed to open json for write: %s" % abs_path)
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.flush()
	f.close()


func _save_frame(abs_dir: String, idx: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		printerr("[RFC006_CAP] null image idx=%d dir=%s" % [idx, abs_dir])
		return
	var path := "%s/f_%04d.png" % [abs_dir, idx]
	var err := img.save_png(path)
	if err != OK:
		printerr("[RFC006_CAP] save_png err=%d path=%s" % [err, path])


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


func _apply_avatar_v3(f: FighterBase, cfg_dict: Dictionary) -> void:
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


func _reset_bout(main: MainGame, p: FighterBase, e: FighterBase, pos_p: Vector3, pos_e: Vector3, e_inf_mp: bool = false) -> void:
	_release_all_inputs()
	if p is PlayerFighter:
		(p as PlayerFighter).touch_release_all()
		(p as PlayerFighter).touch_guard_held = false
	for pr in main.projectiles_node.get_children():
		pr.queue_free()
	VfxHelper.recycle_children(main.effects_node)
	for child in main.effects_node.get_children():
		if child.name.begins_with("RFC006_") or child.name.begins_with("LegacyPng_"):
			child.queue_free()

	p.visible = true
	e.visible = true
	p.training_infinite_mp = true
	e.training_infinite_mp = e_inf_mp
	p.reset_for_match(pos_p, (pos_e - pos_p).normalized())
	e.reset_for_match(pos_e, (pos_p - pos_e).normalized())
	p.max_hp = 500.0
	p.hp = 500.0
	p.max_mp = 100.0
	p.mp = 100.0
	e.max_hp = 500.0
	e.hp = 500.0
	e.max_mp = 100.0
	e.mp = 100.0
	e._down_otg_used = false
	e._victim_jw_bounce_count = 0
	p.invincible_timer = 0.0
	p.wakeup_invincible_timer = 0.0
	e.invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0
	if e is EnemyAIFighter:
		var ai := e as EnemyAIFighter
		ai.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		ai._ai_attack_cooldown = 999.0
	SfxHelper.set_muted(false)
	SfxHelper.set_master_volume_linear(1.0)


func _update_duel_camera(p: FighterBase, e: FighterBase, fov_val: float = 35.0, cam_y: float = 1.68, cam_z: float = 4.65, look_y: float = 0.98) -> void:
	if not is_instance_valid(_audit_cam):
		return
	var mid := (p.global_position + e.global_position) * 0.5
	mid.y = clampf(maxf(p.global_position.y, e.global_position.y) * 0.45 + look_y, look_y, 2.25)
	_audit_cam.fov = fov_val
	_audit_cam.make_current()
	_audit_cam.global_position = Vector3(mid.x, cam_y + (mid.y - look_y) * 0.55, mid.z + cam_z)
	_audit_cam.look_at(mid, Vector3.UP)


func _ensure_legacy_textures() -> void:
	if _legacy_slash_tex == null and ResourceLoader.exists(VfxHelper.TEX_SLASH_ARC):
		_legacy_slash_tex = ResourceLoader.load(VfxHelper.TEX_SLASH_ARC) as Texture2D
	if _legacy_star_tex == null and ResourceLoader.exists(VfxHelper.TEX_STAR_FLARE):
		_legacy_star_tex = ResourceLoader.load(VfxHelper.TEX_STAR_FLARE) as Texture2D


func _spawn_legacy_static_png(parent: Node, pos: Vector3, is_slash: bool, is_heavy: bool) -> void:
	_ensure_legacy_textures()
	var tex: Texture2D = _legacy_slash_tex if is_slash else _legacy_star_tex
	if tex == null:
		return
	var runner := _LegacyStaticPngRunner.new()
	runner.name = "LegacyPng_%s" % ("Slash" if is_slash else "Hit")
	runner.duration = 0.22 if is_heavy else 0.16
	parent.add_child(runner)
	runner.global_position = pos

	var qm := QuadMesh.new()
	var sz: float = (1.15 if is_heavy else 0.85) if is_slash else (0.72 if is_heavy else 0.52)
	qm.size = Vector2(sz, sz)
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = false
	mat.albedo_texture = tex
	# Muted off-white flat billboard (classic static Kenney PNG feel, 0% neon magenta)
	mat.albedo_color = Color(0.92, 0.90, 0.84, 0.72) if is_slash else Color(0.95, 0.92, 0.82, 0.78)
	mi.material_override = mat
	runner.add_child(mi)


func _spawn_burnt_fish_combo_slash(parent: Node, attacker: FighterBase, combo_step: int, is_heavy: bool) -> Node3D:
	var dir := attacker.facing_dir
	dir.y = 0.0
	if dir.length_squared() < 0.01:
		dir = Vector3.RIGHT
	else:
		dir = dir.normalized()
	var slash_pos := attacker.global_position + dir * 0.28 + Vector3(0.0, 1.04, 0.10)
	var fx: Node3D = RFC006_VFX.spawn_burnt_fish_slash(parent, slash_pos, dir, is_heavy)
	if fx != null:
		var pivot := fx.get_node_or_null("Pivot") as Node3D
		if pivot != null:
			if combo_step == 1:
				pivot.rotation = Vector3(deg_to_rad(-6.0), 0.0, deg_to_rad(14.0))
			elif combo_step == 2:
				pivot.rotation = Vector3(deg_to_rad(6.0), 0.0, deg_to_rad(-22.0))
			else:
				pivot.rotation = Vector3(deg_to_rad(10.0), 0.0, deg_to_rad(-10.0))
				pivot.scale = Vector3.ONE * 1.48
	return fx


func _capture_before_or_after_pass(main: MainGame, p: FighterBase, e: FighterBase, is_after: bool) -> Dictionary:
	var clip_id := "rfc006_after_pass" if is_after else "rfc006_before_pass"
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	VfxQualityFlags.clear_overrides()
	VfxQualityFlags.set_override("ENABLE_ANIME_SLASH_ARCS", false)
	VfxQualityFlags.set_override("ENABLE_ANIME_HIT_STARBURST", false)
	VfxQualityFlags.set_override("ENABLE_IMPACT_FRAME_AND_SPEEDLINES", false)
	VfxQualityFlags.set_override("ENABLE_ANIME_HAKI_AND_LIGHTNING", false)
	VfxQualityFlags.set_override("ENABLE_RFC006_TRIAL_VFX", is_after)

	_apply_avatar_v3(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "blade_sword",
	})
	_apply_avatar_v3(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "natural",
		"weapon_id": "bare_fist",
	})
	await _frames(10)

	var pos_p := Vector3(-0.78, 0.05, 0.0)
	var pos_e := Vector3(0.68, 0.05, 0.0)
	_reset_bout(main, p, e, pos_p, pos_e)
	await _frames(6)
	_face_target(p, e)
	_face_target(e, p)
	_update_duel_camera(p, e, 37.5, 1.58, 5.10, 0.98)
	await _frames(4)

	var hits_landed := 0
	var prev_e_hp := e.hp
	var hit_ticks: Array[int] = []
	var swing_ticks: Array[int] = []
	var last_heavy_hit_tick := -1
	var legacy_single_events: Array[Dictionary] = []

	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		p.mp = p.max_mp
		if e.hp < 150.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0

		# Identical deterministic 2-pass 3-hit sword combo (C1 -> C2 -> X) across 3.00s (180 frames @ 60fps)
		if tick == 90:
			_reset_bout(main, p, e, pos_p, pos_e)
			prev_e_hp = e.hp
			_face_target(p, e)
			_face_target(e, p)

		var local_t := tick % 90
		if local_t == 8:
			_face_target(p, e)
			p.try_weak_attack()
			swing_ticks.append(tick)
			if is_after:
				_spawn_burnt_fish_combo_slash(main.effects_node, p, 1, false)
			else:
				_spawn_legacy_static_png(main.effects_node, p.global_position + Vector3(0.45, 1.04, 0.12), true, false)
		elif local_t == 28:
			_face_target(p, e)
			p.try_weak_attack()
			swing_ticks.append(tick)
			if is_after:
				_spawn_burnt_fish_combo_slash(main.effects_node, p, 2, false)
			else:
				_spawn_legacy_static_png(main.effects_node, p.global_position + Vector3(0.45, 1.06, 0.12), true, false)
		elif local_t == 48:
			_face_target(p, e)
			p.try_strong_attack()
			swing_ticks.append(tick)
			if is_after:
				_spawn_burnt_fish_combo_slash(main.effects_node, p, 3, true)
			else:
				_spawn_legacy_static_png(main.effects_node, p.global_position + Vector3(0.50, 1.10, 0.12), true, true)

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
			hit_ticks.append(tick)
			var is_heavy_hit := (local_t >= 48)
			if is_heavy_hit:
				last_heavy_hit_tick = tick
			var contact_pos := p.global_position.lerp(e.global_position, 0.66) + Vector3(0.0, 1.06, 0.14)
			if is_after:
				RFC006_VFX.spawn_burnt_fish_impact(main.effects_node, contact_pos, is_heavy_hit)
			else:
				_spawn_legacy_static_png(main.effects_node, contact_pos, false, is_heavy_hit)
				legacy_single_events.append({
					"ms": int(round(float(tick) * FIXED_DT_MS)),
					"res_path": "res://assets/audio/sfx/hit_medium.ogg" if is_heavy_hit else "res://assets/audio/sfx/hit_light.ogg",
					"volume_db": -4.0 if is_heavy_hit else -5.5,
					"pitch_scale": 1.0,
					"layer": "legacy_single",
				})
		prev_e_hp = e.hp

		_update_duel_camera(p, e, 37.5, 1.58, 5.10, 0.98)
		await _save_frame(out_dir, tick)

	var captured_events := SfxHelper.end_event_capture()
	var events_out: Array[Dictionary] = captured_events if is_after else legacy_single_events
	var peak_frame := clampi((last_heavy_hit_tick + 2) if last_heavy_hit_tick >= 0 else 58, 0, TICKS_3S - 1)
	var meta := {
		"id": clip_id,
		"is_after": is_after,
		"frames_dir": out_dir,
		"frame_count": TICKS_3S,
		"fps": 60,
		"duration_sec": 3.0,
		"hits_landed": hits_landed,
		"hit_ticks": hit_ticks,
		"swing_ticks": swing_ticks,
		"peak_keyframe_idx": peak_frame,
		"sfx_event_count": events_out.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	}
	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events_out)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[RFC006_BA] %-18s frames=%d fps=60 hits=%d sfx=%d peak_f=%d sw=%s" % [
		clip_id, TICKS_3S, hits_landed, events_out.size(), peak_frame, str(meta["sword_mesh_verified"])
	])
	return meta


func _capture_vfx_burnt_fish_60fps(main: MainGame, p: FighterBase, e: FighterBase) -> Dictionary:
	var clip_id := "vfx_cand_cel_multislash_3s"
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	VfxQualityFlags.clear_overrides()
	VfxQualityFlags.set_override("ENABLE_ANIME_SLASH_ARCS", false)
	VfxQualityFlags.set_override("ENABLE_ANIME_HIT_STARBURST", false)
	VfxQualityFlags.set_override("ENABLE_IMPACT_FRAME_AND_SPEEDLINES", false)
	VfxQualityFlags.set_override("ENABLE_ANIME_HAKI_AND_LIGHTNING", false)
	VfxQualityFlags.set_override("ENABLE_RFC006_TRIAL_VFX", true)

	# p = blade_sword agile female, e = bare_fist balanced male (both Clean Quad avatar_v3)
	_apply_avatar_v3(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "blade_sword",
	})
	_apply_avatar_v3(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "vermilion",
		"weapon_id": "bare_fist",
	})
	await _frames(10)

	var pos_p := Vector3(-0.76, 0.05, 0.0)
	var pos_e := Vector3(0.68, 0.05, 0.0)
	_reset_bout(main, p, e, pos_p, pos_e)
	await _frames(6)
	_face_target(p, e)
	_face_target(e, p)
	_update_duel_camera(p, e, 34.5, 1.56, 4.45, 0.98)
	await _frames(4)

	var hits_landed := 0
	var prev_e_hp := e.hp
	var prev_p_hp := p.hp
	var peak_frame := 56

	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		p.mp = p.max_mp
		e.mp = e.max_mp
		if e.hp < 150.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0
		if p.hp < 150.0:
			prev_p_hp += (450.0 - p.hp)
			p.hp = 450.0

		# Segment 1 (0.0s-1.5s): blade_sword 3-hit combo with Burnt Fish 3-band cel slash & impact
		if tick == 8:
			_face_target(p, e)
			p.try_weak_attack()
			_spawn_burnt_fish_combo_slash(main.effects_node, p, 1, false)
		elif tick == 28:
			_face_target(p, e)
			p.try_weak_attack()
			_spawn_burnt_fish_combo_slash(main.effects_node, p, 2, false)
		elif tick == 48:
			_face_target(p, e)
			p.try_strong_attack()
			_spawn_burnt_fish_combo_slash(main.effects_node, p, 3, true)

		# Segment 2 (1.5s-3.0s): bare_fist counter 3-hit combo with tight 0.26-0.34m Burnt Fish impact starbursts
		elif tick == 90:
			_reset_bout(main, p, e, Vector3(-0.62, 0.05, 0.0), Vector3(0.62, 0.05, 0.0))
			prev_e_hp = e.hp
			prev_p_hp = p.hp
			_face_target(p, e)
			_face_target(e, p)
		elif tick == 98:
			_face_target(e, p)
			e.try_weak_attack()
			var bf_fist1: Node3D = _spawn_burnt_fish_combo_slash(main.effects_node, e, 1, false)
			if bf_fist1 != null:
				var piv := bf_fist1.get_node_or_null("Pivot") as Node3D
				if piv != null:
					piv.scale = Vector3.ONE * 0.78
		elif tick == 118:
			_face_target(e, p)
			e.try_weak_attack()
			var bf_fist2: Node3D = _spawn_burnt_fish_combo_slash(main.effects_node, e, 2, false)
			if bf_fist2 != null:
				var piv2 := bf_fist2.get_node_or_null("Pivot") as Node3D
				if piv2 != null:
					piv2.scale = Vector3.ONE * 0.82
		elif tick == 138:
			_face_target(e, p)
			e.try_strong_attack()
			var bf_fist3: Node3D = _spawn_burnt_fish_combo_slash(main.effects_node, e, 3, true)
			if bf_fist3 != null:
				var piv3 := bf_fist3.get_node_or_null("Pivot") as Node3D
				if piv3 != null:
					piv3.scale = Vector3.ONE * 0.96

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
			var is_h := (tick >= 48)
			var cpos := p.global_position.lerp(e.global_position, 0.66) + Vector3(0.0, 1.06, 0.14)
			RFC006_VFX.spawn_burnt_fish_impact(main.effects_node, cpos, is_h)
			if is_h:
				peak_frame = clampi(tick + 2, 0, TICKS_3S - 1)
		prev_e_hp = e.hp

		if p.hp < prev_p_hp - 0.1:
			hits_landed += 1
			var is_h2 := (tick >= 138)
			var cpos2 := e.global_position.lerp(p.global_position, 0.66) + Vector3(0.0, 1.04, 0.14)
			RFC006_VFX.spawn_burnt_fish_impact(main.effects_node, cpos2, is_h2)
		prev_p_hp = p.hp

		_update_duel_camera(p, e, 34.5, 1.56, 4.45, 0.98)
		await _save_frame(out_dir, tick)

	var events := SfxHelper.end_event_capture()
	var meta := {
		"id": clip_id,
		"frames_dir": out_dir,
		"frame_count": TICKS_3S,
		"fps": 60,
		"duration_sec": 3.0,
		"hits_landed": hits_landed,
		"peak_keyframe_idx": peak_frame,
		"sfx_event_count": events.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	}
	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[RFC006_VFX] %-26s frames=%d fps=60 hits=%d sfx=%d peak_f=%d" % [
		clip_id, TICKS_3S, hits_landed, events.size(), peak_frame
	])
	return meta


func _capture_vfx_obssidian_60fps(main: MainGame, p: FighterBase, e: FighterBase) -> Dictionary:
	var clip_id := "vfx_cand_awk_shockwave_3s"
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	VfxQualityFlags.clear_overrides()
	VfxQualityFlags.set_override("ENABLE_ANIME_HAKI_AND_LIGHTNING", false)
	VfxQualityFlags.set_override("ENABLE_IMPACT_FRAME_AND_SPEEDLINES", false)
	VfxQualityFlags.set_override("ENABLE_RFC006_TRIAL_VFX", true)

	_apply_avatar_v3(p, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "vermilion",
		"weapon_id": "blade_sword",
	})
	_apply_avatar_v3(e, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "bare_fist",
	})
	await _frames(10)

	_reset_bout(main, p, e, Vector3(-0.72, 0.05, 0.0), Vector3(0.85, 0.05, 0.0))
	await _frames(6)
	_face_target(p, e)
	_face_target(e, p)
	_update_duel_camera(p, e, 36.0, 1.85, 4.95, 1.02)
	await _frames(4)

	var hits_landed := 0
	var prev_e_hp := e.hp
	var peak_frame := 38

	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		p.mp = p.max_mp
		if e.hp < 150.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0

		if tick == 8:
			_face_target(p, e)
			RFC006_VFX.spawn_obssidian_awakening(main.effects_node, p.global_position, p.facing_dir)
			SfxHelper.play(main, "awakening", -2.5, 0.96)
			SfxHelper.play_material_special(main, "heavy_blunt", true, 1)
			p.try_ultimate_special()
			peak_frame = 36
		elif tick == 94:
			_reset_bout(main, p, e, Vector3(-0.68, 0.05, 0.0), Vector3(0.80, 0.05, 0.0))
			prev_e_hp = e.hp
			_face_target(p, e)
			_face_target(e, p)
		elif tick == 100:
			_face_target(p, e)
			RFC006_VFX.spawn_obssidian_awakening(main.effects_node, p.global_position, p.facing_dir)
			SfxHelper.play(main, "awakening", -2.0, 1.00)
			SfxHelper.play_material_special(main, "blade_slash", true, 3)
			p.try_strong_attack()
			_spawn_burnt_fish_combo_slash(main.effects_node, p, 3, true)
			peak_frame = 126

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
			var cpos := p.global_position.lerp(e.global_position, 0.65) + Vector3(0.0, 1.05, 0.12)
			RFC006_VFX.spawn_burnt_fish_impact(main.effects_node, cpos, true)
		prev_e_hp = e.hp

		_update_duel_camera(p, e, 36.0, 1.85, 4.95, 1.02)
		await _save_frame(out_dir, tick)

	var events := SfxHelper.end_event_capture()
	var meta := {
		"id": clip_id,
		"frames_dir": out_dir,
		"frame_count": TICKS_3S,
		"fps": 60,
		"duration_sec": 3.0,
		"hits_landed": hits_landed,
		"peak_keyframe_idx": peak_frame,
		"sfx_event_count": events.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	}
	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[RFC006_VFX] %-26s frames=%d fps=60 hits=%d sfx=%d peak_f=%d" % [
		clip_id, TICKS_3S, hits_landed, events.size(), peak_frame
	])
	return meta


func _capture_mot_v4_combo3(main: MainGame, p: FighterBase, e: FighterBase) -> Dictionary:
	var clip_id := "mot_v4_combo3"
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	VfxQualityFlags.clear_overrides()
	_apply_avatar_v3(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "blade_sword",
	})
	_apply_avatar_v3(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "natural",
		"weapon_id": "boxing_gloves",
	})
	await _frames(10)

	_reset_bout(main, p, e, Vector3(-0.76, 0.05, 0.0), Vector3(0.70, 0.05, 0.0))
	await _frames(6)
	_face_target(p, e)
	_face_target(e, p)
	_update_duel_camera(p, e, 34.5, 1.56, 4.45, 0.98)
	await _frames(4)

	var frame_idx := 0
	var hits_landed := 0
	var prev_e_hp := e.hp
	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		p.mp = p.max_mp
		if e.hp < 150.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0

		if tick == 92:
			_reset_bout(main, p, e, Vector3(-0.76, 0.05, 0.0), Vector3(0.70, 0.05, 0.0))
			prev_e_hp = e.hp
			_face_target(p, e)
			_face_target(e, p)

		var lt := tick if tick < 92 else (tick - 92)
		if lt == 8 or lt == 28 or lt == 50:
			_face_target(p, e)
			p.try_weak_attack()

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
		prev_e_hp = e.hp

		_update_duel_camera(p, e, 34.5, 1.56, 4.45, 0.98)
		if tick % 2 == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	var events := SfxHelper.end_event_capture()
	var meta := {
		"id": clip_id,
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"fps": 30,
		"duration_sec": 3.0,
		"hits_landed": hits_landed,
		"sfx_event_count": events.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	}
	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[RFC006_MOT] %-24s frames=%d fps=30 hits=%d sfx=%d" % [clip_id, frame_idx, hits_landed, events.size()])
	return meta


func _capture_mot_v4_launcher_air(main: MainGame, p: FighterBase, e: FighterBase) -> Dictionary:
	var clip_id := "mot_v4_launcher_air"
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	VfxQualityFlags.clear_overrides()
	_apply_avatar_v3(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "blade_sword",
	})
	_apply_avatar_v3(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "natural",
		"weapon_id": "boxing_gloves",
	})
	await _frames(10)

	_reset_bout(main, p, e, Vector3(-0.78, 0.05, 0.0), Vector3(0.68, 0.05, 0.0))
	await _frames(6)
	_face_target(p, e)
	_face_target(e, p)
	_update_duel_camera(p, e, 36.0, 1.78, 4.95, 1.05)
	await _frames(4)

	var frame_idx := 0
	var hits_landed := 0
	var max_launch_y := 0.0
	var prev_e_hp := e.hp
	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		p.mp = p.max_mp
		if e.hp < 150.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0

		if tick == 8:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 26:
			_face_target(p, e)
			p.try_strong_attack()
		elif tick == 52:
			_face_target(p, e)
			p.try_jump()
		elif tick == 66:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 84:
			_face_target(p, e)
			p.try_strong_attack()

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		max_launch_y = maxf(max_launch_y, e.global_position.y)
		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
		prev_e_hp = e.hp

		_update_duel_camera(p, e, 36.0, 1.78, 4.95, 1.05)
		if tick % 2 == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	var events := SfxHelper.end_event_capture()
	var meta := {
		"id": clip_id,
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"fps": 30,
		"duration_sec": 3.0,
		"hits_landed": hits_landed,
		"max_launch_height_m": snappedf(max_launch_y, 0.01),
		"sfx_event_count": events.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	}
	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[RFC006_MOT] %-24s frames=%d fps=30 hits=%d max_y=%.2f sfx=%d" % [
		clip_id, frame_idx, hits_landed, max_launch_y, events.size()
	])
	return meta


func _capture_mot_v4_hit_ukemi(main: MainGame, p: FighterBase, e: FighterBase) -> Dictionary:
	var clip_id := "mot_v4_hit_ukemi"
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	VfxQualityFlags.clear_overrides()
	_apply_avatar_v3(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_tint": "cobalt",
		"weapon_id": "boxing_gloves",
	})
	_apply_avatar_v3(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_tint": "natural",
		"weapon_id": "bare_fist",
	})
	await _frames(10)

	_reset_bout(main, p, e, Vector3(-0.68, 0.05, 0.0), Vector3(0.58, 0.05, 0.0), true)
	await _frames(6)
	_face_target(p, e)
	_face_target(e, p)
	_update_duel_camera(p, e, 35.5, 1.66, 4.75, 1.00)
	await _frames(4)

	var frame_idx := 0
	var hits_landed := 0
	var ukemi_triggered := false
	var ukemi_height := 0.0
	var prev_e_hp := e.hp
	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		p.mp = p.max_mp
		e.mp = e.max_mp
		if e.hp < 150.0:
			prev_e_hp += (450.0 - e.hp)
			e.hp = 450.0

		if tick == 8:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 30:
			_face_target(p, e)
			p.try_weak_attack()
		elif tick == 52:
			_face_target(p, e)
			p.try_strong_attack()
		elif tick >= 68 and tick <= 125 and not ukemi_triggered:
			if e.global_position.y >= 0.75 or e.state == FighterBase.State.DOWNED:
				if e.try_combo_escape():
					ukemi_triggered = true
					ukemi_height = e.global_position.y

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if e.hp < prev_e_hp - 0.1:
			hits_landed += 1
		prev_e_hp = e.hp

		_update_duel_camera(p, e, 35.5, 1.66, 4.75, 1.00)
		if tick % 2 == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	var events := SfxHelper.end_event_capture()
	var meta := {
		"id": clip_id,
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"fps": 30,
		"duration_sec": 3.0,
		"hits_landed": hits_landed,
		"verified_ukemi_air_escape": ukemi_triggered,
		"ukemi_trigger_height_m": snappedf(ukemi_height, 0.01),
		"sfx_event_count": events.size(),
	}
	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[RFC006_MOT] %-24s frames=%d fps=30 hits=%d ukemi=%s h=%.2f sfx=%d" % [
		clip_id, frame_idx, hits_landed, str(ukemi_triggered), ukemi_height, events.size()
	])
	return meta


func _resolve_first_anim(ap: AnimationPlayer, candidates: PackedStringArray) -> String:
	if ap == null:
		return ""
	for c in candidates:
		if ap.has_animation(c):
			return c
	return ""


func _capture_solo_cc0_motion(
	main: MainGame,
	p: FighterBase,
	e: FighterBase,
	clip_id: String,
	loadout: Dictionary,
	segments: Array[Dictionary],
	sfx_cues: Array[Dictionary]
) -> Dictionary:
	var out_dir := "%s/%s" % [OUT_ROOT, clip_id]
	_clear_dir(out_dir)

	VfxQualityFlags.clear_overrides()
	p.set_physics_process(true)
	p.set_process(true)
	if is_instance_valid(p.sd_rig):
		p.sd_rig.set_process(true)
		p.sd_rig.set_physics_process(true)

	_apply_avatar_v3(p, loadout)
	await _frames(10)

	_reset_bout(main, p, e, Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.05, -24.0))
	e.visible = false
	e.set_physics_process(false)
	e.set_process(false)
	await _frames(4)

	p.set_physics_process(false)
	p.set_process(false)
	if is_instance_valid(p.sd_rig):
		p.sd_rig.set_process(false)
		p.sd_rig.set_physics_process(false)
		p.sd_rig.rotation = Vector3(0.0, deg_to_rad(30.0), 0.0)
	p.global_position = Vector3(0.0, 0.05, 0.0)

	var ap: AnimationPlayer = p.sd_rig.get_animation_player() if is_instance_valid(p.sd_rig) else null
	var resolved_segments: Array[Dictionary] = []
	var clips_used: Array[String] = []
	for seg in segments:
		var cand_list: PackedStringArray = PackedStringArray(seg["candidates"])
		var found := _resolve_first_anim(ap, cand_list)
		if found.is_empty():
			continue
		var anim: Animation = ap.get_animation(found)
		var anim_len: float = anim.length if anim != null else 1.0
		resolved_segments.append({
			"clip": found,
			"start_tick": int(seg["start_tick"]),
			"end_tick": int(seg["end_tick"]),
			"anim_len": anim_len,
			"start_ratio": float(seg.get("start_ratio", 0.0)),
			"end_ratio": float(seg.get("end_ratio", 0.96)),
		})
		clips_used.append(found)

	if is_instance_valid(_audit_cam):
		_audit_cam.fov = 33.0
		_audit_cam.make_current()
		_audit_cam.global_position = Vector3(0.0, 1.46, 3.60)
		_audit_cam.look_at(Vector3(0.0, 0.96, 0.0), Vector3.UP)

	var frame_idx := 0
	var cur_clip := ""
	SfxHelper.begin_event_capture()

	for tick in TICKS_3S:
		# Seek deterministic animation frame on Clean Quad avatar_v3
		if ap != null and not resolved_segments.is_empty():
			var active_seg: Dictionary = resolved_segments[resolved_segments.size() - 1]
			for s in resolved_segments:
				if tick >= int(s["start_tick"]) and tick < int(s["end_tick"]):
					active_seg = s
					break
			var clip_name: String = String(active_seg["clip"])
			if clip_name != cur_clip:
				ap.play(clip_name)
				ap.pause()
				cur_clip = clip_name
			var s_tick: int = int(active_seg["start_tick"])
			var e_tick: int = maxi(s_tick + 1, int(active_seg["end_tick"]))
			var frac: float = clampf(float(tick - s_tick) / float(e_tick - s_tick), 0.0, 1.0)
			var r0: float = float(active_seg["start_ratio"])
			var r1: float = float(active_seg["end_ratio"])
			var t_seek: float = clampf(lerpf(r0, r1, frac) * float(active_seg["anim_len"]), 0.0, maxf(0.01, float(active_seg["anim_len"]) - 0.01))
			ap.seek(t_seek, true)
			if is_instance_valid(p.sd_rig) and p.sd_rig.has_method("_sync_bone_attachments"):
				p.sd_rig._sync_bone_attachments()

		# Fire authentic SfxHelper 3-layer CC0 cues synced to animation swing/apex ticks
		for cue in sfx_cues:
			if int(cue["tick"]) == tick:
				var kind := String(cue["kind"])
				var mat := String(cue.get("material", "blade_slash"))
				var step := int(cue.get("step", 0))
				if kind == "whoosh":
					SfxHelper.play_whoosh(main, mat, bool(cue.get("heavy", false)), step)
				elif kind == "hit":
					SfxHelper.play_material_hit(main, mat, String(cue.get("tier", "medium")), step)
				elif kind == "play":
					SfxHelper.play(main, String(cue.get("name", "slash")), float(cue.get("vol_db", -5.0)), float(cue.get("pitch", 1.0)))

		await process_frame
		SfxHelper.advance_capture_clock_ms(FIXED_DT_MS)

		if tick % 2 == 0:
			await _save_frame(out_dir, frame_idx)
			frame_idx += 1

	var events := SfxHelper.end_event_capture()
	var meta := {
		"id": clip_id,
		"frames_dir": out_dir,
		"frame_count": frame_idx,
		"fps": 30,
		"duration_sec": 3.0,
		"animation_clips_used": clips_used,
		"avatar_v3_active": p.sd_rig.is_modular_v3_active() if is_instance_valid(p.sd_rig) else false,
		"sfx_event_count": events.size(),
		"sword_mesh_verified": _count_visible_meshes(p.right_hand_attach) > 0,
	}
	_write_json("%s/%s.events.json" % [OUT_ROOT, clip_id], events)
	_write_json("%s/%s.meta.json" % [OUT_ROOT, clip_id], meta)
	print("[RFC006_CC0] %-24s frames=%d fps=30 v3=%s clips=%s sfx=%d" % [
		clip_id, frame_idx, str(meta["avatar_v3_active"]), str(clips_used), events.size()
	])
	return meta


func _run() -> void:
	print("[RFC006_CAP] === Starting Single-Boot Vulkan Forward+ RFC-006 Candidate Capture ===")
	DisplayServer.window_set_size(Vector2i(640, 360))
	await _frames(4)

	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		printerr("[RFC006_CAP] FATAL main.tscn load failed")
		quit(1)
		return
	var main := scene.instantiate() as MainGame
	root.add_child(main)
	await _frames(24)

	var ui: GameHUD = main.hud
	if ui != null:
		ui.close_all_modals()
		ui.set_command_sheet_open(false)
		ui.visible = false

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.items_enabled = false
	main.match_stocks = 3
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	if ui != null:
		ui.close_all_modals()
		ui.set_command_sheet_open(false)
		ui.visible = false
	await _frames(20)

	var pair := _get_fighters(main)
	var p: FighterBase = pair[0]
	var e: FighterBase = pair[1]
	if p == null or e == null:
		printerr("[RFC006_CAP] FATAL fighters missing")
		quit(1)
		return

	_audit_cam = Camera3D.new()
	_audit_cam.fov = 36.0
	root.add_child(_audit_cam)
	_audit_cam.make_current()

	var manifest_clips: Array[Dictionary] = []

	# Group A: 60fps Before vs After & Real Mounted RFC-006 VFX Clips on Clean Quad avatar_v3
	manifest_clips.append(await _capture_before_or_after_pass(main, p, e, false))
	manifest_clips.append(await _capture_before_or_after_pass(main, p, e, true))
	manifest_clips.append(await _capture_vfx_burnt_fish_60fps(main, p, e))
	manifest_clips.append(await _capture_vfx_obssidian_60fps(main, p, e))

	# Group B: 30fps Live avatar_v3 v4 Motion Baselines
	manifest_clips.append(await _capture_mot_v4_combo3(main, p, e))
	manifest_clips.append(await _capture_mot_v4_launcher_air(main, p, e))
	manifest_clips.append(await _capture_mot_v4_hit_ukemi(main, p, e))

	# Group C: 30fps Solo CC0 1.0 Motion Candidates on Clean Quad avatar_v3 (67 bones)
	manifest_clips.append(await _capture_solo_cc0_motion(
		main, p, e, "mot_ual2_combo3",
		{
			"body_id": "body_female_agile",
			"head_id": "head_female_03_sharp",
			"wig_id": "wig_03_high_ponytail",
			"eye_style": "eye_female_01_anime",
			"hair_tint": "cobalt",
			"weapon_id": "blade_sword",
		},
		[
			{"candidates": ["ual2/Sword_Heavy_Combo", "ual2/Sword_Regular_A"], "start_tick": 0, "end_tick": 180, "start_ratio": 0.04, "end_ratio": 0.95},
		],
		[
			{"tick": 18, "kind": "whoosh", "material": "blade_slash", "heavy": false, "step": 0},
			{"tick": 26, "kind": "hit", "material": "blade_slash", "tier": "medium", "step": 0},
			{"tick": 72, "kind": "whoosh", "material": "blade_slash", "heavy": false, "step": 1},
			{"tick": 82, "kind": "hit", "material": "blade_slash", "tier": "medium", "step": 1},
			{"tick": 124, "kind": "whoosh", "material": "blade_slash", "heavy": true, "step": 2},
			{"tick": 136, "kind": "hit", "material": "blade_slash", "tier": "heavy", "step": 2},
		]
	))

	manifest_clips.append(await _capture_solo_cc0_motion(
		main, p, e, "mot_kaykit_combo3",
		{
			"body_id": "body_female_agile",
			"head_id": "head_female_03_sharp",
			"wig_id": "wig_03_high_ponytail",
			"eye_style": "eye_female_01_anime",
			"hair_tint": "cobalt",
			"weapon_id": "blade_sword",
		},
		[
			{"candidates": ["kk/Melee_2H_Attack_Chop", "kk/Melee_1H_Attack_Chop"], "start_tick": 0, "end_tick": 64, "start_ratio": 0.05, "end_ratio": 0.94},
			{"candidates": ["kk/Melee_1H_Attack_Slice_Diagonal", "kk/Melee_2H_Attack_Slice"], "start_tick": 64, "end_tick": 122, "start_ratio": 0.05, "end_ratio": 0.94},
			{"candidates": ["kk/Melee_1H_Attack_Slice_Horizontal", "kk/Melee_2H_Attack_Spin"], "start_tick": 122, "end_tick": 180, "start_ratio": 0.05, "end_ratio": 0.94},
		],
		[
			{"tick": 16, "kind": "whoosh", "material": "blade_slash", "heavy": true, "step": 0},
			{"tick": 26, "kind": "hit", "material": "blade_slash", "tier": "medium", "step": 0},
			{"tick": 80, "kind": "whoosh", "material": "blade_slash", "heavy": false, "step": 1},
			{"tick": 90, "kind": "hit", "material": "blade_slash", "tier": "medium", "step": 1},
			{"tick": 138, "kind": "whoosh", "material": "blade_slash", "heavy": true, "step": 2},
			{"tick": 150, "kind": "hit", "material": "blade_slash", "tier": "heavy", "step": 2},
		]
	))

	manifest_clips.append(await _capture_solo_cc0_motion(
		main, p, e, "mot_ual2_dodge_roll",
		{
			"body_id": "body_female_agile",
			"head_id": "head_female_03_sharp",
			"wig_id": "wig_03_high_ponytail",
			"eye_style": "eye_female_01_anime",
			"hair_tint": "cobalt",
			"weapon_id": "bare_fist",
		},
		[
			{"candidates": ["ual2/Sword_Dash", "base/Roll"], "start_tick": 0, "end_tick": 52, "start_ratio": 0.04, "end_ratio": 0.95},
			{"candidates": ["ual2/NinjaJump_Start", "base/Jump_Start"], "start_tick": 52, "end_tick": 94, "start_ratio": 0.04, "end_ratio": 0.95},
			{"candidates": ["ual2/NinjaJump_Land", "base/Jump_Land"], "start_tick": 94, "end_tick": 132, "start_ratio": 0.04, "end_ratio": 0.95},
			{"candidates": ["base/Roll", "ual2/LayToIdle"], "start_tick": 132, "end_tick": 180, "start_ratio": 0.04, "end_ratio": 0.95},
		],
		[
			{"tick": 10, "kind": "whoosh", "material": "brush_ink", "heavy": false, "step": 0},
			{"tick": 56, "kind": "whoosh", "material": "flesh_punch", "heavy": false, "step": 1},
			{"tick": 104, "kind": "play", "name": "ground_bounce", "vol_db": -5.5, "pitch": 1.05},
			{"tick": 138, "kind": "whoosh", "material": "brush_ink", "heavy": true, "step": 2},
			{"tick": 156, "kind": "play", "name": "vv_escape", "vol_db": -4.0, "pitch": 1.04},
		]
	))

	manifest_clips.append(await _capture_solo_cc0_motion(
		main, p, e, "mot_cc0_upper_kick",
		{
			"body_id": "body_male_balanced",
			"head_id": "head_male_01_standard",
			"wig_id": "wig_01_spiky_short",
			"eye_style": "eye_male_01_hero",
			"hair_tint": "vermilion",
			"weapon_id": "boxing_gloves",
		},
		[
			{"candidates": ["ext/accad_uppercut_right", "ext/accad_uppercut_left"], "start_tick": 0, "end_tick": 60, "start_ratio": 0.05, "end_ratio": 0.94},
			{"candidates": ["ext/accad_roundhouse_right", "ext/accad_front_kick"], "start_tick": 60, "end_tick": 120, "start_ratio": 0.05, "end_ratio": 0.94},
			{"candidates": ["ext/accad_axe_kick", "ext/accad_spinning_back_kick"], "start_tick": 120, "end_tick": 180, "start_ratio": 0.05, "end_ratio": 0.94},
		],
		[
			{"tick": 14, "kind": "whoosh", "material": "flesh_punch", "heavy": false, "step": 0},
			{"tick": 24, "kind": "hit", "material": "flesh_punch", "tier": "medium", "step": 0},
			{"tick": 76, "kind": "whoosh", "material": "flesh_punch", "heavy": true, "step": 1},
			{"tick": 88, "kind": "hit", "material": "flesh_punch", "tier": "heavy", "step": 1},
			{"tick": 138, "kind": "whoosh", "material": "heavy_blunt", "heavy": true, "step": 2},
			{"tick": 152, "kind": "hit", "material": "heavy_blunt", "tier": "finisher", "step": 2},
		]
	))

	VfxQualityFlags.clear_overrides()
	_write_json("%s/rfc006_capture_manifest.json" % OUT_ROOT, {
		"clips": manifest_clips,
		"total_captures": manifest_clips.size(),
	})

	if is_instance_valid(_audit_cam):
		_audit_cam.queue_free()
	main.queue_free()
	await _frames(3)
	print("[RFC006_CAP] ALL_11_RAW_CAPTURES_DONE")
	quit(0)
