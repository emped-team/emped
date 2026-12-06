class_name FighterEmoteController
extends RefCounted

## Leaf module for FighterBase emote lifecycle (start / cancel / physics / rig update / tagline).
## Keeps zero cyclic reference to FighterBase (accepts untyped fighter instance `f` and state ints).

const EMOTE_CATALOG := preload("res://scripts/emote_gacha_catalog.gd")
const EMOTE_ANIMATOR := preload("res://scripts/rig/emote_animator.gd")
const EMOTE_TAGLINE_FONT := preload("res://assets/fonts/NanumGothic-Regular.ttf")
const EMOTE_TAGLINE_Y_OFFSET := 2.465


static func is_emote_grounded_now(f) -> bool:
	return f.is_on_floor() or (f.global_position.y <= 0.32 and absf(f.velocity.y) < 1.2) or f._has_ground_below(0.45)


static func clear_emote_tagline_label(f) -> void:
	if is_instance_valid(f._active_emote_tagline_lbl):
		var lbl_node: Node = f._active_emote_tagline_lbl
		f._active_emote_tagline_lbl = null
		if lbl_node is Node3D:
			(lbl_node as Node3D).visible = false
		var par := lbl_node.get_parent()
		if par != null:
			par.remove_child(lbl_node)
		lbl_node.free()
	else:
		f._active_emote_tagline_lbl = null


static func spawn_emote_tagline_label(f, tagline: String, acc_col: Color, vfx_style: String, duration: float) -> void:
	if tagline == "" or not VfxQualityFlags.is_enabled("ENABLE_COMBAT_TEXT_POPUPS", VfxQualityFlags.ENABLE_COMBAT_TEXT_POPUPS):
		return
	var host_parent: Node = f.vfx_parent if is_instance_valid(f.vfx_parent) else f
	var lbl := Label3D.new()
	lbl.name = "EmoteTaglineLabel"
	lbl.font = EMOTE_TAGLINE_FONT
	lbl.text = tagline
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 56
	lbl.outline_size = 14
	lbl.pixel_size = 0.0034
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.modulate = acc_col.lightened(0.16)
	lbl.modulate.a = 1.0
	lbl.outline_modulate = Color(0.04, 0.05, 0.11, 0.98)
	var tag_y := 2.48 if vfx_style == "golden_crown" else EMOTE_TAGLINE_Y_OFFSET
	var tag_x := 0.0
	if vfx_style == "neon_l_hologram":
		# Offset horizontally beside the 3D Neon "L" hologram (head_y + 0.44) so zero overlap while staying inside 38-deg closeup!
		tag_x = 0.46
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl.set_meta("_emote_tag_offset", Vector3(tag_x, tag_y, 0.0))
	host_parent.add_child(lbl)
	lbl.global_position = f.global_position + Vector3(tag_x, tag_y, 0.0)
	f._active_emote_tagline_lbl = lbl

	var eff_dur := maxf(1.6, duration)
	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "global_position:y", f.global_position.y + minf(2.50, tag_y + 0.02), eff_dur * 0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, eff_dur * 0.25).set_delay(eff_dur * 0.75)
	tween.chain().tween_callback(lbl.queue_free)


static func start_emote(f, emote_id: String, is_victory: bool, emit_net_signal: bool, st_idle: int, st_move: int, st_dead: int) -> bool:
	var clean_id := emote_id.strip_edges()
	if clean_id == "" and is_victory:
		clean_id = "emote_dust_shoulder"
	if not EMOTE_CATALOG.has_emote(clean_id) or f.is_dead_or_respawning:
		return false
	if not is_victory:
		if f.freeze_timer > 0.0 or not f._is_emote_grounded_now() or not (f.state in [st_idle, st_move]):
			return false
		f.state = st_idle
		f.velocity.x = 0.0
		f.velocity.z = 0.0
	else:
		f._active_move = {}
		f._attack_phase = ""
		f._special_mode = ""
		if f.guard_shield:
			f.guard_shield.visible = false
		f.velocity.x = 0.0
		f.velocity.z = 0.0
		f.knockback_vel = Vector3.ZERO
		f._hitstun_timer = 0.0
		if f.state != st_dead:
			f.state = st_idle
		f.facing_dir = Vector3(0.0, 0.0, 1.0)

	f._clear_emote_tagline_label()
	EMOTE_ANIMATOR.clear_emote_vfx(f)
	if f.sd_rig != null:
		EMOTE_ANIMATOR.clear_emote_vfx(f.sd_rig)

	f.active_emote_id = clean_id
	f.active_emote_elapsed = 0.0
	f.active_emote_is_victory = is_victory
	f._local_emote_net_grace = 0.48
	f._active_emote_vfx = EMOTE_ANIMATOR.spawn_emote_vfx(f.sd_rig if f.sd_rig != null else f, clean_id, f)
	if f.sd_rig != null and f.sd_rig.has_method("apply_active_emote"):
		f.sd_rig.apply_active_emote(clean_id, 0.0, 0.0)
	f._update_visual_facing()

	var info := EMOTE_CATALOG.get_emote(clean_id)
	var sfx_key := str(info.get("sfx", "emote_taunt_spark"))
	SfxHelper.play(f, sfx_key, -4.2)
	var tagline := str(info.get("tagline", ""))
	var acc_col: Color = info.get("accent_color", Color(1.0, 0.84, 0.28)) as Color
	var vfx_style := str(info.get("vfx_style", "none"))
	var dur_em := float(info.get("duration", 2.6))
	f._spawn_emote_tagline_label(tagline, acc_col, vfx_style, dur_em)
	if emit_net_signal:
		f.emote_started.emit(clean_id, is_victory)
	return true


static func cancel_emote(f, emit_net_signal: bool = true) -> void:
	var had_emote: bool = (f.active_emote_id != "")
	f._clear_emote_tagline_label()
	if not had_emote and f._active_emote_vfx == null and f.get_node_or_null(EMOTE_ANIMATOR.EMOTE_VFX_NODE_NAME) == null:
		return
	f.active_emote_id = ""
	f.active_emote_elapsed = 0.0
	f.active_emote_is_victory = false
	f._local_emote_net_grace = 0.0
	f._active_emote_vfx = null
	EMOTE_ANIMATOR.clear_emote_vfx(f)
	if f.sd_rig != null:
		EMOTE_ANIMATOR.clear_emote_vfx(f.sd_rig)
		if f.sd_rig.has_method("reset_active_emote"):
			f.sd_rig.reset_active_emote()
		else:
			EMOTE_ANIMATOR.reset_emote_pose(f.sd_rig)
	f._update_visual_facing()
	if had_emote and emit_net_signal:
		f.emote_cancelled.emit()


static func update_emote_physics(f, delta: float, st_idle: int, st_stunned: int, st_downed: int, st_dead: int) -> void:
	if f._local_emote_net_grace > 0.0:
		f._local_emote_net_grace = maxf(0.0, f._local_emote_net_grace - delta)
	if f.active_emote_id != "":
		if f.is_dead_or_respawning or f.state in [st_stunned, st_downed, st_dead]:
			f.cancel_emote()
		elif not f.active_emote_is_victory:
			if f.state != st_idle or not f.is_on_floor() or f._get_desired_move_vector().length_squared() > 0.01 or f._is_dash_held() or f._is_guard_held() or f._is_aiming():
				f.cancel_emote()


static func update_emote_rig(f, delta: float, st: int, grounded: bool, st_idle: int, st_stunned: int, st_downed: int, st_dead: int) -> bool:
	if f.net_client_puppet and f._local_emote_net_grace > 0.0:
		f._local_emote_net_grace = maxf(0.0, f._local_emote_net_grace - delta)
	if f.active_emote_id == "":
		return false
	if f.is_dead_or_respawning or st in [st_stunned, st_downed, st_dead]:
		f.cancel_emote(false)
		return false
	if not f.active_emote_is_victory and (st != st_idle or not grounded):
		f.cancel_emote(false)
		return false
	f.active_emote_elapsed += delta
	var info_em := EMOTE_CATALOG.get_emote(f.active_emote_id)
	var dur_em := maxf(0.5, float(info_em.get("duration", 2.4)))
	if not bool(info_em.get("loop", true)) and not f.active_emote_is_victory and f.active_emote_elapsed >= dur_em:
		f.cancel_emote()
		return false
	if is_instance_valid(f._active_emote_tagline_lbl) and f._active_emote_tagline_lbl is Node3D:
		var tag_lbl := f._active_emote_tagline_lbl as Node3D
		var tag_off: Vector3 = tag_lbl.get_meta("_emote_tag_offset", Vector3(0.0, EMOTE_TAGLINE_Y_OFFSET, 0.0)) as Vector3
		tag_lbl.global_position.x = f.global_position.x + tag_off.x
		tag_lbl.global_position.z = f.global_position.z + tag_off.z
		tag_lbl.global_position.y = clampf(tag_lbl.global_position.y, f.global_position.y + 2.46, f.global_position.y + 2.52)
	if f.sd_rig.has_method("set_contact_fit_target"):
		f.sd_rig.call("set_contact_fit_target", false)
	if f.sd_rig.has_method("apply_active_emote"):
		f.sd_rig.apply_active_emote(f.active_emote_id, f.active_emote_elapsed, delta)
	else:
		EMOTE_ANIMATOR.apply_emote_pose(f.sd_rig, f.active_emote_id, f.active_emote_elapsed, delta, f.body_morph_id)
	if not is_instance_valid(f._active_emote_vfx):
		f._active_emote_vfx = f.get_node_or_null(EMOTE_ANIMATOR.EMOTE_VFX_NODE_NAME) as Node3D
	if is_instance_valid(f._active_emote_vfx):
		EMOTE_ANIMATOR.update_emote_vfx(f._active_emote_vfx, f.active_emote_elapsed, delta)
	return true
