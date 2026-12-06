class_name CharacterStyleData
extends RefCounted

enum StyleId {
	BRAWLER,
	SPY,
	ESPER,
	AI_ENEMY,
	WIND_SAMURAI,
}

enum AccessoryId {
	FLAME_GAUNTLET,
	CYBER_BLADE,
	GRAVITY_HAMMER,
	LIGHTNING_CLAW,
	WIND_KATANA,
	RUBBER_FIST,
	RASENGAN_SCROLL,
	ADMIRAL_MAGMA,
	ADMIRAL_ICE,
	ADMIRAL_LIGHT,
	OP_LAW,
	OP_SHANKS,
	NARUTO_ITACHI,
	NARUTO_PAIN,
	LOL_YASUO,
	LOL_LEESIN,
	LOL_ZED,
	LOL_LUX,
	OP_KAIDO,
}

static func get_all_accessory_ids() -> Array[AccessoryId]:
	return [
		AccessoryId.FLAME_GAUNTLET,
		AccessoryId.CYBER_BLADE,
		AccessoryId.GRAVITY_HAMMER,
		AccessoryId.LIGHTNING_CLAW,
		AccessoryId.WIND_KATANA,
		AccessoryId.RUBBER_FIST,
		AccessoryId.RASENGAN_SCROLL,
		AccessoryId.ADMIRAL_MAGMA,
		AccessoryId.ADMIRAL_ICE,
		AccessoryId.ADMIRAL_LIGHT,
		AccessoryId.OP_LAW,
		AccessoryId.OP_SHANKS,
		AccessoryId.NARUTO_ITACHI,
		AccessoryId.NARUTO_PAIN,
		AccessoryId.LOL_YASUO,
		AccessoryId.LOL_LEESIN,
		AccessoryId.LOL_ZED,
		AccessoryId.LOL_LUX,
		AccessoryId.OP_KAIDO,
	]

const ELITE_SIX_IDS: Array[AccessoryId] = [
	AccessoryId.LOL_LEESIN,
	AccessoryId.RUBBER_FIST,
	AccessoryId.OP_KAIDO,
]

static func get_playable_roster_ids() -> Array[AccessoryId]:
	return ELITE_SIX_IDS.duplicate()

static func get_accessories_by_universe(univ: String) -> Array[AccessoryId]:
	var res: Array[AccessoryId] = []
	for a_id in get_all_accessory_ids():
		var cfg := get_accessory_config(a_id)
		if univ == "전체" or str(cfg.get("universe", "")) == univ:
			res.append(a_id)
	return res

static func get_mercenary_native_style(acc_id: int) -> int:
	match acc_id:
		AccessoryId.CYBER_BLADE, AccessoryId.LIGHTNING_CLAW, AccessoryId.ADMIRAL_LIGHT, AccessoryId.LOL_ZED:
			return int(StyleId.SPY)
		AccessoryId.ADMIRAL_ICE, AccessoryId.OP_LAW, AccessoryId.NARUTO_ITACHI, AccessoryId.NARUTO_PAIN, AccessoryId.LOL_LUX:
			return int(StyleId.ESPER)
		AccessoryId.WIND_KATANA, AccessoryId.OP_SHANKS, AccessoryId.LOL_YASUO:
			return int(StyleId.WIND_SAMURAI)
		_:
			return int(StyleId.BRAWLER)

static func get_mercenary_archetype(acc_id: int) -> String:
	match acc_id:
		AccessoryId.GRAVITY_HAMMER, AccessoryId.OP_KAIDO, AccessoryId.ADMIRAL_MAGMA, AccessoryId.WIND_KATANA, AccessoryId.LOL_LEESIN, AccessoryId.LOL_YASUO:
			return "close"
		AccessoryId.FLAME_GAUNTLET, AccessoryId.ADMIRAL_ICE, AccessoryId.NARUTO_ITACHI, AccessoryId.NARUTO_PAIN, AccessoryId.LOL_LUX:
			return "ranged"
		_:
			return "mid"

static func get_mercenary_archetype_hp(acc_id: int) -> float:
	match acc_id:
		AccessoryId.LOL_LUX:
			return 90.0
		AccessoryId.ADMIRAL_ICE, AccessoryId.NARUTO_ITACHI:
			return 92.0
		AccessoryId.FLAME_GAUNTLET, AccessoryId.NARUTO_PAIN:
			return 94.0
		_:
			return 108.0 if get_mercenary_archetype(acc_id) == "close" else 100.0

static func get_mercenary_role_badge(acc_id: int) -> String:
	match get_mercenary_archetype(acc_id):
		"close":
			return "근거리"
		"ranged":
			return "원거리"
		_:
			return "중거리"

const KNOCKBACK_FRICTION := 25.0
const STANDARD_PUSH_DIST_3M := 3.0
const STANDARD_PUSH_KB := 7.0
const STANDARD_FINISHER_KB := 10.2

static func get_effective_stats(style_id: StyleId, acc_id: AccessoryId) -> Dictionary:
	var s := get_style_config(style_id)
	var a := get_accessory_config(acc_id)
	var base: Dictionary = s.get("stats", {"str": 5, "tec": 5, "spd": 5, "jmp": 5, "def": 5})
	var mod: Dictionary = a.get("stat_mod", {"str": 0, "tec": 0, "spd": 0, "jmp": 0, "def": 0})
	return {
		"str": clampi(int(base["str"]) + int(mod["str"]), 1, 10),
		"tec": clampi(int(base["tec"]) + int(mod["tec"]), 1, 10),
		"spd": clampi(int(base["spd"]) + int(mod["spd"]), 1, 10),
		"jmp": clampi(int(base["jmp"]) + int(mod["jmp"]), 1, 10),
		"def": clampi(int(base["def"]) + int(mod["def"]), 1, 10),
	}

static var _style_cache: Dictionary = {}
static var _acc_cache: Dictionary = {}
static var _flagship_cache: Dictionary = {}
static var _ext_combo_cache: Dictionary = {}
static var _awakened_scripts_cache: Dictionary = {}
static var _awakened_moves_cache: Dictionary = {}

const _AWAKENED_MODULE_PATHS: Array[String] = [
	"res://scripts/awakening_moves_lol_orig.gd",
	"res://scripts/awakening_moves_onepiece.gd",
	"res://scripts/awakening_moves_naruto.gd",
]

static func is_flagship_accessory(acc_id: AccessoryId) -> bool:
	return acc_id in [
		AccessoryId.OP_KAIDO,
		AccessoryId.RUBBER_FIST,
		AccessoryId.RASENGAN_SCROLL,
		AccessoryId.NARUTO_ITACHI,
		AccessoryId.LOL_YASUO,
	]

static func get_flagship_combo_profile(acc_id: AccessoryId) -> Dictionary:
	if _flagship_cache.has(acc_id):
		return _flagship_cache[acc_id]
	var prof: Dictionary = _build_flagship_combo_profile(acc_id)
	_flagship_cache[acc_id] = prof
	return prof

static func get_combo_tuning_profile(acc_id: AccessoryId) -> Dictionary:
	var fp := get_flagship_combo_profile(acc_id)
	if not fp.is_empty():
		return fp
	if _ext_combo_cache.has(acc_id):
		return _ext_combo_cache[acc_id]
	var ext := _build_extended_combo_profile(acc_id)
	_ext_combo_cache[acc_id] = ext
	return ext

static func _build_flagship_combo_profile(acc_id: AccessoryId) -> Dictionary:
	match acc_id:
		AccessoryId.OP_KAIDO:
			return {
				"hit_cancel_ratio": 0.08,
				"special_cancel_ratio": 0.06,
				"air_x_cancel_ratio": 0.16,
				"special_cancel_windup_mult": 0.70,
				"c_sticky_kbh": 0.70,
				"c_hitstun_min": 0.56,
				"c_speed_mult": 0.90,
				"c_finisher_kbh": 14.0,
				"c_finisher_kbv": 5.2,
				"c_finisher_bounce": true,
				"cx_label": "팔재계 쇄도 올려치기!",
				"cx_windup": 0.078,
				"cx_recovery": 0.24,
				"cx_kbh": 1.1,
				"cx_kbv": 10.2,
				"cx_hitstun": 1.06,
				"cx_bounce": false,
				"cx_breaks_guard_awk": true,
				"x3_kbh": 14.2,
				"x3_kbv": 5.6,
				"dc_kbh": 0.55,
				"dc_hitstun": 0.80,
				"dc_windup": 0.064,
				"dx_kbh": 1.2,
				"dx_kbv": 10.0,
				"air_x_kbh": 1.6,
				"air_x_bounce_vy": 8.4,
				"air_x_hitstun": 0.88,
				"bounce_vy": 8.3,
				"heavy_hitstop_bonus": 0.022,
				"finisher_hitstop_bonus": 0.028,
			}
		AccessoryId.RUBBER_FIST:
			return {
				"hit_cancel_ratio": 0.06,
				"special_cancel_ratio": 0.05,
				"air_x_cancel_ratio": 0.15,
				"special_cancel_windup_mult": 0.70,
				"c_sticky_kbh": 0.65,
				"c_hitstun_min": 0.54,
				"c_speed_mult": 1.05,
				"c_finisher_kbh": 13.2,
				"c_finisher_kbv": 5.0,
				"c_finisher_bounce": true,
				"cx_label": "고무고무 도끼 올려치기!",
				"cx_windup": 0.074,
				"cx_recovery": 0.23,
				"cx_kbh": 1.0,
				"cx_kbv": 10.0,
				"cx_hitstun": 1.04,
				"cx_breaks_guard_awk": true,
				"x3_kbh": 13.8,
				"x3_kbv": 5.4,
				"dc_kbh": 0.52,
				"dc_hitstun": 0.78,
				"dc_windup": 0.058,
				"dx_kbh": 1.1,
				"dx_kbv": 9.8,
				"air_x_kbh": 1.5,
				"air_x_bounce_vy": 8.5,
				"air_x_hitstun": 0.86,
				"bounce_vy": 8.3,
				"heavy_hitstop_bonus": 0.014,
				"finisher_hitstop_bonus": 0.020,
			}
		AccessoryId.RASENGAN_SCROLL:
			return {
				"hit_cancel_ratio": 0.06,
				"special_cancel_ratio": 0.05,
				"air_x_cancel_ratio": 0.15,
				"special_cancel_windup_mult": 0.66,
				"c_sticky_kbh": 0.65,
				"c_hitstun_min": 0.54,
				"c_speed_mult": 0.86,
				"c_finisher_kbh": 12.8,
				"c_finisher_kbv": 4.8,
				"c_finisher_bounce": true,
				"cx_label": "그림자 분신 올려차기!",
				"cx_windup": 0.072,
				"cx_recovery": 0.22,
				"cx_kbh": 1.0,
				"cx_kbv": 10.2,
				"cx_hitstun": 1.06,
				"cx_bounce": false,
				"cx_breaks_guard_awk": false,
				"x3_kbh": 13.6,
				"x3_kbv": 5.2,
				"dc_kbh": 0.55,
				"dc_hitstun": 0.78,
				"dc_windup": 0.056,
				"dx_kbh": 1.1,
				"dx_kbv": 9.8,
				"air_x_kbh": 1.5,
				"air_x_bounce_vy": 8.5,
				"air_x_hitstun": 0.86,
				"bounce_vy": 8.2,
				"heavy_hitstop_bonus": 0.012,
				"finisher_hitstop_bonus": 0.018,
			}
		AccessoryId.NARUTO_ITACHI:
			return {
				"hit_cancel_ratio": 0.07,
				"special_cancel_ratio": 0.05,
				"air_x_cancel_ratio": 0.15,
				"special_cancel_windup_mult": 0.68,
				"c_sticky_kbh": 0.68,
				"c_hitstun_min": 0.52,
				"c_speed_mult": 0.96,
				"c_finisher_kbh": 13.0,
				"c_finisher_kbv": 5.0,
				"c_finisher_bounce": true,
				"cx_label": "환술 배후 올려베기!",
				"cx_windup": 0.076,
				"cx_recovery": 0.23,
				"cx_kbh": 1.0,
				"cx_kbv": 10.0,
				"cx_hitstun": 1.04,
				"cx_bounce": false,
				"cx_breaks_guard_awk": true,
				"x3_kbh": 13.8,
				"x3_kbv": 5.4,
				"dc_kbh": 0.55,
				"dc_hitstun": 0.76,
				"dc_windup": 0.060,
				"dx_kbh": 1.1,
				"dx_kbv": 9.6,
				"air_x_kbh": 1.5,
				"air_x_bounce_vy": 8.2,
				"air_x_hitstun": 0.86,
				"bounce_vy": 8.0,
				"heavy_hitstop_bonus": 0.014,
				"finisher_hitstop_bonus": 0.020,
			}
		AccessoryId.LOL_YASUO:
			return {
				"hit_cancel_ratio": 0.05,
				"special_cancel_ratio": 0.04,
				"air_x_cancel_ratio": 0.12,
				"special_cancel_windup_mult": 0.64,
				"c_sticky_kbh": 0.60,
				"c_hitstun_min": 0.54,
				"c_speed_mult": 0.84,
				"c_finisher_kbh": 12.6,
				"c_finisher_kbv": 6.4,
				"c_finisher_bounce": true,
				"cx_label": "질풍 역베기 파생!",
				"cx_windup": 0.068,
				"cx_recovery": 0.21,
				"cx_kbh": 0.9,
				"cx_kbv": 10.4,
				"cx_hitstun": 1.10,
				"cx_bounce": false,
				"cx_breaks_guard_awk": false,
				"x3_kbh": 13.5,
				"x3_kbv": 6.4,
				"dc_kbh": 0.50,
				"dc_hitstun": 0.78,
				"dc_windup": 0.054,
				"dx_kbh": 1.0,
				"dx_kbv": 10.0,
				"air_x_kbh": 1.4,
				"air_x_bounce_vy": 8.6,
				"air_x_hitstun": 0.88,
				"bounce_vy": 8.4,
				"heavy_hitstop_bonus": 0.012,
				"finisher_hitstop_bonus": 0.018,
			}
	return {}

static func _build_extended_combo_profile(acc_id: AccessoryId) -> Dictionary:
	var table := {
		AccessoryId.WIND_KATANA: {"hit_cancel_ratio": 0.06, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.66, "c_hitstun_min": 0.54, "c_speed_mult": 0.86, "c_finisher_kbh": 13.5, "c_finisher_kbv": 5.2, "bounce_vy": 8.2, "cx_kbv": 10.0, "dc_kbh": 0.55, "dc_hitstun": 0.78},
		AccessoryId.FLAME_GAUNTLET: {"hit_cancel_ratio": 0.08, "special_cancel_ratio": 0.06, "c_sticky_kbh": 0.70, "c_hitstun_min": 0.52, "c_speed_mult": 1.02, "c_finisher_kbh": 12.8, "c_finisher_kbv": 4.8, "bounce_vy": 8.0, "cx_kbv": 9.6, "dc_kbh": 0.58, "dc_hitstun": 0.76},
		AccessoryId.ADMIRAL_MAGMA: {"hit_cancel_ratio": 0.07, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.70, "c_hitstun_min": 0.54, "c_speed_mult": 0.88, "c_finisher_kbh": 13.8, "c_finisher_kbv": 5.0, "bounce_vy": 8.2, "cx_kbv": 9.8, "dc_kbh": 0.58, "dc_hitstun": 0.78},
		AccessoryId.ADMIRAL_ICE: {"hit_cancel_ratio": 0.08, "special_cancel_ratio": 0.06, "c_sticky_kbh": 0.70, "c_hitstun_min": 0.52, "c_speed_mult": 1.02, "c_finisher_kbh": 12.6, "c_finisher_kbv": 4.8, "bounce_vy": 8.0, "cx_kbv": 9.6, "dc_kbh": 0.58, "dc_hitstun": 0.76},
		AccessoryId.ADMIRAL_LIGHT: {"hit_cancel_ratio": 0.06, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.66, "c_hitstun_min": 0.53, "c_speed_mult": 0.89, "c_finisher_kbh": 13.2, "c_finisher_kbv": 4.8, "bounce_vy": 8.0, "cx_kbv": 9.8, "dc_kbh": 0.55, "dc_hitstun": 0.78},
		AccessoryId.OP_SHANKS: {"hit_cancel_ratio": 0.06, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.62, "c_hitstun_min": 0.55, "c_speed_mult": 0.89, "c_finisher_kbh": 13.5, "c_finisher_kbv": 5.0, "bounce_vy": 8.1, "cx_kbv": 10.0, "dc_kbh": 0.52, "dc_hitstun": 0.82},
		AccessoryId.OP_LAW: {"hit_cancel_ratio": 0.06, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.64, "c_hitstun_min": 0.54, "c_speed_mult": 0.83, "c_finisher_kbh": 13.2, "c_finisher_kbv": 5.0, "bounce_vy": 8.0, "cx_kbv": 10.0, "cx_breaks_guard_awk": true, "dc_kbh": 0.54, "dc_hitstun": 0.80},
		AccessoryId.GRAVITY_HAMMER: {"hit_cancel_ratio": 0.07, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.70, "c_hitstun_min": 0.54, "c_speed_mult": 0.88, "c_finisher_kbh": 13.6, "c_finisher_kbv": 5.0, "bounce_vy": 8.2, "dc_kbh": 0.58, "dc_hitstun": 0.78, "cx_kbv": 9.8},
		AccessoryId.LIGHTNING_CLAW: {"hit_cancel_ratio": 0.06, "special_cancel_ratio": 0.04, "c_sticky_kbh": 0.62, "c_hitstun_min": 0.54, "c_speed_mult": 0.87, "c_finisher_kbh": 13.2, "c_finisher_kbv": 5.0, "bounce_vy": 8.1, "cx_windup": 0.072, "cx_recovery": 0.22, "cx_kbh": 1.1, "cx_kbv": 10.0, "dc_kbh": 0.54, "dc_hitstun": 0.78},
		AccessoryId.NARUTO_PAIN: {"hit_cancel_ratio": 0.07, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.68, "c_hitstun_min": 0.52, "c_speed_mult": 0.97, "c_finisher_kbh": 13.2, "c_finisher_kbv": 4.8, "bounce_vy": 8.0, "cx_kbv": 9.8, "dc_kbh": 0.56, "dc_hitstun": 0.76},
		AccessoryId.LOL_LEESIN: {"hit_cancel_ratio": 0.05, "special_cancel_ratio": 0.04, "c_sticky_kbh": 0.55, "c_hitstun_min": 0.56, "c_speed_mult": 0.84, "c_finisher_kbh": 13.0, "c_finisher_kbv": 5.2, "bounce_vy": 8.2, "cx_windup": 0.068, "cx_kbh": 0.9, "cx_kbv": 10.2, "dc_kbh": 0.50, "dc_hitstun": 0.80, "dx_kbh": 1.0, "dx_kbv": 9.8},
		AccessoryId.LOL_ZED: {"hit_cancel_ratio": 0.05, "special_cancel_ratio": 0.04, "c_sticky_kbh": 0.58, "c_hitstun_min": 0.55, "c_speed_mult": 0.85, "c_finisher_kbh": 13.0, "c_finisher_kbv": 5.0, "bounce_vy": 8.2, "cx_windup": 0.070, "cx_kbh": 0.95, "cx_kbv": 10.0, "cx_hitstun": 1.04, "dc_kbh": 0.52, "dc_hitstun": 0.80, "dx_kbh": 1.0, "dx_kbv": 9.8},
		AccessoryId.LOL_LUX: {"hit_cancel_ratio": 0.07, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.68, "c_hitstun_min": 0.52, "c_speed_mult": 0.98, "c_finisher_kbh": 12.8, "c_finisher_kbv": 4.8, "bounce_vy": 8.0, "cx_windup": 0.074, "cx_kbv": 9.6, "cx_hitstun": 1.00, "dc_kbh": 0.56, "dc_hitstun": 0.76},
		AccessoryId.CYBER_BLADE: {"hit_cancel_ratio": 0.06, "special_cancel_ratio": 0.05, "c_sticky_kbh": 0.64, "c_hitstun_min": 0.53, "c_speed_mult": 0.88, "c_finisher_kbh": 13.0, "c_finisher_kbv": 4.8, "bounce_vy": 8.0, "cx_kbv": 9.8, "dc_kbh": 0.54, "dc_hitstun": 0.78},
	}
	if not table.has(acc_id):
		return {}
	var base := {
		"air_x_cancel_ratio": 0.16,
		"special_cancel_windup_mult": 0.70,
		"c_finisher_bounce": true,
		"cx_windup": 0.076,
		"cx_recovery": 0.23,
		"cx_kbh": 1.0,
		"cx_hitstun": 1.04,
		"cx_bounce": false,
		"x3_kbh": 14.2,
		"dc_kbh": 0.55,
		"dc_hitstun": 0.78,
		"dc_windup": 0.060,
		"dx_kbh": 1.1,
		"dx_kbv": 9.6,
		"air_x_kbh": 1.5,
		"air_x_bounce_vy": 8.3,
		"air_x_hitstun": 0.86,
		"heavy_hitstop_bonus": 0.014,
		"finisher_hitstop_bonus": 0.020,
		"tune_x_chain": false,
	}
	base.merge(table[acc_id], true)
	return base

static func get_style_config(style_id: StyleId) -> Dictionary:
	if _style_cache.has(style_id):
		return _style_cache[style_id]
	var cfg: Dictionary = _build_style_config(style_id)
	_style_cache[style_id] = cfg
	return cfg

static func _build_style_config(style_id: StyleId) -> Dictionary:
	match style_id:
		StyleId.BRAWLER:
			return {
				"id": StyleId.BRAWLER,
				"category": "용병",
				"name": "근접",
				"hotkey": "BRAWLER",
				"desc": "정통 근접 연타와 어퍼컷 공중 추격이 탄탄한 밸런스 용병 아키타입.",
				"stats": {"str": 6, "tec": 5, "spd": 5, "jmp": 5, "def": 6},
				"color": Color(0.18, 0.45, 0.96),
				"visor_color": Color(0.85, 0.94, 1.0),
				"capsule_radius": 0.42,
				"capsule_height": 1.75,
				"max_hp": 100.0,
				"max_mp": 100.0,
				"speed_mult": 1.0,
				"atk_speed_mult": 1.0,
				"jump_mult": 1.0,
				"reach_mult": 1.0,
				"chase_speed": 24.0,
				"c_combo": [
					_make_move("c1", "좌 잽 연타", 2.0, 0.08, 0.13, 0.18, 0.8, 0.0, 0.36, 2.15, false, false, false, Color(0.35, 0.72, 1.0), 1, true, "jab_left", "left_hand", 4.2, "light"),
					_make_move("c2", "우 스트레이트", 2.2, 0.08, 0.13, 0.18, 0.9, 0.0, 0.36, 2.20, false, false, false, Color(0.35, 0.78, 1.0), 1, true, "cross_right", "right_hand", 4.6, "light"),
					_make_move("c3", "고속 더블 훅 (2타)", 1.5, 0.07, 0.22, 0.20, 0.9, 0.0, 0.40, 2.25, false, false, false, Color(0.28, 0.86, 1.0), 2, true, "rapid_flurry", "right_hand", 5.2, "light"),
					_make_move("c4", "스피닝 미들킥", 2.6, 0.09, 0.15, 0.22, 1.2, 0.0, 0.44, 2.35, false, false, false, Color(0.25, 0.90, 1.0), 1, true, "roundhouse_kick", "right_foot", 5.8, "heavy"),
					_make_move("c5", "피니시 블로우", 3.4, 0.11, 0.18, 0.30, STANDARD_PUSH_KB, 1.8, 0.60, 2.45, false, true, false, Color(0.20, 0.95, 1.0), 1, true, "cross_right", "right_hand", 6.8, "knockback"),
				],
				"c_chase": _make_move("c_chase", "추격 피니시", 5.8, 0.08, 0.20, 0.34, STANDARD_FINISHER_KB, 3.8, 0.68, 2.3, true, false, false, Color(1.0, 0.75, 0.2), 1, true, "cross_right", "right_hand", 7.5, "knockback"),
				"x_combo": [
					_make_move("x1", "강타 경직 어퍼컷", 5.0, 0.14, 0.22, 0.32, 1.4, 9.5, 0.98, 2.35, true, true, false, Color(0.4, 0.92, 1.0), 1, true, "uppercut_launch", "right_hand", 5.9, "launch"),
				],
				"x_chase": [
					_make_move("x_chase", "공중 도약 스매시", 5.8, 0.08, 0.22, 0.34, 10.5, -2.5, 0.65, 2.3, true, false, false, Color(1.0, 0.6, 0.15), 1, true, "overhead_slam", "right_hand", 6.5, "ground_bounce"),
				],
				"air_c": _make_move("air_c", "공중 2연속 돌려차기", 2.5, 0.08, 0.28, 0.36, 5.8, 2.4, 0.48, 2.2, false, false, false, Color(0.45, 0.8, 1.0), 1, true, "roundhouse_kick", "right_foot", 4.3, "light"),
				"air_x": _make_move("air_x", "공중 급강하 내려찍기", 5.4, 0.10, 0.45, 0.36, 8.5, 3.6, 0.60, 2.7, true, false, false, Color(1.0, 0.55, 0.2), 1, true, "air_dive_kick", "right_foot", 6.1, "heavy"),
				"d_c": _make_move("d_c", "대시 숄더 태클", 2.6, 0.08, 0.18, 0.24, 6.2, 1.8, 0.46, 2.1, false, false, false, Color(0.3, 0.85, 1.0), 1, true, "dash_shoulder_ram", "chest", 6.1, "heavy"),
				"d_x": _make_move("d_x", "폭풍 슬라이딩 킥", 5.2, 0.10, 0.22, 0.32, 9.5, 4.2, 0.68, 2.3, true, true, false, Color(1.0, 0.68, 0.2), 1, true, "roundhouse_kick", "right_foot", 7.2, "launch"),
			}

		StyleId.SPY:
			return {
				"id": StyleId.SPY,
				"category": "용병",
				"name": "기동",
				"hotkey": "SPY",
				"desc": "초고속 연타, 투척, 공중 난무로 상대를 몰아붙이는 기동형 용병 아키타입.",
				"stats": {"str": 4, "tec": 7, "spd": 8, "jmp": 6, "def": 3},
				"color": Color(0.13, 0.14, 0.18),
				"visor_color": Color(1.0, 0.2, 0.3),
				"capsule_radius": 0.34,
				"capsule_height": 1.70,
				"max_hp": 85.0,
				"max_mp": 100.0,
				"speed_mult": 1.22,
				"atk_speed_mult": 1.15,
				"jump_mult": 1.05,
				"reach_mult": 1.0,
				"chase_speed": 34.0,
				"c_combo": [
					_make_move("c1", "고속 단검 1타", 1.8, 0.07, 0.11, 0.16, 0.8, 0.0, 0.32, 2.05, false, false, false, Color(0.92, 0.22, 0.36), 1, true, "jab_left", "left_hand", 4.5, "light"),
					_make_move("c2", "고속 단검 2타", 1.9, 0.07, 0.11, 0.16, 0.9, 0.0, 0.34, 2.10, false, false, false, Color(0.95, 0.24, 0.38), 1, true, "cross_right", "right_hand", 4.8, "light"),
					_make_move("c3", "쌍수 연속 베기 (2타)", 1.5, 0.06, 0.20, 0.18, 0.9, 0.0, 0.36, 2.15, false, false, false, Color(0.98, 0.26, 0.42), 2, true, "rapid_flurry", "right_hand", 5.4, "light"),
					_make_move("c4", "회전 발차기 4타", 2.5, 0.08, 0.14, 0.20, 1.2, 0.0, 0.42, 2.20, false, false, false, Color(1.0, 0.28, 0.44), 1, true, "roundhouse_kick", "right_foot", 5.9, "heavy"),
					_make_move("c5", "섬광 밀치기 5타", 3.2, 0.10, 0.18, 0.28, STANDARD_PUSH_KB, 1.8, 0.60, 2.30, false, true, false, Color(1.0, 0.32, 0.48), 1, true, "cross_right", "right_hand", 6.8, "knockback"),
				],
				"c_chase": _make_move("c_chase", "순간이동급 추격 베기", 5.5, 0.06, 0.18, 0.30, STANDARD_FINISHER_KB, 3.2, 0.65, 2.2, true, false, false, Color(1.0, 0.15, 0.45), 1, true, "iaido_draw_slash", "weapon_tip", 7.5, "knockback"),
				"x_combo": [
					_make_move("x1", "급소 경직 킥", 4.2, 0.11, 0.16, 0.24, 0.9, 1.8, 0.78, 2.20, true, false, false, Color(1.0, 0.35, 0.35), 1, true, "roundhouse_kick", "left_foot", 5.3, "heavy"),
					_make_move("x2", "서머솔트 띄우기", 4.8, 0.11, 0.18, 0.30, 1.4, 9.6, 1.00, 2.30, true, true, false, Color(1.0, 0.2, 0.4), 1, true, "uppercut_launch", "right_foot", 5.9, "launch"),
				],
				"x_chase": [
					_make_move("x_chase_1", "공중 난무 1타", 4.0, 0.05, 0.16, 0.24, 1.2, 4.8, 0.60, 2.1, false, true, false, Color(1.0, 0.3, 0.5), 1, true, "rapid_flurry", "right_hand", 5.6, "launch"),
					_make_move("x_chase_2", "공중 난무 피니시", 5.2, 0.06, 0.18, 0.30, 10.5, 2.5, 0.65, 2.3, true, false, false, Color(1.0, 0.1, 0.35), 1, true, "spin_slash_360", "weapon_tip", 6.6, "knockback"),
				],
				"air_c": _make_move("air_c", "공중 암기 투척/베기", 2.6, 0.07, 0.18, 0.24, 5.8, 1.8, 0.42, 2.0, false, false, true, Color(0.9, 0.25, 0.4), 1, true, "kunai_throw", "right_hand", 2.9, "light"),
				"air_x": _make_move("air_x", "대각선 급강하 드릴 킥", 5.2, 0.08, 0.45, 0.30, 8.5, 2.4, 0.58, 2.3, true, false, false, Color(1.0, 0.2, 0.2), 1, true, "air_dive_kick", "right_foot", 6.5, "heavy"),
				"d_c": _make_move("d_c", "질풍 단검 돌진", 2.5, 0.06, 0.16, 0.20, 6.2, 1.6, 0.40, 2.0, false, false, false, Color(1.0, 0.28, 0.45), 1, true, "dash_shoulder_ram", "right_hand", 6.3, "heavy"),
				"d_x": _make_move("d_x", "그림자 관통 킥", 4.8, 0.08, 0.20, 0.28, 9.5, 4.4, 0.66, 2.2, true, true, false, Color(1.0, 0.15, 0.35), 1, true, "roundhouse_kick", "right_foot", 7.3, "launch"),
			}

		StyleId.ESPER:
			return {
				"id": StyleId.ESPER,
				"category": "용병",
				"name": "마도",
				"hotkey": "ESPER",
				"desc": "긴 리치와 강력한 광역 파동·고점프로 링아웃시키는 마도형 용병 아키타입.",
				"stats": {"str": 5, "tec": 8, "spd": 5, "jmp": 7, "def": 4},
				"color": Color(0.58, 0.22, 0.92),
				"visor_color": Color(0.92, 0.72, 1.0),
				"capsule_radius": 0.33,
				"capsule_height": 1.82,
				"max_hp": 85.0,
				"max_mp": 120.0,
				"speed_mult": 1.0,
				"atk_speed_mult": 1.0,
				"jump_mult": 1.20,
				"reach_mult": 1.40,
				"chase_speed": 22.0,
				"c_combo": [
					_make_move("c1", "염동 파동 1타", 2.1, 0.10, 0.15, 0.20, 0.9, 0.0, 0.40, 2.6, false, false, false, Color(0.75, 0.4, 1.0), 1, true, "jab_left", "left_hand", 3.9, "light"),
					_make_move("c2", "염동 파동 2타", 2.3, 0.10, 0.15, 0.20, 1.0, 0.0, 0.42, 2.7, false, false, false, Color(0.80, 0.38, 1.0), 1, true, "cross_right", "right_hand", 4.2, "light"),
					_make_move("c3", "염동 연파 (2연타)", 1.6, 0.08, 0.24, 0.22, 1.1, 0.0, 0.45, 2.75, false, false, false, Color(0.85, 0.35, 1.0), 2, true, "rapid_flurry", "right_hand", 4.6, "light"),
					_make_move("c4", "초염동 밀치기 4타", 3.4, 0.11, 0.20, 0.30, STANDARD_FINISHER_KB, 1.8, 0.62, 2.9, false, true, false, Color(0.90, 0.32, 1.0), 1, true, "beam_cast", "right_hand", 5.5, "knockback"),
				],
				"c_chase": _make_move("c_chase", "원거리 염동 충격파", 5.5, 0.10, 0.20, 0.32, 10.5, 3.2, 0.62, 2.2, true, false, true, Color(0.9, 0.45, 1.0), 1, true, "beam_cast", "right_hand", 3.6, "knockback"),
				"x_combo": [
					_make_move("x1", "염동 경직 부양 띄우기", 5.4, 0.16, 0.24, 0.36, 1.6, 9.4, 1.00, 3.2, true, true, false, Color(0.85, 0.25, 1.0), 1, true, "uppercut_launch", "right_hand", 4.9, "launch"),
				],
				"x_chase": [
					_make_move("x_chase", "염동 공중 파쇄", 5.6, 0.09, 0.22, 0.32, 10.5, -2.5, 0.65, 2.8, true, false, false, Color(0.90, 0.40, 1.0), 1, true, "overhead_slam", "right_hand", 5.4, "ground_bounce"),
				],
				"air_c": _make_move("air_c", "공중 부유 염동 충격파", 2.7, 0.10, 0.22, 0.28, 6.8, 2.0, 0.48, 2.2, false, false, true, Color(0.8, 0.45, 1.0), 1, true, "beam_cast", "right_hand", 2.5, "heavy"),
				"air_x": _make_move("air_x", "지면 염동 폭발 투하", 5.6, 0.12, 0.28, 0.38, 9.5, 4.2, 0.68, 3.8, true, false, false, Color(0.95, 0.3, 1.0), 1, true, "overhead_slam", "chest", 4.7, "heavy"),
				"d_c": _make_move("d_c", "염동 충격 돌진", 2.6, 0.09, 0.18, 0.24, 6.8, 1.8, 0.48, 2.4, false, false, false, Color(0.82, 0.42, 1.0), 1, true, "dash_shoulder_ram", "chest", 5.9, "heavy"),
				"d_x": _make_move("d_x", "사이코 웨이브 태클", 5.2, 0.12, 0.22, 0.34, 10.5, 3.8, 0.70, 2.6, true, false, false, Color(0.92, 0.3, 1.0), 1, true, "rasengan_charge", "right_hand", 6.8, "knockback"),
			}

		StyleId.WIND_SAMURAI:
			return {
				"id": StyleId.WIND_SAMURAI,
				"category": "용병",
				"name": "검객",
				"hotkey": "SAMURAI",
				"desc": "넓은 검 리치와 올려베기 → 공중 일섬 추격에 특화된 검객 용병 아키타입.",
				"stats": {"str": 6, "tec": 7, "spd": 7, "jmp": 6, "def": 4},
				"color": Color(0.16, 0.54, 0.66),
				"visor_color": Color(0.55, 0.96, 1.0),
				"capsule_radius": 0.36,
				"capsule_height": 1.78,
				"max_hp": 92.0,
				"max_mp": 110.0,
				"speed_mult": 1.12,
				"atk_speed_mult": 1.10,
				"jump_mult": 1.08,
				"reach_mult": 1.18,
				"chase_speed": 31.0,
				"c_combo": [
					_make_move("c1", "강철 찌르기 1타", 2.0, 0.08, 0.14, 0.18, 0.9, 0.0, 0.34, 2.30, false, false, false, Color(0.45, 0.92, 1.0), 1, true, "cross_right", "weapon_tip", 4.7, "light"),
					_make_move("c2", "질풍 가로베기 2타", 2.2, 0.08, 0.14, 0.18, 1.1, 0.0, 0.36, 2.40, false, false, false, Color(0.35, 0.88, 1.0), 1, true, "iaido_draw_slash", "weapon_tip", 5.0, "light"),
					_make_move("c3", "십자 이연참 (2타)", 1.5, 0.07, 0.22, 0.20, 1.1, 0.0, 0.42, 2.50, false, false, false, Color(0.40, 0.95, 1.0), 2, true, "rapid_flurry", "weapon_tip", 5.6, "light"),
					_make_move("c4", "회오리 올려베기", 3.3, 0.10, 0.18, 0.28, 1.6, 9.2, 0.90, 2.60, false, true, false, Color(0.55, 0.98, 1.0), 1, true, "uppercut_launch", "weapon_tip", 6.2, "launch"),
				],
				"c_chase": _make_move("c_chase", "최후의 질풍 참격!", 6.0, 0.06, 0.22, 0.34, 10.5, -2.5, 0.78, 2.6, true, false, false, Color(0.30, 0.96, 1.0), 1, true, "overhead_slam", "weapon_tip", 6.8, "ground_bounce"),
				"x_combo": [
					_make_move("x1", "경직 발도 올려베기", 5.0, 0.13, 0.20, 0.30, 1.5, 9.6, 1.00, 2.65, true, true, false, Color(0.50, 0.95, 1.0), 1, true, "iaido_draw_slash", "weapon_tip", 6.3, "launch"),
				],
				"x_chase": [
					_make_move("x_chase_1", "공중 일섬 1타", 4.0, 0.05, 0.16, 0.22, 1.2, 4.6, 0.62, 2.3, false, true, false, Color(0.45, 0.95, 1.0), 1, true, "iaido_draw_slash", "weapon_tip", 6.1, "launch"),
					_make_move("x_chase_2", "최후의 숨결 피니시", 5.4, 0.06, 0.20, 0.30, 10.5, -3.0, 0.72, 2.6, true, false, false, Color(0.20, 0.98, 1.0), 1, true, "overhead_slam", "weapon_tip", 6.8, "ground_bounce"),
				],
				"air_c": _make_move("air_c", "공중 초승달 베기", 2.6, 0.07, 0.20, 0.26, 5.8, 2.0, 0.45, 2.3, false, false, false, Color(0.45, 0.92, 1.0), 1, true, "spin_slash_360", "weapon_tip", 4.5, "light"),
				"air_x": _make_move("air_x", "질풍 급강하 찌르기", 5.2, 0.09, 0.42, 0.32, 8.5, 3.2, 0.62, 2.6, true, false, false, Color(0.30, 0.95, 1.0), 1, true, "air_dive_kick", "weapon_tip", 6.5, "heavy"),
				"d_c": _make_move("d_c", "질풍검 돌진", 2.7, 0.06, 0.16, 0.22, 6.2, 1.6, 0.44, 2.3, false, false, false, Color(0.40, 0.94, 1.0), 1, true, "dash_shoulder_ram", "weapon_tip", 6.5, "heavy"),
				"d_x": _make_move("d_x", "회전 폭풍 베기", 5.0, 0.09, 0.20, 0.30, 9.5, 5.2, 0.74, 2.5, true, true, false, Color(0.35, 0.98, 1.0), 1, true, "spin_slash_360", "weapon_tip", 7.1, "launch"),
			}

		_: # AI_ENEMY
			return {
				"id": StyleId.AI_ENEMY,
				"name": "AI 파이터",
				"hotkey": "AI",
				"desc": "표준 근접 전투 AI 파이터.",
				"stats": {"str": 5, "tec": 5, "spd": 5, "jmp": 5, "def": 5},
				"color": Color(0.92, 0.20, 0.22),
				"visor_color": Color(1.0, 0.9, 0.4),
				"capsule_radius": 0.42,
				"capsule_height": 1.75,
				"max_hp": 100.0,
				"max_mp": 100.0,
				"speed_mult": 0.94,
				"atk_speed_mult": 0.90,
				"jump_mult": 1.0,
				"reach_mult": 1.0,
				"chase_speed": 20.0,
				"c_combo": [
					_make_move("c1", "AI 약공격 1", 2.0, 0.12, 0.16, 0.24, 1.0, 0.0, 0.40, 1.9, false, false, false, Color(1.0, 0.35, 0.3), 1, true, "jab_left", "left_hand", 4.0, "light"),
					_make_move("c2", "AI 약공격 2", 2.3, 0.12, 0.16, 0.24, 1.2, 0.0, 0.42, 2.0, false, false, false, Color(1.0, 0.35, 0.3), 1, true, "cross_right", "right_hand", 4.5, "light"),
					_make_move("c3", "AI 약공격 3", 3.2, 0.14, 0.18, 0.34, STANDARD_PUSH_KB, 1.6, 0.52, 2.1, false, false, false, Color(1.0, 0.5, 0.2), 1, true, "roundhouse_kick", "right_foot", 5.6, "knockback"),
				],
				"c_chase": {},
				"x_combo": [
					_make_move("x1", "AI 강공격", 4.8, 0.20, 0.20, 0.40, 1.8, 5.2, 0.68, 2.2, true, false, false, Color(1.0, 0.2, 0.15), 1, true, "uppercut_launch", "right_hand", 5.8, "launch"),
				],
				"x_chase": [],
				"air_c": _make_move("air_c", "AI 공중 킥", 2.4, 0.10, 0.20, 0.30, 5.8, 1.8, 0.42, 2.0, false, false, false, Color(1.0, 0.4, 0.3), 1, true, "roundhouse_kick", "right_foot", 4.2, "light"),
				"air_x": _make_move("air_x", "AI 공중 찍기", 4.8, 0.12, 0.40, 0.35, 8.5, 3.0, 0.55, 2.4, true, false, false, Color(1.0, 0.3, 0.2), 1, true, "air_dive_kick", "right_foot", 5.9, "heavy"),
				"d_c": _make_move("d_c", "AI 대시 태클", 2.5, 0.10, 0.18, 0.26, 6.2, 1.6, 0.42, 2.0, false, false, false, Color(1.0, 0.45, 0.25), 1, true, "dash_shoulder_ram", "chest", 5.8, "heavy"),
				"d_x": _make_move("d_x", "AI 대시 강킥", 4.6, 0.12, 0.20, 0.32, 9.5, 3.4, 0.60, 2.2, true, false, false, Color(1.0, 0.25, 0.18), 1, true, "roundhouse_kick", "right_foot", 6.5, "knockback"),
			}

static func get_accessory_config(acc_id: AccessoryId) -> Dictionary:
	if _acc_cache.has(acc_id):
		return _acc_cache[acc_id]
	var cfg: Dictionary = _build_accessory_config(acc_id)
	if not cfg.is_empty():
		cfg["archetype"] = get_mercenary_archetype(int(acc_id))
		cfg["role_badge"] = get_mercenary_role_badge(int(acc_id))
		cfg["max_hp"] = get_mercenary_archetype_hp(int(acc_id))
	_acc_cache[acc_id] = cfg
	return cfg

static func _build_accessory_config(acc_id: AccessoryId) -> Dictionary:
	match acc_id:
		AccessoryId.FLAME_GAUNTLET:
			return {
				"id": AccessoryId.FLAME_GAUNTLET,
				"universe": "원피스",
				"category": "원피스·불꽃",
				"name": "이글 화염 주먹",
				"short": "에이스",
				"hotkey": "1",
				"mp_cost": 40.0,
				"dash_mp_cost": 28.0,
				"air_mp_cost": 28.0,
				"aim_weak_mp_cost": 16.0,
				"aim_strong_mp_cost": 26.0,
				"color": Color(1.0, 0.30, 0.08),
				"stat_mod": {"str": 2, "tec": 0, "spd": 0, "jmp": 0, "def": -1},
				"desc": "[원피스·에이스] Z+C 화권 / Z+X 조준 염계 화염기둥 / Z+XC 대염제 태양폭발!",
			}
		AccessoryId.CYBER_BLADE:
			return {
				"id": AccessoryId.CYBER_BLADE,
				"universe": "오리지널",
				"category": "SF·사이버",
				"name": "사이버 블레이드",
				"short": "사이버",
				"hotkey": "2",
				"mp_cost": 28.0,
				"dash_mp_cost": 23.0,
				"air_mp_cost": 22.0,
				"aim_weak_mp_cost": 10.0,
				"aim_strong_mp_cost": 20.0,
				"color": Color(0.20, 0.88, 1.0),
				"stat_mod": {"str": 0, "tec": 2, "spd": 1, "jmp": 0, "def": -1},
				"desc": "[SF·사이버] 부스터 윙+광선검! Z+C 2연발 검기 / Z+X 가드무시 레이저 / Z+XC 일섬!",
			}
		AccessoryId.GRAVITY_HAMMER:
			return {
				"id": AccessoryId.GRAVITY_HAMMER,
				"universe": "원피스",
				"category": "원피스·사황",
				"name": "사황 중력 해머",
				"short": "사황",
				"hotkey": "3",
				"mp_cost": 30.0,
				"dash_mp_cost": 24.0,
				"air_mp_cost": 24.0,
				"aim_weak_mp_cost": 12.0,
				"aim_strong_mp_cost": 22.0,
				"color": Color(0.24, 0.80, 1.0),
				"stat_mod": {"str": 3, "tec": 0, "spd": -1, "jmp": 0, "def": 1},
				"desc": "[원피스·사황] Z+C 조준 중력장 끌어당기기 / Z+X 가드브레이크 강타 / Z+XC 중력 메테오!",
			}
		AccessoryId.LIGHTNING_CLAW:
			return {
				"id": AccessoryId.LIGHTNING_CLAW,
				"universe": "나루토",
				"category": "나루토·뇌둔",
				"name": "치도리 뇌전 수갑",
				"short": "사스케",
				"hotkey": "4",
				"mp_cost": 28.0,
				"dash_mp_cost": 23.0,
				"air_mp_cost": 23.0,
				"aim_weak_mp_cost": 14.0,
				"aim_strong_mp_cost": 20.0,
				"color": Color(0.28, 0.78, 1.0),
				"stat_mod": {"str": 1, "tec": 2, "spd": 2, "jmp": 0, "def": -2},
				"desc": "[나루토·사스케/카카시] Z+C 비뢰신 순간이동 / Z+X 치도리 번개 관통 / Z+XC 조준 기린 낙뢰!",
			}
		AccessoryId.WIND_KATANA:
			return {
				"id": AccessoryId.WIND_KATANA,
				"universe": "원피스",
				"category": "원피스·삼도류",
				"name": "삼도류 귀기검",
				"short": "조로",
				"hotkey": "5",
				"mp_cost": 28.0,
				"dash_mp_cost": 24.0,
				"air_mp_cost": 24.0,
				"aim_weak_mp_cost": 12.0,
				"aim_strong_mp_cost": 18.0,
				"color": Color(0.22, 0.94, 0.62),
				"stat_mod": {"str": 2, "tec": 1, "spd": 1, "jmp": 1, "def": -2},
				"desc": "[원피스·조로] 입+양손 3검! Z+C 108번뇌봉 / Z+X 조준 용권 회오리 / Z+XC 오의·삼천세계!",
			}
		AccessoryId.RUBBER_FIST:
			return {
				"id": AccessoryId.RUBBER_FIST,
				"universe": "원피스",
				"category": "원피스·고무",
				"name": "고무 해적 주먹",
				"short": "루피",
				"hotkey": "6",
				"mp_cost": 30.0,
				"dash_mp_cost": 24.0,
				"air_mp_cost": 24.0,
				"aim_weak_mp_cost": 12.0,
				"aim_strong_mp_cost": 22.0,
				"color": Color(0.96, 0.16, 0.22),
				"stat_mod": {"str": -1, "tec": 1, "spd": 0, "jmp": 1, "def": -3},
				"desc": "[원피스·루피] 밀짚모자+신축 고무팔! Z+C 8m 피스톨 / Z+X 쌍팔 바주카 / Z+XC 제트 개틀링!",
			}
		AccessoryId.RASENGAN_SCROLL:
			return {
				"id": AccessoryId.RASENGAN_SCROLL,
				"universe": "나루토",
				"category": "나루토·나선",
				"name": "나선환 두루마리",
				"short": "나루토",
				"hotkey": "7",
				"mp_cost": 30.0,
				"dash_mp_cost": 24.0,
				"air_mp_cost": 24.0,
				"aim_weak_mp_cost": 12.0,
				"aim_strong_mp_cost": 20.0,
				"color": Color(0.24, 0.76, 1.0),
				"stat_mod": {"str": 1, "tec": 3, "spd": 1, "jmp": 1, "def": -1},
				"desc": "[나루토·나선] Z+C 그림자 분신 2체 협공 / Z+X 나선환 돌진 / Z+XC 풍둔 나선수리검!",
			}
		AccessoryId.ADMIRAL_MAGMA:
			return {
				"id": AccessoryId.ADMIRAL_MAGMA,
				"universe": "원피스",
				"category": "원피스·3대장",
				"name": "마그마그 (아카이누)",
				"short": "아카이누",
				"hotkey": "8",
				"mp_cost": 32.0,
				"dash_mp_cost": 25.0,
				"air_mp_cost": 25.0,
				"aim_weak_mp_cost": 13.0,
				"aim_strong_mp_cost": 22.0,
				"color": Color(1.0, 0.22, 0.04),
				"stat_mod": {"str": 3, "tec": 1, "spd": -1, "jmp": 0, "def": 2},
				"desc": "[해군 3대장·붉은 개] 정의 코트+용암 쉐이더! Z+C 명구 / Z+X 대분화(브레이크) / Z+XC 유성화산!",
			}
		AccessoryId.ADMIRAL_ICE:
			return {
				"id": AccessoryId.ADMIRAL_ICE,
				"universe": "원피스",
				"category": "원피스·3대장",
				"name": "얼음얼음 (아오키지)",
				"short": "아오키지",
				"hotkey": "9",
				"mp_cost": 40.0,
				"dash_mp_cost": 28.0,
				"air_mp_cost": 28.0,
				"aim_weak_mp_cost": 16.0,
				"aim_strong_mp_cost": 28.0,
				"color": Color(0.42, 0.92, 1.0),
				"stat_mod": {"str": 1, "tec": 3, "spd": 0, "jmp": 0, "def": 1},
				"desc": "[해군 3대장·푸른 꿩] 정의 코트+수정 빙결! Z+C 파르티잔 5연창 / Z+X 아이스 타임(빙결!) / Z+XC 아이스 에이지!",
			}
		AccessoryId.ADMIRAL_LIGHT:
			return {
				"id": AccessoryId.ADMIRAL_LIGHT,
				"universe": "원피스",
				"category": "원피스·3대장",
				"name": "번쩍번쩍 (키자루)",
				"short": "키자루",
				"hotkey": "0",
				"mp_cost": 28.0,
				"dash_mp_cost": 23.0,
				"air_mp_cost": 23.0,
				"aim_weak_mp_cost": 14.0,
				"aim_strong_mp_cost": 20.0,
				"color": Color(1.0, 0.88, 0.16),
				"stat_mod": {"str": 1, "tec": 2, "spd": 3, "jmp": 1, "def": -2},
				"desc": "[해군 3대장·노란 원숭이] 정의 코트+광속! Z+C 야타의 거울 / Z+X 천총운검 / Z+XC 야사카니의 곡옥!",
			}
		AccessoryId.OP_LAW:
			return {
				"id": AccessoryId.OP_LAW,
				"universe": "원피스",
				"category": "원피스·수술",
				"name": "수술수술 (로우)",
				"short": "로우",
				"hotkey": "OP",
				"mp_cost": 30.0,
				"dash_mp_cost": 24.0,
				"air_mp_cost": 24.0,
				"aim_weak_mp_cost": 14.0,
				"aim_strong_mp_cost": 20.0,
				"color": Color(0.24, 0.90, 0.98),
				"stat_mod": {"str": 4, "tec": 4, "spd": 3, "jmp": 0, "def": 4},
				"desc": "[원피스·트라팔가 로우] 털모자+장검 키코쿠! Z+C ROOM 샴블즈 배후강습 / Z+X 라디오 나이프 / Z+XC ROOM 감마 나이프!",
			}
		AccessoryId.OP_SHANKS:
			return {
				"id": AccessoryId.OP_SHANKS,
				"universe": "원피스",
				"category": "원피스·사황",
				"name": "패왕색 (샹크스)",
				"short": "샹크스",
				"hotkey": "OP",
				"mp_cost": 30.0,
				"dash_mp_cost": 24.0,
				"air_mp_cost": 24.0,
				"aim_weak_mp_cost": 12.0,
				"aim_strong_mp_cost": 22.0,
				"color": Color(0.92, 0.10, 0.22),
				"stat_mod": {"str": 0, "tec": 2, "spd": 1, "jmp": 0, "def": -2},
				"desc": "[원피스·붉은 머리 샹크스] 검은 망토+그리폰! Z+C 패기 섬광참 / Z+X 패왕색 위압(흑적 번개) / Z+XC 신피(카무사리)!",
			}
		AccessoryId.NARUTO_ITACHI:
			return {
				"id": AccessoryId.NARUTO_ITACHI,
				"universe": "나루토",
				"category": "나루토·사륜안",
				"name": "만화경 (이타치)",
				"short": "이타치",
				"hotkey": "NR",
				"mp_cost": 40.0,
				"dash_mp_cost": 28.0,
				"air_mp_cost": 28.0,
				"aim_weak_mp_cost": 16.0,
				"aim_strong_mp_cost": 27.0,
				"color": Color(1.0, 0.34, 0.12),
				"stat_mod": {"str": 1, "tec": 4, "spd": 1, "jmp": 0, "def": 0},
				"desc": "[나루토·우치하 이타치] 아카츠키 망토+스사노오! Z+C 호화구 / Z+X 아마테라스(흑염!) / Z+XC 스사노오 토츠카의 검!",
			}
		AccessoryId.NARUTO_PAIN:
			return {
				"id": AccessoryId.NARUTO_PAIN,
				"universe": "나루토",
				"category": "나루토·윤회안",
				"name": "윤회안 (페인)",
				"short": "페인",
				"hotkey": "NR",
				"mp_cost": 40.0,
				"dash_mp_cost": 28.0,
				"air_mp_cost": 28.0,
				"aim_weak_mp_cost": 18.0,
				"aim_strong_mp_cost": 28.0,
				"color": Color(0.68, 0.38, 1.0),
				"stat_mod": {"str": 2, "tec": 4, "spd": -1, "jmp": 1, "def": 0},
				"desc": "[나루토·페인 천도] 아카츠키+윤회안 오라! Z+C 만상천인(끌어당기기) / Z+X 신라천정(전방위 폭풍) / Z+XC 지폭천성!",
			}
		AccessoryId.LOL_YASUO:
			return {
				"id": AccessoryId.LOL_YASUO,
				"universe": "롤(LoL)",
				"category": "롤·아이오니아",
				"name": "질풍검 (야스오)",
				"short": "야스오",
				"hotkey": "LoL",
				"mp_cost": 30.0,
				"dash_mp_cost": 24.0,
				"air_mp_cost": 24.0,
				"aim_weak_mp_cost": 12.0,
				"aim_strong_mp_cost": 18.0,
				"color": Color(0.20, 0.86, 1.0),
				"stat_mod": {"str": 2, "tec": 2, "spd": 2, "jmp": 1, "def": -2},
				"desc": "[롤·야스오] 상투+어깨갑옷+장검! Z+C 강철 폭풍 회오리(에어본!) / Z+X 질풍검 관통 / Z+XC 최후의 숨결(Last Breath)!",
			}
		AccessoryId.LOL_LEESIN:
			return {
				"id": AccessoryId.LOL_LEESIN,
				"universe": "롤(LoL)",
				"category": "롤·수도승",
				"name": "용의 분노 (리 신)",
				"short": "리신",
				"hotkey": "LoL",
				"mp_cost": 28.0,
				"dash_mp_cost": 23.0,
				"air_mp_cost": 23.0,
				"aim_weak_mp_cost": 12.0,
				"aim_strong_mp_cost": 20.0,
				"color": Color(1.0, 0.46, 0.10),
				"stat_mod": {"str": 4, "tec": 2, "spd": 4, "jmp": 2, "def": 2},
				"desc": "[롤·리 신] 붉은 안대+용기운 붕대! Z+C 음파(적중 표식)→재입력 공명의 일격 / Z+X 폭풍·무력화(3초 40% 슬로우) / Z+XC 용의 분노(초강력 링아웃+경로 충돌)!",
			}
		AccessoryId.LOL_ZED:
			return {
				"id": AccessoryId.LOL_ZED,
				"universe": "롤(LoL)",
				"category": "롤·그림자단",
				"name": "그림자 (제드)",
				"short": "제드",
				"hotkey": "LoL",
				"mp_cost": 30.0,
				"dash_mp_cost": 23.0,
				"air_mp_cost": 23.0,
				"aim_weak_mp_cost": 10.0,
				"aim_strong_mp_cost": 20.0,
				"color": Color(0.88, 0.16, 0.46),
				"stat_mod": {"str": 5, "tec": 4, "spd": 4, "jmp": 1, "def": 3},
				"desc": "[롤·제드] 붉은 바이저 투구+쌍표창칼! Z+C 예리한 표창 3연발 / Z+X 그림자 베기 / Z+XC 죽음의 표식(X자 3방향 일섬)!",
			}
		AccessoryId.LOL_LUX:
			return {
				"id": AccessoryId.LOL_LUX,
				"universe": "롤(LoL)",
				"category": "롤·데마시아",
				"name": "최후의 섬광 (럭스)",
				"short": "럭스",
				"hotkey": "LoL",
				"mp_cost": 42.0,
				"dash_mp_cost": 28.0,
				"air_mp_cost": 28.0,
				"aim_weak_mp_cost": 18.0,
				"aim_strong_mp_cost": 27.0,
				"color": Color(1.0, 0.92, 0.35),
				"stat_mod": {"str": 0, "tec": 4, "spd": 0, "jmp": 1, "def": -1},
				"desc": "[롤·럭스] 황금 티아라+별빛 지팡이! Z+C 빛의 속박(고정!) / Z+X 광휘의 특이점 / Z+XC 최후의 섬광(14m 관통 레이저)!",
			}
		AccessoryId.OP_KAIDO:
			return {
				"id": AccessoryId.OP_KAIDO,
				"universe": "원피스",
				"category": "원피스·사황",
				"name": "백수 카이도우 (팔재계)",
				"short": "카이도우",
				"hotkey": "OP",
				"mp_cost": 34.0,
				"dash_mp_cost": 25.0,
				"air_mp_cost": 25.0,
				"aim_weak_mp_cost": 14.0,
				"aim_strong_mp_cost": 22.0,
				"color": Color(0.58, 0.16, 0.96),
				"stat_mod": {"str": 1, "tec": 0, "spd": -1, "jmp": 0, "def": 0},
				"desc": "[원피스·사황 카이도우] 팔재계+용뿔! Z+C 보로브레스 / Z+X 괴풍 / D+XC 라그나로크 / V+XC 용권괴풍 / Z+XC 화룡대거 / Q 청룡각성!",
			}
	return {}

static func get_awakening_info(acc_id: AccessoryId) -> Dictionary:
	match acc_id:
		AccessoryId.RASENGAN_SCROLL:
			return {"form": "kurama_9tails", "title": "구미 차크라 모드 각성!!", "color": Color(1.0, 0.56, 0.08)}
		AccessoryId.OP_KAIDO:
			return {"form": "drake_dragon", "title": "1단계 각성 · 완전 청룡 용폼!!", "color": Color(0.12, 0.78, 0.92)}
		AccessoryId.RUBBER_FIST:
			return {"form": "gear5_nika", "title": "기어 5 · 태양신 니카 각성!!", "color": Color(0.98, 0.99, 1.0)}
		AccessoryId.NARUTO_ITACHI:
			return {"form": "susanoo", "title": "만화경 · 스사노오 각성!!", "color": Color(1.0, 0.36, 0.08)}
		AccessoryId.ADMIRAL_MAGMA:
			return {"form": "admiral_logia", "title": "마그마 대분화 각성!!", "color": Color(1.0, 0.24, 0.03)}
		AccessoryId.ADMIRAL_ICE:
			return {"form": "admiral_logia", "title": "절대영도 빙하 각성!!", "color": Color(0.45, 0.94, 1.0)}
		AccessoryId.ADMIRAL_LIGHT:
			return {"form": "admiral_logia", "title": "팔척경 광속 각성!!", "color": Color(1.0, 0.90, 0.18)}
		AccessoryId.LOL_YASUO:
			return {"form": "lol_ascended", "title": "어둠의 인도자 야스오 각성!!", "color": Color(1.0, 0.32, 0.08)}
		AccessoryId.LOL_LEESIN:
			return {"form": "lol_ascended", "title": "폭풍용 리 신 각성!!", "color": Color(0.22, 0.78, 1.0)}
		AccessoryId.LOL_ZED:
			return {"form": "lol_ascended", "title": "은하계 학살자 제드 각성!!", "color": Color(0.68, 0.22, 1.0)}
		AccessoryId.LOL_LUX:
			return {"form": "lol_ascended", "title": "우주 · 원소술사 럭스 각성!!", "color": Color(0.98, 0.88, 0.42)}
		AccessoryId.FLAME_GAUNTLET:
			return {"form": "haki_emperor", "title": "대염제 각성!!", "color": Color(1.0, 0.34, 0.06)}
		AccessoryId.WIND_KATANA:
			return {"form": "haki_emperor", "title": "아수라 삼도류 각성!!", "color": Color(0.22, 0.96, 0.58)}
		AccessoryId.OP_SHANKS:
			return {"form": "haki_emperor", "title": "패왕색 각성!!", "color": Color(0.96, 0.12, 0.24)}
		AccessoryId.OP_LAW:
			return {"form": "haki_emperor", "title": "K-ROOM 각성!!", "color": Color(0.22, 0.94, 1.0)}
		AccessoryId.NARUTO_PAIN:
			return {"form": "rinnegan_six", "title": "윤회안 육도 각성!!", "color": Color(0.72, 0.38, 1.0)}
		AccessoryId.LIGHTNING_CLAW:
			return {"form": "curse_mark", "title": "주인 2단계 각성!!", "color": Color(0.32, 0.80, 1.0)}
		AccessoryId.GRAVITY_HAMMER:
			return {"form": "haki_emperor", "title": "패왕 중력 각성!!", "color": Color(0.26, 0.86, 1.0)}
		_:
			return {"form": "haki_emperor", "title": "오버드라이브 각성!!", "color": Color(0.20, 0.90, 1.0)}

static func _load_awakened_module(path: String) -> Variant:
	if _awakened_scripts_cache.has(path):
		return _awakened_scripts_cache[path]
	if not ResourceLoader.exists(path):
		return null
	var scr: Variant = load(path)
	if scr != null:
		_awakened_scripts_cache[path] = scr
	return scr

static func get_awakened_moves(acc_id: int) -> Dictionary:
	if _awakened_moves_cache.has(acc_id):
		return _awakened_moves_cache[acc_id]
	for path in _AWAKENED_MODULE_PATHS:
		var mod: Variant = _load_awakened_module(path)
		if mod != null and mod.has_method("get_awakened_moves"):
			var moves: Dictionary = mod.get_awakened_moves(acc_id)
			if not moves.is_empty():
				_awakened_moves_cache[acc_id] = moves
				return moves
	return {}

static func get_loaded_awakened_accessory_ids() -> Array[int]:
	var ids: Array[int] = []
	for a_id in get_all_accessory_ids():
		if not get_awakened_moves(int(a_id)).is_empty():
			ids.append(int(a_id))
	return ids

static func _get_normal_special_labels(acc_id: int) -> Dictionary:
	match acc_id:
		AccessoryId.FLAME_GAUNTLET:
			return {"a_s": "화권!", "a_b": "염계 · 화염 기둥!", "a_x": "대염제!", "d_x": "이럽션 브레이크!", "j_x": "메테오 크래시!"}
		AccessoryId.CYBER_BLADE:
			return {"a_s": "사이버 대거 2연사!", "a_b": "크로스 레이저!", "a_x": "사이버 검기 참격", "d_x": "플래시 팬텀 일섬!", "j_x": "사이버 레인!"}
		AccessoryId.GRAVITY_HAMMER:
			return {"a_s": "중력장 끌어당기기!", "a_b": "그라비티 스매시!", "a_x": "그라비티 크러시!", "d_x": "해머 사이클론!", "j_x": "메테오 해머!"}
		AccessoryId.LIGHTNING_CLAW:
			return {"a_s": "비뢰신 · 순간이동 습격!", "a_b": "치도리 · 뇌절 관통!", "a_x": "기린 낙뢰!", "d_x": "뇌전 섬광 돌진!", "j_x": "천뢰 · 기린 낙하!"}
		AccessoryId.WIND_KATANA:
			return {"a_s": "삼도류 · 108번뇌봉!", "a_b": "삼도류 · 용권!", "a_x": "삼도류 오의 · 삼천세계!", "d_x": "아수라 · 일무은!", "j_x": "삼도류 · 호랑이 사냥!"}
		AccessoryId.RUBBER_FIST:
			return {"a_s": "고무고무 피스톨!", "a_b": "고무고무 바주카!", "a_x": "고무고무 제트 개틀링!", "d_x": "기어2 제트 블릿!", "j_x": "고무고무 거인 도끼!"}
		AccessoryId.RASENGAN_SCROLL:
			return {"a_s": "그림자 분신 연격!", "a_b": "나선환!", "a_x": "풍둔 · 나선수리검!", "d_x": "선법 · 대옥 나선환!", "j_x": "대옥 나선환 강하!"}
		AccessoryId.ADMIRAL_MAGMA:
			return {"a_s": "명구!", "a_b": "대분화!", "a_x": "유성화산!", "d_x": "명구 · 용암 쇄도!", "j_x": "용암 유성 강하!"}
		AccessoryId.ADMIRAL_ICE:
			return {"a_s": "아이스 파르티잔 5연창!", "a_b": "아이스 타임 (빙결)!", "a_x": "아이스 에이지!", "d_x": "아이스 타임 캡슐 쇄도!", "j_x": "빙하 강하!"}
		AccessoryId.ADMIRAL_LIGHT:
			return {"a_s": "야타의 거울 · 광속 킥!", "a_b": "천총운검!", "a_x": "야사카니의 곡옥!", "d_x": "빛의 속도로 차여본 적 있나?", "j_x": "팔척경 곡옥 폭격!"}
		AccessoryId.OP_LAW:
			return {"a_s": "ROOM · 샴블즈!", "a_b": "라디오 나이프!", "a_x": "ROOM · 감마 나이프!", "d_x": "인젝션 샷 (Injection Shot)!", "j_x": "ROOM · 택트 (TAKT) 낙하!"}
		AccessoryId.OP_SHANKS:
			return {"a_s": "패기 섬광참!", "a_b": "패왕색 위압!", "a_x": "신피 · 카무사리!", "d_x": "그리폰 패기 일섬!", "j_x": "패왕의 천격!"}
		AccessoryId.NARUTO_ITACHI:
			return {"a_s": "화둔 · 호화구의 술!", "a_b": "아마테라스 (흑염)!", "a_x": "스사노오 · 토츠카의 검!", "d_x": "환술 · 까마귀 섬광 베기!", "j_x": "카라스 분신 · 아마테라스!"}
		AccessoryId.NARUTO_PAIN:
			return {"a_s": "만상천인 (끌어당기기)!", "a_b": "신라천정!", "a_x": "지폭천성!", "d_x": "수라도 · 로켓 돌진!", "j_x": "천도 · 신라천정 강하!"}
		AccessoryId.LOL_YASUO:
			return {"a_s": "강철 폭풍 (회오리)!", "a_b": "질풍검 관통!", "a_x": "최후의 숨결 (Last Breath)!", "d_x": "질풍 돌진 베기!", "j_x": "질풍검 · 에어블레이드!"}
		AccessoryId.LOL_LEESIN:
			return {"a_s": "음파 (Sonic Wave)!", "a_b": "폭풍 · 무력화!", "a_x": "용의 분노 (Dragon's Rage)!", "d_x": "방호 · 폭풍 연격!", "j_x": "공명의 일격 · 강하!"}
		AccessoryId.LOL_ZED:
			return {"a_s": "예리한 표창 3연발!", "a_b": "그림자 베기!", "a_x": "죽음의 표식 (Death Mark)!", "d_x": "살아있는 그림자 일섬!", "j_x": "그림자 분신 급습!"}
		AccessoryId.LOL_LUX:
			return {"a_s": "빛의 속박!", "a_b": "광휘의 특이점!", "a_x": "최후의 섬광 (Final Spark)!", "d_x": "광채 섬광 돌진!", "j_x": "광휘의 폭발 강하!"}
		AccessoryId.OP_KAIDO:
			return {"a_s": "열식 보로 브레스!", "a_b": "괴풍 (Demolition Gust)!", "a_x": "화룡대거 · 승룡화염!", "d_x": "인수형 · 고우세이 라그나라쿠!", "j_x": "괴풍 · 용권!"}
	return {"a_s": "견제 필살기", "a_b": "강력 브레이크", "a_x": "초필살기", "d_x": "대시 필살기", "j_x": "공중 필살기"}

static func get_active_special_labels(acc_id: int, is_awakened: bool) -> Dictionary:
	var base := _get_normal_special_labels(acc_id)
	if not is_awakened:
		return base.duplicate()
	var awk_moves := get_awakened_moves(acc_id)
	var out: Dictionary = {}
	for slot in ["a_s", "a_b", "a_x", "d_x", "j_x"]:
		var lbl := ""
		if awk_moves.has(slot) and awk_moves[slot] is Dictionary:
			var mv: Dictionary = awk_moves[slot]
			lbl = str(mv.get("label", mv.get("name", "")))
		if lbl == "":
			lbl = "[각성] " + str(base.get(slot, slot))
		elif not lbl.begins_with("[각성]"):
			lbl = "[각성] " + lbl
		out[slot] = lbl
	return out

static func _make_move(
	id: String,
	label: String,
	damage: float,
	windup: float,
	active: float,
	recovery: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	radius: float,
	is_strong_mp: bool,
	opens_chase: bool,
	spawns_projectile: bool,
	fx_color: Color,
	hits: int = 1,
	gains_mp: bool = true,
	motion_style: String = "",
	emit_socket: String = "right_hand",
	step_in_impulse: float = -1.0,
	hit_reaction_kind: String = "light"
) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"damage": damage,
		"windup": windup,
		"active": active,
		"recovery": recovery,
		"kb_horiz": kb_horiz,
		"kb_vert": kb_vert,
		"hitstun": hitstun,
		"radius": radius,
		"is_strong_mp": is_strong_mp,
		"opens_chase": opens_chase,
		"spawns_projectile": spawns_projectile,
		"fx_color": fx_color,
		"hits": hits,
		"gains_mp": gains_mp,
		"motion_style": motion_style,
		"emit_socket": emit_socket,
		"step_in_impulse": step_in_impulse,
		"hit_reaction_kind": hit_reaction_kind,
	}
