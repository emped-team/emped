class_name AwakeningMovesNaruto
extends RefCounted

## Naruto-series Awakening Special Moves (Wave 7D).
## Provides awakened overrides for the 5 GetAmped special slots:
##   a_s (Z+C), a_b (Z+X), a_x (Z+XC), d_x (D+XC), j_x (V+XC)
## Targets:
##   3  (LIGHTNING_CLAW)  : 우치하 사스케 — 주인 2단계 / 뇌신 각성
##   6  (RASENGAN_SCROLL) : 우즈마키 나루토 — 구미 차크라 모드 각성
##   12 (NARUTO_ITACHI)   : 우치하 이타치 — 완성체 스사노오 각성
##   13 (NARUTO_PAIN)     : 페인 천도 — 윤회안 육도 각성
## Pure data module (zero circular preloads of CharacterStyleData or CombatProjectile).

const SUPPORTED_IDS: Array[int] = [3, 6, 12, 13]

const PROJ_ESPER_WAVE := 0
const PROJ_CYBER_WAVE := 2
const PROJ_FIRE_BALL := 6
const PROJ_SHURIKEN := 7
const PROJ_LIGHT_BOLT := 8
const PROJ_TORNADO_MINI := 10

const SLOT_COMMANDS := {
	"a_s": "Z+C",
	"a_b": "Z+X",
	"a_x": "Z+XC",
	"d_x": "D+XC",
	"j_x": "V+XC",
}

static var _cache: Dictionary = {}


static func get_supported_ids() -> Array[int]:
	return SUPPORTED_IDS.duplicate()


static func get_awakened_moves(acc_id: int) -> Dictionary:
	_ensure_cache()
	if not _cache.has(acc_id):
		return {}
	return (_cache[acc_id] as Dictionary).duplicate(true)


static func _ensure_cache() -> void:
	if not _cache.is_empty():
		return
	_cache = {
		6: _build_naruto_moves(),
		3: _build_sasuke_moves(),
		12: _build_itachi_moves(),
		13: _build_pain_moves(),
	}


static func _make_weights(hits: int, tail_heavy: bool = true) -> Array[float]:
	var n := maxi(1, hits)
	var out: Array[float] = []
	if n == 1:
		out.append(1.0)
		return out
	if tail_heavy:
		var fin_w := 0.60 if n == 2 else (0.46 if n == 3 else clampf(0.34 + 0.04 * float(4 - mini(n, 4)), 0.28, 0.42))
		var tick_w := (1.0 - fin_w) / float(n - 1)
		var accum := 0.0
		for _i in n - 1:
			var w := snappedf(tick_w, 0.001)
			out.append(w)
			accum += w
		out.append(maxf(0.05, 1.0 - accum))
		return out
	var eq_w := snappedf(1.0 / float(n), 0.001)
	var sum_w := 0.0
	for _i in n - 1:
		out.append(eq_w)
		sum_w += eq_w
	out.append(maxf(0.05, 1.0 - sum_w))
	return out


static func _make_awk_move(
	id: String,
	label: String,
	slot: String,
	special_mode: String,
	damage: float,
	windup: float,
	active: float,
	recovery: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	radius: float,
	fx_color: Color,
	opts: Dictionary = {}
) -> Dictionary:
	var is_ax := (slot == "a_x")
	var hits := maxi(1, int(opts.get("hits", 1)))
	var tail_heavy := bool(opts.get("tail_heavy", true))
	var shape := str(opts.get("shape", "melee"))
	var has_proj := bool(opts.get("spawns_projectile", false))
	var fx_sec: Color = opts.get("fx_color_secondary", fx_color.lightened(0.28))
	return {
		"id": id,
		"label": label,
		"slot": slot,
		"command": str(SLOT_COMMANDS.get(slot, "Z+XC")),
		"special_mode": special_mode,
		"awakened_skill": true,
		"awakened_stage_min": 1,
		"damage": damage,
		"mp_cost": float(opts.get("mp_cost", 30.0 if is_ax else (20.0 if slot != "a_s" else 12.0))),
		"windup": windup,
		"active": active,
		"recovery": recovery,
		"kb_horiz": kb_horiz,
		"kb_vert": kb_vert,
		"hitstun": hitstun,
		"radius": radius,
		"is_strong_mp": false,
		"gains_mp": false,
		"opens_chase": bool(opts.get("opens_chase", false)),
		"spawns_projectile": has_proj,
		"proj_kind": int(opts.get("proj_kind", -1)),
		"vfx_style": str(opts.get("vfx_style", "")),
		"proj_count": int(opts.get("proj_count", hits if has_proj else 0)),
		"proj_spread_deg": float(opts.get("proj_spread_deg", 0.0)),
		"proj_speed": float(opts.get("proj_speed", 0.0)),
		"proj_homing": float(opts.get("proj_homing", 0.0)),
		"fx_color": fx_color,
		"fx_color_secondary": fx_sec,
		"hits": hits,
		"hit_weights": _make_weights(hits, tail_heavy),
		"breaks_guard": bool(opts.get("breaks_guard", is_ax)),
		"causes_knockdown": bool(opts.get("causes_knockdown", slot != "a_s" or is_ax)),
		"hyper_armor": bool(opts.get("hyper_armor", is_ax)),
		"super_armor": bool(opts.get("super_armor", opts.get("hyper_armor", is_ax))),
		"causes_bounce": bool(opts.get("causes_bounce", false)),
		"bounce_vy": float(opts.get("bounce_vy", 8.4)),
		"hitstop_bonus": float(opts.get("hitstop_bonus", 0.036 if is_ax else (0.024 if slot != "a_s" else 0.016))),
		"shape": shape,
		"hitbox_shape": shape,
		"line_length": float(opts.get("line_length", 0.0)),
		"line_width": float(opts.get("line_width", 0.0)),
		"aoe_radius": float(opts.get("aoe_radius", radius)),
		"aim_default": float(opts.get("aim_default", 5.5)),
		"dash_speed": float(opts.get("dash_speed", 0.0)),
		"passthrough": bool(opts.get("passthrough", false)),
		"telegraph": bool(opts.get("telegraph", is_ax)),
		"vfx_element": str(opts.get("vfx_element", "flame")),
		"acc_vfx_tag": str(opts.get("acc_vfx_tag", special_mode)),
		"motion_style": str(opts.get("motion_style", "beam_cast")),
		"emit_socket": str(opts.get("emit_socket", "right_hand")),
		"step_in_impulse": float(opts.get("step_in_impulse", 6.0)),
		"hit_reaction_kind": str(opts.get("hit_reaction_kind", "knockback" if slot != "a_s" else "heavy")),
	}


static func _build_naruto_moves() -> Dictionary:
	# 6: RASENGAN_SCROLL (나루토 — 구미 차크라 모드 각성)
	var col_kurama := Color(1.0, 0.48, 0.08)
	var col_bijuudama := Color(0.95, 0.24, 0.06)
	var col_wind := Color(0.42, 0.92, 1.0)
	return {
		"a_s": _make_awk_move(
			"awk_a_s_naruto_bijuudama",
			"[각성] 미니 미수탄 연사",
			"a_s",
			"awk_naruto_mini_bijuudama",
			7.4, 0.080, 0.22, 0.21, 12.5, 4.0, 0.66, 2.6, col_bijuudama,
			{
				"fx_color_secondary": Color(1.0, 0.82, 0.24),
				"spawns_projectile": true, "proj_kind": PROJ_FIRE_BALL, "vfx_style": "spiral_beast", "hits": 3, "tail_heavy": false,
				"proj_count": 3, "proj_spread_deg": 11.0, "proj_speed": 31.0, "proj_homing": 4.0,
				"opens_chase": true, "breaks_guard": false, "causes_knockdown": false,
				"shape": "projectile", "vfx_element": "flame", "acc_vfx_tag": "kurama_flame_bijuudama",
				"motion_style": "beam_cast", "emit_socket": "mouth",
				"step_in_impulse": 0.0, "hit_reaction_kind": "heavy", "mp_cost": 12.0,
			}
		),
		"a_b": _make_awk_move(
			"awk_a_b_naruto_tail_sweep",
			"[각성] 구미 차크라 꼬리 휩쓸기",
			"a_b",
			"awk_naruto_tail_sweep",
			11.8, 0.095, 0.26, 0.25, 17.5, 5.8, 0.90, 3.8, col_kurama,
			{
				"fx_color_secondary": Color(1.0, 0.86, 0.28),
				"hits": 2, "breaks_guard": false, "causes_knockdown": true,
				"shape": "melee", "vfx_element": "flame", "acc_vfx_tag": "kurama_flame_tails",
				"motion_style": "spin_slash_360", "emit_socket": "chest",
				"step_in_impulse": 8.0, "hit_reaction_kind": "knockback", "mp_cost": 20.0,
			}
		),
		"a_x": _make_awk_move(
			"awk_z_naruto_bijuu_rasengan",
			"[각성] 초대옥 미수옥 나선환!!",
			"a_x",
			"awk_naruto_bijuu_rasengan",
			22.5, 0.145, 0.28, 0.32, 22.0, 8.6, 1.08, 5.0, col_bijuudama,
			{
				"fx_color_secondary": Color(1.0, 0.78, 0.22),
				"spawns_projectile": true, "proj_kind": PROJ_FIRE_BALL, "vfx_style": "spiral_beast", "hits": 1,
				"proj_count": 1, "proj_speed": 26.0, "proj_homing": 3.5, "aoe_radius": 5.0,
				"breaks_guard": true, "hyper_armor": true, "super_armor": true,
				"causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.4,
				"shape": "projectile", "vfx_element": "flame", "acc_vfx_tag": "kurama_flame_bijuu",
				"motion_style": "beam_cast", "emit_socket": "right_hand",
				"step_in_impulse": 0.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 30.0,
			}
		),
		"d_x": _make_awk_move(
			"awk_d_z_naruto_flash",
			"[각성] 구미 황금 섬광 돌진",
			"d_x",
			"awk_naruto_golden_flash",
			11.2, 0.068, 0.22, 0.25, 19.0, 6.4, 0.94, 3.5, Color(1.0, 0.72, 0.18),
			{
				"fx_color_secondary": Color(1.0, 0.94, 0.64),
				"breaks_guard": true, "causes_knockdown": true,
				"dash_speed": 24.0, "passthrough": true,
				"shape": "melee", "vfx_element": "flame", "acc_vfx_tag": "kurama_flame_flash",
				"motion_style": "dash_shoulder_ram", "emit_socket": "right_hand",
				"step_in_impulse": 22.0, "hit_reaction_kind": "knockback", "mp_cost": 24.0,
			}
		),
		"j_x": _make_awk_move(
			"awk_j_z_naruto_rasenshuriken",
			"[각성] 공중 선법·나선수리검",
			"j_x",
			"awk_naruto_air_rasenshuriken",
			11.4, 0.088, 0.58, 0.30, 18.5, 7.2, 0.94, 4.6, col_wind,
			{
				"fx_color_secondary": Color(1.0, 0.78, 0.24),
				"spawns_projectile": true, "proj_kind": PROJ_SHURIKEN, "vfx_style": "spiral_shuriken", "hits": 1,
				"proj_count": 1, "proj_speed": 25.0, "proj_homing": 4.0, "aoe_radius": 4.6,
				"breaks_guard": true, "causes_knockdown": true,
				"causes_bounce": true, "bounce_vy": 8.4,
				"shape": "aoe", "vfx_element": "wind_blade", "acc_vfx_tag": "kurama_wind_rasenshuriken",
				"motion_style": "kunai_throw", "emit_socket": "right_hand",
				"step_in_impulse": 4.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 24.0,
			}
		),
	}


static func _build_sasuke_moves() -> Dictionary:
	# 3: LIGHTNING_CLAW (사스케 — 주인2/뇌신 각성)
	var col_curse := Color(0.58, 0.30, 1.0)
	var col_chidori := Color(0.32, 0.84, 1.0)
	var col_amaterasu := Color(0.92, 0.16, 0.34)
	return {
		"a_s": _make_awk_move(
			"awk_a_s_sasuke_senbon",
			"[각성] 치도리 천본 연사",
			"a_s",
			"awk_sasuke_chidori_senbon",
			7.2, 0.070, 0.20, 0.20, 10.5, 3.4, 0.62, 2.5, col_chidori,
			{
				"fx_color_secondary": Color(0.86, 0.98, 1.0),
				"spawns_projectile": true, "proj_kind": PROJ_LIGHT_BOLT, "vfx_style": "sasuke_chidori", "hits": 5, "tail_heavy": false,
				"proj_count": 5, "proj_spread_deg": 18.0, "proj_speed": 34.0, "proj_homing": 4.5,
				"opens_chase": true, "breaks_guard": false, "causes_knockdown": false,
				"shape": "projectile", "vfx_element": "lightning_haki", "acc_vfx_tag": "curse_chidori_lightning",
				"motion_style": "kunai_throw", "emit_socket": "right_hand",
				"step_in_impulse": 1.5, "hit_reaction_kind": "light", "mp_cost": 14.0,
			}
		),
		"a_b": _make_awk_move(
			"awk_a_b_sasuke_kagutsuchi",
			"[각성] 흑염·카구츠치 뇌전참",
			"a_b",
			"awk_sasuke_kagutsuchi_slash",
			11.6, 0.082, 0.24, 0.24, 18.0, 5.6, 0.92, 3.4, col_curse,
			{
				"fx_color_secondary": col_amaterasu,
				"hits": 3, "breaks_guard": true, "causes_knockdown": true,
				"dash_speed": 23.0, "passthrough": true,
				"shape": "melee", "vfx_element": "lightning_haki", "acc_vfx_tag": "kagutsuchi_lightning",
				"motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip",
				"step_in_impulse": 22.0, "hit_reaction_kind": "knockback", "mp_cost": 20.0,
			}
		),
		"a_x": _make_awk_move(
			"awk_z_sasuke_kirin",
			"[각성] 뇌둔·기린 낙뢰!!",
			"a_x",
			"awk_sasuke_kirin_thunder",
			21.8, 0.135, 0.24, 0.30, 19.5, 8.8, 1.06, 4.6, col_chidori,
			{
				"fx_color_secondary": Color(0.92, 0.98, 1.0),
				"aoe_radius": 4.6, "aim_default": 5.5,
				"breaks_guard": true, "hyper_armor": true, "super_armor": true,
				"causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.2,
				"shape": "aoe", "vfx_element": "lightning_haki", "acc_vfx_tag": "kirin_lightning",
				"motion_style": "beam_cast", "emit_socket": "right_hand",
				"step_in_impulse": 0.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 28.0,
			}
		),
		"d_x": _make_awk_move(
			"awk_d_z_sasuke_nagashi",
			"[각성] 치도리 류 광속 베기",
			"d_x",
			"awk_sasuke_chidori_stream",
			11.0, 0.065, 0.20, 0.24, 18.0, 5.8, 0.90, 3.4, col_chidori,
			{
				"fx_color_secondary": col_curse,
				"breaks_guard": true, "causes_knockdown": true,
				"dash_speed": 25.0, "passthrough": true,
				"shape": "melee", "vfx_element": "lightning_haki", "acc_vfx_tag": "chidori_lightning_dash",
				"motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip",
				"step_in_impulse": 24.0, "hit_reaction_kind": "knockback", "mp_cost": 23.0,
			}
		),
		"j_x": _make_awk_move(
			"awk_j_z_sasuke_amaterasu_drop",
			"[각성] 공중 흑염 아마테라스 강하",
			"j_x",
			"awk_sasuke_amaterasu_drop",
			11.0, 0.088, 0.60, 0.30, 17.5, 6.8, 0.94, 4.4, col_amaterasu,
			{
				"fx_color_secondary": col_curse,
				"aoe_radius": 4.4,
				"breaks_guard": true, "causes_knockdown": true,
				"causes_bounce": true, "bounce_vy": 8.2,
				"shape": "aoe", "vfx_element": "shadow_cyber", "acc_vfx_tag": "curse_amaterasu_shadow",
				"motion_style": "air_dive_kick", "emit_socket": "right_hand",
				"step_in_impulse": 5.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 23.0,
			}
		),
	}


static func _build_itachi_moves() -> Dictionary:
	# 12: NARUTO_ITACHI (이타치 — 완성체 스사노오 각성)
	var col_susanoo := Color(1.0, 0.38, 0.08)
	var col_totsuka := Color(1.0, 0.56, 0.14)
	var col_tsukuyomi := Color(0.92, 0.14, 0.22)
	return {
		"a_s": _make_awk_move(
			"awk_a_s_itachi_yasaka",
			"[각성] 스사노오 야사카의 곡옥",
			"a_s",
			"awk_itachi_yasaka_magatama",
			7.8, 0.085, 0.22, 0.22, 13.0, 3.8, 0.66, 2.8, col_susanoo,
			{
				"fx_color_secondary": Color(1.0, 0.86, 0.34),
				"spawns_projectile": true, "proj_kind": PROJ_SHURIKEN, "vfx_style": "raven_magatama", "hits": 3, "tail_heavy": false,
				"proj_count": 3, "proj_spread_deg": 14.0, "proj_speed": 29.0, "proj_homing": 3.5,
				"opens_chase": false, "breaks_guard": false, "causes_knockdown": false,
				"shape": "projectile", "vfx_element": "flame", "acc_vfx_tag": "susanoo_yasaka_flame",
				"motion_style": "kunai_throw", "emit_socket": "right_hand",
				"step_in_impulse": 0.0, "hit_reaction_kind": "heavy", "mp_cost": 16.0,
			}
		),
		"a_b": _make_awk_move(
			"awk_a_b_itachi_yata_mirror",
			"[각성] 야타의 거울 반격 파동",
			"a_b",
			"awk_itachi_yata_mirror",
			11.4, 0.095, 0.22, 0.26, 19.0, 6.0, 0.94, 4.0, col_totsuka,
			{
				"fx_color_secondary": Color(1.0, 0.90, 0.44),
				"aoe_radius": 4.0,
				"breaks_guard": true, "hyper_armor": true, "super_armor": true,
				"causes_knockdown": true,
				"shape": "aoe", "vfx_element": "flame", "acc_vfx_tag": "susanoo_yata_flame",
				"motion_style": "beam_cast", "emit_socket": "left_hand",
				"step_in_impulse": 2.0, "hit_reaction_kind": "knockback", "mp_cost": 27.0,
			}
		),
		"a_x": _make_awk_move(
			"awk_z_itachi_totsuka",
			"[각성] 토츠카의 영검 봉인참!!",
			"a_x",
			"awk_itachi_totsuka_seal",
			22.8, 0.145, 0.26, 0.32, 22.0, 8.4, 1.08, 5.2, col_susanoo,
			{
				"fx_color_secondary": Color(1.0, 0.88, 0.38),
				"line_length": 11.5, "line_width": 2.45,
				"breaks_guard": true, "hyper_armor": true, "super_armor": true,
				"causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.2,
				"shape": "line", "vfx_element": "flame", "acc_vfx_tag": "susanoo_totsuka_flame",
				"motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip",
				"step_in_impulse": 6.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 40.0,
			}
		),
		"d_x": _make_awk_move(
			"awk_d_z_itachi_crimson_slash",
			"[각성] 스사노오 주홍 횡베기",
			"d_x",
			"awk_itachi_crimson_slash",
			11.2, 0.075, 0.22, 0.26, 18.5, 6.2, 0.94, 3.8, col_susanoo,
			{
				"fx_color_secondary": col_totsuka,
				"breaks_guard": true, "causes_knockdown": true,
				"dash_speed": 21.0, "passthrough": true,
				"shape": "melee", "vfx_element": "flame", "acc_vfx_tag": "susanoo_crimson_flame",
				"motion_style": "spin_slash_360", "emit_socket": "weapon_tip",
				"step_in_impulse": 20.0, "hit_reaction_kind": "knockback", "mp_cost": 28.0,
			}
		),
		"j_x": _make_awk_move(
			"awk_j_z_itachi_tsukuyomi_drop",
			"[각성] 공중 츠쿠요미 흑염 낙하",
			"j_x",
			"awk_itachi_tsukuyomi_drop",
			11.2, 0.095, 0.62, 0.30, 17.5, 7.0, 0.96, 4.6, col_tsukuyomi,
			{
				"fx_color_secondary": Color(0.18, 0.04, 0.12),
				"aoe_radius": 4.6,
				"breaks_guard": true, "causes_knockdown": true,
				"causes_bounce": true, "bounce_vy": 8.2,
				"shape": "aoe", "vfx_element": "shadow_cyber", "acc_vfx_tag": "amaterasu_tsukuyomi_shadow",
				"motion_style": "overhead_slam", "emit_socket": "chest",
				"step_in_impulse": 6.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 28.0,
			}
		),
	}


static func _build_pain_moves() -> Dictionary:
	# 13: NARUTO_PAIN (페인 — 윤회안 육도 각성)
	var col_rinnegan := Color(0.74, 0.40, 1.0)
	var col_shinra := Color(0.86, 0.72, 1.0)
	var col_chibaku := Color(0.56, 0.24, 0.96)
	return {
		"a_s": _make_awk_move(
			"awk_a_s_pain_asura",
			"[각성] 수라도 미사일 포격",
			"a_s",
			"awk_pain_asura_missiles",
			8.0, 0.090, 0.22, 0.23, 14.5, 4.4, 0.70, 3.2, col_rinnegan,
			{
				"fx_color_secondary": Color(1.0, 0.56, 0.20),
				"spawns_projectile": true, "proj_kind": PROJ_ESPER_WAVE, "vfx_style": "astra_gravity", "hits": 3, "tail_heavy": false,
				"proj_count": 3, "proj_spread_deg": 15.0, "proj_speed": 27.0, "proj_homing": 3.0,
				"aoe_radius": 3.2,
				"opens_chase": true, "breaks_guard": false, "causes_knockdown": false,
				"shape": "projectile", "vfx_element": "flame", "acc_vfx_tag": "rinnegan_asura_flame",
				"motion_style": "beam_cast", "emit_socket": "right_hand",
				"step_in_impulse": 0.0, "hit_reaction_kind": "heavy", "mp_cost": 18.0,
			}
		),
		"a_b": _make_awk_move(
			"awk_a_b_pain_bansho_shinra",
			"[각성] 만상천인 → 대 신라천정",
			"a_b",
			"awk_pain_bansho_shinra",
			12.2, 0.105, 0.26, 0.28, 23.0, 7.4, 0.96, 5.2, col_shinra,
			{
				"fx_color_secondary": col_rinnegan,
				"hits": 2, "aoe_radius": 5.2, "aim_default": 5.5,
				"breaks_guard": true, "causes_knockdown": true,
				"shape": "aoe", "vfx_element": "martial_impact", "acc_vfx_tag": "rinnegan_shinra_pulse",
				"motion_style": "beam_cast", "emit_socket": "chest",
				"step_in_impulse": 0.0, "hit_reaction_kind": "knockback", "mp_cost": 28.0,
			}
		),
		"a_x": _make_awk_move(
			"awk_z_pain_chibaku",
			"[각성] 윤회안·지폭천성!!",
			"a_x",
			"awk_pain_chibaku_tensei",
			23.0, 0.155, 0.28, 0.34, 21.0, 9.0, 1.10, 5.4, col_chibaku,
			{
				"fx_color_secondary": Color(0.92, 0.80, 1.0),
				"aoe_radius": 5.4, "aim_default": 5.8,
				"breaks_guard": true, "hyper_armor": true, "super_armor": true,
				"causes_knockdown": true, "causes_bounce": true, "bounce_vy": 8.5,
				"shape": "aoe", "vfx_element": "martial_impact", "acc_vfx_tag": "rinnegan_chibaku_core",
				"motion_style": "overhead_slam", "emit_socket": "right_hand",
				"step_in_impulse": 0.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 40.0,
			}
		),
		"d_x": _make_awk_move(
			"awk_d_z_pain_deva_dash",
			"[각성] 천도 중력 돌진",
			"d_x",
			"awk_pain_deva_rush",
			11.0, 0.075, 0.22, 0.26, 18.5, 6.4, 0.92, 3.6, col_rinnegan,
			{
				"fx_color_secondary": col_shinra,
				"breaks_guard": true, "causes_knockdown": true,
				"dash_speed": 21.0, "passthrough": true,
				"shape": "melee", "vfx_element": "martial_impact", "acc_vfx_tag": "rinnegan_deva_dash",
				"motion_style": "dash_shoulder_ram", "emit_socket": "chest",
				"step_in_impulse": 20.0, "hit_reaction_kind": "knockback", "mp_cost": 28.0,
			}
		),
		"j_x": _make_awk_move(
			"awk_j_z_pain_shinra_collapse",
			"[각성] 공중 신라천정 붕괴",
			"j_x",
			"awk_pain_air_shinra_collapse",
			11.5, 0.095, 0.62, 0.32, 19.5, 7.6, 0.98, 5.0, col_shinra,
			{
				"fx_color_secondary": col_chibaku,
				"aoe_radius": 5.0,
				"breaks_guard": true, "causes_knockdown": true,
				"causes_bounce": true, "bounce_vy": 8.4,
				"shape": "aoe", "vfx_element": "martial_impact", "acc_vfx_tag": "rinnegan_shinra_collapse",
				"motion_style": "overhead_slam", "emit_socket": "right_hand",
				"step_in_impulse": 2.0, "hit_reaction_kind": "ground_bounce", "mp_cost": 28.0,
			}
		),
	}
