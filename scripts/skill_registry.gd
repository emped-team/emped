class_name SkillRegistry
extends RefCounted

## Decoupled Special Skill Registry (Wave 10A).
## Extracts all 19 mercenary special moves (a_s/Z+C, a_b/Z+X, a_x/Z+XC, d_x/D+XC, j_x/V+XC)
## completely independent of character body/rig appearance (accessory_id).
## All labels use pure Korean/ASCII (zero CJK Hanja for WebGL2 NanumGothic safety).

const SLOTS: Array[String] = ["a_s", "a_b", "a_x", "d_x", "j_x"]

const ACC_MP_COSTS := {
	0: {"a_s": 16.0, "a_b": 26.0, "a_x": 40.0, "d_x": 28.0, "j_x": 28.0},
	1: {"a_s": 10.0, "a_b": 20.0, "a_x": 28.0, "d_x": 23.0, "j_x": 22.0},
	2: {"a_s": 12.0, "a_b": 22.0, "a_x": 30.0, "d_x": 24.0, "j_x": 24.0},
	3: {"a_s": 14.0, "a_b": 20.0, "a_x": 28.0, "d_x": 23.0, "j_x": 23.0},
	4: {"a_s": 12.0, "a_b": 18.0, "a_x": 28.0, "d_x": 24.0, "j_x": 24.0},
	5: {"a_s": 12.0, "a_b": 22.0, "a_x": 30.0, "d_x": 24.0, "j_x": 24.0},
	6: {"a_s": 12.0, "a_b": 20.0, "a_x": 30.0, "d_x": 24.0, "j_x": 24.0},
	7: {"a_s": 13.0, "a_b": 22.0, "a_x": 32.0, "d_x": 25.0, "j_x": 25.0},
	8: {"a_s": 16.0, "a_b": 28.0, "a_x": 40.0, "d_x": 28.0, "j_x": 28.0},
	9: {"a_s": 14.0, "a_b": 20.0, "a_x": 28.0, "d_x": 23.0, "j_x": 23.0},
	10: {"a_s": 14.0, "a_b": 20.0, "a_x": 30.0, "d_x": 24.0, "j_x": 24.0},
	11: {"a_s": 12.0, "a_b": 22.0, "a_x": 30.0, "d_x": 24.0, "j_x": 24.0},
	12: {"a_s": 16.0, "a_b": 27.0, "a_x": 40.0, "d_x": 28.0, "j_x": 28.0},
	13: {"a_s": 18.0, "a_b": 28.0, "a_x": 40.0, "d_x": 28.0, "j_x": 28.0},
	14: {"a_s": 12.0, "a_b": 18.0, "a_x": 30.0, "d_x": 24.0, "j_x": 24.0},
	15: {"a_s": 12.0, "a_b": 20.0, "a_x": 28.0, "d_x": 23.0, "j_x": 23.0},
	16: {"a_s": 10.0, "a_b": 20.0, "a_x": 30.0, "d_x": 23.0, "j_x": 23.0},
	17: {"a_s": 18.0, "a_b": 27.0, "a_x": 42.0, "d_x": 28.0, "j_x": 28.0},
	18: {"a_s": 14.0, "a_b": 22.0, "a_x": 34.0, "d_x": 25.0, "j_x": 25.0},
}

static var _initialized: bool = false
static var _slot_table: Dictionary = {} # acc_id -> {slot_key -> Dictionary}
static var _by_id: Dictionary = {} # skill_id -> Dictionary
static var _id_order: Array[String] = []
static var _catalog_by_slot: Dictionary = {} # slot_key -> Array[Dictionary]


static func _make_special(
	acc_id: int,
	slot_key: String,
	id: String,
	special_mode: String,
	label: String,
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
	var cost_tbl: Dictionary = ACC_MP_COSTS.get(acc_id, ACC_MP_COSTS[2])
	var default_cost := float(cost_tbl.get(slot_key, 24.0))
	var mv := {
		"id": id,
		"label": label,
		"slot": slot_key,
		"source_accessory_id": acc_id,
		"special_mode": special_mode,
		"damage": damage,
		"mp_cost": float(opts.get("mp_cost", default_cost)),
		"windup": windup,
		"active": active,
		"recovery": recovery,
		"kb_horiz": kb_horiz,
		"kb_vert": kb_vert,
		"hitstun": hitstun,
		"radius": radius,
		"is_strong_mp": false,
		"gains_mp": false,
		"is_special_skill": true,
		"opens_chase": bool(opts.get("opens_chase", false)),
		"spawns_projectile": bool(opts.get("spawns_projectile", false)),
		"fx_color": fx_color,
	}
	if opts.has("breaks_guard"):
		mv["breaks_guard"] = bool(opts["breaks_guard"])
	if opts.has("causes_knockdown"):
		mv["causes_knockdown"] = bool(opts["causes_knockdown"])
	if opts.has("kneel_stagger"):
		mv["kneel_stagger"] = bool(opts["kneel_stagger"])
	if opts.has("fighter_hit_reaction"):
		mv["fighter_hit_reaction"] = str(opts["fighter_hit_reaction"])
	if opts.has("hitbox_shape"):
		mv["hitbox_shape"] = str(opts["hitbox_shape"])
	if opts.has("melee_line_width"):
		mv["melee_line_width"] = float(opts["melee_line_width"])
	return mv


static func _register(mv: Dictionary, primary_slot: bool = true) -> void:
	var acc_id := int(mv["source_accessory_id"])
	var slot_key := str(mv["slot"])
	var id := str(mv["id"])
	if primary_slot:
		if not _slot_table.has(acc_id):
			_slot_table[acc_id] = {}
		(_slot_table[acc_id] as Dictionary)[slot_key] = mv
	_by_id[id] = mv
	if not (id in _id_order):
		_id_order.append(id)
	if not _catalog_by_slot.has(slot_key):
		_catalog_by_slot[slot_key] = []
	(_catalog_by_slot[slot_key] as Array).append(mv)


static func _ensure_registry() -> void:
	if _initialized:
		return
	_initialized = true
	_slot_table.clear()
	_by_id.clear()
	_id_order.clear()
	_catalog_by_slot.clear()

	# 0: FLAME_GAUNTLET (에이스)
	_register(_make_special(0, "a_s", "a_s_fireball", "aim_fireball", "화권!", 5.2, 0.11, 0.18, 0.24, 14.5, 3.5, 0.62, 2.4, Color(1.0, 0.38, 0.08)))
	_register(_make_special(0, "a_b", "a_b_storm", "aim_flame_storm", "염계 · 화염 기둥!", 5.6, 0.14, 0.20, 0.30, 8.0, 11.5, 0.88, 3.2, Color(1.0, 0.32, 0.08), {"opens_chase": true, "causes_knockdown": true}))
	_register(_make_special(0, "a_x", "z_flame", "flame_rush", "화염 돌진 연타", 11.6, 0.10, 0.36, 0.25, 17.5, 5.5, 0.75, 2.1, Color(1.0, 0.35, 0.08), {"causes_knockdown": true}))
	_register(_make_special(0, "a_x", "z_emperor", "flame_emperor", "대염제!", 12.8, 0.20, 0.24, 0.34, 21.0, 8.5, 1.0, 4.6, Color(1.0, 0.36, 0.06), {"breaks_guard": true, "causes_knockdown": true}), false)
	_register(_make_special(0, "d_x", "d_z_eruption", "flame_eruption", "이럽션 브레이크!", 5.8, 0.08, 0.36, 0.28, 17.0, 6.4, 0.82, 2.4, Color(1.0, 0.42, 0.08), {"causes_knockdown": true}))
	_register(_make_special(0, "j_x", "j_z_meteor", "flame_meteor", "메테오 크래시!", 6.0, 0.10, 0.65, 0.34, 18.5, 7.2, 0.88, 4.2, Color(1.0, 0.28, 0.06), {"causes_knockdown": true}))

	# 1: CYBER_BLADE (사이버)
	_register(_make_special(1, "a_s", "a_s_twin", "aim_cyber_twin", "사이버 대거 2연사!", 5.2, 0.08, 0.22, 0.22, 9.5, 2.4, 0.45, 2.0, Color(0.2, 0.92, 1.0)))
	_register(_make_special(1, "a_b", "a_b_laser", "aim_cyber_laser", "크로스 레이저!", 5.8, 0.15, 0.18, 0.30, 15.5, 3.6, 0.72, 2.2, Color(0.15, 0.98, 1.0), {"breaks_guard": true}))
	_register(_make_special(1, "a_x", "z_cyber", "cyber_slash", "사이버 검기 참격", 11.2, 0.14, 0.20, 0.28, 16.5, 4.2, 0.70, 2.9, Color(0.20, 0.88, 1.0), {"spawns_projectile": true, "causes_knockdown": true}))
	_register(_make_special(1, "d_x", "d_z_phantom", "cyber_phantom", "플래시 팬텀 일섬!", 5.6, 0.08, 0.18, 0.30, 17.5, 5.4, 0.85, 3.2, Color(0.15, 0.95, 1.0), {"causes_knockdown": true}))
	_register(_make_special(1, "j_x", "j_z_rain", "cyber_rain", "사이버 레인!", 5.4, 0.10, 0.22, 0.26, 14.0, 3.5, 0.62, 2.2, Color(0.20, 0.92, 1.0), {"causes_knockdown": false}))

	# 2: GRAVITY_HAMMER (사황 해머)
	_register(_make_special(2, "a_s", "a_s_pull", "aim_gravity_pull", "중력장 끌어당기기!", 4.5, 0.12, 0.18, 0.26, 11.0, 3.2, 0.62, 6.5, Color(0.75, 0.3, 1.0)))
	_register(_make_special(2, "a_b", "a_b_smash", "aim_gravity_smash", "그라비티 스매시!", 6.0, 0.18, 0.20, 0.34, 17.5, 6.2, 0.88, 3.8, Color(0.8, 0.25, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(2, "a_x", "z_hammer", "aim_gravity_smash", "그라비티 크러시!", 12.0, 0.16, 0.22, 0.34, 18.5, 7.2, 0.92, 4.2, Color(0.82, 0.28, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(2, "d_x", "d_z_cyclone", "hammer_cyclone", "해머 사이클론!", 6.2, 0.08, 0.42, 0.28, 17.5, 6.0, 0.82, 3.0, Color(0.78, 0.32, 1.0), {"causes_knockdown": true}))
	_register(_make_special(2, "j_x", "j_z_hammer", "gravity_meteor_slam", "메테오 해머!", 6.2, 0.12, 0.65, 0.36, 18.5, 7.5, 0.92, 4.5, Color(0.75, 0.25, 1.0), {"causes_knockdown": true}))

	# 3: LIGHTNING_CLAW (사스케)
	_register(_make_special(3, "a_s", "a_s_hiraishin", "aim_hiraishin", "비뢰신 · 순간이동 습격!", 5.0, 0.08, 0.18, 0.22, 8.0, 4.2, 0.65, 2.4, Color(1.0, 0.88, 0.22), {"opens_chase": true}))
	_register(_make_special(3, "a_b", "a_b_chidori", "aim_chidori", "치도리 · 뇌절 관통!", 6.0, 0.10, 0.22, 0.28, 16.5, 5.0, 0.88, 2.8, Color(0.28, 0.82, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(3, "a_x", "z_kirin", "lightning_kirin", "기린 낙뢰!", 12.2, 0.16, 0.22, 0.34, 17.0, 8.0, 0.95, 3.6, Color(0.35, 0.82, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(3, "d_x", "d_z_lightning", "sasuke_lightning_dash", "뇌전 섬광 돌진!", 5.8, 0.07, 0.20, 0.28, 16.5, 5.5, 0.88, 3.2, Color(0.28, 0.78, 1.0), {"causes_knockdown": true}))
	_register(_make_special(3, "j_x", "j_z_thunder", "sasuke_chidori_dive", "천뢰 · 기린 낙하!", 6.0, 0.10, 0.65, 0.32, 16.5, 6.5, 0.90, 4.2, Color(0.28, 0.78, 1.0), {"causes_knockdown": true}))

	# 4: WIND_KATANA (조로)
	_register(_make_special(4, "a_s", "a_s_pound", "aim_zoro_pound", "삼도류 · 108번뇌봉!", 5.2, 0.10, 0.18, 0.24, 11.5, 4.0, 0.62, 2.4, Color(0.22, 0.94, 0.62)))
	_register(_make_special(4, "a_b", "a_b_tatsumaki", "aim_zoro_tatsumaki", "삼도류 · 용권!", 5.6, 0.12, 0.20, 0.28, 7.0, 12.2, 0.92, 3.4, Color(0.22, 0.94, 0.62), {"opens_chase": true, "causes_knockdown": true}))
	_register(_make_special(4, "a_x", "z_sanzen", "ronin_triple_horizon", "삼도류 오의 · 삼천세계!", 12.2, 0.14, 0.22, 0.30, 19.5, 6.8, 0.96, 3.6, Color(0.22, 0.94, 0.62), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(4, "d_x", "d_z_asura", "ronin_tempest_dash", "아수라 · 일무은!", 6.0, 0.07, 0.20, 0.28, 17.5, 5.8, 0.90, 3.4, Color(0.22, 0.96, 0.62), {"causes_knockdown": true}))
	_register(_make_special(4, "j_x", "j_z_wind", "ronin_fang_cleave", "삼도류 · 호랑이 사냥!", 5.8, 0.10, 0.65, 0.30, 17.0, 6.5, 0.88, 4.2, Color(0.22, 0.94, 0.62), {"causes_knockdown": true}))

	# 5: RUBBER_FIST (루피)
	_register(_make_special(5, "a_s", "a_s_pistol", "aim_rubber_pistol", "고무고무 피스톨!", 5.2, 0.11, 0.20, 0.26, 3.8, 1.4, 0.72, 1.8, Color(0.96, 0.18, 0.24), {"hitbox_shape": "line_stretch", "melee_line_width": 0.62}))
	_register(_make_special(5, "a_b", "a_b_bazooka", "aim_rubber_bazooka", "고무고무 바주카!", 6.2, 0.15, 0.22, 0.32, 8.2, 4.2, 0.90, 2.2, Color(0.96, 0.18, 0.24), {"breaks_guard": true, "causes_knockdown": true, "hitbox_shape": "line_stretch", "melee_line_width": 0.72}))
	_register(_make_special(5, "a_x", "z_gatling", "rubber_gatling", "고무고무 제트 개틀링!", 11.5, 0.11, 0.44, 0.30, 18.5, 5.8, 0.86, 2.2, Color(0.96, 0.18, 0.24), {"causes_knockdown": true, "hitbox_shape": "line_stretch", "melee_line_width": 0.70}))
	_register(_make_special(5, "d_x", "d_z_jet", "elastic_jet_lance", "기어2 제트 블릿!", 5.8, 0.09, 0.20, 0.30, 6.2, 3.6, 0.86, 2.1, Color(0.95, 0.18, 0.24), {"causes_knockdown": true}))
	_register(_make_special(5, "j_x", "j_z_axe", "elastic_titan_axe", "고무고무 거인 도끼!", 6.2, 0.11, 0.62, 0.34, 5.5, 4.4, 0.90, 2.5, Color(0.95, 0.18, 0.24), {"causes_knockdown": true}))

	# 6: RASENGAN_SCROLL (나루토)
	_register(_make_special(6, "a_s", "a_s_clone", "aim_shadow_clone", "그림자 분신 연격!", 5.0, 0.09, 0.22, 0.22, 10.5, 4.5, 0.66, 2.8, Color(1.0, 0.56, 0.14), {"opens_chase": true}))
	_register(_make_special(6, "a_b", "a_b_rasengan", "aim_rasengan", "나선환!", 6.0, 0.11, 0.24, 0.30, 19.5, 6.2, 0.90, 2.9, Color(0.28, 0.84, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(6, "a_x", "z_rasenshuriken", "rasenshuriken", "풍둔 · 나선수리검!", 12.6, 0.18, 0.24, 0.34, 18.5, 8.0, 1.0, 4.6, Color(0.32, 0.90, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(6, "a_x", "z_bijuu_beam", "spiral_beast_beam", "구미 · 미수옥 브레스!", 13.8, 0.18, 0.26, 0.36, 21.5, 8.2, 1.05, 4.8, Color(1.0, 0.42, 0.08), {"breaks_guard": true, "causes_knockdown": true}), false)
	_register(_make_special(6, "d_x", "d_z_rasengan", "spiral_twin_vortex", "선법 · 대옥 나선환!", 6.2, 0.09, 0.24, 0.28, 19.0, 6.8, 0.95, 3.2, Color(0.28, 0.84, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(6, "j_x", "j_z_oodama", "spiral_mega_drop", "대옥 나선환 강하!", 6.2, 0.10, 0.65, 0.34, 18.0, 7.2, 0.92, 4.4, Color(0.28, 0.84, 1.0), {"breaks_guard": true, "causes_knockdown": true}))

	# 7: ADMIRAL_MAGMA (아카이누)
	_register(_make_special(7, "a_s", "a_s_meigo", "aim_magma_meigo", "명구!", 5.8, 0.11, 0.20, 0.24, 16.0, 4.2, 0.70, 2.6, Color(1.0, 0.24, 0.04)))
	_register(_make_special(7, "a_b", "a_b_eruption", "aim_magma_eruption", "대분화!", 6.4, 0.15, 0.22, 0.32, 21.5, 6.8, 0.94, 3.4, Color(1.0, 0.22, 0.03), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(7, "a_x", "z_ryusei", "magma_meteor_rain", "유성화산!", 12.2, 0.14, 0.56, 0.32, 16.5, 6.8, 0.92, 4.5, Color(1.0, 0.24, 0.03), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(7, "d_x", "d_z_hound", "magma_hound_dash", "명구 · 용암 쇄도!", 6.2, 0.08, 0.22, 0.30, 18.5, 6.2, 0.92, 3.4, Color(1.0, 0.24, 0.04), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(7, "j_x", "j_z_magma", "magma_crimson_drop", "용암 유성 강하!", 6.4, 0.10, 0.65, 0.34, 19.0, 7.5, 0.94, 4.6, Color(1.0, 0.22, 0.03), {"breaks_guard": true, "causes_knockdown": true}))

	# 8: ADMIRAL_ICE (아오키지)
	_register(_make_special(8, "a_s", "a_s_partisan", "aim_ice_partisan", "아이스 파르티잔 5연창!", 4.8, 0.09, 0.18, 0.24, 10.5, 2.8, 0.52, 2.2, Color(0.50, 0.95, 1.0)))
	_register(_make_special(8, "a_b", "a_b_icetime", "aim_ice_time", "아이스 타임 (빙결)!", 4.8, 0.10, 0.24, 0.26, 2.0, 0.5, 1.80, 3.2, Color(0.55, 0.96, 1.0), {"breaks_guard": true, "causes_knockdown": false}))
	_register(_make_special(8, "a_x", "z_iceage", "ice_age", "아이스 에이지!", 11.4, 0.16, 0.24, 0.32, 4.5, 2.0, 1.65, 5.0, Color(0.52, 0.96, 1.0), {"breaks_guard": true, "causes_knockdown": false}))
	_register(_make_special(8, "d_x", "d_z_ice_capsule", "ice_capsule_dash", "아이스 타임 캡슐 쇄도!", 5.4, 0.08, 0.22, 0.28, 9.0, 4.0, 1.45, 3.4, Color(0.55, 0.96, 1.0), {"breaks_guard": true, "causes_knockdown": false}))
	_register(_make_special(8, "j_x", "j_z_ice", "ice_glacier_drop", "빙하 강하!", 5.6, 0.10, 0.65, 0.32, 14.0, 6.0, 0.95, 4.4, Color(0.55, 0.96, 1.0), {"breaks_guard": true, "causes_knockdown": false}))

	# 9: ADMIRAL_LIGHT (키자루)
	_register(_make_special(9, "a_s", "a_s_yata", "aim_light_yata", "야타의 거울 · 광속 킥!", 5.2, 0.07, 0.18, 0.22, 15.5, 4.8, 0.72, 2.8, Color(1.0, 0.90, 0.20), {"opens_chase": true}))
	_register(_make_special(9, "a_b", "a_b_murakumo", "aim_light_sword", "천총운검!", 5.8, 0.08, 0.26, 0.26, 17.5, 5.5, 0.88, 3.2, Color(1.0, 0.90, 0.18), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(9, "a_x", "z_yasakani", "light_yasakani", "야사카니의 곡옥!", 12.0, 0.14, 0.54, 0.30, 16.5, 6.0, 0.88, 4.4, Color(1.0, 0.90, 0.18), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(9, "d_x", "d_z_light_kick", "light_kick_beam", "빛의 속도로 차여본 적 있나?", 5.8, 0.06, 0.20, 0.28, 18.5, 6.0, 0.90, 3.2, Color(1.0, 0.92, 0.22), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(9, "j_x", "j_z_yasakani", "light_yasakani", "팔척경 곡옥 폭격!", 6.0, 0.10, 0.52, 0.28, 16.0, 5.5, 0.85, 4.2, Color(1.0, 0.90, 0.18), {"breaks_guard": true, "causes_knockdown": true}))

	# 10: OP_LAW (로우)
	_register(_make_special(10, "a_s", "a_s_shambles", "aim_law_shambles", "ROOM · 샴블즈!", 5.2, 0.10, 0.20, 0.28, 0.8, 1.0, 0.80, 2.1, Color(0.24, 0.92, 1.0), {"opens_chase": true}))
	_register(_make_special(10, "a_b", "a_b_radio", "aim_law_radio", "라디오 나이프 (앰퓨테이트)!", 5.8, 0.11, 0.22, 0.30, 5.6, 3.6, 0.86, 2.0, Color(0.20, 1.0, 0.74), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(10, "a_x", "z_gamma", "law_gamma_knife", "ROOM · 감마 나이프!", 12.4, 0.16, 0.24, 0.34, 18.5, 6.5, 0.98, 3.1, Color(0.20, 1.0, 0.70), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(10, "d_x", "d_z_injection", "law_takt_surge", "인젝션 샷 (Injection Shot)!", 6.0, 0.10, 0.20, 0.30, 6.4, 3.8, 0.88, 2.2, Color(0.22, 0.96, 0.80), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(10, "j_x", "j_z_takt", "law_takt_air", "ROOM · 택트 (TAKT) 낙하!", 6.0, 0.11, 0.62, 0.34, 5.2, 5.6, 0.90, 2.7, Color(0.20, 1.0, 0.72), {"breaks_guard": true, "causes_knockdown": true}))

	# 11: OP_SHANKS (샹크스)
	_register(_make_special(11, "a_s", "a_s_shanks_slash", "aim_shanks_slash", "패기 섬광참!", 5.2, 0.11, 0.20, 0.28, 3.4, 1.2, 0.72, 1.9, Color(0.96, 0.12, 0.22)))
	_register(_make_special(11, "a_b", "a_b_shanks_haki", "aim_shanks_haki", "패왕색 위압!", 5.6, 0.12, 0.20, 0.30, 0.35, 0.0, 0.88, 2.7, Color(0.92, 0.08, 0.20), {"breaks_guard": true, "causes_knockdown": false, "kneel_stagger": true, "fighter_hit_reaction": "kneel"}))
	_register(_make_special(11, "a_x", "z_kamusari", "shanks_kamusari", "신피 · 카무사리!", 12.8, 0.14, 0.22, 0.36, 20.5, 6.2, 1.0, 2.5, Color(1.0, 0.12, 0.25), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(11, "d_x", "d_z_gryphon", "shanks_charge", "그리폰 패기 일섬!", 6.2, 0.10, 0.20, 0.30, 6.8, 3.8, 0.90, 2.2, Color(0.98, 0.12, 0.24), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(11, "j_x", "j_z_haki_dive", "shanks_divine_dive", "패왕의 천격!", 6.2, 0.11, 0.62, 0.34, 6.0, 4.2, 0.92, 2.5, Color(1.0, 0.12, 0.25), {"breaks_guard": true, "causes_knockdown": true}))

	# 12: NARUTO_ITACHI (이타치)
	_register(_make_special(12, "a_s", "a_s_itachi_fireball", "aim_itachi_fireball", "화둔 · 호화구의 술!", 5.4, 0.11, 0.20, 0.24, 15.0, 4.2, 0.68, 2.8, Color(1.0, 0.34, 0.08)))
	_register(_make_special(12, "a_b", "a_b_amaterasu", "aim_itachi_amaterasu", "아마테라스 (흑염)!", 6.0, 0.12, 0.20, 0.30, 12.0, 6.2, 0.94, 3.5, Color(0.95, 0.12, 0.16), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(12, "a_x", "z_susanoo", "raven_colossus", "스사노오 · 토츠카의 검!", 12.8, 0.16, 0.24, 0.34, 21.0, 8.0, 1.0, 4.6, Color(1.0, 0.42, 0.08), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(12, "d_x", "d_z_crow_dash", "raven_crow_dash", "환술 · 까마귀 섬광 베기!", 6.0, 0.08, 0.20, 0.28, 17.5, 6.0, 0.92, 3.4, Color(1.0, 0.28, 0.10), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(12, "j_x", "j_z_crows", "raven_crow_storm", "카라스 분신 · 아마테라스!", 6.0, 0.10, 0.65, 0.32, 16.5, 6.8, 0.94, 4.4, Color(0.95, 0.16, 0.18), {"breaks_guard": true, "causes_knockdown": true}))

	# 13: NARUTO_PAIN (페인)
	_register(_make_special(13, "a_s", "a_s_bansho", "aim_pain_bansho", "만상천인 (끌어당기기)!", 4.8, 0.11, 0.18, 0.24, 12.5, 3.8, 0.68, 5.2, Color(0.68, 0.38, 1.0), {"opens_chase": true}))
	_register(_make_special(13, "a_b", "a_b_shinra", "aim_pain_shinra", "신라천정!", 6.0, 0.12, 0.22, 0.32, 23.0, 7.0, 0.94, 4.8, Color(0.78, 0.58, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(13, "a_x", "z_chibaku", "astra_planetoid", "지폭천성!", 12.6, 0.20, 0.24, 0.36, 19.5, 8.5, 1.0, 4.8, Color(0.68, 0.35, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(13, "d_x", "d_z_pain_asura", "astra_barrage_rush", "수라도 · 로켓 돌진!", 6.0, 0.08, 0.22, 0.30, 18.0, 6.4, 0.90, 3.5, Color(0.68, 0.38, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(13, "j_x", "j_z_shinra", "astra_gravity_drop", "천도 · 신라천정 강하!", 6.2, 0.10, 0.65, 0.34, 19.0, 7.5, 0.95, 4.8, Color(0.72, 0.42, 1.0), {"breaks_guard": true, "causes_knockdown": true}))

	# 14: LOL_YASUO (야스오)
	_register(_make_special(14, "a_s", "a_s_yasuo_q3", "aim_yasuo_q3", "강철 폭풍 (회오리)!", 4.8, 0.10, 0.20, 0.24, 6.5, 11.8, 0.92, 2.4, Color(0.24, 0.92, 1.0), {"opens_chase": true}))
	_register(_make_special(14, "a_b", "a_b_yasuo_e", "aim_yasuo_e", "질풍검 관통!", 5.4, 0.07, 0.20, 0.24, 14.5, 5.2, 0.80, 3.0, Color(0.20, 0.88, 1.0), {"opens_chase": true, "causes_knockdown": true}))
	_register(_make_special(14, "a_x", "z_last_breath", "yasuo_last_breath", "최후의 숨결 (Last Breath)!", 12.2, 0.09, 0.42, 0.30, 17.5, -6.0, 1.0, 3.4, Color(0.25, 0.92, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(14, "d_x", "d_z_gale", "yasuo_gale_dash", "질풍 돌진 베기!", 5.6, 0.07, 0.20, 0.28, 16.5, 6.2, 0.90, 3.3, Color(0.25, 0.92, 1.0), {"opens_chase": true, "causes_knockdown": true}))
	_register(_make_special(14, "j_x", "j_z_windwall", "yasuo_airblade", "질풍검 · 에어블레이드!", 5.8, 0.10, 0.65, 0.30, 15.0, 8.8, 0.92, 4.2, Color(0.25, 0.92, 1.0), {"opens_chase": true, "causes_knockdown": false}))

	# 15: LOL_LEESIN (리 신)
	_register(_make_special(15, "a_s", "a_s_leesin_q", "aim_leesin_q", "음파 (Sonic Wave)!", 4.5, 0.09, 0.18, 0.24, 1.8, 0.6, 0.56, 1.4, Color(0.58, 0.95, 1.0)))
	_register(_make_special(15, "a_s", "a_s_leesin_q2", "aim_leesin_q2", "공명의 일격 (Resonating Strike)!", 5.4, 0.07, 0.36, 0.26, 0.6, 8.4, 0.88, 1.9, Color(0.58, 0.95, 1.0), {"mp_cost": 0.0, "opens_chase": true}), false)
	_register(_make_special(15, "a_b", "a_b_leesin_e", "aim_leesin_e", "폭풍 · 무력화!", 5.6, 0.12, 0.20, 0.30, 5.2, 3.6, 0.92, 2.3, Color(0.56, 0.94, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(15, "a_x", "z_dragon_kick", "leesin_dragon_kick", "용의 분노 (Dragon's Rage)!", 12.2, 0.14, 0.22, 0.36, 27.0, 7.2, 1.0, 2.3, Color(1.0, 0.50, 0.10), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(15, "d_x", "d_z_safeguard", "leesin_iron_rush", "방호 · 폭풍 연격!", 6.0, 0.10, 0.20, 0.30, 5.8, 3.6, 0.88, 2.0, Color(1.0, 0.52, 0.12), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(15, "j_x", "j_z_tempest", "leesin_resonating_drop", "공명의 일격 · 강하!", 6.0, 0.11, 0.62, 0.34, 5.4, 4.2, 0.90, 2.4, Color(1.0, 0.56, 0.14), {"breaks_guard": true, "causes_knockdown": true}))

	# 16: LOL_ZED (제드)
	_register(_make_special(16, "a_s", "a_s_zed_q", "aim_zed_q", "살아있는 그림자 표창!", 4.8, 0.10, 0.18, 0.26, 2.4, 0.8, 0.62, 1.6, Color(0.92, 0.14, 0.50)))
	_register(_make_special(16, "a_b", "a_b_zed_e", "aim_zed_e", "그림자 교대 베기!", 5.6, 0.10, 0.20, 0.28, 5.2, 3.4, 0.84, 2.1, Color(0.90, 0.14, 0.48), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(16, "a_x", "z_death_mark", "zed_death_mark", "죽음의 표식 (Death Mark)!", 12.6, 0.14, 0.24, 0.34, 19.0, 6.2, 1.0, 2.6, Color(0.92, 0.14, 0.50), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(16, "d_x", "d_z_zed_dash", "zed_shadow_dash", "살아있는 그림자 일섬!", 6.0, 0.10, 0.20, 0.30, 5.8, 3.6, 0.88, 2.1, Color(0.92, 0.14, 0.50), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(16, "j_x", "j_z_shadow", "zed_shadow_drop", "그림자 분신 급습!", 6.0, 0.11, 0.62, 0.34, 5.4, 4.2, 0.90, 2.4, Color(0.92, 0.14, 0.50), {"breaks_guard": true, "causes_knockdown": true}))

	# 17: LOL_LUX (럭스)
	_register(_make_special(17, "a_s", "a_s_lux_q", "aim_lux_q", "빛의 속박!", 4.6, 0.09, 0.18, 0.24, 3.0, 1.2, 1.30, 2.4, Color(1.0, 0.92, 0.35)))
	_register(_make_special(17, "a_b", "a_b_lux_e", "aim_lux_e", "광휘의 특이점!", 5.8, 0.15, 0.20, 0.28, 16.0, 6.4, 0.88, 4.0, Color(1.0, 0.94, 0.42), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(17, "a_x", "z_final_spark", "lux_final_spark", "최후의 섬광 (Final Spark)!", 13.0, 0.18, 0.24, 0.36, 22.0, 7.4, 1.0, 3.0, Color(1.0, 0.95, 0.45), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(17, "d_x", "d_z_spark", "lux_prism_dash", "광채 섬광 돌진!", 5.8, 0.08, 0.20, 0.28, 18.0, 6.0, 0.90, 3.3, Color(1.0, 0.95, 0.45), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(17, "j_x", "j_z_prism", "lux_prismatic_drop", "광휘의 폭발 강하!", 6.0, 0.10, 0.65, 0.32, 17.5, 6.8, 0.92, 4.5, Color(1.0, 0.94, 0.42), {"breaks_guard": true, "causes_knockdown": true}))

	# 18: OP_KAIDO (카이도우)
	_register(_make_special(18, "a_s", "a_s_kaido_bolo", "drake_inferno_breath", "열식 보로 브레스!", 5.6, 0.14, 0.22, 0.32, 4.6, 1.8, 0.76, 1.9, Color(1.0, 0.36, 0.08), {"causes_knockdown": false}))
	_register(_make_special(18, "a_b", "a_b_kaido_gust", "drake_demolition_gust", "괴풍 (Demolition Gust)!", 6.2, 0.14, 0.22, 0.32, 7.2, 4.0, 0.86, 2.1, Color(0.28, 0.94, 0.98), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(18, "a_x", "z_kaido_flaming_dragon", "drake_flaming_dragon", "화룡대거 · 승룡화염!", 13.0, 0.18, 0.26, 0.36, 19.5, 6.8, 1.05, 2.9, Color(1.0, 0.34, 0.08), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(18, "d_x", "d_z_kaido_ragnaraku", "drake_cataclysm", "인수형 · 고우세이 라그나라쿠!", 6.4, 0.12, 0.24, 0.34, 7.6, 4.4, 0.94, 2.3, Color(0.68, 0.22, 1.0), {"breaks_guard": true, "causes_knockdown": true}))
	_register(_make_special(18, "j_x", "j_z_kaido_twister", "drake_dragon_twister", "괴풍 · 용권!", 6.4, 0.12, 0.62, 0.36, 6.8, 4.6, 0.92, 2.6, Color(0.45, 0.65, 1.0), {"breaks_guard": true, "causes_knockdown": true}))


static func _apply_ctx(mv: Dictionary, ctx: Dictionary) -> Dictionary:
	var out := mv.duplicate(true)
	var mid := str(out.get("id", ""))
	if mid == "a_s_yasuo_q3" and bool(ctx.get("yasuo_q3_charged", false)):
		out["label"] = "강철 폭풍 Q3 (폭풍 장전)!"
		out["damage"] = 5.8
		out["kb_vert"] = 12.6
		out["hitstun"] = 0.96
		out["radius"] = 2.9
	return out


static func get_slot_move(source_acc_id: int, slot_key: String, ctx: Dictionary = {}) -> Dictionary:
	_ensure_registry()
	var acc_id := source_acc_id if _slot_table.has(source_acc_id) else 2
	if acc_id == 0 and slot_key == "a_x" and bool(ctx.get("was_aiming", false)):
		return get_skill_by_id("z_emperor", ctx)
	if acc_id == 15 and slot_key == "a_s" and bool(ctx.get("leesin_q2_ready", false)):
		return get_skill_by_id("a_s_leesin_q2", ctx)
	if acc_id == 6 and slot_key == "a_x" and bool(ctx.get("is_awakened", false)):
		return get_skill_by_id("z_bijuu_beam", ctx)
	var acc_map: Dictionary = _slot_table.get(acc_id, {})
	if not acc_map.has(slot_key):
		return {}
	return _apply_ctx(acc_map[slot_key] as Dictionary, ctx)


static func get_skill_by_id(skill_id: String, ctx: Dictionary = {}) -> Dictionary:
	_ensure_registry()
	if skill_id == "a_s_leesin_q" and bool(ctx.get("leesin_q2_ready", false)):
		return _apply_ctx(_by_id["a_s_leesin_q2"] as Dictionary, ctx)
	if not _by_id.has(skill_id):
		return {}
	return _apply_ctx(_by_id[skill_id] as Dictionary, ctx)


static func list_all_skill_ids() -> Array[String]:
	_ensure_registry()
	return _id_order.duplicate()


static func get_catalog_by_slot(slot_key: String) -> Array[Dictionary]:
	_ensure_registry()
	var out: Array[Dictionary] = []
	var arr: Array = _catalog_by_slot.get(slot_key, [])
	for item in arr:
		if item is Dictionary:
			out.append((item as Dictionary).duplicate(true))
	return out
