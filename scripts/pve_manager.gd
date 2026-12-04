class_name PveManager
extends RefCounted

## Standalone PVE Challenge, Boss Raid, Endless Tower, Roguelite Buff & Rank Engine.
## Read-only references CharacterStyleData StyleId / AccessoryId; zero scene dependencies.

const CSD := preload("res://scripts/character_style_data.gd")
const CHALLENGE_DATA := preload("res://scripts/challenge/challenge_campaign_data.gd")
const CHALLENGE_PATTERNS := preload("res://scripts/challenge/challenge_boss_patterns.gd")
const CHALLENGE_SANITIZER := preload("res://scripts/challenge/challenge_skill_sanitizer.gd")

enum PveMode {
	STORY_CHALLENGE,
	BOSS_RAID,
	ENDLESS_TOWER,
	TIME_ATTACK,
	CHALLENGE_CAMPAIGN,
}

enum BossState {
	INACTIVE,
	PHASE_1,
	PHASE_TRANSITION,
	PHASE_2,
	STAGGERED,
	DEFEATED,
}

enum BossPattern {
	COLOSSAL_CLEAVE,
	LEAP_SLAM,
	TRIPLE_BARRAGE,
	CATACLYSM_SAFEZONE,
}

signal run_started(mode: int, run_id: String)
signal wave_changed(wave_num: int, wave_data: Dictionary)
signal buff_applied(buff_id: String, stack_count: int, modifiers: Dictionary)
signal boss_phase_changed(new_phase: int, awakening_form: String, awakening_title: String)
signal boss_staggered(duration_sec: float, stagger_damage_mult: float)
signal boss_stagger_recovered(new_max_stagger: float)
signal boss_telegraph_started(telegraph: Dictionary)
signal boss_telegraph_detonated(telegraph: Dictionary)
signal boss_telegraph_interrupted(interrupted_telegraphs: Array)
signal boss_enrage_completed(awakening_form: String, awakening_title: String)
signal boss_pattern_started(pattern_name: String, info: Dictionary)
signal boss_counter_reward(reward_info: Dictionary)
signal boss_defeated(boss_id: String)
signal run_completed(result: Dictionary)

const BUFF_POOL_SIZE := 18
const DEFAULT_PAR_TIME_SEC := 120.0
const STAGGER_DAMAGE_MULT := 1.65
const STAGGER_REWARD_MULT := 1.35
const TELEGRAPH_INTERRUPT_STAGGER_MULT := 1.35
const TELEGRAPH_COUNTER_DAMAGE_MULT := 1.35
const COUNTER_HIT_BONUS_MP := 12.0
const STAGGER_BREAK_BONUS_MP := 20.0
const COUNTER_BREAK_BONUS_MP := 28.0
const COUNTER_HIT_CDR_SEC := 0.6
const STAGGER_BREAK_CDR_SEC := 1.8
const COUNTER_BREAK_CDR_SEC := 2.5
const TRIPLE_STAGGER_THRESHOLD := 3
const PHASE2_HP_THRESHOLD := 0.50
const PHASE_TRANSITION_DURATION := 1.4
const DEFAULT_STAGGER_DURATION := 4.5
const STAGGER_DECAY_IDLE_DELAY := 4.0
const STAGGER_DECAY_PER_SEC := 4.5
const BOSS_SCALE_CAP := 2.75

const RANK_THRESHOLDS := {
	"S": 820,
	"A": 640,
	"B": 440,
}

const RANK_REWARDS := {
	"S": {"reward_mult": 2.00, "gold_mult": 2.00, "exp_mult": 1.75, "title": "압도적 제패!!"},
	"A": {"reward_mult": 1.50, "gold_mult": 1.50, "exp_mult": 1.35, "title": "전설의 사냥꾼!"},
	"B": {"reward_mult": 1.15, "gold_mult": 1.15, "exp_mult": 1.10, "title": "안정적 돌파"},
	"C": {"reward_mult": 1.00, "gold_mult": 1.00, "exp_mult": 1.00, "title": "임무 완수"},
}

static var _chapters_cache: Array[Dictionary] = []
static var _buff_pool_cache: Array[Dictionary] = []
static var _raid_presets_cache: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _run_seed: int = 20261201

# Active Run State
var active_mode: PveMode = PveMode.STORY_CHALLENGE
var active_run_id: String = ""
var active_party_size: int = 1
var current_wave: int = 1
var current_floor: int = 1
var run_active: bool = false
var run_elapsed_sec: float = 0.0
var run_damage_taken: float = 0.0
var run_max_combo: int = 0
var run_ko_count: int = 0

# Roguelite Buff State
var _active_buff_stacks: Dictionary = {} # buff_id -> int
var _buff_pick_history: Array[String] = []

# Boss Stagger / Phase / Telegraph State Machine
var _boss_id: String = ""
var _boss_name: String = ""
var _boss_state: BossState = BossState.INACTIVE
var _boss_phase: int = 1
var _boss_phase2_triggered: bool = false
var _boss_phase2_hp_ratio: float = PHASE2_HP_THRESHOLD
var _boss_hp: float = 0.0
var _boss_max_hp: float = 1.0
var _boss_stagger: float = 0.0
var _boss_base_max_stagger: float = 100.0
var _boss_max_stagger: float = 100.0
var _boss_stagger_duration: float = DEFAULT_STAGGER_DURATION
var _boss_stagger_dmg_mult: float = STAGGER_DAMAGE_MULT
var _boss_stagger_reward_mult: float = STAGGER_REWARD_MULT
var _boss_counter_bonus_mp: float = COUNTER_BREAK_BONUS_MP
var _boss_counter_cdr_sec: float = COUNTER_BREAK_CDR_SEC
var _boss_stagger_timer: float = 0.0
var _boss_transition_timer: float = 0.0
var _boss_transition_duration: float = PHASE_TRANSITION_DURATION
var _boss_stagger_count: int = 0
var _boss_consecutive_stagger_count: int = 0
var _boss_triple_stagger_achieved: bool = false
var _boss_telegraph_interrupt_count: int = 0
var _boss_counter_mp_recovered_total: float = 0.0
var _boss_counter_cdr_total_sec: float = 0.0
var _boss_defeated_flag: bool = false
var _boss_since_last_hit_t: float = 0.0
var _boss_awakening_form: String = ""
var _boss_awakening_title: String = ""
var _boss_phase2_callout: String = ""
var _boss_archetype_tip: String = ""
var _boss_phase2_atk_mult: float = 1.18
var _boss_enrage_radius: float = 7.0
var _boss_enrage_damage: float = 15.0
var _boss_enrage_kb: float = 14.5
var _boss_scale: float = 2.25
var _boss_phase2_scale_mult: float = 1.13
var _boss_pattern_cursor: int = 0
var _boss_active_pattern: String = ""
var _boss_kit_id: String = ""
var _boss_challenge_character_id: String = ""
var _boss_last_punish_recovery_sec: float = 0.85
var _boss_last_target_pos: Vector3 = Vector3.ZERO
var _boss_last_target_dir: Vector3 = Vector3.LEFT
var _boss_telegraph_defs: Array[Dictionary] = []
var _boss_active_telegraphs: Array[Dictionary] = []
var _boss_pending_telegraphs: Array[Dictionary] = []
var _boss_telegraph_seq: int = 0

var enrage_telegraph_ratio: float:
	get:
		return get_enrage_telegraph_ratio()

var telegraph_interrupt_count: int:
	get:
		return _boss_telegraph_interrupt_count

var boss_stagger_count: int:
	get:
		return _boss_stagger_count

var consecutive_stagger_count: int:
	get:
		return _boss_consecutive_stagger_count


func _init() -> void:
	_rng.randomize()
	_run_seed = int(_rng.randi())


## Sets deterministic seed for reproducible floor generation and buff card rolls.
func set_seed(seed_value: int) -> void:
	_run_seed = seed_value
	_rng.seed = seed_value


## Resets run metrics, active buffs, and boss state for a clean PVE session.
func reset_run() -> void:
	run_active = false
	active_run_id = ""
	active_party_size = 1
	current_wave = 1
	current_floor = 1
	run_elapsed_sec = 0.0
	run_damage_taken = 0.0
	run_max_combo = 0
	run_ko_count = 0
	_active_buff_stacks.clear()
	_buff_pick_history.clear()
	_reset_boss_state()


# ==============================================================================
# 1. STORY / EPISODE CHALLENGE (4 CHAPTERS x 4 WAVES)
# ==============================================================================

## Returns all 4 story challenge chapters (cached read-only descriptors).
static func get_all_chapters() -> Array[Dictionary]:
	if _chapters_cache.is_empty():
		_chapters_cache = _build_chapters()
	return _chapters_cache.duplicate(true)


## Returns chapter IDs in progression order.
static func get_chapter_ids() -> Array[String]:
	var ids: Array[String] = []
	for ch in get_all_chapters():
		ids.append(str(ch["id"]))
	return ids


## Looks up a single chapter by string ID (returns empty Dictionary if missing).
static func get_chapter(chapter_id: String) -> Dictionary:
	for ch in get_all_chapters():
		if str(ch["id"]) == chapter_id:
			return ch
	return {}


## Looks up a chapter by 0-based index.
static func get_chapter_by_index(index: int) -> Dictionary:
	var all_ch := get_all_chapters()
	if index < 0 or index >= all_ch.size():
		return {}
	return all_ch[index]


## Returns wave data (1-based wave_num) for the given chapter, or empty Dictionary.
static func get_chapter_wave(chapter_id: String, wave_num: int) -> Dictionary:
	var ch := get_chapter(chapter_id)
	if ch.is_empty():
		return {}
	var waves: Array = ch.get("waves", [])
	var idx := wave_num - 1
	if idx < 0 or idx >= waves.size():
		return {}
	return (waves[idx] as Dictionary).duplicate(true)


## Starts a Story Challenge run for the specified chapter and party size (1..4).
func start_story_chapter(chapter_id: String, party_size: int = 1) -> Dictionary:
	var ch := get_chapter(chapter_id)
	if ch.is_empty():
		return {}
	reset_run()
	active_mode = PveMode.STORY_CHALLENGE
	active_run_id = chapter_id
	active_party_size = clampi(party_size, 1, 4)
	current_wave = 1
	run_active = true
	var wave_data := get_current_wave_config()
	run_started.emit(int(active_mode), active_run_id)
	wave_changed.emit(current_wave, wave_data)
	return wave_data


## Advances to the next wave in an active Story Challenge run, initializing Boss if present.
func advance_story_wave() -> Dictionary:
	if not run_active:
		return {}
	if active_mode == PveMode.CHALLENGE_CAMPAIGN:
		return advance_challenge_stage()
	if active_mode != PveMode.STORY_CHALLENGE:
		return {}
	var ch := get_chapter(active_run_id)
	var total_waves := (ch.get("waves", []) as Array).size()
	if current_wave >= total_waves:
		return {}
	current_wave += 1
	var wave_data := get_current_wave_config()
	wave_changed.emit(current_wave, wave_data)
	return wave_data


# ==============================================================================
# 1B. THEME CHALLENGE CAMPAIGNS (3 CAMPAIGNS x 6 STAGES — ?lab=1 PROTOTYPE)
# ==============================================================================

static func get_challenge_campaigns() -> Array[Dictionary]:
	return CHALLENGE_DATA.get_all_campaigns()


static func get_challenge_campaign_ids() -> Array[String]:
	return CHALLENGE_DATA.get_campaign_ids()


static func get_challenge_campaign(campaign_id: String) -> Dictionary:
	return CHALLENGE_DATA.get_campaign(campaign_id)


static func get_challenge_stage(campaign_id: String, stage_num: int) -> Dictionary:
	return CHALLENGE_DATA.get_stage(campaign_id, stage_num)


func is_challenge_campaign_mode() -> bool:
	return active_mode == PveMode.CHALLENGE_CAMPAIGN


func get_active_total_waves() -> int:
	if active_mode == PveMode.CHALLENGE_CAMPAIGN:
		var camp := get_challenge_campaign(active_run_id)
		return (camp.get("stages", []) as Array).size()
	if active_mode == PveMode.STORY_CHALLENGE or active_mode == PveMode.TIME_ATTACK:
		var ch := get_chapter(active_run_id)
		return (ch.get("waves", []) as Array).size()
	if active_mode == PveMode.BOSS_RAID:
		return 1
	return 999


## Starts one of the 3 Theme Challenge Campaigns (grand_line / marineford / ninja_war).
func start_challenge_campaign(campaign_id: String, start_stage: int = 1, party_size: int = 1) -> Dictionary:
	var camp := get_challenge_campaign(campaign_id)
	if camp.is_empty():
		return {}
	var stages: Array = camp.get("stages", [])
	if stages.is_empty():
		return {}
	reset_run()
	active_mode = PveMode.CHALLENGE_CAMPAIGN
	active_run_id = campaign_id
	active_party_size = clampi(party_size, 1, 4)
	current_wave = clampi(start_stage, 1, stages.size())
	run_active = true
	var stage_data := get_current_wave_config()
	run_started.emit(int(active_mode), active_run_id)
	wave_changed.emit(current_wave, stage_data)
	return stage_data


## Advances to the next stage in an active Theme Challenge Campaign run.
func advance_challenge_stage() -> Dictionary:
	if not run_active or active_mode != PveMode.CHALLENGE_CAMPAIGN:
		return {}
	var total_stages := get_active_total_waves()
	if current_wave >= total_stages:
		return {}
	current_wave += 1
	var stage_data := get_current_wave_config()
	wave_changed.emit(current_wave, stage_data)
	return stage_data


# ==============================================================================
# 2. BOSS RAID PRESETS (1P SOLO / 2~4P CO-OP)
# ==============================================================================

## Returns standalone Boss Raid presets (Kaido, Susanoo Itachi, Shanks, Runeterra Duo).
static func get_boss_raid_presets() -> Array[Dictionary]:
	if _raid_presets_cache.is_empty():
		_raid_presets_cache = _build_raid_presets()
	return _raid_presets_cache.duplicate(true)


static func get_boss_raid_preset(raid_id: String) -> Dictionary:
	for r in get_boss_raid_presets():
		if str(r["id"]) == raid_id:
			return r
	return {}


## Starts a Boss Raid run (1P or 2~4P online co-op) and initializes the Boss state machine.
func start_boss_raid(raid_id: String, party_size: int = 1) -> Dictionary:
	var preset := get_boss_raid_preset(raid_id)
	if preset.is_empty():
		return {}
	reset_run()
	active_mode = PveMode.BOSS_RAID
	active_run_id = raid_id
	active_party_size = clampi(party_size, 1, 4)
	current_wave = 1
	run_active = true
	var raid_data := get_current_wave_config()
	run_started.emit(int(active_mode), active_run_id)
	wave_changed.emit(1, raid_data)
	return raid_data


## Starts a Time Attack challenge run (tighter 0.80x par time against a chapter or boss preset).
func start_time_attack(chapter_id: String = "ch1_pirate_raid", party_size: int = 1) -> Dictionary:
	var ch := get_chapter(chapter_id)
	if ch.is_empty():
		return {}
	reset_run()
	active_mode = PveMode.TIME_ATTACK
	active_run_id = chapter_id
	active_party_size = clampi(party_size, 1, 4)
	current_wave = 1
	run_active = true
	var wave_data := get_current_wave_config()
	run_started.emit(int(active_mode), active_run_id)
	wave_changed.emit(current_wave, wave_data)
	return wave_data


## Returns the party-scaled wave configuration for the active PVE mode and initializes boss if present.
func get_current_wave_config() -> Dictionary:
	var scaled_wave: Dictionary = {}
	if active_mode == PveMode.ENDLESS_TOWER:
		scaled_wave = _scale_wave_for_party(build_endless_floor(current_floor), active_party_size)
	elif active_mode == PveMode.BOSS_RAID:
		var preset := get_boss_raid_preset(active_run_id)
		if preset.is_empty():
			return {}
		scaled_wave = _scale_wave_for_party(preset, active_party_size)
	elif active_mode == PveMode.CHALLENGE_CAMPAIGN:
		var raw_stage := get_challenge_stage(active_run_id, current_wave)
		if raw_stage.is_empty():
			return {}
		scaled_wave = _scale_wave_for_party(raw_stage, active_party_size)
	else:
		var raw_wave := get_chapter_wave(active_run_id, current_wave)
		if raw_wave.is_empty():
			return {}
		scaled_wave = _scale_wave_for_party(raw_wave, active_party_size)

	if scaled_wave.has("boss_config") and not (scaled_wave["boss_config"] as Dictionary).is_empty():
		init_boss(scaled_wave["boss_config"], active_party_size)
	else:
		_reset_boss_state()
	return scaled_wave


# ==============================================================================
# 3. ENDLESS TOWER DYNAMIC FLOOR GENERATOR
# ==============================================================================

## Starts an Endless Tower run from start_floor (default 1).
func start_endless_run(start_floor: int = 1, party_size: int = 1) -> Dictionary:
	reset_run()
	active_mode = PveMode.ENDLESS_TOWER
	active_run_id = "endless_tower"
	active_party_size = clampi(party_size, 1, 4)
	current_floor = maxi(1, start_floor)
	current_wave = current_floor
	run_active = true
	var floor_data := get_current_wave_config()
	run_started.emit(int(active_mode), active_run_id)
	wave_changed.emit(current_floor, floor_data)
	return floor_data


## Advances to the next Endless Tower floor and initializes boss state if it is a boss floor.
func advance_endless_floor() -> Dictionary:
	if not run_active or active_mode != PveMode.ENDLESS_TOWER:
		return {}
	current_floor += 1
	current_wave = current_floor
	var floor_data := get_current_wave_config()
	wave_changed.emit(current_floor, floor_data)
	return floor_data


## Dynamically generates an Endless Tower floor definition with monotonic scaling (1..N).
func build_endless_floor(floor_num: int) -> Dictionary:
	var f := maxi(1, floor_num)
	var is_boss := (f % 5 == 0)
	var is_elite := (not is_boss) and (f % 3 == 0)
	var floor_type := "boss" if is_boss else ("elite" if is_elite else "normal")

	# Strictly monotonic base scaling so floor N+1 is always stronger than floor N
	var hp_scale := 1.0 + float(f - 1) * 0.14
	var atk_scale := 1.0 + float(f - 1) * 0.06
	var reaction_scale := clampf(0.75 + float(f - 1) * 0.055, 0.75, 1.95)
	var type_hp_bonus := 1.45 if is_boss else (1.20 if is_elite else 1.0)
	var stage_name := "ROOFTOP_RING" if (f % 4 == 0) else "SKY_ARENA"

	var floor_rng := RandomNumberGenerator.new()
	floor_rng.seed = int(_run_seed ^ (f * 7919))

	var mutator := _pick_floor_mutator(f, floor_type, floor_rng)
	var enemies: Array[Dictionary] = []
	var boss_cfg: Dictionary = {}

	if is_boss:
		var boss_cycle_idx := maxi(0, floori(float(f) / 5.0) - 1) % 4
		var boss_cycle := _get_endless_boss_template(boss_cycle_idx, f, hp_scale, atk_scale, reaction_scale)
		boss_cfg = boss_cycle["boss_config"]
		enemies.assign(boss_cycle["enemies"])
	else:
		var enemy_count := 2 if f < 7 else 3
		if is_elite and f >= 6:
			enemy_count = 3
		var pool := _get_endless_enemy_pool(f)
		var spawn_offsets: Array[Vector3] = [
			Vector3(5.6, 0.35, -3.2),
			Vector3(5.6, 0.35, 3.2),
			Vector3(7.0, 0.35, 0.0),
		]
		var diff_str := "HARD" if (is_elite or f >= 7) else ("NORMAL" if f >= 3 else "EASY")
		for i in enemy_count:
			var tmpl: Dictionary = pool[(f + i + floor_rng.randi_range(0, pool.size() - 1)) % pool.size()]
			var base_hp := float(tmpl.get("base_hp", 82.0))
			var final_hp := roundf(base_hp * hp_scale * type_hp_bonus)
			var prefix := "[정예] " if (is_elite and i == 0) else ""
			enemies.append({
				"name": "%s%s" % [prefix, str(tmpl["name"])],
				"style_id": tmpl["style_id"],
				"accessory_id": tmpl["accessory_id"],
				"hp": final_hp,
				"atk_mult": snappedf(atk_scale * (1.12 if is_elite else 1.0), 0.01),
				"reaction_scale": snappedf(reaction_scale, 0.01),
				"difficulty": diff_str,
				"stocks": 1,
				"is_boss": false,
				"is_escort": false,
				"spawn_pos": spawn_offsets[i % spawn_offsets.size()],
			})

	var title := "무한의 탑 %d층" % f
	if is_boss:
		title += " · [BOSS] %s" % str(boss_cfg.get("name", "차원 보스"))
	elif is_elite:
		title += " · [정예 시험] %s" % str(mutator.get("name", "변칙 구역"))

	return {
		"floor": f,
		"floor_type": floor_type,
		"title": title,
		"stage": stage_name,
		"hp_scale": snappedf(hp_scale, 0.001),
		"atk_scale": snappedf(atk_scale, 0.001),
		"effective_hp_mult": snappedf(hp_scale * type_hp_bonus, 0.001),
		"reaction_scale": snappedf(reaction_scale, 0.001),
		"par_time_sec": 60.0 + float(f) * 3.0 + (35.0 if is_boss else 0.0),
		"reward_tier": 1 + floori(float(f - 1) / 5.0) + (1 if is_boss else 0),
		"mutator": mutator,
		"enemies": enemies,
		"boss_config": boss_cfg,
		"buff_choices_on_clear": 3,
	}


# ==============================================================================
# 4. ROGUELITE WAVE BUFF POOL (18 CARDS) & MODIFIER AGGREGATOR
# ==============================================================================

## Returns all 18 roguelite buff card definitions.
static func get_all_buffs() -> Array[Dictionary]:
	if _buff_pool_cache.is_empty():
		_buff_pool_cache = _build_buff_pool()
	return _buff_pool_cache.duplicate(true)


static func get_buff_definition(buff_id: String) -> Dictionary:
	for b in get_all_buffs():
		if str(b["id"]) == buff_id:
			return b
	return {}


## Rolls `count` unique (non-duplicate) buff choices from cards not yet at max stacks.
func roll_buff_choices(count: int = 3, include_categories: Array = []) -> Array[Dictionary]:
	if count <= 0:
		return []
	var candidates: Array[Dictionary] = []
	for card in get_all_buffs():
		var bid := str(card["id"])
		var cur_stacks := int(_active_buff_stacks.get(bid, 0))
		var max_stacks := int(card.get("max_stacks", 3))
		if cur_stacks >= max_stacks:
			continue
		if not include_categories.is_empty() and not (str(card.get("category", "")) in include_categories):
			continue
		var entry := card.duplicate(true)
		entry["current_stacks"] = cur_stacks
		candidates.append(entry)

	var picked: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	var target_count := mini(count, candidates.size())

	while picked.size() < target_count and not candidates.is_empty():
		var total_w := 0.0
		for c in candidates:
			total_w += _rarity_weight(str(c.get("rarity", "Common")))
		var roll := _rng.randf() * maxf(total_w, 0.001)
		var accum := 0.0
		var chosen_idx := 0
		for i in candidates.size():
			accum += _rarity_weight(str(candidates[i].get("rarity", "Common")))
			if roll <= accum:
				chosen_idx = i
				break
		var chosen: Dictionary = candidates[chosen_idx]
		candidates.remove_at(chosen_idx)
		var cid := str(chosen["id"])
		if not seen_ids.has(cid):
			seen_ids[cid] = true
			picked.append(chosen)

	return picked


## Applies a chosen buff card to the current run and returns updated modifier summary.
func apply_buff(buff_id: String) -> Dictionary:
	var def := get_buff_definition(buff_id)
	if def.is_empty():
		return {"ok": false, "reason": "unknown_buff", "buff_id": buff_id}
	var cur_stacks := int(_active_buff_stacks.get(buff_id, 0))
	var max_stacks := int(def.get("max_stacks", 3))
	if cur_stacks >= max_stacks:
		return {"ok": false, "reason": "max_stacks_reached", "buff_id": buff_id, "stacks": cur_stacks}

	var next_stacks := cur_stacks + 1
	_active_buff_stacks[buff_id] = next_stacks
	_buff_pick_history.append(buff_id)
	var mods := get_aggregated_modifiers()
	buff_applied.emit(buff_id, next_stacks, mods)
	return {
		"ok": true,
		"buff_id": buff_id,
		"name": str(def["name"]),
		"stacks": next_stacks,
		"modifiers": mods,
	}


## Returns currently active buff cards with stack counts.
func get_active_buffs() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for card in get_all_buffs():
		var bid := str(card["id"])
		var stacks := int(_active_buff_stacks.get(bid, 0))
		if stacks > 0:
			var entry := card.duplicate(true)
			entry["stacks"] = stacks
			list.append(entry)
	return list


## Aggregates all active roguelite buff effects into normalized combat modifiers.
func get_aggregated_modifiers() -> Dictionary:
	var atk_bonus := 0.0
	var dmg_reduction := 0.0
	var mp_regen_bonus := 0.0
	var mp_on_hit_bonus := 0.0
	var mp_cost_reduction := 0.0
	var cdr := 0.0
	var awk_dur_bonus := 0.0
	var awk_gain_bonus := 0.0
	var lifesteal := 0.0
	var crit_chance := 0.0
	var crit_dmg_bonus := 0.0
	var kb_bonus := 0.0
	var wave_shield := 0.0
	var stagger_bonus := 0.0
	var max_hp_bonus := 0.0
	var max_mp_bonus := 0.0
	var move_spd_bonus := 0.0
	var jump_bonus := 0.0
	var guard_hp_bonus := 0.0
	var counter_dmg_bonus := 0.0
	var execute_dmg_bonus := 0.0
	var air_dmg_bonus := 0.0
	var special_dmg_bonus := 0.0
	var wave_heal_pct := 0.0
	var total_stacks := 0
	var active_ids: Array[String] = []

	for bid in _active_buff_stacks.keys():
		var stacks := int(_active_buff_stacks[bid])
		if stacks <= 0:
			continue
		var def := get_buff_definition(str(bid))
		if def.is_empty():
			continue
		total_stacks += stacks
		active_ids.append(str(bid))
		var eff: Dictionary = def.get("effects", {})
		var fs := float(stacks)
		atk_bonus += float(eff.get("atk_pct", 0.0)) * fs
		dmg_reduction += float(eff.get("damage_reduction", 0.0)) * fs
		mp_regen_bonus += float(eff.get("mp_regen_bonus", 0.0)) * fs
		mp_on_hit_bonus += float(eff.get("mp_on_hit_pct", 0.0)) * fs
		mp_cost_reduction += float(eff.get("mp_cost_reduction", 0.0)) * fs
		cdr += float(eff.get("cooldown_reduction", 0.0)) * fs
		awk_dur_bonus += float(eff.get("awakening_duration_bonus", 0.0)) * fs
		awk_gain_bonus += float(eff.get("awakening_gain_pct", 0.0)) * fs
		lifesteal += float(eff.get("lifesteal_pct", 0.0)) * fs
		crit_chance += float(eff.get("crit_chance", 0.0)) * fs
		crit_dmg_bonus += float(eff.get("crit_damage_bonus", 0.0)) * fs
		kb_bonus += float(eff.get("knockback_pct", 0.0)) * fs
		wave_shield += float(eff.get("wave_shield", 0.0)) * fs
		stagger_bonus += float(eff.get("stagger_damage_pct", 0.0)) * fs
		max_hp_bonus += float(eff.get("max_hp_bonus", 0.0)) * fs
		max_mp_bonus += float(eff.get("max_mp_bonus", 0.0)) * fs
		move_spd_bonus += float(eff.get("move_speed_pct", 0.0)) * fs
		jump_bonus += float(eff.get("jump_pct", 0.0)) * fs
		guard_hp_bonus += float(eff.get("guard_hp_bonus", 0.0)) * fs
		counter_dmg_bonus += float(eff.get("counter_damage_pct", 0.0)) * fs
		execute_dmg_bonus += float(eff.get("execute_damage_pct", 0.0)) * fs
		air_dmg_bonus += float(eff.get("air_damage_pct", 0.0)) * fs
		special_dmg_bonus += float(eff.get("special_damage_pct", 0.0)) * fs
		wave_heal_pct += float(eff.get("wave_heal_pct", 0.0)) * fs

	var capped_dr := clampf(dmg_reduction, 0.0, 0.65)
	return {
		"atk_mult": snappedf(1.0 + atk_bonus, 0.001),
		"damage_reduction": snappedf(capped_dr, 0.001),
		"def_mult": snappedf(1.0 - capped_dr, 0.001),
		"mp_regen_mult": snappedf(1.0 + mp_regen_bonus, 0.001),
		"mp_on_hit_mult": snappedf(1.0 + mp_on_hit_bonus, 0.001),
		"mp_cost_mult": snappedf(clampf(1.0 - mp_cost_reduction, 0.40, 1.0), 0.001),
		"cooldown_reduction": snappedf(clampf(cdr, 0.0, 0.50), 0.001),
		"awakening_duration_bonus": snappedf(awk_dur_bonus, 0.01),
		"awakening_gain_mult": snappedf(1.0 + awk_gain_bonus, 0.001),
		"lifesteal_pct": snappedf(clampf(lifesteal, 0.0, 0.50), 0.001),
		"crit_chance": snappedf(clampf(crit_chance, 0.0, 0.85), 0.001),
		"crit_damage_mult": snappedf(1.50 + crit_dmg_bonus, 0.001),
		"knockback_mult": snappedf(1.0 + kb_bonus, 0.001),
		"wave_shield": snappedf(wave_shield, 0.1),
		"stagger_damage_mult": snappedf(1.0 + stagger_bonus, 0.001),
		"max_hp_bonus": snappedf(max_hp_bonus, 0.1),
		"max_mp_bonus": snappedf(max_mp_bonus, 0.1),
		"move_speed_mult": snappedf(1.0 + move_spd_bonus, 0.001),
		"jump_mult": snappedf(1.0 + jump_bonus, 0.001),
		"guard_hp_bonus": snappedf(guard_hp_bonus, 0.1),
		"counter_damage_mult": snappedf(1.0 + counter_dmg_bonus, 0.001),
		"execute_damage_bonus": snappedf(execute_dmg_bonus, 0.001),
		"air_damage_mult": snappedf(1.0 + air_dmg_bonus, 0.001),
		"special_damage_mult": snappedf(1.0 + special_dmg_bonus, 0.001),
		"wave_heal_pct": snappedf(clampf(wave_heal_pct, 0.0, 1.0), 0.001),
		"buff_count": total_stacks,
		"active_buff_ids": active_ids,
	}


# ==============================================================================
# 5. BOSS STAGGER (GROGGY), PHASE TRANSITION & TELEGRAPH STATE MACHINE
# ==============================================================================

func _reset_boss_state() -> void:
	_boss_id = ""
	_boss_name = ""
	_boss_state = BossState.INACTIVE
	_boss_phase = 1
	_boss_phase2_triggered = false
	_boss_phase2_hp_ratio = PHASE2_HP_THRESHOLD
	_boss_hp = 0.0
	_boss_max_hp = 1.0
	_boss_stagger = 0.0
	_boss_base_max_stagger = 100.0
	_boss_max_stagger = 100.0
	_boss_stagger_duration = DEFAULT_STAGGER_DURATION
	_boss_stagger_dmg_mult = STAGGER_DAMAGE_MULT
	_boss_stagger_reward_mult = STAGGER_REWARD_MULT
	_boss_counter_bonus_mp = COUNTER_BREAK_BONUS_MP
	_boss_counter_cdr_sec = COUNTER_BREAK_CDR_SEC
	_boss_stagger_timer = 0.0
	_boss_transition_timer = 0.0
	_boss_transition_duration = PHASE_TRANSITION_DURATION
	_boss_stagger_count = 0
	_boss_consecutive_stagger_count = 0
	_boss_triple_stagger_achieved = false
	_boss_telegraph_interrupt_count = 0
	_boss_counter_mp_recovered_total = 0.0
	_boss_counter_cdr_total_sec = 0.0
	_boss_defeated_flag = false
	_boss_since_last_hit_t = 0.0
	_boss_awakening_form = ""
	_boss_awakening_title = ""
	_boss_phase2_callout = ""
	_boss_archetype_tip = ""
	_boss_phase2_atk_mult = 1.16
	_boss_enrage_radius = 7.0
	_boss_enrage_damage = 15.0
	_boss_enrage_kb = 14.5
	_boss_scale = 2.25
	_boss_phase2_scale_mult = 1.13
	_boss_pattern_cursor = 0
	_boss_active_pattern = ""
	_boss_kit_id = ""
	_boss_challenge_character_id = ""
	_boss_last_punish_recovery_sec = 0.85
	_boss_last_target_pos = Vector3.ZERO
	_boss_last_target_dir = Vector3.LEFT
	_boss_telegraph_defs.clear()
	_boss_active_telegraphs.clear()
	_boss_pending_telegraphs.clear()
	_boss_telegraph_seq = 0


## Resets the consecutive stagger streak (e.g. if the player is KO'd mid-fight).
func reset_boss_consecutive_stagger() -> void:
	_boss_consecutive_stagger_count = 0


static func boss_pattern_to_str(pat: int) -> String:
	match pat:
		BossPattern.COLOSSAL_CLEAVE:
			return "COLOSSAL_CLEAVE"
		BossPattern.LEAP_SLAM:
			return "LEAP_SLAM"
		BossPattern.TRIPLE_BARRAGE:
			return "TRIPLE_BARRAGE"
		BossPattern.CATACLYSM_SAFEZONE:
			return "CATACLYSM_SAFEZONE"
		_:
			return "COLOSSAL_CLEAVE"


static func get_raid_pattern_names() -> Array[String]:
	return ["COLOSSAL_CLEAVE", "LEAP_SLAM", "TRIPLE_BARRAGE", "CATACLYSM_SAFEZONE"]


## Returns effective giant boss visual/collision scale (Phase 1 base scale or Phase 2 enraged expansion, capped at 2.75x).
func get_effective_boss_scale() -> float:
	if _boss_state == BossState.INACTIVE:
		return 1.0
	var mult := _boss_phase2_scale_mult if _boss_phase >= 2 else 1.0
	return snappedf(clampf(_boss_scale * mult, 1.0, BOSS_SCALE_CAP), 0.01)


## Returns normalized 0..1 progress of Phase 2 Enrage windup telegraph.
func get_enrage_telegraph_ratio() -> float:
	if _boss_state == BossState.PHASE_TRANSITION:
		return clampf(1.0 - (_boss_transition_timer / maxf(_boss_transition_duration, 0.01)), 0.0, 1.0)
	if _boss_phase >= 2 and _boss_state != BossState.INACTIVE:
		return 1.0
	return 0.0


## Returns true if the active run's boss has been defeated.
func is_boss_defeated() -> bool:
	return _boss_defeated_flag or _boss_state == BossState.DEFEATED


## Initializes the Boss Stagger / Phase 2 / Telegraph state machine from a boss_config Dictionary.
func init_boss(boss_config: Dictionary, party_size: int = 1) -> Dictionary:
	_reset_boss_state()
	if boss_config.is_empty():
		return get_boss_state()

	var p_size := clampi(party_size, 1, 4)
	var hp_party_mult := 1.0 + 0.65 * float(p_size - 1)
	var stagger_party_mult := 1.0 + 0.45 * float(p_size - 1)

	_boss_id = str(boss_config.get("id", "raid_boss"))
	_boss_name = str(boss_config.get("name", "레이드 보스"))
	_boss_kit_id = str(boss_config.get("boss_kit_id", ""))
	_boss_challenge_character_id = str(boss_config.get("challenge_character_id", ""))
	_boss_last_punish_recovery_sec = 0.90
	_boss_max_hp = roundf(maxf(50.0, float(boss_config.get("max_hp", 175.0)) * hp_party_mult))
	_boss_hp = _boss_max_hp
	_boss_base_max_stagger = roundf(maxf(35.0, float(boss_config.get("max_stagger", 60.0)) * stagger_party_mult))
	_boss_max_stagger = _boss_base_max_stagger
	_boss_stagger = 0.0
	_boss_phase2_hp_ratio = clampf(float(boss_config.get("phase2_hp_ratio", PHASE2_HP_THRESHOLD)), 0.15, 0.85)
	_boss_stagger_duration = maxf(1.5, float(boss_config.get("stagger_duration", DEFAULT_STAGGER_DURATION)))
	_boss_stagger_dmg_mult = maxf(1.1, float(boss_config.get("stagger_damage_mult", STAGGER_DAMAGE_MULT)))
	_boss_stagger_reward_mult = maxf(1.0, float(boss_config.get("stagger_reward_mult", STAGGER_REWARD_MULT)))
	_boss_counter_bonus_mp = maxf(0.0, float(boss_config.get("counter_bonus_mp", COUNTER_BREAK_BONUS_MP)))
	_boss_counter_cdr_sec = maxf(0.0, float(boss_config.get("counter_cdr_sec", COUNTER_BREAK_CDR_SEC)))
	_boss_awakening_form = str(boss_config.get("awakening_form", "haki_emperor"))
	_boss_awakening_title = str(boss_config.get("awakening_title", "페이즈 2 · 각성!!"))
	_boss_phase2_callout = str(boss_config.get("phase2_callout", "2페이즈 광폭화 돌입! 텔레그래프 패턴을 Z+XC 강타로 카운터 브레이크하라!"))
	_boss_archetype_tip = str(boss_config.get("archetype_tip", "근거리(108HP): 가드 반격 · 중거리(100HP): 2층 고지대 우회 · 원거리(90~94HP): 낙법 무적(+5MP) & 카운터 MP 회수"))
	_boss_phase2_atk_mult = maxf(1.0, float(boss_config.get("phase2_atk_mult", 1.16)))
	_boss_transition_duration = clampf(float(boss_config.get("transition_duration", PHASE_TRANSITION_DURATION)), 1.4, 1.8)
	_boss_enrage_radius = maxf(3.0, float(boss_config.get("enrage_radius", 7.0)))
	_boss_enrage_damage = maxf(0.0, float(boss_config.get("enrage_damage", 15.0)))
	_boss_enrage_kb = maxf(4.0, float(boss_config.get("enrage_kb", 14.5)))
	_boss_scale = clampf(float(boss_config.get("boss_scale", 2.25)), 1.0, BOSS_SCALE_CAP)
	_boss_phase2_scale_mult = clampf(float(boss_config.get("phase2_scale_mult", 1.13)), 1.0, 1.35)

	var raw_tels: Array = boss_config.get("telegraphs", [])
	for t in raw_tels:
		if t is Dictionary:
			_boss_telegraph_defs.append((t as Dictionary).duplicate(true))

	_boss_state = BossState.PHASE_1
	_boss_phase = 1
	return get_boss_state()


## Applies HP and Stagger damage to the active boss, handling Groggy Break, Counter Rewards (+MP/CDR), and HP<=50% Phase 2 Awakening.
func apply_boss_hit(hp_damage: float, stagger_damage: float = 0.0, is_heavy_or_special: bool = false) -> Dictionary:
	if _boss_state in [BossState.INACTIVE, BossState.DEFEATED]:
		return {
			"applied_damage": 0.0,
			"invulnerable": false,
			"phase_changed": false,
			"stagger_triggered": false,
			"telegraph_interrupted": false,
			"telegraph_counter_hit": false,
			"defeated": _boss_state == BossState.DEFEATED,
			"stagger_reward_mult": 1.0,
			"counter_bonus_mp": 0.0,
			"counter_cooldown_reduction_sec": 0.0,
			"counter_cooldown_reduction_pct": 0.0,
			"consecutive_stagger_count": _boss_consecutive_stagger_count,
			"triple_stagger_triggered": false,
			"triple_stagger_achieved": _boss_triple_stagger_achieved,
			"phase2_callout": "",
			"archetype_tip": _boss_archetype_tip,
		}

	if _boss_state == BossState.PHASE_TRANSITION:
		return {
			"applied_damage": 0.0,
			"invulnerable": true,
			"phase_changed": false,
			"stagger_triggered": false,
			"telegraph_interrupted": false,
			"telegraph_counter_hit": false,
			"defeated": false,
			"stagger_reward_mult": 1.0,
			"counter_bonus_mp": 0.0,
			"counter_cooldown_reduction_sec": 0.0,
			"counter_cooldown_reduction_pct": 0.0,
			"consecutive_stagger_count": _boss_consecutive_stagger_count,
			"triple_stagger_triggered": false,
			"triple_stagger_achieved": _boss_triple_stagger_achieved,
			"phase2_callout": _boss_phase2_callout,
			"archetype_tip": _boss_archetype_tip,
		}

	_boss_since_last_hit_t = 0.0
	var had_active_telegraphs := (not _boss_active_telegraphs.is_empty()) or (not _boss_pending_telegraphs.is_empty())
	var telegraph_counter_hit := had_active_telegraphs and is_heavy_or_special and stagger_damage > 0.0

	var dmg_mult := _boss_stagger_dmg_mult if _boss_state == BossState.STAGGERED else 1.0
	if telegraph_counter_hit and _boss_state != BossState.STAGGERED:
		dmg_mult *= TELEGRAPH_COUNTER_DAMAGE_MULT
	var final_hp_dmg := maxf(0.0, hp_damage) * dmg_mult
	_boss_hp = maxf(0.0, _boss_hp - final_hp_dmg)

	var phase_changed := false
	var stagger_triggered := false
	var telegraph_interrupted := false
	var defeated := false
	var triple_stagger_triggered := false
	var counter_bonus_mp := 0.0
	var counter_cdr_sec := 0.0
	var counter_cdr_pct := 0.0
	var hit_reward_mult := _boss_stagger_reward_mult if _boss_state == BossState.STAGGERED else 1.0

	if _boss_hp <= 0.0:
		_boss_state = BossState.DEFEATED
		_boss_defeated_flag = true
		_boss_active_telegraphs.clear()
		_boss_pending_telegraphs.clear()
		_boss_active_pattern = ""
		defeated = true
		boss_defeated.emit(_boss_id)
	elif not _boss_phase2_triggered and (_boss_hp / maxf(_boss_max_hp, 1.0)) <= _boss_phase2_hp_ratio:
		_boss_phase2_triggered = true
		_boss_phase = 2
		_boss_state = BossState.PHASE_TRANSITION
		_boss_transition_timer = _boss_transition_duration
		_boss_active_telegraphs.clear()
		_boss_pending_telegraphs.clear()
		_boss_active_pattern = ""
		_boss_stagger = minf(_boss_stagger, _boss_max_stagger * 0.5)
		phase_changed = true
		boss_phase_changed.emit(2, _boss_awakening_form, _boss_awakening_title)
	elif _boss_state != BossState.STAGGERED and stagger_damage > 0.0:
		var mods := get_aggregated_modifiers()
		var interrupt_mult := TELEGRAPH_INTERRUPT_STAGGER_MULT if had_active_telegraphs else 1.0
		var heavy_mult := 1.15 if is_heavy_or_special else 1.0
		var final_stagger := stagger_damage * float(mods["stagger_damage_mult"]) * interrupt_mult * heavy_mult
		_boss_stagger = minf(_boss_max_stagger, _boss_stagger + final_stagger)
		if telegraph_counter_hit:
			hit_reward_mult = _boss_stagger_reward_mult
			counter_bonus_mp = COUNTER_HIT_BONUS_MP
			counter_cdr_sec = COUNTER_HIT_CDR_SEC
			counter_cdr_pct = 0.08
		if _boss_stagger >= _boss_max_stagger:
			_boss_state = BossState.STAGGERED
			_boss_stagger_timer = _boss_stagger_duration
			_boss_stagger_count += 1
			_boss_consecutive_stagger_count += 1
			if _boss_consecutive_stagger_count >= TRIPLE_STAGGER_THRESHOLD:
				if not _boss_triple_stagger_achieved:
					triple_stagger_triggered = true
				_boss_triple_stagger_achieved = true
			var interrupted_list: Array = []
			if had_active_telegraphs:
				interrupted_list = _boss_active_telegraphs.duplicate(true)
				_boss_telegraph_interrupt_count += 1
				telegraph_interrupted = true
			_boss_active_telegraphs.clear()
			_boss_pending_telegraphs.clear()
			_boss_active_pattern = ""
			stagger_triggered = true
			hit_reward_mult = _boss_stagger_reward_mult
			if telegraph_interrupted:
				counter_bonus_mp = _boss_counter_bonus_mp
				counter_cdr_sec = _boss_counter_cdr_sec
				counter_cdr_pct = 0.25
			else:
				counter_bonus_mp = STAGGER_BREAK_BONUS_MP
				counter_cdr_sec = STAGGER_BREAK_CDR_SEC
				counter_cdr_pct = 0.15
			if triple_stagger_triggered:
				counter_bonus_mp += 12.0
				counter_cdr_sec += 1.0
				counter_cdr_pct = minf(0.40, counter_cdr_pct + 0.10)
			if telegraph_interrupted:
				boss_telegraph_interrupted.emit(interrupted_list)
			boss_staggered.emit(_boss_stagger_duration, _boss_stagger_dmg_mult)

	if counter_bonus_mp > 0.0 or counter_cdr_sec > 0.0:
		_boss_counter_mp_recovered_total += counter_bonus_mp
		_boss_counter_cdr_total_sec += counter_cdr_sec
		boss_counter_reward.emit({
			"boss_id": _boss_id,
			"telegraph_counter_hit": telegraph_counter_hit,
			"telegraph_interrupted": telegraph_interrupted,
			"stagger_triggered": stagger_triggered,
			"triple_stagger_triggered": triple_stagger_triggered,
			"stagger_reward_mult": hit_reward_mult,
			"counter_bonus_mp": snappedf(counter_bonus_mp, 0.1),
			"counter_cooldown_reduction_sec": snappedf(counter_cdr_sec, 0.01),
			"counter_cooldown_reduction_pct": snappedf(counter_cdr_pct, 0.01),
			"consecutive_stagger_count": _boss_consecutive_stagger_count,
		})

	return {
		"applied_damage": snappedf(final_hp_dmg, 0.01),
		"invulnerable": false,
		"phase_changed": phase_changed,
		"stagger_triggered": stagger_triggered,
		"telegraph_interrupted": telegraph_interrupted,
		"telegraph_counter_hit": telegraph_counter_hit,
		"defeated": defeated,
		"stagger_reward_mult": snappedf(hit_reward_mult, 0.01),
		"stagger_damage_mult": snappedf(_boss_stagger_dmg_mult, 0.01),
		"counter_bonus_mp": snappedf(counter_bonus_mp, 0.1),
		"counter_cooldown_reduction_sec": snappedf(counter_cdr_sec, 0.01),
		"counter_cooldown_reduction_pct": snappedf(counter_cdr_pct, 0.01),
		"consecutive_stagger_count": _boss_consecutive_stagger_count,
		"triple_stagger_triggered": triple_stagger_triggered,
		"triple_stagger_achieved": _boss_triple_stagger_achieved,
		"phase2_callout": _boss_phase2_callout if phase_changed else "",
		"archetype_tip": _boss_archetype_tip,
		"boss_state": get_boss_state(),
	}


## Advances boss transition, stagger recovery, passive stagger decay, pending raid telegraphs, and telegraph timers.
func tick_boss(delta: float, live_target_pos: Vector3 = Vector3.INF) -> Dictionary:
	var dt := maxf(0.0, delta)
	var recovered_stagger := false
	var finished_transition := false
	var detonated: Array[Dictionary] = []
	var spawned: Array[Dictionary] = []

	if _boss_state in [BossState.INACTIVE, BossState.DEFEATED]:
		return {
			"boss_state": get_boss_state(),
			"detonated_telegraphs": detonated,
			"spawned_telegraphs": spawned,
			"recovered_stagger": false,
			"finished_transition": false,
			"phase2_callout": "",
			"counter_bonus_mp": _boss_counter_bonus_mp,
			"archetype_tip": _boss_archetype_tip,
		}

	if _boss_state == BossState.PHASE_TRANSITION:
		_boss_transition_timer -= dt
		if _boss_transition_timer <= 0.0:
			_boss_transition_timer = 0.0
			_boss_state = BossState.PHASE_2
			finished_transition = true
			boss_enrage_completed.emit(_boss_awakening_form, _boss_awakening_title)
	elif _boss_state == BossState.STAGGERED:
		_boss_stagger_timer -= dt
		if _boss_stagger_timer <= 0.0:
			_boss_stagger_timer = 0.0
			_boss_stagger = 0.0
			_boss_max_stagger = roundf(minf(_boss_base_max_stagger * 2.0, _boss_max_stagger * 1.15))
			_boss_state = BossState.PHASE_2 if _boss_phase2_triggered else BossState.PHASE_1
			recovered_stagger = true
			boss_stagger_recovered.emit(_boss_max_stagger)
	else:
		_boss_since_last_hit_t += dt
		if _boss_since_last_hit_t >= STAGGER_DECAY_IDLE_DELAY and _boss_stagger > 0.0:
			_boss_stagger = maxf(0.0, _boss_stagger - STAGGER_DECAY_PER_SEC * dt)

		if live_target_pos.is_finite():
			_boss_last_target_pos = live_target_pos

		# Spawn any delayed queued raid pattern telegraphs (e.g., TRIPLE_BARRAGE shots 2 & 3 or Phase 2 followups)
		if not _boss_pending_telegraphs.is_empty():
			var still_pending: Array[Dictionary] = []
			for pend in _boss_pending_telegraphs:
				var p_copy := pend.duplicate(true)
				var rem_delay := float(p_copy.get("delay", 0.0)) - dt
				if rem_delay <= 0.0:
					var spec: Dictionary = (p_copy.get("spec", {}) as Dictionary).duplicate(true)
					var s_origin: Vector3 = p_copy.get("origin", Vector3.ZERO)
					if bool(p_copy.get("track_live", false)):
						var base_t := live_target_pos if live_target_pos.is_finite() else (p_copy.get("fallback_pos", _boss_last_target_pos) as Vector3)
						var hx := float(p_copy.get("arena_half_x", 23.0))
						var hz := float(p_copy.get("arena_half_z", 17.5))
						s_origin = _clamp_arena_xz(base_t, 2.8, hx, hz)
					spec["origin"] = s_origin
					var activated := _activate_telegraph_entry(spec)
					spawned.append(activated)
				else:
					p_copy["delay"] = rem_delay
					still_pending.append(p_copy)
			_boss_pending_telegraphs = still_pending

		var remaining: Array[Dictionary] = []
		for tel in _boss_active_telegraphs:
			var next_t := tel.duplicate(true)
			next_t["elapsed"] = float(next_t["elapsed"]) + dt
			var charge_s := maxf(0.1, float(next_t["charge_sec"]))
			next_t["progress"] = clampf(float(next_t["elapsed"]) / charge_s, 0.0, 1.0)
			if float(next_t["elapsed"]) >= charge_s:
				next_t["triggered"] = true
				detonated.append(next_t)
				boss_telegraph_detonated.emit(next_t)
			else:
				remaining.append(next_t)
		_boss_active_telegraphs = remaining
		if _boss_active_telegraphs.is_empty() and _boss_pending_telegraphs.is_empty():
			_boss_active_pattern = ""

	return {
		"boss_state": get_boss_state(),
		"detonated_telegraphs": detonated,
		"spawned_telegraphs": spawned,
		"recovered_stagger": recovered_stagger,
		"finished_transition": finished_transition,
		"phase2_callout": _boss_phase2_callout if (_boss_phase >= 2 or finished_transition) else "",
		"counter_bonus_mp": _boss_counter_bonus_mp,
		"archetype_tip": _boss_archetype_tip,
	}


static func _clamp_arena_xz(pos: Vector3, margin: float, half_x: float, half_z: float) -> Vector3:
	var lx := maxf(2.0, half_x - margin)
	var lz := maxf(2.0, half_z - margin)
	return Vector3(clampf(pos.x, -lx, lx), 0.0, clampf(pos.z, -lz, lz))


func _activate_telegraph_entry(spec: Dictionary) -> Dictionary:
	_boss_telegraph_seq += 1
	var dir_v: Vector3 = spec.get("dir", Vector3.LEFT)
	dir_v.y = 0.0
	var dir_n := dir_v.normalized() if dir_v.length_squared() > 0.0001 else Vector3.LEFT
	var tel := {
		"uid": _boss_telegraph_seq,
		"id": str(spec.get("id", "telegraph")),
		"pattern": str(spec.get("pattern", "")),
		"label": str(spec.get("label", "위험 장판")),
		"shape": str(spec.get("shape", "circle")),
		"origin": spec.get("origin", Vector3.ZERO),
		"dir": dir_n,
		"radius": float(spec.get("radius", 3.5)),
		"length": float(spec.get("length", 10.0)),
		"width": float(spec.get("width", 2.2)),
		"charge_sec": snappedf(float(spec.get("charge_sec", 1.4)), 0.01),
		"elapsed": 0.0,
		"progress": 0.0,
		"damage": roundf(float(spec.get("damage", 13.0))),
		"hitstun": snappedf(minf(float(spec.get("hitstun", 0.65)), CHALLENGE_SANITIZER.MAX_BOSS_TELEGRAPH_DISABLE_SEC), 0.01),
		"breaks_guard": bool(spec.get("breaks_guard", false)),
		"homing": 0.0,
		"kb_horiz": float(spec.get("kb_horiz", 12.0)),
		"color": spec.get("color", Color(1.0, 0.25, 0.12)),
		"safezone_ratio": snappedf(float(spec.get("safezone_ratio", 0.32)), 0.01),
		"punish_recovery_sec": snappedf(maxf(CHALLENGE_SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, float(spec.get("punish_recovery_sec", 0.85))), 0.01),
		"quake_fx": bool(spec.get("quake_fx", false)),
		"counter_window": true,
		"interrupt_mult": TELEGRAPH_INTERRUPT_STAGGER_MULT,
		"triggered": false,
	}
	_boss_active_telegraphs.append(tel)
	boss_telegraph_started.emit(tel)
	return tel.duplicate(true)


## Executes one of the 4 dedicated Raid Boss Patterns (COLOSSAL_CLEAVE, LEAP_SLAM, TRIPLE_BARRAGE, CATACLYSM_SAFEZONE).
func start_boss_raid_pattern(
	origin: Vector3,
	target_pos: Vector3,
	pattern_override: int = -1,
	arena_half_x: float = 23.0,
	arena_half_z: float = 17.5
) -> Dictionary:
	if not (_boss_state in [BossState.PHASE_1, BossState.PHASE_2]):
		return {}

	var pat_idx: int = clampi(pattern_override, 0, 3) if pattern_override >= 0 else (_boss_pattern_cursor % 4)
	if pattern_override < 0:
		_boss_pattern_cursor += 1
	else:
		_boss_pattern_cursor = (pat_idx + 1) % 4

	var pat_name := boss_pattern_to_str(pat_idx)
	_boss_active_pattern = pat_name
	_boss_pending_telegraphs.clear()

	var to_tgt := target_pos - origin
	to_tgt.y = 0.0
	var dir := to_tgt.normalized() if to_tgt.length_squared() > 0.001 else Vector3.LEFT
	_boss_last_target_pos = target_pos
	_boss_last_target_dir = dir

	var p2 := (_boss_phase >= 2)
	var spd_mult := 0.84 if p2 else 1.0
	var dmg_mult := _boss_phase2_atk_mult if p2 else 1.0
	var eff_scale := get_effective_boss_scale()

	# Challenge Campaign Specialized Giant Boss Kits (Whitebeard Quake, Kaido Emperor, Susanoo Itachi)
	if CHALLENGE_PATTERNS.has_kit(_boss_kit_id):
		var kit_spec := CHALLENGE_PATTERNS.build_pattern_spec(
			_boss_kit_id,
			pat_idx,
			_boss_name,
			origin,
			target_pos,
			p2,
			eff_scale,
			_boss_phase2_atk_mult,
			arena_half_x,
			arena_half_z
		)
		if not kit_spec.is_empty():
			var kit_pat_name := str(kit_spec.get("pattern", pat_name))
			_boss_active_pattern = kit_pat_name
			var kit_punish := maxf(CHALLENGE_SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, float(kit_spec.get("punish_recovery_sec", 0.90)))
			_boss_last_punish_recovery_sec = kit_punish
			var kit_spawned: Array[Dictionary] = []
			for imm_raw in kit_spec.get("immediate_telegraphs", []):
				if imm_raw is Dictionary:
					kit_spawned.append(_activate_telegraph_entry(imm_raw as Dictionary))
			for pend_raw in kit_spec.get("pending_telegraphs", []):
				if pend_raw is Dictionary:
					_boss_pending_telegraphs.append((pend_raw as Dictionary).duplicate(true))
			var kit_result := {
				"pattern": kit_pat_name,
				"pattern_enum": pat_idx,
				"boss_kit_id": _boss_kit_id,
				"duration": float(kit_spec.get("duration", 1.5)),
				"punish_recovery_sec": snappedf(kit_punish, 0.01),
				"leap": bool(kit_spec.get("leap", false)),
				"leap_target": kit_spec.get("leap_target", Vector3.ZERO),
				"leap_duration": float(kit_spec.get("leap_duration", 0.0)),
				"safezone_center": kit_spec.get("safezone_center", Vector3.ZERO),
				"safezone_radius": float(kit_spec.get("safezone_radius", 0.0)),
				"phase2_callout": _boss_phase2_callout if p2 else "",
				"counter_bonus_mp": snappedf(_boss_counter_bonus_mp, 0.1),
				"counter_cdr_sec": snappedf(_boss_counter_cdr_sec, 0.01),
				"stagger_reward_mult": snappedf(_boss_stagger_reward_mult, 0.01),
				"archetype_tip": _boss_archetype_tip,
				"pattern_tip": str(kit_spec.get("pattern_tip", "")),
				"telegraphs": kit_spawned,
			}
			boss_pattern_started.emit(kit_pat_name, kit_result.duplicate(true))
			return kit_result

	var base_col: Color = Color(1.0, 0.25, 0.12)
	if not _boss_telegraph_defs.is_empty():
		base_col = _boss_telegraph_defs[0].get("color", base_col)

	var spawned_now: Array[Dictionary] = []
	var pattern_tip := _get_pattern_tactical_tip(pat_idx, p2)
	var default_punish := 0.85 if not p2 else 0.75
	_boss_last_punish_recovery_sec = default_punish
	var result := {
		"pattern": pat_name,
		"pattern_enum": pat_idx,
		"duration": 1.5,
		"punish_recovery_sec": default_punish,
		"leap": false,
		"leap_target": Vector3.ZERO,
		"leap_duration": 0.0,
		"safezone_center": Vector3.ZERO,
		"safezone_radius": 0.0,
		"phase2_callout": _boss_phase2_callout if p2 else "",
		"counter_bonus_mp": snappedf(_boss_counter_bonus_mp, 0.1),
		"counter_cdr_sec": snappedf(_boss_counter_cdr_sec, 0.01),
		"stagger_reward_mult": snappedf(_boss_stagger_reward_mult, 0.01),
		"archetype_tip": _boss_archetype_tip,
		"pattern_tip": pattern_tip,
		"telegraphs": spawned_now,
	}

	match pat_idx:
		BossPattern.COLOSSAL_CLEAVE:
			var charge_s := snappedf(1.42 * spd_mult, 0.01)
			var cleave_rad := snappedf(maxf(8.2, 3.85 * eff_scale), 0.1)
			var cleave_dmg := roundf(13.0 * dmg_mult)
			var cone_tel := _activate_telegraph_entry({
				"id": "raid_colossal_cleave",
				"pattern": pat_name,
				"label": "거대 호형 강타 · %s" % _boss_name,
				"shape": "cone",
				"origin": Vector3(origin.x, 0.0, origin.z),
				"dir": dir,
				"radius": cleave_rad,
				"charge_sec": charge_s,
				"damage": cleave_dmg,
				"kb_horiz": 15.0,
				"color": base_col,
			})
			spawned_now.append(cone_tel)
			if p2:
				_boss_pending_telegraphs.append({
					"delay": 0.34,
					"track_live": false,
					"origin": Vector3(origin.x, 0.0, origin.z),
					"spec": {
						"id": "raid_colossal_cleave_wave",
						"pattern": pat_name,
						"label": "광폭화 충격파 일섬!",
						"shape": "line",
						"origin": Vector3(origin.x, 0.0, origin.z),
						"dir": dir,
						"length": 15.0,
						"width": 3.0,
						"charge_sec": 1.05,
						"damage": roundf(12.0 * dmg_mult),
						"kb_horiz": 16.0,
						"color": base_col.lerp(Color(1.0, 0.55, 0.12), 0.35),
					},
				})
				result["duration"] = maxf(charge_s, 1.39)
			else:
				result["duration"] = charge_s

		BossPattern.LEAP_SLAM:
			var slam_pos := _clamp_arena_xz(target_pos, 3.6, arena_half_x, arena_half_z)
			var charge_s := snappedf(1.52 * spd_mult, 0.01)
			var slam_rad := 6.4 if not p2 else 7.4
			var slam_dmg := roundf(15.0 * dmg_mult)
			var slam_tel := _activate_telegraph_entry({
				"id": "raid_leap_slam",
				"pattern": pat_name,
				"label": "도약 대지 분쇄!!",
				"shape": "circle",
				"origin": slam_pos,
				"dir": dir,
				"radius": slam_rad,
				"charge_sec": charge_s,
				"damage": slam_dmg,
				"kb_horiz": 16.5,
				"color": Color(1.0, 0.32, 0.08),
			})
			spawned_now.append(slam_tel)
			if p2:
				_boss_pending_telegraphs.append({
					"delay": 0.44,
					"track_live": false,
					"origin": slam_pos,
					"spec": {
						"id": "raid_leap_aftershock",
						"pattern": pat_name,
						"label": "대지 붕괴 여진 링!",
						"shape": "ring",
						"origin": slam_pos,
						"dir": dir,
						"radius": 10.6,
						"charge_sec": 1.32,
						"damage": roundf(12.0 * dmg_mult),
						"kb_horiz": 15.5,
						"color": Color(0.95, 0.18, 0.52),
					},
				})
			result["duration"] = charge_s
			result["leap"] = true
			result["leap_target"] = slam_pos
			result["leap_duration"] = charge_s

		BossPattern.TRIPLE_BARRAGE:
			var interval := 0.36 if p2 else 0.45
			var charge_s := snappedf(1.15 * spd_mult, 0.01)
			var p1_pos := _clamp_arena_xz(target_pos, 2.8, arena_half_x, arena_half_z)
			var p2_pos := _clamp_arena_xz(target_pos + dir * 2.8, 2.8, arena_half_x, arena_half_z)
			var p3_pos := _clamp_arena_xz(target_pos + dir * 5.6, 2.8, arena_half_x, arena_half_z)
			var shot1 := _activate_telegraph_entry({
				"id": "raid_barrage_1",
				"pattern": pat_name,
				"label": "3연속 포격 · 1탄!",
				"shape": "circle",
				"origin": p1_pos,
				"dir": dir,
				"radius": 3.8,
				"charge_sec": charge_s,
				"damage": roundf(10.0 * dmg_mult),
				"kb_horiz": 12.5,
				"color": Color(1.0, 0.48, 0.12),
			})
			spawned_now.append(shot1)
			_boss_pending_telegraphs.append({
				"delay": interval,
				"track_live": true,
				"fallback_pos": p2_pos,
				"arena_half_x": arena_half_x,
				"arena_half_z": arena_half_z,
				"spec": {
					"id": "raid_barrage_2",
					"pattern": pat_name,
					"label": "3연속 포격 · 2탄!",
					"shape": "circle",
					"dir": dir,
					"radius": 4.1,
					"charge_sec": charge_s,
					"damage": roundf(11.0 * dmg_mult),
					"kb_horiz": 13.5,
					"color": Color(1.0, 0.32, 0.14),
				},
			})
			_boss_pending_telegraphs.append({
				"delay": interval * 2.0,
				"track_live": true,
				"fallback_pos": p3_pos,
				"arena_half_x": arena_half_x,
				"arena_half_z": arena_half_z,
				"spec": {
					"id": "raid_barrage_3",
					"pattern": pat_name,
					"label": "3연속 포격 · 3탄 (대폭발)!",
					"shape": "circle",
					"dir": dir,
					"radius": 4.7 if not p2 else 5.2,
					"charge_sec": charge_s,
					"damage": roundf(13.0 * dmg_mult),
					"kb_horiz": 15.5,
					"color": Color(0.95, 0.14, 0.32),
				},
			})
			result["duration"] = snappedf(interval * 2.0 + charge_s, 0.01)

		BossPattern.CATACLYSM_SAFEZONE:
			var cat_center := _clamp_arena_xz(origin, 5.0, arena_half_x, arena_half_z)
			var charge_s := snappedf(2.00 * spd_mult, 0.01)
			var cat_rad := 12.6 if not p2 else 14.2
			var cat_dmg := roundf(16.0 * dmg_mult)
			var ring_tel := _activate_telegraph_entry({
				"id": "raid_cataclysm_safezone",
				"pattern": pat_name,
				"label": "전장 대재앙 · 보스 발밑 안전지대!!",
				"shape": "ring",
				"origin": cat_center,
				"dir": dir,
				"radius": cat_rad,
				"charge_sec": charge_s,
				"damage": cat_dmg,
				"kb_horiz": 17.5,
				"color": Color(0.76, 0.16, 0.96),
			})
			spawned_now.append(ring_tel)
			if p2:
				_boss_pending_telegraphs.append({
					"delay": 0.65,
					"track_live": false,
					"origin": cat_center,
					"spec": {
						"id": "raid_cataclysm_cross",
						"pattern": pat_name,
						"label": "광폭화 차원 열선!",
						"shape": "line",
						"origin": cat_center,
						"dir": dir,
						"length": 16.0,
						"width": 2.8,
						"charge_sec": 1.15,
						"damage": roundf(11.0 * dmg_mult),
						"kb_horiz": 14.5,
						"color": Color(1.0, 0.24, 0.45),
					},
				})
			result["duration"] = charge_s
			result["safezone_center"] = cat_center
			result["safezone_radius"] = snappedf(cat_rad * 0.32, 0.01)

	result["telegraphs"] = spawned_now
	boss_pattern_started.emit(pat_name, result.duplicate(true))
	return result


## Spawns a boss floor telegraph hazard from the boss's configured pattern pool.
func spawn_boss_telegraph(origin: Vector3, target_pos: Vector3, pattern_index: int = -1) -> Dictionary:
	if not (_boss_state in [BossState.PHASE_1, BossState.PHASE_2]):
		return {}
	var eligible: Array[Dictionary] = []
	for t in _boss_telegraph_defs:
		if int(t.get("phase_min", 1)) <= _boss_phase:
			eligible.append(t)
	if eligible.is_empty():
		return {}

	var idx := pattern_index if (pattern_index >= 0 and pattern_index < eligible.size()) else (_boss_telegraph_seq % eligible.size())
	var spec: Dictionary = eligible[idx]

	var to_tgt := target_pos - origin
	to_tgt.y = 0.0
	var dir := to_tgt.normalized() if to_tgt.length_squared() > 0.001 else Vector3.LEFT
	var charge_sec := float(spec.get("charge_sec", 1.4)) * (0.85 if _boss_phase >= 2 else 1.0)
	return _activate_telegraph_entry({
		"id": str(spec.get("id", "telegraph")),
		"pattern": str(spec.get("pattern", "")),
		"label": str(spec.get("label", "위험 장판")),
		"shape": str(spec.get("shape", "circle")),
		"origin": origin if str(spec.get("anchor", "self")) == "self" else target_pos,
		"dir": dir,
		"radius": float(spec.get("radius", 3.5)),
		"length": float(spec.get("length", 10.0)),
		"width": float(spec.get("width", 2.2)),
		"charge_sec": charge_sec,
		"damage": roundf(float(spec.get("damage", 13.0)) * (_boss_phase2_atk_mult if _boss_phase >= 2 else 1.0)),
		"kb_horiz": float(spec.get("kb_horiz", 12.0)),
		"color": spec.get("color", Color(1.0, 0.25, 0.12)),
	})


## Returns a complete snapshot of the active Boss state for HUD / AI / VFX binding.
func get_boss_state() -> Dictionary:
	return {
		"id": _boss_id,
		"name": _boss_name,
		"boss_kit_id": _boss_kit_id,
		"challenge_character_id": _boss_challenge_character_id,
		"punish_recovery_sec": snappedf(_boss_last_punish_recovery_sec, 0.01),
		"state": _boss_state,
		"state_name": _boss_state_to_str(_boss_state),
		"phase": _boss_phase,
		"hp": snappedf(_boss_hp, 0.1),
		"max_hp": snappedf(_boss_max_hp, 0.1),
		"hp_ratio": clampf(_boss_hp / maxf(_boss_max_hp, 1.0), 0.0, 1.0),
		"stagger": snappedf(_boss_stagger, 0.1),
		"max_stagger": snappedf(_boss_max_stagger, 0.1),
		"stagger_ratio": clampf(_boss_stagger / maxf(_boss_max_stagger, 1.0), 0.0, 1.0),
		"is_staggered": _boss_state == BossState.STAGGERED,
		"is_phase2": _boss_phase >= 2,
		"is_invulnerable": _boss_state == BossState.PHASE_TRANSITION,
		"is_enrage_telegraph": _boss_state == BossState.PHASE_TRANSITION,
		"stagger_timer": snappedf(_boss_stagger_timer, 0.01),
		"transition_timer": snappedf(_boss_transition_timer, 0.01),
		"transition_duration": snappedf(_boss_transition_duration, 0.01),
		"enrage_telegraph_ratio": snappedf(get_enrage_telegraph_ratio(), 0.001),
		"enrage_radius": _boss_enrage_radius,
		"enrage_damage": _boss_enrage_damage,
		"enrage_kb": _boss_enrage_kb,
		"boss_scale": snappedf(_boss_scale, 0.01),
		"phase2_scale_mult": snappedf(_boss_phase2_scale_mult, 0.01),
		"effective_boss_scale": get_effective_boss_scale(),
		"active_pattern": _boss_active_pattern,
		"pattern_cursor": _boss_pattern_cursor,
		"pending_telegraph_count": _boss_pending_telegraphs.size(),
		"stagger_count": _boss_stagger_count,
		"boss_stagger_count": _boss_stagger_count,
		"telegraph_interrupt_count": _boss_telegraph_interrupt_count,
		"boss_defeated": _boss_defeated_flag or _boss_state == BossState.DEFEATED,
		"awakening_form": _boss_awakening_form if _boss_phase >= 2 else "",
		"awakening_title": _boss_awakening_title if _boss_phase >= 2 else "",
		"phase2_callout": _boss_phase2_callout,
		"archetype_tip": _boss_archetype_tip,
		"stagger_damage_mult": snappedf(_boss_stagger_dmg_mult, 0.01),
		"stagger_reward_mult": snappedf(_boss_stagger_reward_mult, 0.01),
		"counter_bonus_mp": snappedf(_boss_counter_bonus_mp, 0.1),
		"counter_cdr_sec": snappedf(_boss_counter_cdr_sec, 0.01),
		"consecutive_stagger_count": _boss_consecutive_stagger_count,
		"triple_stagger_achieved": _boss_triple_stagger_achieved,
		"counter_mp_recovered_total": snappedf(_boss_counter_mp_recovered_total, 0.1),
		"counter_cdr_total_sec": snappedf(_boss_counter_cdr_total_sec, 0.01),
		"atk_mult": _boss_phase2_atk_mult if _boss_phase >= 2 else 1.0,
		"telegraphs": _boss_active_telegraphs.duplicate(true),
	}


## Returns Wave 5 role-aware PVE raid tactical advice for close / mid / ranged archetypes.
static func get_archetype_raid_advice(acc_id_or_archetype: Variant) -> Dictionary:
	var arch := "mid"
	if typeof(acc_id_or_archetype) == TYPE_INT or typeof(acc_id_or_archetype) == TYPE_FLOAT:
		arch = CSD.get_mercenary_archetype(int(acc_id_or_archetype))
	else:
		var s := str(acc_id_or_archetype).strip_edges().to_lower()
		if s in ["close", "mid", "ranged"]:
			arch = s
	match arch:
		"close":
			return {
				"archetype": "close",
				"base_hp": 108.0,
				"stagger_role": "선봉 브레이커 (0.88x 빠른 선딜 · 가드 반격 스태거 주력)",
				"ukemi_tip": "낙법(0.65s 무적 +5MP) 후 초근접 미세 락온으로 즉시 3~4타 스태거 압박!",
				"elevated_tip": "도약/대재앙 장판 시 2층 발코니로 우회 후 Z+XC(16~20뎀 하이퍼아머) 카운터 낙하!",
			}
		"ranged":
			return {
				"archetype": "ranged",
				"base_hp": 92.0,
				"stagger_role": "고지대 화력·카운터 저격수 (원거리 MP +35% 소모 → 카운터 +MP 회복 필수)",
				"ukemi_tip": "피격 시 0.65s 낙법 무적(+5MP)으로 2층(2.70m) 안전 거리를 즉시 확보하라!",
				"elevated_tip": "2층 고지대에서 Z 록온 Z+X(선딜 단축)로 장판 중 보스를 저격해 +26~32 MP 환급 확보!",
			}
		_:
			return {
				"archetype": "mid",
				"base_hp": 100.0,
				"stagger_role": "기동 연계 올라운더 (저스트·대시 캔슬 스태거 연계)",
				"ukemi_tip": "0.65s 낙법 구르기(+5MP) 직후 D+X/Z+XC로 텔레그래프 1.35x 카운터 적중!",
				"elevated_tip": "1층 난전 이탈 및 2층 고지대 추격을 오가며 연속 3스태거 공명을 노려라!",
			}


static func _get_pattern_tactical_tip(pat_idx: int, is_phase2: bool) -> String:
	var p2_prefix := "[P2 광폭] " if is_phase2 else ""
	match pat_idx:
		BossPattern.COLOSSAL_CLEAVE:
			return "%s전방 부채꼴 측면 대시 또는 가드 반격 → Z+XC 1.35x 카운터 브레이크!" % p2_prefix
		BossPattern.LEAP_SLAM:
			return "%s2층(2.70m) 발코니 점프 회피 또는 착지 후딜 0.88s 역습!" % p2_prefix
		BossPattern.TRIPLE_BARRAGE:
			return "%s3연속 포격: 0.65s 낙법 무적(+5MP) 이탈 중 강타로 전탄 캔슬!" % p2_prefix
		_:
			return "%s대재앙 링: 보스 발밑 0.32x 세이프존 돌입 또는 2층 피신 후 카운터!" % p2_prefix


# ==============================================================================
# 6. COMBAT MODIFIER HELPER, RUN METRICS & CLEAR RANK EVALUATOR (S / A / B / C)
# ==============================================================================

## Computes player hit damage and lifesteal after applying all active roguelite buffs.
func compute_player_hit_damage(
	base_damage: float,
	target_hp_ratio: float = 1.0,
	is_air: bool = false,
	is_special: bool = false,
	is_counter: bool = false,
	combo_count: int = 0,
	force_crit: bool = false
) -> Dictionary:
	var mods := get_aggregated_modifiers()
	var mult := float(mods["atk_mult"])
	if is_air:
		mult *= float(mods["air_damage_mult"])
	if is_special:
		mult *= float(mods["special_damage_mult"])
	if is_counter:
		mult *= float(mods["counter_damage_mult"])
	if target_hp_ratio <= 0.40:
		mult *= (1.0 + float(mods["execute_damage_bonus"]))

	var crit_p := float(mods["crit_chance"])
	if combo_count >= 5 and crit_p > 0.0:
		crit_p = clampf(crit_p + 0.08, 0.0, 0.90)
	var is_crit := force_crit or (crit_p > 0.0 and _rng.randf() < crit_p)
	if is_crit:
		mult *= float(mods["crit_damage_mult"])

	var final_dmg := maxf(0.0, base_damage) * mult
	var heal_hp := final_dmg * float(mods["lifesteal_pct"])
	return {
		"damage": snappedf(final_dmg, 0.01),
		"lifesteal_heal": snappedf(heal_hp, 0.01),
		"is_crit": is_crit,
		"total_mult": snappedf(mult, 0.001),
	}


## Records incremental combat metrics during an active PVE run.
func record_combat_metrics(elapsed_delta: float, damage_taken_delta: float = 0.0, combo_now: int = 0, ko_delta: int = 0) -> void:
	run_elapsed_sec += maxf(0.0, elapsed_delta)
	run_damage_taken += maxf(0.0, damage_taken_delta)
	run_max_combo = maxi(run_max_combo, maxi(0, combo_now))
	run_ko_count += maxi(0, ko_delta)


## Evaluates S / A / B / C clear rank and reward multipliers from run performance.
func evaluate_run_rank(
	elapsed_sec: float,
	damage_taken: float,
	max_combo: int,
	ko_count: int,
	par_time_sec: float = DEFAULT_PAR_TIME_SEC,
	boss_staggers: int = 0,
	telegraph_interrupts: int = 0,
	boss_was_defeated: bool = false
) -> Dictionary:
	var clean_elapsed := maxf(0.0, elapsed_sec)
	var clean_dmg := maxf(0.0, damage_taken)
	var clean_combo := maxi(0, max_combo)
	var clean_ko := maxi(0, ko_count)
	var clean_par := maxf(10.0, par_time_sec)
	var clean_staggers := maxi(0, boss_staggers)
	var clean_interrupts := maxi(0, telegraph_interrupts)

	var time_ratio := clean_elapsed / clean_par
	var time_score := 400.0 if time_ratio <= 0.75 else clampf(400.0 - (time_ratio - 0.75) * 260.0, 60.0, 400.0)
	var survival_score := clampf(300.0 - clean_dmg * 1.1, 0.0, 300.0)
	var combo_score := clampf(float(clean_combo) * 10.0, 0.0, 200.0)
	var ko_score := clampf(float(clean_ko) * 16.0, 0.0, 140.0)
	var triple_bonus := 20.0 if clean_staggers >= TRIPLE_STAGGER_THRESHOLD else 0.0
	var technique_score := clampf(float(clean_staggers) * 20.0 + float(clean_interrupts) * 35.0 + triple_bonus, 0.0, 160.0)

	var total_score := int(roundf(time_score + survival_score + combo_score + ko_score + technique_score))
	var rank := "C"
	if total_score >= int(RANK_THRESHOLDS["S"]):
		rank = "S"
	elif total_score >= int(RANK_THRESHOLDS["A"]):
		rank = "A"
	elif total_score >= int(RANK_THRESHOLDS["B"]):
		rank = "B"

	var reward_cfg: Dictionary = RANK_REWARDS[rank]
	return {
		"rank": rank,
		"score": total_score,
		"reward_mult": float(reward_cfg["reward_mult"]),
		"gold_mult": float(reward_cfg["gold_mult"]),
		"exp_mult": float(reward_cfg["exp_mult"]),
		"grade_title": str(reward_cfg["title"]),
		"breakdown": {
			"time_score": int(roundf(time_score)),
			"survival_score": int(roundf(survival_score)),
			"combo_score": int(roundf(combo_score)),
			"ko_score": int(roundf(ko_score)),
			"technique_score": int(roundf(technique_score)),
			"triple_stagger_bonus": int(triple_bonus),
		},
		"inputs": {
			"elapsed_sec": snappedf(clean_elapsed, 0.01),
			"damage_taken": snappedf(clean_dmg, 0.1),
			"max_combo": clean_combo,
			"ko_count": clean_ko,
			"par_time_sec": clean_par,
			"boss_stagger_count": clean_staggers,
			"telegraph_interrupt_count": clean_interrupts,
			"triple_stagger_achieved": clean_staggers >= TRIPLE_STAGGER_THRESHOLD,
			"boss_defeated": boss_was_defeated,
		},
	}


## Finalizes the active run, computing rank evaluation and emitting run_completed.
func finish_run(cleared: bool, override_elapsed_sec: float = -1.0) -> Dictionary:
	var final_elapsed := override_elapsed_sec if override_elapsed_sec >= 0.0 else run_elapsed_sec
	var par := DEFAULT_PAR_TIME_SEC
	if active_mode == PveMode.STORY_CHALLENGE:
		var ch := get_chapter(active_run_id)
		par = float(ch.get("par_time_sec", DEFAULT_PAR_TIME_SEC))
	elif active_mode == PveMode.TIME_ATTACK:
		var ch := get_chapter(active_run_id)
		par = float(ch.get("par_time_sec", DEFAULT_PAR_TIME_SEC)) * 0.80
	elif active_mode == PveMode.BOSS_RAID:
		var raid := get_boss_raid_preset(active_run_id)
		par = float(raid.get("par_time_sec", 110.0))
	elif active_mode == PveMode.CHALLENGE_CAMPAIGN:
		var camp := get_challenge_campaign(active_run_id)
		par = float(camp.get("par_time_sec", 620.0))
	elif active_mode == PveMode.ENDLESS_TOWER:
		par = 65.0 + float(current_floor) * 20.0

	var eval := evaluate_run_rank(
		final_elapsed,
		run_damage_taken,
		run_max_combo,
		run_ko_count,
		par,
		_boss_stagger_count,
		_boss_telegraph_interrupt_count,
		_boss_defeated_flag or _boss_state == BossState.DEFEATED
	)
	if not cleared:
		eval["rank"] = "C"
		eval["reward_mult"] = 0.50
		eval["gold_mult"] = 0.50
		eval["exp_mult"] = 0.60
		eval["grade_title"] = "재도전 필요"

	var has_stagger_or_break := (_boss_stagger_count > 0 or _boss_telegraph_interrupt_count > 0)
	var run_stagger_reward_mult := snappedf(_boss_stagger_reward_mult if has_stagger_or_break else 1.0, 0.01)

	var summary := {
		"cleared": cleared,
		"mode": active_mode,
		"run_id": active_run_id,
		"party_size": active_party_size,
		"reached_wave": current_wave,
		"reached_floor": current_floor,
		"elapsed_sec": snappedf(final_elapsed, 0.01),
		"damage_taken": snappedf(run_damage_taken, 0.1),
		"max_combo": run_max_combo,
		"ko_count": run_ko_count,
		"boss_id": _boss_id,
		"boss_name": _boss_name,
		"boss_phase_reached": _boss_phase,
		"boss_stagger_count": _boss_stagger_count,
		"consecutive_stagger_count": _boss_consecutive_stagger_count,
		"triple_stagger_achieved": _boss_triple_stagger_achieved,
		"telegraph_interrupt_count": _boss_telegraph_interrupt_count,
		"stagger_reward_mult": run_stagger_reward_mult,
		"counter_mp_recovered_total": snappedf(_boss_counter_mp_recovered_total, 0.1),
		"counter_cdr_total_sec": snappedf(_boss_counter_cdr_total_sec, 0.01),
		"phase2_callout": _boss_phase2_callout,
		"archetype_tip": _boss_archetype_tip,
		"boss_defeated": _boss_defeated_flag or _boss_state == BossState.DEFEATED,
		"active_buffs": get_active_buffs(),
		"buff_pick_history": _buff_pick_history.duplicate(),
		"modifiers": get_aggregated_modifiers(),
		"rank_result": eval,
	}
	run_active = false
	run_completed.emit(summary)
	return summary


# ==============================================================================
# INTERNAL DATA BUILDERS & HELPERS
# ==============================================================================

static func _boss_state_to_str(st: BossState) -> String:
	match st:
		BossState.PHASE_1:
			return "PHASE_1"
		BossState.PHASE_TRANSITION:
			return "PHASE_TRANSITION"
		BossState.PHASE_2:
			return "PHASE_2"
		BossState.STAGGERED:
			return "STAGGERED"
		BossState.DEFEATED:
			return "DEFEATED"
		_:
			return "INACTIVE"


static func _rarity_weight(rarity: String) -> float:
	match rarity:
		"Epic":
			return 0.55
		"Rare":
			return 0.85
		_:
			return 1.25


func _scale_wave_for_party(raw_wave: Dictionary, party_size: int) -> Dictionary:
	var wave := raw_wave.duplicate(true)
	if party_size <= 1:
		return wave
	var minion_hp_mult := 1.0 + 0.35 * float(party_size - 1)
	var atk_party_mult := 1.0 + 0.05 * float(party_size - 1)
	var scaled_enemies: Array[Dictionary] = []
	for e in wave.get("enemies", []):
		if not (e is Dictionary):
			continue
		var copy := (e as Dictionary).duplicate(true)
		if bool(copy.get("is_boss", false)):
			copy["hp"] = roundf(float(copy.get("hp", 175.0)) * (1.0 + 0.65 * float(party_size - 1)))
		else:
			copy["hp"] = roundf(float(copy.get("hp", 45.0)) * minion_hp_mult)
		copy["atk_mult"] = snappedf(float(copy.get("atk_mult", 1.0)) * atk_party_mult, 0.01)
		scaled_enemies.append(copy)
	wave["enemies"] = scaled_enemies
	return wave


static func _make_enemy(
	enemy_name: String,
	style_id: CSD.StyleId,
	acc_id: CSD.AccessoryId,
	hp: float,
	diff: String,
	spawn_pos: Vector3,
	atk_mult: float = 1.0,
	is_boss: bool = false,
	is_escort: bool = false,
	scale_mult: float = 1.0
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
		"scale_mult": scale_mult,
		"spawn_pos": spawn_pos,
	}


static func _make_telegraph(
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
	width: float = 2.2,
	kb_horiz: float = 13.0
) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"shape": shape,
		"radius": radius,
		"length": length,
		"width": width,
		"charge_sec": charge_sec,
		"damage": damage,
		"kb_horiz": kb_horiz,
		"color": color,
		"phase_min": phase_min,
		"anchor": anchor,
	}


static func _build_chapters() -> Array[Dictionary]:
	# Balanced to Worker 2A contract (Player HP 100, light 1.5-3, skill 4-6.5, ult ~12; Boss solo HP 140..210, pattern dmg 10..18)
	# Chapter 1: Sky Frontier Vanguard
	var ch1_waves: Array[Dictionary] = [
		{
			"wave": 1,
			"title": "홍련 선봉대 소탕",
			"stage": "SKY_ARENA",
			"gimmick": "없음 (기본 다대일 콤보 워밍업)",
			"enemies": [
				_make_enemy("홍련 수습 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 38.0, "EASY", Vector3(5.2, 0.35, -3.0), 0.72),
				_make_enemy("탄성 수습 격투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.RUBBER_FIST, 40.0, "EASY", Vector3(5.2, 0.35, 3.0), 0.72),
			],
			"boss_config": {},
		},
		{
			"wave": 2,
			"title": "질풍 검객과 공간 술사의 협공",
			"stage": "SKY_ARENA",
			"gimmick": "공간 왜곡 도약 배후 강습 주의",
			"enemies": [
				_make_enemy("천공 질풍 검객", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.WIND_KATANA, 54.0, "NORMAL", Vector3(5.8, 0.35, -3.4), 0.80),
				_make_enemy("공간 전술가", CSD.StyleId.ESPER, CSD.AccessoryId.OP_LAW, 50.0, "NORMAL", Vector3(5.8, 0.35, 3.4), 0.80),
			],
			"boss_config": {},
		},
		{
			"wave": 3,
			"title": "원소 집행관 전초선",
			"stage": "SKY_ARENA",
			"gimmick": "용암 화상 & 혹한 빙결 교차 공격",
			"enemies": [
				_make_enemy("마그마 집행관", CSD.StyleId.BRAWLER, CSD.AccessoryId.ADMIRAL_MAGMA, 68.0, "HARD", Vector3(6.0, 0.35, -3.6), 0.88),
				_make_enemy("빙결 집행관", CSD.StyleId.ESPER, CSD.AccessoryId.ADMIRAL_ICE, 64.0, "HARD", Vector3(6.0, 0.35, 3.6), 0.88),
			],
			"boss_config": {},
		},
		{
			"wave": 4,
			"title": "FINAL BOSS · 거대 진홍 검제",
			"stage": "SKY_ARENA",
			"gimmick": "2.20x 거대 레이드 · 4대 패턴 로테이션 & HP 50% 투기 파동 각성",
			"enemies": [
				_make_enemy("[BOSS] 진홍 검제", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.OP_SHANKS, 155.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.90, true, false, 2.20),
				_make_enemy("[호위] 홍련 화염 권투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.FLAME_GAUNTLET, 54.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.78, false, true),
			],
			"boss_config": {
				"id": "boss_shanks",
				"name": "거대 진홍 검제",
				"max_hp": 155.0,
				"max_stagger": 56.0,
				"stagger_duration": 4.5,
				"stagger_damage_mult": 1.65,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 26.0,
				"counter_cdr_sec": 2.2,
				"boss_scale": 2.20,
				"phase2_scale_mult": 1.13,
				"awakening_form": "haki_emperor",
				"awakening_title": "2페이즈 광폭화 · 진홍 천공섬!!",
				"phase2_callout": "진홍 검제 투기 폭발! 2층 석조 발코니로 우회 후 붉은 호형 강타(장판)를 Z+XC 카운터로 끊어라!",
				"archetype_tip": "근거리(108HP): 가드 반격으로 스태거 누적 · 중거리(100HP): D+X 연계 · 원거리(90~94HP): 2층 고지대 포킹 & 낙법(0.65s 무적)",
				"phase2_atk_mult": 1.15,
				"enrage_radius": 6.8,
				"enrage_damage": 14.0,
				"telegraphs": [
					_make_telegraph("shanks_haki_burst", "진홍 투기 위압 파동", "circle", 5.8, 1.35, 13.0, Color(0.95, 0.12, 0.25), 1, "self"),
					_make_telegraph("shanks_kamusari", "열공 일섬 · 진홍 참격", "line", 2.8, 1.25, 16.0, Color(1.0, 0.22, 0.28), 2, "self", 14.0, 3.0, 16.0),
				],
			},
		},
	]

	# Chapter 2: Crimson Citadel & Inferno Titan
	var ch2_waves: Array[Dictionary] = [
		{
			"wave": 1,
			"title": "중갑 화염단 선봉대",
			"stage": "SKY_ARENA",
			"gimmick": "중력 해머 슈퍼아머 돌파",
			"enemies": [
				_make_enemy("중갑 군단 해머병", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 50.0, "NORMAL", Vector3(5.4, 0.35, -3.2), 0.78),
				_make_enemy("홍련 화염 포격수", CSD.StyleId.SPY, CSD.AccessoryId.FLAME_GAUNTLET, 46.0, "NORMAL", Vector3(5.4, 0.35, 3.2), 0.78),
			],
			"boss_config": {},
		},
		{
			"wave": 2,
			"title": "신예 도전자 3인조 난입",
			"stage": "SKY_ARENA",
			"gimmick": "3인 동시 태그 압박",
			"enemies": [
				_make_enemy("탄성 스트라이커", CSD.StyleId.BRAWLER, CSD.AccessoryId.RUBBER_FIST, 56.0, "HARD", Vector3(5.8, 0.35, -4.0), 0.84),
				_make_enemy("공간 전술가", CSD.StyleId.ESPER, CSD.AccessoryId.OP_LAW, 52.0, "HARD", Vector3(6.6, 0.35, 0.0), 0.84),
				_make_enemy("천공 질풍 무사", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.WIND_KATANA, 55.0, "HARD", Vector3(5.8, 0.35, 4.0), 0.84),
			],
			"boss_config": {},
		},
		{
			"wave": 3,
			"title": "적월 성채 성문 방어선",
			"stage": "SKY_ARENA",
			"gimmick": "고방어 브레이크 요구 웨이브",
			"enemies": [
				_make_enemy("재앙의 중력 거인", CSD.StyleId.BRAWLER, CSD.AccessoryId.GRAVITY_HAMMER, 76.0, "HARD", Vector3(6.0, 0.35, -3.0), 0.90),
				_make_enemy("작열의 마그마 정예", CSD.StyleId.BRAWLER, CSD.AccessoryId.ADMIRAL_MAGMA, 72.0, "HARD", Vector3(6.0, 0.35, 3.0), 0.90),
			],
			"boss_config": {},
		},
		{
			"wave": 4,
			"title": "FINAL BOSS · 거대 폭염 투신",
			"stage": "SKY_ARENA",
			"gimmick": "2.50x 거대 투신 레이드 · 도약 분쇄 & 전장 대재앙 세이프존",
			"enemies": [
				_make_enemy("[BOSS] 폭염 투신", CSD.StyleId.BRAWLER, CSD.AccessoryId.OP_KAIDO, 205.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.96, true, false, 2.50),
				_make_enemy("[호위] 진홍 검제", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.OP_SHANKS, 62.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.82, false, true),
			],
			"boss_config": {
				"id": "boss_kaido",
				"name": "거대 폭염 투신",
				"max_hp": 205.0,
				"max_stagger": 68.0,
				"stagger_duration": 4.8,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 30.0,
				"counter_cdr_sec": 2.5,
				"boss_scale": 2.50,
				"phase2_scale_mult": 1.12,
				"awakening_form": "kaido_dragon",
				"awakening_title": "2페이즈 광폭화 · 폭염 투신 각성!!",
				"phase2_callout": "폭염 투신 코어 과열! 화염 직선포 & 대지 분쇄 장판 충전 시 Z+XC(16~20뎀) 카운터 브레이크로 격추하라!",
				"archetype_tip": "근거리(108HP): 도약 착지 0.88s 역습 · 중거리(100HP): 낙법(+5MP) 연속 포격 탈출 · 원거리(90~94HP): 2층/세이프존 활용",
				"phase2_atk_mult": 1.16,
				"enrage_radius": 7.4,
				"enrage_damage": 16.0,
				"telegraphs": [
					_make_telegraph("kaido_bolo_breath", "적열 · 화염 직선포", "line", 2.8, 1.45, 14.0, Color(1.0, 0.38, 0.08), 1, "self", 15.0, 3.2, 15.0),
					_make_telegraph("kaido_homuragumo", "적염 운석 낙하", "circle", 5.6, 1.50, 14.0, Color(0.96, 0.24, 0.12), 1, "target"),
					_make_telegraph("kaido_flaming_dragon", "폭염 대재앙 · 화염 폭풍 링", "ring", 12.6, 1.65, 17.0, Color(0.72, 0.18, 0.96), 2, "self", 14.0, 3.2, 18.0),
				],
			},
		},
	]

	# Chapter 3: Shadow Order & Astral Colossus
	var ch3_waves: Array[Dictionary] = [
		{
			"wave": 1,
			"title": "은빛 숲 정찰조 충돌",
			"stage": "SKY_ARENA",
			"gimmick": "고속 분신 & 섬광 도약 배후 이동",
			"enemies": [
				_make_enemy("섬광 뇌전 자객", CSD.StyleId.SPY, CSD.AccessoryId.LIGHTNING_CLAW, 48.0, "NORMAL", Vector3(5.4, 0.35, -3.2), 0.80),
				_make_enemy("회오리 기공 격투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.RASENGAN_SCROLL, 52.0, "NORMAL", Vector3(5.4, 0.35, 3.2), 0.80),
			],
			"boss_config": {},
		},
		{
			"wave": 2,
			"title": "뇌전과 그림자 암살조",
			"stage": "SKY_ARENA",
			"gimmick": "양면 암습(가드 방향 교란 주의)",
			"enemies": [
				_make_enemy("각인 뇌전 자객", CSD.StyleId.SPY, CSD.AccessoryId.LIGHTNING_CLAW, 60.0, "HARD", Vector3(5.8, 0.35, -3.6), 0.88),
				_make_enemy("그림자 암살자", CSD.StyleId.SPY, CSD.AccessoryId.LOL_ZED, 58.0, "HARD", Vector3(5.8, 0.35, 3.6), 0.88),
			],
			"boss_config": {},
		},
		{
			"wave": 3,
			"title": "중력 코어 · 반발 폭풍",
			"stage": "SKY_ARENA",
			"gimmick": "중력 흡인 인력 후 반발 폭풍 링아웃 콤보 (낙법 0.65s 무적 탈출)",
			"enemies": [
				_make_enemy("중력 심판관", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_PAIN, 84.0, "HARD", Vector3(6.2, 0.35, 0.0), 0.92),
				_make_enemy("폭풍 기공 투사", CSD.StyleId.BRAWLER, CSD.AccessoryId.RASENGAN_SCROLL, 64.0, "HARD", Vector3(5.4, 0.35, 4.0), 0.86),
			],
			"boss_config": {},
		},
		{
			"wave": 4,
			"title": "FINAL BOSS · 거신 아바타 환영 대사제",
			"stage": "SKY_ARENA",
			"gimmick": "2.35x 거신 보스 · 3연속 포격 & HP 50% 완성체 거신 아바타 강림",
			"enemies": [
				_make_enemy("[BOSS] 환영 대사제", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_ITACHI, 185.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.94, true, false, 2.35),
				_make_enemy("[호위] 중력 심판관", CSD.StyleId.ESPER, CSD.AccessoryId.NARUTO_PAIN, 60.0, "HARD", Vector3(6.0, 0.35, -4.8), 0.82, false, true),
			],
			"boss_config": {
				"id": "boss_itachi_susanoo",
				"name": "환영 대사제 · 거신 아바타",
				"max_hp": 185.0,
				"max_stagger": 62.0,
				"stagger_duration": 4.6,
				"stagger_damage_mult": 1.70,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 28.0,
				"counter_cdr_sec": 2.5,
				"boss_scale": 2.35,
				"phase2_scale_mult": 1.14,
				"awakening_form": "susanoo",
				"awakening_title": "2페이즈 광폭화 · 완성체 거신 아바타!!",
				"phase2_callout": "완성체 거신 아바타 전개! 심판의 대검 부채꼴 예고 시 강타/Z+XC 카운터로 3연속 포격까지 동시 캔슬하라!",
				"archetype_tip": "근거리(108HP): 호위 중력 심판관 우선 격파 · 중거리(100HP): Z+X 단축 선딜 견제 · 원거리(90~94HP): 2층 발코니로 암흑 화염 회피",
				"phase2_atk_mult": 1.18,
				"enrage_radius": 7.0,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_telegraph("itachi_amaterasu", "암흑 화염 지대", "circle", 5.2, 1.35, 13.0, Color(0.28, 0.14, 0.38), 1, "target"),
					_make_telegraph("itachi_totsuka", "거신 아바타 · 심판의 대검", "cone", 9.0, 1.50, 16.0, Color(1.0, 0.36, 0.08), 2, "self", 9.5, 4.5, 16.0),
				],
			},
		},
	]

	# Chapter 4: Dimensional Rift & Abyssal Blade Master
	var ch4_waves: Array[Dictionary] = [
		{
			"wave": 1,
			"title": "천공 & 광휘 기사단 척후대",
			"stage": "ROOFTOP_RING",
			"gimmick": "38m x 30m 4면 개방 옥상 아레나 · 에어본 + 레이저 연계",
			"enemies": [
				_make_enemy("질풍의 심연 검성", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.LOL_YASUO, 54.0, "NORMAL", Vector3(5.2, 0.35, -3.0), 0.84),
				_make_enemy("광휘의 프리즘 마도사", CSD.StyleId.ESPER, CSD.AccessoryId.LOL_LUX, 50.0, "NORMAL", Vector3(5.2, 0.35, 3.0), 0.84),
			],
			"boss_config": {},
		},
		{
			"wave": 2,
			"title": "그림자단 & 무투가 번지 협공",
			"stage": "ROOFTOP_RING",
			"gimmick": "폭풍 무투가 회전 발차기 링아웃 저격 경계!",
			"enemies": [
				_make_enemy("성운 그림자 암살자", CSD.StyleId.SPY, CSD.AccessoryId.LOL_ZED, 62.0, "HARD", Vector3(5.6, 0.35, -3.4), 0.90),
				_make_enemy("폭풍 무투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.LOL_LEESIN, 66.0, "HARD", Vector3(5.6, 0.35, 3.4), 0.92),
			],
			"boss_config": {},
		},
		{
			"wave": 3,
			"title": "차원 균열 수호자",
			"stage": "ROOFTOP_RING",
			"gimmick": "14m 관통 프리즘 광선 & 사이버 레이저 교차",
			"enemies": [
				_make_enemy("프리즘 마도사", CSD.StyleId.ESPER, CSD.AccessoryId.LOL_LUX, 70.0, "HARD", Vector3(5.8, 0.35, -3.4), 0.94),
				_make_enemy("사이버 오버드라이브", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.CYBER_BLADE, 68.0, "HARD", Vector3(5.8, 0.35, 3.4), 0.92),
				_make_enemy("심연 그림자 암살자", CSD.StyleId.SPY, CSD.AccessoryId.LOL_ZED, 62.0, "HARD", Vector3(6.8, 0.35, 0.0), 0.92),
			],
			"boss_config": {},
		},
		{
			"wave": 4,
			"title": "FINAL BOSS · 거신 심연의 검성",
			"stage": "ROOFTOP_RING",
			"gimmick": "2.15x 거대 초월 보스 · 2층 헬리데크(2.70m) 입체 공방 & 광폭화 팽창",
			"enemies": [
				_make_enemy("[BOSS] 심연의 검성", CSD.StyleId.WIND_SAMURAI, CSD.AccessoryId.LOL_YASUO, 195.0, "BOSS", Vector3(5.4, 0.35, 0.0), 0.96, true, false, 2.15),
				_make_enemy("[호위] 폭풍 무투가", CSD.StyleId.BRAWLER, CSD.AccessoryId.LOL_LEESIN, 64.0, "HARD", Vector3(6.0, 0.35, -4.6), 0.88, false, true),
			],
			"boss_config": {
				"id": "boss_yasuo_nightbringer",
				"name": "심연의 검성",
				"max_hp": 195.0,
				"max_stagger": 64.0,
				"stagger_duration": 4.4,
				"stagger_damage_mult": 1.75,
				"stagger_reward_mult": 1.35,
				"counter_bonus_mp": 32.0,
				"counter_cdr_sec": 2.8,
				"boss_scale": 2.15,
				"phase2_scale_mult": 1.14,
				"awakening_form": "lol_ascended",
				"awakening_title": "2페이즈 광폭화 · 심연의 검성 초월!!",
				"phase2_callout": "심연의 검성 초월 각성! 4면 개방 옥상에서 2층 헬리데크(2.70m)를 선점하고 차원 열선을 Z+XC로 역습하라!",
				"archetype_tip": "근거리(108HP): 호위 폭풍 무투가 링아웃 주의 · 중거리(100HP): 2층 헬리데크 왕복 회피 · 원거리(90~94HP): 카운터 +32MP 회수로 포격 유지",
				"phase2_atk_mult": 1.20,
				"enrage_radius": 6.8,
				"enrage_damage": 15.0,
				"telegraphs": [
					_make_telegraph("yasuo_night_tornado", "심연의 질풍 회오리", "circle", 5.4, 1.25, 13.0, Color(1.0, 0.30, 0.12), 1, "target"),
					_make_telegraph("yasuo_rift_spark", "차원 균열 · 천공 연참", "line", 2.8, 1.35, 17.0, Color(0.95, 0.25, 0.18), 2, "self", 14.5, 3.0, 17.5),
				],
			},
		},
	]

	return [
		{
			"id": "ch1_pirate_raid",
			"chapter_num": 1,
			"difficulty_tier": 1,
			"title": "Ch.1 홍련 선봉대 소탕 — 천공 항로의 관문",
			"subtitle": "홍련 선봉대 · 원소 집행단 · 거대 진홍 검제",
			"recommended_power": 100,
			"par_time_sec": 140.0,
			"stage": "SKY_ARENA",
			"waves": ch1_waves,
		},
		{
			"id": "ch2_kaido_descent",
			"chapter_num": 2,
			"difficulty_tier": 2,
			"title": "Ch.2 폭염 투신 강림 — 적월 성채 결전",
			"subtitle": "2.5x 거대 폭염 투신 레이드 · 용암 폭풍",
			"recommended_power": 180,
			"par_time_sec": 165.0,
			"stage": "SKY_ARENA",
			"waves": ch2_waves,
		},
		{
			"id": "ch3_akatsuki_susanoo",
			"chapter_num": 3,
			"difficulty_tier": 3,
			"title": "Ch.3 그림자 교단 & 거신 아바타",
			"subtitle": "중력 심판관 & 거신 환영 대사제 토벌",
			"recommended_power": 230,
			"par_time_sec": 170.0,
			"stage": "SKY_ARENA",
			"waves": ch3_waves,
		},
		{
			"id": "ch4_lol_rift",
			"chapter_num": 4,
			"difficulty_tier": 4,
			"title": "Ch.4 차원 균열의 지배자 — 초월 투기장 결전",
			"subtitle": "거대 심연의 검성 & 폭풍 무투가",
			"recommended_power": 280,
			"par_time_sec": 175.0,
			"stage": "ROOFTOP_RING",
			"waves": ch4_waves,
		},
	]


static func _build_raid_presets() -> Array[Dictionary]:
	# Standalone Boss Raid solo HP band: 200..280 (scales up to 2.95x in 4P co-op), giant boss_scale 2.20..2.55
	var raid_tunings := {
		"ch1_pirate_raid": {"hp": 210.0, "stagger": 72.0, "boss_scale": 2.25, "p2_scale": 1.13, "counter_mp": 26.0, "counter_cdr": 2.2, "tier": 1, "par": 105.0},
		"ch2_kaido_descent": {"hp": 275.0, "stagger": 88.0, "boss_scale": 2.55, "p2_scale": 1.12, "counter_mp": 30.0, "counter_cdr": 2.5, "tier": 2, "par": 120.0},
		"ch3_akatsuki_susanoo": {"hp": 248.0, "stagger": 80.0, "boss_scale": 2.40, "p2_scale": 1.14, "counter_mp": 28.0, "counter_cdr": 2.5, "tier": 3, "par": 115.0},
		"ch4_lol_rift": {"hp": 260.0, "stagger": 82.0, "boss_scale": 2.20, "p2_scale": 1.14, "counter_mp": 32.0, "counter_cdr": 2.8, "tier": 4, "par": 120.0},
	}
	var presets: Array[Dictionary] = []
	for ch in _build_chapters():
		var ch_id := str(ch["id"])
		var waves: Array = ch["waves"]
		var boss_wave: Dictionary = (waves[waves.size() - 1] as Dictionary).duplicate(true)
		var bcfg: Dictionary = (boss_wave.get("boss_config", {}) as Dictionary).duplicate(true)
		var rt: Dictionary = raid_tunings.get(ch_id, {"hp": 240.0, "stagger": 78.0, "boss_scale": 2.35, "p2_scale": 1.13, "counter_mp": 28.0, "counter_cdr": 2.5, "tier": 1, "par": 115.0})
		bcfg["max_hp"] = float(rt["hp"])
		bcfg["max_stagger"] = float(rt["stagger"])
		bcfg["boss_scale"] = float(rt["boss_scale"])
		bcfg["phase2_scale_mult"] = float(rt["p2_scale"])
		bcfg["counter_bonus_mp"] = float(rt["counter_mp"])
		bcfg["counter_cdr_sec"] = float(rt["counter_cdr"])
		bcfg["stagger_reward_mult"] = STAGGER_REWARD_MULT
		boss_wave["boss_config"] = bcfg
		var enemies: Array = boss_wave.get("enemies", [])
		for ei in enemies.size():
			var ed: Dictionary = enemies[ei]
			if bool(ed.get("is_boss", false)):
				ed["hp"] = float(rt["hp"])
				ed["scale_mult"] = float(rt["boss_scale"])
		boss_wave["id"] = "raid_%s" % ch_id
		boss_wave["chapter_id"] = ch_id
		boss_wave["difficulty_tier"] = int(rt["tier"])
		boss_wave["recommended_power"] = int(ch.get("recommended_power", 100))
		boss_wave["par_time_sec"] = float(rt["par"])
		boss_wave["title"] = "보스 레이드 · %s" % str(bcfg.get("name", ch["title"]))
		presets.append(boss_wave)
	return presets


static func _get_endless_enemy_pool(floor_num: int) -> Array[Dictionary]:
	if floor_num <= 4:
		return [
			{"name": "홍련 수습 권투사", "style_id": CSD.StyleId.BRAWLER, "accessory_id": CSD.AccessoryId.FLAME_GAUNTLET, "base_hp": 38.0},
			{"name": "사이버 척후병", "style_id": CSD.StyleId.SPY, "accessory_id": CSD.AccessoryId.CYBER_BLADE, "base_hp": 36.0},
			{"name": "기공 수련생", "style_id": CSD.StyleId.BRAWLER, "accessory_id": CSD.AccessoryId.RASENGAN_SCROLL, "base_hp": 40.0},
			{"name": "질풍 검객", "style_id": CSD.StyleId.WIND_SAMURAI, "accessory_id": CSD.AccessoryId.LOL_YASUO, "base_hp": 40.0},
		]
	elif floor_num <= 11:
		return [
			{"name": "천공 질풍 검객", "style_id": CSD.StyleId.WIND_SAMURAI, "accessory_id": CSD.AccessoryId.WIND_KATANA, "base_hp": 46.0},
			{"name": "공간 왜곡 술사", "style_id": CSD.StyleId.ESPER, "accessory_id": CSD.AccessoryId.OP_LAW, "base_hp": 44.0},
			{"name": "뇌전 자객", "style_id": CSD.StyleId.SPY, "accessory_id": CSD.AccessoryId.LIGHTNING_CLAW, "base_hp": 43.0},
			{"name": "그림자 암살자", "style_id": CSD.StyleId.SPY, "accessory_id": CSD.AccessoryId.LOL_ZED, "base_hp": 44.0},
			{"name": "폭풍 무투가", "style_id": CSD.StyleId.BRAWLER, "accessory_id": CSD.AccessoryId.LOL_LEESIN, "base_hp": 47.0},
		]
	return [
		{"name": "마그마 집행관", "style_id": CSD.StyleId.BRAWLER, "accessory_id": CSD.AccessoryId.ADMIRAL_MAGMA, "base_hp": 52.0},
		{"name": "빙결 집행관", "style_id": CSD.StyleId.ESPER, "accessory_id": CSD.AccessoryId.ADMIRAL_ICE, "base_hp": 50.0},
		{"name": "광속 집행관", "style_id": CSD.StyleId.SPY, "accessory_id": CSD.AccessoryId.ADMIRAL_LIGHT, "base_hp": 48.0},
		{"name": "중력 심판관", "style_id": CSD.StyleId.ESPER, "accessory_id": CSD.AccessoryId.NARUTO_PAIN, "base_hp": 52.0},
		{"name": "프리즘 마도사", "style_id": CSD.StyleId.ESPER, "accessory_id": CSD.AccessoryId.LOL_LUX, "base_hp": 49.0},
		{"name": "중력 해머 거인", "style_id": CSD.StyleId.BRAWLER, "accessory_id": CSD.AccessoryId.GRAVITY_HAMMER, "base_hp": 54.0},
	]


static func _get_endless_boss_template(
	cycle_idx: int,
	floor_num: int,
	hp_scale: float,
	atk_scale: float,
	reaction_scale: float
) -> Dictionary:
	var chapters := _build_chapters()
	var ch: Dictionary = chapters[cycle_idx % chapters.size()]
	var waves: Array = ch["waves"]
	var boss_wave: Dictionary = (waves[waves.size() - 1] as Dictionary).duplicate(true)
	var bcfg: Dictionary = (boss_wave["boss_config"] as Dictionary).duplicate(true)
	var boss_hp_scale := hp_scale * 0.90
	bcfg["max_hp"] = roundf(float(bcfg.get("max_hp", 175.0)) * boss_hp_scale)
	bcfg["max_stagger"] = roundf(float(bcfg.get("max_stagger", 62.0)) * (1.0 + float(floor_num - 1) * 0.05))
	bcfg["id"] = "%s_f%d" % [str(bcfg.get("id", "endless_boss")), floor_num]

	var scaled_enemies: Array[Dictionary] = []
	for e in boss_wave["enemies"]:
		var ec := (e as Dictionary).duplicate(true)
		if bool(ec.get("is_boss", false)):
			ec["hp"] = bcfg["max_hp"]
		else:
			ec["hp"] = roundf(float(ec.get("hp", 54.0)) * hp_scale * 0.85)
		ec["atk_mult"] = snappedf(atk_scale * (0.95 if bool(ec.get("is_boss", false)) else 0.85), 0.01)
		ec["reaction_scale"] = snappedf(reaction_scale, 0.01)
		scaled_enemies.append(ec)

	return {"boss_config": bcfg, "enemies": scaled_enemies}


static func _pick_floor_mutator(floor_num: int, floor_type: String, rng: RandomNumberGenerator) -> Dictionary:
	if floor_num < 3 and floor_type == "normal":
		return {"id": "none", "name": "표준 아레나", "desc": "변칙 규칙 없는 정정당당 승부", "effects": {}}
	var mutators: Array[Dictionary] = [
		{"id": "low_gravity", "name": "저중력 공중전", "desc": "점프력 +20%, 체공 추격 콤보 강화", "effects": {"gravity_mult": 0.78}},
		{"id": "chakra_surge", "name": "과충전 에테르", "desc": "피아 MP 회복 속도 1.5배", "effects": {"global_mp_regen_mult": 1.5}},
		{"id": "bungee_hell", "name": "번지 위험 지대", "desc": "수평 넉백 +25% (장외 주의!)", "effects": {"global_kb_mult": 1.25}},
		{"id": "crimson_frenzy", "name": "광란의 투기장", "desc": "치명타 및 각성 게이지 획득 +25%", "effects": {"global_awk_mult": 1.25}},
	]
	return mutators[(floor_num + rng.randi_range(0, mutators.size() - 1)) % mutators.size()]


static func _make_buff(
	id: String,
	name: String,
	category: String,
	rarity: String,
	max_stacks: int,
	desc: String,
	accent: Color,
	effects: Dictionary
) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"category": category,
		"rarity": rarity,
		"max_stacks": max_stacks,
		"desc": desc,
		"color": accent,
		"effects": effects,
	}


static func _build_buff_pool() -> Array[Dictionary]:
	return [
		_make_buff("berserker_blood", "광전사의 피", "화력", "Rare", 3, "모든 공격력 +28% 증가", Color(0.95, 0.22, 0.22), {"atk_pct": 0.28}),
		_make_buff("infinite_chakra", "무한 에테르", "기력", "Epic", 2, "초당 MP 자동 회복량 2배 (+100%)", Color(0.24, 0.78, 1.0), {"mp_regen_bonus": 1.0}),
		_make_buff("hyper_awakening", "초각성 지속", "각성", "Rare", 3, "[Q] 각성 변신 지속시간 +6초 연장", Color(1.0, 0.72, 0.16), {"awakening_duration_bonus": 6.0}),
		_make_buff("vampiric_fists", "흡혈의 투기", "생존", "Rare", 3, "적에게 입힌 피해의 14% HP 흡수", Color(0.84, 0.14, 0.36), {"lifesteal_pct": 0.14}),
		_make_buff("combo_critical", "콤보 크리티컬", "화력", "Rare", 3, "치명타 확률 +22% · 치명타 피해 +35%", Color(1.0, 0.48, 0.14), {"crit_chance": 0.22, "crit_damage_bonus": 0.35}),
		_make_buff("bungee_knockback", "번지 넉백 강화", "유틸", "Common", 3, "수평 넉백 +28% (링아웃 제압 특화)", Color(0.32, 0.92, 0.72), {"knockback_pct": 0.28}),
		_make_buff("aegis_shield", "에이지스 실드", "생존", "Common", 3, "매 웨이브/층 시작 시 피해 흡수 실드 +35 부여", Color(0.45, 0.85, 1.0), {"wave_shield": 35.0}),
		_make_buff("tactical_haste", "전술 쿨다운 가속", "기력", "Rare", 3, "스킬 쿨다운 -18% · 필살기 MP 소모 -15%", Color(0.42, 0.95, 0.92), {"cooldown_reduction": 0.18, "mp_cost_reduction": 0.15}),
		_make_buff("stagger_breaker", "브레이크 파괴자", "화력", "Rare", 3, "보스 그로기(Stagger) 게이지 피해 +40%", Color(1.0, 0.62, 0.18), {"stagger_damage_pct": 0.40}),
		_make_buff("iron_bastion", "강철 수호", "생존", "Common", 3, "받는 피해 -16% · 최대 HP +25", Color(0.62, 0.74, 0.86), {"damage_reduction": 0.16, "max_hp_bonus": 25.0}),
		_make_buff("gale_step", "질풍 스텝", "유틸", "Common", 3, "이동/대시 속도 +18% · 점프력 +10%", Color(0.28, 0.94, 0.58), {"move_speed_pct": 0.18, "jump_pct": 0.10}),
		_make_buff("awakening_surge", "각성 폭주 충전", "각성", "Common", 3, "적중/피격 시 각성 게이지 획득량 +45%", Color(0.98, 0.82, 0.22), {"awakening_gain_pct": 0.45}),
		_make_buff("guard_counter_master", "간파의 달인", "유틸", "Common", 3, "최대 가드 HP +40 · 가드 반격 피해 +45%", Color(0.54, 0.68, 1.0), {"guard_hp_bonus": 40.0, "counter_damage_pct": 0.45}),
		_make_buff("executioner_edge", "처형자의 일격", "화력", "Epic", 2, "HP 40% 이하 적/보스 공격 시 추가 피해 +30%", Color(0.92, 0.18, 0.56), {"execute_damage_pct": 0.30}),
		_make_buff("chakra_overflow", "에테르 과부하", "기력", "Common", 3, "최대 MP +40 · 공격 적중 시 MP 회복 +50%", Color(0.28, 0.64, 1.0), {"max_mp_bonus": 40.0, "mp_on_hit_pct": 0.50}),
		_make_buff("air_juggle_master", "공중 지배자", "유틸", "Common", 3, "공중 공격 및 추격(Chase) 피해 +32%", Color(0.46, 0.88, 1.0), {"air_damage_pct": 0.32}),
		_make_buff("revitalizing_meat", "용사의 특식 만찬", "생존", "Common", 3, "웨이브 클리어마다 최대 HP 25% 회복 · 최대 HP +15", Color(1.0, 0.52, 0.32), {"wave_heal_pct": 0.25, "max_hp_bonus": 15.0}),
		_make_buff("ultimate_overdrive", "궁극 오의 증폭", "각성", "Epic", 2, "Z+XC 궁극기 및 각성 중 기술 피해 +25%", Color(0.74, 0.32, 1.0), {"special_damage_pct": 0.25}),
	]
