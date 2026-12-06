extends SceneTree
# Captures 4 fresh 1280x720 Vulkan Forward+ gameplay screenshots from current main (Jungwon v4 cel look-dev + combo + Z X-Ray + MyPage 3-Body)
# Output: site/assets/v4_shot_01_cel_duel.jpg .. v4_shot_04_mypage_3body.jpg

const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")
const OUT_DIR := "res://site/assets"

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

func _save_shot(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null:
		printerr("SHOT_FAIL null image: ", filename)
		return
	var abs_path := ProjectSettings.globalize_path(OUT_DIR + "/" + filename)
	var err := img.save_jpg(abs_path, 0.92)
	print("SHOT_SAVED file=%s size=%dx%d err=%d" % [filename, img.get_width(), img.get_height(), err])

func _get_fighters(main: MainGame) -> Array:
	var p: FighterBase = main.player
	var e: FighterBase = null
	for f in main._all_fighters:
		if is_instance_valid(f) and f != p:
			e = f
			break
	return [p, e]

func _run() -> void:
	# Lock 1280x720 crisp capture viewport
	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _frames(4)

	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate() as MainGame
	root.add_child(main)
	await _frames(30)

	var ui: GameHUD = main.hud
	ui.close_all_modals()
	await _frames(8)

	# ---------------------------------------------------------
	# SHOT 1: Sky Colosseum — v4 Anime Cel Duel + 3-Band Sword Slash Ribbon + Hit Spark
	# ---------------------------------------------------------
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.close_all_modals()
	await _frames(20)

	var pair := _get_fighters(main)
	var p: FighterBase = pair[0]
	var e: FighterBase = pair[1]
	p.training_infinite_mp = true
	if e != null and e.get("ai_enabled") != null:
		e.set("ai_enabled", false)

	_apply_full_look(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_color": "#242B3E",
		"weapon_id": "blade_sword",
	})
	if e != null:
		_apply_full_look(e, {
			"body_id": "body_male_balanced",
			"head_id": "head_male_01_standard",
			"wig_id": "wig_01_spiky_short",
			"eye_style": "eye_male_01_hero",
			"hair_color": "#3A251B",
			"weapon_id": "boxing_gloves",
		})
	await _frames(15)

	p.global_position = Vector3(-0.78, 0.05, 0.25)
	p.velocity = Vector3.ZERO
	p.facing_dir = Vector3(1.0, 0.0, 0.0)
	p.mp = p.max_mp
	if e != null:
		e.global_position = Vector3(0.72, 0.05, 0.25)
		e.velocity = Vector3.ZERO
		e.facing_dir = Vector3(-1.0, 0.0, 0.0)
		e.hp = e.max_hp
	await _frames(18)

	# Slightly tighter hero framing so v4 anime hair, 2px cel outline, and 3-band sword ribbon read boldly on landing hero
	if main.camera_rig != null and main.camera_rig.get("camera") is Camera3D:
		(main.camera_rig.get("camera") as Camera3D).fov = 34.0
	# Trigger C -> X sword combo clash so cel ribbon + hit spark + outline show cleanly
	p.try_weak_attack()
	await _frames(9)
	p.try_strong_attack()
	await _frames(10)
	await _save_shot("v4_shot_01_cel_duel.jpg")
	if main.camera_rig != null and main.camera_rig.get("camera") is Camera3D:
		(main.camera_rig.get("camera") as Camera3D).fov = 44.0
	await _frames(35)

	# ---------------------------------------------------------
	# SHOT 2: Rooftop Ring — Heavy ZXC Ultimate Cut-in + Ground Crater + Reach Pressure VFX
	# ---------------------------------------------------------
	main.selected_stage = ArenaBuilder.StageId.ROOFTOP_RING
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.close_all_modals()
	await _frames(20)

	pair = _get_fighters(main)
	p = pair[0]
	e = pair[1]
	p.training_infinite_mp = true
	if e != null and e.get("ai_enabled") != null:
		e.set("ai_enabled", false)

	_apply_full_look(p, {
		"body_id": "body_male_heavy",
		"head_id": "head_male_03_broad",
		"wig_id": "wig_07_undercut_slick",
		"eye_style": "eye_male_01_hero",
		"hair_color": "#1E222E",
		"weapon_id": "blade_sword",
	})
	if e != null:
		_apply_full_look(e, {
			"body_id": "body_female_balanced",
			"head_id": "head_female_01_standard",
			"wig_id": "wig_06_wolf_cut",
			"eye_style": "eye_female_01_anime",
			"hair_color": "#6E2A2A",
			"weapon_id": "boxing_gloves",
		})
	await _frames(15)

	p.global_position = Vector3(-1.15, 0.05, 0.0)
	p.velocity = Vector3.ZERO
	p.facing_dir = Vector3(1.0, 0.0, 0.0)
	p.mp = p.max_mp
	if e != null:
		e.global_position = Vector3(1.15, 0.05, 0.0)
		e.velocity = Vector3.ZERO
		e.facing_dir = Vector3(-1.0, 0.0, 0.0)
		e.hp = e.max_hp
	await _frames(18)

	p.try_special_skill(true, "a_x")
	await _frames(16)
	await _save_shot("v4_shot_02_combo_ultimate.jpg")
	await _frames(45)

	# ---------------------------------------------------------
	# SHOT 3: Sky Colosseum — Z Manual 3D X-Ray Lock-On Reticle + Aim Strike
	# ---------------------------------------------------------
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	ui.close_all_modals()
	await _frames(20)

	pair = _get_fighters(main)
	p = pair[0]
	e = pair[1]
	p.training_infinite_mp = true
	if e != null and e.get("ai_enabled") != null:
		e.set("ai_enabled", false)

	_apply_full_look(p, {
		"body_id": "body_female_balanced",
		"head_id": "head_female_04_mature",
		"wig_id": "wig_06_wolf_cut",
		"eye_style": "eye_female_01_anime",
		"hair_color": "#263859",
		"weapon_id": "boxing_gloves",
	})
	if e != null:
		_apply_full_look(e, {
			"body_id": "body_male_heavy",
			"head_id": "head_male_03_broad",
			"wig_id": "wig_07_undercut_slick",
			"eye_style": "eye_male_01_hero",
			"hair_color": "#282828",
			"weapon_id": "blade_sword",
		})
	await _frames(15)

	p.global_position = Vector3(-1.85, 0.05, 0.35)
	p.velocity = Vector3.ZERO
	p.facing_dir = Vector3(1.0, 0.0, 0.0)
	p.mp = p.max_mp
	if e != null:
		e.global_position = Vector3(1.65, 0.05, -0.25)
		e.velocity = Vector3.ZERO
		e.facing_dir = Vector3(-1.0, 0.0, 0.0)
		e.hp = e.max_hp
	await _frames(15)

	# Hold Z ("skill_special") so 3D X-Ray no_depth_test cyan-gold lock-on reticle + diamond + aim trajectory render cleanly
	if main.camera_rig != null and main.camera_rig.get("camera") is Camera3D:
		(main.camera_rig.get("camera") as Camera3D).fov = 36.0
	if InputMap.has_action("skill_special"):
		Input.action_press("skill_special")
	await _frames(14)
	p.update_aim_lock_on(0.016)
	await _frames(6)
	await _save_shot("v4_shot_03_xray_lockon.jpg")
	if InputMap.has_action("skill_special"):
		Input.action_release("skill_special")
	if main.camera_rig != null and main.camera_rig.get("camera") is Camera3D:
		(main.camera_rig.get("camera") as Camera3D).fov = 44.0
	await _frames(12)

	# ---------------------------------------------------------
	# SHOT 4: My Page 3D Customizer — v4 Anime Head + Eye Sticker + Sculpted Wig + 3-Body Loadout
	# ---------------------------------------------------------
	ui.open_my_page(0)
	await _frames(20)
	var panel: Node = ui.get("_my_page_panel")
	if panel != null and panel.has_method("apply_part_selection"):
		panel.apply_part_selection("body_id", "body_female_agile")
		await _frames(10)
		panel.apply_part_selection("head_id", "head_female_03_sharp")
		await _frames(8)
		panel.apply_part_selection("wig_id", "wig_03_high_ponytail")
		await _frames(8)
		panel.apply_part_selection("weapon_id", "blade_sword")
		await _frames(24)
	await _save_shot("v4_shot_04_mypage_3body.jpg")

	print("CAPTURE_V4_STILLS_DONE")
	quit(0)
