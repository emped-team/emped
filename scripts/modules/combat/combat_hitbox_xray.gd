extends RefCounted

## Single Source of Truth for Combat X-Ray hitbox geometry inspection & recording.
## Strict modularization contract: NO class_name, NO mutable static var, zero cyclic reference to FighterBase.
## Every hitbox query either returns the authoritative executed shape captured during actual hit checks
## (_perform_melee_check_origin / _perform_line_pierce / _perform_aoe_at / jw_heavy_charge_homerun)
## or computes the exact combat-module geometry for the active move/special mode.

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const COMBAT_REACH_VFX := preload("res://scripts/modules/vfx/combat_reach_vfx.gd")

const TARGET_CENTER_H_DEFAULT := 0.80
const MELEE_ORIGIN_H := 0.90

const BASIC_MELEE_MODES := [
	"", "dash_attack", "agile_air_chain", "brawler_air_c", "bat_swing", "charge_break",
]

const MELEE_SPHERE_MODES := [
	# 3-Body Agile / Balanced / Heavy & Jungwon profile melee-sphere specials
	"morph_agile_kick", "morph_agile_upper", "morph_agile_slam", "morph_agile_zxc",
	"morph_bal_slam", "morph_bal_zxc", "morph_agile_air_fin", "jw_agile_air_upper",
	"morph_agile_sand_kick", "morph_agile_zx_launch", "aqua_v_launch",
	"morph_agile_charge_launch", "morph_agile_rush", "morph_bal_duck_hook",
	"morph_bal_zx_bounce", "morph_bal_kick", "morph_bal_rush", "morph_bal_upper",
	"morph_bal_charge_bounce", "jw_bal_zx_hook", "morph_heavy_hand_clap",
	"morph_heavy_dxc_lockon", "morph_heavy_rush", "air_dive",
	# MyPage skill melee-sphere specials
	"mypage_zx_chase_rush", "mypage_zc_shock_pulse", "mypage_zc_counter_step",
	"mypage_zx_rising_drive", "mypage_zx_bound_crush",
	# Legacy / awakened dash & melee specials
	"flame_rush", "cyber_phantom", "cyber_slash", "spiral_twin_vortex", "drake_cataclysm",
	"raven_crow_dash", "astra_barrage_rush", "zed_shadow_dash", "lux_prism_dash",
	"leesin_iron_rush", "elastic_jet_lance", "sasuke_lightning_dash", "magma_hound_dash",
	"ice_capsule_dash", "light_kick_beam", "law_takt_surge", "shanks_charge",
	"yasuo_gale_dash", "ronin_tempest_dash", "aim_hiraishin", "aim_leesin_q2",
	"awk_cyber_dimension", "awk_cyber_overdrive_dash", "awk_yasuo_hellfire_dash",
	"awk_leesin_dragon_rush", "awk_zed_nebula_dash", "awk_lux_prism_rush",
]

const SELF_AOE_DIVE_MODES := [
	"sasuke_chidori_dive", "ronin_fang_cleave", "elastic_titan_axe",
	"spiral_mega_drop", "drake_dragon_twister", "magma_crimson_drop",
	"ice_glacier_drop", "law_takt_air", "shanks_divine_dive",
	"raven_crow_storm", "astra_gravity_drop", "yasuo_airblade",
	"leesin_resonating_drop", "zed_shadow_drop", "lux_prismatic_drop",
	"gravity_meteor_slam",
]

const SKIP_NON_MELEE_MODES := [
	"guard_counter", "command_grab", "jw_heavy_cmd_grab", "mp_misfire",
	"aim_cyber_twin", "aim_cyber_laser", "cyber_rain", "aim_zoro_pound",
	"aim_ice_partisan", "aim_leesin_q", "aim_zed_q", "drake_demolition_gust",
	"aim_lux_e", "aim_magma_eruption", "esper_air_c",
	"awk_cyber_plasma3", "awk_cyber_meteor_rain", "awk_leesin_storm_sonic",
	"awk_zed_galaxy_shuriken",
]


static func _flat_dir(v: Vector3) -> Vector3:
	var flat := Vector3(v.x, 0.0, v.z)
	return flat.normalized() if flat.length_squared() > 0.0001 else Vector3(1.0, 0.0, 0.0)


static func _make_capsule_spec(
	f,
	reach_len: float,
	half_width: float,
	orig_fwd: float,
	orig_h: float,
	source: String,
	cast_seq: int,
	move_id: String,
	sp_mode: String
) -> Dictionary:
	var is_honest_heavy: bool = (str(f.body_morph_id) == BODY_MORPH.BODY_HEAVY)
	var reach_pad: float = 0.0 if is_honest_heavy else 0.14
	var width_pad: float = 0.0 if is_honest_heavy else 0.18
	var seg0_local: float = orig_fwd + 0.12
	var seg1_local: float = orig_fwd + maxf(0.35, reach_len - 0.10)
	var fwd_lo: float = orig_fwd - 0.10
	var fwd_max: float = orig_fwd + reach_len + reach_pad
	var eff_w: float = half_width + width_pad
	return {
		"valid": true,
		"skip": false,
		"cast_seq": cast_seq,
		"source": source,
		"kind": "capsule",
		"subkind": "swept_capsule",
		"move_id": move_id,
		"special_mode": sp_mode,
		"c_fwd": (seg0_local + seg1_local) * 0.5,
		"c_h": orig_h + MELEE_ORIGIN_H,
		"r": eff_w,
		"length": fwd_max - fwd_lo,
		"fwd_lo": fwd_lo,
		"fwd_max": fwd_max,
		"seg0_local": seg0_local,
		"seg1_local": seg1_local,
		"target_h": TARGET_CENTER_H_DEFAULT,
	}


static func _make_melee_sphere_spec(
	center_off: float,
	eff_radius: float,
	orig_fwd: float,
	orig_h: float,
	source: String,
	cast_seq: int,
	move_id: String,
	sp_mode: String
) -> Dictionary:
	var c_fwd: float = orig_fwd + center_off
	var c_h: float = orig_h + MELEE_ORIGIN_H
	return {
		"valid": true,
		"skip": false,
		"cast_seq": cast_seq,
		"source": source,
		"kind": "sphere",
		"subkind": "melee_sphere",
		"move_id": move_id,
		"special_mode": sp_mode,
		"c_fwd": c_fwd,
		"c_h": c_h,
		"r": eff_radius,
		"length": eff_radius * 2.0,
		"fwd_lo": c_fwd - eff_radius,
		"fwd_max": c_fwd + eff_radius,
		"seg0_local": c_fwd,
		"seg1_local": c_fwd,
		"target_h": TARGET_CENTER_H_DEFAULT,
	}


static func _make_aoe_sphere_spec(
	c_fwd: float,
	c_h: float,
	radius: float,
	source: String,
	cast_seq: int,
	move_id: String,
	sp_mode: String
) -> Dictionary:
	var dh: float = TARGET_CENTER_H_DEFAULT - c_h
	var horiz_r: float = sqrt(maxf(0.0, radius * radius - dh * dh))
	return {
		"valid": true,
		"skip": false,
		"cast_seq": cast_seq,
		"source": source,
		"kind": "sphere",
		"subkind": "aoe_sphere",
		"move_id": move_id,
		"special_mode": sp_mode,
		"c_fwd": c_fwd,
		"c_h": c_h,
		"r": radius,
		"length": radius * 2.0,
		"fwd_lo": c_fwd - horiz_r,
		"fwd_max": c_fwd + horiz_r,
		"seg0_local": c_fwd,
		"seg1_local": c_fwd,
		"target_h": TARGET_CENTER_H_DEFAULT,
	}


static func _make_line_spec(
	length: float,
	width: float,
	source: String,
	cast_seq: int,
	move_id: String,
	sp_mode: String
) -> Dictionary:
	return {
		"valid": true,
		"skip": false,
		"cast_seq": cast_seq,
		"source": source,
		"kind": "line",
		"subkind": "line_pierce",
		"move_id": move_id,
		"special_mode": sp_mode,
		"c_fwd": length * 0.5,
		"c_h": MELEE_ORIGIN_H,
		"r": width,
		"length": length,
		"fwd_lo": -0.30,
		"fwd_max": length,
		"seg0_local": -0.30,
		"seg1_local": length,
		"target_h": TARGET_CENTER_H_DEFAULT,
	}


static func _make_disk_spec(
	c_fwd: float,
	radius: float,
	source: String,
	cast_seq: int,
	move_id: String,
	sp_mode: String
) -> Dictionary:
	return {
		"valid": true,
		"skip": false,
		"cast_seq": cast_seq,
		"source": source,
		"kind": "disk",
		"subkind": "flat_disk",
		"move_id": move_id,
		"special_mode": sp_mode,
		"c_fwd": c_fwd,
		"c_h": MELEE_ORIGIN_H,
		"r": radius,
		"length": radius * 2.0,
		"fwd_lo": c_fwd - radius,
		"fwd_max": c_fwd + radius,
		"seg0_local": c_fwd,
		"seg1_local": c_fwd,
		"target_h": TARGET_CENTER_H_DEFAULT,
	}


static func _make_skip_spec(
	reason: String,
	cast_seq: int,
	move_id: String,
	sp_mode: String,
	r_hint: float = 0.0
) -> Dictionary:
	return {
		"valid": true,
		"skip": true,
		"skip_reason": reason,
		"cast_seq": cast_seq,
		"source": "computed",
		"kind": "skip",
		"subkind": reason,
		"move_id": move_id,
		"special_mode": sp_mode,
		"c_fwd": 0.0,
		"c_h": MELEE_ORIGIN_H,
		"r": r_hint,
		"length": r_hint * 2.0,
		"fwd_lo": 0.0,
		"fwd_max": r_hint,
		"seg0_local": 0.0,
		"seg1_local": 0.0,
		"target_h": TARGET_CENTER_H_DEFAULT,
	}


static func record_melee_check(
	f,
	origin_pos: Vector3,
	fwd_dir: Vector3,
	center_off: float,
	eff_radius: float,
	allow_360: bool,
	capsule_half_width: float,
	capsule_reach_len: float
) -> void:
	if f == null:
		return
	var cast_seq: int = int(f._attack_cast_seq)
	# Preserve primary fighter hitbox if a distant mirror/shadow helper checks later in the same cast.
	if origin_pos.distance_squared_to(f.global_position) > 0.25:
		var cur_spec: Dictionary = f._last_executed_hitbox_spec
		if bool(cur_spec.get("valid", false)) and int(cur_spec.get("cast_seq", -1)) == cast_seq:
			return
	var dir_use := _flat_dir(fwd_dir)
	var rel_orig: Vector3 = origin_pos - f.global_position
	var orig_fwd: float = rel_orig.dot(dir_use)
	var orig_h: float = rel_orig.y
	var mv_id := str(f._active_move.get("id", ""))
	var sp_mode := str(f._special_mode)
	var use_swept_capsule := (capsule_reach_len > 0.0 and capsule_half_width > 0.0 and not allow_360)
	if use_swept_capsule:
		f._last_executed_hitbox_spec = _make_capsule_spec(
			f, capsule_reach_len, capsule_half_width, orig_fwd, orig_h,
			"executed", cast_seq, mv_id, sp_mode
		)
	else:
		f._last_executed_hitbox_spec = _make_melee_sphere_spec(
			center_off, eff_radius, orig_fwd, orig_h,
			"executed", cast_seq, mv_id, sp_mode
		)


static func record_line_pierce(f, length: float, width: float) -> void:
	if f == null:
		return
	var cast_seq: int = int(f._attack_cast_seq)
	var mv_id := str(f._active_move.get("id", ""))
	var sp_mode := str(f._special_mode)
	f._last_executed_hitbox_spec = _make_line_spec(length, width, "executed", cast_seq, mv_id, sp_mode)


static func record_aoe_at(f, center: Vector3, radius: float) -> void:
	if f == null:
		return
	var cast_seq: int = int(f._attack_cast_seq)
	var dir_use := _flat_dir(f.facing_dir)
	var rel: Vector3 = center - f.global_position
	var c_fwd: float = rel.dot(dir_use)
	var c_h: float = rel.y
	var mv_id := str(f._active_move.get("id", ""))
	var sp_mode := str(f._special_mode)
	f._last_executed_hitbox_spec = _make_aoe_sphere_spec(c_fwd, c_h, radius, "executed", cast_seq, mv_id, sp_mode)


static func record_disk_at(f, center: Vector3, radius: float) -> void:
	if f == null:
		return
	var cast_seq: int = int(f._attack_cast_seq)
	var dir_use := _flat_dir(f.facing_dir)
	var rel: Vector3 = center - f.global_position
	var c_fwd: float = rel.dot(dir_use)
	var mv_id := str(f._active_move.get("id", ""))
	var sp_mode := str(f._special_mode)
	f._last_executed_hitbox_spec = _make_disk_spec(c_fwd, radius, "executed", cast_seq, mv_id, sp_mode)


static func compute_move_hitbox_spec(f, mv: Dictionary, sp_mode: String) -> Dictionary:
	if f == null:
		push_error("XRAY_NULL_FIGHTER")
		return {"valid": false, "error": "NULL_FIGHTER"}

	var cast_seq: int = int(f._attack_cast_seq)
	var mv_id := str(mv.get("id", ""))

	# 1) Authoritative executed hitbox captured directly during actual hit-check execution.
	if f._last_executed_hitbox_spec is Dictionary:
		var last_spec: Dictionary = f._last_executed_hitbox_spec
		if bool(last_spec.get("valid", false)) and int(last_spec.get("cast_seq", -1)) == cast_seq:
			var id_matches := (mv_id == "" or mv_id == str(last_spec.get("move_id", "")))
			var sm_matches := (sp_mode == str(last_spec.get("special_mode", "")))
			if id_matches and sm_matches:
				return last_spec.duplicate(true)

	# 2) Explicit non-melee / projectile / command-grab / reactive-counter skip modes.
	if sp_mode in SKIP_NON_MELEE_MODES:
		var r_hint := float(mv.get("radius", 0.0))
		if sp_mode == "jw_heavy_cmd_grab":
			r_hint += 0.35
		return _make_skip_spec("non_melee_mode:" + sp_mode, cast_seq, mv_id, sp_mode, r_hint)

	if bool(mv.get("is_projectile", false)) or (bool(mv.get("spawns_projectile", false)) and sp_mode != "" and sp_mode != "cyber_slash"):
		return _make_skip_spec("projectile_move", cast_seq, mv_id, sp_mode, float(mv.get("radius", 0.0)))

	var rad: float = float(mv.get("radius", 2.4))

	# 3) Standard basic / dash / air / bat / charge_break moves (mirrors _perform_move_basic_hit).
	if sp_mode in BASIC_MELEE_MODES:
		var gm: Dictionary = f._get_move_hitbox_metrics(mv, sp_mode)
		if str(gm.get("shape", "")) == "line" and str(mv.get("hitbox_shape", "")) == "line_stretch":
			return _make_line_spec(float(gm["length"]), float(gm["half_width"]), "computed", cast_seq, mv_id, sp_mode)
		if mv.has("melee_reach"):
			return _make_capsule_spec(
				f, float(gm["reach_len"]), float(gm["half_width"]), 0.0, 0.0,
				"computed", cast_seq, mv_id, sp_mode
			)
		var reach_mult: float = 1.0 if sp_mode == "bat_swing" else float(f.style_cfg.get("reach_mult", 1.0))
		var raw_rad: float = float(mv.get("radius", 2.1)) * reach_mult
		return _make_melee_sphere_spec(raw_rad * 0.55, raw_rad * 0.72 + 0.5, 0.0, 0.0, "computed", cast_seq, mv_id, sp_mode)

	# 4) Body-Morph / Jungwon / MyPage / Legacy melee-sphere specials (mirrors _perform_melee_check(rad, ...)).
	if sp_mode in MELEE_SPHERE_MODES:
		return _make_melee_sphere_spec(rad * 0.55, rad * 0.72 + 0.5, 0.0, 0.0, "computed", cast_seq, mv_id, sp_mode)

	# 5) Body-Morph & Jungwon AoE / Disk specials (exact mirror of _handle_body_morph_active_frames).
	if sp_mode in ["morph_bal_air_fin", "morph_bal_vxc_extend", "morph_heavy_air_fin", "morph_heavy_vxc_slam"]:
		return _make_aoe_sphere_spec(0.75, 0.0, rad, "computed", cast_seq, mv_id, sp_mode)
	if sp_mode == "morph_bal_dxc_extend":
		return _make_aoe_sphere_spec(0.65, 0.95, rad, "computed", cast_seq, mv_id, sp_mode)
	if sp_mode == "jw_bal_dash_xc_hook":
		return _make_aoe_sphere_spec(0.55, 0.95, rad + 0.75, "computed", cast_seq, mv_id, sp_mode)
	if sp_mode in ["morph_heavy_zx_pound", "morph_heavy_zxc"]:
		return _make_aoe_sphere_spec(1.25 if sp_mode == "morph_heavy_zxc" else 1.05, 0.0, rad, "computed", cast_seq, mv_id, sp_mode)
	if sp_mode in ["morph_heavy_kick", "morph_heavy_upper", "morph_heavy_slam", "morph_heavy_charge_slam"]:
		return _make_aoe_sphere_spec(1.35 if sp_mode in ["morph_heavy_slam", "morph_heavy_charge_slam"] else 1.15, 0.0, rad, "computed", cast_seq, mv_id, sp_mode)
	if sp_mode == "jw_heavy_charge_homerun":
		return _make_disk_spec(1.15, rad * 0.90, "computed", cast_seq, mv_id, sp_mode)
	if sp_mode == "esper_air_drop":
		return _make_aoe_sphere_spec(1.40, 0.0, float(mv.get("radius", 3.5)), "computed", cast_seq, mv_id, sp_mode)

	# 6) MyPage AoE specials (exact mirror of mypage_skill_executor.gd).
	if sp_mode == "mypage_zxc_tempest_burst":
		return _make_aoe_sphere_spec(0.85, 0.0, rad, "computed", cast_seq, mv_id, sp_mode)
	if sp_mode in ["mypage_zc_gravity_field", "mypage_zxc_quake_homerun", "mypage_zxc_aegis_breaker"]:
		return _make_aoe_sphere_spec(1.15, 0.0, rad, "computed", cast_seq, mv_id, sp_mode)

	# 7) Legacy self-centered dive AoE modes & COMBAT_REACH_VFX.SPECIAL_HITBOX_SPECS registry.
	if sp_mode in SELF_AOE_DIVE_MODES:
		return _make_aoe_sphere_spec(0.0, 0.0, rad, "computed", cast_seq, mv_id, sp_mode)

	if COMBAT_REACH_VFX.SPECIAL_HITBOX_SPECS.has(sp_mode):
		var gm_sp: Dictionary = f._get_move_hitbox_metrics(mv, sp_mode)
		var sp_shape := str(gm_sp.get("shape", ""))
		if sp_shape == "line":
			return _make_line_spec(float(gm_sp["length"]), float(gm_sp["half_width"]), "computed", cast_seq, mv_id, sp_mode)
		if sp_shape == "aoe":
			var c_mode := str(gm_sp.get("center_mode", "self"))
			var cf := float(gm_sp.get("aim_default", 5.0)) if c_mode == "aim" else float(gm_sp.get("center_offset", 0.0))
			return _make_aoe_sphere_spec(cf, 0.0, float(gm_sp["eff_radius"]), "computed", cast_seq, mv_id, sp_mode)
		var mr := float(gm_sp.get("raw_radius", rad))
		return _make_melee_sphere_spec(mr * 0.55, mr * 0.72 + 0.5, 0.0, 0.0, "computed", cast_seq, mv_id, sp_mode)

	# 8) Unrecognized special mode -> fail loudly! Never fabricate a silent fallback hitbox.
	push_error("XRAY_UNKNOWN_SPECIAL_MODE: %s" % sp_mode)
	return {
		"valid": false,
		"error": "UNKNOWN_SPECIAL_MODE:%s" % sp_mode,
		"special_mode": sp_mode,
	}


static func get_spec_world_center(spec: Dictionary, origin_pos: Vector3, facing_dir: Vector3) -> Vector3:
	var fd := _flat_dir(facing_dir)
	return origin_pos + fd * float(spec.get("c_fwd", 0.0)) + Vector3(0.0, float(spec.get("c_h", MELEE_ORIGIN_H)), 0.0)


static func is_point_inside_spec(spec: Dictionary, origin_pos: Vector3, facing_dir: Vector3, pt: Vector3) -> bool:
	if not bool(spec.get("valid", false)) or bool(spec.get("skip", false)):
		return false
	var kind := str(spec.get("kind", ""))
	var fd := _flat_dir(facing_dir)
	var rel := pt - origin_pos
	var fwd := rel.dot(fd)
	var flat := Vector3(rel.x, 0.0, rel.z)
	if kind == "capsule":
		if fwd < float(spec.get("fwd_lo", -0.10)) or fwd > float(spec.get("fwd_max", 0.0)):
			return false
		var t := clampf(fwd, float(spec.get("seg0_local", 0.12)), float(spec.get("seg1_local", 0.35)))
		return (flat - fd * t).length() <= float(spec.get("r", 0.0)) and absf(rel.y - float(spec.get("c_h", MELEE_ORIGIN_H))) <= 1.48
	if kind == "line":
		return fwd >= float(spec.get("fwd_lo", -0.30)) and fwd <= float(spec.get("fwd_max", 0.0)) and (flat - fd * fwd).length() <= float(spec.get("r", 0.0))
	if kind == "disk":
		var c := origin_pos + fd * float(spec.get("c_fwd", 0.0))
		return Vector2(pt.x - c.x, pt.z - c.z).length() <= float(spec.get("r", 0.0))
	if kind == "sphere":
		return pt.distance_to(get_spec_world_center(spec, origin_pos, fd)) <= float(spec.get("r", 0.0))
	return false
