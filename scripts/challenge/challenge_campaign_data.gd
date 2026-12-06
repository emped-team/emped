class_name ChallengeCampaignData
extends RefCounted

## 3 Theme Challenge Campaigns (Prototype LAB Mode — gated behind ?lab=1 on Web).
##
## Campaigns (6 stages each, 1~3 min pacing per stage, Giant Boss finale <= BOSS_SCALE_CAP 2.75):
##   1. grand_line  — 천공 항로 개척전 (부유 군도 6스테이지 · 최종 거대 보스: 폭염 투신 2.48x~2.73x)
##   2. marineford  — 강철 요새 총력전 (중앙 요새 6스테이지 · 신규 거대 보스: 대지 거신 타이탄 2.45x~2.70x)
##   3. ninja_war   — 그림자 전선 결전 (은빛 협곡 6스테이지 · 최종 거대 보스: 환영 대사제 거신 아바타 2.38x~2.69x)
##
## Reuses ALL 19 existing AccessoryIds (0..18) across the 3 campaigns as challenge enemies & bosses
## while applying ChallengeSkillSanitizer fair-play rules (0 BS skills) to every encounter.
## Pure Korean/ASCII strings only (zero emojis/Hanja in UI text for NanumGothic WebGL2 safety).

const CSD := preload("res://scripts/character_style_data.gd")
const BOSS_PATS := preload("res://scripts/challenge/challenge_boss_patterns.gd")
const SANITIZER := preload("res://scripts/challenge/challenge_skill_sanitizer.gd")

const CAMPAIGN_GRAND_LINE := "grand_line"
const CAMPAIGN_MARINEFORD := "marineford"
const CAMPAIGN_NINJA_WAR := "ninja_war"

static var _campaigns_cache: Array[Dictionary] = []


static func get_all_campaigns() -> Array[Dictionary]:
	if _campaigns_cache.is_empty():
		_campaigns_cache = _build_campaigns()
	return _campaigns_cache.duplicate(true)


static func get_campaign_ids() -> Array[String]:
	return [CAMPAIGN_GRAND_LINE, CAMPAIGN_MARINEFORD, CAMPAIGN_NINJA_WAR]


static func get_campaign(campaign_id: String) -> Dictionary:
	for c in get_all_campaigns():
		if str(c["id"]) == campaign_id:
			return c
	return {}


static func get_stage(campaign_id: String, stage_num: int) -> Dictionary:
	var c := get_campaign(campaign_id)
	if c.is_empty():
		return {}
	var stages: Array = c.get("stages", [])
	var idx := stage_num - 1
	if idx < 0 or idx >= stages.size():
		return {}
	return (stages[idx] as Dictionary).duplicate(true)


static func get_recycled_accessory_ids() -> Array[int]:
	var seen := {}
	for c in get_all_campaigns():
		for st in c.get("stages", []):
			for e in (st as Dictionary).get("enemies", []):
				var aid := int((e as Dictionary).get("accessory_id", -1))
				if aid >= 0:
					seen[aid] = true
	var out: Array[int] = []
	for k in seen.keys():
		out.append(int(k))
	out.sort()
	return out


static func _make_enemy(
	enemy_name: String,
	style_id: CSD.StyleId,
	acc_id: CSD.AccessoryId,
	hp: float,
	diff: String,
	spawn_pos: Vector3,
	atk_mult: float = 0.85,
	is_boss: bool = false,
	is_escort: bool = false,
	scale_mult: float = 1.0,
	is_elite: bool = false,
	challenge_char_id: String = ""
) -> Dictionary:
	return {
		"name": enemy_name,
		"style_id": style_id,
		"accessory_id": acc_id,
		"hp": hp,
		"atk_mult": atk_mult,
		"difficulty": diff,
		"stocks": 1,
		"is_boss": is_boss,
		"is_escort": is_escort,
		"is_elite": is_elite,
		"scale_mult": clampf(scale_mult, 1.0, SANITIZER.BOSS_SCALE_CAP),
		"spawn_pos": spawn_pos,
		"challenge_fair_kit": true,
		"challenge_character_id": challenge_char_id,
	}


static func _make_fair_telegraph(
	id: String,
	label: String,
	shape: String,
	radius: float,
	charge_sec: float,
	damage: float,
	color: Color,
	phase_min: int = 1,
	anchor: String = "target",
	length: float = 10.0,
	width: float = 2.6,
	kb_horiz: float = 13.0,
	safezone_ratio: float = 0.34,
	punish_recovery_sec: float = 0.90,
	quake_fx: bool = false
) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"shape": shape,
		"radius": radius,
		"length": length,
		"width": width,
		"charge_sec": maxf(SANITIZER.MIN_BOSS_TELEGRAPH_SEC, charge_sec),
		"damage": clampf(damage, 6.0, SANITIZER.MAX_BOSS_TELEGRAPH_DAMAGE),
		"hitstun": 0.70,
		"breaks_guard": false,
		"homing": 0.0,
		"kb_horiz": kb_horiz,
		"color": color,
		"phase_min": phase_min,
		"anchor": anchor,
		"safezone_ratio": safezone_ratio,
		"punish_recovery_sec": maxf(SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, punish_recovery_sec),
		"quake_fx": quake_fx,
	}


static func _make_stage(
	stage_num: int,
	island_name: String,
	title: String,
	gimmick: String,
	arena_stage: String,
	par_time_sec: float,
	enemies: Array[Dictionary],
	boss_config: Dictionary = {},
	is_mid_boss: bool = false
) -> Dictionary:
	return {
		"wave": stage_num,
		"stage_num": stage_num,
		"island": island_name,
		"title": "%s — %s" % [island_name, title],
		"short_title": island_name,
		"stage": arena_stage,
		"par_time_sec": clampf(par_time_sec, 65.0, 175.0), # 1~3 min pacing per stage
		"gimmick": gimmick,
		"is_mid_boss": is_mid_boss,
		"is_final_boss": not boss_config.is_empty(),
		"challenge_fair_rules": true,
		"enemies": enemies,
		"boss_config": boss_config,
	}


static func _build_campaigns() -> Array[Dictionary]:
	return [
		_build_grand_line_campaign(),
		_build_marineford_campaign(),
		_build_ninja_war_campaign(),
	]


# ==============================================================================
# CAMPAIGN 1: 천공 항로 개척전 (6스테이지 · 최종 거대 보스 폭염 투신)
# ==============================================================================
static func _build_grand_line_campaign() -> Dictionary:
	var stages: Array[Dictionary] = [
		_make_stage(
			1,
			"사막 전초 항구",
			"홍련 권투사와 탄성 격투가 선봉",
			"기본 콤보 워밍업 · 예고 후 회피/가드 리듬 학습",
			"SKY_ARENA",
			80.0,
			[
				_make_enemy("홍련 화염 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 48.0, "EASY", Vector3(5.2, 0.35, -3.0), 0.72, false, false, 1.0, false, "crimson_brawler"),
				_make_enemy("탄성 스트라이커", CSD.StyleId.BRAWLER, CSD.AccessoryId.RUBBER_FIST, 52.0, "EASY", Vector3(5.2, 0.35, 3.0), 0.72, false, false, 1.0, false, "elastic_striker"),
			]
		),
		_make_stage(
			2,
			"부유 군도 중앙 광장",
			"신예 도전단과 기갑 경비병",
			"공간 전술가 견제 + 광선병 2연사(비유도) 회피 공방",
			"ROOFTOP_RING",
			95.0,
			[
				_make_enemy("공간 왜곡 전술가", CSD.StyleId.ESPER, CSD.AccessoryId.OP_LAW, 64.0, "NORMAL", Vector3(5.4, 0.35, -3.2), 0.80, false, false, 1.0, false, "rift_tactician"),
				_make_enemy("기갑 광선 경비병", CSD.StyleId.SPY, CSD.AccessoryId.CYBER_BLADE, 56.0, "NORMAL", Vector3(5.4, 0.35, 3.2), 0.78, false, false, 1.08, false, "armor_sentinel"),
			]
		),
		_make_stage(
			3,
			"빙화 연구소 시험장",
			"질풍 검객과 중갑 거인병",
			"근접 검격 가드 반격 + 중력 해머 후딜 역습",
			"SKY_ARENA",
			105.0,
			[
				_make_enemy("천공 질풍 검객", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.WIND_KATANA, 72.0, "NORMAL", Vector3(5.8, 0.35, -3.4), 0.82, false, false, 1.0, false, "sky_blade"),
				_make_enemy("중력 갑주 거인병", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 76.0, "NORMAL", Vector3(5.8, 0.35, 3.4), 0.82, false, false, 1.22, false, "gravity_juggernaut"),
			]
		),
		_make_stage(
			4,
			"외곽 요새 수비대 추격전",
			"[구간 보스] 빙결과 광속의 집행관",
			"빙결 지속 0.9초 상한 · 광속 빔 직선 회피 후 반격",
			"ROOFTOP_RING",
			120.0,
			[
				_make_enemy("[중보스] 빙결 집행관", CSD.StyleId.ESPER, CSD.AccessoryId.ADMIRAL_ICE, 96.0, "HARD", Vector3(5.6, 0.35, -3.0), 0.86, false, false, 1.25, true, "frost_enforcer"),
				_make_enemy("광속 집행관", CSD.StyleId.SPY, CSD.AccessoryId.ADMIRAL_LIGHT, 78.0, "HARD", Vector3(5.6, 0.35, 3.2), 0.84, false, false, 1.12, false, "prism_enforcer"),
			],
			{},
			true
		),
		_make_stage(
			5,
			"적월 성채 외곽 회랑",
			"[구간 보스] 진홍 검제와 성채 검객",
			"투기 파동 검기 가드/회피 후 후딜 집중 공략",
			"SKY_ARENA",
			125.0,
			[
				_make_enemy("[중보스] 진홍 검제", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.OP_SHANKS, 118.0, "HARD", Vector3(5.8, 0.35, -2.6), 0.88, false, false, 1.35, true, "crimson_sovereign"),
				_make_enemy("적월 성채 낭인 검객", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.LOL_YASUO, 74.0, "HARD", Vector3(5.8, 0.35, 3.6), 0.82, false, false, 1.0, false, "citadel_ronin"),
			],
			{},
			true
		),
		_make_stage(
			6,
			"적월 성채 정상 돔",
			"[FINAL BOSS] 거대 폭염 투신",
			"2.48x -> 2.73x 거대 보스 · 모든 강공격 장판 예고 -> 회피/가드 -> 0.9초 반격 틈!",
			"SKY_ARENA",
			150.0,
			[
				_make_enemy("[BOSS] 폭염 투신", CSD.StyleId.BRAWLER, CSD.AccessoryId.OP_KAIDO, 210.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.92, true, false, 2.48, true, "flame_colossus"),
				_make_enemy("[호위] 홍련 화염 간부", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 58.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.78, false, true, 1.0, false, "flame_vanguard"),
			],
			{
				"id": "boss_challenge_flame_warlord",
				"name": "거대 폭염 투신",
				"boss_kit_id": BOSS_PATS.KIT_FLAME_WARLORD,
				"challenge_character_id": "flame_colossus",
				"max_hp": 210.0,
				"max_stagger": 66.0,
				"stagger_duration": 4.8,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 30.0,
				"counter_cdr_sec": 2.5,
				"boss_scale": 2.48,
				"phase2_scale_mult": 1.10, # 2.48 * 1.10 = 2.73 <= 2.75 BOSS_SCALE_CAP
				"awakening_form": "kaido_dragon",
				"awakening_title": "2페이즈 광폭화 · 폭염 투신 각성!!",
				"phase2_callout": "폭염 투신 코어 과열! 장판 예고 중 강타 카운터 브레이크 또는 착지 후 0.9초 반격 틈을 노려라!",
				"archetype_tip": "모든 장판은 가드/회피 가능! 폭염 대재앙 링은 보스 발밑 안전지대로 돌입하라!",
				"phase2_atk_mult": 1.14,
				"enrage_radius": 7.2,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_fair_telegraph("chal_kaido_bagua", "뇌격 분쇄 · 횡강타", "cone", 9.6, 1.44, 14.0, Color(0.68, 0.22, 0.98), 1, "self", 10.0, 3.0, 15.0, 0.34, 0.92),
					_make_fair_telegraph("chal_kaido_bolo", "적열 · 화염 직선포", "line", 2.8, 1.40, 14.0, Color(1.0, 0.36, 0.08), 1, "self", 14.0, 3.0, 14.0, 0.34, 0.95),
					_make_fair_telegraph("chal_kaido_ring", "폭염 대재앙 · 안전지대 링", "ring", 13.0, 1.85, 16.0, Color(1.0, 0.28, 0.12), 2, "self", 13.0, 3.0, 16.0, 0.34, 1.05),
				],
			}
		),
	]

	return {
		"id": CAMPAIGN_GRAND_LINE,
		"code": "GL",
		"universe": "천공 전선",
		"title": "항로 개척전",
		"subtitle": "부유 군도 6스테이지 돌파 · 최종 거대 보스 폭염 투신",
		"accent": Color(1.0, 0.44, 0.14),
		"boss_preview_name": "거대 폭염 투신 (2.48x -> 2.73x)",
		"stage_count": stages.size(),
		"par_time_sec": 620.0,
		"recommended_power": 120,
		"stages": stages,
	}


# ==============================================================================
# CAMPAIGN 2: 강철 요새 총력전 (6스테이지 · 신규 거대 보스 대지 거신 타이탄)
# ==============================================================================
static func _build_marineford_campaign() -> Dictionary:
	var stages: Array[Dictionary] = [
		_make_stage(
			1,
			"철벽 요새 외곽 만",
			"기갑 병기 포위선 돌파",
			"요새 수비대 광선 병기 직선 빔(비유도) 회피 후 근접 돌파",
			"SKY_ARENA",
			85.0,
			[
				_make_enemy("요새 수비대 기갑 보초병", CSD.StyleId.SPY, CSD.AccessoryId.CYBER_BLADE, 50.0, "EASY", Vector3(5.2, 0.35, -3.0), 0.74, false, false, 1.12, false, "fortress_sentinel"),
				_make_enemy("요새 수비대 광선 포격병", CSD.StyleId.ESPER, CSD.AccessoryId.LOL_LUX, 48.0, "EASY", Vector3(5.2, 0.35, 3.0), 0.74, false, false, 1.05, false, "fortress_artillery"),
			]
		),
		_make_stage(
			2,
			"중앙 성채 결전 광장",
			"홍련 권투사와 탄성 격투가 혈투",
			"중앙 광장 고속 난전 · 가드 반격과 낙법 무적 활용",
			"SKY_ARENA",
			95.0,
			[
				_make_enemy("홍련 화염 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 68.0, "NORMAL", Vector3(5.6, 0.35, -3.2), 0.80, false, false, 1.0, false, "crimson_brawler"),
				_make_enemy("탄성 스트라이커", CSD.StyleId.BRAWLER, CSD.AccessoryId.RUBBER_FIST, 66.0, "NORMAL", Vector3(5.6, 0.35, 3.2), 0.80, false, false, 1.0, false, "elastic_striker"),
			]
		),
		_make_stage(
			3,
			"빙하 해협 격돌",
			"빙결 & 광속 집행관",
			"빙결 0.9초 상한 · 광속 연사 억제(2발 제한) 공정 공방",
			"ROOFTOP_RING",
			115.0,
			[
				_make_enemy("빙결 집행관", CSD.StyleId.ESPER, CSD.AccessoryId.ADMIRAL_ICE, 80.0, "HARD", Vector3(5.6, 0.35, -3.2), 0.84, false, false, 1.15, false, "frost_enforcer"),
				_make_enemy("광속 집행관", CSD.StyleId.SPY, CSD.AccessoryId.ADMIRAL_LIGHT, 76.0, "HARD", Vector3(5.6, 0.35, 3.2), 0.84, false, false, 1.12, false, "prism_enforcer"),
			]
		),
		_make_stage(
			4,
			"용암 선봉의 진격",
			"[구간 보스] 마그마 집행관",
			"강력 용암 돌진 예고 후 측면 회피 -> 거인 중갑병 먼저 각개격파",
			"SKY_ARENA",
			125.0,
			[
				_make_enemy("[중보스] 마그마 집행관", CSD.StyleId.BRAWLER, CSD.AccessoryId.ADMIRAL_MAGMA, 118.0, "HARD", Vector3(5.8, 0.35, -2.6), 0.88, false, false, 1.38, true, "magma_enforcer"),
				_make_enemy("요새 수비대 거인 중갑병", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 74.0, "HARD", Vector3(5.8, 0.35, 3.6), 0.82, false, false, 1.32, false, "fortress_heavy_guard"),
			],
			{},
			true
		),
		_make_stage(
			5,
			"전장 격변의 난입",
			"[구간 보스] 진홍 검제 & 공간 전술가",
			"전장 난입 2인 협공 · 공간 전술가 즉시 순간이동 제거 -> 정면 검격 승부",
			"SKY_ARENA",
			125.0,
			[
				_make_enemy("[중보스] 진홍 검제", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.OP_SHANKS, 122.0, "HARD", Vector3(5.8, 0.35, -2.8), 0.88, false, false, 1.40, true, "crimson_sovereign"),
				_make_enemy("공간 왜곡 전술가", CSD.StyleId.ESPER, CSD.AccessoryId.OP_LAW, 74.0, "HARD", Vector3(5.8, 0.35, 3.6), 0.84, false, false, 1.0, false, "rift_tactician"),
			],
			{},
			true
		),
		_make_stage(
			6,
			"철벽 요새 중앙 광장",
			"[FINAL BOSS] 불멸의 선봉장 · 거대 대지 거신",
			"2.45x -> 2.70x 신규 거대 보스 · 대지 진동 지진 예고(1.3~1.9초) -> 회피/가드 -> 1.0초 반격 틈!",
			"SKY_ARENA",
			155.0,
			[
				_make_enemy("[BOSS] 대지 거신 타이탄", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 225.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.92, true, false, 2.45, true, "titan_colossus"),
				_make_enemy("[호위] 홍련 선봉 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 60.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.78, false, true, 1.0, false, "crimson_brawler"),
			],
			{
				"id": "boss_challenge_titan",
				"name": "대지 거신 타이탄",
				"boss_kit_id": BOSS_PATS.KIT_TITAN_QUAKE,
				"challenge_character_id": "titan_colossus",
				"max_hp": 225.0,
				"max_stagger": 70.0,
				"stagger_duration": 4.8,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 32.0,
				"counter_cdr_sec": 2.6,
				"boss_scale": 2.45,
				"phase2_scale_mult": 1.10, # 2.45 * 1.10 = 2.70 <= 2.75 BOSS_SCALE_CAP
				"awakening_form": "haki_emperor",
				"awakening_title": "2페이즈 광폭화 · 대기를 가르는 대지 진동!!",
				"phase2_callout": "대지 거신 진동 해방! 대기 균열·대지진 링 예고 시 보스 발밑 안전지대 진입 후 1.0초 반격 틈을 찔러라!",
				"archetype_tip": "모든 지진·진동 공격은 예고 장판 후 발동하며 가드/회피 가능! 강타 카운터 브레이크 시 1.7배 폭딜!",
				"phase2_atk_mult": 1.14,
				"enrage_radius": 7.2,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_fair_telegraph("titan_quake_punch_crack", "대지 진동 · 대기 균열 강타", "cone", 9.2, 1.48, 14.0, Color(0.76, 0.94, 1.0), 1, "self", 10.0, 3.0, 14.5, 0.34, 0.95, true),
					_make_fair_telegraph("titan_polearm_quake_slam", "거신 창극 · 진동 분쇄", "circle", 6.0, 1.56, 15.0, Color(0.32, 0.74, 1.0), 1, "target", 10.0, 3.0, 15.5, 0.36, 1.00, true),
					_make_fair_telegraph("titan_seaquake_tsunami_ring", "대격변 · 철벽 요새 대지진 링", "ring", 13.0, 1.90, 16.0, Color(0.32, 0.74, 1.0), 2, "self", 13.0, 3.0, 16.0, 0.34, 1.10, true),
				],
			}
		),
	]

	return {
		"id": CAMPAIGN_MARINEFORD,
		"code": "MF",
		"universe": "강철 요새",
		"title": "중앙 총력전",
		"subtitle": "철벽 요새 6스테이지 총력전 · 신규 거대 보스 대지 거신 (지진·진동)",
		"accent": Color(0.32, 0.78, 1.0),
		"boss_preview_name": "신규 거대 보스 대지 거신 (2.45x -> 2.70x)",
		"stage_count": stages.size(),
		"par_time_sec": 640.0,
		"recommended_power": 180,
		"stages": stages,
	}


# ==============================================================================
# CAMPAIGN 3: 그림자 전선 결전 (6스테이지 · 최종 거대 보스 환영 대사제 거신 아바타)
# ==============================================================================
static func _build_ninja_war_campaign() -> Dictionary:
	var stages: Array[Dictionary] = [
		_make_stage(
			1,
			"은빛 숲 전초 기지",
			"기공과 뇌전의 시험",
			"기공 투사 & 뇌전 자객 정면 승부 (즉시 순간이동 제거)",
			"SKY_ARENA",
			85.0,
			[
				_make_enemy("회오리 기공 격투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.RASENGAN_SCROLL, 52.0, "EASY", Vector3(5.2, 0.35, -3.0), 0.74, false, false, 1.0, false, "vortex_brawler"),
				_make_enemy("섬광 뇌전 자객", CSD.StyleId.SPY, CSD.AccessoryId.LIGHTNING_CLAW, 50.0, "EASY", Vector3(5.2, 0.35, 3.0), 0.74, false, false, 1.0, false, "volt_assassin"),
			]
		),
		_make_stage(
			2,
			"안개 숲 그림자 매복",
			"은밀 경비대 그림자 & 폭풍 무투가",
			"그림자 표창 비유도 회피 · 근접 체술 가드 반격 연습",
			"ROOFTOP_RING",
			100.0,
			[
				_make_enemy("은밀 경비대 그림자 암살자", CSD.StyleId.SPY, CSD.AccessoryId.LOL_ZED, 66.0, "NORMAL", Vector3(5.4, 0.35, -3.2), 0.80, false, false, 1.0, false, "covert_shadow"),
				_make_enemy("체술 달인 폭풍 무투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.LOL_LEESIN, 68.0, "NORMAL", Vector3(5.4, 0.35, 3.2), 0.80, false, false, 1.0, false, "storm_monk"),
			]
		),
		_make_stage(
			3,
			"질풍 협곡 돌파",
			"질풍 검객 & 프리즘 마도사",
			"회오리 띄우기 가드 + 광선 직선 회피 후 각개격파",
			"SKY_ARENA",
			105.0,
			[
				_make_enemy("질풍의 심연 검성", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.LOL_YASUO, 72.0, "NORMAL", Vector3(5.8, 0.35, -3.2), 0.82, false, false, 1.0, false, "gale_blade"),
				_make_enemy("광휘의 프리즘 마도사", CSD.StyleId.ESPER, CSD.AccessoryId.LOL_LUX, 66.0, "NORMAL", Vector3(5.8, 0.35, 3.2), 0.82, false, false, 1.0, false, "prism_mage"),
			]
		),
		_make_stage(
			4,
			"적야의 선봉대",
			"[구간 보스] 폭풍 기공 투사 & 각인 뇌전 자객",
			"고압 기공탄 선딜 읽고 회피 -> 콤보 3타 제한으로 무한 경직 0",
			"SKY_ARENA",
			120.0,
			[
				_make_enemy("[중보스] 폭풍 기공 투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.RASENGAN_SCROLL, 108.0, "HARD", Vector3(5.8, 0.35, -2.8), 0.86, false, false, 1.25, true, "storm_qi_master"),
				_make_enemy("각인 뇌전 자객", CSD.StyleId.SPY, CSD.AccessoryId.LIGHTNING_CLAW, 86.0, "HARD", Vector3(5.8, 0.35, 3.4), 0.84, false, false, 1.08, false, "sealed_volt_assassin"),
			],
			{},
			true
		),
		_make_stage(
			5,
			"강철 첨탑의 심판",
			"[구간 보스] 중력 심판관",
			"중력 흡인 인력 후 반발 폭풍 가드/낙법 무적 탈출 -> 후딜 반격",
			"ROOFTOP_RING",
			130.0,
			[
				_make_enemy("[중보스] 중력 심판관", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_PAIN, 126.0, "HARD", Vector3(5.8, 0.35, -2.4), 0.88, false, false, 1.38, true, "gravity_arbiter"),
				_make_enemy("그림자 교단 호위병", CSD.StyleId.SPY, CSD.AccessoryId.LOL_ZED, 70.0, "HARD", Vector3(5.8, 0.35, 3.8), 0.82, false, false, 1.0, false, "shadow_order_scout"),
			],
			{},
			true
		),
		_make_stage(
			6,
			"결전의 협곡",
			"[FINAL BOSS] 환영 대사제 · 완성체 거신 아바타",
			"2.38x -> 2.69x 거신 아바타 · 심판검/암흑염 장판 예고 -> 회피/가드 -> 0.9초 반격 틈!",
			"SKY_ARENA",
			150.0,
			[
				_make_enemy("[BOSS] 환영 대사제 · 거신 아바타", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_ITACHI, 200.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.92, true, false, 2.38, true, "phantom_colossus"),
				_make_enemy("[호위] 중력 심판관", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_PAIN, 62.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.78, false, true, 1.0, false, "gravity_arbiter"),
			],
			{
				"id": "boss_challenge_phantom_archon",
				"name": "환영 대사제 · 완성체 거신 아바타",
				"boss_kit_id": BOSS_PATS.KIT_PHANTOM_ARCHON,
				"challenge_character_id": "phantom_colossus",
				"max_hp": 200.0,
				"max_stagger": 64.0,
				"stagger_duration": 4.6,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 30.0,
				"counter_cdr_sec": 2.5,
				"boss_scale": 2.38,
				"phase2_scale_mult": 1.13, # 2.38 * 1.13 = 2.69 <= 2.75 BOSS_SCALE_CAP
				"awakening_form": "susanoo",
				"awakening_title": "2페이즈 광폭화 · 완성체 거신 아바타 강림!!",
				"phase2_callout": "완성체 거신 아바타 강림! 심판의 대검·암흑 화염 3연쇄 예고 시 강타 카운터 또는 발밑 안전지대로 반격하라!",
				"archetype_tip": "호위 중력 심판관 먼저 정리 후 거신 아바타 장판 충전 중 강타 카운터 브레이크로 1.7배 폭딜!",
				"phase2_atk_mult": 1.15,
				"enrage_radius": 7.0,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_fair_telegraph("chal_itachi_totsuka", "거신 아바타 · 심판의 대검", "cone", 9.2, 1.44, 14.0, Color(1.0, 0.38, 0.08), 1, "self", 9.5, 3.2, 14.5, 0.34, 0.92),
					_make_fair_telegraph("chal_itachi_amaterasu", "암흑 화염 지대", "circle", 5.0, 1.32, 13.0, Color(0.76, 0.14, 0.32), 1, "target", 10.0, 2.8, 12.5, 0.34, 0.95),
					_make_fair_telegraph("chal_itachi_ring", "주홍 광탄 대결계", "ring", 12.8, 1.85, 16.0, Color(1.0, 0.42, 0.10), 2, "self", 12.8, 3.0, 16.0, 0.34, 1.05),
				],
			}
		),
	]

	return {
		"id": CAMPAIGN_NINJA_WAR,
		"code": "NW",
		"universe": "그림자 협곡",
		"title": "거신 토벌전",
		"subtitle": "은빛 협곡 6스테이지 공방 · 최종 거대 보스 환영 대사제",
		"accent": Color(1.0, 0.54, 0.12),
		"boss_preview_name": "환영 대사제 · 거신 아바타 (2.38x -> 2.69x)",
		"stage_count": stages.size(),
		"par_time_sec": 620.0,
		"recommended_power": 160,
		"stages": stages,
	}
