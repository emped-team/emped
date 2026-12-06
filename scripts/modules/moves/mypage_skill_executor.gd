extends RefCounted

## Leaf module for MyPage 3-slot skill loadout resolution, move definitions, ultimate startup,
## and active-frame execution. Keeps zero cyclic reference to FighterBase.

const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")


static func set_mypage_skill_loadout(f, loadout: Dictionary) -> void:
	if loadout.is_empty():
		f.mypage_skill_loadout = {}
		return
	f.mypage_skill_loadout = {
		"skill_zc": str(loadout.get("skill_zc", "zc_base")).strip_edges(),
		"skill_zx": str(loadout.get("skill_zx", "zx_base")).strip_edges(),
		"skill_zxc": str(loadout.get("skill_zxc", "zxc_base")).strip_edges(),
	}


static func get_active_mypage_skill_id(f, slot: String) -> String:
	if f.body_morph_id == "" or f.mypage_skill_loadout.is_empty():
		return ""
	var sid := str(f.mypage_skill_loadout.get(slot, "")).strip_edges()
	if sid == "" or sid.ends_with("_base") or sid.ends_with("_none"):
		return ""
	return sid


static func get_mypage_slot_mp_cost(f, slot: String, default_cost: float) -> float:
	var mp_sid := get_active_mypage_skill_id(f, slot)
	if mp_sid == "":
		return -1.0
	var meta := MY_PAGE_STORE.get_skill_meta(slot, mp_sid)
	var c_val := float(meta.get("mp_cost", default_cost))
	if c_val > 0.0:
		return c_val * f.pve_mp_cost_mult
	return -1.0


static func build_mypage_skill_move(f, slot: String, skill_id: String) -> Dictionary:
	var meta := MY_PAGE_STORE.get_skill_meta(slot, skill_id)
	var col: Color = meta.get("accent", Color(1.0, 0.72, 0.20)) as Color
	var lbl := str(meta.get("label", "필살기"))
	var mp_c := float(meta.get("mp_cost", 30.0))
	match skill_id:
		"zc_shock_pulse":
			return {
				"id": "a_s_mp_shock", "label": lbl + "!", "special_mode": "mypage_zc_shock_pulse",
				"damage": 4.8, "windup": 0.08, "active": 0.16, "recovery": 0.18,
				"kb_horiz": 6.5, "kb_vert": 1.2, "hitstun": 0.48, "radius": 3.4,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": false, "spawns_projectile": false,
				"fx_color": col, "motion_style": "bal_push_kick", "vfx_element": "martial_impact",
			}
		"zc_gravity_field":
			return {
				"id": "a_s_mp_grav", "label": lbl + "!", "special_mode": "mypage_zc_gravity_field",
				"damage": 5.2, "windup": 0.10, "active": 0.18, "recovery": 0.20,
				"kb_horiz": 1.5, "kb_vert": 0.6, "hitstun": 0.62, "radius": 3.6,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": false, "spawns_projectile": false,
				"fx_color": col, "motion_style": "heavy_hand_clap", "vfx_element": "martial_impact",
			}
		"zc_counter_step":
			return {
				"id": "a_s_mp_step", "label": lbl + "!", "special_mode": "mypage_zc_counter_step",
				"damage": 5.4, "windup": 0.07, "active": 0.16, "recovery": 0.18,
				"kb_horiz": 5.0, "kb_vert": 1.4, "hitstun": 0.56, "radius": 2.9,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": false, "spawns_projectile": false,
				"fx_color": col, "motion_style": "bal_duck_hook", "vfx_element": "martial_impact",
			}
		"zx_rising_drive":
			return {
				"id": "a_b_mp_rise", "label": lbl + "!", "special_mode": "mypage_zx_rising_drive",
				"damage": 6.4, "windup": 0.09, "active": 0.18, "recovery": 0.22,
				"kb_horiz": 2.4, "kb_vert": 10.6, "hitstun": 0.78, "radius": 2.9,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": f.body_morph_id == BODY_MORPH.BODY_AGILE,
				"spawns_projectile": false, "fx_color": col, "motion_style": "sky_kick_launch", "vfx_element": "martial_impact",
			}
		"zx_chase_rush":
			return {
				"id": "a_b_mp_rush", "label": lbl + "!", "special_mode": "mypage_zx_chase_rush",
				"damage": 7.2, "hits": 2, "windup": 0.08, "active": 0.24, "recovery": 0.22,
				"kb_horiz": 6.0, "kb_vert": 3.4, "hitstun": 0.72, "radius": 3.0,
				"mp_cost": mp_c, "gains_mp": false, "opens_chase": f.body_morph_id == BODY_MORPH.BODY_AGILE,
				"spawns_projectile": false, "fx_color": col, "motion_style": "agile_double_kick", "vfx_element": "martial_impact",
			}
		"zx_bound_crush":
			return {
				"id": "a_b_mp_bound", "label": lbl + "!", "special_mode": "mypage_zx_bound_crush",
				"damage": 6.8, "windup": 0.11, "active": 0.18, "recovery": 0.22,
				"kb_horiz": 2.2, "kb_vert": 2.4, "hitstun": 0.80, "radius": 3.0,
				"causes_bounce": true, "bounce_vy": 8.6, "mp_cost": mp_c, "gains_mp": false,
				"opens_chase": false, "spawns_projectile": false, "fx_color": col,
				"motion_style": "bounce_axe_slam", "vfx_element": "martial_impact",
			}
		"zxc_quake_homerun":
			return {
				"id": "z_mp_quake", "label": lbl + "!!", "special_mode": "mypage_zxc_quake_homerun",
				"damage": 14.2, "windup": 0.16, "active": 0.22, "recovery": 0.30,
				"kb_horiz": 22.0, "kb_vert": 7.2, "hitstun": 1.05, "radius": 3.9,
				"mp_cost": mp_c, "gains_mp": false, "breaks_guard": true, "causes_knockdown": true,
				"otg_capable": true, "hyper_armor": true, "is_ultimate": true, "hitstop_bonus": 0.03,
				"spawns_projectile": false, "fx_color": col, "motion_style": "heavy_quake_burst", "vfx_element": "martial_impact",
			}
		"zxc_tempest_burst":
			return {
				"id": "z_mp_tempest", "label": lbl + "!!", "special_mode": "mypage_zxc_tempest_burst",
				"damage": 12.8, "hits": 3, "windup": 0.14, "active": 0.34, "recovery": 0.28,
				"kb_horiz": 16.0, "kb_vert": 6.0, "hitstun": 0.96, "radius": 3.4,
				"mp_cost": mp_c, "gains_mp": false, "breaks_guard": true, "causes_knockdown": true,
				"hyper_armor": true, "is_ultimate": true, "hitstop_bonus": 0.025,
				"spawns_projectile": false, "fx_color": col, "motion_style": "mixamo_hurricane_kick", "vfx_element": "martial_impact",
			}
		"zxc_aegis_breaker":
			return {
				"id": "z_mp_aegis", "label": lbl + "!!", "special_mode": "mypage_zxc_aegis_breaker",
				"damage": 13.6, "windup": 0.15, "active": 0.22, "recovery": 0.28,
				"kb_horiz": 17.5, "kb_vert": 5.4, "hitstun": 1.02, "radius": 3.3,
				"mp_cost": mp_c, "gains_mp": false, "breaks_guard": true, "causes_knockdown": true,
				"otg_capable": true, "hyper_armor": true, "is_ultimate": true, "hitstop_bonus": 0.03,
				"spawns_projectile": false, "fx_color": col, "motion_style": "heavy_two_hand_overhead", "vfx_element": "martial_impact",
			}
	return {}


static func try_execute_mypage_slot(f, slot: String, with_ultimate_presentation: bool = false) -> bool:
	var mp_sid: String = f._get_active_mypage_skill_id(slot)
	if mp_sid == "":
		return false
	var mp_mv: Dictionary = f._build_mypage_skill_move(slot, mp_sid)
	if mp_mv.is_empty():
		return false
	f._special_mode = str(mp_mv.get("special_mode", ""))
	f._active_move = mp_mv
	if with_ultimate_presentation:
		f._prepare_ultimate_presentation(str(f._active_move.get("label", "필살기 발동!!")), f._active_move.get("fx_color", Color(1.0, 0.74, 0.16)) as Color)
	f._begin_attack_state()
	return true


static func prepare_ultimate_presentation(f, title: String, accent_col: Color) -> void:
	f._active_move["hyper_armor"] = true
	f._active_move["is_ultimate"] = true
	f._ultimate_chase_target = null
	f._ultimate_surge_active = false
	var near_ult = null
	if is_instance_valid(f._aim_locked_target) and not f._aim_locked_target.is_dead_or_respawning and f.global_position.distance_to(f._aim_locked_target.global_position) <= 5.2:
		near_ult = f._aim_locked_target
	if near_ult == null:
		near_ult = f._find_enemy_in_direction(f.facing_dir, 5.2, null, true)
	if is_instance_valid(near_ult) and not near_ult.is_dead_or_respawning:
		f._ultimate_chase_target = near_ult
		var to_u: Vector3 = near_ult.global_position - f.global_position
		to_u.y = 0.0
		if to_u.length_squared() > 0.002:
			f.facing_dir = to_u.normalized()
			f._update_visual_facing()
		f._ultimate_surge_active = (to_u.length() > 1.10)
	VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, f.global_position + Vector3(0.0, 0.16, 0.0), accent_col, 2.85, 0.34)
	VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, f.global_position + Vector3(0.0, 0.95, 0.0), accent_col.lightened(0.28), 2.15, 0.28)
	VfxHelper.spawn_burst(f.vfx_parent, f.global_position + Vector3(0.0, 1.05, 0.0), accent_col, 0.48, 2.25, 0.28)
	SfxHelper.play(f.vfx_parent, "special", -2.6, 0.82)
	if f.camera_rig:
		if f.camera_rig.has_method("trigger_ultimate_startup"):
			f.camera_rig.trigger_ultimate_startup(f.global_position + Vector3(0.0, 1.0, 0.0), accent_col)
		else:
			f.camera_rig.kick_fov(-9.0, 0.38)
			f.camera_rig.set_dramatic_focus(f.global_position + Vector3(0.0, 1.0, 0.0), 0.65, 0.44)
	var clean_title := title.strip_edges()
	if clean_title == "":
		clean_title = str(f._active_move.get("label", "필살기 발동!!"))
	f.ultimate_triggered.emit(f, clean_title, accent_col, f._special_mode)


static func handle_mypage_skill_active_frames(f, _windup: float, _active: float, active_progress: float) -> void:
	var dmg: float = float(f._active_move.get("damage", 6.0))
	var kbh: float = float(f._active_move.get("kb_horiz", 8.0))
	var kbv: float = float(f._active_move.get("kb_vert", 3.0))
	var stun: float = float(f._active_move.get("hitstun", 0.65))
	var rad: float = float(f._active_move.get("radius", 3.2))
	var col: Color = f._active_move.get("fx_color", Color(1.0, 0.74, 0.18)) as Color
	var lbl: String = str(f._active_move.get("label", "필살기!!"))
	var breaks_g: bool = bool(f._active_move.get("breaks_guard", false))
	var causes_kd: bool = bool(f._active_move.get("causes_knockdown", false))
	var opens_ch: bool = bool(f._active_move.get("opens_chase", false))
	var c_bounce: bool = bool(f._active_move.get("causes_bounce", false))
	var b_vy: float = float(f._active_move.get("bounce_vy", 8.4))

	if f._special_mode in ["mypage_zx_chase_rush", "mypage_zxc_tempest_burst"]:
		var total_hits: int = maxi(1, int(f._active_move.get("hits", 2)))
		var is_ult_mp: bool = (f._special_mode == "mypage_zxc_tempest_burst")
		while f._multi_hit_stage < total_hits and active_progress >= float(f._multi_hit_stage) / float(total_hits):
			var is_fin: bool = (f._multi_hit_stage == total_hits - 1)
			f._multi_hit_stage += 1
			if is_fin:
				f._attack_hit_done = true
			var sub_dmg := dmg * (0.44 if is_fin else (0.56 / float(maxi(1, total_hits - 1))))
			var hit_p: Vector3 = f.global_position + f.facing_dir * 0.95 + Vector3(0.0, 0.90, 0.0)
			VfxHelper.spawn_burst(f.vfx_parent, hit_p, col, 0.42 if is_fin else 0.24, 2.4 if is_fin else 1.4, 0.22)
			if is_fin:
				VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, f.global_position + Vector3(0.0, 0.18, 0.0) + f.facing_dir * 1.0, col, rad * 0.85, 0.26)
				VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.45, 0.0), lbl, col, 1.08 if is_ult_mp else 0.92)
			SfxHelper.play(f.vfx_parent, "hit_heavy" if is_fin else "hit_light", -4.2, 0.96 + float(f._multi_hit_stage) * 0.08)
			var landed_m := false
			if is_ult_mp:
				var prev_ul: bool = f._attack_landed_this_move
				f._perform_aoe_at(f.global_position + f.facing_dir * 0.85, rad, sub_dmg, kbh if is_fin else 1.2, kbv if is_fin else 2.2, stun if is_fin else 0.62, false, col, is_fin and breaks_g, is_fin and causes_kd, 0.0, false, 0.0, is_fin and opens_ch)
				landed_m = f._attack_landed_this_move or prev_ul
			else:
				landed_m = f._perform_melee_check(rad, sub_dmg, kbh if is_fin else 0.6, kbv if is_fin else 2.4, stun if is_fin else 0.56, false, is_fin and opens_ch, col, false, false, 0.0, false, 0.0)
			if is_ult_mp and is_fin and landed_m and f.camera_rig:
				f.camera_rig.add_shake(0.68)
				f.camera_rig.add_fov_punch(5.0)
				f.camera_rig.trigger_slowmo(0.30, 0.08)
				f.camera_rig.trigger_impact_frame(1, col, 0.075)
		return

	if f._attack_hit_done:
		return
	f._attack_hit_done = true
	f._multi_hit_stage = maxi(f._multi_hit_stage, 1)
	var center: Vector3 = f.global_position + f.facing_dir * 1.15
	match f._special_mode:
		"mypage_zc_shock_pulse":
			VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, center + Vector3(0.0, 0.95, 0.0), col, 1.85, 0.22)
			VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.30, 0.0), lbl, col, 0.88)
			SfxHelper.play(f.vfx_parent, "hit_heavy", -5.0, 1.15)
			f._perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, false, false)
		"mypage_zc_gravity_field":
			VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, center + Vector3(0.0, 0.16, 0.0), col, rad * 0.82, 0.30)
			VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.30, 0.0), lbl, col, 0.88)
			SfxHelper.play(f.vfx_parent, "guard_break", -5.5, 0.88)
			f._perform_aoe_at(center, rad, dmg, kbh, kbv, stun, false, col, false, false)
		"mypage_zc_counter_step":
			VfxHelper.spawn_burst(f.vfx_parent, center + Vector3(0.0, 0.90, 0.0), col, 0.34, 1.8, 0.20)
			VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.30, 0.0), lbl, col, 0.88)
			SfxHelper.play(f.vfx_parent, "hit_heavy", -5.0, 1.22)
			f._perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, false, false)
		"mypage_zx_rising_drive":
			VfxHelper.spawn_rising_launch_vortex(f.vfx_parent, center, col, 1.05)
			VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.38, 0.0), lbl, col, 0.94)
			SfxHelper.play(f.vfx_parent, "hit_heavy", -4.2, 1.26)
			f._perform_melee_check(rad, dmg, kbh, kbv, stun, false, opens_ch, col, false, false)
		"mypage_zx_bound_crush":
			VfxHelper.spawn_ground_slam_impact(f.vfx_parent, center, f.facing_dir, col, rad * 0.38, false)
			VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.38, 0.0), lbl, col, 0.96)
			SfxHelper.play(f.vfx_parent, "ground_bounce", -4.0, 1.02)
			f._perform_melee_check(rad, dmg, kbh, kbv, stun, false, false, col, false, false, 0.0, c_bounce, b_vy)
		"mypage_zxc_quake_homerun":
			VfxHelper.spawn_ground_slam_impact(f.vfx_parent, center, f.facing_dir, col, rad * 0.48, false)
			VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, center + Vector3(0.0, 0.18, 0.0), col, rad * 0.95, 0.30)
			VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.52, 0.0), lbl, col, 1.16)
			SfxHelper.play(f.vfx_parent, "ko", -3.0, 0.78)
			if f.camera_rig:
				f.camera_rig.add_shake(0.76)
				f.camera_rig.add_fov_punch(5.4)
			var prev_qh: bool = f._attack_landed_this_move
			f._perform_aoe_at(center, rad, dmg, kbh, kbv, stun, false, col, true, true, 0.0, false, 0.0, false)
			var q_hit: bool = f._attack_landed_this_move and not prev_qh
			if q_hit and f.camera_rig:
				f.camera_rig.trigger_slowmo(0.28, 0.09)
				f.camera_rig.trigger_impact_frame(1, col, 0.075)
		"mypage_zxc_aegis_breaker":
			VfxHelper.spawn_burst(f.vfx_parent, center + Vector3(0.0, 0.95, 0.0), col, 0.56, 3.1, 0.26)
			VfxHelper.spawn_ground_slam_impact(f.vfx_parent, center, f.facing_dir, col, rad * 0.42, false)
			VfxHelper.spawn_floating_text(f.vfx_parent, f.global_position + Vector3(0.0, 2.52, 0.0), lbl, col, 1.16)
			SfxHelper.play(f.vfx_parent, "guard_break", -3.0, 0.84)
			if f.camera_rig:
				f.camera_rig.add_shake(0.74)
				f.camera_rig.add_fov_punch(5.2)
			var prev_ah: bool = f._attack_landed_this_move
			f._perform_aoe_at(center, rad, dmg, kbh, kbv, stun, false, col, true, true, 0.0, false, 0.0, false)
			var a_hit: bool = f._attack_landed_this_move and not prev_ah
			if a_hit and f.camera_rig:
				f.camera_rig.trigger_slowmo(0.28, 0.09)
				f.camera_rig.trigger_impact_frame(1, col, 0.075)
