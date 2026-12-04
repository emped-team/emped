class_name BodyMorphData
extends RefCounted

# Wave 19: 3-Body Archetype System (날렵이 / 평범이 / 뚱이) × Universal Skill Morphing (1 Skill -> 3 Body Morphs).
# - 원/중/근 구분 폐기 (단일 깡맨몸 베이스 + 체형 3종)
# - 같은 포괄 스킬 1개(예: A 발차기, B 돌진격, C 강타/어퍼, D 필살 슬램)를 3체형 중 어디에 끼우느냐에 따라
#   완전히 다른 판정·콤보 역할로 변형 작동:
#   1) 날렵이 (Agile / 하사마 스타일): 공중 연타 콤보 위주 + 공중 바운딩 1회 추가
#   2) 평범이 (Balanced / 솔 배드가이·라그나 스타일): 지상 바운딩 콤보 위주 + 밸런스 연계
#   3) 뚱이   (Heavy / 세비지 버서커·마이티 팔라딘 스타일): 땅찍(다운 슬램) + 확정 고데미지 + 대형 넉백 (콤보 중요도 낮음)

const BODY_AGILE := "body_agile"
const BODY_BALANCED := "body_balanced"
const BODY_HEAVY := "body_heavy"

const BODY_ORDER: Array[String] = [
	BODY_AGILE,
	BODY_BALANCED,
	BODY_HEAVY,
]

const WEAPON_BARE := "bare_fist"
const WEAPON_GLOVES := "boxing_gloves"
const WEAPON_SWORD := "blade_sword"

const WEAPON_ORDER: Array[String] = [
	WEAPON_BARE,
	WEAPON_GLOVES,
	WEAPON_SWORD,
]

const NET_CODE_TO_BODY := {
	"a": BODY_AGILE,
	"b": BODY_BALANCED,
	"h": BODY_HEAVY,
}

const BODY_TO_NET_CODE := {
	BODY_AGILE: "a",
	BODY_BALANCED: "b",
	BODY_HEAVY: "h",
}

const NET_CODE_TO_WEAPON := {
	"f": WEAPON_BARE,
	"g": WEAPON_GLOVES,
	"s": WEAPON_SWORD,
}

const WEAPON_TO_NET_CODE := {
	WEAPON_BARE: "f",
	WEAPON_GLOVES: "g",
	WEAPON_SWORD: "s",
}

# 4 Universal Skill Slots (1/2/3/4) — identical skill equipped on all 3 bodies, morphed by body!
const UNIVERSAL_SKILLS: Array[Dictionary] = [
	{
		"slot_num": 1,
		"slot_key": "a_s",
		"input_key": "Z+C",
		"universal_id": "skill_kick",
		"universal_name": "A. 발차기",
		"short": "발차기",
	},
	{
		"slot_num": 2,
		"slot_key": "d_x",
		"input_key": "D+XC",
		"universal_id": "skill_rush",
		"universal_name": "B. 돌진격",
		"short": "돌진격",
	},
	{
		"slot_num": 3,
		"slot_key": "a_b",
		"input_key": "Z+X",
		"universal_id": "skill_upper",
		"universal_name": "C. 강타/어퍼",
		"short": "강타",
	},
	{
		"slot_num": 4,
		"slot_key": "a_x",
		"input_key": "Z+XC",
		"universal_id": "skill_slam",
		"universal_name": "D. 필살 슬램",
		"short": "슬램",
	},
]

static var _cache: Dictionary = {}


static func is_valid_body_id(body_id: String) -> bool:
	return body_id in BODY_ORDER


static func get_body_slot_index(body_id: String) -> int:
	return BODY_ORDER.find(body_id)


static func get_body_id_by_slot(slot_idx: int) -> String:
	if slot_idx >= 0 and slot_idx < BODY_ORDER.size():
		return BODY_ORDER[slot_idx]
	return BODY_AGILE


static func encode_net_code(body_id: String) -> String:
	return str(BODY_TO_NET_CODE.get(body_id, ""))


static func decode_net_code(code: String) -> String:
	return str(NET_CODE_TO_BODY.get(code, ""))


static func is_valid_weapon_id(weapon_id: String) -> bool:
	return weapon_id in WEAPON_ORDER


static func get_weapon_slot_index(weapon_id: String) -> int:
	return WEAPON_ORDER.find(weapon_id)


static func get_weapon_id_by_slot(slot_idx: int) -> String:
	if slot_idx >= 0 and slot_idx < WEAPON_ORDER.size():
		return WEAPON_ORDER[slot_idx]
	return WEAPON_BARE


static func encode_weapon_net_code(weapon_id: String) -> String:
	return str(WEAPON_TO_NET_CODE.get(weapon_id, "f"))


static func decode_weapon_net_code(code: String) -> String:
	return str(NET_CODE_TO_WEAPON.get(code, WEAPON_BARE))


static func get_weapon_meta(weapon_id: String) -> Dictionary:
	match weapon_id:
		WEAPON_GLOVES:
			return {
				"id": WEAPON_GLOVES,
				"slot_num": 2,
				"name": "복싱 글러브",
				"short": "글러브",
				"badge": "복싱 변형",
				"color": Color(0.96, 0.30, 0.24),
				"desc": "같은 글러브라도 날렵=어퍼 띄우기 · 평범=오버핸드 바운딩 · 뚱=양손 대지 분쇄!",
			}
		WEAPON_SWORD:
			return {
				"id": WEAPON_SWORD,
				"slot_num": 3,
				"name": "한 자루의 검",
				"short": "검",
				"badge": "블레이드 변형",
				"color": Color(0.32, 0.86, 1.0),
				"desc": "같은 검이라도 날렵=발도 올려베기→V · 평범=투구깨기 바운딩 · 뚱=양손 대검 땅찍!",
			}
		_:
			return {
				"id": WEAPON_BARE,
				"slot_num": 1,
				"name": "맨손 타격",
				"short": "맨손",
				"badge": "기본 체술",
				"color": Color(0.98, 0.78, 0.28),
				"desc": "체형 고유의 순수 격투! 날렵=라이징 킥→V · 평범=실전 격투 바운딩 · 뚱=세비지 땅찍!",
			}


static func get_weapon_morph_role_tag(body_id: String, weapon_id: String) -> String:
	match weapon_id:
		WEAPON_GLOVES:
			match body_id:
				BODY_AGILE:
					return "킥복서 · 대시X 발차기 띄우기→V"
				BODY_HEAVY:
					return "헤비 슬러거 · 양손 땅찍"
				_:
					return "인파이터 · 회전 발차기 바운딩"
		WEAPON_SWORD:
			match body_id:
				BODY_AGILE:
					return "발도·발차기 · 대시X 띄우기→V"
				BODY_HEAVY:
					return "양손 대검 · 세비지 대지 절단"
				_:
					return "밸런스 소드 · 투구깨기 바운딩"
		_:
			match body_id:
				BODY_AGILE:
					return "질풍 발차기 · 대시X 띄우기→V"
				BODY_HEAVY:
					return "세비지 버서커 · D꾹 땅찍"
				_:
					return "실전 스트라이커 · 지상 바운딩"


static func get_weapon_morph_summary(body_id: String, weapon_id: String) -> String:
	match weapon_id:
		WEAPON_GLOVES:
			match body_id:
				BODY_AGILE:
					return "[복싱 글러브 × 날렵이] C·C·C 3타 다운 · C→X 서머솔트 띄우기→[V] 공중C·C·X(단타 다운) · 공중XC→2차[V]!"
				BODY_HEAVY:
					return "[복싱 글러브 × 뚱이] 대시X 강경직 → X홀드 넉백 / 대시X→XC(유일 가드무시 잡기 고바운드)→풀차지 홈런!"
				_:
					return "[복싱 글러브 × 평범이] C·C·C 3타 다운 · C→C→X(1차 바운드)→대시C→X / 대시XC·Z+X 2차 바운드!"
		WEAPON_SWORD:
			match body_id:
				BODY_AGILE:
					return "[한 자루의 검 × 날렵이] C·C·C 3타 다운 · C→X 띄우기→[V] 공중C·C·X(단타 다운) · 공중XC→2차[V]!"
				BODY_HEAVY:
					return "[한 자루의 검 × 뚱이] 대시X 강경직 → X홀드 넉백 / 대시X→XC(유일 가드무시 잡기 고바운드)→풀차지 홈런!"
				_:
					return "[한 자루의 검 × 평범이] C·C·C 3타 다운 · C→C→X(1차 바운드)→대시C→X / 대시XC·Z+X 2차 바운드!"
		_:
			match body_id:
				BODY_AGILE:
					return "[맨손 × 날렵이] C·C·C 3타 다운 · C→X 서머솔트 띄우기→[V] 공중C·C·X(단타 다운) · 공중XC→2차[V]!"
				BODY_HEAVY:
					return "[맨손 × 뚱이] 대시X 강경직 → X홀드 넉백 / 대시X→XC(유일 가드무시 잡기 고바운드)→풀차지 홈런!"
				_:
					return "[맨손 × 평범이] C·C·C 3타 다운 · C→C→X(1차 바운드)→대시C→X / 대시XC·Z+X 2차 바운드!"


static func get_backing_accessory_id(body_id: String) -> CharacterStyleData.AccessoryId:
	match body_id:
		BODY_AGILE:
			return CharacterStyleData.AccessoryId.LOL_LEESIN
		BODY_BALANCED:
			return CharacterStyleData.AccessoryId.RUBBER_FIST
		BODY_HEAVY:
			return CharacterStyleData.AccessoryId.OP_KAIDO
	return CharacterStyleData.AccessoryId.LOL_LEESIN


static func get_body_id_for_accessory(acc_id: int) -> String:
	match acc_id:
		int(CharacterStyleData.AccessoryId.LOL_LEESIN):
			return BODY_AGILE
		int(CharacterStyleData.AccessoryId.RUBBER_FIST):
			return BODY_BALANCED
		int(CharacterStyleData.AccessoryId.OP_KAIDO):
			return BODY_HEAVY
	return ""


static func get_body_meta(body_id: String) -> Dictionary:
	var cfg := get_body_config(body_id)
	if cfg.is_empty():
		return {}
	return {
		"id": body_id,
		"slot_num": get_body_slot_index(body_id) + 1,
		"name": str(cfg["name"]),
		"short": str(cfg["short"]),
		"role": str(cfg["role_badge"]),
		"combo_style": str(cfg["combo_style"]),
		"gimmick": str(cfg["gimmick"]),
		"desc": str(cfg["desc"]),
		"color": cfg["color"] as Color,
		"accent": cfg["accent"] as Color,
		"hp": float(cfg["max_hp"]),
		"backing_acc_id": get_backing_accessory_id(body_id),
		"morph_summary": cfg["morph_summary"] as Array,
	}


static func get_body_palette(body_id: String) -> Dictionary:
	match body_id:
		BODY_AGILE:
			# Ultra-slim agile fighter (진짜 홀쭉이 날렵이!): tight dark navy athletic outfit + bright cyan accents
			return {
				"primary": Color(0.11, 0.16, 0.28),
				"secondary": Color(0.14, 0.78, 0.96),
				"inner": Color(0.94, 0.76, 0.63),
				"skin": Color(0.94, 0.76, 0.63),
				"hair": Color(0.08, 0.12, 0.22),
				"pants": Color(0.10, 0.13, 0.22),
				"glove": Color(0.16, 0.84, 1.0),
				"shoe": Color(0.10, 0.14, 0.22),
				"rim": Color(0.32, 0.94, 1.0),
				"forearm_skin": 1.0,
				"collar_skin": 1.0,
			}
		BODY_BALANCED:
			# Shirtless UFC MMA Fighter (진짜 UFC 파이터 평범이!): athletic tanned skin torso + black UFC shorts + red MMA gloves!
			var ufc_skin := Color(0.91, 0.71, 0.56)
			return {
				"primary": ufc_skin,
				"secondary": ufc_skin,
				"inner": ufc_skin,
				"skin": ufc_skin,
				"hair": Color(0.11, 0.09, 0.12),
				"pants": Color(0.11, 0.12, 0.16),
				"glove": Color(0.86, 0.12, 0.14),
				"shoe": ufc_skin,
				"rim": Color(1.0, 0.64, 0.28),
				"bare_chest": true,
				"forearm_skin": 1.0,
				"collar_skin": 1.0,
			}
		BODY_HEAVY:
			# Unmistakable shirtless big-belly heavyweight bruiser (진짜 좆돼지 뚱이!): massive bare torso + dark heavyweight trunks!
			var heavy_skin := Color(0.91, 0.70, 0.54)
			return {
				"primary": heavy_skin,
				"secondary": heavy_skin,
				"inner": heavy_skin,
				"skin": heavy_skin,
				"hair": Color(0.16, 0.10, 0.08),
				"pants": Color(0.15, 0.11, 0.11),
				"glove": Color(0.90, 0.52, 0.12),
				"shoe": Color(0.18, 0.13, 0.11),
				"rim": Color(1.0, 0.74, 0.20),
				"bare_chest": true,
				"forearm_skin": 1.0,
				"collar_skin": 1.0,
			}
	return {}


static func get_body_config(body_id: String) -> Dictionary:
	return get_body_weapon_config(body_id, WEAPON_BARE)


static func get_body_weapon_config(body_id: String, weapon_id: String = WEAPON_BARE) -> Dictionary:
	if not is_valid_body_id(body_id):
		return {}
	var w_id := weapon_id if is_valid_weapon_id(weapon_id) else WEAPON_BARE
	var cache_key := "%s|%s" % [body_id, w_id]
	if _cache.has(cache_key):
		return (_cache[cache_key] as Dictionary).duplicate(true)
	var built: Dictionary = {}
	match body_id:
		BODY_AGILE:
			built = _build_agile()
		BODY_BALANCED:
			built = _build_balanced()
		BODY_HEAVY:
			built = _build_heavy()
	if not built.is_empty():
		built["weapon_id"] = w_id
		if w_id != WEAPON_BARE:
			_apply_weapon_morph(built, body_id, w_id)
		built["reach_mult"] = float(built.get("reach_mult", 1.0))
		built["speed_mult"] = float(built.get("speed_mult", 1.0))
		built["jump_mult"] = float(built.get("jump_mult", 1.0))
		built["atk_speed_mult"] = float(built.get("atk_speed_mult", 1.0))
		built["kb_taken_mult"] = float(built.get("kb_taken_mult", 1.0))
		built["chase_speed"] = float(built.get("chase_speed", 24.0))
		if built.has("dash_c"):
			built["d_c"] = built["dash_c"]
		if built.has("dash_x"):
			built["d_x"] = built["dash_x"]
		if built.has("air_c"):
			var cc: Dictionary = (built["air_c"] as Dictionary).duplicate(true)
			cc["id"] = "c_chase"
			built["c_chase"] = cc
		if built.has("air_x"):
			var xc: Dictionary = (built["air_x"] as Dictionary).duplicate(true)
			xc["id"] = "x_chase"
			built["x_chase"] = [xc]
	_cache[cache_key] = built
	return built.duplicate(true)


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
	fx_color: Color,
	opts: Dictionary = {}
) -> Dictionary:
	var mv := {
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
		"is_strong_mp": bool(opts.get("is_strong_mp", false)),
		"gains_mp": bool(opts.get("gains_mp", true)),
		"opens_chase": bool(opts.get("opens_chase", false)),
		"spawns_projectile": bool(opts.get("spawns_projectile", false)),
		"breaks_guard": bool(opts.get("breaks_guard", false)),
		"causes_knockdown": bool(opts.get("causes_knockdown", false)),
		"chain_finisher": bool(opts.get("chain_finisher", false)),
		"causes_bounce": bool(opts.get("causes_bounce", false)),
		"causes_screw": bool(opts.get("causes_screw", false)),
		"can_wall_splat": bool(opts.get("can_wall_splat", false)),
		"combo_ext_type": str(opts.get("combo_ext_type", "")),
		"jw_mp_second_bounce": bool(opts.get("jw_mp_second_bounce", false)),
		"ignores_guard": bool(opts.get("ignores_guard", false)),
		"bounce_vy": float(opts.get("bounce_vy", 7.8)),
		"kneel_stagger": bool(opts.get("kneel_stagger", false)),
		"hyper_armor": bool(opts.get("hyper_armor", false)),
		"ground_slam_crush": bool(opts.get("ground_slam_crush", false)),
		"extra_air_bound": bool(opts.get("extra_air_bound", false)),
		"hits_downed": bool(opts.get("hits_downed", false)),
		"self_lift_vy": float(opts.get("self_lift_vy", 0.0)),
		"fx_color": fx_color,
		"motion_style": str(opts.get("motion_style", "cross_right")),
		"emit_socket": str(opts.get("emit_socket", "right_hand")),
		"step_in_impulse": float(opts.get("step_in_impulse", 4.2)),
		"vfx_element": str(opts.get("vfx_element", "martial_impact")),
		"hitstop_bonus": float(opts.get("hitstop_bonus", 0.0)),
	}
	if opts.has("melee_reach"):
		mv["melee_reach"] = float(opts["melee_reach"])
	if opts.has("fighter_hit_reaction"):
		mv["fighter_hit_reaction"] = str(opts["fighter_hit_reaction"])
	if opts.has("hit_zone"):
		mv["hit_zone"] = str(opts["hit_zone"])
	if opts.has("ground_reaction"):
		mv["ground_reaction"] = str(opts["ground_reaction"])
	if opts.has("air_reaction"):
		mv["air_reaction"] = str(opts["air_reaction"])
	if opts.has("hits"):
		mv["hits"] = int(opts["hits"])
	if opts.has("special_mode"):
		mv["special_mode"] = str(opts["special_mode"])
	if opts.has("mp_cost"):
		mv["mp_cost"] = float(opts["mp_cost"])
		mv["is_special_skill"] = true
		mv["gains_mp"] = false
	if opts.has("slot"):
		mv["slot"] = str(opts["slot"])
	if opts.has("min_kneel_stun"):
		mv["min_kneel_stun"] = float(opts["min_kneel_stun"])
	if opts.has("impact_progress"):
		mv["impact_progress"] = float(opts["impact_progress"])
	return mv


static func get_agile_air_chain_move(step_name: String, weapon_id: String = WEAPON_BARE) -> Dictionary:
	var w_id := weapon_id if is_valid_weapon_id(weapon_id) else WEAPON_BARE
	var col_c := Color(0.24, 0.90, 1.0)
	var col_s := Color(0.58, 0.96, 1.0)
	var is_sw := (w_id == WEAPON_SWORD)
	var sock_r := "weapon_tip" if is_sw else "right_foot"
	var sock_l := "weapon_tip" if is_sw else "left_foot"
	var bonus := 0.2 if is_sw else (0.1 if w_id == WEAPON_GLOVES else 0.0)
	match step_name:
		"air_c1":
			return _make_move("air_c", "공중 허리케인 킥 1단!", 2.4 + bonus, 0.052, 0.12, 0.15, 0.25, 5.4, 0.88, 2.45, col_c, {
				"opens_chase": true,
				"motion_style": "sword_slash_right" if is_sw else "mixamo_hurricane_kick",
				"emit_socket": sock_l if not is_sw else sock_r, "step_in_impulse": 3.6, "impact_progress": 0.0 if is_sw else 0.22,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.010,
			})
		"air_c2":
			return _make_move("air_c2", "공중 연타 2단!", 2.5 + bonus, 0.052, 0.12, 0.15, 0.25, 5.6, 0.90, 2.48, col_c, {
				"opens_chase": true,
				"motion_style": "sword_slash_left" if is_sw else "roundhouse_kick",
				"emit_socket": sock_r if not is_sw else sock_l, "step_in_impulse": 3.6, "impact_progress": 0.0 if is_sw else 0.22,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
			})
		"air_x_bridge":
			return _make_move("air_x_bridge", "공중 브릿지 킥!", 3.2 + bonus, 0.056, 0.13, 0.16, 0.28, 6.2, 0.94, 2.50, col_s, {
				"is_strong_mp": true, "opens_chase": true,
				"motion_style": "sky_kick_launch" if not is_sw else "sword_slash_right",
				"emit_socket": sock_r, "step_in_impulse": 3.8,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.014,
			})
		"air_c3":
			return _make_move("air_c3", "공중 리프트 3단! (→[V] 연장!)", 2.7 + bonus, 0.054, 0.13, 0.16, 0.28, 6.8, 0.98, 2.52, col_c, {
				"opens_chase": true,
				"motion_style": "roundhouse_kick",
				"emit_socket": "right_foot", "step_in_impulse": 3.8,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.014,
			})
		"air_c_ext1":
			return _make_move("air_c_ext1", "2단 도약 공중 1타!", 2.6 + bonus, 0.052, 0.12, 0.15, 0.28, 4.8, 0.82, 2.50, col_s, {
				"opens_chase": true,
				"motion_style": "sword_slash_left" if is_sw else "roundhouse_kick",
				"emit_socket": sock_l, "step_in_impulse": 3.8,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
			})
		"air_c_ext2":
			return _make_move("air_c_ext2", "공중 스파이크 피니시!!", 3.9 + bonus, 0.056, 0.15, 0.19, 6.8, -9.5, 0.96, 2.58, col_s, {
				"is_strong_mp": true, "causes_knockdown": true, "causes_bounce": false,
				"self_lift_vy": -6.5,
				"motion_style": "bounce_axe_slam",
				"emit_socket": sock_r, "step_in_impulse": 3.8,
				"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
			})
	return _make_move("air_c", "공중 연타 1단!", 2.4 + bonus, 0.052, 0.12, 0.15, 0.25, 5.4, 0.88, 2.45, col_c, {
		"opens_chase": true, "motion_style": "roundhouse_kick", "emit_socket": sock_r, "step_in_impulse": 3.6,
	})


static func get_charge_move(body_id: String, weapon_id: String = WEAPON_BARE) -> Dictionary:
	var w_id := weapon_id if is_valid_weapon_id(weapon_id) else WEAPON_BARE
	match body_id:
		BODY_AGILE:
			if w_id == WEAPON_GLOVES:
				return _make_move("morph_agile_charge_launch", "[날렵·글러브 D꾹] 킥복싱 수직 올려차기!!", 6.4, 0.092, 0.22, 0.24, 0.40, 14.0, 1.36, 2.55, Color(0.24, 0.94, 1.0), {
					"is_strong_mp": true, "breaks_guard": true, "opens_chase": true,
					"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.2,
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
				})
			elif w_id == WEAPON_SWORD:
				return _make_move("morph_agile_charge_launch", "[날렵·검 D꾹] 발차기 승천 올려차기!!", 6.6, 0.090, 0.22, 0.24, 0.40, 14.0, 1.36, 2.75, Color(0.24, 0.94, 1.0), {
					"is_strong_mp": true, "breaks_guard": true, "opens_chase": true,
					"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.024,
				})
			return _make_move("morph_agile_charge_launch", "[날렵·D꾹] 스카이 수직 올려차기!! (→[V])", 6.2, 0.095, 0.24, 0.24, 0.42, 14.0, 1.36, 2.55, Color(0.24, 0.94, 1.0), {
				"is_strong_mp": true, "breaks_guard": true, "opens_chase": true,
				"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.2,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
			})
		BODY_HEAVY:
			if w_id == WEAPON_GLOVES:
				return _make_move("morph_heavy_charge_slam", "[뚱이·글러브 D꾹] 양손 글러브 대지 분쇄!!", 12.2, 0.165, 0.24, 0.38, 14.6, 6.0, 1.10, 3.65, Color(1.0, 0.42, 0.12), {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
					"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
					"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 7.4,
					"vfx_element": "magma", "hitstop_bonus": 0.038,
				})
			elif w_id == WEAPON_SWORD:
				return _make_move("morph_heavy_charge_slam", "[뚱이·검 D꾹] 세비지 대검 일도양단 땅찍!!", 12.8, 0.170, 0.25, 0.40, 15.2, 6.2, 1.12, 3.90, Color(1.0, 0.46, 0.10), {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
					"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
					"motion_style": "savage_ground_slam", "emit_socket": "weapon_tip", "step_in_impulse": 7.6,
					"vfx_element": "magma", "hitstop_bonus": 0.040,
				})
			return _make_move("morph_heavy_charge_slam", "[뚱이·D꾹] 세비지 대지 찍기!!", 11.4, 0.165, 0.24, 0.38, 13.8, 5.8, 1.08, 3.55, Color(1.0, 0.46, 0.10), {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
				"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 7.2,
				"vfx_element": "magma", "hitstop_bonus": 0.036,
			})
		_:
			if w_id == WEAPON_GLOVES:
				return _make_move("morph_bal_charge_bounce", "[평범·글러브 D꾹] 오버핸드 가드 브레이크!!", 7.6, 0.120, 0.20, 0.28, 0.90, -6.2, 1.14, 2.75, Color(0.98, 0.28, 0.20), {
					"is_strong_mp": true, "breaks_guard": true, "causes_bounce": false, "opens_chase": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "right_hand", "step_in_impulse": 6.8,
					"vfx_element": "flame", "hitstop_bonus": 0.026,
				})
			elif w_id == WEAPON_SWORD:
				return _make_move("morph_bal_charge_bounce", "[평범·검 D꾹] 투구깨기 가드 브레이크!!", 7.8, 0.120, 0.20, 0.28, 0.95, -6.4, 1.14, 2.95, Color(0.98, 0.34, 0.18), {
					"is_strong_mp": true, "breaks_guard": true, "causes_bounce": false, "opens_chase": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 7.0,
					"vfx_element": "flame", "hitstop_bonus": 0.028,
				})
			return _make_move("morph_bal_charge_bounce", "[평범·D꾹] 가드 브레이크 도끼 찍기!", 7.2, 0.125, 0.20, 0.28, 0.95, -5.8, 1.12, 2.75, Color(0.98, 0.28, 0.20), {
				"is_strong_mp": true, "breaks_guard": true, "causes_bounce": false, "opens_chase": true,
				"motion_style": "bounce_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 6.8,
				"vfx_element": "flame", "hitstop_bonus": 0.026,
			})


static func get_aqua_v_launch_move(body_id: String) -> Dictionary:
	var col := Color(0.24, 0.94, 1.0) if body_id == BODY_AGILE else Color(0.98, 0.42, 0.22)
	return _make_move("aqua_v_launch", "아쿠아 라이징 공중시동!!", 4.4 if body_id == BODY_AGILE else 4.8, 0.072, 0.24, 0.22, 0.40, 13.2, 1.28, 2.55, col, {
		"is_strong_mp": true, "opens_chase": true, "self_lift_vy": 13.4,
		"motion_style": "aqua_rising_launch", "emit_socket": "right_foot", "step_in_impulse": 5.8,
		"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
	})


# ==============================================================================
# 1. ⚡ 날렵이 (Agile / 호리호리 — 공중 연타 콤보 + 공중 추가 바운딩!)
# ==============================================================================
static func _build_agile() -> Dictionary:
	var col_c := Color(0.24, 0.90, 1.0)
	var col_s := Color(0.58, 0.96, 1.0)
	return {
		"id": BODY_AGILE,
		"name": "날렵이",
		"short": "날렵이",
		"role_badge": "공중 연타",
		"combo_style": "공중 연타 콤보 · 추가 공중 바운딩",
		"native_style": CharacterStyleData.StyleId.SPY,
		"weapon_archetype": "fist",
		"color": col_c,
		"accent": col_s,
		"max_hp": 94.0,
		"max_mp": 100.0,
		"max_guard_hp": 95.0,
		"move_speed": 8.8,
		"dash_speed": 15.8,
		"jump_velocity": 15.8,
		"speed_mult": 1.18,
		"jump_mult": 1.12,
		"reach_mult": 0.98,
		"atk_speed_mult": 1.08,
		"kb_taken_mult": 1.14,
		"capsule_radius": 0.33,
		"capsule_height": 1.72,
		"rig_scale": Vector3(0.66, 1.05, 0.66),
		"stats": {"str": 5, "tec": 9, "spd": 10, "jmp": 10, "def": 4},
		"cx_allowed_steps": [1],
		"gimmick": "[날렵이] 0MP: C→X→[V]→공중C·C·X(다운) / MP확장: 공중C·C→공중XC(어퍼)→2차[V]! / C·C·C 3타 다운",
		"desc": "고속 기동 공중 콤보 파이터. 지상 C·C·C 3타 하이킥 다운 완결, C→X 서머솔트 띄우기 후 [V]→공중C·C·X(단타 다운) 또는 공중XC→2차[V] 연장!",
		"awk_title": "질풍 공중 각성!!",
		"awk_color": col_c,
		"morph_summary": [
			"0 MP 기본: C → X(서머솔트) → [V] 추격 → 공중 C → 공중 C → 공중 X(단타 다운)!",
			"MP 확장(18MP): 공중 C·C → 공중 XC(어퍼컷) → 2차 [V] 추격 → 공중 마무리!",
			"지상 평타: C1 로우킥 → C2 미들킥 → C3 백스핀 하이킥(3타 다운 완결, 잡기 없음)",
			"피격 반격(28MP): 공중/바운드 중 [VV] 백덤블링 무적 탈출!",
		],
		"c_combo": [
			_make_move("c1", "스피드 MMA 킥", 1.8, 0.050, 0.11, 0.206, 0.22, 0.0, 0.36, 1.98, col_c, {
				"motion_style": "mixamo_mma_kick", "emit_socket": "right_foot", "step_in_impulse": 5.2, "melee_reach": 1.96, "impact_progress": 0.26,
				"hit_zone": "low", "ground_reaction": "low_stagger", "air_reaction": "air_hit",
			}),
			_make_move("c2", "마르텔로 하이킥", 2.1, 0.052, 0.11, 0.218, 0.26, 0.0, 0.38, 2.02, col_c, {
				"motion_style": "mixamo_martelo_kick", "emit_socket": "left_foot", "step_in_impulse": 5.4, "melee_reach": 2.00, "impact_progress": 0.26,
				"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			}),
			_make_move("c3", "라운드하우스 하이킥 (다운 피니시)", 3.2, 0.056, 0.14, 0.272, 7.8, 3.6, 0.78, 2.16, col_c, {
				"causes_knockdown": true, "chain_finisher": true,
				"motion_style": "mixamo_roundhouse_kick", "emit_socket": "right_foot", "impact_progress": 0.24,
				"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
				"step_in_impulse": 6.0, "vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
			}),
		],
		"cx_branch": _make_move("cx_branch", "서머솔트 킥 띄우기! (→[V] 추격)", 3.8, 0.072, 0.19, 0.22, 0.28, 14.2, 1.24, 2.28, col_c, {
			"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
			"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
			"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
		}),
		"x_combo": [
			_make_move("x1", "발목 스윕 킥 (그로기)", 3.4, 0.082, 0.13, 0.20, 0.20, 0.0, 0.80, 2.04, col_c, {
				"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
				"motion_style": "low_sweep_kick", "emit_socket": "left_foot", "step_in_impulse": 5.8, "hitstop_bonus": 0.014,
				"hit_zone": "low", "ground_reaction": "kneel", "air_reaction": "air_hit",
			}),
			_make_move("x2", "스카이 수직 올려차기!! (띄우기→[V]!)", 4.2, 0.082, 0.19, 0.24, 0.32, 14.2, 1.24, 2.22, col_s, {
				"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
				"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
			}),
		],
		"dash_c": _make_move("d_c", "질풍 슬라이딩 킥 (그로기)", 3.0, 0.076, 0.14, 0.21, 0.22, 0.0, 0.78, 2.16, col_c, {
			"kneel_stagger": true, "fighter_hit_reaction": "kneel",
			"motion_style": "low_sweep_kick", "emit_socket": "right_foot", "step_in_impulse": 13.6,
			"hit_zone": "low", "ground_reaction": "kneel", "air_reaction": "air_hit",
		}),
		"dash_x": _make_move("d_x", "질주 수직 올려차기!! (→[V] 추격!)", 4.4, 0.078, 0.19, 0.24, 0.36, 14.2, 1.24, 2.26, col_s, {
			"is_strong_mp": true, "opens_chase": true,
			"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 14.5,
			"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
		}),
		"air_c": _make_move("air_c", "공중 허리케인 킥", 2.5, 0.066, 0.12, 0.16, 0.25, 5.8, 0.80, 2.45, col_c, {
			"opens_chase": true,
			"motion_style": "mixamo_hurricane_kick", "emit_socket": "left_foot", "step_in_impulse": 3.8, "impact_progress": 0.24,
			"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
		}),
		"air_x": _make_move("air_x", "공중 바닥 내리꽂기 피니시!", 4.4, 0.070, 0.15, 0.22, 6.8, -9.5, 0.88, 2.65, col_s, {
			"is_strong_mp": true, "causes_bounce": false, "extra_air_bound": false, "causes_knockdown": true, "hits": 1, "chain_finisher": true,
			"motion_style": "bounce_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 3.8,
			"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
		}),
		"specials": {
			# A. 발차기 -> 날렵이 변형: 공중 2연 라이징 킥! (타수 슬림화)
			"a_s": _make_move("morph_agile_kick", "[날렵·발차기] 공중 2연 라이징 킥!", 4.8, 0.078, 0.20, 0.22, 0.34, 12.6, 1.12, 2.35, col_c, {
				"slot": "a_s", "mp_cost": 12.0, "special_mode": "morph_agile_kick",
				"opens_chase": true, "causes_bounce": false, "extra_air_bound": false, "hits": 2,
				"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 6.6,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
			}),
			# B. 돌진격 -> 날렵이 변형: 초고속 급습 올려차기!
			"d_x": _make_move("morph_agile_rush", "[날렵·돌진격] 초고속 급습 올려차기!", 4.6, 0.076, 0.20, 0.22, 0.40, 13.2, 1.16, 2.40, col_s, {
				"slot": "d_x", "mp_cost": 18.0, "special_mode": "morph_agile_rush", "opens_chase": true,
				"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 15.2,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
			}),
			# C. 강타/어퍼 -> 날렵이 변형: 수직 섬광 올려차기! (단타 1타 슬림화)
			"a_b": _make_move("morph_agile_upper", "[날렵·강타] 수직 섬광 올려차기!", 5.8, 0.082, 0.18, 0.23, 0.34, 13.6, 1.18, 2.40, col_c, {
				"slot": "a_b", "mp_cost": 20.0, "special_mode": "morph_agile_upper", "opens_chase": true, "hits": 1,
				"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 6.8,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
			}),
			# D. 필살 슬램 -> 날렵이 변형: 질풍 3연 강타 피니시! (6타 -> 3타 슬림화)
			"a_x": _make_move("morph_agile_slam", "[날렵·슬램] 질풍 3연 강타 피니시!", 11.6, 0.105, 0.32, 0.28, 7.6, 6.8, 0.96, 2.45, col_c, {
				"slot": "a_x", "mp_cost": 30.0, "special_mode": "morph_agile_slam", "breaks_guard": true,
				"causes_knockdown": true, "causes_bounce": false, "hits": 3, "hyper_armor": true,
				"motion_style": "rapid_flurry", "emit_socket": "right_foot", "step_in_impulse": 7.4,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
			}),
			"j_x": _make_move("morph_agile_air_fin", "[날렵·공중] 에어 태권 스크류 스핀!", 5.4, 0.072, 0.26, 0.22, 3.85, 2.4, 1.06, 2.75, col_s, {
				"slot": "j_x", "mp_cost": 20.0, "special_mode": "morph_agile_air_fin",
				"causes_screw": true, "causes_bounce": false, "extra_air_bound": false, "opens_chase": true,
				"combo_ext_type": "screw",
				"motion_style": "mocap_tkd_jump_spin_kick", "emit_socket": "right_foot", "step_in_impulse": 4.2,
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
			}),
		},
	}


# ==============================================================================
# 2. ⚖️ 평범이 (Balanced / 정통 올라운더 — 실모캡 복싱·발차기 지상 바운딩 콤보!)
# ==============================================================================
static func _build_balanced() -> Dictionary:
	var col_r := Color(0.96, 0.26, 0.22)
	var col_g := Color(1.0, 0.78, 0.24)
	return {
		"id": BODY_BALANCED,
		"name": "평범이",
		"short": "평범이",
		"role_badge": "지상 바운딩",
		"combo_style": "지상 바운딩 콤보 · 밸런스 연계",
		"native_style": CharacterStyleData.StyleId.BRAWLER,
		"weapon_archetype": "fist",
		"color": col_r,
		"accent": col_g,
		"max_hp": 102.0,
		"max_mp": 100.0,
		"max_guard_hp": 100.0,
		"move_speed": 7.6,
		"dash_speed": 13.6,
		"jump_velocity": 14.4,
		"speed_mult": 1.00,
		"jump_mult": 1.00,
		"reach_mult": 1.02,
		"atk_speed_mult": 1.00,
		"kb_taken_mult": 1.00,
		"capsule_radius": 0.40,
		"capsule_height": 1.75,
		"rig_scale": Vector3(1.02, 1.00, 1.00),
		"stats": {"str": 7, "tec": 7, "spd": 7, "jmp": 6, "def": 6},
		"cx_allowed_steps": [2],
		"gimmick": "[평범이] 0MP: C→C→X(1차바운드)→대시C→X(다운) / X→X(회전킥 바운드) / MP확장: 대시XC·Z+X 2차바운드! / C·C·C 3타 다운",
		"desc": "정통 밸런스 파이터. 지상 C·C·C(리드잽·크로스·훅) 3타 다운 완결, X→X 발차기 바운드, C→C→X 1차 바운딩 후 대시C→X 또는 MP 2차 바운딩 연계!",
		"awk_title": "크림슨 바운딩 각성!!",
		"awk_color": col_r,
		"morph_summary": [
			"0 MP 기본: C → C → X(회전킥 1차 바운딩) → 대시 C(건져올리기) → X(밀쳐내기 다운)!",
			"MP 확장(20MP): 대시 C → 대시 XC(고딜) / Z+X(이지) [2차 바운딩, 3차 금지]!",
			"지상 기본기: C1 리드잽 → C2 크로스 → C3 어크로스 훅(3타 다운) · X1 강킥 → X2 바운드 킥!",
			"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
		],
		"c_combo": [
			_make_move("c1", "리드 잽", 2.0, 0.064, 0.11, 0.204, 0.24, 0.0, 0.37, 1.94, col_g, {
				"motion_style": "mixamo_lead_jab", "emit_socket": "left_hand", "step_in_impulse": 4.8, "melee_reach": 1.94, "impact_progress": 0.08,
				"hit_zone": "head", "ground_reaction": "light", "air_reaction": "air_hit",
			}),
			_make_move("c2", "크로스 펀치", 2.3, 0.052, 0.12, 0.230, 0.26, 0.0, 0.40, 1.98, col_g, {
				"motion_style": "mixamo_cross_punch", "emit_socket": "right_hand", "step_in_impulse": 5.2, "melee_reach": 1.98, "impact_progress": 0.36,
				"hit_zone": "head", "ground_reaction": "light", "air_reaction": "air_hit",
			}),
			_make_move("c3", "어크로스 훅 (다운 피니시)", 3.8, 0.056, 0.15, 0.296, 8.2, 3.8, 0.80, 2.18, col_r, {
				"causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
				"motion_style": "mixamo_hook_punch", "emit_socket": "right_hand", "step_in_impulse": 6.0, "melee_reach": 2.14, "impact_progress": 0.34,
				"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
				"vfx_element": "flame", "hitstop_bonus": 0.020,
			}),
		],
		"cx_branch": _make_move("cx_branch", "샤파 지라토리아 1차 바운딩! (→대시 C!)", 4.4, 0.048, 0.17, 0.254, 0.62, -6.0, 1.06, 2.28, col_r, {
			"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 6.6, "causes_knockdown": false, "opens_chase": true,
			"chain_finisher": true, "combo_ext_type": "ground_bound",
			"motion_style": "mixamo_chapa_giratoria", "emit_socket": "right_foot", "step_in_impulse": 6.0, "impact_progress": 0.36,
			"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
			"vfx_element": "flame", "hitstop_bonus": 0.022,
		}),
		"x_combo": [
			_make_move("x1", "라운드하우스 강킥 (그로기)", 4.2, 0.060, 0.14, 0.264, 0.26, 0.0, 0.84, 2.16, col_g, {
				"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
				"motion_style": "mixamo_roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 5.6, "impact_progress": 0.24, "hitstop_bonus": 0.016,
				"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
			}),
			_make_move("x2", "샤파 지라토리아 바운드 킥!!", 5.2, 0.056, 0.17, 0.302, 0.62, -6.0, 1.06, 2.28, col_r, {
				"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 6.6, "causes_knockdown": false,
				"opens_chase": true, "chain_finisher": true, "combo_ext_type": "ground_bound",
				"motion_style": "mixamo_chapa_giratoria", "emit_socket": "right_foot", "step_in_impulse": 6.2, "impact_progress": 0.36,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
				"vfx_element": "flame", "hitstop_bonus": 0.024,
			}),
		],
		"dash_c": _make_move("d_c", "로우 킥 나락쓸기 (그로기!)", 3.8, 0.082, 0.15, 0.24, 0.26, 0.0, 0.88, 2.12, col_g, {
			"kneel_stagger": true, "fighter_hit_reaction": "kneel",
			"motion_style": "low_sweep_kick", "emit_socket": "right_foot", "step_in_impulse": 11.4,
			"hit_zone": "low", "ground_reaction": "kneel", "air_reaction": "air_hit",
		}),
		"dash_x": _make_move("d_x", "대시 드롭 킥!", 5.4, 0.100, 0.18, 0.26, 8.4, 4.2, 0.96, 2.24, col_r, {
			"is_strong_mp": true, "breaks_guard": true, "causes_bounce": false, "causes_knockdown": true,
			"motion_style": "mixamo_drop_kick", "emit_socket": "right_foot", "step_in_impulse": 12.6, "impact_progress": 0.36,
			"vfx_element": "flame", "hitstop_bonus": 0.022,
		}),
		"air_c": _make_move("air_c", "공중 돌려차기", 2.8, 0.072, 0.14, 0.20, 0.45, 4.5, 0.84, 2.12, col_g, {
			"opens_chase": true, "motion_style": "mixamo_martelo_kick", "emit_socket": "left_foot", "step_in_impulse": 3.8, "impact_progress": 0.26,
		}),
		"air_x": _make_move("air_x", "공중 낙하 도끼찍기!", 4.6, 0.086, 0.18, 0.23, 5.8, -7.2, 0.96, 2.30, col_r, {
			"is_strong_mp": true, "causes_bounce": false, "causes_knockdown": true,
			"motion_style": "bounce_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 3.4,
			"vfx_element": "flame", "hitstop_bonus": 0.022,
		}),
		"specials": {
			# A. 발차기 -> 평범이 변형: 중량 도끼차기! (Vicon ACCAD 실모캡)
			"a_s": _make_move("morph_bal_kick", "[평범·발차기] 크림슨 도끼차기!", 5.2, 0.092, 0.18, 0.23, 0.65, 0.0, 0.86, 2.35, col_r, {
				"slot": "a_s", "mp_cost": 12.0, "special_mode": "morph_bal_kick",
				"causes_bounce": false, "opens_chase": true,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
				"motion_style": "mocap_accad_axe_kick", "emit_socket": "right_foot", "step_in_impulse": 6.2,
				"vfx_element": "flame", "hitstop_bonus": 0.022,
			}),
			# B. 돌진격 -> 평범이 변형: 돌파 강타!
			"d_x": _make_move("morph_bal_rush", "[평범·돌진격] 크림슨 돌파 강타!", 5.4, 0.084, 0.22, 0.24, 0.85, 0.0, 0.86, 2.45, col_g, {
				"slot": "d_x", "mp_cost": 18.0, "special_mode": "morph_bal_rush",
				"causes_bounce": false, "opens_chase": true,
				"motion_style": "bounce_axe_slam", "emit_socket": "right_hand", "step_in_impulse": 13.8,
				"vfx_element": "flame", "hitstop_bonus": 0.020,
			}),
			# C. 강타/어퍼 -> 평범이 변형: 가드 브레이크 강펀치!
			"a_b": _make_move("morph_bal_upper", "[평범·강타] 가드브레이크 강펀치!", 6.4, 0.115, 0.19, 0.26, 1.2, 0.0, 0.96, 2.55, col_r, {
				"slot": "a_b", "mp_cost": 20.0, "special_mode": "morph_bal_upper",
				"breaks_guard": true, "causes_bounce": false, "opens_chase": true,
				"motion_style": "bounce_axe_slam", "emit_socket": "right_hand", "step_in_impulse": 8.5,
				"vfx_element": "flame", "hitstop_bonus": 0.024,
			}),
			# D. 필살 슬램 -> 평범이 변형: 니잽 투 어퍼컷 2연 강타 피니시!
			"a_x": _make_move("morph_bal_slam", "[평범·슬램] 니잽 투 어퍼컷 피니시!", 12.4, 0.115, 0.32, 0.30, 9.8, 6.2, 0.96, 2.65, col_r, {
				"slot": "a_x", "mp_cost": 30.0, "special_mode": "morph_bal_slam", "breaks_guard": true,
				"causes_knockdown": true, "causes_bounce": false, "hits": 2, "hyper_armor": true,
				"motion_style": "mixamo_knee_jabs_uppercut", "emit_socket": "left_hand", "step_in_impulse": 6.5,
				"vfx_element": "flame", "hitstop_bonus": 0.028,
			}),
			"j_x": _make_move("morph_bal_air_fin", "[평범·공중] 스카이 메테오 찍기!", 6.0, 0.088, 0.42, 0.26, 8.2, -6.4, 1.00, 2.90, col_g, {
				"slot": "j_x", "mp_cost": 22.0, "special_mode": "morph_bal_air_fin",
				"causes_bounce": false, "causes_knockdown": true, "opens_chase": false,
				"motion_style": "bounce_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 3.8,
				"vfx_element": "flame", "hitstop_bonus": 0.024,
			}),
		},
	}


# ==============================================================================
# 3. 💪 뚱이 (Heavy / 세비지 버서커·마이티 팔라딘 — 땅찍 + 큰 데미지 + 강력 넉백!)
# ==============================================================================
static func _build_heavy() -> Dictionary:
	var col_a := Color(1.0, 0.62, 0.14)
	var col_f := Color(0.98, 0.32, 0.10)
	return {
		"id": BODY_HEAVY,
		"name": "뚱이",
		"short": "뚱이",
		"role_badge": "땅찍 · 고딜",
		"combo_style": "땅찍 슬램 · 확정 고데미지 · 대형 넉백",
		"native_style": CharacterStyleData.StyleId.BRAWLER,
		"weapon_archetype": "heavy",
		"color": col_a,
		"accent": col_f,
		"max_hp": 120.0,
		"max_mp": 100.0,
		"max_guard_hp": 120.0,
		"move_speed": 6.5,
		"dash_speed": 11.4,
		"jump_velocity": 12.6,
		"speed_mult": 0.85,
		"jump_mult": 0.88,
		"reach_mult": 1.18,
		"atk_speed_mult": 0.90,
		"kb_taken_mult": 0.70,
		"capsule_radius": 0.54,
		"capsule_height": 1.88,
		"rig_scale": Vector3(1.44, 1.06, 1.44),
		"stats": {"str": 10, "tec": 4, "spd": 3, "jmp": 4, "def": 10},
		"cx_allowed_steps": [1],
		"gimmick": "[뚱이] 0MP: 대시X(강경직)→X홀드(넉백) / MP확장: 대시X→XC(유일 가드무시 잡기 고바운드)→풀차지 홈런! / C·C·C 3타 다운",
		"desc": "초중량 파워 파이터! 대시X 강경직 후 X홀드 넉백 또는 XC 유일 가드무시 패대기 잡기 고바운딩→풀차지 장외 홈런! C·C·C 3타 무꿇→땅찍!",
		"awk_title": "버서커 타이탄 각성!!",
		"awk_color": col_a,
		"morph_summary": [
			"0 MP 기본: 대시 X(어깨치기 강경직) → X 홀드(제자리 풀차지 넉백, 2타 완결)!",
			"MP 확장(22MP): 대시 X → XC(뚱이 유일 가드무시 패대기 고바운드) → 풀차지 홈런!",
			"지상 평타: C1 래리어트 → C2 무꿇 해머 → C3 대지 땅찍(3타 다운 완결)",
			"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
		],
		# Faithful Mighty Paladin / Savage Berserker 3-hit chain: C1 swing -> C2 kneel stagger -> C3 hyper-armor ground slam!
		"c_combo": [
			_make_move("c1", "브루트 와일드 스윙", 3.8, 0.070, 0.15, 0.288, 1.4, 0.0, 0.46, 2.36, col_a, {
				"motion_style": "mixamo_mutant_swiping", "emit_socket": "left_hand", "step_in_impulse": 5.2, "melee_reach": 2.36, "impact_progress": 0.26, "hitstop_bonus": 0.018,
				"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			}),
			_make_move("c2", "헤비 무꿇 훅!", 4.8, 0.072, 0.16, 0.292, 0.55, 0.0, 0.86, 2.44, col_f, {
				"kneel_stagger": true, "fighter_hit_reaction": "kneel",
				"motion_style": "mixamo_hook_punch", "emit_socket": "right_hand", "step_in_impulse": 5.8, "melee_reach": 2.44, "impact_progress": 0.28, "hitstop_bonus": 0.022,
				"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
			}),
			_make_move("c3", "세비지 대지 땅찍!!", 7.8, 0.138, 0.20, 0.26, 10.8, 5.4, 0.94, 2.95, col_f, {
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
				"ground_slam_crush": true, "hyper_armor": true, "hits_downed": true,
				"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 6.0,
				"vfx_element": "magma", "hitstop_bonus": 0.032,
			}),
		],
		"cx_branch": _make_move("cx_branch", "헤비 숄더 패대기 크러시!", 8.0, 0.125, 0.18, 0.26, 13.0, 5.2, 0.92, 2.65, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "chain_finisher": true, "hyper_armor": true, "ground_slam_crush": true,
			"motion_style": "mixamo_shoulder_throw", "emit_socket": "right_hand", "step_in_impulse": 8.6, "impact_progress": 0.36,
			"vfx_element": "magma", "hitstop_bonus": 0.028,
		}),
		"x_combo": [
			_make_move("x1", "슈퍼아머 세비지 땅찍 바운딩!!", 7.8, 0.138, 0.20, 0.26, 0.90, -6.0, 1.06, 3.05, col_a, {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": false, "causes_bounce": true, "bounce_vy": 6.5,
				"opens_chase": true, "combo_ext_type": "ground_bound",
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
				"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 5.4,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
				"vfx_element": "magma", "hitstop_bonus": 0.032,
			}),
			_make_move("x2", "홈런 벽꽝 크래시!", 9.6, 0.142, 0.20, 0.28, 15.8, 6.6, 1.00, 2.90, col_f, {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
				"can_wall_splat": true, "combo_ext_type": "wall_splat", "hyper_armor": true,
				"motion_style": "mixamo_hook_punch", "emit_socket": "right_hand", "step_in_impulse": 7.8,
				"vfx_element": "magma", "hitstop_bonus": 0.034,
			}),
		],
		"dash_c": _make_move("d_c", "헤비 배 박치기!", 5.6, 0.115, 0.18, 0.30, 10.2, 3.8, 0.88, 2.50, col_a, {
			"hyper_armor": true, "causes_knockdown": true,
			"motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 11.4,
			"vfx_element": "magma", "hitstop_bonus": 0.024,
		}),
		"dash_x": _make_move("d_x", "버서커 불도저 태클!", 8.6, 0.092, 0.20, 0.35, 14.8, 5.6, 1.00, 2.75, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "hits_downed": true,
			"motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 12.6,
			"vfx_element": "magma", "hitstop_bonus": 0.030,
		}),
		"air_c": _make_move("air_c", "공중 해머 펀치", 4.8, 0.108, 0.16, 0.26, 7.6, -3.6, 0.84, 2.45, col_a, {
			"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 3.0, "hitstop_bonus": 0.020,
		}),
		"air_x": _make_move("air_x", "바디프레스 땅찍!!", 7.8, 0.130, 0.22, 0.34, 12.2, -6.8, 1.00, 3.30, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
			"ground_slam_crush": true, "hits_downed": true,
			"motion_style": "savage_ground_slam", "emit_socket": "chest", "step_in_impulse": 2.6,
			"vfx_element": "magma", "hitstop_bonus": 0.032,
		}),
		"specials": {
			# A. 발차기 -> 뚱이 변형: 대지 스톰프 땅찍 (광역 고딜 + 큰 넉백!)
			"a_s": _make_move("morph_heavy_kick", "[뚱이·발차기] 대지 스톰프 땅찍!", 8.6, 0.145, 0.22, 0.34, 12.2, 5.4, 0.98, 3.40, col_a, {
				"slot": "a_s", "mp_cost": 14.0, "special_mode": "morph_heavy_kick",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
				"motion_style": "savage_ground_slam", "emit_socket": "right_foot", "step_in_impulse": 4.4,
				"vfx_element": "magma", "hitstop_bonus": 0.030,
			}),
			# B. 돌진격 -> 뚱이 변형: 세비지 불도저 돌격 (슈아 + 가브 + 링아웃급 넉백!)
			"d_x": _make_move("morph_heavy_rush", "[뚱이·돌진격] 세비지 불도저 돌격!", 9.4, 0.128, 0.26, 0.34, 15.6, 5.8, 1.00, 2.95, col_f, {
				"slot": "d_x", "mp_cost": 20.0, "special_mode": "morph_heavy_rush",
				"breaks_guard": true, "causes_knockdown": true, "hyper_armor": true,
				"motion_style": "dash_shoulder_ram", "emit_socket": "chest", "step_in_impulse": 13.4,
				"vfx_element": "magma", "hitstop_bonus": 0.030,
			}),
			# C. 강타/어퍼 -> 뚱이 변형: 타이탄 해머 크러시 (슈아 땅찍 초고딜!)
			"a_b": _make_move("morph_heavy_upper", "[뚱이·강타] 타이탄 해머 땅찍!", 11.4, 0.160, 0.22, 0.36, 15.4, 6.4, 1.06, 3.50, col_f, {
				"slot": "a_b", "mp_cost": 22.0, "special_mode": "morph_heavy_upper",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
				"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 6.4,
				"vfx_element": "magma", "hitstop_bonus": 0.036,
			}),
			# D. 필살 슬램 -> 뚱이 변형: 대지 분쇄 땅찍 (최강 단발 고딜 + 초대형 넉백!)
			"a_x": _make_move("morph_heavy_slam", "[뚱이·슬램] 대지 분쇄 땅찍!!", 17.5, 0.200, 0.26, 0.42, 19.5, 7.6, 1.15, 4.50, col_f, {
				"slot": "a_x", "mp_cost": 32.0, "special_mode": "morph_heavy_slam",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
				"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 5.5,
				"vfx_element": "magma", "hitstop_bonus": 0.042,
			}),
			"j_x": _make_move("morph_heavy_air_fin", "[뚱이·공중] 메테오 바디프레스!", 10.6, 0.130, 0.48, 0.34, 14.4, 6.4, 1.04, 4.00, col_f, {
				"slot": "j_x", "mp_cost": 22.0, "special_mode": "morph_heavy_air_fin",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
				"motion_style": "savage_ground_slam", "emit_socket": "chest", "step_in_impulse": 2.8,
				"vfx_element": "magma", "hitstop_bonus": 0.034,
			}),
		},
	}


# ==============================================================================
# Wave 21: 1 SHARED WEAPON -> 3 COMPLETELY DIFFERENT BODY MOVESETS!
# ("세 개를 만든 게 아니라, 하나의 무기를 3체형이 완전히 다르게 쓰는 느낌!")
# ==============================================================================
static func _apply_weapon_morph(cfg: Dictionary, body_id: String, weapon_id: String) -> void:
	var col_p: Color = cfg.get("color", Color.CYAN) as Color
	var col_a: Color = cfg.get("accent", Color.WHITE) as Color
	cfg["gimmick"] = get_weapon_morph_summary(body_id, weapon_id)
	cfg["role_badge"] = get_weapon_morph_role_tag(body_id, weapon_id)

	if weapon_id == WEAPON_GLOVES:
		cfg["weapon_archetype"] = "fist"
		match body_id:
			BODY_AGILE:
				cfg["reach_mult"] = 1.02
				cfg["morph_summary"] = [
					"0 MP 기본: C → X(서머솔트) → [V] 추격 → 공중 C → 공중 C → 공중 X(단타 다운)!",
					"MP 확장(18MP): 공중 C·C → 공중 XC(어퍼컷) → 2차 [V] 추격 → 공중 마무리!",
					"지상 평타: C1 플리커 잽 → C2 로우 스냅 킥 → C3 백스핀 하이킥(3타 다운 완결)",
					"피격 반격(28MP): 공중/바운드 중 [VV] 백덤블링 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "플리커 잽", 1.9, 0.054, 0.11, 0.204, 0.20, 0.0, 0.36, 1.98, col_p, {
						"motion_style": "mixamo_lead_jab", "emit_socket": "left_hand", "step_in_impulse": 4.8, "melee_reach": 1.96, "impact_progress": 0.22,
						"hit_zone": "head", "ground_reaction": "light", "air_reaction": "air_hit",
					}),
					_make_move("c2", "스피드 엘보 스매시", 2.2, 0.052, 0.11, 0.220, 0.24, 0.0, 0.38, 2.04, col_p, {
						"motion_style": "mixamo_elbow_punch", "emit_socket": "right_hand", "step_in_impulse": 5.0, "melee_reach": 2.00, "impact_progress": 0.28,
						"hit_zone": "head", "ground_reaction": "light", "air_reaction": "air_hit",
					}),
					_make_move("c3", "질풍 스피닝 백킥 (다운 피니시)", 3.3, 0.056, 0.14, 0.274, 7.8, 3.6, 0.78, 2.16, col_p, {
						"causes_knockdown": true, "chain_finisher": true,
						"motion_style": "roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 6.0, "impact_progress": 0.26,
						"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
					}),
				]
				cfg["cx_branch"] = _make_move("cx_branch", "서머솔트 킥 띄우기! (→[V] 추격!)", 4.0, 0.072, 0.19, 0.22, 0.28, 14.2, 1.24, 2.28, col_p, {
					"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
					"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
				})
				cfg["x_combo"] = [
					_make_move("x1", "스피드 사이드 킥 (그로기)", 3.5, 0.052, 0.12, 0.230, 0.22, 0.0, 0.80, 2.10, col_p, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
						"motion_style": "mixamo_side_kick", "emit_socket": "right_foot", "step_in_impulse": 5.6, "impact_progress": 0.26, "hitstop_bonus": 0.014,
						"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
					}),
					_make_move("x2", "스카이 수직 하늘차기!! (→[V]!)", 4.4, 0.082, 0.19, 0.24, 0.30, 14.2, 1.24, 2.24, col_a, {
						"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
						"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.2,
						"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
					}),
				]
				cfg["dash_c"] = _make_move("d_c", "질풍 슬라이딩 킥 (그로기)", 3.2, 0.076, 0.13, 0.21, 0.22, 0.0, 0.78, 2.16, col_p, {
					"kneel_stagger": true, "fighter_hit_reaction": "kneel",
					"motion_style": "low_sweep_kick", "emit_socket": "right_foot", "step_in_impulse": 13.4,
					"hit_zone": "low", "ground_reaction": "kneel", "air_reaction": "air_hit",
				})
				cfg["dash_x"] = _make_move("d_x", "질풍 대시 올려차기!! (→[V] 추격!)", 4.6, 0.078, 0.19, 0.24, 0.34, 14.2, 1.24, 2.28, col_a, {
					"is_strong_mp": true, "opens_chase": true,
					"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 14.8,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
				})
				cfg["air_c"] = _make_move("air_c", "공중 허리케인 킥", 2.7, 0.066, 0.12, 0.16, 0.25, 5.8, 0.80, 2.45, col_p, {
					"opens_chase": true,
					"motion_style": "mixamo_hurricane_kick", "emit_socket": "left_foot", "step_in_impulse": 3.8, "impact_progress": 0.24,
					"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
				})
				cfg["air_x"] = _make_move("air_x", "공중 바닥 내리꽂기 피니시!", 4.5, 0.070, 0.15, 0.22, 6.8, -9.5, 0.88, 2.65, col_a, {
					"is_strong_mp": true, "causes_bounce": false, "extra_air_bound": false, "causes_knockdown": true, "hits": 1, "chain_finisher": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 3.6,
					"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
				})

			BODY_HEAVY:
				cfg["reach_mult"] = 1.22
				cfg["morph_summary"] = [
					"0 MP 기본: 대시 X(어깨치기 강경직) → X 홀드(제자리 풀차지 넉백, 2타 완결)!",
					"MP 확장(22MP): 대시 X → XC(뚱이 유일 가드무시 패대기 고바운드) → 풀차지 홈런!",
					"지상 평타: C1 크로스 훅 → C2 무꿇 보디 → C3 양손 글러브 땅찍(3타 다운 완결)",
					"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "헤비급 와일드 스윙", 4.2, 0.112, 0.15, 0.25, 1.3, 0.0, 0.46, 2.36, col_p, {
						"motion_style": "mixamo_mutant_swiping", "emit_socket": "left_hand", "step_in_impulse": 5.0, "melee_reach": 2.34, "impact_progress": 0.38, "hitstop_bonus": 0.020,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c2", "헤비 무꿇 보디 훅!", 5.2, 0.118, 0.16, 0.25, 0.50, 0.0, 0.86, 2.44, col_a, {
						"kneel_stagger": true, "fighter_hit_reaction": "kneel",
						"motion_style": "mocap_accad_body_hook", "emit_socket": "left_hand", "step_in_impulse": 5.6, "melee_reach": 2.42, "impact_progress": 0.36, "hitstop_bonus": 0.024,
						"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
					}),
					_make_move("c3", "양손 글러브 대지 땅찍!!", 8.4, 0.138, 0.20, 0.26, 10.4, 5.2, 0.94, 3.05, col_a, {
						"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"ground_slam_crush": true, "hyper_armor": true, "hits_downed": true,
						"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 6.4,
						"vfx_element": "magma", "hitstop_bonus": 0.034,
					}),
				]
				cfg["x_combo"] = [
					_make_move("x1", "슈아 양손 글러브 바운딩!!", 8.4, 0.138, 0.20, 0.26, 0.90, -6.4, 1.06, 3.12, col_p, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": false, "causes_bounce": true, "bounce_vy": 6.5,
						"opens_chase": true, "combo_ext_type": "ground_bound",
						"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
						"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 5.6,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "magma", "hitstop_bonus": 0.034,
					}),
					_make_move("x2", "헤비급 벽꽝 홈런 훅!!", 10.2, 0.142, 0.20, 0.28, 16.8, 6.8, 1.00, 2.95, col_a, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"can_wall_splat": true, "combo_ext_type": "wall_splat", "hyper_armor": true,
						"motion_style": "mixamo_hook_punch", "emit_socket": "right_hand", "step_in_impulse": 8.0, "impact_progress": 0.36,
						"vfx_element": "magma", "hitstop_bonus": 0.036,
					}),
				]
				cfg["air_x"] = _make_move("air_x", "양손 글러브 메테오 땅찍!!", 8.4, 0.128, 0.20, 0.28, 12.8, -7.2, 0.96, 3.40, col_a, {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
					"ground_slam_crush": true, "hits_downed": true,
					"motion_style": "savage_ground_slam", "emit_socket": "right_hand", "step_in_impulse": 2.8,
					"vfx_element": "magma", "hitstop_bonus": 0.034,
				})

			_:
				# BODY_BALANCED + Boxing Gloves: Mixamo 3-hit C (Jab->BodyJabCross->Hook) + X->X (SideKick->Chapa Bounce) + C->C->X 1st Bound!
				cfg["reach_mult"] = 1.05
				cfg["morph_summary"] = [
					"0 MP 기본: C → C → X(회전킥 1차 바운딩) → 대시 C(건져올리기) → X(밀쳐내기 다운)!",
					"MP 확장(20MP): 대시 C → 대시 XC(고딜) / Z+X(이지) [2차 바운딩, 3차 금지]!",
					"지상 기본기: C1 리드잽 → C2 바디잽크로스 → C3 훅 피니시(3타 다운) · X1 사이드킥 → X2 바운드 킥!",
					"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "챔피언 리드 잽", 2.1, 0.064, 0.11, 0.204, 0.24, 0.0, 0.37, 1.98, col_a, {
						"motion_style": "mixamo_lead_jab", "emit_socket": "left_hand", "step_in_impulse": 4.8, "melee_reach": 1.96, "impact_progress": 0.08,
						"hit_zone": "head", "ground_reaction": "light", "air_reaction": "air_hit",
					}),
					_make_move("c2", "바디 잽 라이트 크로스", 2.4, 0.052, 0.12, 0.230, 0.26, 0.0, 0.40, 2.02, col_a, {
						"motion_style": "mixamo_body_jab_cross", "emit_socket": "right_hand", "step_in_impulse": 5.2, "melee_reach": 2.00, "impact_progress": 0.34,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c3", "챔피언 어크로스 훅 (다운 피니시)", 4.0, 0.056, 0.15, 0.296, 8.4, 3.8, 0.80, 2.22, col_p, {
						"causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"motion_style": "bounce_axe_slam", "emit_socket": "right_hand", "step_in_impulse": 6.0, "melee_reach": 2.16, "impact_progress": 0.34,
						"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "flame", "hitstop_bonus": 0.022,
					}),
				]
				cfg["cx_branch"] = _make_move("cx_branch", "샤파 지라토리아 1차 바운딩! (→대시 C!)", 4.6, 0.048, 0.17, 0.254, 0.62, -6.0, 1.06, 2.28, col_p, {
					"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 6.6, "causes_knockdown": false, "opens_chase": true,
					"chain_finisher": true, "combo_ext_type": "ground_bound",
					"motion_style": "mixamo_chapa_giratoria", "emit_socket": "right_foot", "step_in_impulse": 6.0, "impact_progress": 0.36,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
				cfg["x_combo"] = [
					_make_move("x1", "챔피언 사이드 킥 (그로기)", 4.4, 0.056, 0.14, 0.254, 0.26, 0.0, 0.84, 2.16, col_a, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
						"motion_style": "mixamo_side_kick", "emit_socket": "right_foot", "step_in_impulse": 5.6, "impact_progress": 0.26, "hitstop_bonus": 0.016,
						"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
					}),
					_make_move("x2", "샤파 지라토리아 바운드 킥!!", 5.4, 0.056, 0.17, 0.300, 0.62, -6.0, 1.06, 2.28, col_p, {
						"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 6.6, "causes_knockdown": false,
						"opens_chase": true, "chain_finisher": true, "combo_ext_type": "ground_bound",
						"motion_style": "mixamo_chapa_giratoria", "emit_socket": "right_foot", "step_in_impulse": 6.2, "impact_progress": 0.36,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "flame", "hitstop_bonus": 0.024,
					}),
				]
				cfg["air_x"] = _make_move("air_x", "공중 수직 해머 찍기!!", 4.8, 0.084, 0.16, 0.23, 5.8, -7.2, 0.88, 2.34, col_p, {
					"is_strong_mp": true, "causes_bounce": false, "causes_knockdown": true, "chain_finisher": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "right_hand", "step_in_impulse": 3.4,
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})

	elif weapon_id == WEAPON_SWORD:
		match body_id:
			BODY_AGILE:
				cfg["weapon_archetype"] = "sword"
				cfg["reach_mult"] = 1.12
				cfg["morph_summary"] = [
					"0 MP 기본: C → X(서머솔트) → [V] 추격 → 공중 C → 공중 C → 공중 X(단타 다운)!",
					"MP 확장(18MP): 공중 C·C → 공중 XC(어퍼컷) → 2차 [V] 추격 → 공중 마무리!",
					"지상 평타: C1 발도 베기 → C2 역수 횡참 → C3 백스핀 하이킥(3타 다운 완결)",
					"피격 반격(28MP): 공중/바운드 중 [VV] 백덤블링 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "쾌속 발도 베기", 2.0, 0.078, 0.11, 0.18, 0.22, 0.0, 0.36, 2.24, col_p, {
						"motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip", "step_in_impulse": 5.0, "melee_reach": 2.24,
						"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					}),
					_make_move("c2", "역수 횡참", 2.3, 0.082, 0.11, 0.19, 0.26, 0.0, 0.38, 2.28, col_p, {
						"motion_style": "sword_slash_left", "emit_socket": "weapon_tip", "step_in_impulse": 5.2, "melee_reach": 2.28,
						"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					}),
					_make_move("c3", "라운드하우스 하이킥 베기 (다운 피니시)", 3.4, 0.090, 0.14, 0.24, 7.8, 3.6, 0.78, 2.38, col_p, {
						"causes_knockdown": true, "chain_finisher": true,
						"motion_style": "mixamo_roundhouse_kick", "emit_socket": "right_foot", "step_in_impulse": 6.0,
						"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
					}),
				]
				cfg["cx_branch"] = _make_move("cx_branch", "발도 서머솔트 올려차기!! (→[V]!)", 4.2, 0.072, 0.19, 0.22, 0.28, 14.2, 1.24, 2.42, col_p, {
					"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
					"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.024,
				})
				cfg["x_combo"] = [
					_make_move("x1", "칼등 급소 치기 (그로기)", 3.6, 0.082, 0.12, 0.20, 0.22, 0.0, 0.80, 2.32, col_p, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
						"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 5.4, "hitstop_bonus": 0.016,
						"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
					}),
					_make_move("x2", "스카이 수직 하늘차기!! (→[V]!)", 4.6, 0.082, 0.19, 0.24, 0.30, 14.2, 1.24, 2.40, col_a, {
						"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
						"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
						"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.024,
					}),
				]
				cfg["dash_c"] = _make_move("d_c", "일섬 발도 베기 (그로기)", 3.4, 0.076, 0.14, 0.21, 0.22, 0.0, 0.78, 2.42, col_p, {
					"kneel_stagger": true, "fighter_hit_reaction": "kneel",
					"motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip", "step_in_impulse": 13.6,
					"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
				})
				cfg["dash_x"] = _make_move("d_x", "질풍 대시 올려차기!! (→[V] 추격!)", 4.8, 0.078, 0.19, 0.24, 0.34, 14.2, 1.24, 2.44, col_a, {
					"is_strong_mp": true, "opens_chase": true,
					"motion_style": "sky_kick_launch", "emit_socket": "right_foot", "step_in_impulse": 14.8,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
				})
				cfg["air_c"] = _make_move("air_c", "공중 쾌속참!", 2.8, 0.066, 0.12, 0.16, 0.25, 5.8, 0.80, 2.55, col_p, {
					"opens_chase": true,
					"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 4.0,
					"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.014,
				})
				cfg["air_x"] = _make_move("air_x", "공중 투구깨기 내리꽂기!", 4.6, 0.070, 0.15, 0.22, 6.8, -9.5, 0.88, 2.65, col_a, {
					"is_strong_mp": true, "causes_bounce": false, "extra_air_bound": false, "causes_knockdown": true, "hits": 1, "chain_finisher": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 3.8,
					"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
				})

			BODY_HEAVY:
				cfg["weapon_archetype"] = "heavy"
				cfg["reach_mult"] = 1.32
				cfg["morph_summary"] = [
					"0 MP 기본: 대시 X(어깨치기 강경직) → X 홀드(제자리 풀차지 넉백, 2타 완결)!",
					"MP 확장(22MP): 대시 X → XC(뚱이 유일 가드무시 패대기 고바운드) → 풀차지 홈런!",
					"지상 평타: C1 대검 횡베기 → C2 무꿇 역강타 → C3 대검 대지 땅찍(3타 다운 완결)",
					"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "거구 대검 횡베기", 4.5, 0.114, 0.15, 0.25, 1.8, 0.0, 0.46, 2.75, col_p, {
						"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 4.8, "melee_reach": 2.75, "hitstop_bonus": 0.022,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c2", "세비지 무꿇 역강타!", 5.5, 0.120, 0.16, 0.25, 0.60, 0.0, 0.86, 2.84, col_a, {
						"kneel_stagger": true, "fighter_hit_reaction": "kneel",
						"motion_style": "sword_slash_left", "emit_socket": "weapon_tip", "step_in_impulse": 5.4, "melee_reach": 2.84, "hitstop_bonus": 0.026,
						"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
					}),
					_make_move("c3", "양손 대검 대지 찍기!!", 8.8, 0.140, 0.21, 0.27, 11.2, 5.8, 0.96, 3.35, col_a, {
						"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"ground_slam_crush": true, "hyper_armor": true, "hits_downed": true,
						"motion_style": "savage_ground_slam", "emit_socket": "weapon_tip", "step_in_impulse": 6.4,
						"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "magma", "hitstop_bonus": 0.036,
					}),
				]
				cfg["x_combo"] = [
					_make_move("x1", "슈아 세비지 대검 바운딩!!", 8.8, 0.140, 0.21, 0.27, 0.90, -6.6, 1.06, 3.40, col_p, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": false, "causes_bounce": true, "bounce_vy": 6.5,
						"opens_chase": true, "combo_ext_type": "ground_bound",
						"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true,
						"motion_style": "savage_ground_slam", "emit_socket": "weapon_tip", "step_in_impulse": 5.8,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "magma", "hitstop_bonus": 0.036,
					}),
					_make_move("x2", "세비지 벽꽝 대검 횡참!!", 10.6, 0.144, 0.20, 0.28, 17.2, 7.0, 1.02, 3.25, col_a, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"can_wall_splat": true, "combo_ext_type": "wall_splat", "hyper_armor": true,
						"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 8.2,
						"vfx_element": "magma", "hitstop_bonus": 0.038,
					}),
				]
				cfg["dash_x"] = _make_move("d_x", "세비지 대검 불도저 베기!", 9.2, 0.110, 0.20, 0.28, 15.6, 5.8, 0.96, 3.10, col_a, {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "hyper_armor": true, "hits_downed": true,
					"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 12.8,
					"vfx_element": "magma", "hitstop_bonus": 0.032,
				})
				cfg["air_x"] = _make_move("air_x", "공중 대검 대지 일도양단!!", 8.8, 0.130, 0.21, 0.28, 13.4, -7.4, 0.98, 3.60, col_a, {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
					"ground_slam_crush": true, "hits_downed": true,
					"motion_style": "savage_ground_slam", "emit_socket": "weapon_tip", "step_in_impulse": 2.8,
					"vfx_element": "magma", "hitstop_bonus": 0.036,
				})

			_:
				# BODY_BALANCED + Blade Sword: Unified 3-hit C knockdown + C->C->X 1st Bound!
				cfg["weapon_archetype"] = "sword"
				cfg["reach_mult"] = 1.15
				cfg["morph_summary"] = [
					"0 MP 기본: C → C → X(1차 바운딩) → 대시 C(건져올리기) → X(밀쳐내기 다운)!",
					"MP 확장(20MP): 대시 C → 대시 XC(고딜) / Z+X(이지) [2차 바운딩, 3차 금지]!",
					"지상 평타: C1 사선 베기 → C2 역수 되베기 → C3 투구깨기 강타(3타 다운 완결)",
					"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "정면 사선 베기", 2.2, 0.088, 0.11, 0.18, 0.24, 0.0, 0.37, 2.30, col_a, {
						"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 4.6, "melee_reach": 2.30,
						"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					}),
					_make_move("c2", "역수 되베기", 2.5, 0.092, 0.12, 0.19, 0.26, 0.0, 0.40, 2.34, col_a, {
						"motion_style": "sword_slash_left", "emit_socket": "weapon_tip", "step_in_impulse": 4.8, "melee_reach": 2.34,
						"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					}),
					_make_move("c3", "투구깨기 강타 (다운 피니시)", 4.2, 0.104, 0.15, 0.25, 8.6, 3.8, 0.80, 2.52, col_p, {
						"causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 5.8,
						"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "flame", "hitstop_bonus": 0.024,
					}),
				]
				cfg["cx_branch"] = _make_move("cx_branch", "투구깨기 1차 바운딩! (→대시 C!)", 4.8, 0.082, 0.17, 0.22, 0.62, -6.0, 1.06, 2.55, col_p, {
					"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 6.6, "causes_knockdown": false, "opens_chase": true,
					"chain_finisher": true, "combo_ext_type": "ground_bound",
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 5.8,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
				cfg["x_combo"] = [
					_make_move("x1", "자루 치기 (그로기)", 4.5, 0.092, 0.14, 0.23, 0.26, 0.0, 0.84, 2.35, col_a, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "kneel",
						"motion_style": "sword_slash_left", "emit_socket": "weapon_tip", "step_in_impulse": 5.2, "hitstop_bonus": 0.016,
						"hit_zone": "body", "ground_reaction": "kneel", "air_reaction": "air_hit",
					}),
					_make_move("x2", "샤파 지라토리아 바운드 킥!!", 5.6, 0.096, 0.17, 0.26, 0.62, -6.0, 1.06, 2.52, col_p, {
						"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 6.6, "causes_knockdown": false,
						"opens_chase": true, "chain_finisher": true, "combo_ext_type": "ground_bound",
						"motion_style": "mixamo_chapa_giratoria", "emit_socket": "right_foot", "step_in_impulse": 5.8,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "flame", "hitstop_bonus": 0.024,
					}),
				]
				cfg["dash_x"] = _make_move("d_x", "대시 투구깨기 강타!!", 5.6, 0.098, 0.16, 0.26, 8.6, 4.2, 0.88, 2.58, col_p, {
					"is_strong_mp": true, "breaks_guard": true, "causes_bounce": false, "causes_knockdown": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 12.8,
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
				cfg["air_c"] = _make_move("air_c", "공중 횡베기", 3.1, 0.070, 0.14, 0.20, 0.45, 4.6, 0.78, 2.48, col_a, {
					"opens_chase": true, "motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 4.0,
				})
				cfg["air_x"] = _make_move("air_x", "공중 낙하 투구깨기!!", 5.0, 0.086, 0.16, 0.23, 5.8, -7.2, 0.88, 2.62, col_p, {
					"is_strong_mp": true, "causes_bounce": false, "causes_knockdown": true, "chain_finisher": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 3.6,
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
