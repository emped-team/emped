extends SceneTree
## Self-contained Vulkan Forward+ 3.0-second gameplay clip capturer (v4).
## Outputs raw PNG frame sequences to C:/dev/emped_videos/tmp_clips_3s/ (outside git repo).
## NEVER modifies override.cfg or writes to user://.
##
## Run with:
##   Godot_v4.7.2-stable_win64_console.exe --path C:\dev\emped --rendering-method forward_plus ^
##     --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync -s tools/capture_v4_3sec_clips.gd

const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")

const OUT_ROOT := "C:/dev/emped_videos/tmp_clips_3s"
const HERO_DIR := OUT_ROOT + "/hero_frames"
const AFTER_DIR := OUT_ROOT + "/after_frames"

const TOTAL_TICKS := 180   # 3.00s @ 60Hz fixed physics
const CAPTURE_STRIDE := 2  # Save every 2nd tick -> 90 frames @ 30fps = exact 3.00s


func _init() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _apply_full_look(f: FighterBase, cfg_dict: Dictionary) -> void:
	var clean := MY_PAGE_STORE.sanitize_loadout(cfg_dict)
	var bmeta := MY_PAGE_STORE.get_body_meta(String(clean["body_id"]))
	var morph_id := String(bmeta.get("body_morph_id", "body_balanced"))
	var wep_id := String(clean.get("weapon_id", "blade_sword"))
	if is_instance_valid(f.sd_rig) and f.sd_rig.has_method("apply_modular_v2_loadout"):
		f.sd_rig.apply_modular_v2_loadout(MY_PAGE_STORE.to_assembler_config(clean))
	f.equip_body_morph(morph_id, true)
	f.equip_body_weapon(wep_id, true)
	if is_instance_valid(f.sd_rig):
		EYE_PROJECTOR.apply_to_rig(
			f.sd_rig,
			String(clean.get("eye_style", "eye_female_01_anime")),
			MY_PAGE_STORE.get_eye_transform(clean)
		)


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


func _set_action(action_name: String, pressed: bool) -> void:
	if not InputMap.has_action(action_name):
		return
	if pressed:
		Input.action_press(action_name)
	else:
		Input.action_release(action_name)


func _release_inputs() -> void:
	for act in ["move_left", "move_right", "move_up", "move_down", "dash", "skill_special"]:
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


func _save_frame(abs_dir: String, idx: int) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		printerr("CAPTURE_FAIL null image idx=%d" % idx)
		return
	var path := "%s/f_%04d.png" % [abs_dir, idx]
	var err := img.save_png(path)
	if err != OK:
		printerr("CAPTURE_FAIL save_png err=%d path=%s" % [err, path])


func _prepare_dummy(e: FighterBase) -> void:
	if e == null:
		return
	if e is EnemyAIFighter:
		var ai := e as EnemyAIFighter
		ai.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		ai._ai_attack_cooldown = 999.0
	e.max_hp = 600.0
	e.hp = 600.0
	e.stocks = 3


func _reset_fighter(f: FighterBase, pos: Vector3, face: Vector3) -> void:
	if not is_instance_valid(f):
		return
	if f.has_method("_force_recover_to_idle"):
		f._force_recover_to_idle("clip_reset")
	f.global_position = pos
	f.velocity = Vector3.ZERO
	f.knockback_vel = Vector3.ZERO
	f.facing_dir = face.normalized()
	if f.has_method("_update_visual_facing"):
		f._update_visual_facing()
	f.hp = f.max_hp
	f.mp = f.max_mp
	f.invincible_timer = 0.0
	f._hitstop_timer = 0.0


func _snap_rig_camera(main: MainGame, p: FighterBase, e: FighterBase, offset: Vector3, fov: float) -> void:
	if main == null or not is_instance_valid(main.camera_rig):
		return
	var rig := main.camera_rig
	# In-memory setting only — never touches user:// settings file!
	ProjectSettings.set_setting("herocraft/camera_dynamic_tracking", true)
	rig.base_offset = offset
	rig._active_base_offset = offset
	rig.base_fov = fov
	rig._active_base_fov = fov
	var mid := (p.global_position + e.global_position) * 0.5
	mid.y = 1.05
	rig.global_position = mid + offset
	if is_instance_valid(rig.camera):
		rig.camera.fov = fov
		rig.camera.make_current()


func _capture_hero_3s(main: MainGame) -> void:
	print("[CLIP_V4] === Capturing Clip 1: v4_hero_gameplay_3s (90 frames @ 30fps) ===")
	_clear_dir(HERO_DIR)
	_release_inputs()

	var ui: GameHUD = main.hud
	ui.visible = true
	ui.close_all_modals()
	ui.set_command_sheet_open(false)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.items_enabled = false
	main.match_stocks = 3
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.close_all_modals()
	ui.set_command_sheet_open(false)
	await _frames(20)

	var pair := _get_fighters(main)
	var p: FighterBase = pair[0]
	var e: FighterBase = pair[1]
	p.training_infinite_mp = true

	_apply_full_look(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_color": "#242B3E",
		"weapon_id": "blade_sword",
	})
	_apply_full_look(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_color": "#3A251B",
		"weapon_id": "boxing_gloves",
	})
	_prepare_dummy(e)
	await _frames(16)

	_reset_fighter(p, Vector3(-1.55, 0.05, 0.25), Vector3.RIGHT)
	_reset_fighter(e, Vector3(0.55, 0.05, 0.25), Vector3.LEFT)
	p.mp = p.max_mp
	e.max_hp = 500.0
	e.hp = 500.0

	# Crisp quarter-view hero framing (closer than default so 3D v4 cel shading & VFX shine on 960x540 & mobile!)
	var hero_offset := Vector3(0.0, 5.4, 7.8)
	_snap_rig_camera(main, p, e, hero_offset, 35.5)
	await _frames(14)

	var frame_idx := 0
	var prev_hp := e.hp
	var hits_landed := 0
	for tick in TOTAL_TICKS:
		# Keep dummy healthy (always <= max_hp so HUD bar displays cleanly!)
		if e.hp < 120.0:
			e.hp = 450.0
		p.mp = p.max_mp

		# Choreography: Dash-in -> D+C -> C2 -> C->X Launcher -> V Jump Pursuit -> Air C -> Air X Finisher!
		if tick == 0:
			_face_target(p, e)
			_set_action("move_right", true)
			_set_action("dash", true)
			if p.has_method("start_dash"):
				p.start_dash()
		elif tick == 14:
			_set_action("move_right", false)
			_set_action("dash", false)
			_face_target(p, e)
			p.try_weak_attack() # D+C fast sword dash slash
		elif tick == 32:
			_face_target(p, e)
			p.try_weak_attack() # C2 sword combo
		elif tick == 50:
			_face_target(p, e)
			p.try_strong_attack() # C->X somersault launcher ("띄웠다! [V] 추격!")
		elif tick == 76:
			_face_target(p, e)
			p.try_jump() # V jump pursuit into the air!
		elif tick == 90:
			_face_target(p, e)
			p.try_weak_attack() # Air C mid-air slash!
		elif tick == 108:
			_face_target(p, e)
			p.try_strong_attack() # Air X aerial slam finisher!

		await process_frame

		if e.hp < prev_hp - 0.1:
			hits_landed += 1
			print("[HERO_HIT] tick=%d frame=%d dmg=%.1f move=%s dist=%.2f e_state=%d" % [
				tick, frame_idx, prev_hp - e.hp, str(p._active_move.get("id", "")),
				p.global_position.distance_to(e.global_position), int(e.state)
			])
		prev_hp = e.hp

		if tick % CAPTURE_STRIDE == 0:
			await _save_frame(HERO_DIR, frame_idx)
			frame_idx += 1

	_release_inputs()
	print("[CLIP_V4] Hero clip captured: frames=%d hits_landed=%d" % [frame_idx, hits_landed])


func _capture_studio_after_3s(main: MainGame) -> void:
	print("[CLIP_V4] === Capturing Clip 3: studio_after_3s (90 frames @ 30fps) ===")
	_clear_dir(AFTER_DIR)
	_release_inputs()

	var ui: GameHUD = main.hud
	ui.close_all_modals()
	ui.set_command_sheet_open(false)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.items_enabled = false
	main.match_stocks = 3
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.close_all_modals()
	ui.set_command_sheet_open(false)
	# Hide HUD cleanly to match BEFORE side-audit framing (100% focus on character models, physical contact & VFX)
	ui.visible = false
	await _frames(20)

	var pair := _get_fighters(main)
	var p: FighterBase = pair[0]
	var e: FighterBase = pair[1]
	p.training_infinite_mp = true

	# Matching boxing_gloves male attacker vs agile female defender (direct visual match to BEFORE reach_vfx audit!)
	_apply_full_look(p, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_color": "#242B3E",
		"weapon_id": "boxing_gloves",
	})
	_apply_full_look(e, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_color": "#4A2622",
		"weapon_id": "bare_fist",
	})
	_prepare_dummy(e)
	await _frames(16)

	_reset_fighter(p, Vector3(-0.78, 0.05, 0.0), Vector3.RIGHT)
	_reset_fighter(e, Vector3(0.46, 0.05, 0.0), Vector3.LEFT)
	p.mp = p.max_mp
	e.max_hp = 500.0
	e.hp = 500.0

	# Dedicated close side-3/4 audit camera matching BEFORE scale (~60% frame height, zero HUD clutter)
	var audit_cam := Camera3D.new()
	audit_cam.fov = 36.0
	root.add_child(audit_cam)
	audit_cam.make_current()
	var smooth_mid := (p.global_position + e.global_position) * 0.5
	audit_cam.global_position = smooth_mid + Vector3(0.0, 1.35, 4.15)
	audit_cam.look_at(smooth_mid + Vector3(0.0, 0.95, 0.0))
	await _frames(12)

	var frame_idx := 0
	var prev_hp := e.hp
	var hits_landed := 0
	for tick in TOTAL_TICKS:
		if e.hp < 120.0:
			e.hp = 450.0
		p.mp = p.max_mp

		# Crisp tight-contact C1 -> C2 -> C->X (BOUNCE! kick) -> Dash-in -> Juggle C follow-up -> Clean landing
		if tick == 10:
			_face_target(p, e)
			p.try_weak_attack() # C1 jab (physical glove-to-torso contact!)
		elif tick == 32:
			_face_target(p, e)
			p.try_weak_attack() # C2 cross
		elif tick == 54:
			_face_target(p, e)
			p.try_strong_attack() # C->X heavy bounce kick ("BOUNCE!")
		elif tick == 102:
			# Step in smoothly while target bounces up off the ground!
			var d_vec := e.global_position - p.global_position
			d_vec.y = 0.0
			if d_vec.length() > 1.15:
				_set_action("move_right" if d_vec.x >= 0.0 else "move_left", true)
				_set_action("dash", true)
				if p.has_method("start_dash"):
					p.start_dash()
		elif tick == 114:
			_set_action("move_right", false)
			_set_action("move_left", false)
			_set_action("dash", false)
			_face_target(p, e)
			p.try_weak_attack() # Clean aerial bounce catch punch!
		elif tick == 134:
			_face_target(p, e)
			p.try_strong_attack() # Clean follow-up smash!

		await process_frame

		# Smooth side-3/4 tracking of the duel center
		var target_mid := (p.global_position + e.global_position) * 0.5
		target_mid.y = clampf(target_mid.y, 0.0, 1.4)
		smooth_mid = smooth_mid.lerp(target_mid, 0.16)
		var sep := p.global_position.distance_to(e.global_position)
		var cam_dist := clampf(3.85 + maxf(0.0, sep - 1.4) * 0.62, 3.85, 5.4)
		audit_cam.make_current()
		audit_cam.global_position = smooth_mid + Vector3(0.0, 1.38 + smooth_mid.y * 0.35, cam_dist)
		audit_cam.look_at(smooth_mid + Vector3(0.0, 0.96, 0.0))

		if e.hp < prev_hp - 0.1:
			hits_landed += 1
			print("[AFTER_HIT] tick=%d frame=%d dmg=%.1f move=%s dist=%.2f e_state=%d" % [
				tick, frame_idx, prev_hp - e.hp, str(p._active_move.get("id", "")),
				p.global_position.distance_to(e.global_position), int(e.state)
			])
		prev_hp = e.hp

		if tick % CAPTURE_STRIDE == 0:
			await _save_frame(AFTER_DIR, frame_idx)
			frame_idx += 1

	_release_inputs()
	if is_instance_valid(audit_cam):
		audit_cam.queue_free()
	ui.visible = true
	print("[CLIP_V4] Studio After clip captured: frames=%d hits_landed=%d" % [frame_idx, hits_landed])


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _frames(4)

	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate() as MainGame
	root.add_child(main)
	await _frames(28)

	await _capture_hero_3s(main)
	await _capture_studio_after_3s(main)

	print("CAPTURE_V4_3SEC_CLIPS_DONE")
	quit(0)
