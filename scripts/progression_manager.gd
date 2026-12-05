class_name ProgressionManager
extends RefCounted

## EMPED Progression, Enhancement, Reward, Mission & Save Manager.
## Independent RefCounted engine compatible with WebGL2 (IndexedDB user://),
## Windows Desktop, and headless automated tests via custom save paths.

signal profile_loaded()
signal currencies_changed(currencies: Dictionary)
signal leveled_up(old_level: int, new_level: int)
signal accessory_enhanced(acc_id: int, result: Dictionary)
signal mission_updated(mission_id: String, progress: int, target: int)
signal mission_claimed(mission_id: String, rewards: Dictionary)
signal custom_part_unlocked(part_id: String, source: String)
signal custom_preset_saved(slot_index: int, preset: Dictionary)
signal weekly_missions_refreshed(week_key: String)
signal emote_gacha_pulled(results: Array, state: Dictionary)
signal emote_unlocked(emote_id: String, source: String)
signal emote_equipped_changed(victory_emote: String, taunt_emotes: Array)
signal mypage_loadout_changed(loadout: Dictionary)

const EMOTE_CATALOG := preload("res://scripts/emote_gacha_catalog.gd")

## Feature flag (CEO directive 2026-12-03): hide gear stat enhancement shop UI
## and focus the storefront 100% on Fair-Play PVP Victory/Taunt Emote Random Boxes.
## Legacy enhancement backend remains intact for backward compatibility & tests.
const ENABLE_GEAR_ENHANCEMENT_UI := false

const DEFAULT_SAVE_PATH := "user://emped_profile.json"
const PROFILE_VERSION := 2
const MAX_ENHANCE_LEVEL := 10
const ACCESSORY_COUNT := 19

const INITIAL_EMOTE_COINS := 1500
const EMOTE_PULL_1_COST := 150
const EMOTE_PULL_5_COST := 700
const EMOTE_PITY_EPIC_CAP := 15
const EMOTE_PITY_LEGENDARY_CAP := 30
const EMOTE_REWARD_PVP_PLAY := 180
const EMOTE_REWARD_PVP_WIN := 300
const EMOTE_REWARD_PVE_CLEAR := 250
const EMOTE_REWARD_PVE_PLAY := 120
const EMOTE_HISTORY_LIMIT := 20

const STARTER_ACCESSORIES := [
	CharacterStyleData.AccessoryId.FLAME_GAUNTLET,
	CharacterStyleData.AccessoryId.CYBER_BLADE,
	CharacterStyleData.AccessoryId.GRAVITY_HAMMER,
	CharacterStyleData.AccessoryId.WIND_KATANA,
]

const STARTER_CUSTOM_PARTS := [
	"head_default",
	"body_default",
	"weapon_default",
	"skill_vfx_default",
	"back_none",
]

const CUSTOM_PART_SLOTS := ["head", "body", "weapon_skin", "vfx_pack", "back_accessory"]

## Modular cosmetic & skill-VFX catalog (Zero P2W: 0 combat stats).
const CUSTOM_PART_CATALOG := [
	{"id": "head_default", "slot": "head", "name": "기본 헤드기어", "rarity": "Starter", "crystal_cost": 0, "p2w": false, "source": "starter"},
	{"id": "body_default", "slot": "body", "name": "기본 전투복", "rarity": "Starter", "crystal_cost": 0, "p2w": false, "source": "starter"},
	{"id": "weapon_default", "slot": "weapon_skin", "name": "기본 무기 외형", "rarity": "Starter", "crystal_cost": 0, "p2w": false, "source": "starter"},
	{"id": "skill_vfx_default", "slot": "vfx_pack", "name": "기본 오의 이펙트", "rarity": "Starter", "crystal_cost": 0, "p2w": false, "source": "starter"},
	{"id": "back_none", "slot": "back_accessory", "name": "등 장식 없음", "rarity": "Starter", "crystal_cost": 0, "p2w": false, "source": "starter"},
	{"id": "head_shanks_straw", "slot": "head", "name": "사황 밀짚 투구", "rarity": "Rare", "crystal_cost": 0, "p2w": false, "source": "pve_ch1_clear"},
	{"id": "skill_vfx_haki_crimson", "slot": "vfx_pack", "name": "패왕색 진홍 번개 VFX", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_ch1_clear"},
	{"id": "weapon_gryphon_crimson", "slot": "weapon_skin", "name": "그리폰 크림슨 블레이드", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_ch1_s_rank"},
	{"id": "head_kaido_horns", "slot": "head", "name": "백수 쌍각 투구", "rarity": "Rare", "crystal_cost": 0, "p2w": false, "source": "pve_ch2_clear"},
	{"id": "body_oni_plate", "slot": "body", "name": "오니가시마 용비늘 아머", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_ch2_clear"},
	{"id": "back_dragon_wings", "slot": "back_accessory", "name": "청룡 비늘 날개 망토", "rarity": "Mythic", "crystal_cost": 0, "p2w": false, "source": "pve_ch2_s_rank"},
	{"id": "body_akatsuki_cloak", "slot": "body", "name": "붉은 구름 장포", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_ch3_clear"},
	{"id": "skill_vfx_amaterasu_ink", "slot": "vfx_pack", "name": "아마테라스 먹빛 흑염 VFX", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_ch3_clear"},
	{"id": "back_susanoo_ribs", "slot": "back_accessory", "name": "완성체 스사노오 등갑", "rarity": "Mythic", "crystal_cost": 0, "p2w": false, "source": "pve_ch3_s_rank"},
	{"id": "head_yasuo_mask", "slot": "head", "name": "어둠 인도자 오니 가면", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_ch4_clear"},
	{"id": "skill_vfx_rift_storm", "slot": "vfx_pack", "name": "차원 폭풍 흑적 섬광 VFX", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_ch4_clear"},
	{"id": "body_nightbringer_armor", "slot": "body", "name": "어둠 인도자 초월 갑주", "rarity": "Mythic", "crystal_cost": 0, "p2w": false, "source": "pve_ch4_s_rank"},
	{"id": "head_tower_crown", "slot": "head", "name": "천공 10층 정복자 왕관", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "tower_f10"},
	{"id": "skill_vfx_counter_gold", "slot": "vfx_pack", "name": "카운터 브레이크 황금 섬광 VFX", "rarity": "Epic", "crystal_cost": 0, "p2w": false, "source": "pve_counter_break"},
	{"id": "back_stagger_halo", "slot": "back_accessory", "name": "3스태거 공명 패왕 후광", "rarity": "Mythic", "crystal_cost": 0, "p2w": false, "source": "pve_triple_stagger"},
	{"id": "weapon_hassaikai_azure", "slot": "weapon_skin", "name": "청룡 팔재계 스킨", "rarity": "Epic", "crystal_cost": 300, "p2w": false, "source": "shop"},
	{"id": "weapon_totsuka_jade", "slot": "weapon_skin", "name": "비취 토츠카 영검", "rarity": "Epic", "crystal_cost": 350, "p2w": false, "source": "shop"},
	{"id": "weapon_wind_obsidian", "slot": "weapon_skin", "name": "흑요 질풍도 스킨", "rarity": "Rare", "crystal_cost": 280, "p2w": false, "source": "shop"},
	{"id": "skill_vfx_azure_dragon", "slot": "vfx_pack", "name": "창천 청룡 오의 VFX", "rarity": "Mythic", "crystal_cost": 400, "p2w": false, "source": "shop"},
	{"id": "head_itachi_cowl", "slot": "head", "name": "만화경 닌자 후드", "rarity": "Rare", "crystal_cost": 220, "p2w": false, "source": "shop"},
	{"id": "body_pirate_coat", "slot": "body", "name": "신세계 선장 코트", "rarity": "Rare", "crystal_cost": 260, "p2w": false, "source": "shop"},
]

## Step index = current level (0 -> +1, ..., 9 -> +10).
## Zero destruction, zero downgrade, deterministic pity cap at 100.0%.
const ENHANCE_TABLE := [
	{"from": 0, "to": 1, "gold": 200, "enhance_stones": 2, "boss_cores": 0, "rate": 100.0, "pity_gain": 0.0},
	{"from": 1, "to": 2, "gold": 350, "enhance_stones": 4, "boss_cores": 0, "rate": 95.0, "pity_gain": 50.0},
	{"from": 2, "to": 3, "gold": 500, "enhance_stones": 6, "boss_cores": 0, "rate": 85.0, "pity_gain": 34.0},
	{"from": 3, "to": 4, "gold": 800, "enhance_stones": 10, "boss_cores": 0, "rate": 75.0, "pity_gain": 25.0},
	{"from": 4, "to": 5, "gold": 1200, "enhance_stones": 15, "boss_cores": 1, "rate": 65.0, "pity_gain": 25.0},
	{"from": 5, "to": 6, "gold": 1800, "enhance_stones": 22, "boss_cores": 2, "rate": 55.0, "pity_gain": 20.0},
	{"from": 6, "to": 7, "gold": 2600, "enhance_stones": 30, "boss_cores": 3, "rate": 45.0, "pity_gain": 17.0},
	{"from": 7, "to": 8, "gold": 3600, "enhance_stones": 40, "boss_cores": 5, "rate": 35.0, "pity_gain": 15.0},
	{"from": 8, "to": 9, "gold": 5000, "enhance_stones": 55, "boss_cores": 7, "rate": 25.0, "pity_gain": 13.0},
	{"from": 9, "to": 10, "gold": 7500, "enhance_stones": 75, "boss_cores": 10, "rate": 15.0, "pity_gain": 12.5},
]

const PVE_ATK_MULT := [1.00, 1.04, 1.08, 1.12, 1.16, 1.22, 1.27, 1.34, 1.39, 1.44, 1.50]
const PVE_DEF_MULT := [1.00, 1.03, 1.06, 1.09, 1.12, 1.16, 1.19, 1.24, 1.27, 1.31, 1.35]
const PVE_INCOMING_DMG_MULT := [1.00, 0.97, 0.94, 0.92, 0.89, 0.86, 0.84, 0.81, 0.79, 0.76, 0.74]
const PVE_HP_MULT := [1.00, 1.04, 1.08, 1.12, 1.16, 1.22, 1.26, 1.32, 1.36, 1.40, 1.45]
const PVE_MP_MULT := [1.00, 1.02, 1.04, 1.06, 1.08, 1.12, 1.15, 1.20, 1.23, 1.26, 1.30]

const RANK_MULTIPLIER := {
	"S": 1.50,
	"A": 1.25,
	"B": 1.00,
	"C": 0.75,
}

const RANK_PRIORITY := {
	"C": 1,
	"B": 2,
	"A": 3,
	"S": 4,
}

const DAILY_MISSION_TEMPLATES := [
	{
		"id": "daily_pve_clear",
		"title": "PVE 전장 돌파",
		"desc": "PVE 챌린지 · 레이드 · 무한의 탑 2회 클리어",
		"event_key": "pve_clear",
		"target": 2,
		"rewards": {"gold": 300, "enhance_stones": 5, "boss_cores": 0, "crystals": 0, "xp": 100},
	},
	{
		"id": "daily_pvp_match",
		"title": "공정한 아레나 승부",
		"desc": "PVP 대전(1:1 / 4인 난투 / 2:2 팀전) 2회 참가",
		"event_key": "pvp_match",
		"target": 2,
		"rewards": {"gold": 250, "enhance_stones": 3, "boss_cores": 0, "crystals": 0, "xp": 80},
	},
	{
		"id": "daily_boss_or_tower",
		"title": "강적 토벌 & 등반",
		"desc": "PVE 보스 토벌 또는 무한의 탑 층 3회 돌파",
		"event_key": "boss_or_tower",
		"target": 3,
		"rewards": {"gold": 350, "enhance_stones": 6, "boss_cores": 1, "crystals": 0, "xp": 120},
	},
	{
		"id": "daily_enhance_gear",
		"title": "장비 단련의 시간",
		"desc": "액세서리 강화 1회 시도",
		"event_key": "enhance_attempt",
		"target": 1,
		"rewards": {"gold": 200, "enhance_stones": 4, "boss_cores": 0, "crystals": 15, "xp": 60},
	},
]

const DAILY_BONUS_MISSION_TEMPLATES := [
	{
		"id": "daily_boss_counter_break",
		"title": "보스 텔레그래프 카운터 브레이크",
		"desc": "PVE 보스 장판 충전 중 강타/Z+XC로 카운터 브레이크 2회 성공",
		"event_key": "boss_telegraph_interrupt",
		"target": 2,
		"rewards": {"gold": 320, "enhance_stones": 6, "boss_cores": 1, "crystals": 15, "xp": 110},
	},
	{
		"id": "daily_triple_stagger",
		"title": "3연속 그로기 브레이크 지배",
		"desc": "단일 PVE 런에서 보스 스태거 3회 이상 달성",
		"event_key": "triple_stagger_run",
		"target": 1,
		"rewards": {"gold": 380, "enhance_stones": 8, "boss_cores": 1, "crystals": 20, "xp": 130},
	},
]

const WEEKLY_MISSION_TEMPLATES := [
	{
		"id": "weekly_counter_break_master",
		"title": "[주간] 텔레그래프 파훼사",
		"desc": "PVE 레이드 보스 텔레그래프 카운터 브레이크 누적 6회 달성",
		"event_key": "boss_telegraph_interrupt",
		"target": 6,
		"rewards": {"gold": 1200, "enhance_stones": 20, "boss_cores": 3, "crystals": 60, "xp": 350},
	},
	{
		"id": "weekly_triple_stagger_3x",
		"title": "[주간] 3연속 스태거 정복",
		"desc": "보스 스태거 3회 이상 돌파한 PVE 런 3회 완료",
		"event_key": "triple_stagger_run",
		"target": 3,
		"rewards": {"gold": 1500, "enhance_stones": 25, "boss_cores": 4, "crystals": 80, "xp": 450},
	},
	{
		"id": "weekly_raid_conqueror",
		"title": "[주간] 거대 보스 레이드 토벌",
		"desc": "PVE 보스 챌린지 · 레이드 주간 5회 클리어",
		"event_key": "raid_or_boss_clear",
		"target": 5,
		"rewards": {"gold": 1600, "enhance_stones": 30, "boss_cores": 5, "crystals": 75, "xp": 420},
	},
	{
		"id": "weekly_allround_fighter",
		"title": "[주간] 전천후 파이터 (PVE & Fair PVP)",
		"desc": "PVE 클리어 또는 Fair Play PVP 승리 합산 8회 달성",
		"event_key": "any_match_clear",
		"target": 8,
		"rewards": {"gold": 1100, "enhance_stones": 18, "boss_cores": 2, "crystals": 50, "xp": 320},
	},
]

const ACHIEVEMENT_TEMPLATES := [
	{
		"id": "ach_first_enhance_5",
		"title": "에테르 공명 (+5 달성)",
		"desc": "액세서리 강화 +5 돌파 달성",
		"event_key": "reach_enhance_5",
		"target": 1,
		"rewards": {"gold": 600, "enhance_stones": 10, "boss_cores": 0, "crystals": 50, "xp": 150},
	},
	{
		"id": "ach_first_enhance_10",
		"title": "신화의 장인 (+10 초월)",
		"desc": "액세서리 강화 +10 초월 달성",
		"event_key": "reach_enhance_10",
		"target": 1,
		"rewards": {"gold": 2500, "enhance_stones": 0, "boss_cores": 5, "crystals": 200, "xp": 500},
	},
	{
		"id": "ach_tower_10",
		"title": "천공의 도전자 (탑 10층)",
		"desc": "무한의 탑 10층 도달 및 돌파",
		"event_key": "tower_floor",
		"target": 10,
		"rewards": {"gold": 1000, "enhance_stones": 15, "boss_cores": 2, "crystals": 80, "xp": 250},
	},
	{
		"id": "ach_raid_master",
		"title": "레이드 정복자",
		"desc": "PVE 보스 챌린지 · 레이드 5회 클리어",
		"event_key": "raid_or_boss_clear",
		"target": 5,
		"rewards": {"gold": 1500, "enhance_stones": 20, "boss_cores": 3, "crystals": 100, "xp": 300},
	},
	{
		"id": "ach_pvp_veteran",
		"title": "정정당당 파이터",
		"desc": "Fair Play PVP 대전 10회 완료",
		"event_key": "pvp_match",
		"target": 10,
		"rewards": {"gold": 1200, "enhance_stones": 15, "boss_cores": 0, "crystals": 100, "xp": 250},
	},
	{
		"id": "ach_collector_10",
		"title": "올스타 컬렉터",
		"desc": "크로스오버 액세서리 10종 해금",
		"event_key": "unlock_accessory",
		"target": 10,
		"rewards": {"gold": 1500, "enhance_stones": 0, "boss_cores": 0, "crystals": 150, "xp": 250},
	},
	{
		"id": "ach_boss_counter_break",
		"title": "카운터 브레이커",
		"desc": "보스 텔레그래프 카운터 브레이크 누적 5회 달성",
		"event_key": "boss_telegraph_interrupt",
		"target": 5,
		"rewards": {"gold": 1200, "enhance_stones": 15, "boss_cores": 3, "crystals": 100, "xp": 280},
	},
	{
		"id": "ach_triple_stagger_master",
		"title": "3연속 스태거 제왕",
		"desc": "단일 런 보스 3스태거 공명 3회 달성",
		"event_key": "triple_stagger_run",
		"target": 3,
		"rewards": {"gold": 1800, "enhance_stones": 20, "boss_cores": 4, "crystals": 150, "xp": 350},
	},
	{
		"id": "ach_custom_parts_collector",
		"title": "모듈 커스텀 마스터",
		"desc": "모듈형 커스텀 코스튬/스킬 파츠 8종 수집",
		"event_key": "unlock_custom_part",
		"target": 8,
		"rewards": {"gold": 1000, "enhance_stones": 10, "boss_cores": 0, "crystals": 120, "xp": 220},
	},
]

var _save_path: String = DEFAULT_SAVE_PATH
var _rng := RandomNumberGenerator.new()

# Core wallet & player progression
var gold: int = 500
var enhance_stones: int = 5
var boss_cores: int = 0
var crystals: int = 100
var emote_coins: int = INITIAL_EMOTE_COINS
var emote_tokens: int = 0
var level: int = 1
var xp: int = 0

# Enhancement states keyed by String(acc_id): {"level": int, "pity": float, "attempts": int, "fails": int}
var accessories: Dictionary = {}
var unlocked_accessories: Array[int] = []

# Records & stats
var best_tower_floor: int = 0
var best_tower_reached: int = 0
var tower_milestones_claimed: Array[int] = []
var chapter_clears: Dictionary = {}
var pvp_matches: int = 0
var pvp_wins: int = 0
var pve_clears: int = 0
var total_boss_staggers: int = 0
var total_counter_breaks: int = 0
var best_consecutive_staggers: int = 0

# Missions & achievements
var daily_date: String = ""
var weekly_key: String = ""
var daily_missions: Dictionary = {}
var daily_bonus_missions: Dictionary = {}
var weekly_missions: Dictionary = {}
var achievements: Dictionary = {}

# Healthy BM / Cosmetics / Modular Custom Parts & Presets / Fair Play preferences (Zero P2W)
var pvp_fair_play_default: bool = true
var preset_slot_count: int = 3
var cosmetics_owned: Array[String] = ["skin_default", "vfx_default", "title_rookie", "pose_default"]
var equipped_cosmetics: Dictionary = {
	"skin": "skin_default",
	"vfx_chroma": "vfx_default",
	"title": "title_rookie",
	"lobby_pose": "pose_default",
	"aura_visible_in_pvp": true,
}
var unlocked_custom_parts: Array[String] = []
var equipped_custom_parts: Dictionary = {
	"head": "head_default",
	"body": "body_default",
	"weapon_skin": "weapon_default",
	"vfx_pack": "skill_vfx_default",
	"back_accessory": "back_none",
}
var saved_custom_presets: Array[Dictionary] = []
var custom_milestone_claims: Array[String] = []
var battle_pass: Dictionary = {
	"season": 1,
	"tier": 1,
	"xp": 0,
	"premium_unlocked": false,
	"claimed_free_tiers": [],
	"claimed_premium_tiers": [],
}

# PVP Victory / Taunt Emote Random Box & Locker state (Zero P2W, 0 combat stats)
var owned_emotes: Array[String] = []
var equipped_victory_emote: String = "emote_dust_shoulder"
var equipped_taunt_emotes: Array[String] = ["emote_dust_shoulder", "emote_yawn_stretch"]
var emote_pity_epic: int = 0
var emote_pity_legendary: int = 0
var emote_total_pulls: int = 0
var emote_pull_history: Array[Dictionary] = []
var mypage_loadout: Dictionary = {}

func _init(custom_save_path: String = DEFAULT_SAVE_PATH, auto_load: bool = true) -> void:
	_rng.randomize()
	_save_path = custom_save_path if custom_save_path != "" else DEFAULT_SAVE_PATH
	reset_profile(false)
	if auto_load and FileAccess.file_exists(_save_path):
		load_profile(_save_path)

func set_save_path(path: String) -> void:
	_save_path = path if path != "" else DEFAULT_SAVE_PATH

func get_save_path() -> String:
	return _save_path

func set_rng_seed(seed_value: int) -> void:
	_rng.seed = seed_value

func get_mypage_loadout() -> Dictionary:
	return mypage_loadout.duplicate(true)

func set_mypage_loadout(loadout: Dictionary, save_immediately: bool = true) -> void:
	mypage_loadout = loadout.duplicate(true)
	mypage_loadout_changed.emit(mypage_loadout.duplicate(true))
	if save_immediately:
		save_profile()

func reset_profile(save_immediately: bool = false) -> void:
	gold = 500
	enhance_stones = 5
	boss_cores = 0
	crystals = 100
	emote_coins = INITIAL_EMOTE_COINS
	emote_tokens = 0
	level = 1
	xp = 0

	accessories.clear()
	for i in ACCESSORY_COUNT:
		accessories[str(i)] = _make_default_acc_state()

	unlocked_accessories.clear()
	for acc in STARTER_ACCESSORIES:
		unlocked_accessories.append(int(acc))

	best_tower_floor = 0
	best_tower_reached = 0
	tower_milestones_claimed.clear()
	chapter_clears.clear()
	pvp_matches = 0
	pvp_wins = 0
	pve_clears = 0
	total_boss_staggers = 0
	total_counter_breaks = 0
	best_consecutive_staggers = 0

	daily_date = _get_today_date()
	weekly_key = _get_current_week_key()
	_reset_daily_missions()
	_reset_weekly_missions()
	_init_achievements()

	pvp_fair_play_default = true
	preset_slot_count = 3
	cosmetics_owned = ["skin_default", "vfx_default", "title_rookie", "pose_default"]
	equipped_cosmetics = {
		"skin": "skin_default",
		"vfx_chroma": "vfx_default",
		"title": "title_rookie",
		"lobby_pose": "pose_default",
		"aura_visible_in_pvp": true,
	}
	unlocked_custom_parts.clear()
	for sp in STARTER_CUSTOM_PARTS:
		unlocked_custom_parts.append(str(sp))
	equipped_custom_parts = {
		"head": "head_default",
		"body": "body_default",
		"weapon_skin": "weapon_default",
		"vfx_pack": "skill_vfx_default",
		"back_accessory": "back_none",
	}
	saved_custom_presets.clear()
	custom_milestone_claims.clear()
	battle_pass = {
		"season": 1,
		"tier": 1,
		"xp": 0,
		"premium_unlocked": false,
		"claimed_free_tiers": [],
		"claimed_premium_tiers": [],
	}
	_reset_emote_gacha_state()

	if save_immediately:
		save_profile(_save_path)

# ==============================================================================
# SAVE / LOAD (WebGL2 IndexedDB & Desktop user:// compatible)
# ==============================================================================

func save_profile(custom_path: String = "") -> bool:
	var target_path := custom_path if custom_path != "" else _save_path
	var base_dir := target_path.get_base_dir()
	if base_dir != "" and base_dir != "user://" and base_dir != "res://" and base_dir != ".":
		DirAccess.make_dir_recursive_absolute(base_dir)

	var fa := FileAccess.open(target_path, FileAccess.WRITE)
	if fa == null:
		push_warning("ProgressionManager: Failed to open save path '%s' (err=%d)" % [target_path, FileAccess.get_open_error()])
		return false

	var json_str := JSON.stringify(_serialize_profile(), "\t")
	fa.store_string(json_str)
	# Explicit close guarantees Emscripten IDBFS / IndexedDB persistence on WebGL2.
	fa.close()
	return true

func load_profile(custom_path: String = "") -> bool:
	var target_path := custom_path if custom_path != "" else _save_path
	if not FileAccess.file_exists(target_path):
		return false

	var fa := FileAccess.open(target_path, FileAccess.READ)
	if fa == null:
		return false
	var raw_text := fa.get_as_text()
	fa.close()

	if raw_text.strip_edges() == "":
		return false

	var json := JSON.new()
	if json.parse(raw_text) != OK or typeof(json.data) != TYPE_DICTIONARY:
		push_warning("ProgressionManager: Invalid JSON profile at '%s'" % target_path)
		return false

	_deserialize_profile(json.data as Dictionary)
	refresh_daily_missions_if_needed(false)
	refresh_weekly_missions_if_needed(false)
	profile_loaded.emit()
	currencies_changed.emit(get_currencies())
	return true

func _serialize_profile() -> Dictionary:
	return {
		"version": PROFILE_VERSION,
		"gold": gold,
		"enhance_stones": enhance_stones,
		"boss_cores": boss_cores,
		"crystals": crystals,
		"level": level,
		"xp": xp,
		"accessories": accessories.duplicate(true),
		"unlocked_accessories": unlocked_accessories.duplicate(),
		"best_tower_floor": best_tower_floor,
		"best_tower_reached": best_tower_reached,
		"tower_milestones_claimed": tower_milestones_claimed.duplicate(),
		"chapter_clears": chapter_clears.duplicate(true),
		"pvp_matches": pvp_matches,
		"pvp_wins": pvp_wins,
		"pve_clears": pve_clears,
		"total_boss_staggers": total_boss_staggers,
		"total_counter_breaks": total_counter_breaks,
		"best_consecutive_staggers": best_consecutive_staggers,
		"daily_date": daily_date,
		"weekly_key": weekly_key,
		"daily_missions": daily_missions.duplicate(true),
		"daily_bonus_missions": daily_bonus_missions.duplicate(true),
		"weekly_missions": weekly_missions.duplicate(true),
		"achievements": achievements.duplicate(true),
		"pvp_fair_play_default": pvp_fair_play_default,
		"preset_slot_count": preset_slot_count,
		"cosmetics_owned": cosmetics_owned.duplicate(),
		"equipped_cosmetics": equipped_cosmetics.duplicate(true),
		"unlocked_custom_parts": unlocked_custom_parts.duplicate(),
		"equipped_custom_parts": equipped_custom_parts.duplicate(true),
		"saved_custom_presets": saved_custom_presets.duplicate(true),
		"custom_milestone_claims": custom_milestone_claims.duplicate(),
		"battle_pass": battle_pass.duplicate(true),
		"emote_gacha": {
			"emote_coins": emote_coins,
			"emote_tokens": emote_tokens,
			"owned_emotes": owned_emotes.duplicate(),
			"equipped_victory_emote": equipped_victory_emote,
			"equipped_taunt_emotes": equipped_taunt_emotes.duplicate(),
			"emote_pity_epic": emote_pity_epic,
			"emote_pity_legendary": emote_pity_legendary,
			"emote_total_pulls": emote_total_pulls,
			"emote_pull_history": emote_pull_history.duplicate(true),
		},
		"mypage_loadout": mypage_loadout.duplicate(true),
	}

func _deserialize_profile(data: Dictionary) -> void:
	reset_profile(false)

	gold = maxi(0, int(data.get("gold", gold)))
	enhance_stones = maxi(0, int(data.get("enhance_stones", enhance_stones)))
	boss_cores = maxi(0, int(data.get("boss_cores", boss_cores)))
	crystals = maxi(0, int(data.get("crystals", crystals)))
	level = maxi(1, int(data.get("level", level)))
	xp = maxi(0, int(data.get("xp", xp)))

	var raw_accs: Variant = data.get("accessories", {})
	if typeof(raw_accs) == TYPE_DICTIONARY:
		for i in ACCESSORY_COUNT:
			var k := str(i)
			if (raw_accs as Dictionary).has(k) and typeof(raw_accs[k]) == TYPE_DICTIONARY:
				var st: Dictionary = raw_accs[k]
				accessories[k] = {
					"level": clampi(int(st.get("level", 0)), 0, MAX_ENHANCE_LEVEL),
					"pity": clampf(float(st.get("pity", 0.0)), 0.0, 100.0),
					"attempts": maxi(0, int(st.get("attempts", 0))),
					"fails": maxi(0, int(st.get("fails", 0))),
				}

	var raw_unlocked: Variant = data.get("unlocked_accessories", [])
	if typeof(raw_unlocked) == TYPE_ARRAY and not (raw_unlocked as Array).is_empty():
		unlocked_accessories.clear()
		for item in (raw_unlocked as Array):
			var aid := int(item)
			if aid >= 0 and aid < ACCESSORY_COUNT and not unlocked_accessories.has(aid):
				unlocked_accessories.append(aid)
		for starter in STARTER_ACCESSORIES:
			if not unlocked_accessories.has(int(starter)):
				unlocked_accessories.append(int(starter))

	best_tower_floor = maxi(0, int(data.get("best_tower_floor", 0)))
	best_tower_reached = maxi(best_tower_floor, int(data.get("best_tower_reached", 0)))

	var raw_milestones: Variant = data.get("tower_milestones_claimed", [])
	if typeof(raw_milestones) == TYPE_ARRAY:
		tower_milestones_claimed.clear()
		for m in (raw_milestones as Array):
			var mv := int(m)
			if mv > 0 and not tower_milestones_claimed.has(mv):
				tower_milestones_claimed.append(mv)

	var raw_chapters: Variant = data.get("chapter_clears", {})
	if typeof(raw_chapters) == TYPE_DICTIONARY:
		chapter_clears.clear()
		for ch_key in (raw_chapters as Dictionary).keys():
			var rec_v: Variant = raw_chapters[ch_key]
			if typeof(rec_v) == TYPE_DICTIONARY:
				var rec: Dictionary = rec_v
				chapter_clears[str(ch_key)] = {
					"clears": maxi(0, int(rec.get("clears", 0))),
					"attempts": maxi(0, int(rec.get("attempts", 0))),
					"best_rank": str(rec.get("best_rank", "C")),
					"best_floor": maxi(0, int(rec.get("best_floor", 0))),
				}

	pvp_matches = maxi(0, int(data.get("pvp_matches", 0)))
	pvp_wins = maxi(0, int(data.get("pvp_wins", 0)))
	pve_clears = maxi(0, int(data.get("pve_clears", 0)))
	total_boss_staggers = maxi(0, int(data.get("total_boss_staggers", 0)))
	total_counter_breaks = maxi(0, int(data.get("total_counter_breaks", 0)))
	best_consecutive_staggers = maxi(0, int(data.get("best_consecutive_staggers", 0)))

	daily_date = str(data.get("daily_date", _get_today_date()))
	weekly_key = str(data.get("weekly_key", _get_current_week_key()))
	var raw_daily: Variant = data.get("daily_missions", {})
	if typeof(raw_daily) == TYPE_DICTIONARY:
		_merge_mission_dict(daily_missions, raw_daily as Dictionary)
	var raw_daily_bonus: Variant = data.get("daily_bonus_missions", {})
	if typeof(raw_daily_bonus) == TYPE_DICTIONARY:
		_merge_mission_dict(daily_bonus_missions, raw_daily_bonus as Dictionary)
	var raw_weekly: Variant = data.get("weekly_missions", {})
	if typeof(raw_weekly) == TYPE_DICTIONARY:
		_merge_mission_dict(weekly_missions, raw_weekly as Dictionary)

	var raw_ach: Variant = data.get("achievements", {})
	if typeof(raw_ach) == TYPE_DICTIONARY:
		_merge_mission_dict(achievements, raw_ach as Dictionary)

	pvp_fair_play_default = bool(data.get("pvp_fair_play_default", true))
	preset_slot_count = clampi(int(data.get("preset_slot_count", 3)), 3, 10)

	var raw_cosm: Variant = data.get("cosmetics_owned", [])
	if typeof(raw_cosm) == TYPE_ARRAY and not (raw_cosm as Array).is_empty():
		cosmetics_owned.clear()
		for c in (raw_cosm as Array):
			var cs := str(c)
			if cs != "" and not cosmetics_owned.has(cs):
				cosmetics_owned.append(cs)

	var raw_eq: Variant = data.get("equipped_cosmetics", {})
	if typeof(raw_eq) == TYPE_DICTIONARY:
		for k in equipped_cosmetics.keys():
			if (raw_eq as Dictionary).has(k):
				equipped_cosmetics[k] = raw_eq[k]

	var has_custom_field := data.has("unlocked_custom_parts")
	var raw_custom: Variant = data.get("unlocked_custom_parts", [])
	if typeof(raw_custom) == TYPE_ARRAY and not (raw_custom as Array).is_empty():
		unlocked_custom_parts.clear()
		for cp in (raw_custom as Array):
			var cps := str(cp).strip_edges()
			if cps != "" and not unlocked_custom_parts.has(cps):
				unlocked_custom_parts.append(cps)
		for starter_p in STARTER_CUSTOM_PARTS:
			if not unlocked_custom_parts.has(str(starter_p)):
				unlocked_custom_parts.append(str(starter_p))

	var raw_eq_custom: Variant = data.get("equipped_custom_parts", {})
	if typeof(raw_eq_custom) == TYPE_DICTIONARY:
		for slot_k in equipped_custom_parts.keys():
			if (raw_eq_custom as Dictionary).has(slot_k):
				var pid := str(raw_eq_custom[slot_k]).strip_edges()
				if pid != "" and unlocked_custom_parts.has(pid):
					equipped_custom_parts[slot_k] = pid

	var raw_presets: Variant = data.get("saved_custom_presets", [])
	if typeof(raw_presets) == TYPE_ARRAY:
		saved_custom_presets.clear()
		for entry in (raw_presets as Array):
			if typeof(entry) == TYPE_DICTIONARY:
				var sanitized := _sanitize_custom_preset(entry as Dictionary)
				if not sanitized.is_empty():
					saved_custom_presets.append(sanitized)

	var raw_mp: Variant = data.get("mypage_loadout", {})
	if typeof(raw_mp) == TYPE_DICTIONARY:
		mypage_loadout = (raw_mp as Dictionary).duplicate(true)

	var raw_claims: Variant = data.get("custom_milestone_claims", [])
	if typeof(raw_claims) == TYPE_ARRAY:
		custom_milestone_claims.clear()
		for cl in (raw_claims as Array):
			var cls := str(cl).strip_edges()
			if cls != "" and not custom_milestone_claims.has(cls):
				custom_milestone_claims.append(cls)

	if not has_custom_field:
		_retro_sync_custom_milestones()

	var raw_bp: Variant = data.get("battle_pass", {})
	if typeof(raw_bp) == TYPE_DICTIONARY:
		var bp: Dictionary = raw_bp
		battle_pass["season"] = maxi(1, int(bp.get("season", 1)))
		battle_pass["tier"] = maxi(1, int(bp.get("tier", 1)))
		battle_pass["xp"] = maxi(0, int(bp.get("xp", 0)))
		battle_pass["premium_unlocked"] = bool(bp.get("premium_unlocked", false))
		battle_pass["claimed_free_tiers"] = _to_int_array(bp.get("claimed_free_tiers", []))
		battle_pass["claimed_premium_tiers"] = _to_int_array(bp.get("claimed_premium_tiers", []))

	# Emote Random Box & Locker deserialization (migrates legacy saves cleanly with 1,500 starter coins)
	var raw_eg: Variant = data.get("emote_gacha", null)
	if typeof(raw_eg) == TYPE_DICTIONARY:
		var eg: Dictionary = raw_eg
		emote_coins = maxi(0, int(eg.get("emote_coins", INITIAL_EMOTE_COINS)))
		emote_tokens = maxi(0, int(eg.get("emote_tokens", 0)))
		owned_emotes.clear()
		var raw_owned: Variant = eg.get("owned_emotes", [])
		if typeof(raw_owned) == TYPE_ARRAY:
			for eid_v in (raw_owned as Array):
				var eid := str(eid_v).strip_edges()
				if EMOTE_CATALOG.has_emote(eid) and not owned_emotes.has(eid):
					owned_emotes.append(eid)
		for starter_eid in EMOTE_CATALOG.get_starter_emote_ids():
			if not owned_emotes.has(starter_eid):
				owned_emotes.append(starter_eid)
		var eq_vic := str(eg.get("equipped_victory_emote", "emote_dust_shoulder")).strip_edges()
		equipped_victory_emote = eq_vic if owned_emotes.has(eq_vic) else "emote_dust_shoulder"
		var default_taunts := EMOTE_CATALOG.get_starter_emote_ids()
		var raw_taunts: Variant = eg.get("equipped_taunt_emotes", default_taunts)
		equipped_taunt_emotes = [default_taunts[0], default_taunts[1]]
		if typeof(raw_taunts) == TYPE_ARRAY:
			var ta := raw_taunts as Array
			for slot_i in mini(2, ta.size()):
				var tid := str(ta[slot_i]).strip_edges()
				if owned_emotes.has(tid):
					equipped_taunt_emotes[slot_i] = tid
		emote_pity_epic = maxi(0, int(eg.get("emote_pity_epic", 0)))
		emote_pity_legendary = maxi(0, int(eg.get("emote_pity_legendary", 0)))
		emote_total_pulls = maxi(0, int(eg.get("emote_total_pulls", 0)))
		emote_pull_history.clear()
		var raw_hist: Variant = eg.get("emote_pull_history", [])
		if typeof(raw_hist) == TYPE_ARRAY:
			for h_entry in (raw_hist as Array):
				if typeof(h_entry) == TYPE_DICTIONARY:
					emote_pull_history.append((h_entry as Dictionary).duplicate(true))
					if emote_pull_history.size() >= EMOTE_HISTORY_LIMIT:
						break
	else:
		_reset_emote_gacha_state()

# ==============================================================================
# CURRENCIES & LEVEL / XP
# ==============================================================================

func get_currencies() -> Dictionary:
	return {
		"gold": gold,
		"enhance_stones": enhance_stones,
		"boss_cores": boss_cores,
		"crystals": crystals,
		"emote_coins": emote_coins,
		"emote_tokens": emote_tokens,
		"level": level,
		"xp": xp,
		"xp_needed": get_xp_for_next_level(level),
	}

func get_xp_for_next_level(lv: int = -1) -> int:
	var target_lv := level if lv < 1 else lv
	var d := target_lv - 1
	return 100 + d * 50 + d * d * 10

func get_player_rank_title(lv: int = -1) -> String:
	var target_lv := level if lv < 1 else lv
	if target_lv >= 25:
		return "패왕"
	if target_lv >= 15:
		return "마스터"
	if target_lv >= 10:
		return "에이스"
	if target_lv >= 5:
		return "파이터"
	return "루키"

func add_currencies(deltas: Dictionary, auto_save: bool = true) -> Dictionary:
	gold = maxi(0, gold + int(deltas.get("gold", 0)))
	enhance_stones = maxi(0, enhance_stones + int(deltas.get("enhance_stones", 0)))
	boss_cores = maxi(0, boss_cores + int(deltas.get("boss_cores", 0)))
	crystals = maxi(0, crystals + int(deltas.get("crystals", 0)))
	emote_coins = maxi(0, emote_coins + int(deltas.get("emote_coins", 0)))
	emote_tokens = maxi(0, emote_tokens + int(deltas.get("emote_tokens", 0)))
	if auto_save:
		save_profile(_save_path)
	var snap := get_currencies()
	currencies_changed.emit(snap)
	return snap

func can_afford(cost: Dictionary) -> bool:
	return (
		gold >= int(cost.get("gold", 0))
		and enhance_stones >= int(cost.get("enhance_stones", 0))
		and boss_cores >= int(cost.get("boss_cores", 0))
		and crystals >= int(cost.get("crystals", 0))
		and emote_coins >= int(cost.get("emote_coins", 0))
		and emote_tokens >= int(cost.get("emote_tokens", 0))
	)

func spend_currencies(cost: Dictionary, auto_save: bool = true) -> bool:
	if not can_afford(cost):
		return false
	gold -= maxi(0, int(cost.get("gold", 0)))
	enhance_stones -= maxi(0, int(cost.get("enhance_stones", 0)))
	boss_cores -= maxi(0, int(cost.get("boss_cores", 0)))
	crystals -= maxi(0, int(cost.get("crystals", 0)))
	emote_coins -= maxi(0, int(cost.get("emote_coins", 0)))
	emote_tokens -= maxi(0, int(cost.get("emote_tokens", 0)))
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	return true

func add_xp(amount: int, auto_save: bool = true) -> Dictionary:
	var gained := maxi(0, amount)
	var old_lv := level
	var bonus_gold := 0
	var bonus_crystals := 0

	xp += gained
	while xp >= get_xp_for_next_level(level):
		xp -= get_xp_for_next_level(level)
		level += 1
		bonus_gold += 100
		bonus_crystals += 10
		if level % 5 == 0:
			bonus_crystals += 30

	var levels_gained := level - old_lv
	if levels_gained > 0:
		gold += bonus_gold
		crystals += bonus_crystals
		leveled_up.emit(old_lv, level)
		currencies_changed.emit(get_currencies())

	if auto_save:
		save_profile(_save_path)

	return {
		"leveled_up": levels_gained > 0,
		"old_level": old_lv,
		"new_level": level,
		"levels_gained": levels_gained,
		"xp": xp,
		"xp_needed": get_xp_for_next_level(level),
		"bonus_gold": bonus_gold,
		"bonus_crystals": bonus_crystals,
	}

# ==============================================================================
# ACCESSORY ENHANCEMENT (+0 -> +10, NO BREAK, 100% PITY GUARANTEE)
# ==============================================================================

func get_enhance_level(acc_id: Variant) -> int:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return 0
	var st: Dictionary = accessories.get(str(idx), {})
	return clampi(int(st.get("level", 0)), 0, MAX_ENHANCE_LEVEL)

func get_enhance_pity(acc_id: Variant) -> float:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return 0.0
	var st: Dictionary = accessories.get(str(idx), {})
	return clampf(float(st.get("pity", 0.0)), 0.0, 100.0)

func get_aura_tier(acc_id: Variant) -> int:
	return get_aura_tier_for_level(get_enhance_level(acc_id))

static func get_aura_tier_for_level(enhance_lv: int) -> int:
	if enhance_lv >= 10:
		return 3
	if enhance_lv >= 7:
		return 2
	if enhance_lv >= 5:
		return 1
	return 0

func get_next_enhance_info(acc_id: Variant) -> Dictionary:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return {"valid": false, "is_max": false}
	var lv := get_enhance_level(idx)
	var pity := get_enhance_pity(idx)
	if lv >= MAX_ENHANCE_LEVEL:
		return {
			"valid": true,
			"acc_id": idx,
			"current_level": lv,
			"next_level": lv,
			"is_max": true,
			"pity": pity,
			"pity_guaranteed": false,
			"base_rate": 0.0,
			"effective_rate": 0.0,
			"pity_gain_on_fail": 0.0,
			"cost": {"gold": 0, "enhance_stones": 0, "boss_cores": 0},
			"can_afford": false,
			"aura_tier": get_aura_tier_for_level(lv),
			"next_aura_tier": get_aura_tier_for_level(lv),
		}
	var row: Dictionary = ENHANCE_TABLE[lv]
	var cost := {
		"gold": int(row["gold"]),
		"enhance_stones": int(row["enhance_stones"]),
		"boss_cores": int(row["boss_cores"]),
	}
	var guaranteed := pity >= 100.0
	var base_rate := float(row["rate"])
	return {
		"valid": true,
		"acc_id": idx,
		"current_level": lv,
		"next_level": lv + 1,
		"is_max": false,
		"pity": pity,
		"pity_guaranteed": guaranteed,
		"base_rate": base_rate,
		"effective_rate": 100.0 if guaranteed else base_rate,
		"pity_gain_on_fail": float(row["pity_gain"]),
		"cost": cost,
		"can_afford": can_afford(cost),
		"aura_tier": get_aura_tier_for_level(lv),
		"next_aura_tier": get_aura_tier_for_level(lv + 1),
	}

## Attempts to enhance an accessory (+0 -> +10).
## Never destroys or downgrades equipment; failures accumulate pity toward 100% guaranteed success.
## Optional `forced_roll` (0.0..100.0) enables deterministic unit testing.
func try_enhance_accessory(acc_id: Variant, forced_roll: float = -1.0, auto_save: bool = true) -> Dictionary:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return {
			"ok": false,
			"success": false,
			"reason": "invalid_accessory",
			"acc_id": -1,
			"old_level": 0,
			"new_level": 0,
			"old_pity": 0.0,
			"new_pity": 0.0,
			"pity_guaranteed": false,
			"base_rate": 0.0,
			"effective_rate": 0.0,
			"cost": {"gold": 0, "enhance_stones": 0, "boss_cores": 0},
			"aura_tier": 0,
			"milestone_unlocked": false,
		}

	var key := str(idx)
	var st: Dictionary = accessories.get(key, _make_default_acc_state())
	var old_lv := clampi(int(st.get("level", 0)), 0, MAX_ENHANCE_LEVEL)
	var old_pity := clampf(float(st.get("pity", 0.0)), 0.0, 100.0)

	if old_lv >= MAX_ENHANCE_LEVEL:
		return {
			"ok": false,
			"success": false,
			"reason": "max_level",
			"acc_id": idx,
			"old_level": old_lv,
			"new_level": old_lv,
			"old_pity": old_pity,
			"new_pity": old_pity,
			"pity_guaranteed": false,
			"base_rate": 0.0,
			"effective_rate": 0.0,
			"cost": {"gold": 0, "enhance_stones": 0, "boss_cores": 0},
			"aura_tier": get_aura_tier_for_level(old_lv),
			"milestone_unlocked": false,
		}

	var row: Dictionary = ENHANCE_TABLE[old_lv]
	var cost := {
		"gold": int(row["gold"]),
		"enhance_stones": int(row["enhance_stones"]),
		"boss_cores": int(row["boss_cores"]),
	}

	var lack_reason := _get_afford_fail_reason(cost)
	if lack_reason != "":
		return {
			"ok": false,
			"success": false,
			"reason": lack_reason,
			"acc_id": idx,
			"old_level": old_lv,
			"new_level": old_lv,
			"old_pity": old_pity,
			"new_pity": old_pity,
			"pity_guaranteed": old_pity >= 100.0,
			"base_rate": float(row["rate"]),
			"effective_rate": 100.0 if old_pity >= 100.0 else float(row["rate"]),
			"cost": cost,
			"aura_tier": get_aura_tier_for_level(old_lv),
			"milestone_unlocked": false,
		}

	# Deduct enhancement cost
	gold -= int(cost["gold"])
	enhance_stones -= int(cost["enhance_stones"])
	boss_cores -= int(cost["boss_cores"])
	st["attempts"] = int(st.get("attempts", 0)) + 1

	var base_rate := float(row["rate"])
	var pity_guaranteed := old_pity >= 100.0
	var effective_rate := 100.0 if pity_guaranteed else base_rate

	var succeeded := false
	if pity_guaranteed or effective_rate >= 100.0:
		succeeded = true
	else:
		var roll := clampf(forced_roll, 0.0, 99.9999) if forced_roll >= 0.0 else _rng.randf_range(0.0, 100.0)
		succeeded = roll < effective_rate

	var new_lv := old_lv
	var new_pity := old_pity
	var reason := ""
	var milestone_unlocked := false

	if succeeded:
		new_lv = old_lv + 1
		new_pity = 0.0
		st["level"] = new_lv
		st["pity"] = new_pity
		reason = "pity_guaranteed_success" if pity_guaranteed else "success"
		milestone_unlocked = new_lv in [5, 7, 10]
	else:
		st["fails"] = int(st.get("fails", 0)) + 1
		new_pity = minf(100.0, old_pity + float(row["pity_gain"]))
		st["pity"] = new_pity
		reason = "failed_pity_added"

	accessories[key] = st

	# Auto-track daily enhancement mission & milestone achievements
	record_mission_progress("enhance_attempt", 1, false, false)
	if new_lv >= 5:
		record_mission_progress("reach_enhance_5", 1, true, false)
	if new_lv >= 10:
		record_mission_progress("reach_enhance_10", 1, true, false)

	if auto_save:
		save_profile(_save_path)

	var res := {
		"ok": true,
		"success": succeeded,
		"reason": reason,
		"acc_id": idx,
		"old_level": old_lv,
		"new_level": new_lv,
		"old_pity": old_pity,
		"new_pity": new_pity,
		"pity_guaranteed": pity_guaranteed,
		"base_rate": base_rate,
		"effective_rate": effective_rate,
		"cost": cost,
		"aura_tier": get_aura_tier_for_level(new_lv),
		"milestone_unlocked": milestone_unlocked,
	}
	currencies_changed.emit(get_currencies())
	accessory_enhanced.emit(idx, res)
	return res

# ==============================================================================
# PVE STAT BONUS vs PVP FAIR PLAY SEPARATION
# ==============================================================================

## Returns PVE combat stat multipliers & unlocked milestone passives for `acc_id`.
func get_pve_stat_bonus(acc_id: Variant) -> Dictionary:
	var lv := get_enhance_level(acc_id)
	var hp_m := float(PVE_HP_MULT[lv])
	var mp_m := float(PVE_MP_MULT[lv])
	var aura := get_aura_tier_for_level(lv)
	return {
		"acc_id": _normalize_acc_id(acc_id),
		"level": lv,
		"raw_level": lv,
		"atk_mult": float(PVE_ATK_MULT[lv]),
		"def_mult": float(PVE_DEF_MULT[lv]),
		"incoming_damage_mult": float(PVE_INCOMING_DMG_MULT[lv]),
		"hp_mult": hp_m,
		"mp_mult": mp_m,
		"hp_bonus": snappedf((hp_m - 1.0) * 100.0, 0.1),
		"mp_bonus": snappedf((mp_m - 1.0) * 100.0, 0.1),
		"aura_tier": aura,
		"visual_aura_tier": aura,
		"passives": _get_passives_for_level(lv),
		"fair_play_neutralized": false,
		"applied": true,
	}

## Returns mode-aware stat multipliers.
## PVE modes apply 100% enhancement bonuses; standard PVP enforces Fair Play (1.0x)
## unless `custom_pvp_enhance_enabled` is explicitly toggled ON in a custom room.
func get_match_stat_bonus(acc_id: Variant, mode: Variant, custom_pvp_enhance_enabled: bool = false) -> Dictionary:
	var mode_key := _normalize_mode(mode)
	var is_pve := is_pve_mode(mode_key)
	var is_pvp := is_pvp_mode(mode_key)

	if is_pve or (is_pvp and custom_pvp_enhance_enabled) or (mode_key == "hq_training" and custom_pvp_enhance_enabled):
		return get_pve_stat_bonus(acc_id)

	var idx := _normalize_acc_id(acc_id)
	var raw_lv := get_enhance_level(idx)
	var visual_aura := get_aura_tier_for_level(raw_lv) if bool(equipped_cosmetics.get("aura_visible_in_pvp", true)) else 0
	return {
		"acc_id": idx,
		"level": 0,
		"raw_level": raw_lv,
		"atk_mult": 1.0,
		"def_mult": 1.0,
		"incoming_damage_mult": 1.0,
		"hp_mult": 1.0,
		"mp_mult": 1.0,
		"hp_bonus": 0.0,
		"mp_bonus": 0.0,
		"aura_tier": 0,
		"visual_aura_tier": visual_aura,
		"passives": [],
		"fair_play_neutralized": true,
		"applied": false,
	}

static func get_pve_passive_info(tier: int) -> Dictionary:
	match tier:
		1:
			return {
				"id": "aether_resonance",
				"name": "에테르 공명 (+5)",
				"desc": "PVE 시작 MP +15%, 가드 반격 MP 소모 -20%",
				"start_mp_bonus_pct": 15.0,
				"counter_mp_discount_pct": 20.0,
			}
		2:
			return {
				"id": "overdrive_surge",
				"name": "패왕 폭풍 (+7)",
				"desc": "PVE 각성 게이지 획득 +20%, 보스 브레이크 피해 +12%",
				"awakening_gain_mult": 1.20,
				"boss_break_dmg_mult": 1.12,
			}
		3:
			return {
				"id": "transcendent_crown",
				"name": "신화 초월 (+10)",
				"desc": "PVE HP 30% 이하 위기 시 1회 슈아+MP 풀충전(쿨 45초), 처치 시 HP 8% 흡수",
				"crisis_shield_cd": 45.0,
				"ko_lifesteal_pct": 8.0,
			}
	return {}

func _get_passives_for_level(lv: int) -> Array[String]:
	var res: Array[String] = []
	if lv >= 5:
		res.append("aether_resonance")
	if lv >= 7:
		res.append("overdrive_surge")
	if lv >= 10:
		res.append("transcendent_crown")
	return res

# ==============================================================================
# MATCH REWARDS & RECORDS (PVE Challenge / Tower / Raid + Fair PVP)
# ==============================================================================

func grant_match_reward(
	mode: Variant,
	rank: String = "B",
	floor_reached: int = 1,
	won: bool = true,
	auto_save: bool = true,
	chapter_id: String = ""
) -> Dictionary:
	var mode_key := _normalize_mode(mode)
	var clean_rank := rank.strip_edges().to_upper()
	if not RANK_MULTIPLIER.has(clean_rank):
		clean_rank = "B"
	var rank_mult := float(RANK_MULTIPLIER[clean_rank])
	var floor_clamped := maxi(0, floor_reached)

	var reward_gold := 0
	var reward_stones := 0
	var reward_cores := 0
	var reward_crystals := 0
	var reward_emote_coins := 0
	var reward_xp := 0
	var first_clear_crystals := 0
	var first_clear_cores := 0
	var new_record := false

	if mode_key == "hq_training":
		return {
			"ok": true,
			"mode": mode_key,
			"rank": clean_rank,
			"floor_reached": floor_clamped,
			"won": won,
			"rewards": {"gold": 0, "enhance_stones": 0, "boss_cores": 0, "crystals": 0, "emote_coins": 0, "xp": 0},
			"level_up": add_xp(0, false),
			"new_record": false,
			"best_tower_floor": best_tower_floor,
			"chapter_record": {},
		}

	elif mode_key == "challenge" or mode_key == "time_attack":
		var waves := maxi(1, floor_clamped)
		if won:
			reward_gold = roundi((180.0 + float(waves) * 90.0) * rank_mult)
			reward_stones = roundi((3.0 + float(waves) * 2.0) * rank_mult)
			reward_cores = 2 if clean_rank == "S" else 1
			reward_emote_coins = EMOTE_REWARD_PVE_CLEAR
			reward_xp = roundi((120.0 + float(waves) * 60.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi((70.0 + float(waves) * 45.0) * rank_mult)
			reward_stones = maxi(1, roundi(float(waves) * 1.0 * rank_mult))
			reward_cores = 0
			reward_emote_coins = EMOTE_REWARD_PVE_PLAY
			reward_xp = roundi((50.0 + float(waves) * 25.0) * rank_mult)

	elif mode_key == "tower":
		var cleared_floor := floor_clamped if won else maxi(0, floor_clamped - 1)
		if won:
			var f_eff := maxi(1, cleared_floor)
			var milestone_stone_bonus := int(f_eff / 5) * 3
			reward_gold = roundi((120.0 + float(f_eff) * 45.0) * rank_mult)
			reward_stones = roundi(float(2 + f_eff) * rank_mult) + milestone_stone_bonus
			reward_cores = int(f_eff / 5) + (1 if (clean_rank == "S" and f_eff >= 5) else 0)
			reward_emote_coins = EMOTE_REWARD_PVE_CLEAR
			reward_xp = roundi((90.0 + float(f_eff) * 30.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi((50.0 + float(cleared_floor) * 25.0) * rank_mult)
			reward_stones = maxi(1, roundi((1.0 + float(cleared_floor) * 0.5) * rank_mult))
			reward_cores = int(cleared_floor / 5)
			reward_emote_coins = EMOTE_REWARD_PVE_PLAY
			reward_xp = roundi((40.0 + float(cleared_floor) * 16.0) * rank_mult)

		var prev_best := best_tower_floor
		if cleared_floor > best_tower_floor:
			best_tower_floor = cleared_floor
			new_record = true
		best_tower_reached = maxi(best_tower_reached, floor_clamped)

		# First-time 5-floor milestone crystal & boss core drops
		var m := 5
		while m <= best_tower_floor:
			if prev_best < m and not tower_milestones_claimed.has(m):
				tower_milestones_claimed.append(m)
				first_clear_crystals += 25
				first_clear_cores += 1
			m += 5
		reward_crystals += first_clear_crystals
		reward_cores += first_clear_cores

	elif mode_key == "raid":
		var tier := maxi(1, floor_clamped)
		if won:
			reward_gold = roundi((260.0 + float(tier) * 120.0) * rank_mult)
			reward_stones = roundi((5.0 + float(tier) * 3.0) * rank_mult)
			reward_cores = 2 + int(tier / 2) + (1 if clean_rank == "S" else 0)
			reward_emote_coins = EMOTE_REWARD_PVE_CLEAR
			reward_xp = roundi((180.0 + float(tier) * 80.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi((110.0 + float(tier) * 55.0) * rank_mult)
			reward_stones = maxi(2, roundi(float(tier) * 1.5 * rank_mult))
			reward_cores = 1 if tier >= 2 else 0
			reward_emote_coins = EMOTE_REWARD_PVE_PLAY
			reward_xp = roundi((80.0 + float(tier) * 35.0) * rank_mult)

	elif mode_key == "pve":
		var stage_n := maxi(1, floor_clamped)
		if won:
			reward_gold = roundi((150.0 + float(stage_n) * 60.0) * rank_mult)
			reward_stones = roundi((3.0 + float(stage_n) * 2.0) * rank_mult)
			reward_cores = 1 if stage_n >= 3 else 0
			reward_emote_coins = EMOTE_REWARD_PVE_CLEAR
			reward_xp = roundi((100.0 + float(stage_n) * 40.0) * rank_mult)
			pve_clears += 1
		else:
			reward_gold = roundi(70.0 * rank_mult)
			reward_stones = 1
			reward_emote_coins = EMOTE_REWARD_PVE_PLAY
			reward_xp = roundi(45.0 * rank_mult)

	else:
		# Fair Play PVP modes (duel_1v1, ffa_4p, team_2v2, pvp)
		pvp_matches += 1
		if won:
			pvp_wins += 1
			var multi_bonus := 40.0 if mode_key in ["ffa_4p", "team_2v2"] else 0.0
			reward_gold = roundi((160.0 + multi_bonus) * rank_mult)
			reward_stones = 3 if clean_rank == "S" else 2
			reward_cores = 0
			reward_emote_coins = EMOTE_REWARD_PVP_WIN
			reward_xp = roundi(110.0 * rank_mult)
		else:
			reward_gold = 75
			reward_stones = 1
			reward_cores = 0
			reward_emote_coins = EMOTE_REWARD_PVP_PLAY
			reward_xp = 50

	# Update chapter / mode clear record for PVE chapters & raids
	var chapter_rec := {}
	if is_pve_mode(mode_key) and mode_key != "tower":
		var ch_key := chapter_id if chapter_id != "" else mode_key
		if not chapter_clears.has(ch_key):
			chapter_clears[ch_key] = {
				"clears": 0,
				"attempts": 0,
				"best_rank": "C",
				"best_floor": 0,
			}
		var rec: Dictionary = chapter_clears[ch_key]
		rec["attempts"] = int(rec.get("attempts", 0)) + 1
		if won:
			if int(rec.get("clears", 0)) == 0:
				new_record = true
			rec["clears"] = int(rec.get("clears", 0)) + 1
			var old_rank := str(rec.get("best_rank", "C"))
			if int(RANK_PRIORITY.get(clean_rank, 1)) > int(RANK_PRIORITY.get(old_rank, 0)):
				rec["best_rank"] = clean_rank
				new_record = true
			if floor_clamped > int(rec.get("best_floor", 0)):
				rec["best_floor"] = floor_clamped
				new_record = true
		chapter_clears[ch_key] = rec
		chapter_rec = rec.duplicate(true)

	# Grant currencies & XP
	gold += reward_gold
	enhance_stones += reward_stones
	boss_cores += reward_cores
	crystals += reward_crystals
	emote_coins += reward_emote_coins
	var lv_info := add_xp(reward_xp, false)

	# Update matching daily missions, weekly challenges & achievements
	var unlocked_parts: Array[String] = []
	if is_pve_mode(mode_key):
		if won:
			record_mission_progress("pve_clear", 1, false, false)
			record_mission_progress("any_match_clear", 1, false, false)
		if mode_key == "tower":
			var cleared_f := floor_clamped if won else maxi(0, floor_clamped - 1)
			if cleared_f > 0:
				record_mission_progress("boss_or_tower", cleared_f, false, false)
			record_mission_progress("tower_floor", best_tower_floor, true, false)
		elif won and (mode_key == "challenge" or mode_key == "raid" or mode_key == "time_attack"):
			record_mission_progress("boss_or_tower", 1, false, false)
			record_mission_progress("raid_or_boss_clear", 1, false, false)
		unlocked_parts = _evaluate_pve_custom_part_milestones({
			"cleared": won,
			"mode_key": mode_key,
			"run_id": chapter_id,
			"rank": clean_rank,
			"best_tower_floor": best_tower_floor,
		})
	elif is_pvp_mode(mode_key):
		record_mission_progress("pvp_match", 1, false, false)
		if won:
			record_mission_progress("any_match_clear", 1, false, false)

	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())

	return {
		"ok": true,
		"mode": mode_key,
		"rank": clean_rank,
		"floor_reached": floor_clamped,
		"won": won,
		"rewards": {
			"gold": reward_gold,
			"enhance_stones": reward_stones,
			"boss_cores": reward_cores,
			"crystals": reward_crystals,
			"emote_coins": reward_emote_coins,
			"xp": reward_xp,
			"first_clear_crystals": first_clear_crystals,
			"first_clear_cores": first_clear_cores,
			"stagger_bonus_gold": 0,
			"stagger_bonus_stones": 0,
			"stagger_bonus_cores": 0,
			"stagger_reward_mult": 1.0,
		},
		"unlocked_custom_parts": unlocked_parts,
		"level_up": lv_info,
		"new_record": new_record,
		"best_tower_floor": best_tower_floor,
		"chapter_record": chapter_rec,
	}

## Bridge helper for Team 16: consumes PveManager.finish_run() / run_completed summary directly.
func grant_pve_run_reward(pve_summary: Dictionary, auto_save: bool = true) -> Dictionary:
	var raw_mode := int(pve_summary.get("mode", 0))
	var mode_str := "challenge"
	var progress_num := maxi(1, int(pve_summary.get("reached_wave", 1)))
	match raw_mode:
		0: # PveManager.PveMode.STORY_CHALLENGE
			mode_str = "challenge"
			progress_num = maxi(1, int(pve_summary.get("reached_wave", 1)))
		1: # PveManager.PveMode.BOSS_RAID
			mode_str = "raid"
			progress_num = maxi(1, int(pve_summary.get("reached_wave", 2)))
		2: # PveManager.PveMode.ENDLESS_TOWER
			mode_str = "tower"
			progress_num = maxi(1, int(pve_summary.get("reached_floor", 1)))
		3: # PveManager.PveMode.TIME_ATTACK
			mode_str = "time_attack"
			progress_num = maxi(1, int(pve_summary.get("reached_wave", 1)))

	var rank_res: Dictionary = pve_summary.get("rank_result", {})
	var rank_str := str(rank_res.get("rank", "B"))
	var won := bool(pve_summary.get("cleared", false))
	var run_id := str(pve_summary.get("run_id", ""))
	var res := grant_match_reward(mode_str, rank_str, progress_num, won, false, run_id)

	var boss_staggers := maxi(0, int(pve_summary.get("boss_stagger_count", 0)))
	var consec_staggers := maxi(0, int(pve_summary.get("consecutive_stagger_count", boss_staggers)))
	var triple_stag := bool(pve_summary.get("triple_stagger_achieved", boss_staggers >= 3 or consec_staggers >= 3))
	var interrupts := maxi(0, int(pve_summary.get("telegraph_interrupt_count", 0)))
	var stag_mult := maxf(1.0, float(pve_summary.get("stagger_reward_mult", 1.35 if (boss_staggers > 0 or interrupts > 0) else 1.0)))

	total_boss_staggers += boss_staggers
	total_counter_breaks += interrupts
	best_consecutive_staggers = maxi(best_consecutive_staggers, consec_staggers)

	if interrupts > 0:
		record_mission_progress("boss_telegraph_interrupt", interrupts, false, false)
	if triple_stag:
		record_mission_progress("triple_stagger_run", 1, false, false)

	if won and (boss_staggers > 0 or interrupts > 0):
		var rw: Dictionary = res["rewards"]
		var bonus_gold := roundi(float(rw["gold"]) * maxf(0.0, stag_mult - 1.0)) + interrupts * 45 + (150 if triple_stag else 0)
		var bonus_stones := mini(5, boss_staggers + interrupts) + (2 if triple_stag else 0)
		var bonus_cores := 1 if (triple_stag or interrupts >= 2) else 0
		gold += bonus_gold
		enhance_stones += bonus_stones
		boss_cores += bonus_cores
		rw["gold"] = int(rw["gold"]) + bonus_gold
		rw["enhance_stones"] = int(rw["enhance_stones"]) + bonus_stones
		rw["boss_cores"] = int(rw["boss_cores"]) + bonus_cores
		rw["stagger_bonus_gold"] = bonus_gold
		rw["stagger_bonus_stones"] = bonus_stones
		rw["stagger_bonus_cores"] = bonus_cores
		rw["stagger_reward_mult"] = snappedf(stag_mult, 0.01)
		res["rewards"] = rw
		currencies_changed.emit(get_currencies())

	var feat_parts := _evaluate_pve_custom_part_milestones({
		"cleared": won,
		"mode_key": mode_str,
		"run_id": run_id,
		"rank": rank_str,
		"best_tower_floor": best_tower_floor,
		"boss_id": str(pve_summary.get("boss_id", "")),
		"boss_defeated": bool(pve_summary.get("boss_defeated", false)),
		"telegraph_interrupt_count": interrupts,
		"triple_stagger_achieved": triple_stag,
	})
	var combined_parts: Array[String] = []
	for p_id in (res.get("unlocked_custom_parts", []) as Array):
		var ps := str(p_id)
		if ps != "" and not combined_parts.has(ps):
			combined_parts.append(ps)
	for f_id in feat_parts:
		if f_id != "" and not combined_parts.has(f_id):
			combined_parts.append(f_id)
	res["unlocked_custom_parts"] = combined_parts

	if auto_save:
		save_profile(_save_path)
	return res

# ==============================================================================
# DAILY MISSIONS, WEEKLY CHALLENGES & ACHIEVEMENTS
# ==============================================================================

func refresh_daily_missions_if_needed(auto_save: bool = true) -> bool:
	var today := _get_today_date()
	var changed := false
	if daily_date != today:
		daily_date = today
		_reset_daily_missions()
		changed = true
	if refresh_weekly_missions_if_needed(false):
		changed = true
	if changed and auto_save:
		save_profile(_save_path)
	return changed

func refresh_weekly_missions_if_needed(auto_save: bool = true) -> bool:
	var wk := _get_current_week_key()
	if weekly_key != wk:
		weekly_key = wk
		_reset_weekly_missions()
		weekly_missions_refreshed.emit(wk)
		if auto_save:
			save_profile(_save_path)
		return true
	return false

func get_daily_missions() -> Array[Dictionary]:
	refresh_daily_missions_if_needed(false)
	return _format_mission_entries(DAILY_MISSION_TEMPLATES, daily_missions, "daily")

func get_daily_bonus_missions() -> Array[Dictionary]:
	refresh_daily_missions_if_needed(false)
	return _format_mission_entries(DAILY_BONUS_MISSION_TEMPLATES, daily_bonus_missions, "daily_bonus")

func get_weekly_missions() -> Array[Dictionary]:
	refresh_weekly_missions_if_needed(false)
	return _format_mission_entries(WEEKLY_MISSION_TEMPLATES, weekly_missions, "weekly")

func get_achievements() -> Array[Dictionary]:
	return _format_mission_entries(ACHIEVEMENT_TEMPLATES, achievements, "achievement")

## Advances daily, tactical bonus, weekly missions and achievements matching `id` or `event_key`.
func record_mission_progress(
	event_or_mission_id: String,
	amount: int = 1,
	set_as_max: bool = false,
	auto_save: bool = true
) -> Array[String]:
	refresh_daily_missions_if_needed(false)
	if amount <= 0:
		return []

	var updated_ids: Array[String] = []
	var groups := [
		{"templates": DAILY_MISSION_TEMPLATES, "store": daily_missions},
		{"templates": DAILY_BONUS_MISSION_TEMPLATES, "store": daily_bonus_missions},
		{"templates": WEEKLY_MISSION_TEMPLATES, "store": weekly_missions},
		{"templates": ACHIEVEMENT_TEMPLATES, "store": achievements},
	]
	for grp in groups:
		var tpls: Array = grp["templates"]
		var store: Dictionary = grp["store"]
		for tpl in tpls:
			var mid := str(tpl["id"])
			if mid == event_or_mission_id or str(tpl["event_key"]) == event_or_mission_id:
				if _apply_progress_to_entry(store, mid, int(tpl["target"]), amount, set_as_max):
					updated_ids.append(mid)

	if auto_save and not updated_ids.is_empty():
		save_profile(_save_path)
	return updated_ids

func claim_mission(mission_id: String, auto_save: bool = true) -> Dictionary:
	refresh_daily_missions_if_needed(false)

	var tpl := _find_mission_template(DAILY_MISSION_TEMPLATES, mission_id)
	var store := daily_missions
	var kind := "daily"
	if tpl.is_empty():
		tpl = _find_mission_template(DAILY_BONUS_MISSION_TEMPLATES, mission_id)
		store = daily_bonus_missions
		kind = "daily_bonus"
	if tpl.is_empty():
		tpl = _find_mission_template(WEEKLY_MISSION_TEMPLATES, mission_id)
		store = weekly_missions
		kind = "weekly"
	if tpl.is_empty():
		tpl = _find_mission_template(ACHIEVEMENT_TEMPLATES, mission_id)
		store = achievements
		kind = "achievement"

	if tpl.is_empty():
		return {"ok": false, "reason": "not_found", "id": mission_id, "rewards": {}}

	var st: Dictionary = store.get(mission_id, {"progress": 0, "claimed": false})
	var target := int(tpl["target"])
	var prog := int(st.get("progress", 0))
	var claimed := bool(st.get("claimed", false))

	if claimed:
		return {"ok": false, "reason": "already_claimed", "id": mission_id, "kind": kind, "rewards": {}}
	if prog < target:
		return {"ok": false, "reason": "not_completed", "id": mission_id, "kind": kind, "progress": prog, "target": target, "rewards": {}}

	st["claimed"] = true
	store[mission_id] = st

	var rw: Dictionary = (tpl["rewards"] as Dictionary).duplicate(true)
	gold += int(rw.get("gold", 0))
	enhance_stones += int(rw.get("enhance_stones", 0))
	boss_cores += int(rw.get("boss_cores", 0))
	crystals += int(rw.get("crystals", 0))
	var lv_info := add_xp(int(rw.get("xp", 0)), false)

	if auto_save:
		save_profile(_save_path)

	currencies_changed.emit(get_currencies())
	mission_claimed.emit(mission_id, rw)
	return {
		"ok": true,
		"reason": "claimed",
		"id": mission_id,
		"kind": kind,
		"rewards": rw,
		"level_up": lv_info,
	}

func claim_achievement(achievement_id: String, auto_save: bool = true) -> Dictionary:
	return claim_mission(achievement_id, auto_save)

# ==============================================================================
# HEALTHY BM: F2P 19-ACCESSORY UNLOCKS & COSMETIC SHOP (ZERO P2W)
# ==============================================================================

func get_accessory_unlock_cost(acc_id: Variant) -> int:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return 0
	if idx in [
		int(CharacterStyleData.AccessoryId.FLAME_GAUNTLET),
		int(CharacterStyleData.AccessoryId.CYBER_BLADE),
		int(CharacterStyleData.AccessoryId.GRAVITY_HAMMER),
		int(CharacterStyleData.AccessoryId.WIND_KATANA),
	]:
		return 0
	if idx in [
		int(CharacterStyleData.AccessoryId.OP_SHANKS),
		int(CharacterStyleData.AccessoryId.NARUTO_ITACHI),
		int(CharacterStyleData.AccessoryId.OP_KAIDO),
	]:
		return 2500
	if idx in [
		int(CharacterStyleData.AccessoryId.RUBBER_FIST),
		int(CharacterStyleData.AccessoryId.ADMIRAL_MAGMA),
		int(CharacterStyleData.AccessoryId.ADMIRAL_ICE),
		int(CharacterStyleData.AccessoryId.ADMIRAL_LIGHT),
		int(CharacterStyleData.AccessoryId.OP_LAW),
		int(CharacterStyleData.AccessoryId.NARUTO_PAIN),
		int(CharacterStyleData.AccessoryId.LOL_YASUO),
	]:
		return 1500
	return 800

func is_accessory_unlocked(acc_id: Variant) -> bool:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return false
	return unlocked_accessories.has(idx)

func unlock_accessory(acc_id: Variant, auto_save: bool = true) -> Dictionary:
	var idx := _normalize_acc_id(acc_id)
	if idx < 0:
		return {"ok": false, "reason": "invalid_accessory", "acc_id": -1}
	if unlocked_accessories.has(idx):
		return {"ok": false, "reason": "already_unlocked", "acc_id": idx, "cost_gold": 0}
	var cost_gm := get_accessory_unlock_cost(idx)
	if gold < cost_gm:
		return {"ok": false, "reason": "insufficient_gold", "acc_id": idx, "cost_gold": cost_gm}

	gold -= cost_gm
	unlocked_accessories.append(idx)
	record_mission_progress("unlock_accessory", unlocked_accessories.size(), true, false)
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	return {"ok": true, "reason": "unlocked", "acc_id": idx, "cost_gold": cost_gm}

func buy_cosmetic(
	cosmetic_id: String,
	crystal_cost: int,
	equip_slot: String = "",
	auto_equip: bool = false,
	auto_save: bool = true
) -> Dictionary:
	var clean_id := cosmetic_id.strip_edges()
	if clean_id == "":
		return {"ok": false, "reason": "invalid_cosmetic"}
	if cosmetics_owned.has(clean_id):
		return {"ok": false, "reason": "already_owned", "id": clean_id}
	var cost := maxi(0, crystal_cost)
	if crystals < cost:
		return {"ok": false, "reason": "insufficient_crystals", "id": clean_id, "cost": cost}

	crystals -= cost
	cosmetics_owned.append(clean_id)
	if auto_equip and equip_slot != "":
		equipped_cosmetics[equip_slot] = clean_id
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	return {"ok": true, "reason": "purchased", "id": clean_id, "cost": cost}

func equip_cosmetic(slot: String, cosmetic_id: String, auto_save: bool = true) -> bool:
	if slot == "" or not cosmetics_owned.has(cosmetic_id):
		return false
	equipped_cosmetics[slot] = cosmetic_id
	if auto_save:
		save_profile(_save_path)
	return true

# ==============================================================================
# MODULAR CUSTOM COSTUME / SKILL PARTS & PRESETS (ZERO P2W)
# ==============================================================================

static func get_custom_part_catalog() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in CUSTOM_PART_CATALOG:
		out.append((item as Dictionary).duplicate(true))
	return out

static func get_custom_part_info(part_id: String) -> Dictionary:
	var clean := part_id.strip_edges()
	for item in CUSTOM_PART_CATALOG:
		if str(item["id"]) == clean:
			return (item as Dictionary).duplicate(true)
	return {}

func is_custom_part_unlocked(part_id: String) -> bool:
	return unlocked_custom_parts.has(part_id.strip_edges())

func unlock_custom_part(part_id: String, source: String = "milestone", auto_save: bool = true) -> Dictionary:
	var clean_id := part_id.strip_edges()
	if clean_id == "":
		return {"ok": false, "reason": "invalid_part", "id": ""}
	if unlocked_custom_parts.has(clean_id):
		return {"ok": false, "reason": "already_unlocked", "id": clean_id}
	unlocked_custom_parts.append(clean_id)
	record_mission_progress("unlock_custom_part", unlocked_custom_parts.size(), true, false)
	if auto_save:
		save_profile(_save_path)
	custom_part_unlocked.emit(clean_id, source)
	return {"ok": true, "reason": "unlocked", "id": clean_id, "source": source}

func buy_custom_part(
	part_id: String,
	crystal_cost: int = -1,
	auto_equip: bool = false,
	auto_save: bool = true
) -> Dictionary:
	var clean_id := part_id.strip_edges()
	if clean_id == "":
		return {"ok": false, "reason": "invalid_part"}
	if unlocked_custom_parts.has(clean_id):
		return {"ok": false, "reason": "already_unlocked", "id": clean_id}
	var info := get_custom_part_info(clean_id)
	var final_cost := crystal_cost
	if final_cost < 0:
		if info.is_empty():
			return {"ok": false, "reason": "unknown_part", "id": clean_id}
		if str(info.get("source", "")) != "shop":
			return {"ok": false, "reason": "milestone_only_part", "id": clean_id}
		final_cost = int(info.get("crystal_cost", 0))
	final_cost = maxi(0, final_cost)
	if crystals < final_cost:
		return {"ok": false, "reason": "insufficient_crystals", "id": clean_id, "cost": final_cost}

	crystals -= final_cost
	unlocked_custom_parts.append(clean_id)
	record_mission_progress("unlock_custom_part", unlocked_custom_parts.size(), true, false)
	var slot := str(info.get("slot", ""))
	if auto_equip and slot != "":
		equipped_custom_parts[slot] = clean_id
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	custom_part_unlocked.emit(clean_id, "shop")
	return {"ok": true, "reason": "purchased", "id": clean_id, "cost": final_cost, "slot": slot}

func equip_custom_part(slot: String, part_id: String, auto_save: bool = true) -> Dictionary:
	var clean_slot := slot.strip_edges()
	var clean_id := part_id.strip_edges()
	if not (clean_slot in CUSTOM_PART_SLOTS):
		return {"ok": false, "reason": "invalid_slot", "slot": clean_slot}
	if not unlocked_custom_parts.has(clean_id):
		return {"ok": false, "reason": "part_not_unlocked", "id": clean_id}
	var info := get_custom_part_info(clean_id)
	if not info.is_empty() and str(info.get("slot", "")) != clean_slot:
		return {"ok": false, "reason": "slot_mismatch", "id": clean_id, "expected_slot": str(info.get("slot", ""))}
	equipped_custom_parts[clean_slot] = clean_id
	if auto_save:
		save_profile(_save_path)
	return {"ok": true, "reason": "equipped", "slot": clean_slot, "id": clean_id}

func save_custom_preset(
	slot_index: int,
	preset_name: String,
	base_mercenary_id: int = 0,
	parts_override: Dictionary = {},
	auto_save: bool = true
) -> Dictionary:
	if slot_index < 0 or slot_index >= preset_slot_count:
		return {"ok": false, "reason": "invalid_preset_slot", "slot": slot_index, "max_slots": preset_slot_count}

	var merged_parts := equipped_custom_parts.duplicate(true)
	for slot_k in CUSTOM_PART_SLOTS:
		if parts_override.has(slot_k):
			var pid := str(parts_override[slot_k]).strip_edges()
			if not unlocked_custom_parts.has(pid):
				return {"ok": false, "reason": "part_not_unlocked", "slot": slot_k, "id": pid}
			merged_parts[slot_k] = pid

	var clean_name := preset_name.strip_edges()
	if clean_name == "":
		clean_name = "커스텀 프리셋 #%d" % (slot_index + 1)
	var merc_id := clampi(base_mercenary_id, 0, ACCESSORY_COUNT - 1)
	var preset := {
		"slot": slot_index,
		"name": clean_name,
		"base_mercenary_id": merc_id,
		"parts": merged_parts,
		"updated_at": _get_today_date(),
	}

	var replaced := false
	for i in saved_custom_presets.size():
		if int((saved_custom_presets[i] as Dictionary).get("slot", -1)) == slot_index:
			saved_custom_presets[i] = preset
			replaced = true
			break
	if not replaced:
		saved_custom_presets.append(preset)
	saved_custom_presets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("slot", 0)) < int(b.get("slot", 0))
	)

	if auto_save:
		save_profile(_save_path)
	custom_preset_saved.emit(slot_index, preset.duplicate(true))
	return {"ok": true, "reason": "saved", "slot": slot_index, "preset": preset.duplicate(true)}

func get_custom_preset(slot_index: int) -> Dictionary:
	for entry in saved_custom_presets:
		if int((entry as Dictionary).get("slot", -1)) == slot_index:
			return (entry as Dictionary).duplicate(true)
	return {}

func get_all_custom_presets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in saved_custom_presets:
		out.append((entry as Dictionary).duplicate(true))
	return out

func apply_custom_preset(slot_index: int, auto_save: bool = true) -> Dictionary:
	var preset := get_custom_preset(slot_index)
	if preset.is_empty():
		return {"ok": false, "reason": "preset_not_found", "slot": slot_index}
	var parts: Dictionary = preset.get("parts", {})
	for slot_k in CUSTOM_PART_SLOTS:
		if parts.has(slot_k):
			var pid := str(parts[slot_k])
			if unlocked_custom_parts.has(pid):
				equipped_custom_parts[slot_k] = pid
	if auto_save:
		save_profile(_save_path)
	return {"ok": true, "reason": "applied", "slot": slot_index, "equipped_custom_parts": equipped_custom_parts.duplicate(true)}

func get_custom_parts_summary() -> Dictionary:
	return {
		"unlocked_custom_parts": unlocked_custom_parts.duplicate(),
		"equipped_custom_parts": equipped_custom_parts.duplicate(true),
		"saved_custom_presets": get_all_custom_presets(),
		"preset_slot_count": preset_slot_count,
		"catalog_count": CUSTOM_PART_CATALOG.size(),
		"p2w_stat_bonus": 0.0,
	}

func _evaluate_pve_custom_part_milestones(ctx: Dictionary) -> Array[String]:
	var newly_unlocked: Array[String] = []
	var cleared := bool(ctx.get("cleared", false))
	var run_id := str(ctx.get("run_id", "")).strip_edges().to_lower()
	var boss_id := str(ctx.get("boss_id", "")).strip_edges().to_lower()
	var rank_str := str(ctx.get("rank", "C")).strip_edges().to_upper()
	var tower_best := int(ctx.get("best_tower_floor", best_tower_floor))
	var interrupts := int(ctx.get("telegraph_interrupt_count", 0))
	var triple_stag := bool(ctx.get("triple_stagger_achieved", false))

	var candidates: Array[Dictionary] = []
	if cleared:
		if run_id.contains("ch1_pirate_raid") or boss_id == "boss_shanks":
			candidates.append({"part": "head_shanks_straw", "src": "pve_ch1_clear"})
			candidates.append({"part": "skill_vfx_haki_crimson", "src": "pve_ch1_clear"})
			if rank_str == "S":
				candidates.append({"part": "weapon_gryphon_crimson", "src": "pve_ch1_s_rank"})
		if run_id.contains("ch2_kaido_descent") or boss_id == "boss_kaido":
			candidates.append({"part": "head_kaido_horns", "src": "pve_ch2_clear"})
			candidates.append({"part": "body_oni_plate", "src": "pve_ch2_clear"})
			if rank_str == "S":
				candidates.append({"part": "back_dragon_wings", "src": "pve_ch2_s_rank"})
		if run_id.contains("ch3_akatsuki_susanoo") or boss_id == "boss_itachi_susanoo":
			candidates.append({"part": "body_akatsuki_cloak", "src": "pve_ch3_clear"})
			candidates.append({"part": "skill_vfx_amaterasu_ink", "src": "pve_ch3_clear"})
			if rank_str == "S":
				candidates.append({"part": "back_susanoo_ribs", "src": "pve_ch3_s_rank"})
		if run_id.contains("ch4_lol_rift") or boss_id == "boss_yasuo_nightbringer":
			candidates.append({"part": "head_yasuo_mask", "src": "pve_ch4_clear"})
			candidates.append({"part": "skill_vfx_rift_storm", "src": "pve_ch4_clear"})
			if rank_str == "S":
				candidates.append({"part": "body_nightbringer_armor", "src": "pve_ch4_s_rank"})
	if tower_best >= 10:
		candidates.append({"part": "head_tower_crown", "src": "tower_f10"})
	if interrupts >= 1:
		candidates.append({"part": "skill_vfx_counter_gold", "src": "pve_counter_break"})
	if triple_stag:
		candidates.append({"part": "back_stagger_halo", "src": "pve_triple_stagger"})

	for c in candidates:
		var pid := str(c["part"])
		var src := str(c["src"])
		var claim_key := "%s:%s" % [src, pid]
		if not custom_milestone_claims.has(claim_key):
			custom_milestone_claims.append(claim_key)
		var ures := unlock_custom_part(pid, src, false)
		if bool(ures.get("ok", false)):
			newly_unlocked.append(pid)
	return newly_unlocked

func _retro_sync_custom_milestones() -> void:
	for ch_key in chapter_clears.keys():
		var rec: Dictionary = chapter_clears[ch_key]
		if int(rec.get("clears", 0)) > 0:
			_evaluate_pve_custom_part_milestones({
				"cleared": true,
				"run_id": str(ch_key),
				"rank": str(rec.get("best_rank", "C")),
				"best_tower_floor": best_tower_floor,
			})
	if best_tower_floor >= 10:
		_evaluate_pve_custom_part_milestones({"cleared": false, "best_tower_floor": best_tower_floor})

func _sanitize_custom_preset(raw: Dictionary) -> Dictionary:
	var slot_idx := int(raw.get("slot", -1))
	if slot_idx < 0 or slot_idx >= preset_slot_count:
		return {}
	var sanitized_parts := equipped_custom_parts.duplicate(true)
	var raw_parts: Variant = raw.get("parts", {})
	if typeof(raw_parts) == TYPE_DICTIONARY:
		for slot_k in CUSTOM_PART_SLOTS:
			if (raw_parts as Dictionary).has(slot_k):
				var pid := str(raw_parts[slot_k]).strip_edges()
				if pid != "" and unlocked_custom_parts.has(pid):
					sanitized_parts[slot_k] = pid
	return {
		"slot": slot_idx,
		"name": str(raw.get("name", "커스텀 프리셋 #%d" % (slot_idx + 1))),
		"base_mercenary_id": clampi(int(raw.get("base_mercenary_id", 0)), 0, ACCESSORY_COUNT - 1),
		"parts": sanitized_parts,
		"updated_at": str(raw.get("updated_at", _get_today_date())),
	}

# ==============================================================================
# MODE HELPERS & INTERNAL UTILITIES
# ==============================================================================

static func is_pve_mode(mode: Variant) -> bool:
	return _normalize_mode(mode) in ["challenge", "tower", "raid", "pve", "time_attack"]

static func is_pvp_mode(mode: Variant) -> bool:
	return _normalize_mode(mode) in ["duel_1v1", "ffa_4p", "team_2v2", "pvp"]

static func _normalize_mode(mode: Variant) -> String:
	var t := typeof(mode)
	if t == TYPE_INT or t == TYPE_FLOAT:
		match int(mode):
			0:
				return "hq_training"
			1:
				return "duel_1v1"
			2:
				return "ffa_4p"
			3:
				return "team_2v2"
			4:
				return "challenge"
			5:
				return "tower"
			6:
				return "raid"
			_:
				return "pvp"

	var s := str(mode).strip_edges().to_lower()
	match s:
		"hq_training", "training", "hq", "practice":
			return "hq_training"
		"duel_1v1", "duel", "1v1":
			return "duel_1v1"
		"ffa_4p", "ffa", "4p":
			return "ffa_4p"
		"team_2v2", "team", "2v2":
			return "team_2v2"
		"pvp", "ranked", "arena":
			return "pvp"
		"challenge", "pve_challenge", "boss_rush", "story_challenge":
			return "challenge"
		"time_attack":
			return "time_attack"
		"tower", "infinite_tower", "endless_tower":
			return "tower"
		"raid", "boss_raid", "coop_raid":
			return "raid"
		"pve", "story":
			return "pve"
		_:
			return "pvp"

static func _normalize_acc_id(acc_id: Variant) -> int:
	var t := typeof(acc_id)
	if t == TYPE_INT or t == TYPE_FLOAT:
		var idx := int(acc_id)
		return idx if (idx >= 0 and idx < ACCESSORY_COUNT) else -1
	if t == TYPE_STRING:
		var s := str(acc_id).strip_edges()
		if s.is_valid_int():
			var iv := s.to_int()
			return iv if (iv >= 0 and iv < ACCESSORY_COUNT) else -1
		var upper := s.to_upper()
		var enum_keys := CharacterStyleData.AccessoryId.keys()
		for k in enum_keys:
			if str(k) == upper:
				return int(CharacterStyleData.AccessoryId[k])
	return -1

func _make_default_acc_state() -> Dictionary:
	return {
		"level": 0,
		"pity": 0.0,
		"attempts": 0,
		"fails": 0,
	}

func _get_afford_fail_reason(cost: Dictionary) -> String:
	if gold < int(cost.get("gold", 0)):
		return "insufficient_gold"
	if enhance_stones < int(cost.get("enhance_stones", 0)):
		return "insufficient_stones"
	if boss_cores < int(cost.get("boss_cores", 0)):
		return "insufficient_cores"
	if crystals < int(cost.get("crystals", 0)):
		return "insufficient_crystals"
	if emote_coins < int(cost.get("emote_coins", 0)):
		return "insufficient_emote_coins"
	if emote_tokens < int(cost.get("emote_tokens", 0)):
		return "insufficient_emote_tokens"
	return ""

func _get_today_date() -> String:
	return Time.get_date_string_from_system()

func _get_current_week_key() -> String:
	var unix_days := int(Time.get_unix_time_from_system() / 86400.0)
	var week_bucket := int((unix_days + 3) / 7)
	return "W_%d" % week_bucket

func _reset_daily_missions() -> void:
	daily_missions.clear()
	for tpl in DAILY_MISSION_TEMPLATES:
		daily_missions[str(tpl["id"])] = {"progress": 0, "claimed": false}
	daily_bonus_missions.clear()
	for tpl in DAILY_BONUS_MISSION_TEMPLATES:
		daily_bonus_missions[str(tpl["id"])] = {"progress": 0, "claimed": false}

func _reset_weekly_missions() -> void:
	weekly_missions.clear()
	for tpl in WEEKLY_MISSION_TEMPLATES:
		weekly_missions[str(tpl["id"])] = {"progress": 0, "claimed": false}

func _init_achievements() -> void:
	achievements.clear()
	for tpl in ACHIEVEMENT_TEMPLATES:
		achievements[str(tpl["id"])] = {"progress": 0, "claimed": false}

func _format_mission_entries(templates: Array, store: Dictionary, kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tpl in templates:
		var mid := str(tpl["id"])
		var state: Dictionary = store.get(mid, {"progress": 0, "claimed": false})
		var target := int(tpl["target"])
		var prog := clampi(int(state.get("progress", 0)), 0, target)
		var claimed := bool(state.get("claimed", false))
		out.append({
			"id": mid,
			"kind": kind,
			"title": str(tpl["title"]),
			"desc": str(tpl["desc"]),
			"event_key": str(tpl["event_key"]),
			"progress": prog,
			"target": target,
			"completed": prog >= target,
			"claimed": claimed,
			"claimable": prog >= target and not claimed,
			"rewards": (tpl["rewards"] as Dictionary).duplicate(true),
		})
	return out

func _merge_mission_dict(dest: Dictionary, raw: Dictionary) -> void:
	for k in dest.keys():
		if raw.has(k) and typeof(raw[k]) == TYPE_DICTIONARY:
			var src: Dictionary = raw[k]
			dest[k] = {
				"progress": maxi(0, int(src.get("progress", 0))),
				"claimed": bool(src.get("claimed", false)),
			}

func _apply_progress_to_entry(
	store: Dictionary,
	id: String,
	target: int,
	amount: int,
	set_as_max: bool
) -> bool:
	var st: Dictionary = store.get(id, {"progress": 0, "claimed": false})
	var old_prog := int(st.get("progress", 0))
	var new_prog := clampi(maxi(old_prog, amount) if set_as_max else (old_prog + amount), 0, target)
	if new_prog == old_prog:
		return false
	st["progress"] = new_prog
	store[id] = st
	mission_updated.emit(id, new_prog, target)
	return true

func _find_mission_template(templates: Array, mission_id: String) -> Dictionary:
	for tpl in templates:
		if str(tpl["id"]) == mission_id:
			return tpl
	return {}

func _to_int_array(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) == TYPE_ARRAY:
		for v in (raw as Array):
			out.append(int(v))
	return out

# ==============================================================================
# PVP VICTORY / TAUNT EMOTE RANDOM BOX & LOCKER ENGINE (ZERO P2W)
# ==============================================================================

func _reset_emote_gacha_state() -> void:
	emote_coins = INITIAL_EMOTE_COINS
	emote_tokens = 0
	owned_emotes.clear()
	for sid in EMOTE_CATALOG.get_starter_emote_ids():
		owned_emotes.append(sid)
	equipped_victory_emote = "emote_dust_shoulder"
	equipped_taunt_emotes = ["emote_dust_shoulder", "emote_yawn_stretch"]
	emote_pity_epic = 0
	emote_pity_legendary = 0
	emote_total_pulls = 0
	emote_pull_history.clear()

static func get_emote_catalog() -> Array[Dictionary]:
	return EMOTE_CATALOG.get_all_emotes()

func is_emote_owned(emote_id: String) -> bool:
	return owned_emotes.has(emote_id.strip_edges())

func get_equipped_victory_emote() -> String:
	return equipped_victory_emote

func get_equipped_taunt_emote(slot_index: int = 0) -> String:
	if slot_index >= 0 and slot_index < equipped_taunt_emotes.size():
		return equipped_taunt_emotes[slot_index]
	return equipped_taunt_emotes[0] if not equipped_taunt_emotes.is_empty() else "emote_dust_shoulder"

func equip_victory_emote(emote_id: String, auto_save: bool = true) -> Dictionary:
	var clean_id := emote_id.strip_edges()
	if not EMOTE_CATALOG.has_emote(clean_id):
		return {"ok": false, "reason": "invalid_emote", "emote_id": clean_id}
	if not owned_emotes.has(clean_id):
		return {"ok": false, "reason": "emote_not_owned", "emote_id": clean_id}
	equipped_victory_emote = clean_id
	if auto_save:
		save_profile(_save_path)
	emote_equipped_changed.emit(equipped_victory_emote, equipped_taunt_emotes.duplicate())
	return {
		"ok": true,
		"reason": "equipped",
		"slot": "victory",
		"emote_id": clean_id,
		"equipped_victory_emote": equipped_victory_emote,
	}

func equip_taunt_emote(slot_index: int, emote_id: String, auto_save: bool = true) -> Dictionary:
	var clean_id := emote_id.strip_edges()
	if slot_index < 0 or slot_index > 1:
		return {"ok": false, "reason": "invalid_taunt_slot", "slot": slot_index}
	if not EMOTE_CATALOG.has_emote(clean_id):
		return {"ok": false, "reason": "invalid_emote", "emote_id": clean_id}
	if not owned_emotes.has(clean_id):
		return {"ok": false, "reason": "emote_not_owned", "emote_id": clean_id}
	while equipped_taunt_emotes.size() < 2:
		equipped_taunt_emotes.append("emote_dust_shoulder")
	equipped_taunt_emotes[slot_index] = clean_id
	if auto_save:
		save_profile(_save_path)
	emote_equipped_changed.emit(equipped_victory_emote, equipped_taunt_emotes.duplicate())
	return {
		"ok": true,
		"reason": "equipped",
		"slot": slot_index,
		"emote_id": clean_id,
		"equipped_taunt_emotes": equipped_taunt_emotes.duplicate(),
	}

func pull_emote_1x(auto_save: bool = true) -> Dictionary:
	return pull_emote_gacha(1, auto_save)

func pull_emote_5x(auto_save: bool = true) -> Dictionary:
	return pull_emote_gacha(5, auto_save)

func pull_emote_gacha(count: int = 1, auto_save: bool = true, forced_tier: String = "") -> Dictionary:
	if count != 1 and count != 5:
		return {"ok": false, "reason": "invalid_pull_count", "count": count, "results": []}
	var cost := EMOTE_PULL_1_COST if count == 1 else EMOTE_PULL_5_COST
	if emote_coins < cost:
		return {
			"ok": false,
			"reason": "insufficient_emote_coins",
			"count": count,
			"cost": cost,
			"emote_coins": emote_coins,
			"results": [],
		}

	emote_coins -= cost
	var results: Array[Dictionary] = []
	var new_unlocks: Array[String] = []
	var highest_tier := "common"
	var highest_rank := -1
	var total_refund_tokens := 0
	var total_refund_coins := 0
	var had_rare_plus := false

	var clean_forced := forced_tier.strip_edges().to_lower()
	var use_forced := (clean_forced != "" and EMOTE_CATALOG.TIER_WEIGHTS.has(clean_forced))

	for i in count:
		emote_total_pulls += 1
		emote_pity_epic += 1
		emote_pity_legendary += 1

		var tier := "common"
		var pity_triggered := ""
		var five_pull_guaranteed := false

		if use_forced:
			tier = clean_forced
		elif emote_pity_legendary >= EMOTE_PITY_LEGENDARY_CAP:
			tier = "legendary"
			pity_triggered = "legendary"
		elif emote_pity_epic >= EMOTE_PITY_EPIC_CAP:
			tier = _pick_epic_plus_pity_tier()
			pity_triggered = "epic"
		else:
			tier = _roll_weighted_emote_tier()
			if count == 5 and i == 4 and not had_rare_plus and tier == "common":
				tier = "rare"
				five_pull_guaranteed = true

		var t_rank := EMOTE_CATALOG.get_tier_rank(tier)
		if t_rank >= 1:
			had_rare_plus = true
		if t_rank > highest_rank:
			highest_rank = t_rank
			highest_tier = tier

		if tier == "legendary":
			emote_pity_legendary = 0
			emote_pity_epic = 0
		elif tier == "epic":
			emote_pity_epic = 0

		var chosen_id := _pick_emote_id_for_tier(tier, pity_triggered != "")
		var info := EMOTE_CATALOG.get_emote(chosen_id)
		var t_meta := EMOTE_CATALOG.get_tier_meta(tier)
		var is_dup := owned_emotes.has(chosen_id)
		var refund_tokens := 0
		var refund_coins := 0

		if is_dup:
			var refund := EMOTE_CATALOG.get_duplicate_refund(tier)
			refund_tokens = int(refund["tokens"])
			refund_coins = int(refund["coins"])
			emote_tokens += refund_tokens
			emote_coins += refund_coins
			total_refund_tokens += refund_tokens
			total_refund_coins += refund_coins
		else:
			owned_emotes.append(chosen_id)
			new_unlocks.append(chosen_id)
			emote_unlocked.emit(chosen_id, "gacha")

		var entry := {
			"id": chosen_id,
			"name": str(info.get("name", chosen_id)),
			"tagline": str(info.get("tagline", "")),
			"tier": tier,
			"tier_label": str(t_meta.get("label", tier)),
			"color_hex": str(t_meta.get("color_hex", "#94A3B8")),
			"sfx": str(info.get("sfx", "emote_taunt_spark")),
			"vfx_style": str(info.get("vfx_style", "none")),
			"camera_zoom": bool(info.get("camera_zoom", false)),
			"is_new": not is_dup,
			"is_duplicate": is_dup,
			"refund_tokens": refund_tokens,
			"refund_coins": refund_coins,
			"pity_triggered": pity_triggered,
			"five_pull_guaranteed": five_pull_guaranteed,
		}
		results.append(entry)

		emote_pull_history.push_front({
			"pull_no": emote_total_pulls,
			"id": chosen_id,
			"name": entry["name"],
			"tier": tier,
			"is_duplicate": is_dup,
			"pity_triggered": pity_triggered,
		})
		while emote_pull_history.size() > EMOTE_HISTORY_LIMIT:
			emote_pull_history.pop_back()

	if auto_save:
		save_profile(_save_path)
	var emote_state := get_emote_state()
	currencies_changed.emit(get_currencies())
	emote_gacha_pulled.emit(results, emote_state)
	return {
		"ok": true,
		"reason": "pulled",
		"count": count,
		"cost": cost,
		"results": results,
		"highest_tier": highest_tier,
		"new_unlocks": new_unlocks,
		"total_refund_tokens": total_refund_tokens,
		"total_refund_coins": total_refund_coins,
		"emote_coins": emote_coins,
		"emote_tokens": emote_tokens,
		"emote_pity_epic": emote_pity_epic,
		"emote_pity_legendary": emote_pity_legendary,
		"emote_total_pulls": emote_total_pulls,
	}

func exchange_emote_with_tokens(emote_id: String, auto_save: bool = true) -> Dictionary:
	var clean_id := emote_id.strip_edges()
	if not EMOTE_CATALOG.has_emote(clean_id):
		return {"ok": false, "reason": "invalid_emote", "emote_id": clean_id}
	if owned_emotes.has(clean_id):
		return {"ok": false, "reason": "already_owned", "emote_id": clean_id}
	var info := EMOTE_CATALOG.get_emote(clean_id)
	var tier := str(info.get("tier", "rare"))
	var cost := EMOTE_CATALOG.get_exchange_token_cost(tier)
	if emote_tokens < cost:
		return {
			"ok": false,
			"reason": "insufficient_emote_tokens",
			"emote_id": clean_id,
			"tier": tier,
			"cost_tokens": cost,
			"emote_tokens": emote_tokens,
		}
	emote_tokens -= cost
	owned_emotes.append(clean_id)
	if auto_save:
		save_profile(_save_path)
	currencies_changed.emit(get_currencies())
	emote_unlocked.emit(clean_id, "token_exchange")
	return {
		"ok": true,
		"reason": "exchanged",
		"emote_id": clean_id,
		"tier": tier,
		"cost_tokens": cost,
		"emote_tokens": emote_tokens,
		"emote": info,
	}

func get_emote_state() -> Dictionary:
	return {
		"enable_gear_enhancement_ui": ENABLE_GEAR_ENHANCEMENT_UI,
		"emote_coins": emote_coins,
		"emote_tokens": emote_tokens,
		"owned_emotes": owned_emotes.duplicate(),
		"owned_count": owned_emotes.size(),
		"total_count": EMOTE_CATALOG.EMOTES.size(),
		"equipped_victory_emote": equipped_victory_emote,
		"equipped_taunt_emotes": equipped_taunt_emotes.duplicate(),
		"emote_pity_epic": emote_pity_epic,
		"emote_pity_epic_cap": EMOTE_PITY_EPIC_CAP,
		"emote_pity_legendary": emote_pity_legendary,
		"emote_pity_legendary_cap": EMOTE_PITY_LEGENDARY_CAP,
		"emote_total_pulls": emote_total_pulls,
		"pull_1_cost": EMOTE_PULL_1_COST,
		"pull_5_cost": EMOTE_PULL_5_COST,
		"tier_weights": EMOTE_CATALOG.TIER_WEIGHTS.duplicate(true),
		"probability_table": EMOTE_CATALOG.get_probability_disclosure(),
		"pull_history": emote_pull_history.duplicate(true),
	}

func _roll_weighted_emote_tier() -> String:
	var roll := _rng.randf_range(0.0, 100.0)
	var leg_w := EMOTE_CATALOG.get_tier_weight("legendary")
	if roll < leg_w:
		return "legendary"
	var epic_w := leg_w + EMOTE_CATALOG.get_tier_weight("epic")
	if roll < epic_w:
		return "epic"
	var rare_w := epic_w + EMOTE_CATALOG.get_tier_weight("rare")
	if roll < rare_w:
		return "rare"
	return "common"

func _pick_epic_plus_pity_tier() -> String:
	var unowned_epics := _get_unowned_emote_ids_in_tier("epic")
	var unowned_legs := _get_unowned_emote_ids_in_tier("legendary")
	if not unowned_epics.is_empty() and not unowned_legs.is_empty():
		var leg_w := EMOTE_CATALOG.get_tier_weight("legendary")
		var epic_w := EMOTE_CATALOG.get_tier_weight("epic")
		return "legendary" if _rng.randf() < (leg_w / maxf(0.001, leg_w + epic_w)) else "epic"
	if not unowned_epics.is_empty():
		return "epic"
	if not unowned_legs.is_empty():
		return "legendary"
	return "legendary" if _rng.randf() < 0.25 else "epic"

func _get_unowned_emote_ids_in_tier(tier: String) -> Array[String]:
	var out: Array[String] = []
	for eid in EMOTE_CATALOG.get_emote_ids_by_tier(tier):
		if not owned_emotes.has(eid):
			out.append(eid)
	return out

func _pick_emote_id_for_tier(tier: String, prefer_unowned: bool) -> String:
	var pool: Array[String] = []
	if prefer_unowned:
		pool = _get_unowned_emote_ids_in_tier(tier)
	if pool.is_empty():
		pool = EMOTE_CATALOG.get_emote_ids_by_tier(tier)
	if pool.is_empty():
		return "emote_dust_shoulder"
	var pick_idx := _rng.randi_range(0, pool.size() - 1)
	return pool[pick_idx]
