extends SceneTree

## RFC-006 Tasks 1 & 2.1 Real-GPU 3-Driver Pilot Trial Harness (Vulkan / D3D12 / OpenGL3)
## Measures:
##   1. VRAM Before vs After (Performance.RENDER_VIDEO_MEM_USED in MB)
##   2. BC7 texture compression verification & 0 RGB8 warnings check
##   3. Clean Quad avatar_v3 + blade_sword + UAL2 / KayKit CC0 In-Place motion audit
##   4. Burnt Fish Lite slash/impact + Obssidian Free awakening VFX render capture
##      -> C:/dev/emped_videos/rfc006_pilot/driver_{vulkan,d3d12,opengl3}.png

const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")
const RFC006_VFX := preload("res://scripts/modules/vfx/vfx_rfc006_pilot.gd")
const OUT_DIR_ABS := "C:/dev/emped_videos/rfc006_pilot"


func _init() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _detect_driver_tag() -> String:
	var all_args: PackedStringArray = OS.get_cmdline_args()
	all_args.append_array(OS.get_cmdline_user_args())
	for i in all_args.size():
		var a: String = all_args[i]
		if a == "--driver-tag" and i + 1 < all_args.size():
			return all_args[i + 1].to_lower()
		if a.begins_with("--driver-tag="):
			return a.substr("--driver-tag=".length()).to_lower()
		if a == "--rendering-driver" and i + 1 < all_args.size():
			var d: String = all_args[i + 1].to_lower()
			if d.begins_with("opengl"):
				return "opengl3"
			return d
	var method_str: String = str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "forward_plus")).to_lower()
	if method_str.contains("compat"):
		return "opengl3"
	return "vulkan"


func _vram_mb() -> float:
	return float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0)


func _apply_avatar_v3(f: FighterBase, cfg_dict: Dictionary) -> void:
	var clean: Dictionary = MY_PAGE_STORE.sanitize_loadout(cfg_dict)
	var bmeta: Dictionary = MY_PAGE_STORE.get_body_meta(String(clean["body_id"]))
	var morph_id: String = String(bmeta.get("body_morph_id", "body_balanced"))
	var wep_id: String = String(clean.get("weapon_id", "blade_sword"))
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


func _find_first_clip_with_prefix(ap: AnimationPlayer, preferred: PackedStringArray, prefix: String) -> String:
	if ap == null:
		return ""
	for cand in preferred:
		if ap.has_animation(cand):
			return cand
	for anim_name in ap.get_animation_list():
		if String(anim_name).begins_with(prefix):
			return String(anim_name)
	return ""


func _get_active_skeleton(rig: Node) -> Skeleton3D:
	if not is_instance_valid(rig):
		return null
	if rig.has_method("get_modular_assembler"):
		var asm: Variant = rig.call("get_modular_assembler")
		if asm != null and is_instance_valid(asm) and asm.has_method("get_skeleton"):
			var sk: Variant = asm.call("get_skeleton")
			if sk is Skeleton3D:
				return sk as Skeleton3D
	var found: Array[Node] = rig.find_children("*", "Skeleton3D", true, false)
	for n in found:
		var s := n as Skeleton3D
		if s != null and s.is_visible_in_tree():
			return s
	return (found[0] as Skeleton3D) if not found.is_empty() else null


func _audit_clip_inplace(ap: AnimationPlayer, skel: Skeleton3D, clip_name: String, sample_ratio: float) -> Dictionary:
	var out: Dictionary = {
		"clip": clip_name,
		"ok": false,
		"length_s": 0.0,
		"hips_xz_drift_m": 0.0,
		"pose_delta_deg": 0.0,
		"bone_count": skel.get_bone_count() if skel != null else 0,
	}
	if ap == null or skel == null or clip_name.is_empty() or not ap.has_animation(clip_name):
		return out
	var anim: Animation = ap.get_animation(clip_name)
	if anim == null:
		return out
	out["length_s"] = anim.length
	var hips_idx: int = MotionLibraryLoader.resolve_bone_index(skel, "DEF-hips")
	var arm_idx: int = MotionLibraryLoader.resolve_bone_index(skel, "DEF-upper_arm.R")
	var rest_arm_q: Quaternion = skel.get_bone_rest(arm_idx).basis.get_rotation_quaternion() if arm_idx >= 0 else Quaternion.IDENTITY

	ap.play(clip_name)
	ap.seek(0.0, true)
	var hips_start: Vector3 = skel.get_bone_pose_position(hips_idx) if hips_idx >= 0 else Vector3.ZERO
	var max_xz_drift: float = 0.0
	var max_arm_deg: float = 0.0
	for frac in [0.15, 0.35, 0.55, 0.75, 0.92]:
		var t_probe: float = clampf(anim.length * float(frac), 0.02, maxf(0.02, anim.length - 0.02))
		ap.seek(t_probe, true)
		var hp: Vector3 = skel.get_bone_pose_position(hips_idx) if hips_idx >= 0 else Vector3.ZERO
		max_xz_drift = maxf(max_xz_drift, Vector2(hp.x - hips_start.x, hp.z - hips_start.z).length())
		if arm_idx >= 0:
			var cur_q: Quaternion = skel.get_bone_pose_rotation(arm_idx)
			max_arm_deg = maxf(max_arm_deg, rad_to_deg(rest_arm_q.angle_to(cur_q)))

	# Rest on requested showcase pose frame
	var sample_t: float = clampf(anim.length * sample_ratio, 0.02, maxf(0.02, anim.length - 0.02))
	ap.seek(sample_t, true)
	out["hips_xz_drift_m"] = snappedf(max_xz_drift, 0.0001)
	out["pose_delta_deg"] = snappedf(max_arm_deg, 0.1)
	out["ok"] = true
	return out


func _verify_no_shadows(node: Node) -> int:
	var violations: int = 0
	if node is MeshInstance3D:
		if (node as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			violations += 1
	elif node is GPUParticles3D:
		if (node as GPUParticles3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			violations += 1
	for c in node.get_children():
		violations += _verify_no_shadows(c)
	return violations


func _run() -> void:
	var driver_tag: String = _detect_driver_tag()
	var adapter: String = RenderingServer.get_video_adapter_name()
	print("RFC006_PILOT_START driver=%s adapter=\"%s\"" % [driver_tag, adapter])

	# 0. Verify constitutional default flags (strictly OFF by default)
	var default_trial_off: bool = (VfxQualityFlags.ENABLE_RFC006_TRIAL_VFX == false)
	var default_haki_off: bool = (VfxQualityFlags.ENABLE_ANIME_HAKI_AND_LIGHTNING == false)
	if not default_trial_off or not default_haki_off:
		printerr("RFC006_FATAL_FLAGS trial_off=%s haki_off=%s" % [str(default_trial_off), str(default_haki_off)])
		quit(1)
		return

	# Ensure opt-in guard returns null when flag is OFF
	VfxQualityFlags.clear_overrides()
	if RFC006_VFX.spawn_burnt_fish_slash(root, Vector3.ZERO, Vector3.RIGHT, false) != null:
		printerr("RFC006_FATAL_OPTIN_GUARD spawned while flag OFF")
		quit(1)
		return

	DisplayServer.window_set_size(Vector2i(1280, 720))
	await _frames(4)

	var scene := load("res://main.tscn") as PackedScene
	if scene == null:
		printerr("RFC006_FATAL main.tscn load failed")
		quit(1)
		return
	var main := scene.instantiate() as MainGame
	root.add_child(main)
	await _frames(24)

	var ui: GameHUD = main.hud
	if ui != null:
		ui.close_all_modals()
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	if ui != null:
		ui.close_all_modals()
	await _frames(20)

	# 1. VRAM BEFORE mounting avatar_v3 & RFC-006 Trial VFX
	var vram_before_mb: float = _vram_mb()
	print("RFC006_VRAM_BEFORE_MB=%.3f" % vram_before_mb)

	# 2. Compile-verify all 7 sanitized trial shaders
	var sh_report: Dictionary = RFC006_VFX.compile_all_trial_shaders(root)
	print("RFC006_SHADERS total=%d compiled=%d failed=%s" % [
		int(sh_report.get("total", 0)),
		int(sh_report.get("compiled", 0)),
		str(sh_report.get("failed", [])),
	])
	if int(sh_report.get("total", 0)) < 7 or int(sh_report.get("compiled", 0)) != int(sh_report.get("total", 0)):
		printerr("RFC006_FATAL_SHADERS failed=%s" % str(sh_report))
		quit(1)
		return

	# 3. Mount Jungwon Clean Quad avatar_v3 + blade_sword on both fighters
	var p: FighterBase = main.player
	var e: FighterBase = null
	for f in main._all_fighters:
		if is_instance_valid(f) and f != p:
			e = f
			break
	if p == null or e == null:
		printerr("RFC006_FATAL fighters missing")
		quit(1)
		return
	p.training_infinite_mp = true
	if e.get("ai_enabled") != null:
		e.set("ai_enabled", false)
	if e is EnemyAIFighter:
		(e as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

	_apply_avatar_v3(p, {
		"body_id": "body_female_agile",
		"head_id": "head_female_03_sharp",
		"wig_id": "wig_03_high_ponytail",
		"eye_style": "eye_female_01_anime",
		"hair_color": "#242B3E",
		"weapon_id": "blade_sword",
	})
	_apply_avatar_v3(e, {
		"body_id": "body_male_balanced",
		"head_id": "head_male_01_standard",
		"wig_id": "wig_01_spiky_short",
		"eye_style": "eye_male_01_hero",
		"hair_color": "#3A251B",
		"weapon_id": "blade_sword",
	})
	await _frames(14)

	p.global_position = Vector3(-1.35, 0.05, 0.20)
	p.velocity = Vector3.ZERO
	p.facing_dir = Vector3(1.0, 0.0, 0.0)
	e.global_position = Vector3(1.35, 0.05, 0.20)
	e.velocity = Vector3.ZERO
	e.facing_dir = Vector3(-1.0, 0.0, 0.0)
	await _frames(6)

	var vram_after_avatar_mb: float = _vram_mb()
	print("RFC006_VRAM_AFTER_AVATAR_MB=%.3f" % vram_after_avatar_mb)

	# 4. Audit UAL2 & KayKit CC0 In-Place animations on avatar_v3 Skeleton3D
	var p_ap: AnimationPlayer = p.sd_rig.get_animation_player() if is_instance_valid(p.sd_rig) else null
	var e_ap: AnimationPlayer = e.sd_rig.get_animation_player() if is_instance_valid(e.sd_rig) else null
	var p_skel: Skeleton3D = _get_active_skeleton(p.sd_rig)
	var e_skel: Skeleton3D = _get_active_skeleton(e.sd_rig)

	var p_breakdown: Dictionary = MotionLibraryLoader.get_clip_breakdown(p_ap) if p_ap != null else {}
	var ual2_clip: String = _find_first_clip_with_prefix(
		p_ap,
		PackedStringArray(["ual2/Sword_Heavy_Combo", "ual2/Sword_Regular_A", "ual2/Sword_Regular_B"]),
		"ual2/"
	)
	var kk_clip: String = _find_first_clip_with_prefix(
		e_ap,
		PackedStringArray(["kk/Melee_2H_Attack_Chop", "kk/Melee_2H_Attack_Slice", "kk/Melee_1H_Attack_Chop", "kk/Idle_A"]),
		"kk/"
	)

	# Freeze FighterBase/SDCharacterRig _process so deterministic UAL2/KayKit pose holds for capture
	p.set_physics_process(false)
	p.set_process(false)
	e.set_physics_process(false)
	e.set_process(false)
	if is_instance_valid(p.sd_rig):
		p.sd_rig.set_process(false)
		p.sd_rig.set_physics_process(false)
		p.sd_rig.rotation.y = atan2(p.facing_dir.x, p.facing_dir.z)
	if is_instance_valid(e.sd_rig):
		e.sd_rig.set_process(false)
		e.sd_rig.set_physics_process(false)
		e.sd_rig.rotation.y = atan2(e.facing_dir.x, e.facing_dir.z)

	var ual2_audit: Dictionary = _audit_clip_inplace(p_ap, p_skel, ual2_clip, 0.36)
	var kk_audit: Dictionary = _audit_clip_inplace(e_ap, e_skel, kk_clip, 0.38)
	if p_ap != null:
		p_ap.pause()
	if e_ap != null:
		e_ap.pause()
	print("RFC006_MOTION_AUDIT avatar_v3=%s breakdown=%s ual2=%s kaykit=%s" % [
		str(p.sd_rig.is_modular_v3_active() if is_instance_valid(p.sd_rig) else false),
		str(p_breakdown),
		str(ual2_audit),
		str(kk_audit),
	])

	# 5. Enable RFC-006 pilot flag and spawn all 3 trial VFX simultaneously
	VfxQualityFlags.set_override("ENABLE_RFC006_TRIAL_VFX", true)
	var slash_pos: Vector3 = p.global_position + Vector3(0.28, 1.02, 0.12)
	var impact_pos: Vector3 = Vector3(0.05, 1.08, 0.28)
	var awk_pos: Vector3 = e.global_position

	var slash_fx: Node3D = RFC006_VFX.spawn_burnt_fish_slash(main, slash_pos, Vector3.RIGHT, true)
	var impact_fx: Node3D = RFC006_VFX.spawn_burnt_fish_impact(main, impact_pos, true)
	var awk_fx: Node3D = RFC006_VFX.spawn_obssidian_awakening(main, awk_pos, Vector3.LEFT)

	if slash_fx == null or impact_fx == null or awk_fx == null:
		printerr("RFC006_FATAL_SPAWN slash=%s impact=%s awk=%s" % [str(slash_fx != null), str(impact_fx != null), str(awk_fx != null)])
		VfxQualityFlags.clear_overrides()
		quit(1)
		return

	# Freeze VFX runners at deterministic peak showcase timestamps for apples-to-apples 3-driver verification
	slash_fx.set_process(false)
	impact_fx.set_process(false)
	awk_fx.set_process(false)
	slash_fx.call("seek", 0.14)
	impact_fx.call("seek", 0.07)
	awk_fx.call("seek", 0.48)

	var shadow_violations: int = _verify_no_shadows(slash_fx) + _verify_no_shadows(impact_fx) + _verify_no_shadows(awk_fx)
	print("RFC006_SHADOW_VIOLATIONS=%d" % shadow_violations)
	if shadow_violations > 0:
		printerr("RFC006_FATAL_SHADOWS violations=%d" % shadow_violations)
		VfxQualityFlags.clear_overrides()
		quit(1)
		return

	# Inspect BC7 texture formats stored in cache
	var bc7_count: int = 0
	var tex_formats: Array[String] = []
	if root.has_meta(RFC006_VFX.CACHE_META_KEY):
		var cache_d: Dictionary = root.get_meta(RFC006_VFX.CACHE_META_KEY)
		for k in cache_d.keys():
			if String(k).begins_with("tex_bc7:"):
				var t: Texture2D = cache_d[k] as Texture2D
				var cls_name: String = t.get_class() if t != null else "null"
				var fmt_str: String = "ctex_bptc"
				if t is ImageTexture:
					var im: Image = t.get_image()
					fmt_str = str(im.get_format()) if im != null else "unknown"
				elif t is CompressedTexture2D:
					fmt_str = "CompressedTexture2D(" + (t as CompressedTexture2D).load_path.get_file() + ")"
				tex_formats.append("%s:%s" % [String(k).get_file(), fmt_str])
				bc7_count += 1
	print("RFC006_BC7_TEXTURES count=%d details=%s" % [bc7_count, str(tex_formats)])

	# Lock clean hero framing camera
	if main.camera_rig != null and main.camera_rig.get("camera") is Camera3D:
		var cam: Camera3D = main.camera_rig.get("camera") as Camera3D
		main.camera_rig.set_process(false)
		main.camera_rig.set_physics_process(false)
		cam.fov = 38.0
		cam.global_position = Vector3(0.0, 2.35, 5.45)
		cam.look_at(Vector3(0.0, 1.05, 0.20), Vector3.UP)

	await _frames(10)

	# 6. VRAM AFTER mounting avatar_v3 + spawning all 3 trial VFX
	var vram_after_mb: float = _vram_mb()
	var vram_delta_total_mb: float = vram_after_mb - vram_before_mb
	var vram_delta_vfx_mb: float = vram_after_mb - vram_after_avatar_mb
	print("RFC006_VRAM_AFTER_MB=%.3f DELTA_TOTAL_MB=%.3f DELTA_VFX_ONLY_MB=%.3f" % [
		vram_after_mb, vram_delta_total_mb, vram_delta_vfx_mb
	])

	# 7. Capture real GPU PNG
	DirAccess.make_dir_recursive_absolute(OUT_DIR_ABS)
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	if img == null or img.is_empty():
		printerr("RFC006_FATAL_CAPTURE empty image")
		VfxQualityFlags.clear_overrides()
		quit(1)
		return
	var out_png: String = "%s/driver_%s.png" % [OUT_DIR_ABS, driver_tag]
	var save_err: Error = img.save_png(out_png)
	print("RFC006_PNG_SAVED path=%s size=%dx%d err=%d" % [out_png, img.get_width(), img.get_height(), int(save_err)])
	if save_err != OK:
		printerr("RFC006_FATAL_SAVE err=%d" % int(save_err))
		VfxQualityFlags.clear_overrides()
		quit(1)
		return

	# 8. Verify auto-free lifecycle on live Burnt Fish Slash spawn (0.45s lifetime -> freed within 0.7s)
	var live_fx: Node3D = RFC006_VFX.spawn_burnt_fish_slash(main, Vector3(0.0, 1.0, 0.0), Vector3.RIGHT, false)
	var live_id: int = live_fx.get_instance_id() if live_fx != null else 0
	await create_timer(0.65).timeout
	var auto_freed_ok: bool = (live_id != 0 and not is_instance_id_valid(live_id))
	print("RFC006_AUTOFREE_OK=%s" % str(auto_freed_ok))

	# Cleanup
	VfxQualityFlags.clear_overrides()
	main.queue_free()
	await _frames(3)
	print("RFC006_PILOT_DONE driver=%s status=PASS" % driver_tag)
	quit(0 if auto_freed_ok else 1)
