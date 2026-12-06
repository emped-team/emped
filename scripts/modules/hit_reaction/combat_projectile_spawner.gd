class_name CombatProjectileSpawner
extends RefCounted

## Leaf module for FighterBase ranged projectile setup, item throws, and special projectile bursts.
## Accepts `proj_cls` (CombatProjectile) dynamically from FighterBase to avoid any cyclic
## FighterBase -> CombatProjectileSpawner -> CombatProjectile -> FighterBase dependency.


static func spawn_custom_projectile(
	f,
	proj_cls,
	kind: int,
	dir: Vector3,
	speed: float,
	hit_rad: float,
	dmg: float,
	kbh: float,
	kbv: float,
	stun: float,
	breaks_g: bool = false,
	homing: float = 0.0,
	causes_kd: bool = false,
	sonic_mark_dur: float = 0.0,
	explode_rad: float = 0.0,
	vfx_style: String = "",
	proj_lifetime: float = 1.4,
	opens_ch: bool = false
) -> void:
	if f.projectiles_parent == null:
		return
	var proj = proj_cls.new()
	var spawn_pos: Vector3 = f._get_attack_emit_transform().origin + f.facing_dir * 0.16
	var fire_dir := dir
	var flat_ground_styles := ["kaido_gust", "amaterasu", "itachi_amaterasu", "lux_singularity", "lux_starlight", "magma_eruption", "akainu_magma_fist"]
	var is_flat_ground: bool = ((vfx_style in flat_ground_styles) or f._special_mode == "aim_cyber_laser") and absf(dir.y) < 0.15
	if is_flat_ground:
		var flat_fd := Vector3(dir.x, 0.0, dir.z)
		flat_fd = flat_fd.normalized() if flat_fd.length_squared() > 0.001 else f.facing_dir
		spawn_pos = f.global_position + Vector3(0.0, 0.92, 0.0) + flat_fd * 0.68
		fire_dir = flat_fd
	elif bool(f._active_move.get("awakened_skill", false)):
		var base_orig: Vector3 = f.global_position + Vector3(0.0, 0.95, 0.0) + f.facing_dir * 0.45
		if (spawn_pos - f.global_position).dot(f.facing_dir) > 1.05:
			spawn_pos = base_orig.lerp(spawn_pos, 0.30)
		if spawn_pos.y > f.global_position.y + 1.25 or spawn_pos.y < f.global_position.y + 0.55:
			spawn_pos.y = f.global_position.y + 0.95
		if str(f._active_move.get("awakened_slot", "")) != "j_x" and fire_dir.y > -0.10:
			var flat_d := Vector3(fire_dir.x, 0.0, fire_dir.z)
			if flat_d.length_squared() > 0.001:
				var aim_p: Vector3 = f.global_position + Vector3(0.0, 0.95, 0.0) + flat_d.normalized() * 3.2
				fire_dir = (aim_p - spawn_pos).normalized()
	f.projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos
	var z_lock = f._aim_locked_target if (homing > 0.0 and (f._is_aiming() or f._aim_was_active) and is_instance_valid(f._aim_locked_target) and not f._aim_locked_target.is_dead_or_respawning) else null
	var eff_acc_id: int = f.get_effective_skill_accessory_id()
	var eff_move_id := str(f._active_move.get("id", ""))
	if eff_move_id == "" and f._special_mode != "":
		eff_move_id = f._special_mode
	var eff_style := vfx_style
	if eff_style == "" and eff_acc_id >= 0:
		eff_style = proj_cls.resolve_hero_vfx_style(eff_acc_id, kind, eff_move_id, f.is_awakened)
	proj.setup({
		"kind": kind,
		"owner": f,
		"hero_acc_id": eff_acc_id,
		"move_id": eff_move_id,
		"is_awakened": f.is_awakened,
		"locked_target": z_lock,
		"velocity": fire_dir * (speed * f.PROJ_SPEED_SCALE),
		"gravity": 0.0,
		"damage": dmg,
		"kb_horiz": kbh,
		"kb_vert": kbv,
		"hitstun": stun,
		"hit_radius": hit_rad,
		"explode_radius": explode_rad,
		"is_strong_mp": false,
		"gains_mp": false,
		"breaks_guard": breaks_g,
		"causes_knockdown": causes_kd,
		"opens_chase": opens_ch,
		"sonic_mark_duration": sonic_mark_dur,
		"homing": homing if z_lock != null else 0.0,
		"hit_reaction_kind": str(f._active_move.get("hit_reaction_kind", "")),
		"vfx_style": eff_style,
		"color": f._active_move.get("fx_color", Color.WHITE),
		"lifetime": proj_lifetime,
	})


static func spawn_move_projectile(f, proj_cls) -> void:
	if f.projectiles_parent == null or f._active_move.is_empty():
		return
	var proj = proj_cls.new()
	var spawn_pos: Vector3 = f._get_attack_emit_transform().origin + f.facing_dir * 0.16
	var dir: Vector3 = f.facing_dir

	var lock_t = f._locked_proj_target
	f._locked_proj_target = null
	if is_instance_valid(lock_t) and not lock_t.is_dead_or_respawning:
		dir = ((lock_t.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
	elif (f._is_aiming() or f._aim_was_active) and is_instance_valid(f._aim_locked_target) and not f._aim_locked_target.is_dead_or_respawning:
		dir = ((f._aim_locked_target.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()

	var pk = proj_cls.ProjKind
	var kind: int = int(pk.ESPER_WAVE)
	var speed := 24.0
	var hit_rad := 1.05
	var custom_kind: int = int(f._active_move.get("proj_kind", -1))
	if f._special_mode == "cyber_slash":
		kind = int(pk.CYBER_WAVE)
		speed = 22.0
		hit_rad = 1.65
		dir = Vector3(f.facing_dir.x, 0.0, f.facing_dir.z).normalized()
	elif custom_kind >= 0:
		kind = custom_kind
		if kind == int(pk.CYBER_WAVE):
			speed = 24.0
			hit_rad = 1.50
			dir = Vector3(f.facing_dir.x, 0.0, f.facing_dir.z).normalized()
		elif kind == int(pk.SHURIKEN):
			speed = 30.0
			hit_rad = 0.95
		elif kind == int(pk.LIGHT_BOLT):
			speed = 32.0
			hit_rad = 0.95
		elif kind == int(pk.FIRE_BALL):
			speed = 25.0
			hit_rad = 1.15
		elif kind == int(pk.ICE_SPEAR):
			speed = 27.0
			hit_rad = 1.00
		elif kind == int(pk.TORNADO_MINI):
			speed = 21.0
			hit_rad = 1.35
		elif kind == int(pk.SONIC_WAVE):
			speed = 30.0
			hit_rad = 1.05
	elif f.style_id == CharacterStyleData.StyleId.SPY:
		kind = int(pk.SPY_KUNAI)
		speed = 26.0
		hit_rad = 0.85

	f.projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos
	var eff_acc_id: int = f.get_effective_skill_accessory_id()
	var eff_move_id := str(f._active_move.get("id", ""))
	if eff_move_id == "" and f._special_mode != "":
		eff_move_id = f._special_mode
	var eff_style := str(f._active_move.get("vfx_style", ""))
	if eff_style == "" and eff_acc_id >= 0:
		eff_style = proj_cls.resolve_hero_vfx_style(eff_acc_id, kind, eff_move_id, f.is_awakened)
	proj.setup({
		"kind": kind,
		"owner": f,
		"hero_acc_id": eff_acc_id,
		"move_id": eff_move_id,
		"is_awakened": f.is_awakened,
		"velocity": dir * (speed * f.PROJ_SPEED_SCALE),
		"gravity": 0.0,
		"damage": f._active_move.get("damage", 5.0),
		"kb_horiz": f._active_move.get("kb_horiz", 10.0),
		"kb_vert": f._active_move.get("kb_vert", 3.0),
		"hitstun": f._active_move.get("hitstun", 0.48),
		"hit_radius": hit_rad,
		"is_strong_mp": f._active_move.get("is_strong_mp", false),
		"gains_mp": false,
		"breaks_guard": bool(f._active_move.get("breaks_guard", false)),
		"causes_knockdown": bool(f._active_move.get("causes_knockdown", false)),
		"opens_chase": bool(f._active_move.get("opens_chase", false)),
		"hit_reaction_kind": str(f._active_move.get("hit_reaction_kind", "")),
		"vfx_style": eff_style,
		"color": f._active_move.get("fx_color", Color.WHITE),
		"lifetime": 1.4,
	})


static func release_held_item_throw(f, proj_cls) -> void:
	if f.held_item_type == -1 or f.projectiles_parent == null:
		return

	var item_type_copy: int = f.held_item_type
	f.held_item_type = -1
	f.held_item_durability = 0
	f._rebuild_held_item_visual()
	f.stats_changed.emit()

	var spawn_pos: Vector3 = f.global_position + Vector3(0.0, 1.1, 0.0) + f.facing_dir * 0.75
	var target_node = f._throw_target if ((f._is_aiming() or f._aim_was_active) and is_instance_valid(f._throw_target) and not f._throw_target.is_dead_or_respawning) else (f._aim_locked_target if ((f._is_aiming() or f._aim_was_active) and is_instance_valid(f._aim_locked_target) and not f._aim_locked_target.is_dead_or_respawning) else null)

	var proj = proj_cls.new()
	f.projectiles_parent.add_child(proj)
	proj.global_position = spawn_pos

	if item_type_copy == FieldItem.ItemType.POWER_BAT:
		var dir: Vector3 = f.facing_dir
		if is_instance_valid(target_node):
			dir = ((target_node.global_position + Vector3(0.0, 0.9, 0.0)) - spawn_pos).normalized()
		proj.setup({
			"kind": proj_cls.ProjKind.BAT_THROWN,
			"owner": f,
			"velocity": dir * (24.0 * f.PROJ_SPEED_SCALE),
			"gravity": 0.0,
			"damage": 5.8,
			"kb_horiz": 15.5,
			"kb_vert": 4.2,
			"hitstun": 0.75,
			"hit_radius": 0.95,
			"is_strong_mp": true,
			"gains_mp": false,
			"color": Color(0.6, 0.35, 0.15),
			"lifetime": 1.6,
		})
	else:
		var land_pos: Vector3 = f.global_position + f.facing_dir * 7.0
		if is_instance_valid(target_node):
			land_pos = target_node.global_position + Vector3(0.0, 0.25, 0.0)
		var g := 22.0
		var horiz_dist := Vector2(land_pos.x - spawn_pos.x, land_pos.z - spawn_pos.z).length()
		var flight_t := clampf(horiz_dist / (13.5 * f.PROJ_SPEED_SCALE), 0.20, 0.95)
		var v_xz := Vector3(land_pos.x - spawn_pos.x, 0.0, land_pos.z - spawn_pos.z) / flight_t
		var v_y := (land_pos.y - spawn_pos.y + 0.5 * g * flight_t * flight_t) / flight_t
		proj.setup({
			"kind": proj_cls.ProjKind.BOMB_THROWN,
			"owner": f,
			"velocity": Vector3(v_xz.x, v_y, v_xz.z),
			"gravity": g,
			"damage": 6.4,
			"kb_horiz": 17.5,
			"kb_vert": 6.2,
			"hitstun": 0.85,
			"hit_radius": 0.75,
			"explode_radius": 3.8,
			"is_strong_mp": true,
			"gains_mp": false,
			"color": Color(1.0, 0.4, 0.1),
			"lifetime": 2.2,
		})


static func resolve_awakened_proj_kind(proj_cls, raw_pk: int, elem_id: String) -> int:
	var pk = proj_cls.ProjKind
	if raw_pk >= 0 and raw_pk <= int(pk.TORNADO_MINI):
		return raw_pk
	match elem_id:
		"flame", "magma":
			return int(pk.FIRE_BALL)
		"ice", "ice_prism":
			return int(pk.ICE_SPEAR)
		"wind_blade":
			return int(pk.TORNADO_MINI)
		"lightning_haki":
			return int(pk.LIGHT_BOLT)
		"shadow_cyber":
			return int(pk.CYBER_WAVE)
		_:
			return int(pk.ESPER_WAVE)


static func spawn_awakened_projectile_burst(
	f,
	dmg: float,
	kbh: float,
	kbv: float,
	stun: float,
	rad: float,
	col: Color,
	elem_id: String,
	shape: String,
	slot: String,
	hit_cnt: int,
	breaks_g: bool,
	causes_kd: bool,
	is_ult: bool
) -> void:
	var raw_pcnt := int(f._active_move.get("proj_count", 0))
	var p_cnt := maxi(1, raw_pcnt if raw_pcnt > 0 else hit_cnt)
	var pk = f._resolve_awakened_proj_kind(int(f._active_move.get("proj_kind", -1)), elem_id)
	var p_spd := float(f._active_move.get("proj_speed", 0.0))
	if p_spd <= 1.0:
		p_spd = 28.0
	var p_homing := float(f._active_move.get("proj_homing", 0.0))
	if p_homing <= 0.0:
		p_homing = 4.5
	var p_spread := float(f._active_move.get("proj_spread_deg", 0.0))
	var exp_r := float(f._active_move.get("aoe_radius", rad)) if (shape == "aoe" or (p_cnt == 1 and float(f._active_move.get("aoe_radius", 0.0)) >= 3.2)) else 0.0
	var sub_d := dmg if p_cnt == 1 else maxf(dmg / float(p_cnt), dmg * 0.40)
	var base_dir: Vector3 = (f.facing_dir + Vector3(0.0, -0.40, 0.0)).normalized() if slot == "j_x" else f.facing_dir
	var span_deg := clampf(p_spread, 14.0, 48.0) if p_cnt >= 3 else clampf(p_spread, 10.0, 22.0)
	var awk_vfx_style := str(f._active_move.get("vfx_style", ""))
	for i in p_cnt:
		var frac := 0.0 if p_cnt <= 1 else (float(i) / float(p_cnt - 1) - 0.5)
		var spread_deg := frac * span_deg
		var pdir := base_dir.rotated(Vector3.UP, deg_to_rad(spread_deg))
		var hit_r := clampf(rad * 0.42, 1.05, 1.85)
		f._spawn_custom_projectile(pk, pdir, p_spd, hit_r, sub_d, kbh if p_cnt == 1 else maxf(kbh * 0.72, 10.0), kbv, stun, breaks_g, p_homing, causes_kd, 0.0, exp_r, awk_vfx_style)
	VfxHelper.spawn_burst(f.vfx_parent, f.global_position + Vector3(0.0, 1.0, 0.0) + f.facing_dir * 1.1, col, 0.60, maxf(rad, 2.8), 0.28)
	VfxHelper.spawn_shockwave_ring_exact(f.vfx_parent, f.global_position + Vector3(0.0, 0.9, 0.0) + f.facing_dir * 1.2, col, maxf(rad * 0.85, 2.4), 0.24)
	if is_ult or slot == "a_b":
		f._trigger_awakened_cam_impact(col, is_ult, 0.78 if is_ult else 0.58, 5.8 if is_ult else 4.4)
	SfxHelper.play(f.vfx_parent, "ko" if is_ult else "special", -4.5, 1.15)


static func spawn_leesin_sonic_wave(f, proj_cls) -> void:
	var wave_col := Color(0.60, 0.95, 1.0)
	var muzzle: Vector3 = f._get_attack_emit_transform("right_hand").origin + f.facing_dir * 0.16
	VfxHelper.spawn_shockwave_ring(f.vfx_parent, muzzle, wave_col, 0.25, 2.4, 0.20)
	VfxHelper.spawn_burst(f.vfx_parent, muzzle, Color(0.86, 0.98, 1.0), 0.24, 1.6, 0.16)
	SfxHelper.play(f.vfx_parent, "dash", -5.5, 1.48)
	if f.projectiles_parent != null:
		var qproj = proj_cls.new()
		f.projectiles_parent.add_child(qproj)
		qproj.global_position = muzzle
		qproj.setup({
			"kind": proj_cls.ProjKind.SONIC_WAVE,
			"owner": f,
			"hero_acc_id": f.get_effective_skill_accessory_id(),
			"move_id": str(f._active_move.get("id", "aim_leesin_q")),
			"is_awakened": f.is_awakened,
			"vfx_style": "leesin_sonic",
			"velocity": f.facing_dir * (30.0 * f.PROJ_SPEED_SCALE),
			"gravity": 0.0,
			"damage": float(f._active_move.get("damage", 4.5)),
			"kb_horiz": float(f._active_move.get("kb_horiz", 4.0)),
			"kb_vert": float(f._active_move.get("kb_vert", 1.5)),
			"hitstun": float(f._active_move.get("hitstun", 0.50)),
			"hit_radius": 1.05,
			"is_strong_mp": false,
			"gains_mp": false,
			"sonic_mark_duration": 4.0,
			"hit_reaction_kind": str(f._active_move.get("hit_reaction_kind", "light")),
			"homing": 0.0,
			"color": wave_col,
			"lifetime": 0.42,
		})


static func spawn_zed_shadow_shuriken_burst(f, proj_cls) -> void:
	for deg in [-12.0, 0.0, 12.0]:
		var d: Vector3 = f.facing_dir.rotated(Vector3.UP, deg_to_rad(deg))
		f._spawn_custom_projectile(proj_cls.ProjKind.SHURIKEN, d, 32.0, 0.72, 2.0, 8.5, 2.2, 0.52, false, 2.2, false, 0.0, 0.0, "zed_shuriken")
	# Mirror shuriken from Living Shadow position!
	if f.projectiles_parent != null:
		var sh_proj = proj_cls.new()
		f.projectiles_parent.add_child(sh_proj)
		sh_proj.global_position = f.active_zed_shadow_pos + Vector3(0.0, 1.0, 0.0) + f.active_zed_shadow_facing * 0.45
		sh_proj.setup({
			"kind": proj_cls.ProjKind.SHURIKEN,
			"owner": f,
			"hero_acc_id": f.get_effective_skill_accessory_id(),
			"move_id": "aim_zed_q_mirror",
			"is_awakened": f.is_awakened,
			"vfx_style": "zed_shuriken",
			"velocity": f.active_zed_shadow_facing * (32.0 * f.PROJ_SPEED_SCALE),
			"gravity": 0.0,
			"damage": 1.8,
			"kb_horiz": 4.5,
			"kb_vert": 1.4,
			"hitstun": 0.50,
			"hit_radius": 0.72,
			"is_strong_mp": false,
			"gains_mp": false,
			"homing": 2.0,
			"color": Color(0.92, 0.14, 0.50),
			"lifetime": 1.15,
		})
	VfxHelper.spawn_shadow_clone_rush(f.vfx_parent, f.global_position, f.active_zed_shadow_pos, Color(0.88, 0.14, 0.48))
	VfxHelper.spawn_slash_arc_exact(f.vfx_parent, f.global_position + Vector3(0.0, 1.0, 0.0) + f.facing_dir * 1.1, f.facing_dir, Color(0.92, 0.14, 0.50), 1.8, 0.20, 12.0, "shadow_cyber")
	SfxHelper.play(f.vfx_parent, "dash", -6.0, 1.55)
