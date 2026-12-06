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


static func get_modular_v2_body_id(body_id: String, gender: String = "") -> String:
	var g := gender.strip_edges().to_lower()
	if not (g in ["male", "female"]):
		g = "female" if body_id == BODY_AGILE else "male"
	match body_id:
		BODY_AGILE:
			return "body_%s_agile" % g
		BODY_HEAVY:
			return "body_%s_heavy" % g
		_:
			return "body_%s_balanced" % g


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
					return "[복싱 글러브 × 뚱이] C·C·C 3타 다운(양손 글러브 땅찍) · X→X 땅찍→대지 분쇄 · 누운 상대 X·C3·ZX OTG 땅찍기!"
				_:
					return "[복싱 글러브 × 평범이] C·C·C 3타 다운 · C→C→X(1차 바운드)→대시C→X / 대시XC·Z+X 2차 바운드!"
		WEAPON_SWORD:
			match body_id:
				BODY_AGILE:
					return "[한 자루의 검 × 날렵이] C·C·C 3타 다운 · C→X 띄우기→[V] 공중C·C·X(단타 다운) · 공중XC→2차[V]!"
				BODY_HEAVY:
					return "[한 자루의 검 × 뚱이] C·C·C 3타 다운(양손 대검 찍기) · X→X 대검 땅찍→대지 분쇄 · 누운 상대 X·C3·ZX OTG 땅찍기!"
				_:
					return "[한 자루의 검 × 평범이] C·C·C 3타 다운 · C→C→X(1차 바운드)→대시C→X / 대시XC·Z+X 2차 바운드!"
		_:
			match body_id:
				BODY_AGILE:
					return "[맨손 × 날렵이] C·C·C 3타 다운 · C→X 서머솔트 띄우기→[V] 공중C·C·X(단타 다운) · 공중XC→2차[V]!"
				BODY_HEAVY:
					return "[맨손 × 뚱이] C·C·C 3타 다운(대지 땅찍) · X→X 땅찍→대지 분쇄 · 누운 상대 X·C3·ZX OTG 땅찍기!"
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
		"otg_capable": bool(opts.get("otg_capable", opts.get("hits_downed", false))),
		"otg_mode": str(opts.get("otg_mode", "crush" if bool(opts.get("ground_slam_crush", false)) else "lift")),
		"otg_lift_vy": float(opts.get("otg_lift_vy", 8.6)),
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
	if opts.has("melee_width"):
		mv["melee_width"] = float(opts["melee_width"])
	if opts.has("dash_lunge_dist"):
		mv["dash_lunge_dist"] = float(opts["dash_lunge_dist"])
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
				return _make_move("morph_agile_charge_launch", "[날렵·글러브 D꾹] 킥복싱 서머솔트 올려차기!!", 6.4, 0.092, 0.22, 0.24, 0.40, 12.6, 1.36, 2.55, Color(0.24, 0.94, 1.0), {
					"is_strong_mp": true, "breaks_guard": true, "opens_chase": true,
					"motion_style": "agile_somersault_launch", "emit_socket": "right_foot", "step_in_impulse": 7.2,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
				})
			elif w_id == WEAPON_SWORD:
				return _make_move("morph_agile_charge_launch", "[날렵·검 D꾹] 발차기 서머솔트 올려차기!!", 6.6, 0.090, 0.22, 0.24, 0.40, 12.6, 1.36, 2.75, Color(0.24, 0.94, 1.0), {
					"is_strong_mp": true, "breaks_guard": true, "opens_chase": true,
					"motion_style": "agile_somersault_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.024,
				})
			return _make_move("morph_agile_charge_launch", "[날렵·D꾹] 서머솔트 수직 올려차기!! (→[V])", 6.2, 0.095, 0.24, 0.24, 0.42, 12.6, 1.36, 2.55, Color(0.24, 0.94, 1.0), {
				"is_strong_mp": true, "breaks_guard": true, "opens_chase": true,
				"motion_style": "agile_somersault_launch", "emit_socket": "right_foot", "step_in_impulse": 7.2,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
			})
		BODY_HEAVY:
			if w_id == WEAPON_GLOVES:
				return _make_move("morph_heavy_charge_slam", "[뚱이·글러브 D꾹] 양손 글러브 대지 분쇄!!", 12.2, 0.165, 0.24, 0.38, 14.6, 6.0, 1.10, 1.05, Color(1.0, 0.42, 0.12), {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
					"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
					"melee_reach": 1.85, "melee_width": 0.85,
					"motion_style": "heavy_two_hand_overhead", "emit_socket": "right_hand", "step_in_impulse": 6.2,
					"vfx_element": "magma", "hitstop_bonus": 0.038,
				})
			elif w_id == WEAPON_SWORD:
				return _make_move("morph_heavy_charge_slam", "[뚱이·검 D꾹] 세비지 대검 일도양단 땅찍!!", 12.8, 0.170, 0.25, 0.40, 15.2, 6.2, 1.12, 1.05, Color(1.0, 0.46, 0.10), {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
					"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
					"melee_reach": 1.85, "melee_width": 0.85,
					"motion_style": "heavy_two_hand_overhead", "emit_socket": "weapon_tip", "step_in_impulse": 6.4,
					"vfx_element": "magma", "hitstop_bonus": 0.040,
				})
			return _make_move("morph_heavy_charge_slam", "[뚱이·D꾹] 세비지 대지 찍기!!", 11.4, 0.165, 0.24, 0.38, 13.8, 5.8, 1.08, 1.05, Color(1.0, 0.46, 0.10), {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
				"melee_reach": 1.85, "melee_width": 0.85,
				"motion_style": "heavy_two_hand_overhead", "emit_socket": "right_hand", "step_in_impulse": 6.0,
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
		"atk_speed_mult": 1.12,
		"kb_taken_mult": 1.14,
		"capsule_radius": 0.33,
		"capsule_height": 1.72,
		"rig_scale": Vector3(0.66, 1.05, 0.66),
		"stats": {"str": 5, "tec": 9, "spd": 10, "jmp": 10, "def": 4},
		"cx_allowed_steps": [1, 2],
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
			_make_move("c1", "스피드 MMA 킥", 1.8, 0.128, 0.100, 0.255, 0.22, 0.0, 0.36, 1.98, col_c, {
				"motion_style": "mixamo_mma_kick", "emit_socket": "right_foot", "step_in_impulse": 5.2, "melee_reach": 1.96, "impact_progress": 0.26,
				"hit_zone": "low", "ground_reaction": "low_stagger", "air_reaction": "air_hit",
			}),
			_make_move("c2", "마르텔로 하이킥", 2.1, 0.136, 0.102, 0.262, 0.26, 0.0, 0.38, 2.02, col_c, {
				"motion_style": "mixamo_martelo_kick", "emit_socket": "left_foot", "step_in_impulse": 5.4, "melee_reach": 2.00, "impact_progress": 0.26,
				"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			}),
			_make_move("c3", "라운드하우스 하이킥 (다운 피니시)", 3.2, 0.228, 0.135, 0.375, 7.8, 3.6, 0.78, 2.16, col_c, {
				"causes_knockdown": true, "chain_finisher": true,
				"motion_style": "mixamo_spinning_back_kick", "emit_socket": "left_foot", "impact_progress": 0.28,
				"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
				"step_in_impulse": 6.0, "vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
			}),
		],
		"cx_branch": _make_move("cx_branch", "서머솔트 킥 띄우기! (→[V] 추격)", 3.8, 0.225, 0.145, 0.365, 0.28, 12.6, 1.24, 2.28, col_c, {
			"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
			"motion_style": "agile_somersault_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
			"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
		}),
		"x_combo": [
			_make_move("x1", "발목 스윕 킥 (강경직)", 3.4, 0.220, 0.130, 0.320, 0.20, 0.0, 0.80, 2.04, col_c, {
				"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
				"otg_capable": false, "causes_bounce": false,
				"motion_style": "agile_low_sweep", "emit_socket": "right_foot", "step_in_impulse": 5.8, "hitstop_bonus": 0.014,
				"hit_zone": "low", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			}),
			_make_move("x2", "스카이 수직 올려차기!! (띄우기→[V]!)", 4.2, 0.215, 0.155, 0.435, 0.32, 12.6, 1.24, 2.22, col_s, {
				"is_strong_mp": true, "opens_chase": true, "chain_finisher": true, "causes_bounce": false, "otg_capable": false,
				"motion_style": "mocap_tkd_jump_spin_kick", "emit_socket": "right_foot", "step_in_impulse": 7.4,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
			}),
		],
		"dash_c": _make_move("d_c", "질풍 슬라이딩 킥 (강경직)", 3.2, 0.076, 0.14, 0.21, 0.24, 0.0, 0.84, 2.16, col_c, {
			"kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
			"otg_capable": false, "causes_bounce": false,
			"dash_lunge_dist": 1.95,
			"motion_style": "mixamo_flying_kick", "emit_socket": "left_foot", "step_in_impulse": 13.6,
			"hit_zone": "low", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
		}),
		"dash_x": _make_move("d_x", "질주 수직 올려차기!! (→[V] 추격!)", 4.6, 0.078, 0.19, 0.24, 0.36, 12.6, 1.24, 2.26, col_s, {
			"is_strong_mp": true, "opens_chase": true, "causes_bounce": false, "otg_capable": false,
			"dash_lunge_dist": 1.80,
			"motion_style": "mixamo_armada_kick", "emit_socket": "right_foot", "step_in_impulse": 14.5,
			"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
		}),
		"air_c": _make_move("air_c", "공중 허리케인 킥", 3.4, 0.060, 0.12, 0.15, 0.22, 5.6, 0.86, 2.55, col_c, {
			"opens_chase": true, "causes_bounce": false, "otg_capable": false,
			"motion_style": "agile_air_front_kick", "emit_socket": "left_foot", "step_in_impulse": 3.8, "impact_progress": 0.22,
			"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
		}),
		"air_x": _make_move("air_x", "공중 바닥 내리꽂기 스파이크!", 5.8, 0.066, 0.15, 0.22, 3.0, -9.5, 0.96, 2.75, col_s, {
			"is_strong_mp": true, "causes_bounce": false, "extra_air_bound": false, "causes_knockdown": false, "otg_capable": false, "hits": 1, "chain_finisher": true,
			"motion_style": "agile_air_dive_spike", "emit_socket": "right_foot", "step_in_impulse": 3.8,
			"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
			"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
		}),
		"specials": {
			# ZC: 날렵이 모래 뿌리기 견제 (약경직 · 저대미지 2.2 · 저MP 8 · 순수 황토 모래색 · 다운/바운드/띄우기 없음!)
			"a_s": _make_move("morph_agile_sand_kick", "[날렵·ZC] 모래 차기 견제!", 2.2, 0.110, 0.140, 0.220, 1.20, 0.0, 0.36, 2.85, Color(0.88, 0.72, 0.44), {
				"slot": "a_s", "mp_cost": 8.0, "special_mode": "morph_agile_sand_kick",
				"opens_chase": false, "causes_bounce": false, "causes_knockdown": false, "otg_capable": false,
				"melee_reach": 2.85, "melee_width": 0.72, "melee_arc_dot": 0.20,
				"motion_style": "agile_sand_kick", "emit_socket": "left_foot", "step_in_impulse": 2.4,
				"hit_zone": "low", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "martial_impact", "hitstop_bonus": 0.008,
			}),
			# DXC: 질풍 급습 올려차기 (공중 추격 직결!)
			"d_x": _make_move("morph_agile_rush", "[날렵·DXC] 질풍 급습 올려차기!", 5.2, 0.088, 0.180, 0.220, 0.36, 10.8, 1.16, 2.40, col_s, {
				"slot": "d_x", "mp_cost": 18.0, "special_mode": "morph_agile_rush",
				"opens_chase": true, "causes_bounce": false, "causes_knockdown": false, "otg_capable": false,
				"dash_lunge_dist": 2.70,
				"motion_style": "agile_double_kick", "emit_socket": "right_foot", "step_in_impulse": 14.2,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
				"vfx_element": "martial_impact", "hitstop_bonus": 0.016,
			}),
			# ZX: 날렵이 회전 올려차기 (적정 높이 1.9~2.2m 띄우기 -> [V] 공중 추격 즉시 캔슬!)
			"a_b": _make_move("morph_agile_zx_launch", "[날렵·ZX] 회전 올려차기! (→[V])", 5.4, 0.135, 0.155, 0.185, 0.32, 12.4, 1.18, 2.35, col_c, {
				"slot": "a_b", "mp_cost": 16.0, "special_mode": "morph_agile_zx_launch",
				"opens_chase": true, "causes_bounce": false, "causes_knockdown": false, "otg_capable": false, "hits": 1,
				"melee_reach": 2.35, "melee_width": 0.72,
				"motion_style": "mixamo_chapa_kick", "emit_socket": "right_foot", "step_in_impulse": 5.4,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
				"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
			}),
			# ZXC: 질풍 3연섬 피니시!! (정면 고속 회전 연섬 킥 피니시!)
			"a_x": _make_move("morph_agile_zxc", "[날렵·ZXC] 질풍 3연섬 피니시!!", 11.4, 0.115, 0.300, 0.280, 7.2, 6.2, 0.96, 2.50, Color(0.24, 0.90, 1.0), {
				"slot": "a_x", "mp_cost": 30.0, "special_mode": "morph_agile_zxc",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "otg_capable": false, "hits": 3, "hyper_armor": true,
				"motion_style": "agile_tempest_zxc", "emit_socket": "left_foot", "step_in_impulse": 7.0,
				"vfx_element": "martial_impact", "hitstop_bonus": 0.022,
			}),
			# VXC: 공중 연장 어퍼컷 (→2차 [V] 추격!)
			"j_x": _make_move("jw_agile_air_upper", "[날렵·VXC] 공중 연장 어퍼컷! (→2차 [V])", 5.6, 0.068, 0.190, 0.180, 0.24, 8.2, 1.00, 2.65, col_s, {
				"slot": "j_x", "mp_cost": 18.0, "special_mode": "jw_agile_air_upper",
				"opens_chase": true, "causes_bounce": false, "extra_air_bound": false, "causes_knockdown": false, "otg_capable": false,
				"motion_style": "agile_air_uppercut", "emit_socket": "right_hand", "step_in_impulse": 3.8, "impact_progress": 0.32,
				"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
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
			_make_move("c1", "리드 잽", 2.0, 0.145, 0.105, 0.255, 0.24, 0.0, 0.37, 1.94, col_g, {
				"motion_style": "mixamo_lead_jab", "emit_socket": "left_hand", "step_in_impulse": 4.8, "melee_reach": 1.94, "impact_progress": 0.08,
				"hit_zone": "head", "ground_reaction": "light", "air_reaction": "air_hit",
			}),
			_make_move("c2", "크로스 펀치", 2.3, 0.155, 0.110, 0.268, 0.26, 0.0, 0.40, 1.98, col_g, {
				"motion_style": "mixamo_cross_punch", "emit_socket": "right_hand", "step_in_impulse": 5.2, "melee_reach": 1.98, "impact_progress": 0.36,
				"hit_zone": "head", "ground_reaction": "light", "air_reaction": "air_hit",
			}),
			_make_move("c3", "어크로스 훅 (다운 피니시)", 3.8, 0.255, 0.138, 0.385, 8.2, 3.8, 0.80, 2.18, col_r, {
				"causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
				"motion_style": "mixamo_hook_punch", "emit_socket": "right_hand", "step_in_impulse": 6.0, "melee_reach": 2.14, "impact_progress": 0.34,
				"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
				"vfx_element": "flame", "hitstop_bonus": 0.020,
			}),
		],
		"cx_branch": _make_move("cx_branch", "수직 도끼찍기 1차 바운딩! (→대시C / DXC!)", 4.4, 0.250, 0.140, 0.375, 0.62, -6.0, 1.06, 2.28, col_r, {
			"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
			"chain_finisher": true, "combo_ext_type": "ground_bound",
			"motion_style": "mocap_accad_axe_kick", "emit_socket": "right_foot", "step_in_impulse": 6.0, "impact_progress": 0.45,
			"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
			"vfx_element": "flame", "hitstop_bonus": 0.022,
		}),
		"x_combo": [
			_make_move("x1", "라운드하우스 강킥 (강경직)", 4.2, 0.248, 0.135, 0.365, 0.26, 0.0, 0.84, 2.16, col_g, {
				"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
				"motion_style": "mixamo_side_kick", "emit_socket": "right_foot", "step_in_impulse": 5.6, "impact_progress": 0.24, "hitstop_bonus": 0.016,
				"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			}),
			_make_move("x2", "수직 힐드롭 바운드 찍기!! (→C / DC / DXC!)", 5.2, 0.265, 0.145, 0.395, 0.62, -6.0, 1.06, 2.28, col_r, {
				"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false,
				"opens_chase": false, "chain_finisher": true, "combo_ext_type": "ground_bound",
				"motion_style": "bal_heel_drop_bounce", "emit_socket": "right_foot", "step_in_impulse": 6.2, "impact_progress": 0.38,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
				"vfx_element": "flame", "hitstop_bonus": 0.024,
			}),
		],
		"dash_c": _make_move("d_c", "어퍼 건져올리기 (강경직 · OTG!)", 3.8, 0.082, 0.15, 0.24, 0.26, 0.0, 0.88, 2.12, col_g, {
			"kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
			"otg_capable": true, "otg_mode": "lift", "otg_lift_vy": 8.8, "opens_chase": false,
			"dash_lunge_dist": 1.85,
			"motion_style": "mixamo_uppercut", "emit_socket": "left_hand", "step_in_impulse": 11.4,
			"hit_zone": "low", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
		}),
		"dash_x": _make_move("d_x", "도약 도끼찍기 바운드!! (→C / DC / DXC!)", 5.4, 0.100, 0.18, 0.26, 0.72, -6.0, 1.06, 2.24, col_r, {
			"is_strong_mp": true, "breaks_guard": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false,
			"opens_chase": false, "combo_ext_type": "ground_bound", "dash_lunge_dist": 1.75,
			"motion_style": "bal_dive_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 12.6, "impact_progress": 0.40,
			"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
			"vfx_element": "flame", "hitstop_bonus": 0.022,
		}),
		"air_c": _make_move("air_c", "공중 사이드 킥", 2.8, 0.072, 0.14, 0.20, 0.45, 4.5, 0.84, 2.12, col_g, {
			"opens_chase": false, "motion_style": "bal_air_side_kick", "emit_socket": "right_foot", "step_in_impulse": 3.8, "impact_progress": 0.26,
		}),
		"air_x": _make_move("air_x", "공중 낙하 도끼찍기!", 4.6, 0.086, 0.18, 0.23, 5.8, -7.2, 0.96, 2.30, col_r, {
			"is_strong_mp": true, "causes_bounce": false, "causes_knockdown": true, "opens_chase": false,
			"motion_style": "mocap_accad_axe_kick", "emit_socket": "right_foot", "step_in_impulse": 3.4, "impact_progress": 0.45,
			"vfx_element": "flame", "hitstop_bonus": 0.022,
		}),
		"specials": {
			# ZC: 보통이 더킹 스텝 훅 (짧은 1.95m 고속 접근 + 약경직 0.38s + 저대미지 2.6 + 저MP 9!)
			"a_s": _make_move("morph_bal_duck_hook", "[보통·ZC] 더킹 스텝 훅!", 2.6, 0.110, 0.140, 0.220, 0.65, 0.0, 0.38, 2.05, col_g, {
				"slot": "a_s", "mp_cost": 9.0, "special_mode": "morph_bal_duck_hook",
				"causes_bounce": false, "causes_knockdown": false, "opens_chase": false,
				"dash_lunge_dist": 1.95, "melee_reach": 2.05, "melee_width": 0.68,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"motion_style": "bal_duck_hook", "emit_socket": "right_hand", "step_in_impulse": 8.4,
				"vfx_element": "flame", "hitstop_bonus": 0.010,
			}),
			# DXC: 마나 소모 2차 바운드 도약 내려찍기!! (CCX → DXC → C/X/DC 확정 연결!)
			"d_x": _make_move("morph_bal_dxc_extend", "[보통·DXC] 도약 바운드 내려찍기!!", 6.8, 0.120, 0.180, 0.220, 0.48, -6.8, 1.12, 2.65, col_r, {
				"slot": "d_x", "mp_cost": 20.0, "special_mode": "morph_bal_dxc_extend",
				"causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
				"jw_mp_second_bounce": true, "combo_ext_type": "ground_bound", "dash_lunge_dist": 2.30,
				"motion_style": "bal_dive_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 8.2, "impact_progress": 0.38,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
				"vfx_element": "flame", "hitstop_bonus": 0.022,
			}),
			# ZX: 지상 바운드 컨셉 코앞 확정 수직 해머 내려찍기!
			"a_b": _make_move("morph_bal_zx_bounce", "[보통·ZX] 확정 바운드 스매시!", 5.4, 0.150, 0.160, 0.240, 0.55, -6.0, 1.08, 2.45, col_r, {
				"slot": "a_b", "mp_cost": 16.0, "special_mode": "morph_bal_zx_bounce",
				"causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
				"jw_mp_second_bounce": true, "combo_ext_type": "ground_bound",
				"motion_style": "bal_overhead_smash", "emit_socket": "right_hand", "step_in_impulse": 6.4, "impact_progress": 0.40,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
				"vfx_element": "flame", "hitstop_bonus": 0.020,
			}),
			# ZXC: 크림슨 2연격 피니시!!
			"a_x": _make_move("morph_bal_zxc", "[보통·ZXC] 크림슨 2연격 피니시!!", 12.2, 0.220, 0.180, 0.340, 9.2, 5.8, 0.96, 2.65, col_r, {
				"slot": "a_x", "mp_cost": 30.0, "special_mode": "morph_bal_zxc", "breaks_guard": true,
				"causes_knockdown": true, "causes_bounce": false, "opens_chase": false, "hits": 2, "hyper_armor": true,
				"motion_style": "mixamo_knee_jabs_uppercut", "emit_socket": "right_hand", "step_in_impulse": 6.5, "impact_progress": 0.38,
				"vfx_element": "flame", "hitstop_bonus": 0.028,
			}),
			# VXC: 공중 내려찍기 바운드 연장!
			"j_x": _make_move("morph_bal_vxc_extend", "[보통·VXC] 공중 내려찍기 바운드 연장!", 6.2, 0.100, 0.340, 0.220, 0.52, -8.0, 1.10, 2.65, col_g, {
				"slot": "j_x", "mp_cost": 20.0, "special_mode": "morph_bal_vxc_extend",
				"causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
				"jw_mp_second_bounce": true, "combo_ext_type": "ground_bound",
				"motion_style": "bounce_axe_slam", "emit_socket": "right_foot", "step_in_impulse": 3.8, "impact_progress": 0.36,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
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
		"reach_mult": 1.00,
		"atk_speed_mult": 0.78,
		"kb_taken_mult": 0.70,
		"capsule_radius": 0.54,
		"capsule_height": 1.88,
		"rig_scale": Vector3(1.44, 1.06, 1.44),
		"stats": {"str": 10, "tec": 4, "spd": 3, "jmp": 4, "def": 10},
		"cx_allowed_steps": [1],
		# UI text (lobby/codex via get_body_meta) — keep in sync with the Heavy override in jungwon_combo_profile.gd
		"gimmick": "[뚱이] 땅찍기 & 누운 상대 OTG 추가타 전용! X→X(대지분쇄) · ZX(대지강타 OTG) · DXC(락온 불도저) · VXC(공중찍기) · ZXC(진동파)!",
		"desc": "초중량 땅찍 파워 파이터! X→X 땅찍 2연타(바운드→대지 분쇄 다운), C·C·C(브루트 펀치→강경직 훅→대지 땅찍) 3타 다운 후 누운 상대에게 X·C3·ZX로 OTG 땅찍기 추가타!",
		"awk_title": "버서커 타이탄 각성!!",
		"awk_color": col_a,
		"morph_summary": [
			"0 MP 기본: X1(땅찍) → X2(대지 분쇄, 저넉백) · 누운 상대 앞 X / C3 / ZX로 OTG 땅찍기!",
			"필살기 5슬롯: ZC(핸드클랩) · ZX(대지강타 OTG) · DXC(락온 펀치) · VXC(공중찍기) · ZXC(대지분쇄 진동파)!",
			"지상 평타: C1 브루트 펀치 → C2 강경직 훅 → C3 대지 땅찍(OTG)",
			"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
		],
		# Faithful Heavy 3-hit chain with 1:1 honest hitboxes matching punch/slam motion & VFX!
		"c_combo": [
			_make_move("c1", "브루트 헤비 펀치", 4.0, 0.195, 0.105, 0.255, 1.1, 0.0, 0.50, 0.76, col_a, {
				"motion_style": "mixamo_mutant_punch", "emit_socket": "right_hand", "step_in_impulse": 4.4, "melee_reach": 1.54, "melee_width": 0.62, "impact_progress": 0.26, "hitstop_bonus": 0.018,
				"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			}),
			_make_move("c2", "헤비 강경직 훅!", 5.0, 0.205, 0.108, 0.265, 0.55, 0.0, 0.88, 0.78, col_f, {
				"kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
				"motion_style": "mocap_accad_body_hook", "emit_socket": "left_hand", "step_in_impulse": 4.8, "melee_reach": 1.54, "melee_width": 0.64, "impact_progress": 0.28, "hitstop_bonus": 0.022,
				"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			}),
			_make_move("c3", "세비지 양손 강스윙!! (OTG)", 8.0, 0.285, 0.135, 0.395, 3.6, 3.8, 0.94, 0.84, col_f, {
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
				"ground_slam_crush": true, "hyper_armor": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
				"melee_reach": 1.62, "melee_width": 0.70,
				"motion_style": "heavy_two_hand_swing", "emit_socket": "right_hand", "step_in_impulse": 5.2,
				"vfx_element": "magma", "hitstop_bonus": 0.032,
			}),
		],
		"cx_branch": _make_move("cx_branch", "헤비 횡강타 스와이프!", 8.2, 0.275, 0.135, 0.385, 3.2, 3.4, 0.92, 0.96, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "chain_finisher": true, "hyper_armor": true, "ground_slam_crush": true,
			"hits_downed": true, "otg_capable": true, "otg_mode": "crush", "melee_reach": 1.75, "melee_width": 0.78,
			"motion_style": "mixamo_mutant_swiping", "emit_socket": "right_hand", "step_in_impulse": 5.4, "impact_progress": 0.36,
			"vfx_element": "magma", "hitstop_bonus": 0.028,
		}),
		"x_combo": [
			_make_move("x1", "슈퍼아머 세비지 땅찍!! (→X 양손찍기 / OTG!)", 7.8, 0.280, 0.138, 0.390, 0.65, -6.0, 1.06, 1.02, col_a, {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": false, "causes_bounce": true, "bounce_vy": 9.2,
				"opens_chase": false, "combo_ext_type": "ground_bound",
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
				"melee_reach": 1.80, "melee_width": 0.82,
				"motion_style": "mixamo_heavy_slam", "emit_socket": "right_hand", "step_in_impulse": 4.4, "impact_progress": 0.42,
				"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
				"vfx_element": "magma", "hitstop_bonus": 0.032,
			}),
			_make_move("x2", "양손 오버헤드 찍기!! (묵직 약넉백 · OTG!)", 8.8, 0.265, 0.145, 0.375, 10.6, 4.2, 1.00, 1.04, col_f, {
				"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
				"melee_reach": 1.80, "melee_width": 0.84,
				"motion_style": "heavy_two_hand_overhead", "emit_socket": "right_hand", "step_in_impulse": 4.2, "impact_progress": 0.38,
				"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
				"vfx_element": "magma", "hitstop_bonus": 0.034,
			}),
		],
		"dash_c": _make_move("d_c", "헤비 돌진 훅 펀치!", 5.8, 0.115, 0.16, 0.28, 1.15, 0.0, 0.88, 0.84, col_a, {
			"hyper_armor": true, "causes_knockdown": false, "kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
			"dash_lunge_dist": 1.85, "melee_reach": 1.62, "melee_width": 0.70,
			"motion_style": "heavy_hook_dash", "emit_socket": "right_hand", "step_in_impulse": 10.5,
			"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
			"vfx_element": "magma", "hitstop_bonus": 0.024,
		}),
		"dash_x": _make_move("d_x", "돌파 숄더 브리치!! (강넉백 → OTG!)", 8.4, 0.115, 0.18, 0.34, 11.8, 4.0, 1.04, 1.02, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
			"opens_chase": false, "hyper_armor": true, "ground_slam_crush": true,
			"hits_downed": true, "otg_capable": true, "otg_mode": "crush",
			"dash_lunge_dist": 1.85, "melee_reach": 1.80, "melee_width": 0.82,
			"motion_style": "heavy_breach_charge", "emit_socket": "right_hand", "step_in_impulse": 11.4, "impact_progress": 0.32,
			"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
			"vfx_element": "magma", "hitstop_bonus": 0.030,
		}),
		"air_c": _make_move("air_c", "공중 백피스트 해머", 4.8, 0.108, 0.16, 0.26, 4.2, -3.6, 0.84, 0.86, col_a, {
			"melee_reach": 1.65, "melee_width": 0.72, "opens_chase": false,
			"motion_style": "heavy_backfist_air", "emit_socket": "right_hand", "step_in_impulse": 3.0, "hitstop_bonus": 0.020,
		}),
		"air_x": _make_move("air_x", "바디프레스 땅찍!! (OTG)", 7.8, 0.130, 0.22, 0.34, 2.2, -6.8, 1.00, 1.04, col_f, {
			"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "opens_chase": false,
			"ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
			"melee_reach": 1.82, "melee_width": 0.84,
			"motion_style": "heavy_air_bodypress", "emit_socket": "right_hand", "step_in_impulse": 2.6, "impact_progress": 0.42,
			"vfx_element": "magma", "hitstop_bonus": 0.032,
		}),
		"specials": {
			# ZC: 뚱이 양손 박수(핸드클랩) 충격파 (단거리 부채꼴 약경직 0.40s · 저대미지 2.8 · 저MP 10 · 다운/넉백 없음!)
			"a_s": _make_move("morph_heavy_hand_clap", "[뚱이·ZC] 핸드 클랩 충격파!", 2.8, 0.160, 0.140, 0.250, 0.85, 0.0, 0.40, 2.10, col_a, {
				"slot": "a_s", "mp_cost": 10.0, "special_mode": "morph_heavy_hand_clap",
				"breaks_guard": false, "causes_knockdown": false, "causes_bounce": false, "opens_chase": false,
				"melee_reach": 2.10, "melee_width": 1.05, "melee_arc_dot": 0.10,
				"motion_style": "heavy_hand_clap", "emit_socket": "right_hand", "step_in_impulse": 2.0,
				"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
				"vfx_element": "magma", "hitstop_bonus": 0.012,
			}),
			# DXC: 짧은 거리(<=2.6m) 락온 돌진 어퍼 러시!
			"d_x": _make_move("morph_heavy_dxc_lockon", "[뚱이·DXC] 락온 불도저 어퍼!", 8.4, 0.160, 0.180, 0.300, 9.5, 4.2, 0.94, 1.80, col_f, {
				"slot": "d_x", "mp_cost": 20.0, "special_mode": "morph_heavy_dxc_lockon",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "opens_chase": false, "hyper_armor": true,
				"dash_lunge_dist": 2.40, "melee_reach": 1.80, "melee_width": 0.82,
				"motion_style": "heavy_upper_rush", "emit_socket": "right_hand", "step_in_impulse": 11.2,
				"vfx_element": "magma", "hitstop_bonus": 0.028,
			}),
			# ZX: 뚱이 대지 강타 (오직 ZX 고유 헐크 양주먹 땅찍기 OTG!)
			"a_b": _make_move("morph_heavy_zx_pound", "[뚱이·ZX] 대지 강타 (OTG 땅찍기!)", 8.6, 0.200, 0.160, 0.300, 1.60, 2.8, 0.98, 1.85, col_f, {
				"slot": "a_b", "mp_cost": 18.0, "special_mode": "morph_heavy_zx_pound",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "opens_chase": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
				"melee_reach": 1.85, "melee_width": 0.88,
				"motion_style": "heavy_ground_pound", "emit_socket": "right_hand", "step_in_impulse": 3.8, "impact_progress": 0.40,
				"vfx_element": "magma", "hitstop_bonus": 0.032,
			}),
			# ZXC: 대지 분쇄 진동파!! (타이탄 도약 양손 어스셰이커 초필살기!)
			"a_x": _make_move("morph_heavy_zxc", "[뚱이·ZXC] 대지 분쇄 진동파!!", 13.8, 0.300, 0.200, 0.360, 6.8, 5.4, 1.06, 2.45, col_f, {
				"slot": "a_x", "mp_cost": 30.0, "special_mode": "morph_heavy_zxc",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "opens_chase": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
				"motion_style": "heavy_quake_burst", "emit_socket": "right_hand", "step_in_impulse": 4.4, "impact_progress": 0.45,
				"vfx_element": "magma", "hitstop_bonus": 0.038,
			}),
			# VXC: 공중 락온 양손 메테오 내려찍기!! (OTG 땅찍 가능!)
			"j_x": _make_move("morph_heavy_vxc_slam", "[뚱이·VXC] 공중 락온 내려찍기!!", 8.8, 0.120, 0.420, 0.300, 3.2, -6.4, 0.98, 2.25, col_f, {
				"slot": "j_x", "mp_cost": 20.0, "special_mode": "morph_heavy_vxc_slam",
				"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "opens_chase": false,
				"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
				"motion_style": "heavy_air_slam", "emit_socket": "right_hand", "step_in_impulse": 2.8, "impact_progress": 0.42,
				"vfx_element": "magma", "hitstop_bonus": 0.032,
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
						"motion_style": "mixamo_spinning_back_kick", "emit_socket": "left_foot", "step_in_impulse": 6.0, "impact_progress": 0.28,
						"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.016,
					}),
				]
				cfg["cx_branch"] = _make_move("cx_branch", "서머솔트 킥 띄우기! (→[V] 추격!)", 4.0, 0.072, 0.19, 0.22, 0.28, 12.6, 1.24, 2.28, col_p, {
					"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
					"motion_style": "agile_somersault_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
				})
				cfg["x_combo"] = [
					_make_move("x1", "스피드 사이드 킥 (강경직)", 3.5, 0.052, 0.12, 0.230, 0.22, 0.0, 0.80, 2.10, col_p, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
						"otg_capable": false, "causes_bounce": false,
						"motion_style": "mixamo_side_kick", "emit_socket": "right_foot", "step_in_impulse": 5.6, "impact_progress": 0.26, "hitstop_bonus": 0.014,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("x2", "스카이 수직 하늘차기!! (→[V]!)", 4.4, 0.082, 0.19, 0.24, 0.30, 12.6, 1.24, 2.24, col_a, {
						"is_strong_mp": true, "opens_chase": true, "chain_finisher": true, "causes_bounce": false, "otg_capable": false,
						"motion_style": "mocap_tkd_jump_spin_kick", "emit_socket": "right_foot", "step_in_impulse": 7.2,
						"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
					}),
				]
				cfg["dash_c"] = _make_move("d_c", "질풍 플라잉 킥 (강경직)", 3.4, 0.076, 0.13, 0.21, 0.24, 0.0, 0.84, 2.16, col_p, {
					"kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
					"otg_capable": false, "causes_bounce": false, "dash_lunge_dist": 1.95,
					"motion_style": "mixamo_flying_kick", "emit_socket": "left_foot", "step_in_impulse": 13.4,
					"hit_zone": "low", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
				})
				cfg["dash_x"] = _make_move("d_x", "질풍 아르마다 올려차기!! (→[V] 추격!)", 4.8, 0.078, 0.19, 0.24, 0.34, 12.6, 1.24, 2.28, col_a, {
					"is_strong_mp": true, "opens_chase": true, "dash_lunge_dist": 1.80,
					"motion_style": "mixamo_armada_kick", "emit_socket": "right_foot", "step_in_impulse": 14.8,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
				})
				cfg["air_c"] = _make_move("air_c", "공중 프론트 킥", 3.5, 0.060, 0.12, 0.15, 0.22, 5.6, 0.86, 2.55, col_p, {
					"opens_chase": true,
					"motion_style": "agile_air_front_kick", "emit_socket": "left_foot", "step_in_impulse": 3.8, "impact_progress": 0.22,
					"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.012,
				})
				cfg["air_x"] = _make_move("air_x", "공중 바닥 내리꽂기 스파이크!", 5.9, 0.066, 0.15, 0.22, 3.0, -9.5, 0.96, 2.75, col_a, {
					"is_strong_mp": true, "causes_bounce": false, "extra_air_bound": false, "causes_knockdown": false, "hits": 1, "chain_finisher": true,
					"motion_style": "agile_air_dive_spike", "emit_socket": "right_foot", "step_in_impulse": 3.6,
					"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
				})

			BODY_HEAVY:
				cfg["reach_mult"] = 1.00
				cfg["morph_summary"] = [
					"0 MP 기본: X1(양손 글러브 땅찍) → X2(대지 분쇄, 저넉백) · 누운 상대 앞 X / C3 / ZX로 OTG 땅찍기!",
					"필살기 5슬롯: ZC(핸드클랩) · ZX(대지강타 OTG) · DXC(락온 펀치) · VXC(공중찍기) · ZXC(대지분쇄 진동파)!",
					"지상 평타: C1 브루트 펀치 → C2 강경직 보디 훅 → C3 양손 글러브 땅찍(OTG)",
					"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "헤비급 브루트 펀치", 4.2, 0.195, 0.105, 0.255, 1.1, 0.0, 0.50, 0.76, col_p, {
						"motion_style": "mixamo_mutant_punch", "emit_socket": "right_hand", "step_in_impulse": 4.4, "melee_reach": 1.50, "melee_width": 0.62, "impact_progress": 0.34, "hitstop_bonus": 0.020,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c2", "헤비 강경직 보디 훅!", 5.2, 0.118, 0.16, 0.25, 0.50, 0.0, 0.88, 0.78, col_a, {
						"kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
						"motion_style": "mocap_accad_body_hook", "emit_socket": "left_hand", "step_in_impulse": 4.8, "melee_reach": 1.52, "melee_width": 0.64, "impact_progress": 0.36, "hitstop_bonus": 0.024,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c3", "양손 글러브 강스윙!! (OTG)", 8.4, 0.138, 0.20, 0.26, 3.8, 3.8, 0.94, 0.84, col_a, {
						"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"ground_slam_crush": true, "hyper_armor": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
						"melee_reach": 1.62, "melee_width": 0.70,
						"motion_style": "heavy_two_hand_swing", "emit_socket": "right_hand", "step_in_impulse": 5.2,
						"vfx_element": "magma", "hitstop_bonus": 0.034,
					}),
				]
				cfg["x_combo"] = [
					_make_move("x1", "슈아 양손 글러브 땅찍!! (→X / OTG!)", 8.4, 0.138, 0.20, 0.26, 0.65, -6.4, 1.06, 1.02, col_p, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": false, "causes_bounce": true, "bounce_vy": 9.2,
						"opens_chase": false, "combo_ext_type": "ground_bound",
						"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
						"melee_reach": 1.80, "melee_width": 0.82,
						"motion_style": "mixamo_heavy_slam", "emit_socket": "right_hand", "step_in_impulse": 4.4, "impact_progress": 0.42,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "magma", "hitstop_bonus": 0.034,
					}),
					_make_move("x2", "양손 글러브 오버헤드 찍기!! (묵직 약넉백 · OTG!)", 9.2, 0.142, 0.20, 0.28, 10.6, 4.2, 1.00, 1.04, col_a, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
						"melee_reach": 1.80, "melee_width": 0.84,
						"motion_style": "heavy_two_hand_overhead", "emit_socket": "right_hand", "step_in_impulse": 4.4, "impact_progress": 0.38,
						"vfx_element": "magma", "hitstop_bonus": 0.036,
					}),
				]
				cfg["air_x"] = _make_move("air_x", "양손 글러브 메테오 땅찍!! (OTG)", 8.4, 0.128, 0.20, 0.28, 2.4, -7.2, 0.96, 1.04, col_a, {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "opens_chase": false, "chain_finisher": true,
					"ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
					"melee_reach": 1.82, "melee_width": 0.84,
					"motion_style": "heavy_air_bodypress", "emit_socket": "right_hand", "step_in_impulse": 2.8,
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
						"motion_style": "mixamo_body_jab_cross", "emit_socket": "left_hand", "step_in_impulse": 5.2, "melee_reach": 2.00, "impact_progress": 0.34,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c3", "챔피언 어크로스 훅 (다운 피니시)", 4.0, 0.056, 0.15, 0.296, 8.4, 3.8, 0.80, 2.22, col_p, {
						"causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"motion_style": "mixamo_hook_punch", "emit_socket": "right_hand", "step_in_impulse": 6.0, "melee_reach": 2.16, "impact_progress": 0.34,
						"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "flame", "hitstop_bonus": 0.022,
					}),
				]
				cfg["cx_branch"] = _make_move("cx_branch", "챔피언 수직 도끼찍기 1차 바운딩! (→대시 C / DXC!)", 4.6, 0.048, 0.17, 0.254, 0.62, -6.0, 1.06, 2.28, col_p, {
					"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
					"chain_finisher": true, "combo_ext_type": "ground_bound",
					"motion_style": "mocap_accad_axe_kick", "emit_socket": "right_foot", "step_in_impulse": 6.0, "impact_progress": 0.45,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
				cfg["x_combo"] = [
					_make_move("x1", "챔피언 사이드 킥 (강경직)", 4.4, 0.056, 0.14, 0.254, 0.26, 0.0, 0.84, 2.16, col_a, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
						"motion_style": "mixamo_side_kick", "emit_socket": "right_foot", "step_in_impulse": 5.6, "impact_progress": 0.26, "hitstop_bonus": 0.016,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("x2", "챔피언 수직 힐드롭 바운드 찍기!!", 5.4, 0.056, 0.17, 0.300, 0.62, -6.0, 1.06, 2.28, col_p, {
						"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false,
						"opens_chase": false, "chain_finisher": true, "combo_ext_type": "ground_bound",
						"motion_style": "bal_heel_drop_bounce", "emit_socket": "right_foot", "step_in_impulse": 6.2, "impact_progress": 0.38,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "flame", "hitstop_bonus": 0.024,
					}),
				]
				cfg["air_x"] = _make_move("air_x", "공중 수직 도끼찍기!!", 4.8, 0.084, 0.16, 0.23, 5.8, -7.2, 0.88, 2.34, col_p, {
					"is_strong_mp": true, "causes_bounce": false, "causes_knockdown": true, "chain_finisher": true,
					"motion_style": "mocap_accad_axe_kick", "emit_socket": "right_foot", "step_in_impulse": 3.4, "impact_progress": 0.45,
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
						"motion_style": "mixamo_spinning_back_kick", "emit_socket": "left_foot", "step_in_impulse": 6.0,
						"hit_zone": "head", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.018,
					}),
				]
				cfg["cx_branch"] = _make_move("cx_branch", "발도 서머솔트 올려차기!! (→[V]!)", 4.2, 0.072, 0.19, 0.22, 0.28, 12.6, 1.24, 2.42, col_p, {
					"is_strong_mp": true, "opens_chase": true, "chain_finisher": true,
					"motion_style": "agile_somersault_launch", "emit_socket": "right_foot", "step_in_impulse": 7.4,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.024,
				})
				cfg["x_combo"] = [
					_make_move("x1", "칼등 급소 치기 (강경직)", 3.6, 0.082, 0.12, 0.20, 0.22, 0.0, 0.80, 2.32, col_p, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
						"otg_capable": false, "causes_bounce": false,
						"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 5.4, "hitstop_bonus": 0.016,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("x2", "스카이 수직 하늘차기!! (→[V]!)", 4.6, 0.082, 0.19, 0.24, 0.30, 12.6, 1.24, 2.40, col_a, {
						"is_strong_mp": true, "opens_chase": true, "chain_finisher": true, "causes_bounce": false, "otg_capable": false,
						"motion_style": "mocap_tkd_jump_spin_kick", "emit_socket": "right_foot", "step_in_impulse": 7.4,
						"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
						"vfx_element": "lightning_haki", "hitstop_bonus": 0.024,
					}),
				]
				cfg["dash_c"] = _make_move("d_c", "일섬 발도 베기 (강경직)", 3.5, 0.076, 0.14, 0.21, 0.24, 0.0, 0.84, 2.42, col_p, {
					"kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
					"otg_capable": false, "causes_bounce": false, "dash_lunge_dist": 1.95,
					"motion_style": "iaido_draw_slash", "emit_socket": "weapon_tip", "step_in_impulse": 13.6,
					"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
				})
				cfg["dash_x"] = _make_move("d_x", "질풍 대시 올려차기!! (→[V] 추격!)", 4.9, 0.078, 0.19, 0.24, 0.34, 12.6, 1.24, 2.44, col_a, {
					"is_strong_mp": true, "opens_chase": true, "dash_lunge_dist": 1.80,
					"motion_style": "mixamo_armada_kick", "emit_socket": "right_foot", "step_in_impulse": 14.8,
					"hit_zone": "launcher", "ground_reaction": "launch", "air_reaction": "launch",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.022,
				})
				cfg["air_c"] = _make_move("air_c", "공중 쾌속참!", 3.6, 0.060, 0.12, 0.15, 0.22, 5.6, 0.86, 2.60, col_p, {
					"opens_chase": true,
					"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 4.0,
					"hit_zone": "body", "ground_reaction": "light", "air_reaction": "air_hit",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.014,
				})
				cfg["air_x"] = _make_move("air_x", "공중 투구깨기 스파이크!", 6.0, 0.066, 0.15, 0.22, 3.0, -9.5, 0.96, 2.75, col_a, {
					"is_strong_mp": true, "causes_bounce": false, "extra_air_bound": false, "causes_knockdown": false, "hits": 1, "chain_finisher": true,
					"motion_style": "mocap_accad_axe_kick", "emit_socket": "weapon_tip", "step_in_impulse": 3.8,
					"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
					"vfx_element": "lightning_haki", "hitstop_bonus": 0.020,
				})

			BODY_HEAVY:
				cfg["weapon_archetype"] = "heavy"
				cfg["reach_mult"] = 1.05
				cfg["morph_summary"] = [
					"0 MP 기본: X1(대검 땅찍) → X2(대검 대지 분쇄, 저넉백) · 누운 상대 앞 X / C3 / ZX로 OTG 땅찍기!",
					"필살기 5슬롯: ZC(핸드클랩) · ZX(대지강타 OTG) · DXC(락온 펀치) · VXC(공중찍기) · ZXC(대지분쇄 진동파)!",
					"지상 평타: C1 대검 횡베기 → C2 강경직 역강타 → C3 양손 대검 대지 찍기(OTG)",
					"피격 반격(28MP): 공중/바운드 중 [VV] 무적 탈출!",
				]
				cfg["c_combo"] = [
					_make_move("c1", "거구 대검 횡베기", 4.5, 0.114, 0.15, 0.25, 1.4, 0.0, 0.50, 0.78, col_p, {
						"motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 4.4, "melee_reach": 1.54, "melee_width": 0.64, "hitstop_bonus": 0.022,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c2", "세비지 강경직 역강타!", 5.5, 0.120, 0.16, 0.25, 0.60, 0.0, 0.88, 0.78, col_a, {
						"kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
						"motion_style": "sword_slash_left", "emit_socket": "weapon_tip", "step_in_impulse": 4.8, "melee_reach": 1.55, "melee_width": 0.65, "hitstop_bonus": 0.026,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("c3", "양손 대검 강스윙!! (OTG)", 8.8, 0.140, 0.21, 0.27, 4.0, 4.0, 0.96, 0.85, col_a, {
						"breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"ground_slam_crush": true, "hyper_armor": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
						"melee_reach": 1.64, "melee_width": 0.72,
						"motion_style": "heavy_two_hand_swing", "emit_socket": "weapon_tip", "step_in_impulse": 5.4,
						"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
						"vfx_element": "magma", "hitstop_bonus": 0.036,
					}),
				]
				cfg["x_combo"] = [
					_make_move("x1", "슈아 세비지 대검 땅찍!! (→X / OTG!)", 8.8, 0.140, 0.21, 0.27, 0.65, -6.6, 1.06, 1.04, col_p, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": false, "causes_bounce": true, "bounce_vy": 9.2,
						"opens_chase": false, "combo_ext_type": "ground_bound",
						"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
						"melee_reach": 1.84, "melee_width": 0.84,
						"motion_style": "mixamo_heavy_slam", "emit_socket": "weapon_tip", "step_in_impulse": 4.6,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "magma", "hitstop_bonus": 0.036,
					}),
					_make_move("x2", "세비지 대검 오버헤드 찍기!! (묵직 약넉백 · OTG!)", 9.4, 0.144, 0.20, 0.28, 10.8, 4.2, 1.02, 1.04, col_a, {
						"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "chain_finisher": true,
						"hyper_armor": true, "ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
						"melee_reach": 1.82, "melee_width": 0.84,
						"motion_style": "heavy_two_hand_overhead", "emit_socket": "weapon_tip", "step_in_impulse": 4.6,
						"vfx_element": "magma", "hitstop_bonus": 0.038,
					}),
				]
				cfg["dash_x"] = _make_move("d_x", "세비지 대검 돌파 강타!! (강넉백 → OTG!)", 9.0, 0.115, 0.18, 0.34, 12.0, 4.0, 1.04, 1.04, col_a, {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false,
					"opens_chase": false, "hyper_armor": true, "ground_slam_crush": true,
					"hits_downed": true, "otg_capable": true, "otg_mode": "crush",
					"dash_lunge_dist": 1.85, "melee_reach": 1.84, "melee_width": 0.84,
					"motion_style": "heavy_breach_charge", "emit_socket": "weapon_tip", "step_in_impulse": 11.4,
					"hit_zone": "slam", "ground_reaction": "knockback", "air_reaction": "knockback",
					"vfx_element": "magma", "hitstop_bonus": 0.032,
				})
				cfg["air_x"] = _make_move("air_x", "공중 대검 대지 일도양단!! (OTG)", 8.8, 0.130, 0.21, 0.28, 2.4, -7.4, 0.98, 1.05, col_a, {
					"is_strong_mp": true, "breaks_guard": true, "causes_knockdown": true, "causes_bounce": false, "opens_chase": false, "chain_finisher": true,
					"ground_slam_crush": true, "hits_downed": true, "otg_capable": true, "otg_mode": "crush",
					"melee_reach": 1.84, "melee_width": 0.85,
					"motion_style": "heavy_air_slam", "emit_socket": "weapon_tip", "step_in_impulse": 2.8,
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
				cfg["cx_branch"] = _make_move("cx_branch", "투구깨기 1차 바운딩! (→대시 C / DXC!)", 4.8, 0.082, 0.17, 0.22, 0.62, -6.0, 1.06, 2.55, col_p, {
					"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false, "opens_chase": false,
					"chain_finisher": true, "combo_ext_type": "ground_bound",
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 5.8,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
				cfg["x_combo"] = [
					_make_move("x1", "자루 치기 (강경직)", 4.5, 0.092, 0.14, 0.23, 0.26, 0.0, 0.84, 2.35, col_a, {
						"is_strong_mp": true, "kneel_stagger": true, "fighter_hit_reaction": "body_crumple",
						"motion_style": "sword_slash_left", "emit_socket": "weapon_tip", "step_in_impulse": 5.2, "hitstop_bonus": 0.016,
						"hit_zone": "body", "ground_reaction": "body_crumple", "air_reaction": "air_hit",
					}),
					_make_move("x2", "투구깨기 내려찍기 바운드!!", 5.6, 0.096, 0.17, 0.26, 0.62, -6.0, 1.06, 2.52, col_p, {
						"is_strong_mp": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false,
						"opens_chase": false, "chain_finisher": true, "combo_ext_type": "ground_bound",
						"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 5.8,
						"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
						"vfx_element": "flame", "hitstop_bonus": 0.024,
					}),
				]
				cfg["dash_x"] = _make_move("d_x", "대시 투구깨기 바운드!! (→C / DC / DXC!)", 5.6, 0.098, 0.16, 0.26, 0.72, -6.0, 1.06, 2.58, col_p, {
					"is_strong_mp": true, "breaks_guard": true, "causes_bounce": true, "bounce_vy": 9.4, "causes_knockdown": false,
					"opens_chase": false, "combo_ext_type": "ground_bound", "dash_lunge_dist": 1.75,
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 12.8,
					"hit_zone": "slam", "ground_reaction": "ground_bounce", "air_reaction": "air_hit",
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
				cfg["air_c"] = _make_move("air_c", "공중 횡베기", 3.1, 0.070, 0.14, 0.20, 0.45, 4.6, 0.78, 2.48, col_a, {
					"opens_chase": false, "motion_style": "sword_slash_right", "emit_socket": "weapon_tip", "step_in_impulse": 4.0,
				})
				cfg["air_x"] = _make_move("air_x", "공중 낙하 투구깨기!!", 5.0, 0.086, 0.16, 0.23, 5.8, -7.2, 0.88, 2.62, col_p, {
					"is_strong_mp": true, "causes_bounce": false, "causes_knockdown": true, "chain_finisher": true,
					"motion_style": "bounce_axe_slam", "emit_socket": "weapon_tip", "step_in_impulse": 3.6,
					"vfx_element": "flame", "hitstop_bonus": 0.024,
				})
