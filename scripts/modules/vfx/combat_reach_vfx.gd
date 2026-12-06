extends RefCounted

## Leaf module for FighterBase attack VFX, blade trails, limb emit sockets, hitbox/VFX geometry
## metrics, and martial reach/contact VFX logic. Keeps zero cyclic reference to FighterBase.

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const REACH_CHOREO := preload("res://scripts/rig/combat_motion_choreographer.gd")

const SPECIAL_HITBOX_SPECS := {
	"flame_emperor": {"shape": "aoe", "radius": 3.9, "center_mode": "aim", "aim_default": 5.5},
	"rasenshuriken": {"shape": "aoe", "radius": 4.6, "center_mode": "aim", "aim_default": 6.0},
	"lightning_kirin": {"shape": "aoe", "radius": 3.8, "center_mode": "aim", "aim_default": 5.5},
	"magma_meteor_rain": {"shape": "aoe", "radius": 4.5, "center_mode": "aim", "aim_default": 4.8},
	"drake_demolition_gust": {"shape": "melee", "radius": 2.2},
	"ice_age": {"shape": "aoe", "radius": 4.0, "center_mode": "aim", "aim_default": 3.6},
	"light_yasakani": {"shape": "aoe", "radius": 4.2, "center_mode": "aim", "aim_default": 5.5},
	"aim_flame_storm": {"shape": "aoe", "radius": 2.9, "center_mode": "front", "front_offset": 2.5},
	"aim_zoro_tatsumaki": {"shape": "aoe", "radius": 3.4, "center_mode": "front", "front_offset": 1.4},
	"aim_shadow_clone": {"shape": "aoe", "radius": 3.0, "center_mode": "aim", "aim_default": 5.0},
	"aim_gravity_smash": {"shape": "aoe", "radius": 4.2, "center_mode": "front", "front_offset": 1.8},
	"aim_gravity_pull": {"shape": "aoe", "radius": 4.6, "center_mode": "aim", "aim_default": 4.2},
	"law_gamma_knife": {"shape": "aoe", "radius": 3.3, "center_mode": "aim", "aim_default": 4.8},
	"aim_itachi_amaterasu": {"shape": "melee", "radius": 3.2},
	"astra_planetoid": {"shape": "aoe", "radius": 4.8, "center_mode": "aim", "aim_default": 5.8},
	"aim_pain_bansho": {"shape": "aoe", "radius": 5.2, "center_mode": "aim", "aim_default": 5.5},
	"aim_pain_shinra": {"shape": "aoe", "radius": 4.8, "center_mode": "self"},
	"aim_shanks_haki": {"shape": "aoe", "radius": 3.0, "center_mode": "self"},
	"aim_leesin_e": {"shape": "aoe", "radius": 2.5, "center_mode": "self"},
	"aim_zed_e": {"shape": "aoe", "radius": 2.3, "center_mode": "self"},
	"aim_lux_e": {"shape": "melee", "radius": 3.6},
	"zed_death_mark": {"shape": "aoe", "radius": 2.8, "center_mode": "aim", "aim_default": 5.5},
	"drake_thunder_blitz": {"shape": "aoe", "radius": 3.0, "center_mode": "self"},
	"drake_flaming_dragon": {"shape": "aoe", "radius": 3.1, "center_mode": "front", "front_offset": 0.9},
	"hammer_cyclone": {"shape": "aoe", "radius": 3.1, "center_mode": "self"},
	"flame_eruption": {"shape": "aoe", "radius": 2.35, "center_mode": "front", "front_offset": 1.6},
	"flame_meteor": {"shape": "aoe", "radius": 3.8, "center_mode": "self"},
	"guard_counter": {"shape": "aoe", "radius": 2.94, "center_mode": "self"},
	"drake_inferno_breath": {"shape": "line", "length": 7.2, "width": 1.05, "awk_length": 9.6, "awk_width": 1.25},
	"spiral_beast_beam": {"shape": "line", "length": 12.5, "width": 2.05},
	"aim_shanks_slash": {"shape": "line", "length": 4.8, "width": 0.98},
	"aim_itachi_fireball": {"shape": "line", "length": 8.2, "width": 1.45},
	"raven_colossus": {"shape": "line", "length": 9.5, "width": 2.15},
	"aim_yasuo_q3": {"shape": "line", "length": 9.0, "width": 1.75},
	"aim_lux_q": {"shape": "line", "length": 9.0, "width": 1.15},
	"lux_final_spark": {"shape": "line", "length": 14.0, "width": 2.05},
	"aim_magma_meigo": {"shape": "line", "length": 8.0, "width": 1.40},
	"aim_magma_eruption": {"shape": "melee", "radius": 2.6},
	"aim_light_yata": {"shape": "line", "length": 7.6, "width": 1.15},
	"aim_fireball": {"shape": "line", "length": 7.2, "width": 1.15},
	"aim_rubber_pistol": {"shape": "line", "length": 5.4, "width": 0.72},
	"aim_rubber_bazooka": {"shape": "line", "length": 3.6, "width": 0.92},
	"leesin_dragon_kick": {"shape": "melee", "radius": 2.5},
	"rubber_gatling": {"shape": "line", "length": 3.85, "width": 0.72},
	"aim_chidori": {"shape": "melee", "radius": 2.5},
	"ronin_triple_horizon": {"shape": "melee", "radius": 3.4},
	"aim_rasengan": {"shape": "melee", "radius": 2.5},
	"aim_ice_time": {"shape": "melee", "radius": 2.5},
	"aim_light_sword": {"shape": "melee", "radius": 2.5},
	"aim_law_radio": {"shape": "melee", "radius": 1.9},
	"aim_law_shambles": {"shape": "melee", "radius": 2.1},
	"shanks_kamusari": {"shape": "melee", "radius": 2.6},
	"aim_yasuo_e": {"shape": "melee", "radius": 2.5},
	"yasuo_last_breath": {"shape": "melee", "radius": 3.6},
	"aim_hiraishin": {"shape": "melee", "radius": 2.6},
	"flame_rush": {"shape": "melee", "radius": 2.45},
	"cyber_phantom": {"shape": "melee", "radius": 2.8},
	"cyber_slash": {"shape": "melee", "radius": 2.9},
	"drake_cataclysm": {"shape": "melee", "radius": 3.4},
	"awk_cyber_orbital": {"shape": "line", "length": 10.5, "width": 1.65},
	"awk_cyber_dimension": {"shape": "melee", "radius": 4.0},
	"awk_cyber_overdrive_dash": {"shape": "melee", "radius": 3.5},
	"awk_gravity_blackhole": {"shape": "aoe", "radius": 5.8, "center_mode": "aim", "aim_default": 5.2},
	"awk_gravity_earthshatter": {"shape": "aoe", "radius": 4.4, "center_mode": "front", "front_offset": 2.0},
	"awk_gravity_meteor_impact": {"shape": "aoe", "radius": 5.4, "center_mode": "aim", "aim_default": 5.5},
	"awk_gravity_vortex_spin": {"shape": "aoe", "radius": 3.6, "center_mode": "self"},
	"awk_gravity_nebula_drop": {"shape": "aoe", "radius": 4.8, "center_mode": "self"},
	"awk_yasuo_crimson_tornado": {"shape": "line", "length": 10.8, "width": 2.00},
	"awk_yasuo_gale_twin": {"shape": "melee", "radius": 3.5},
	"awk_yasuo_nightbringer_r": {"shape": "melee", "radius": 4.0},
	"awk_yasuo_hellfire_dash": {"shape": "melee", "radius": 3.6},
	"awk_yasuo_sky_rend": {"shape": "aoe", "radius": 4.6, "center_mode": "self"},
	"awk_leesin_thunder_resonate": {"shape": "aoe", "radius": 4.4, "center_mode": "self"},
	"awk_leesin_storm_rage": {"shape": "melee", "radius": 4.2},
	"awk_leesin_dragon_rush": {"shape": "melee", "radius": 3.7},
	"awk_leesin_thunder_drop": {"shape": "aoe", "radius": 4.6, "center_mode": "self"},
	"awk_zed_shadow_cross": {"shape": "aoe", "radius": 4.2, "center_mode": "self"},
	"awk_zed_galaxy_mark": {"shape": "aoe", "radius": 4.8, "center_mode": "aim", "aim_default": 5.5},
	"awk_zed_nebula_dash": {"shape": "melee", "radius": 3.6},
	"awk_zed_cosmic_drop": {"shape": "aoe", "radius": 4.5, "center_mode": "self"},
	"awk_lux_cosmic_bind": {"shape": "line", "length": 11.0, "width": 1.45},
	"awk_lux_singularity": {"shape": "melee", "radius": 4.6},
	"awk_lux_super_spark": {"shape": "line", "length": 16.5, "width": 2.55},
	"awk_lux_prism_rush": {"shape": "melee", "radius": 3.7},
	"awk_lux_starlight_drop": {"shape": "aoe", "radius": 4.8, "center_mode": "self"},
}

const REACH_HIST_MAX := 6
const REACH_SOCKETS: PackedStringArray = ["left_hand", "right_hand", "left_foot", "right_foot", "chest"]
const REACH_MIRROR := {"left_hand": "right_hand", "right_hand": "left_hand", "left_foot": "right_foot", "right_foot": "left_foot"}

# Reach-effect kind from the style the rig REALLY plays (CombatMotionChoreographer.resolve_body_morph_attack_style,
# the same two steps as sd_character_rig), not the data label: balanced gloves C3 says axe slam but plays a hook,
# agile dash C says low sweep but plays a flying kick. Styles not listed fall back to the limb's velocity.
const REACH_STYLE_KIND := {
	"mixamo_lead_jab": "jab", "mixamo_cross_punch": "jab", "mixamo_body_jab_cross": "jab", "jab_left": "jab",
	"cross_right": "jab", "rapid_flurry": "jab", "mixamo_knee_jabs_uppercut": "jab",
	"mixamo_hook_punch": "hook", "bal_duck_hook": "hook", "mocap_accad_body_hook": "hook", "body_hook_left": "hook",
	"mixamo_mutant_punch": "hook", "mixamo_elbow_punch": "hook", "mixamo_mutant_swiping": "hook",
	"mixamo_uppercut": "rise", "uppercut_launch": "rise", "sky_kick_launch": "rise", "sky_upper_launch": "rise",
	"aqua_rising_launch": "rise",
	"mixamo_roundhouse_kick": "round", "roundhouse_kick": "round", "mixamo_mma_kick": "round",
	"mixamo_martelo_kick": "round", "mixamo_meia_lua": "round",
	"mixamo_side_kick": "piston", "mixamo_chapa_kick": "piston", "mixamo_flying_kick": "piston",
	"mixamo_drop_kick": "piston", "mixamo_bencao_kick": "piston", "knee_strike": "piston", "dash_shoulder_ram": "piston",
	"mixamo_chapa_giratoria": "spin", "mixamo_hurricane_kick": "spin", "mixamo_spinning_back_kick": "spin",
	"mixamo_armada_kick": "spin", "mocap_tkd_jump_spin_kick": "spin", "mocap_tkd_spin_combo": "spin",
	"bounce_axe_slam": "chop", "mocap_accad_axe_kick": "chop", "mixamo_heavy_slam": "chop", "overhead_slam": "chop",
	"heavy_air_slam": "chop",
	"heavy_ground_pound": "pound", "savage_ground_slam": "pound", "mocap_m2m_ground_pound": "pound",
	"low_sweep_kick": "sweep", "agile_sand_kick": "sweep",
	"heavy_hand_clap": "push",
}
# Styles whose rig strikes with a different limb than the data socket names (balanced gloves X-hold says right_hand
# but plays the same leg axe kick as bare): the reach effect starts from the limb that really strikes.
const REACH_STYLE_SOCKET := {"bounce_axe_slam": "right_foot", "mocap_accad_axe_kick": "right_foot"}
# jw_agile_air_upper: Jungwon's 2.65 m slash arc + vortex swallow the whole span (an arrival inside it never reads)
const REACH_NO_AUTO_MODES: PackedStringArray = ["bat_swing", "guard_counter", "charge_break", "jw_agile_air_upper"]
# Where Jungwon's own special effect already draws, the auto rings step aside. special_mode: [x_min, floor_x,
# drop_release, drop_rings]; x_min / floor_x = horizontal distance ahead of the attacker below which mid rings /
# floor marks are skipped; drop_release: the special owns the limb end too (and a contact inside its span draws
# nothing at all); drop_rings: no mid rings anywhere (release + arrival only).
const REACH_JW_COVER := {
	"morph_agile_sand_kick": [2.90, 2.90, true, true],   # sand fan 0.45-2.9 m
	"morph_bal_duck_hook": [2.20, 0.00, true, false],    # two dash streaks ~2.0 m + spark at 0.95 m
	"morph_heavy_hand_clap": [2.20, 3.00, true, false],  # sonic ring 0.55 -> 2.07 m
	"morph_agile_zx_launch": [2.10, 1.50, false, false], # rising ring at the feet + air lines + whip to ~2.1 m
	"morph_bal_zx_bounce": [0.00, 2.50, false, false],   # floor ring at 0.95 m, r -> 1.55
	"morph_heavy_dxc_lockon": [1.90, 2.90, true, true],  # chest-high ring 0.45 -> 1.65 m + floor ring / crater
	"morph_agile_zxc": [2.20, 2.30, false, false],       # 3 focus rings at 0.9 m + side air lines
	"morph_bal_zxc": [2.20, 2.80, true, false],          # floor ring + 2 chest rings + streak ~2.0 m
	"morph_bal_charge_bounce": [0.00, 3.60, false, false], # X-hold MAX: the red charge disc covers the floor to the victim
}
const REACH_JW_FALLBACK := [0.00, 2.10, false, false]   # any other morph_ / jw_ mode: Jungwon's fallback floor ring
const REACH_JW_NONE := [0.00, 0.00, false, false]


# --- Blade Trails & Limb Socket Emit Helpers ---

static func clear_blade_trails(f) -> void:
	f._trail_active_emitting = false
	f._trail_move_id = ""
	f._trail_has_prev_primary = false
	f._trail_has_prev_secondary = false
	f._trail_swing_vel_primary = Vector3.ZERO
	if is_instance_valid(f._blade_trail_primary):
		f._blade_trail_primary.clear_trail()
	if is_instance_valid(f._blade_trail_secondary):
		f._blade_trail_secondary.clear_trail()


static func freeze_blade_trails_on_hitstop(f) -> void:
	if is_instance_valid(f._blade_trail_primary) and f._blade_trail_primary.is_active():
		f._blade_trail_primary.tick(0.0)
	if is_instance_valid(f._blade_trail_secondary) and f._blade_trail_secondary.is_active():
		f._blade_trail_secondary.tick(0.0)


static func resolve_trail_colors(f) -> Array[Color]:
	var base_col: Color = f.accessory_cfg.get("color", f.style_cfg.get("color", Color(0.28, 0.86, 1.0)))
	var p_col := base_col.lightened(0.22)
	var s_col := base_col.lerp(Color(1.0, 0.94, 0.72), 0.32)
	if f.body_morph_id != "":
		var accent_b: Color = f.style_cfg.get("accent", s_col) as Color
		return [p_col, accent_b]
	match f.accessory_id:
		CharacterStyleData.AccessoryId.WIND_KATANA:
			p_col = Color(0.76, 0.26, 1.0) # Enma violet Conqueror Haki
			s_col = Color(0.18, 0.96, 0.56) # Kitetsu / Wado emerald slash
		CharacterStyleData.AccessoryId.CYBER_BLADE:
			if f.is_awakened:
				p_col = Color(0.24, 0.96, 1.0)
				s_col = Color(1.0, 0.86, 0.26)
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
			if f.is_awakened:
				p_col = Color(0.72, 0.36, 1.0)
				s_col = Color(1.0, 0.84, 0.28)
		CharacterStyleData.AccessoryId.LOL_YASUO:
			if f.is_awakened:
				p_col = Color(1.0, 0.28, 0.08)
				s_col = Color(1.0, 0.72, 0.20)
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			if f.is_awakened:
				p_col = Color(0.32, 0.92, 1.0)
				s_col = Color(1.0, 0.86, 0.24)
			else:
				p_col = Color(1.0, 0.74, 0.14)
				s_col = Color(1.0, 0.42, 0.08)
		CharacterStyleData.AccessoryId.LOL_ZED:
			if f.is_awakened:
				p_col = Color(0.86, 0.22, 1.0)
				s_col = Color(1.0, 0.42, 0.80)
		CharacterStyleData.AccessoryId.LOL_LUX:
			if f.is_awakened:
				p_col = Color(1.0, 0.94, 0.46)
				s_col = Color(0.88, 0.68, 1.0)
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			if f.is_awakened:
				p_col = Color(1.0, 0.68, 0.10)
				s_col = Color(1.0, 0.42, 0.06)
			else:
				p_col = Color(0.26, 0.88, 1.0)
				s_col = Color(1.0, 0.64, 0.14)
		CharacterStyleData.AccessoryId.RUBBER_FIST:
			p_col = Color(0.96, 0.16, 0.22)
			s_col = Color(1.0, 0.58, 0.18)
		CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			p_col = Color(0.98, 0.42, 0.10) if f.is_awakened else Color(0.92, 0.12, 0.16)
			s_col = Color(0.98, 0.76, 0.22)
		CharacterStyleData.AccessoryId.OP_KAIDO:
			p_col = Color(0.84, 0.22, 1.0)
			s_col = Color(1.0, 0.38, 0.22)
	return [p_col, s_col]


# Bare-handed 뚱이 reports archetype "heavy", which drew a fake 1.15m blade ribbon floating past the fist.
static func trail_arch(f) -> String:
	var arch: String = f.get_weapon_archetype()
	if arch in ["sword", "dual_sword", "heavy"] and f.body_morph_id != "" and f.body_weapon_id == BODY_MORPH.WEAPON_BARE and f.held_item_type != FieldItem.ItemType.POWER_BAT:
		return "bare_hand"
	return arch


static func get_active_limb_socket_name(f, is_secondary: bool = false) -> String:
	var arch := trail_arch(f)
	var move_id := str(f._active_move.get("id", ""))
	var sock := str(f._active_move.get("emit_socket", ""))
	var mstyle := str(f._active_move.get("motion_style", ""))

	if f.is_awakened and f.accessory_id == CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
		return "left_hand" if is_secondary else "right_hand"

	if arch in ["sword", "dual_sword", "heavy"] or (f.is_awakened and f.sd_rig != null and f.sd_rig._awakening_form in ["susanoo", "drake_hybrid"]):
		return "left_weapon_tip" if is_secondary else "weapon_tip"

	var is_kick_move: bool = (
		sock == "right_foot" or sock == "left_foot"
		or mstyle in [
			"roundhouse_kick", "air_dive_kick", "sky_kick_launch", "aqua_rising_launch",
			"bounce_axe_slam", "agile_sand_kick", "agile_spin_launch", "bal_bounce_kick",
			"bal_vxc_bounce", "agile_air_kick", "agile_rapid_kick",
		]
		or f._special_mode in ["morph_agile_sand_kick", "morph_agile_zx_launch", "morph_agile_kick", "morph_bal_zx_bounce", "morph_bal_dxc_extend", "morph_bal_vxc_extend"]
		or (arch == "fist" and move_id in SDCharacterRig.ATTACK_KICK_IDS)
		or (f.accessory_id == CharacterStyleData.AccessoryId.LOL_LEESIN and (move_id in ["c3", "c4", "c5", "x2", "d_x", "air_c", "air_x", "aim_leesin_q2", "leesin_dragon_kick", "leesin_resonating_drop"] or move_id.begins_with("awk_z_leesin") or move_id.begins_with("awk_j_z_leesin")))
	)
	if is_kick_move:
		if is_secondary:
			return "right_foot" if sock == "left_foot" else "left_foot"
		return "left_foot" if sock == "left_foot" else "right_foot"

	var primary_left := (sock == "left_hand" or mstyle == "jab_left")
	if is_secondary:
		return "right_hand" if primary_left else "left_hand"
	return "left_hand" if primary_left else "right_hand"


static func get_exact_limb_floor_pos(f, socket_override: String = "") -> Vector3:
	var floor_y: float = f.global_position.y + 0.04
	var sock: String = socket_override if socket_override != "" else f._get_active_limb_socket_name(false)
	if f.sd_rig != null and f.sd_rig.has_method("get_limb_bone_pair_world"):
		var pair: Array[Vector3] = f.sd_rig.get_limb_bone_pair_world(sock)
		if pair.size() >= 2 and pair[1].is_finite():
			var tip_xz := Vector2(pair[1].x - f.global_position.x, pair[1].z - f.global_position.z)
			if tip_xz.length() <= 1.65:
				return Vector3(pair[1].x, floor_y, pair[1].z)
	var fwd := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	return Vector3(f.global_position.x + fwd.x * 0.65, floor_y, f.global_position.z + fwd.z * 0.65)


static func sample_trail_segment(f, is_secondary: bool) -> Array[Vector3]:
	var sock: String = f._get_active_limb_socket_name(is_secondary)
	if f.sd_rig != null and f.sd_rig.has_method("get_limb_bone_pair_world"):
		var pair: Array[Vector3] = f.sd_rig.get_limb_bone_pair_world(sock)
		if pair.size() >= 2 and pair[0].is_finite() and pair[1].is_finite():
			return pair
	var fwd := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	var xf: Transform3D = f.sd_rig.get_attack_emit_transform(sock)
	return [xf.origin - fwd * 0.20, xf.origin + fwd * 0.22]


static func update_blade_trails(f, delta: float, st_attack: int) -> void:
	f._sample_reach_history(delta)
	if f._blade_trail_primary == null or f.sd_rig == null:
		return
	var move_id := str(f._active_move.get("id", ""))
	var in_swing_window := false
	if f.state == st_attack and not f.is_dead_or_respawning and not f._active_move.is_empty():
		var prog: Vector2 = f._compute_current_attack_progress()
		var phase_prog := prog.y
		if f._attack_phase == "active":
			in_swing_window = true
		elif f._attack_phase == "windup" and phase_prog >= 0.72:
			in_swing_window = true
		elif f._attack_phase == "recovery" and phase_prog <= 0.12:
			in_swing_window = true

	if in_swing_window:
		var arch: String = f._trail_arch()
		var mstyle := str(f._active_move.get("motion_style", ""))
		var is_two_hand_heavy: bool = (
			mstyle in ["heavy_two_hand_overhead", "heavy_two_hand_swing", "heavy_ground_pound", "heavy_quake_burst", "savage_ground_slam"]
			or f._special_mode in ["morph_heavy_zx_pound", "morph_heavy_zxc", "morph_heavy_vxc_slam", "morph_heavy_air_fin", "morph_heavy_hand_clap"]
		)
		var want_dual: bool = (
			arch == "dual_sword"
			or is_two_hand_heavy
			or (f.is_awakened and f.accessory_id == CharacterStyleData.AccessoryId.RASENGAN_SCROLL)
			or mstyle == "rapid_flurry"
		)
		var trail_key: String = move_id + "|" + f._special_mode
		if not f._trail_active_emitting or f._trail_move_id != trail_key:
			var cols: Array[Color] = f._resolve_trail_colors()
			var move_fx_col: Color = f._active_move.get("fx_color", cols[0]) as Color
			var pri_c := cols[0]
			var sec_c := cols[1]
			if f.body_morph_id == BODY_MORPH.BODY_AGILE:
				pri_c = Color(0.20, 0.88, 1.0).lerp(move_fx_col, 0.28)
				sec_c = Color(0.42, 0.96, 1.0)
			elif f.body_morph_id == BODY_MORPH.BODY_BALANCED:
				pri_c = Color(1.0, 0.62, 0.18).lerp(move_fx_col, 0.35)
				sec_c = Color(1.0, 0.42, 0.14)
			elif f.body_morph_id == BODY_MORPH.BODY_HEAVY:
				pri_c = Color(1.0, 0.44, 0.10).lerp(move_fx_col, 0.30)
				sec_c = Color(1.0, 0.68, 0.18)
			var ink := Color(0.05, 0.03, 0.08)
			var is_wpn := arch in ["sword", "dual_sword", "heavy"]
			var width := 0.84 if is_wpn else (1.02 if f.body_morph_id == BODY_MORPH.BODY_HEAVY else (0.92 if f.body_morph_id == BODY_MORPH.BODY_BALANCED else 0.86))
			var life := 0.25 if is_wpn else (0.24 if f.body_morph_id == BODY_MORPH.BODY_HEAVY else 0.21)
			var elem_id: String = f._resolve_move_vfx_element(f._active_move, f._special_mode)
			f._blade_trail_primary.begin_trail(pri_c, ink, width, life, elem_id)
			if want_dual and f._blade_trail_secondary != null:
				f._blade_trail_secondary.begin_trail(sec_c, ink, width * 0.96, life, elem_id)
			elif f._blade_trail_secondary != null:
				f._blade_trail_secondary.end_trail()
			f._trail_active_emitting = true
			f._trail_move_id = trail_key
			f._trail_has_prev_primary = false
			f._trail_has_prev_secondary = false
			f._trail_swing_vel_primary = Vector3.ZERO

		var safe_dt := maxf(delta, 0.008)
		var min_w := 0.36 if arch in ["sword", "dual_sword", "heavy"] else (0.30 if f.body_morph_id == BODY_MORPH.BODY_HEAVY else (0.25 if f.body_morph_id == BODY_MORPH.BODY_BALANCED else 0.22))
		var seg0: Array[Vector3] = f._sample_trail_segment(false)
		var vel0: Vector3 = ((seg0[1] - f._trail_prev_tip_primary) / safe_dt) if f._trail_has_prev_primary else Vector3.ZERO
		f._trail_prev_tip_primary = seg0[1]
		f._trail_has_prev_primary = true
		if vel0.length_squared() > 0.25:
			f._trail_swing_vel_primary = vel0
		f._blade_trail_primary.push_limb_bone_sample(seg0[0], seg0[1], vel0, min_w)
		f._blade_trail_primary.tick(delta)

		if want_dual and f._blade_trail_secondary != null:
			var seg1: Array[Vector3] = f._sample_trail_segment(true)
			var vel1: Vector3 = ((seg1[1] - f._trail_prev_tip_secondary) / safe_dt) if f._trail_has_prev_secondary else Vector3.ZERO
			f._trail_prev_tip_secondary = seg1[1]
			f._trail_has_prev_secondary = true
			f._blade_trail_secondary.push_limb_bone_sample(seg1[0], seg1[1], vel1, min_w * 0.96)
			f._blade_trail_secondary.tick(delta)
		elif f._blade_trail_secondary != null and f._blade_trail_secondary.is_active():
			f._blade_trail_secondary.tick(delta)
	else:
		if f._trail_active_emitting:
			f._trail_active_emitting = false
			f._trail_move_id = ""
			f._trail_has_prev_primary = false
			f._trail_has_prev_secondary = false
			f._blade_trail_primary.end_trail()
			if f._blade_trail_secondary != null:
				f._blade_trail_secondary.end_trail()
		if f._blade_trail_primary.is_active():
			f._blade_trail_primary.tick(delta)
		if f._blade_trail_secondary != null and f._blade_trail_secondary.is_active():
			f._blade_trail_secondary.tick(delta)


static func get_attack_emit_transform(f, socket_name: String = "") -> Transform3D:
	var sock := socket_name if socket_name != "" else str(f._active_move.get("emit_socket", ""))
	if sock == "":
		sock = "weapon_tip" if f.get_weapon_archetype() in ["sword", "dual_sword", "heavy"] else "right_hand"
	if f.sd_rig and f.sd_rig.has_method("get_attack_emit_transform"):
		var xf: Variant = f.sd_rig.call("get_attack_emit_transform", sock)
		if xf is Transform3D and (xf as Transform3D).origin.is_finite():
			return xf as Transform3D
	if f.sd_rig:
		var node_map := {
			"right_hand": "right_hand_attach",
			"left_hand": "left_hand_attach",
			"right_foot": "RightFoot",
			"left_foot": "LeftFoot",
			"weapon_tip": "WeaponTip",
			"mouth": "Mouth",
			"chest": "accessory_torso_attach",
		}
		var n_name := str(node_map.get(sock, ""))
		if n_name != "":
			var node: Node = f.sd_rig.find_child(n_name, true, false)
			if node is Node3D and (node as Node3D).is_inside_tree():
				var xf_node := (node as Node3D).global_transform
				if sock == "weapon_tip":
					var reach_w := float(f.style_cfg.get("reach_mult", 1.0)) if f.style_cfg else 1.0
					var f_w := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z).normalized() if f.facing_dir.length_squared() > 0.001 else Vector3.FORWARD
					return Transform3D(Basis.looking_at(f_w, Vector3.UP), xf_node.origin + f_w * (0.45 * reach_w))
				return xf_node
	var fwd := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z)
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP).normalized()
	var reach := float(f.style_cfg.get("reach_mult", 1.0)) if f.style_cfg else 1.0
	var vis_h: float = f.visual_root.scale.y if f.visual_root else 1.0
	var rig_h: float = (f.sd_rig.scale.y if f.sd_rig else 1.0) * vis_h
	var off := Vector3(0.0, 1.0, 0.0) + fwd * 0.42
	match sock:
		"right_hand":
			off = Vector3(0.0, 1.05 * rig_h, 0.0) + fwd * (0.45 * rig_h) + right * (0.22 * rig_h)
		"left_hand":
			off = Vector3(0.0, 1.05 * rig_h, 0.0) + fwd * (0.45 * rig_h) - right * (0.22 * rig_h)
		"right_foot":
			off = Vector3(0.0, 0.55 * rig_h, 0.0) + fwd * (0.52 * rig_h) + right * (0.16 * rig_h)
		"left_foot":
			off = Vector3(0.0, 0.55 * rig_h, 0.0) + fwd * (0.52 * rig_h) - right * (0.16 * rig_h)
		"weapon_tip":
			off = Vector3(0.0, 0.98 * rig_h, 0.0) + fwd * (0.85 * reach * rig_h)
		"mouth":
			off = Vector3(0.0, 1.42 * rig_h, 0.0) + fwd * (0.28 * rig_h)
		"chest":
			off = Vector3(0.0, 0.96 * rig_h, 0.0) + fwd * (0.30 * rig_h)
	return Transform3D(Basis.looking_at(fwd, Vector3.UP), f.global_position + off)


# --- Attack VFX, Puppet Swing FX, Awakened AoE VFX & Hitbox Metrics ---

static func spawn_puppet_attack_swing_fx(f) -> void:
	if f._puppet_swing_fx_done or f._active_move.is_empty() or not is_instance_valid(f.vfx_parent):
		return
	f._puppet_swing_fx_done = true
	var sfx_mat: String = f.resolve_sfx_material(f._active_move) if f.has_method("resolve_sfx_material") else "flesh_punch"
	var swing_heavy: bool = bool(f._active_move.get("causes_knockdown", false)) or bool(f._active_move.get("is_finisher", false)) or str(f._active_move.get("id", "")).begins_with("x")
	SfxHelper.play_whoosh(f.vfx_parent, sfx_mat, swing_heavy, int(f._hit_combo_count))
	var sp_mode := str(f._active_move.get("special_mode", ""))
	var elem_id: String = f._resolve_move_vfx_element(f._active_move, sp_mode)
	var rad := clampf(float(f._active_move.get("radius", 2.1)), 1.8, 3.2)
	var eff_rad := clampf(rad * 0.72, 1.3, 2.4)
	var fx_col: Color = f._active_move.get("fx_color", f.style_cfg.get("color", Color.CYAN)) as Color
	var is_heavy := bool(f._active_move.get("causes_knockdown", false)) or bool(f._active_move.get("is_finisher", false))
	var tilt := 12.0
	var mv_id := str(f._active_move.get("id", ""))
	if mv_id in ["x1", "x2", "charge_break"]:
		tilt = 82.0
	elif mv_id in ["c2", "d_c", "d_x"]:
		tilt = -22.0
	elif mv_id in ["air_c", "air_x", "air_c2", "air_x_slam"]:
		tilt = 48.0
	if f._is_martial_diet_basic_move(f._active_move, sp_mode):
		var waist_pos: Vector3 = f.global_position + Vector3(0.0, 0.95, 0.0)
		var sock_name := str(f._active_move.get("emit_socket", "right_hand"))
		var limb_pos: Vector3 = f._get_attack_emit_transform(sock_name).origin
		if not limb_pos.is_finite() or limb_pos.distance_to(waist_pos) > 2.2:
			limb_pos = waist_pos + f.facing_dir * 0.28
		VfxHelper.spawn_martial_limb_whip(
			f.vfx_parent,
			limb_pos,
			f.facing_dir,
			clampf(rad * 0.62, 0.95, 1.60),
			tilt,
			is_heavy
		)
		return
	VfxHelper.spawn_elemental_attack_vfx(
		f.vfx_parent,
		f.global_position + Vector3(0.0, 0.95, 0.0),
		f.facing_dir,
		elem_id,
		rad,
		eff_rad,
		fx_col,
		is_heavy,
		0.85,
		tilt,
		0.20
	)


static func resolve_move_vfx_element(f, move: Dictionary, mode_override: String = "") -> String:
	var m_tag := "%s_%s_%s" % [
		str(move.get("id", "")),
		str(move.get("acc_vfx_tag", "")),
		mode_override if mode_override != "" else str(move.get("special_mode", ""))
	]
	var elem_acc := int(move.get("source_accessory_id", f.get_effective_skill_accessory_id()))
	return VfxHelper.resolve_accessory_element(elem_acc, f.is_awakened, f.awakening_stage, m_tag)


## Single Source of Truth returning unified hitbox + VFX geometry metrics for any move.
static func get_move_hitbox_metrics(f, move: Dictionary, mode_override: String = "") -> Dictionary:
	var mode: String = mode_override if mode_override != "" else str(move.get("special_mode", f._special_mode))
	var spec: Dictionary = SPECIAL_HITBOX_SPECS.get(mode, {})
	var shape := str(spec.get("shape", "melee"))
	if spec.is_empty():
		if bool(move.get("awakened_skill", false)):
			var awk_shape := str(move.get("shape", move.get("hitbox_shape", "melee")))
			var awk_slot := str(move.get("awakened_slot", move.get("slot", "")))
			if awk_shape == "line":
				var al_len := float(move.get("line_length", move.get("length", maxf(7.5, float(move.get("radius", 3.2)) * 2.5))))
				var al_wid := float(move.get("line_width", move.get("width", maxf(1.3, float(move.get("radius", 3.2)) * 0.45))))
				if al_len <= 0.1:
					al_len = maxf(7.5, float(move.get("radius", 3.2)) * 2.5)
				if al_wid <= 0.1:
					al_wid = maxf(1.3, float(move.get("radius", 3.2)) * 0.45)
				return {
					"shape": "line",
					"raw_radius": al_wid,
					"center_offset": al_len * 0.5,
					"eff_radius": al_wid,
					"reach_len": al_len,
					"half_width": al_wid,
					"length": al_len,
					"aim_default": 0.0,
					"center_mode": "front",
				}
			elif awk_shape == "aoe":
				var aa_rad := float(move.get("aoe_radius", move.get("radius", 4.0)))
				if aa_rad <= 0.1:
					aa_rad = float(move.get("radius", 4.0))
				var aa_aim := float(move.get("aim_default", 5.0))
				var default_cm := "self" if (awk_slot == "j_x" or aa_aim <= 0.5) else ("front" if awk_slot == "a_b" else "aim")
				var aa_cm := str(move.get("center_mode", default_cm))
				var aa_off := float(move.get("front_offset", clampf(aa_aim * 0.45, 1.8, 2.4) if aa_cm == "front" else 0.0))
				return {
					"shape": "aoe",
					"raw_radius": aa_rad,
					"center_offset": aa_off,
					"eff_radius": aa_rad,
					"reach_len": aa_off + aa_rad,
					"half_width": aa_rad,
					"length": aa_rad * 2.0,
					"aim_default": aa_aim,
					"center_mode": aa_cm,
				}
		if str(move.get("hitbox_shape", "")) == "line_stretch" and move.has("melee_reach"):
			var sl_len := float(move.get("melee_reach", 3.2))
			var sl_wid := float(move.get("melee_line_width", 0.68))
			return {
				"shape": "line",
				"raw_radius": sl_wid,
				"center_offset": sl_len * 0.5,
				"eff_radius": sl_wid,
				"reach_len": sl_len,
				"half_width": sl_wid,
				"length": sl_len,
				"aim_default": 0.0,
				"center_mode": "front",
				"arc_dot": 0.35,
			}
		if move.has("melee_reach"):
			var mr := float(move.get("melee_reach", 1.90))
			var has_explicit_w := move.has("melee_width")
			var mw := float(move.get("melee_width", clampf(mr * 0.30, 0.52, 0.68)))
			var ma := float(move.get("melee_arc_dot", 0.22))
			var eff_r := mw if has_explicit_w else maxf(mw, mr * 0.38)
			var c_off := maxf(0.28, mr - eff_r)
			return {
				"shape": "melee",
				"raw_radius": mr,
				"center_offset": c_off,
				"eff_radius": eff_r,
				"reach_len": mr,
				"half_width": mw,
				"length": mr,
				"aim_default": 0.0,
				"center_mode": "front",
				"arc_dot": ma,
			}
		var reach_mult := 1.0 if mode == "bat_swing" else float(f.style_cfg.get("reach_mult", 1.0))
		var raw_rad := float(move.get("radius", 2.2)) * reach_mult
		var c_off := raw_rad * 0.55
		var eff_rad := raw_rad * 0.72 + 0.5
		return {
			"shape": "melee",
			"raw_radius": raw_rad,
			"center_offset": c_off,
			"eff_radius": eff_rad,
			"reach_len": c_off + eff_rad,
			"half_width": eff_rad,
			"length": c_off + eff_rad,
			"aim_default": 0.0,
			"center_mode": "front",
			"arc_dot": -0.20,
		}

	if shape == "line":
		var l_len := float(spec.get("awk_length" if f.is_awakened and spec.has("awk_length") else "length", 8.0))
		var l_wid := float(spec.get("awk_width" if f.is_awakened and spec.has("awk_width") else "width", 1.5))
		return {
			"shape": "line",
			"raw_radius": l_wid,
			"center_offset": l_len * 0.5,
			"eff_radius": l_wid,
			"reach_len": l_len,
			"half_width": l_wid,
			"length": l_len,
			"aim_default": 0.0,
			"center_mode": "front",
		}

	if shape == "aoe":
		var a_rad := float(spec.get("radius", float(move.get("radius", 3.5))))
		if move.has("radius") and mode in ["flame_meteor", "guard_counter", "aim_gravity_smash"]:
			a_rad = float(move.get("radius", a_rad))
		var c_mode := str(spec.get("center_mode", "self"))
		var f_off := float(spec.get("front_offset", 0.0))
		return {
			"shape": "aoe",
			"raw_radius": a_rad,
			"center_offset": f_off,
			"eff_radius": a_rad,
			"reach_len": f_off + a_rad,
			"half_width": a_rad,
			"length": a_rad * 2.0,
			"aim_default": float(spec.get("aim_default", 5.0)),
			"center_mode": c_mode,
		}

	var m_rad := float(spec.get("radius", float(move.get("radius", 2.8))))
	if mode in ["drake_cataclysm"] and move.has("radius"):
		m_rad = float(move.get("radius", m_rad))
	var mc_off := m_rad * 0.55
	var meff := m_rad * 0.72 + 0.5
	return {
		"shape": "melee",
		"raw_radius": m_rad,
		"center_offset": mc_off,
		"eff_radius": meff,
		"reach_len": mc_off + meff,
		"half_width": meff,
		"length": mc_off + meff,
		"aim_default": 0.0,
		"center_mode": "front",
	}


static func is_martial_diet_basic_move(f, mv: Dictionary, sp_mode: String) -> bool:
	if f.body_morph_id != BODY_MORPH.BODY_BALANCED and f.body_morph_id != BODY_MORPH.BODY_AGILE and f.body_morph_id != BODY_MORPH.BODY_HEAVY:
		return false
	if f.body_weapon_id != BODY_MORPH.WEAPON_BARE and f.body_weapon_id != BODY_MORPH.WEAPON_GLOVES:
		return false
	if bool(mv.get("is_special_skill", false)) or bool(mv.get("awakened_skill", false)):
		return false
	var mid := str(mv.get("id", ""))
	if mid in ["morph_bal_charge_bounce", "morph_agile_charge_launch"]:
		return false
	return sp_mode == "" or sp_mode in ["dash_attack", "brawler_air_c", "agile_air_chain", "air_dive"]


static func spawn_attack_vfx(f) -> void:
	var move_id: String = str(f._active_move.get("id", ""))
	var base_col: Color = f._active_move.get("fx_color", Color.WHITE)
	var acc_col: Color = f.accessory_cfg.get("color", base_col)
	var col: Color = base_col.lerp(acc_col, 0.55)
	var elem_id: String = f._resolve_move_vfx_element(f._active_move, f._special_mode)
	var vfx_ctrl: Node = f._get_hit_state_vfx_controller()
	var sp_req_prog := float(f._active_move.get("impact_progress", 0.0))
	if sp_req_prog <= 0.0 and vfx_ctrl and vfx_ctrl.has_method("spawn_archetype_special_vfx") and (f._special_mode.begins_with("morph_") or f._special_mode.begins_with("jw_")):
		var sp_col := Color(0.88, 0.72, 0.44) if f._special_mode == "morph_agile_sand_kick" else (Color(0.24, 0.90, 1.0) if f._special_mode == "morph_agile_zxc" else col)
		vfx_ctrl.call("spawn_archetype_special_vfx", f._special_mode, f.global_position, f.facing_dir, sp_col)
	var m: Dictionary = f._get_move_hitbox_metrics(f._active_move, f._special_mode)
	var reach_len := float(m["reach_len"])
	var eff_rad := float(m["eff_radius"])
	var center_off := float(m["center_offset"])
	var waist_pos: Vector3 = f.global_position + Vector3(0.0, 0.95, 0.0)
	var is_heavy := (
		bool(f._active_move.get("breaks_guard", false))
		or bool(f._active_move.get("causes_knockdown", false))
		or move_id in ["c4", "c5", "x1", "x2", "d_x", "air_x", "charge_break"]
	)

	var tilt := 12.0
	var dur := 0.22 if is_heavy else 0.18
	if move_id in ["x1", "x2", "charge_break"]:
		tilt = 82.0
		dur = 0.25
	elif move_id in ["c2", "d_c", "d_x"]:
		tilt = -22.0
	elif move_id in ["c3", "c4", "c_chase"]:
		tilt = 18.0
	elif move_id in ["air_c", "air_x", "x_chase", "x_chase_1", "x_chase_2"]:
		tilt = 48.0

	if f._is_martial_diet_basic_move(f._active_move, f._special_mode):
		# #10 Phase 2: Real Skeleton3D bone-tracked BladeTrail3D ribbons hug the moving limb 1:1!
		# Removed redundant floating hardcoded-offset spawn_martial_limb_whip & empty-air rising vortex.
		var diet_ms := str(f._active_move.get("motion_style", ""))
		var is_heavy_pound: bool = (diet_ms in ["heavy_ground_pound", "heavy_two_hand_overhead", "heavy_quake_burst"] or f._special_mode in ["morph_heavy_zx_pound", "morph_heavy_zxc"])
		if is_heavy:
			if not is_heavy_pound and f.is_on_floor():
				VfxHelper.spawn_foot_dust(f.vfx_parent, f.global_position + Vector3(0.0, 0.08, 0.0), Color(0.90, 0.86, 0.78))
			SfxHelper.play(f.vfx_parent, "ground_bounce" if is_heavy_pound else "dash", -7.0 if is_heavy_pound else -11.0, 0.82 if is_heavy_pound else 0.96)
		else:
			SfxHelper.play(f.vfx_parent, "dash", -14.0, 1.38 if move_id == "c2" else 1.25)
		return

	# Unified 6-element multi-layer attack VFX calibrated 1:1 to exact _perform_melee_check bounds
	VfxHelper.spawn_elemental_attack_vfx(
		f.vfx_parent,
		waist_pos,
		f.facing_dir,
		elem_id,
		reach_len,
		eff_rad,
		col,
		is_heavy,
		center_off,
		tilt,
		dur
	)

	# Bespoke character accent kept strictly inside exact reach_len!
	if f.body_morph_id == "" and not f._has_rig_body_morph() and f.accessory_id == CharacterStyleData.AccessoryId.RUBBER_FIST and move_id in ["c1", "c2", "c3", "c4", "c5", "x1", "x2", "x3", "d_c", "d_x", "charge_break"]:
		var r_limb := str(f._active_move.get("rubber_limb", "right_arm"))
		var r_sock := "right_foot" if r_limb == "right_leg" else ("left_hand" if r_limb == "left_arm" else "right_hand")
		var emit_pos: Vector3 = f._get_attack_emit_transform(r_sock).origin
		var fwd_off: float = clampf((emit_pos - f.global_position).dot(f.facing_dir), 0.0, reach_len * 0.5)
		var arm_thick := clampf(eff_rad * (0.48 if bool(f._active_move.get("gear3_inflate", false)) else 0.34), 0.24, 0.44)
		VfxHelper.spawn_rubber_arm(f.vfx_parent, emit_pos, f.facing_dir, maxf(0.9, reach_len - fwd_off), arm_thick, dur)

	# #10 Phase 2: Bone-tracked BladeTrail3D owns launch/axe arcs; ground slam locks strictly to exact limb floor spot!
	var vfx_ms := str(f._active_move.get("motion_style", ""))
	if vfx_ms == "aqua_rising_launch" or vfx_ms == "sky_upper_launch" or vfx_ms == "sky_kick_launch":
		if f.camera_rig:
			f.camera_rig.add_shake(0.32)
			f.camera_rig.add_fov_punch(2.8)
	elif vfx_ms == "savage_ground_slam":
		if f.is_on_floor():
			VfxHelper.spawn_ground_slam_impact(f.vfx_parent, f._get_exact_limb_floor_pos(), col, 1.05)
		SfxHelper.play(f.vfx_parent, "ground_bounce", -3.5, 0.76)
		if f.camera_rig:
			f.camera_rig.add_shake(0.62)
			f.camera_rig.add_fov_punch(4.0)
			f.camera_rig.trigger_impact_frame(1, col, 0.14)
	elif vfx_ms == "bounce_axe_slam":
		SfxHelper.play(f.vfx_parent, "ground_bounce", -5.0, 1.02)
		if f.camera_rig:
			f.camera_rig.add_shake(0.40)
			f.camera_rig.add_fov_punch(3.0)

	if is_heavy:
		VfxHelper.spawn_foot_dust(f.vfx_parent, f.global_position + Vector3(0.0, 0.14, 0.0), col)
		SfxHelper.play(f.vfx_parent, "dash", -11.0, 0.96)
	else:
		SfxHelper.play(f.vfx_parent, "dash", -14.0, 1.38 if move_id == "c2" else 1.25)


static func spawn_awakened_aoe_vfx(f, center: Vector3, a_rad: float, elem_id: String, col: Color, is_ult: bool, freeze_t: float) -> void:
	if freeze_t > 0.0 or elem_id == "ice":
		VfxHelper.spawn_ice_spikes(f.vfx_parent, center, 14 if is_ult else 9, a_rad, 0.58)
		VfxHelper.spawn_energy_dome(f.vfx_parent, center, a_rad * 0.92, col, 0.44)
	elif elem_id in ["flame", "magma"]:
		VfxHelper.spawn_flame_pillar(f.vfx_parent, center, 7.2 if is_ult else 5.0, a_rad * 0.92, col, 0.52)
		VfxHelper.spawn_floor_decal(f.vfx_parent, center, a_rad, "magma", 2.4 if is_ult else 1.6)
	elif elem_id == "lightning_haki":
		VfxHelper.spawn_haki_lightning(f.vfx_parent, center + Vector3(0.0, 0.9, 0.0), a_rad, 10 if is_ult else 7, 0.42)
		VfxHelper.spawn_double_shell_orb(f.vfx_parent, center + Vector3(0.0, 1.0, 0.0), a_rad * 0.85, Color.WHITE, col, 0.46)
	elif elem_id == "wind_blade":
		VfxHelper.spawn_dragon_twister(f.vfx_parent, center, a_rad * 0.62, 5.4 if is_ult else 4.0, col, 0.56)
		VfxHelper.spawn_double_shell_orb(f.vfx_parent, center + Vector3(0.0, 1.0, 0.0), a_rad * 0.72, Color.WHITE, col, 0.42)
	else:
		VfxHelper.spawn_double_shell_orb(f.vfx_parent, center + Vector3(0.0, 1.0, 0.0), a_rad, Color.WHITE, col, 0.50)
		VfxHelper.spawn_energy_dome(f.vfx_parent, center, a_rad * 0.90, col, 0.44)
	VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, center + Vector3(0.0, 0.16, 0.0), col, a_rad, 0.34 if is_ult else 0.28)


# --- Martial Auto Reach / Contact VFX System ---

static func reach_cast_key(f) -> int:
	return f._net_atk_seq if f.net_client_puppet else f._attack_cast_seq


static func is_reach_martial(f) -> bool:
	return f.body_morph_id in [BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE, BODY_MORPH.BODY_HEAVY] and f.body_weapon_id in [BODY_MORPH.WEAPON_BARE, BODY_MORPH.WEAPON_GLOVES]


static func sample_reach_history(f, delta: float, st_attack: int) -> void:
	if f.state != st_attack or f._active_move.is_empty() or not f._is_reach_martial():
		return
	if DisplayServer.get_name() == "headless":
		return
	var ns := REACH_SOCKETS.size()
	var key: int = f._reach_cast_key()
	if f._reach_hist_seq != key:
		f._reach_hist_seq = key
		f._reach_hist_pos.clear()
		f._reach_hist_time.clear()
	f._reach_hist_clock += maxf(delta, 0.0)
	var now: float = f._reach_hist_clock
	var n: int = f._reach_hist_time.size()
	if n == 0 or now - f._reach_hist_time[n - 1] >= 0.004:
		if n >= REACH_HIST_MAX:
			f._reach_hist_pos = f._reach_hist_pos.slice(ns)
			f._reach_hist_time.remove_at(0)
		f._reach_hist_time.append(now)
		f._reach_hist_pos.resize(f._reach_hist_time.size() * ns)
	var base: int = (f._reach_hist_time.size() - 1) * ns
	for s in ns:
		var p: Vector3 = f._get_attack_emit_transform(REACH_SOCKETS[s]).origin
		f._reach_hist_pos[base + s] = p if p.is_finite() else Vector3.INF


## A socket's velocity (m/s) at the check from the history (window = the last 3 samples); ZERO without history
## or on a teleport-sized jump (>= 40 m/s).
static func reach_sock_velocity(f, sock: String, cur: Vector3) -> Vector3:
	var s := REACH_SOCKETS.find(sock)
	var n: int = f._reach_hist_time.size()
	if s < 0 or f._reach_hist_seq != f._reach_cast_key() or n < 2:
		return Vector3.ZERO
	var i0 := maxi(0, n - 3)
	var dt: float = f._reach_hist_time[n - 1] - f._reach_hist_time[i0]
	var p0: Vector3 = f._reach_hist_pos[i0 * REACH_SOCKETS.size() + s]
	if dt < 0.008 or not p0.is_finite():
		return Vector3.ZERO
	var v := (cur - p0) / dt
	return v if v.is_finite() and v.length() < 40.0 else Vector3.ZERO


## Where the reach effect should aim on the victim: its real body centre. Standing victims keep the usual waist
## height; downed / OTG / airborne ones use their spine bones (a lying body's centre is ~0.25 m off the floor, the
## old fixed +0.9 m aimed the effect over it). Call BEFORE the hit snaps the victim into its reaction pose.
static func reach_victim_center(f, st_downed: int, hs_downed_otg: int) -> Vector3:
	var lying: bool = f.state == st_downed or f._down_hit_recovery or f.hit_state == hs_downed_otg
	if not lying and (f.is_on_floor() or f.net_client_puppet):
		return f.global_position + Vector3(0.0, 0.9, 0.0)
	if f.sd_rig != null and f.sd_rig.has_method("get_hit_zone_world_point"):
		var c: Vector3 = f.sd_rig.call("get_hit_zone_world_point", "body")
		if c.is_finite() and c.distance_to(f.global_position) < 2.0:
			c.y = clampf(c.y, f.global_position.y + 0.12, f.global_position.y + 1.1)
			return c
	return f.global_position + Vector3(0.0, 0.25 if lying else 0.9, 0.0)


static func spawn_reach_streak(f, origin_pos: Vector3, dir_use: Vector3, hit_target: Node, hit_center: Vector3, hit: Dictionary, st_attack: int) -> void:
	if hit_target == null or not is_instance_valid(hit_target) or not hit_center.is_finite():
		return
	if f.state != st_attack or not origin_pos.is_equal_approx(f.global_position):
		return
	# multi-hit specials space their hits >= 80 ms apart; single-hit moves draw once per cast (_draw_reach_vfx)
	if f._attack_cast_seq == f._reach_streak_seq and f._attack_elapsed - f._reach_streak_at < 0.075:
		return
	if f._draw_reach_vfx(origin_pos, dir_use, hit_target, hit_center, f._hitstop_timer, f.is_on_floor(), hit):
		f._reach_streak_at = f._attack_elapsed


static func notify_reach_hit_on_puppet(f, st_attack: int) -> void:
	if not f.net_client_puppet or not f.is_inside_tree():
		return
	var best = null
	var best_score := -1.0
	for node in f.get_tree().get_nodes_in_group("fighters"):
		if node == f or not (node is CharacterBody3D) or not is_instance_valid(node) or not node.has_method("receive_hit"):
			continue
		var atk = node
		if not atk.net_client_puppet or atk.is_dead_or_respawning:
			continue
		if atk.state != st_attack or atk._active_move.is_empty() or atk._attack_phase == "windup" or not atk._is_reach_martial() or atk.is_allied_with(f):
			continue
		var to := Vector3(f.global_position.x - atk.global_position.x, 0.0, f.global_position.z - atk.global_position.z)
		var dist := to.length()
		if dist < 1.5 or dist > 5.6:
			continue
		var facing := Vector3(atk.facing_dir.x, 0.0, atk.facing_dir.z).normalized()
		var score := facing.dot(to / dist)
		if score > 0.6 and score > best_score:
			best_score = score
			best = atk
	if best != null:
		best._spawn_reach_streak_puppet(f)


static func spawn_reach_streak_puppet(f, victim: Node) -> void:
	var now := Time.get_ticks_msec() * 0.001
	if f._reach_cast_key() == f._reach_streak_seq and now - f._reach_streak_at < 0.075:
		return
	var dir_use := Vector3(f.facing_dir.x, 0.0, f.facing_dir.z)
	if dir_use.length_squared() < 0.0001:
		return
	var grounded: bool = absf(f.velocity.y) < 1.2 and f.global_position.y < victim.global_position.y + 0.3
	if f._draw_reach_vfx(f.global_position, dir_use.normalized(), victim, victim._reach_victim_center(), 0.05, grounded):
		f._reach_streak_at = now


## The style the rig really plays for the active move (same two steps as sd_character_rig.update_pose).
static func reach_resolved_style(f, st_attack: int) -> String:
	var mid := str(f._active_move.get("id", ""))
	var arch: String = f.get_weapon_archetype()
	var rs := REACH_CHOREO.resolve_motion_style(str(f._active_move.get("motion_style", "")), mid, arch, f._resolve_rig_combo_step(), st_attack)
	return REACH_CHOREO.resolve_body_morph_attack_style(f.body_morph_id, mid, rs, arch)


## Kind of reach effect (controller REACH_KIND) for the move in hand. Order matters: modes with their own picture
## -> dives -> the played style -> the limb's velocity at the check. "" = draw nothing.
static func reach_classify(f, rs: String, sock: String, limb: Vector3, limb_vel: Vector3, fwd: Vector3, grounded: bool) -> String:
	if f._special_mode in REACH_NO_AUTO_MODES:
		return ""
	if f._special_mode == "air_dive" or (sock == "chest" and not grounded):
		return "dive"
	var k := str(REACH_STYLE_KIND.get(rs, ""))
	if k != "":
		return k
	var foot := sock.ends_with("foot")
	var sp := limb_vel.length()
	if sp >= 2.0:
		var vn := limb_vel / sp
		if vn.y > 0.5:
			return "rise"
		if vn.y < -0.5:
			return "chop"
		if absf(vn.dot(fwd.cross(Vector3.UP).normalized())) > 0.55:
			return "round" if foot else "hook"
	if not grounded and f.velocity.y < -3.5:
		return "dive"
	if foot and grounded and limb.y - f.global_position.y < 0.35:
		return "sweep"
	return "piston" if foot else "jab"


static func reach_socket_pos(f, sock: String, waist: Vector3, dir_use: Vector3) -> Vector3:
	var p: Vector3 = f._get_attack_emit_transform(sock).origin
	if not p.is_finite() or p.distance_to(waist) > 2.2:
		p = waist + dir_use * 0.28
	return p


static func draw_reach_vfx(f, origin_pos: Vector3, dir_use: Vector3, victim: Node, center: Vector3, hold: float, grounded: bool, hit: Dictionary = {}) -> bool:
	if not VfxQualityFlags.is_enabled("ENABLE_AUTO_REACH_VFX", VfxQualityFlags.ENABLE_AUTO_REACH_VFX) or not f._is_reach_martial():
		return false
	var mv: Dictionary = f._active_move
	var key: int = f._reach_cast_key()
	var hits := maxi(1, int(mv.get("hits", 1)))
	if hits <= 1 and key == f._reach_streak_seq:
		return false  # one wave per cast: a dive / air kick checks every tick until it connects
	var waist := origin_pos + Vector3(0.0, 0.95, 0.0)
	var rs: String = f._reach_resolved_style()
	# the striking limb: the move's socket (or the limb the played style really strikes with), unless its mirror is
	# clearly the limb out front: well ahead and out, or ahead and moving faster (a flying kick's folded leg vs the
	# extended one both move at the body's speed)
	var sock := str(mv.get("emit_socket", "right_hand"))
	if sock.ends_with("hand") and REACH_STYLE_SOCKET.has(rs):
		sock = str(REACH_STYLE_SOCKET[rs])
	var limb: Vector3 = f._reach_socket_pos(sock, waist, dir_use)
	var limb_vel: Vector3 = f._reach_sock_velocity(sock, limb)
	var mirror := str(REACH_MIRROR.get(sock, ""))
	if mirror != "":
		var m_pos: Vector3 = f._reach_socket_pos(mirror, waist, dir_use)
		var m_vel: Vector3 = f._reach_sock_velocity(mirror, m_pos)
		var ahead := (m_pos - limb).dot(dir_use)
		if (ahead > 0.45 and (m_pos - origin_pos).dot(dir_use) >= 0.50) or (ahead > 0.30 and m_vel.length() > maxf(3.0, 1.2 * limb_vel.length())):
			sock = mirror
			limb = m_pos
			limb_vel = m_vel
	limb.y = clampf(limb.y, origin_pos.y + 0.15, origin_pos.y + 2.0)
	var kind: String = f._reach_classify(rs, sock, limb, limb_vel, dir_use, grounded)
	if kind == "":
		return false
	# contact: the victim's body surface (~0.28 m capsule), at the height of the zone the move strikes; a lying /
	# juggled victim is aimed at where its body really is (state taken BEFORE the hit)
	var feet: Vector3 = victim.global_position
	var tstate := str(hit.get("tstate", ""))
	if tstate == "":
		tstate = "downed" if center.y < feet.y + 0.6 else "ground"
	elif tstate == "ground" and center.y < feet.y + 0.6:
		tstate = "downed"
	var zone := str(mv.get("hit_zone", ""))
	if zone == "low" and limb.y - feet.y > 0.90:
		zone = ""  # the data says sliding kick but the rig plays a high flying kick: the limb's own height wins
	var crumple := bool(mv.get("kneel_stagger", false)) or "body_crumple" in [str(mv.get("ground_reaction", "")), str(mv.get("fighter_hit_reaction", ""))]
	var flat_in := Vector3(center.x - limb.x, 0.0, center.z - limb.z)
	if flat_in.dot(dir_use) < 1.20:
		return false  # the limb is already at the victim: nothing crossed a gap
	var d_flat := flat_in.normalized()
	var surf := Vector3(center.x, 0.0, center.z) - d_flat * 0.28
	# early check (the limb not out yet, e.g. a spin kick's foot still behind): the wave starts at the hip and its
	# height says nothing about where the strike lands
	var limb_fwd := (limb - origin_pos).dot(dir_use)
	var early := limb_fwd < 0.50 and not kind in ["sweep", "pound", "dive", "push"]
	# the struck zone is a height BAND the limb's own height is kept inside (the wave arrives along the limb line)
	var band := Vector2(0.55, 1.15)
	match zone:
		"head":
			band = Vector2(1.05, 1.28)
		"body":
			band = Vector2(0.80, 1.05)
		"low":
			band = Vector2(0.30, 0.60)
		"launcher":
			band = Vector2(0.60, 0.88)  # under the chest: Jungwon's launch rings keep the body
		"slam":
			band = Vector2(0.95, 1.30)
	var ty := clampf(limb.y, feet.y + band.x, feet.y + band.y)
	if early:
		ty = feet.y + (band.x + band.y) * 0.5
	elif not kind in ["chop", "dive"]:
		ty = clampf(ty, limb.y - 0.45, limb.y + 0.45)  # the zone bends the line, it never snaps it
	if crumple:
		ty -= 0.08
	var standing := tstate == "ground"
	if standing and kind == "rise":
		ty = clampf(feet.y + maxf(band.y, 0.80), limb.y, limb.y + 0.80)  # a launch lands at the belly, not the knee the foot starts from
	elif standing and kind in ["chop", "dive"]:
		ty = clampf(ty, feet.y + 0.95, feet.y + 1.15)  # dropped onto the shoulder line, not over the head the raised limb points at
	if tstate == "downed" or tstate == "juggle":
		ty = center.y
	if kind == "sweep":
		ty = feet.y + 0.12
	elif standing:
		ty = clampf(ty, feet.y + 0.25, center.y + 0.50)
	ty = minf(ty, feet.y + 1.45)
	var tip := Vector3(surf.x, ty, surf.z)
	var path_from := (waist.lerp(limb, 0.5) + dir_use * 0.20) if early else limb
	# Jungwon's own special effect keeps its span; so does the basic-move limb whip while it is still on screen
	var cover: Array = REACH_JW_COVER.get(f._special_mode, REACH_JW_FALLBACK if (f._special_mode.begins_with("morph_") or f._special_mode.begins_with("jw_")) else REACH_JW_NONE)
	var x_min := float(cover[0])
	var whip: bool = f._reach_whip_seq == key and f._attack_elapsed - f._reach_whip_at < f._reach_whip_dur
	if whip:
		x_min = maxf(x_min, f._reach_whip_end + 0.05)
	# a contact inside Jungwon's own special / the whip draws nothing: that effect already draws the hit there
	var tip_fwd := (tip - origin_pos).dot(dir_use)
	if float(cover[0]) > 0.0 and tip_fwd < float(cover[0]) - 0.20:
		return false
	if whip and tip_fwd - 0.26 < f._reach_whip_end + 0.15:
		return false
	var body_r := 0.40
	if f.collision_shape and f.collision_shape.shape is CapsuleShape3D:
		body_r = (f.collision_shape.shape as CapsuleShape3D).radius
	var vfx_ctrl: Node = f._get_hit_state_vfx_controller()
	if vfx_ctrl == null:
		return false
	var idx: int = f._multi_hit_stage - 1 if (hits > 1 and f._multi_hit_stage > 0) else (f._reach_hit_index + 1 if key == f._reach_streak_seq else 0)
	f._reach_hit_index = idx
	f._reach_streak_seq = key
	var last := idx >= hits - 1
	var kb_h := float(hit.get("kb_h", mv.get("kb_horiz", 0.0)))
	var kb_v := float(hit.get("kb_v", mv.get("kb_vert", 0.0)))
	var launch := kb_v >= 8.0 or zone == "launcher"
	var wu := float(mv.get("windup", 0.12))
	var mid := str(mv.get("id", ""))
	var beat := 0
	if mid.length() == 2 and (mid[0] == "c" or mid[0] == "x") and mid[1].is_valid_int():
		beat = clampi(int(mid[1]) - 1, 0, 2)
	var col := HitStateVfxController.COL_REACH_AGILE if f.body_morph_id == BODY_MORPH.BODY_AGILE else (HitStateVfxController.COL_REACH_HEAVY if f.body_morph_id == BODY_MORPH.BODY_HEAVY else HitStateVfxController.COL_REACH_BALANCED)
	var body := "agile" if f.body_morph_id == BODY_MORPH.BODY_AGILE else ("heavy" if f.body_morph_id == BODY_MORPH.BODY_HEAVY else "balanced")
	var air := not grounded
	vfx_ctrl.call("play_reach_vfx", path_from, tip, kind == "sweep", col, key, {
		"kind": kind, "body": body, "gloves": f.body_weapon_id == BODY_MORPH.WEAPON_GLOVES,
		"side": 1 if sock.begins_with("right") else (-1 if sock.begins_with("left") else 0), "hand": sock.ends_with("hand"),  # chest (belly press / shoulder ram) is neither
		"hit_index": idx, "hits": hits, "last": last,
		"floor_y": minf(origin_pos.y, feet.y), "root": origin_pos, "fwd": dir_use, "feet": feet,
		"swing": limb_vel, "body_vel": f.velocity, "hold": hold, "motion": rs, "tstate": tstate,
		"early": early, "air": air, "falling": air and f.velocity.y < -3.0,
		# a real rush only: combo step-ins (agile C3 / sky kicks, 6-7.4 m/s) are not dashes
		"dash": f._special_mode == "dash_attack" or mv.has("dash_lunge_dist") or float(mv.get("step_in_impulse", 0.0)) >= 10.0,
		"strong": bool(hit.get("strong", false)) or bool(mv.get("is_strong_mp", false)) or bool(mv.get("hyper_armor", false)),
		"finisher": last and (bool(mv.get("chain_finisher", false)) or bool(hit.get("knockdown", mv.get("causes_knockdown", false))) or hits > 1),
		"guard_break": last and (bool(hit.get("breaks_guard", false)) or bool(mv.get("breaks_guard", false))),
		"bounce": bool(hit.get("bounce", mv.get("causes_bounce", false))),
		"echo": bool(mv.get("jw_mp_second_bounce", false)),
		"crumple": crumple, "launch": launch, "charged": f._special_mode.contains("charge"),
		"spike": kb_v <= -4.0 or zone == "slam",
		"push": kb_h >= 8.0 and not launch,
		"corkscrew": float(mv.get("self_lift_vy", 0.0)) > 0.0,
		"rhythm": -1 if wu <= 0.09 else (1 if wu >= 0.20 else 0),
		"elem": str(mv.get("vfx_element", "")), "fx_color": mv.get("fx_color", col),
		"sand": rs == "agile_sand_kick", "beat": beat, "move_hash": hash(mid + rs), "damage": float(mv.get("damage", 4.0)),
		"kb_h": kb_h, "kb_v": kb_v,
		"cover_x": x_min, "cover_x_jw": float(cover[0]), "floor_x": float(cover[1]), "whip": whip,
		"drop_release": bool(cover[2]) or whip, "drop_rings": bool(cover[3]), "body_r": body_r,
	})
	return true
