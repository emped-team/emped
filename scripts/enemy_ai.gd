class_name EnemyAIFighter
extends FighterBase

enum AIState {
	IDLE,
	CHASE,
	ATTACK,
	GUARD,
	STUNNED,
	SPACING,
	AMBUSH,
	CHARGE_BREAK,
}

enum BrainMode {
	FIGHT,
	DUMMY_IDLE,
	DUMMY_GUARD,
	DUMMY_ATTACK,
}

enum Difficulty {
	EASY,
	NORMAL,
	HARD,
	BOSS,
}

const DASH_CHASE_DIST := 4.0
const LOW_GUARD_THRESHOLD := 30.0
const AMBUSH_MIN_DIST := 3.8
const AMBUSH_MAX_DIST := 11.0
const ZONER_PREF_MIN := 4.6
const ZONER_PREF_MAX := 7.8
const CHALLENGE_SANITIZER := preload("res://scripts/challenge/challenge_skill_sanitizer.gd")
const ACC_WHITEBEARD := preload("res://scripts/rig/acc_onepiece_whitebeard.gd")
const HERO_COLOR_SCRIPT := preload("res://scripts/rig/hero_color_script.gd")

@export var difficulty: Difficulty = Difficulty.NORMAL
@export_range(0.4, 2.0, 0.05) var reaction_speed_scale: float = 1.0

var ai_state: AIState = AIState.IDLE
var brain_mode: BrainMode = BrainMode.FIGHT
var custom_display_name: String = ""
var strip_accessory_visuals: bool = false
var boss_wave: int = 0 # 0 = auto-detect/standard, 1 = Wave 1, 2 = Wave 2, 3 = Wave 3 Boss

var _difficulty_explicit: bool = false
var _ai_move_dir: Vector3 = Vector3.ZERO
var _ai_dash_want: bool = false
var _ai_aim_hold_active: bool = false
var _ai_guard_timer: float = 0.0
var _ai_attack_cooldown: float = 0.6
var _ai_combo_remaining: int = 0
var _ai_combo_step_timer: float = 0.0
var _ai_combo_finish_strong: bool = false
var _ai_react_cooldown: float = 0.0
var _ai_evade_timer: float = 0.0
var _ai_evade_dir: Vector3 = Vector3.ZERO
var _dummy_heal_timer: float = 0.0

# Smart Defense (Delayed Guard, Guard Counter, Ukemi)
var _ai_pending_guard_timer: float = 0.0
var _ai_pending_guard_dur: float = 0.55
var _ai_pending_guard_face: Vector3 = Vector3.FORWARD
var _ai_counter_rolled: bool = false
var _ai_pending_counter_timer: float = 0.0
var _ai_ukemi_rolled: bool = false
var _ai_ukemi_will_tech: bool = false
var _ai_ukemi_delay_timer: float = 0.0

# Tactical Movement & Offense (Spacing, Dash Ambush, Charge Break, Air Special)
var _ai_spacing_timer: float = 0.0
var _ai_spacing_cd: float = 0.0
var _ai_strafe_sign: float = 1.0
var _ai_strafe_flip_timer: float = 0.0
var _ai_ambush_timer: float = 0.0
var _ai_ambush_cd: float = 0.0
var _ai_ambush_flank_angle: float = 0.0
var _ai_neutral_stall_timer: float = 0.0
var _ai_charge_release_target: float = 0.36
var _ai_air_special_pending: bool = false
var _ai_air_special_timer: float = 0.0
var _ai_air_special_was_airborne: bool = false

# Awakening & 3-Wave Boss Pattern State
var _ai_stage1_awakened_this_stock: bool = false
var _ai_stage2_awakened_this_stock: bool = false
var _ai_boss_pattern_idx: int = 0
var _ai_boss_recovery_timer: float = 0.0
var pve_managed_boss: bool = false
var pve_enrage_windup_timer: float = 0.0
var pve_boss_is_staggered: bool = false
var pve_boss_is_phase2: bool = false
var boss_scale_mult: float = 1.0
var _boss_aura_root: Node3D = null
var _boss_aura_ring: MeshInstance3D = null
var _boss_aura_inner: MeshInstance3D = null
var _boss_aura_ring_mat: StandardMaterial3D = null
var _boss_aura_inner_mat: StandardMaterial3D = null
var _boss_active_pattern: String = ""
var _boss_pattern_elapsed: float = 0.0
var _boss_pattern_duration: float = 0.0
var _boss_leap_start: Vector3 = Vector3.ZERO
var _boss_leap_target: Vector3 = Vector3.ZERO
var _boss_leap_slammed: bool = false
var _boss_pattern_is_leap: bool = false
var _boss_pattern_recovery: float = 0.0
var _boss_pattern_next_recovery: float = 0.85
var _boss_heavy_cd: float = 0.0
var _boss_aura_pulse_t: float = 0.0

# Challenge Campaign Fair-Play Kit Enforcement (Zero BS Skills)
var challenge_fair_kit_enabled: bool = false
var challenge_character_id: String = ""
var challenge_is_elite: bool = false
var _challenge_ranged_burst_cd: float = 0.0
var _challenge_attack_proj_count: int = 0
var _applied_challenge_visual_id: String = ""
var _applied_challenge_visual_p2: bool = false
var _boss_pattern_windup_fx_fired: bool = false
var _boss_pattern_impact_fx_fired: bool = false
var _boss_last_pattern_mv_id: String = "x1"
var _boss_last_pattern_style: String = "overhead_slam"
var _boss_pattern_recovery_total: float = 0.90


func _ready() -> void:
	if style_cfg.is_empty():
		style_id = CharacterStyleData.StyleId.AI_ENEMY
	super._ready()
	if custom_display_name != "":
		fighter_name = custom_display_name
	if strip_accessory_visuals:
		for child in left_hand_attach.get_children():
			if child != held_item_visual:
				child.queue_free()
		for child in right_hand_attach.get_children():
			if child != held_item_visual:
				child.queue_free()
	_ai_strafe_sign = -1.0 if randf() < 0.5 else 1.0


func reset_for_match(spawn_pos: Vector3, face_dir: Vector3) -> void:
	super.reset_for_match(spawn_pos, face_dir)
	_reset_ai_runtime_state(true)


func respawn_at_center(spawn_pos: Vector3) -> void:
	super.respawn_at_center(spawn_pos)
	_reset_ai_runtime_state(true)


func _reset_ai_runtime_state(reset_awakening_flags: bool) -> void:
	_ai_move_dir = Vector3.ZERO
	_ai_dash_want = false
	_ai_aim_hold_active = false
	_ai_guard_timer = 0.0
	_ai_attack_cooldown = 1.60 if get_effective_difficulty() == Difficulty.EASY else 0.70
	_ai_combo_remaining = 0
	_ai_combo_step_timer = 0.0
	_ai_combo_finish_strong = false
	_ai_react_cooldown = 0.0
	_ai_evade_timer = 0.0
	_ai_evade_dir = Vector3.ZERO
	_ai_pending_guard_timer = 0.0
	_ai_counter_rolled = false
	_ai_pending_counter_timer = 0.0
	_ai_ukemi_rolled = false
	_ai_ukemi_will_tech = false
	_ai_ukemi_delay_timer = 0.0
	_ai_spacing_timer = 0.0
	_ai_spacing_cd = 0.0
	_ai_ambush_timer = 0.0
	_ai_ambush_cd = 0.0
	_ai_neutral_stall_timer = 0.0
	_ai_air_special_pending = false
	_ai_air_special_timer = 0.0
	_ai_air_special_was_airborne = false
	_ai_boss_pattern_idx = 0
	_ai_boss_recovery_timer = 0.0
	pve_enrage_windup_timer = 0.0
	_boss_active_pattern = ""
	_boss_pattern_elapsed = 0.0
	_boss_pattern_duration = 0.0
	_boss_leap_slammed = false
	_boss_pattern_is_leap = false
	_boss_pattern_recovery = 0.0
	_boss_pattern_next_recovery = 0.85
	_boss_pattern_recovery_total = 0.90
	_boss_pattern_windup_fx_fired = false
	_boss_pattern_impact_fx_fired = false
	_boss_heavy_cd = 0.8
	_challenge_ranged_burst_cd = 0.0
	_challenge_attack_proj_count = 0
	if reset_awakening_flags:
		_ai_stage1_awakened_this_stock = false
		_ai_stage2_awakened_this_stock = false
		pve_managed_boss = false
		pve_boss_is_staggered = false
		pve_boss_is_phase2 = false
		boss_scale_mult = 1.0
		challenge_fair_kit_enabled = false
		challenge_character_id = ""
		challenge_is_elite = false
		_clear_challenge_character_visuals()
		if visual_root:
			visual_root.scale = Vector3.ONE
			visual_root.position = Vector3.ZERO
		if is_instance_valid(_boss_aura_root):
			_boss_aura_root.visible = false
	if brain_mode == BrainMode.DUMMY_GUARD:
		ai_state = AIState.GUARD
	else:
		ai_state = AIState.IDLE


func set_brain_mode(mode: BrainMode) -> void:
	brain_mode = mode
	_ai_combo_remaining = 0
	_ai_move_dir = Vector3.ZERO
	_ai_dash_want = false
	_ai_aim_hold_active = false
	_ai_pending_guard_timer = 0.0
	_ai_pending_counter_timer = 0.0
	_ai_air_special_pending = false
	_ai_ambush_timer = 0.0
	_ai_neutral_stall_timer = 0.0
	_ai_spacing_timer = 0.0
	if mode == BrainMode.DUMMY_GUARD:
		ai_state = AIState.GUARD
		try_guard(true)
	else:
		ai_state = AIState.IDLE
		try_guard(false)


func set_difficulty(diff: Difficulty) -> void:
	difficulty = diff
	_difficulty_explicit = true


func set_reaction_speed(scale: float) -> void:
	reaction_speed_scale = clampf(scale, 0.4, 2.0)


func set_boss_wave(wave: int) -> void:
	boss_wave = clampi(wave, 0, 3)
	_ai_boss_pattern_idx = 0
	_ai_boss_recovery_timer = 0.0


func get_effective_boss_wave() -> int:
	if boss_wave > 0:
		return clampi(boss_wave, 1, 3)
	var parent_node := get_parent()
	if is_instance_valid(parent_node):
		var p_mode: Variant = parent_node.get("current_mode")
		var p_wave: Variant = parent_node.get("challenge_wave")
		# MainGame.GameMode.CHALLENGE == 4
		if p_mode != null and int(p_mode) == 4 and p_wave != null:
			return clampi(int(p_wave), 1, 3)
	if fighter_name.begins_with("[BOSS]") or fighter_name.begins_with("[호위]"):
		return 3
	if accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO and max_hp >= 180.0:
		return 3
	if "그림자" in fighter_name or "만화경" in fighter_name:
		return 2
	if "수련" in fighter_name:
		return 1
	return 0


func is_boss_unit() -> bool:
	if fighter_name.begins_with("[BOSS]"):
		return true
	if fighter_name.begins_with("[호위]"):
		return false
	return get_effective_boss_wave() == 3 and (accessory_id == CharacterStyleData.AccessoryId.OP_KAIDO or max_hp >= 160.0)


func is_escort_unit() -> bool:
	if fighter_name.begins_with("[호위]"):
		return true
	return get_effective_boss_wave() == 3 and not is_boss_unit() and _find_allied_boss() != null


func get_boss_phase() -> int:
	var hp_ratio := hp / maxf(max_hp, 1.0)
	if hp_ratio <= 0.30 or (is_awakened and awakening_stage >= 2):
		return 3
	if hp_ratio <= 0.50 or is_awakened:
		return 2
	return 1


func _resolve_effective_difficulty(eff_wave: int) -> Difficulty:
	if _difficulty_explicit or difficulty != Difficulty.NORMAL:
		return difficulty
	if eff_wave == 1:
		return Difficulty.EASY
	if eff_wave == 2:
		return Difficulty.HARD
	if eff_wave == 3:
		return Difficulty.BOSS if is_boss_unit() else Difficulty.HARD
	return difficulty


func get_effective_difficulty() -> Difficulty:
	return _resolve_effective_difficulty(get_effective_boss_wave())


func get_easy_cooldown_range() -> Vector2:
	return Vector2(1.8, 2.6)


func get_difficulty_profile() -> Dictionary:
	var eff_wave := get_effective_boss_wave()
	var eff_diff := _resolve_effective_difficulty(eff_wave)
	var spd := clampf(reaction_speed_scale, 0.4, 2.0)

	var base: Dictionary
	match eff_diff:
		Difficulty.EASY:
			base = {
				"reaction_delay": 0.28,
				"ukemi_delay": 0.24,
				"decision_cd_mult": 2.15,
				"attack_cd_min": 1.8,
				"attack_cd_max": 2.6,
				"guard_prob": 0.15,
				"proj_guard_prob": 0.20,
				"guard_counter_prob": 0.08,
				"ukemi_prob": 0.18,
				"dash_ambush_prob": 0.08,
				"special_aggression": 0.10,
				"aim_skill_prob": 0.12,
				"charge_break_prob": 0.06,
				"combo_extend_rate": 0.28,
				"spacing_prob": 0.55,
				"chase_followup_prob": 0.10,
				"allow_hp50_awaken": false,
			}
		Difficulty.HARD:
			base = {
				"reaction_delay": 0.075,
				"ukemi_delay": 0.07,
				"decision_cd_mult": 0.78,
				"guard_prob": 0.62,
				"proj_guard_prob": 0.74,
				"guard_counter_prob": 0.62,
				"ukemi_prob": 0.72,
				"dash_ambush_prob": 0.68,
				"special_aggression": 0.52,
				"aim_skill_prob": 0.56,
				"charge_break_prob": 0.55,
				"combo_extend_rate": 0.84,
				"spacing_prob": 0.56,
				"chase_followup_prob": 0.70,
				"allow_hp50_awaken": true,
			}
		Difficulty.BOSS:
			base = {
				"reaction_delay": 0.05,
				"ukemi_delay": 0.05,
				"decision_cd_mult": 0.66,
				"guard_prob": 0.70,
				"proj_guard_prob": 0.80,
				"guard_counter_prob": 0.76,
				"ukemi_prob": 0.82,
				"dash_ambush_prob": 0.74,
				"special_aggression": 0.68,
				"aim_skill_prob": 0.64,
				"charge_break_prob": 0.72,
				"combo_extend_rate": 0.90,
				"spacing_prob": 0.44,
				"chase_followup_prob": 0.80,
				"allow_hp50_awaken": true,
			}
		_:
			# NORMAL
			base = {
				"reaction_delay": 0.13,
				"ukemi_delay": 0.11,
				"decision_cd_mult": 1.0,
				"guard_prob": 0.42,
				"proj_guard_prob": 0.55,
				"guard_counter_prob": 0.40,
				"ukemi_prob": 0.52,
				"dash_ambush_prob": 0.48,
				"special_aggression": 0.34,
				"aim_skill_prob": 0.38,
				"charge_break_prob": 0.35,
				"combo_extend_rate": 0.68,
				"spacing_prob": 0.40,
				"chase_followup_prob": 0.48,
				"allow_hp50_awaken": true,
			}

	var prob_bias := (spd - 1.0) * 0.12
	var prof := {
		"difficulty": eff_diff,
		"wave": eff_wave,
		"reaction_delay": clampf(float(base["reaction_delay"]) / spd, 0.02, 0.50),
		"ukemi_delay": clampf(float(base["ukemi_delay"]) / spd, 0.02, 0.35),
		"decision_cd_mult": clampf(float(base["decision_cd_mult"]) / sqrt(spd), 0.38, 2.6),
		"attack_cd_min": float(base.get("attack_cd_min", 0.0)),
		"attack_cd_max": float(base.get("attack_cd_max", 0.0)),
		"guard_prob": clampf(float(base["guard_prob"]) + prob_bias, 0.05, 0.94),
		"proj_guard_prob": clampf(float(base["proj_guard_prob"]) + prob_bias, 0.05, 0.96),
		"guard_counter_prob": clampf(float(base["guard_counter_prob"]) + prob_bias, 0.05, 0.95),
		"ukemi_prob": clampf(float(base["ukemi_prob"]) + prob_bias, 0.05, 0.95),
		"dash_ambush_prob": clampf(float(base["dash_ambush_prob"]) + prob_bias * 0.8, 0.05, 0.95),
		"special_aggression": clampf(float(base["special_aggression"]) + prob_bias * 0.7, 0.05, 0.95),
		"aim_skill_prob": clampf(float(base["aim_skill_prob"]) + prob_bias * 0.7, 0.05, 0.92),
		"charge_break_prob": clampf(float(base["charge_break_prob"]) + prob_bias * 0.7, 0.05, 0.92),
		"combo_extend_rate": clampf(float(base["combo_extend_rate"]) + prob_bias * 0.6, 0.10, 0.96),
		"spacing_prob": clampf(float(base["spacing_prob"]), 0.10, 0.88),
		"chase_followup_prob": clampf(float(base["chase_followup_prob"]) + prob_bias * 0.7, 0.05, 0.95),
		"allow_hp50_awaken": bool(base["allow_hp50_awaken"]),
	}

	# Wave / Boss Phase fine-tuning
	if eff_wave == 3 and is_boss_unit():
		var phase := get_boss_phase()
		if phase >= 3:
			prof["guard_counter_prob"] = clampf(float(prof["guard_counter_prob"]) + 0.14, 0.05, 0.95)
			prof["ukemi_prob"] = clampf(float(prof["ukemi_prob"]) + 0.08, 0.05, 0.95)
			prof["special_aggression"] = clampf(float(prof["special_aggression"]) + 0.18, 0.05, 0.95)
			prof["decision_cd_mult"] = clampf(float(prof["decision_cd_mult"]) * 0.85, 0.35, 2.0)
		elif phase == 2:
			prof["special_aggression"] = clampf(float(prof["special_aggression"]) + 0.10, 0.05, 0.95)
	elif eff_wave == 3 and is_escort_unit():
		prof["dash_ambush_prob"] = clampf(float(prof["dash_ambush_prob"]) + 0.12, 0.05, 0.95)

	return prof


func _is_zoner_archetype() -> bool:
	if int(accessory_id) >= 0:
		return CharacterStyleData.get_mercenary_archetype(int(accessory_id)) == "ranged"
	return style_id == CharacterStyleData.StyleId.ESPER


func _physics_process(delta: float) -> void:
	if net_client_puppet:
		super._physics_process(delta)
		return
	if state != State.ATTACK:
		_challenge_attack_proj_count = 0
	if _challenge_ranged_burst_cd > 0.0:
		_challenge_ranged_burst_cd = maxf(0.0, _challenge_ranged_burst_cd - delta)
	if pve_managed_boss:
		_sync_boss_rig_and_collider_scale()
		_animate_boss_aura(delta)
	_update_ai_brain(delta)
	if pve_managed_boss and _boss_pattern_is_leap and not _boss_leap_slammed and not pve_boss_is_staggered and not is_dead_or_respawning:
		_step_boss_leap_physics(delta)
		return
	super._physics_process(delta)
	if pve_managed_boss:
		_sync_boss_rig_and_collider_scale()
		if _boss_active_pattern != "" and not _boss_pattern_is_leap and not pve_boss_is_staggered and sd_rig != null and state == State.IDLE:
			var pat_t := clampf(_boss_pattern_elapsed / maxf(_boss_pattern_duration, 0.2), 0.0, 1.0)
			var ph := "windup" if pat_t < 0.78 else "active"
			var pose_spec := _resolve_boss_pattern_pose(_boss_active_pattern)
			var mv_id: String = str(pose_spec["mv_id"])
			var m_style: String = str(pose_spec["m_style"])
			_boss_last_pattern_mv_id = mv_id
			_boss_last_pattern_style = m_style
			sd_rig.call("update_pose", delta, int(State.ATTACK), is_on_floor(), 0.0, ph, mv_id, pat_t, get_weapon_archetype(), pat_t, m_style, 0)
			if pat_t >= 0.78 and not _boss_pattern_impact_fx_fired:
				_boss_pattern_impact_fx_fired = true
				_emit_boss_pattern_impact_fx(_boss_active_pattern)
		elif _boss_active_pattern == "" and _boss_pattern_recovery > 0.0 and not pve_boss_is_staggered and sd_rig != null and state == State.IDLE:
			var rec_tot := maxf(0.4, _boss_pattern_recovery_total)
			var rec_p := clampf(1.0 - (_boss_pattern_recovery / rec_tot), 0.0, 1.0)
			if rec_p < 0.72:
				sd_rig.call("update_pose", delta, int(State.ATTACK), is_on_floor(), 0.0, "recovery", _boss_last_pattern_mv_id, rec_p / 0.72, get_weapon_archetype(), rec_p / 0.72, _boss_last_pattern_style, 0)


func _update_ai_brain(delta: float) -> void:
	# Always reset momentary aim flag so AI never gets trapped in State.AIMING
	_ai_aim_hold_active = false
	# Release the Z lock that _execute_aimed_attack faked, once that aimed action is over.
	# Players drop it every frame Z is up (player.gd / remote_player.gd set_aim_visual(false));
	# without this the old target stayed "Z-locked" for later plain moves (bomb/bat throws,
	# special aim points, cancel-flash facing, projectile homing, micro soft-lock).
	# Kept while ATTACK (aimed move + its buffered aim cancel read it in active frames) and
	# THROW_WINDUP/RECOVERY (no-MP fallback of an aimed cast can start an item throw).
	if _aim_was_active and not (state in [State.ATTACK, State.THROW_WINDUP, State.THROW_RECOVERY]):
		set_aim_visual(false)

	if is_dead_or_respawning or state == State.DEAD:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		_ai_pending_guard_timer = 0.0
		_ai_air_special_pending = false
		return

	# HQ Training Dummy modes: keep exact original dummy behavior
	if brain_mode != BrainMode.FIGHT:
		_ai_dash_want = false
		if state in [State.STUNNED, State.DOWNED, State.WAKEUP_ROLL]:
			_dummy_heal_timer = 2.2
			ai_state = AIState.STUNNED
			_ai_move_dir = Vector3.ZERO
			return
		if hp < max_hp:
			_dummy_heal_timer -= delta
			if _dummy_heal_timer <= 0.0:
				hp = max_hp
				guard_hp = max_guard_hp
				stats_changed.emit()

		var tgt := _find_nearest_enemy(16.0)
		if is_instance_valid(tgt):
			var to_t := tgt.global_position - global_position
			to_t.y = 0.0
			if to_t.length_squared() > 0.01:
				facing_dir = to_t.normalized()

		if brain_mode == BrainMode.DUMMY_IDLE:
			ai_state = AIState.IDLE
			_ai_move_dir = Vector3.ZERO
			try_guard(false)
			return
		elif brain_mode == BrainMode.DUMMY_GUARD:
			ai_state = AIState.GUARD
			_ai_move_dir = Vector3.ZERO
			guard_hp = max_guard_hp # Training guard dummy stays ready for guard-break/counter practice
			if is_on_floor():
				try_guard(true)
			return
		elif brain_mode == BrainMode.DUMMY_ATTACK:
			_ai_attack_cooldown -= delta
			ai_state = AIState.IDLE
			_ai_move_dir = Vector3.ZERO
			try_guard(false)
			if is_instance_valid(tgt) and global_position.distance_to(tgt.global_position) <= 2.4 and _ai_attack_cooldown <= 0.0:
				_ai_attack_cooldown = 1.45
				try_weak_attack()
			return

	var prof := get_difficulty_profile()
	var eff_wave: int = int(prof["wave"])
	var cd_mult: float = float(prof["decision_cd_mult"])
	var is_test_pacified := _ai_attack_cooldown > 20.0

	# PVE Phase 2 Enrage Windup Hold: stand menacingly inside telegraph pillar until detonation!
	if pve_enrage_windup_timer > 0.0:
		pve_enrage_windup_timer = maxf(0.0, pve_enrage_windup_timer - delta)
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		_ai_combo_remaining = 0
		_ai_pending_guard_timer = 0.0
		_ai_air_special_pending = false
		_ai_ambush_timer = 0.0
		try_guard(false)
		var tgt_wind := _find_nearest_enemy(35.0)
		if is_instance_valid(tgt_wind):
			var to_w := tgt_wind.global_position - global_position
			to_w.y = 0.0
			if to_w.length_squared() > 0.001:
				facing_dir = to_w.normalized()
				_update_visual_facing()
		return

	# Dedicated PVE Giant Raid Boss State Machine (replaces PvP C/X spam!)
	if pve_managed_boss:
		_update_pve_raid_boss_brain(delta)
		return

	# Modest Boss MP sustain during Phase 2 / 3 so multi-pattern cycles stay active
	if eff_wave == 3 and is_boss_unit():
		var b_phase := get_boss_phase()
		if b_phase >= 2 and mp < max_mp:
			var regen_rate := 5.5 if b_phase >= 3 else 3.5
			mp = minf(max_mp, mp + regen_rate * delta)

	# 1) STUNNED / DOWNED / WAKEUP_ROLL: Smart Ukemi (낙법) + Safe Wake-up Roll
	if state in [State.STUNNED, State.DOWNED, State.WAKEUP_ROLL]:
		ai_state = AIState.STUNNED
		_ai_combo_remaining = 0
		_ai_dash_want = false
		_ai_pending_guard_timer = 0.0
		_ai_air_special_pending = false
		_ai_ambush_timer = 0.0

		var ukemi_window_open := (
			(state == State.DOWNED and _ukemi_timer > 0.0)
			or (state == State.STUNNED and _pending_knockdown and global_position.y < 1.2 and velocity.y < 0.0)
		)
		if ukemi_window_open and not is_test_pacified:
			if not _ai_ukemi_rolled:
				_ai_ukemi_rolled = true
				_ai_ukemi_will_tech = randf() < float(prof["ukemi_prob"])
				_ai_ukemi_delay_timer = float(prof["ukemi_delay"])
			if _ai_ukemi_will_tech:
				_ai_ukemi_delay_timer -= delta
				if _ai_ukemi_delay_timer <= 0.0:
					_ai_ukemi_will_tech = false
					var tech_dir := _compute_safe_evade_dir()
					_ai_move_dir = tech_dir
					if tech_dir.length_squared() > 0.01:
						facing_dir = tech_dir.normalized()
					try_jump()
					_ai_evade_dir = tech_dir
					_ai_evade_timer = 0.24
					return

		if state == State.DOWNED and _hitstun_timer <= 0.14 and not is_test_pacified:
			if _ai_move_dir.length_squared() <= 0.01 and randf() < maxf(0.65, float(prof["ukemi_prob"])):
				_ai_move_dir = _compute_safe_evade_dir()
		else:
			_ai_move_dir = Vector3.ZERO
		return

	_ai_ukemi_rolled = false
	_ai_ukemi_will_tech = false

	# Tick timers
	if _ai_attack_cooldown > 0.0:
		_ai_attack_cooldown = maxf(0.0, _ai_attack_cooldown - delta)
	if _ai_react_cooldown > 0.0:
		_ai_react_cooldown = maxf(0.0, _ai_react_cooldown - delta)
	if _ai_spacing_cd > 0.0:
		_ai_spacing_cd = maxf(0.0, _ai_spacing_cd - delta)
	if _ai_ambush_cd > 0.0:
		_ai_ambush_cd = maxf(0.0, _ai_ambush_cd - delta)
	if _ai_boss_recovery_timer > 0.0:
		_ai_boss_recovery_timer = maxf(0.0, _ai_boss_recovery_timer - delta)
	_ai_strafe_flip_timer -= delta
	if _ai_strafe_flip_timer <= 0.0:
		_ai_strafe_flip_timer = randf_range(0.85, 1.85)
		_ai_strafe_sign = -_ai_strafe_sign

	# 2) Edge / Ring-Out avoidance takes highest priority when near open cliff! (Disabled on hermetic CLOSED_ARENA!)
	if ArenaBuilder.current_stage != ArenaBuilder.StageId.CLOSED_ARENA and ArenaBuilder.is_position_near_open_edge(global_position, 2.0):
		ai_state = AIState.CHASE
		_ai_dash_want = false
		_ai_pending_guard_timer = 0.0
		_ai_air_special_pending = false
		_ai_ambush_timer = 0.0
		_ai_spacing_timer = 0.0
		if state == State.CHARGING:
			release_charge_strong()
		try_guard(false)
		var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
		if to_center.length_squared() > 0.01:
			_ai_move_dir = to_center.normalized()
		if not is_on_floor() and global_position.y < 0.25:
			try_jump()
		return

	# Multi-fighter FFA / Team target selection: pick nearest hostile fighter!
	var active_target := _find_nearest_enemy(35.0)
	if not is_instance_valid(active_target):
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		_ai_pending_guard_timer = 0.0
		_ai_air_special_pending = false
		try_guard(false)
		return
	opponent = active_target

	var to_target := active_target.global_position - global_position
	var flat_to_target := Vector3(to_target.x, 0.0, to_target.z)
	var flat_dist := flat_to_target.length()
	var dir_to_target := flat_to_target / flat_dist if flat_dist > 0.001 else facing_dir

	# Deadlock breaker: track neutral stalemate (>1.2s with neither side committing) so matches stay aggressive
	var self_neutral := state in [State.IDLE, State.MOVE, State.BRAKE, State.DASH, State.GUARD]
	var tgt_neutral := active_target.state in [State.IDLE, State.MOVE, State.BRAKE, State.DASH, State.GUARD, State.AIMING]
	if not is_test_pacified and self_neutral and tgt_neutral and not active_target.is_invincible():
		_ai_neutral_stall_timer += delta
	else:
		_ai_neutral_stall_timer = 0.0

	# While holding a grabbed opponent, aim throw toward the nearest open cliff!
	if state == State.GRAB_HOLD:
		ai_state = AIState.ATTACK
		_ai_dash_want = false
		_ai_move_dir = _compute_cliff_throw_dir()
		return

	# 3) Guard Counter Execution (highest defensive-to-offensive priority inside GUARD_COUNTER_WINDOW!)
	if _guard_counter_timer > 0.0 and mp >= GUARD_COUNTER_MP_COST and state in [State.GUARD, State.IDLE, State.MOVE]:
		if not _ai_counter_rolled:
			_ai_counter_rolled = true
			if randf() < float(prof["guard_counter_prob"]):
				_ai_pending_counter_timer = clampf(float(prof["reaction_delay"]) * 0.55, 0.02, 0.14)
			else:
				_ai_pending_counter_timer = -1.0
		if _ai_pending_counter_timer >= 0.0:
			_ai_pending_counter_timer -= delta
			if _ai_pending_counter_timer <= 0.0:
				_ai_pending_counter_timer = -1.0
				facing_dir = dir_to_target
				_update_visual_facing()
				ai_state = AIState.ATTACK
				_ai_move_dir = Vector3.ZERO
				_ai_dash_want = false
				_ai_guard_timer = 0.0
				if randf() < 0.65:
					try_strong_attack()
				else:
					try_weak_attack()
				_ai_attack_cooldown = 0.70 * cd_mult
				return
	else:
		_ai_counter_rolled = false
		_ai_pending_counter_timer = -1.0

	# 4) HP <= 50% Stage 1 [Q] Awakening & HP <= 30% Stage 2 [Q] Ultimate Awakening
	if not is_test_pacified and _try_ai_awakening(prof, eff_wave):
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		_ai_pending_guard_timer = 0.0
		return

	# 5) Pending Air Special Execution (Jump -> Apex -> Air Special!)
	if _ai_air_special_pending:
		_ai_air_special_timer -= delta
		if not is_on_floor():
			_ai_air_special_was_airborne = true
			_ai_move_dir = _make_cliff_safe_dir(dir_to_target, 1.4, 1.3)
			facing_dir = dir_to_target
			var near_apex := velocity.y <= 3.5 and global_position.y >= 0.75
			if (near_apex or _ai_air_special_timer <= 0.0) and mp >= float(accessory_cfg.get("mp_cost", 25.0)):
				_ai_air_special_pending = false
				ai_state = AIState.ATTACK
				_ai_move_dir = Vector3.ZERO
				_ai_dash_want = false
				try_special_skill()
				_ai_attack_cooldown = 1.15 * cd_mult
				return
		elif _ai_air_special_was_airborne or _ai_air_special_timer <= 0.0:
			_ai_air_special_pending = false

	# 6) Ongoing Charge Guard-Break Hold & Release
	if state == State.CHARGING:
		ai_state = AIState.CHARGE_BREAK
		_ai_dash_want = false
		_ai_move_dir = dir_to_target
		var should_release := _charge_elapsed >= _ai_charge_release_target
		var enemy_about_to_hit := flat_dist <= 2.6 and active_target.state == State.ATTACK and _charge_elapsed >= CHARGE_BREAK_TIME
		var target_escaped := flat_dist > 5.2 and _charge_elapsed >= 0.18
		if should_release or enemy_about_to_hit or target_escaped:
			facing_dir = dir_to_target
			_update_visual_facing()
			release_charge_strong()
			ai_state = AIState.ATTACK
			_ai_attack_cooldown = 1.05 * cd_mult
			if eff_wave == 3 and is_boss_unit():
				_ai_boss_recovery_timer = 0.42 if get_boss_phase() >= 3 else 0.58
		return
	elif ai_state == AIState.CHARGE_BREAK:
		ai_state = AIState.IDLE

	# 7) Active Guard Maintenance + Anti-Charge Escape
	if ai_state == AIState.GUARD:
		# Never keep guarding into a Guard-Break Charge attack!
		if active_target.state == State.CHARGING and flat_dist <= 4.6:
			ai_state = AIState.IDLE
			try_guard(false)
			if flat_dist <= 2.5 and _ai_attack_cooldown <= 0.0 and randf() < 0.55:
				facing_dir = dir_to_target
				try_weak_attack()
				_ai_attack_cooldown = 0.75 * cd_mult
			else:
				_start_low_guard_evasion()
			return

		if guard_hp <= LOW_GUARD_THRESHOLD or _is_guard_crushed:
			ai_state = AIState.IDLE
			try_guard(false)
			_start_low_guard_evasion()
			return

		# Gentle facing adjustment while guarding (keeps front guard reliable without snapping instantly on flanks)
		if flat_dist <= 6.5 and dir_to_target.length_squared() > 0.01:
			facing_dir = facing_dir.lerp(dir_to_target, clampf(delta * 4.5, 0.0, 1.0)).normalized()

		_ai_guard_timer -= delta
		_ai_move_dir = Vector3.ZERO
		_ai_dash_want = false
		if _ai_guard_timer <= 0.0:
			ai_state = AIState.IDLE
			try_guard(false)
		else:
			try_guard(true)
		return

	# 8) Pending Delayed Guard Reaction Countdown (respects difficulty reaction_delay!)
	if _ai_pending_guard_timer > 0.0:
		_ai_pending_guard_timer -= delta
		if _ai_pending_guard_timer <= 0.0:
			if is_on_floor() and state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE] and guard_hp > LOW_GUARD_THRESHOLD and not _is_guard_crushed:
				var proj_check := _find_incoming_projectile_threat()
				var melee_still_active := flat_dist <= 4.4 and active_target.state in [State.ATTACK, State.CHASE_DASH]
				if melee_still_active or not proj_check.is_empty():
					if active_target.state != State.CHARGING:
						if _ai_pending_guard_face.length_squared() > 0.01:
							facing_dir = _ai_pending_guard_face.normalized()
							_update_visual_facing()
						ai_state = AIState.GUARD
						_ai_guard_timer = _ai_pending_guard_dur
						_ai_combo_remaining = 0
						_ai_move_dir = Vector3.ZERO
						_ai_dash_want = false
						_ai_ambush_timer = 0.0
						try_guard(true)
						return

	# 9) Ongoing Evasive Movement (after low guard / anti-charge escape / ukemi)
	if _ai_evade_timer > 0.0:
		_ai_evade_timer -= delta
		ai_state = AIState.SPACING
		_ai_dash_want = false
		_ai_evade_dir = _make_cliff_safe_dir(_ai_evade_dir, 1.5, 1.4)
		_ai_move_dir = _ai_evade_dir
		return

	# 10) Threat Reaction: Opponent CHARGING, Incoming Projectiles, or Nearby Attack/Chase
	if not is_test_pacified and _ai_react_cooldown <= 0.0 and state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE]:
		# 10a) Opponent CHARGING (guard-break threat!) -> Interrupt, Grab, or Evade (NEVER guard!)
		if active_target.state == State.CHARGING and flat_dist <= 4.6:
			_ai_react_cooldown = 0.65 * cd_mult
			if body_morph_id == "" and flat_dist <= 2.2 and is_on_floor() and randf() < 0.45:
				facing_dir = dir_to_target
				if try_grab():
					ai_state = AIState.ATTACK
					_ai_attack_cooldown = 1.0 * cd_mult
					return
			if flat_dist <= 2.6 and _ai_attack_cooldown <= 0.0 and randf() < 0.55:
				facing_dir = dir_to_target
				ai_state = AIState.ATTACK
				_ai_move_dir = Vector3.ZERO
				_ai_dash_want = false
				try_weak_attack()
				_ai_attack_cooldown = 0.70 * cd_mult
				return
			_start_low_guard_evasion()
			return

		# 10b) Incoming Enemy Projectile Threat
		var proj_threat := _find_incoming_projectile_threat()
		if not proj_threat.is_empty():
			_ai_react_cooldown = 0.55 * cd_mult
			var p_breaks := bool(proj_threat.get("breaks_guard", false))
			var p_face: Vector3 = proj_threat.get("face_dir", dir_to_target)
			if p_breaks or guard_hp <= LOW_GUARD_THRESHOLD or _is_guard_crushed:
				if randf() < float(prof["proj_guard_prob"]):
					_start_low_guard_evasion()
					return
			elif randf() < float(prof["proj_guard_prob"]) and is_on_floor():
				_arm_delayed_guard(float(prof["reaction_delay"]), randf_range(0.35, 0.58), p_face)

		# 10c) Nearby Melee / Chase Dash Attack Threat
		elif flat_dist <= (4.6 if active_target.state == State.CHASE_DASH else 3.5) and absf(to_target.y) <= 2.2 and active_target.state in [State.ATTACK, State.CHASE_DASH]:
			_ai_react_cooldown = 0.72 * cd_mult
			var atk_breaks_guard := bool(active_target._active_move.get("breaks_guard", false))
			if atk_breaks_guard and (prof["difficulty"] == Difficulty.HARD or prof["difficulty"] == Difficulty.BOSS):
				if randf() < float(prof["guard_prob"]):
					_start_low_guard_evasion()
					return
			if randf() < float(prof["guard_prob"]) and is_on_floor():
				if guard_hp > LOW_GUARD_THRESHOLD and not _is_guard_crushed:
					_arm_delayed_guard(float(prof["reaction_delay"]), randf_range(0.45, 0.75), dir_to_target)
				else:
					_start_low_guard_evasion()
					return

	# 11) Chase Follow-Up (air chase dash after launching opponent!)
	if _chase_window_timer > 0.0 and is_instance_valid(_chase_target) and not _chase_target.is_dead_or_respawning:
		if state in [State.IDLE, State.MOVE] and _ai_attack_cooldown <= 0.35 and randf() < float(prof["chase_followup_prob"]):
			facing_dir = dir_to_target
			ai_state = AIState.ATTACK
			_ai_move_dir = Vector3.ZERO
			_ai_dash_want = false
			try_weak_attack()
			_ai_attack_cooldown = 0.85 * cd_mult
			return

	# 12) Execute Ongoing Combo Chain (C -> C -> C or C -> C -> X launcher!)
	if _ai_combo_remaining > 0:
		if flat_dist > 3.2 or active_target.state == State.DOWNED or active_target.is_invincible():
			_ai_combo_remaining = 0
		else:
			ai_state = AIState.ATTACK
			_ai_move_dir = Vector3.ZERO
			_ai_dash_want = false
			facing_dir = dir_to_target
			_ai_combo_step_timer -= delta
			if _ai_combo_step_timer <= 0.0:
				_ai_combo_remaining -= 1
				_ai_combo_step_timer = clampf(0.24 * cd_mult, 0.14, 0.30)
				if _ai_combo_remaining == 0 and _ai_combo_finish_strong:
					try_strong_attack()
					_ai_combo_finish_strong = false
				else:
					try_weak_attack()
				if _ai_combo_remaining == 0 and _ai_spacing_cd <= 0.0:
					if int(prof["difficulty"]) == int(Difficulty.EASY):
						_ai_attack_cooldown = _scale_attack_cooldown(1.0, prof)
						_enter_spacing(randf_range(0.85, 1.35))
					elif randf() < float(prof["spacing_prob"]) * 0.65:
						_enter_spacing(randf_range(0.35, 0.60))
			return

	# 13) Wave 3 Boss Fair Recovery Window (brief readable punish window after big boss patterns)
	if _ai_boss_recovery_timer > 0.0:
		ai_state = AIState.SPACING
		_ai_dash_want = false
		var strafe_v := Vector3(-dir_to_target.z, 0.0, dir_to_target.x) * _ai_strafe_sign
		_ai_move_dir = _make_cliff_safe_dir((strafe_v * 0.8 + dir_to_target * 0.2).normalized(), 1.5, 1.4)
		return

	# 14) Respect Downed / Invincible Opponent (Spacing instead of whiffing!)
	if active_target.state == State.DOWNED or active_target.is_invincible():
		if flat_dist < 4.4:
			ai_state = AIState.SPACING
			_ai_dash_want = false
			var away_dir := -dir_to_target
			var side_dir := Vector3(-dir_to_target.z, 0.0, dir_to_target.x) * _ai_strafe_sign
			_ai_move_dir = _make_cliff_safe_dir((away_dir * 0.65 + side_dir * 0.75).normalized(), 1.6, 1.4)
			return
		elif flat_dist <= 6.2:
			ai_state = AIState.SPACING
			_ai_dash_want = false
			var side_only := Vector3(-dir_to_target.z, 0.0, dir_to_target.x) * _ai_strafe_sign
			_ai_move_dir = _make_cliff_safe_dir(side_only, 1.6, 1.4)
			return

	# 15) Ongoing Dash Ambush (대시 기습) Execution
	if ai_state == AIState.AMBUSH and _ai_ambush_timer > 0.0:
		_ai_ambush_timer -= delta
		if _process_dash_ambush(active_target, to_target, dir_to_target, flat_dist, prof, eff_wave, cd_mult):
			return
		if _ai_ambush_timer <= 0.0:
			ai_state = AIState.IDLE
			_ai_dash_want = false

	# 16) Opportunistic Dash Strike (if already in State.DASH from chasing)
	if state == State.DASH and flat_dist <= 3.6 and flat_dist >= 1.5 and absf(to_target.y) <= 1.8 and _ai_attack_cooldown <= 0.0:
		if _execute_dash_strike(active_target, dir_to_target, flat_dist, prof, eff_wave, cd_mult):
			return

	# 17) Ongoing Spacing / Footsies (거리 벌리기 & Zoner Kiting)
	if ai_state == AIState.SPACING and _ai_spacing_timer > 0.0:
		_ai_spacing_timer -= delta
		if _process_spacing_state(active_target, dir_to_target, flat_dist, to_target.y, prof, cd_mult):
			return
		if _ai_spacing_timer <= 0.0:
			ai_state = AIState.IDLE

	# 18) Wave 3 Final Boss Dedicated Multi-Pattern Cycle (Phase 1 / 2 / 3)
	if eff_wave == 3 and is_boss_unit() and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE, State.DASH]:
		if _try_boss_wave3_pattern(active_target, to_target, dir_to_target, flat_dist, prof, cd_mult):
			return

	# 19) Mid-Range Aimed Skills & Ranged Pressure (3.2m - aim_range)
	var max_aim_r := minf(get_aim_range(), 11.5)
	var is_easy_mode := (int(prof["difficulty"]) == int(Difficulty.EASY))
	var stall_threshold := 3.2 if is_easy_mode else 1.2
	if not is_test_pacified and _ai_neutral_stall_timer >= stall_threshold and (not is_easy_mode or _ai_attack_cooldown <= 0.15) and is_on_floor() and state in [State.IDLE, State.MOVE, State.DASH, State.BRAKE, State.GUARD]:
		_ai_spacing_timer = 0.0
		try_guard(false)
		_ai_attack_cooldown = minf(_ai_attack_cooldown, 0.05)
		if flat_dist <= 2.6:
			if active_target.state == State.GUARD and can_start_charge_strong() and randf() < 0.60:
				_ai_neutral_stall_timer = 0.40
				_begin_charge_break(dir_to_target)
				return
			elif body_morph_id == "" and active_target.state == State.GUARD and try_grab():
				_ai_neutral_stall_timer = 0.0
				return
			else:
				facing_dir = dir_to_target
				_update_visual_facing()
				_ai_neutral_stall_timer = 0.0
				if _execute_close_range_offense(active_target, dir_to_target, flat_dist, prof, eff_wave, cd_mult):
					return
		elif _is_zoner_archetype() and flat_dist <= max_aim_r and mp >= 18.0:
			_ai_neutral_stall_timer = 0.0
			if _execute_midrange_skill(active_target, dir_to_target, flat_dist, prof, cd_mult):
				return
		else:
			ai_state = AIState.AMBUSH
			_ai_ambush_timer = 0.95
			_ai_ambush_cd = 1.1 * cd_mult
			_ai_ambush_flank_angle = 0.0
			_ai_move_dir = _make_cliff_safe_dir(dir_to_target, 1.8, 1.5)
			_ai_dash_want = true
			_ai_neutral_stall_timer = 0.45
			facing_dir = _ai_move_dir
			start_dash()
			return

	if flat_dist >= 3.2 and flat_dist <= max_aim_r and absf(to_target.y) <= 2.6 and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE, State.DASH]:
		var zoner_bonus := 0.25 if _is_zoner_archetype() else 0.0
		var enraged_bonus := 0.16 if (is_awakened or hp <= max_hp * 0.50) else 0.0
		var aim_chance := clampf(float(prof["aim_skill_prob"]) + zoner_bonus + enraged_bonus, 0.08, 0.90)
		if mp >= 16.0 and randf() < aim_chance:
			if _execute_midrange_skill(active_target, dir_to_target, flat_dist, prof, cd_mult):
				return

	# 20) Close-Range Combat Decisions (<= 2.6m)
	if flat_dist <= 2.6 and absf(to_target.y) <= 1.8 and _ai_attack_cooldown <= 0.0 and state in [State.IDLE, State.MOVE, State.DASH]:
		if _execute_close_range_offense(active_target, dir_to_target, flat_dist, prof, eff_wave, cd_mult):
			return

	# 21) Trigger Spacing / Zoner Kiting when appropriate (suppressed when neutral has stalled)
	if _ai_spacing_cd <= 0.0 and _ai_neutral_stall_timer < 0.75 and is_on_floor() and state in [State.IDLE, State.MOVE]:
		var low_guard := guard_hp <= LOW_GUARD_THRESHOLD + 12.0
		var zoner_too_close := _is_zoner_archetype() and flat_dist < ZONER_PREF_MIN
		var low_mp_kite := mp < 20.0 and flat_dist < 4.2 and (_is_zoner_archetype() or eff_wave == 2)
		if low_guard or (zoner_too_close and randf() < float(prof["spacing_prob"]) + 0.18) or (low_mp_kite and randf() < float(prof["spacing_prob"])):
			_enter_spacing(randf_range(0.55, 1.05))
			return

	# 22) Trigger Deliberate Dash Ambush (대시 기습) from mid-to-long range!
	if _ai_ambush_cd <= 0.0 and flat_dist >= AMBUSH_MIN_DIST and flat_dist <= AMBUSH_MAX_DIST and absf(to_target.y) <= 2.2 and is_on_floor() and state in [State.IDLE, State.MOVE]:
		var ambush_chance := float(prof["dash_ambush_prob"])
		if _is_zoner_archetype():
			ambush_chance *= 0.45
		if randf() < ambush_chance:
			var flank_sign := -1.0 if randf() < 0.5 else 1.0
			var desired_ambush := dir_to_target.rotated(Vector3.UP, flank_sign * 0.34)
			if not ArenaBuilder.is_position_near_open_edge(global_position + desired_ambush * 2.2, 1.6):
				ai_state = AIState.AMBUSH
				_ai_ambush_timer = randf_range(0.65, 1.20)
				_ai_ambush_cd = randf_range(1.6, 2.8) * cd_mult
				_ai_ambush_flank_angle = flank_sign * randf_range(0.20, 0.42)
				_ai_move_dir = _make_cliff_safe_dir(desired_ambush, 1.8, 1.5)
				_ai_dash_want = true
				start_dash()
				return

	# 23) Default Movement: Flank-aware Chase (for Escort) or Standard Chase (with cliff avoidance)
	var move_goal_dir := dir_to_target
	if eff_wave == 3 and is_escort_unit() and flat_dist > 2.3:
		move_goal_dir = _compute_escort_flank_dir(active_target, dir_to_target, flat_dist)

	var desired_stop := ZONER_PREF_MIN if _is_zoner_archetype() else (2.05 if is_easy_mode else 1.65)
	var dash_chase_thresh := 7.5 if is_easy_mode else DASH_CHASE_DIST
	if flat_dist > desired_stop:
		ai_state = AIState.CHASE
		var safe_desired := _make_cliff_safe_dir(move_goal_dir, 1.6, 1.4)
		var near_edge_ahead := ArenaBuilder.is_position_near_open_edge(global_position + move_goal_dir * 1.8, 1.5)
		if not near_edge_ahead and flat_dist >= dash_chase_thresh and is_on_floor():
			_ai_dash_want = true
		else:
			_ai_dash_want = false
		_ai_move_dir = safe_desired

		if to_target.y > 1.2 and flat_dist < 5.5 and is_on_floor():
			try_jump()
	else:
		if not is_test_pacified and _ai_neutral_stall_timer < 0.75 and _ai_attack_cooldown > 0.25 and _ai_spacing_cd <= 0.0 and randf() < float(prof["spacing_prob"]) * 0.20:
			_enter_spacing(randf_range(0.32, 0.52))
		else:
			ai_state = AIState.IDLE
			_ai_move_dir = Vector3.ZERO
			_ai_dash_want = false


# --- Awakening Helper (HP <= 50% Stage 1 & HP <= 30% Stage 2) ---

func _try_ai_awakening(prof: Dictionary, eff_wave: int) -> bool:
	if not (state in [State.IDLE, State.MOVE, State.AIMING, State.DASH, State.BRAKE, State.GUARD]):
		return false

	# Stage 2 [Q] Ultimate Awakening (e.g., Kaido Azure Dragon -> Azure Dragon Hybrid at HP <= 30%!)
	if is_awakened and awakening_stage == 1 and _awakening_stage_lock <= 0.0 and not _ai_stage2_awakened_this_stock:
		if hp <= max_hp * 0.30 and not RIG_DISPATCHER.get_stage2_awakening_info(int(accessory_id)).is_empty():
			if try_activate_awakening():
				_ai_stage2_awakened_this_stock = true
				_ai_attack_cooldown = 0.25
				return true

	# Stage 1 [Q] Awakening (PVE managed bosses trigger Stage 1 at PHASE_TRANSITION completion)
	if not is_awakened:
		if pve_managed_boss and not _ai_stage1_awakened_this_stock:
			return false
		var organic_ready := awakening_gauge >= 100.0
		var hp50_trigger := bool(prof["allow_hp50_awaken"]) and hp <= max_hp * 0.50 and not _ai_stage1_awakened_this_stock
		# If Stage 1 expired before Stage 2 triggered on a Stage-2-capable Boss, allow re-entering Stage 1 at <= 30% HP
		var boss_stage2_reentry := (
			eff_wave == 3
			and is_boss_unit()
			and hp <= max_hp * 0.30
			and not _ai_stage2_awakened_this_stock
			and not RIG_DISPATCHER.get_stage2_awakening_info(int(accessory_id)).is_empty()
		)
		if organic_ready or hp50_trigger or boss_stage2_reentry:
			awakening_gauge = 100.0
			if try_activate_awakening():
				_ai_stage1_awakened_this_stock = true
				_ai_attack_cooldown = 0.28
				return true

	return false


# --- Defensive Helpers ---

func _arm_delayed_guard(delay: float, duration: float, face_dir: Vector3) -> void:
	_ai_pending_guard_timer = maxf(0.015, delay)
	_ai_pending_guard_dur = duration
	_ai_pending_guard_face = face_dir


func _find_incoming_projectile_threat() -> Dictionary:
	if not is_instance_valid(projectiles_parent):
		return {}
	var my_center := global_position + Vector3(0.0, 0.9, 0.0)
	var best_threat: Dictionary = {}
	var best_tti := 0.48

	for child in projectiles_parent.get_children():
		if not (child is CombatProjectile):
			continue
		var proj := child as CombatProjectile
		if proj.owner_fighter == self or is_allied_with(proj.owner_fighter):
			continue
		var to_me := my_center - proj.global_position
		var dist := to_me.length()
		if dist > 10.0:
			continue
		var vel_len := proj.velocity.length()
		if vel_len < 0.8:
			continue
		var heading_dot := (proj.velocity / vel_len).dot(to_me / maxf(dist, 0.001))
		var is_bomb_near := proj.explode_radius > 0.0 and dist <= proj.explode_radius + 2.4
		if heading_dot < 0.72 and not is_bomb_near:
			continue
		var tti := dist / vel_len
		if tti < best_tti or is_bomb_near:
			best_tti = minf(tti, best_tti)
			# FighterBase front guard checks facing_dir against attacker.global_position!
			var face_target := proj.global_position
			if is_instance_valid(proj.owner_fighter):
				face_target = proj.owner_fighter.global_position
			var f_vec := face_target - global_position
			f_vec.y = 0.0
			best_threat = {
				"tti": tti,
				"breaks_guard": proj.breaks_guard or proj.explode_radius > 0.0,
				"face_dir": f_vec.normalized() if f_vec.length_squared() > 0.001 else facing_dir,
			}
	return best_threat


# --- Spacing, Dash Ambush & Boss Wave 3 Patterns ---

func _enter_spacing(duration: float) -> void:
	ai_state = AIState.SPACING
	_ai_spacing_timer = duration
	_ai_spacing_cd = duration + randf_range(0.9, 1.7)
	_ai_dash_want = false


func _process_spacing_state(
	active_target: FighterBase,
	dir_to_target: Vector3,
	flat_dist: float,
	dy: float,
	prof: Dictionary,
	cd_mult: float
) -> bool:
	_ai_dash_want = false
	var is_zoner := _is_zoner_archetype()
	var pref_min := ZONER_PREF_MIN if is_zoner else 3.2
	var pref_max := ZONER_PREF_MAX if is_zoner else 5.8

	# While spacing at optimal distance, weave aimed ranged attacks!
	if _ai_attack_cooldown <= 0.0 and flat_dist >= 3.2 and flat_dist <= minf(get_aim_range(), 11.0) and absf(dy) <= 2.5 and mp >= 16.0:
		if active_target.state != State.DOWNED and not active_target.is_invincible():
			var poke_prob := float(prof["aim_skill_prob"]) + (0.20 if is_zoner else 0.0)
			if randf() < poke_prob:
				if _execute_midrange_skill(active_target, dir_to_target, flat_dist, prof, cd_mult):
					_ai_spacing_timer = 0.0
					return true

	var side := Vector3(-dir_to_target.z, 0.0, dir_to_target.x) * _ai_strafe_sign
	var move_raw: Vector3
	if flat_dist < pref_min:
		move_raw = (-dir_to_target * 0.72 + side * 0.68).normalized()
	elif flat_dist > pref_max:
		move_raw = (dir_to_target * 0.65 + side * 0.75).normalized()
	else:
		move_raw = side.normalized()

	_ai_move_dir = _make_cliff_safe_dir(move_raw, 1.6, 1.45)
	return true


func _process_dash_ambush(
	active_target: FighterBase,
	to_target: Vector3,
	dir_to_target: Vector3,
	flat_dist: float,
	prof: Dictionary,
	eff_wave: int,
	cd_mult: float
) -> bool:
	if flat_dist <= 3.6 and absf(to_target.y) <= 1.8 and _ai_attack_cooldown <= 0.0:
		if _execute_dash_strike(active_target, dir_to_target, flat_dist, prof, eff_wave, cd_mult):
			_ai_ambush_timer = 0.0
			return true

	# Curve approach on flank angle when far, tighten straight onto target as distance closes
	var curve_weight := clampf((flat_dist - 2.6) / 4.5, 0.0, 1.0)
	var angled := dir_to_target.rotated(Vector3.UP, _ai_ambush_flank_angle * curve_weight)
	if ArenaBuilder.is_position_near_open_edge(global_position + angled * 1.9, 1.5):
		_ai_dash_want = false
		_ai_ambush_timer = 0.0
		ai_state = AIState.CHASE
		_ai_move_dir = _make_cliff_safe_dir(dir_to_target, 1.6, 1.4)
		return true

	_ai_move_dir = angled.normalized()
	_ai_dash_want = true
	if is_on_floor() and state in [State.IDLE, State.MOVE, State.BRAKE]:
		start_dash()
	return true


func _execute_dash_strike(
	active_target: FighterBase,
	dir_to_target: Vector3,
	flat_dist: float,
	prof: Dictionary,
	eff_wave: int,
	cd_mult: float
) -> bool:
	if active_target.state == State.DOWNED or active_target.is_invincible():
		return false

	facing_dir = dir_to_target
	_update_visual_facing()
	var sp_cost: float = float(accessory_cfg.get("mp_cost", 25.0))

	# Against turtle-guarding opponent up close, grab directly to punish! (Legacy roster ONLY — 3-Body uses Heavy XC grab)
	if body_morph_id == "" and active_target.state == State.GUARD and flat_dist <= GRAB_RADIUS and is_on_floor() and randf() < 0.45:
		_ai_dash_want = false
		_ai_move_dir = Vector3.ZERO
		if try_grab():
			ai_state = AIState.ATTACK
			_ai_attack_cooldown = 1.05 * cd_mult
			return true

	# Dash Special (State.DASH -> try_special_skill())
	var dash_sp_prob := float(prof["special_aggression"]) * (0.95 if (is_awakened or eff_wave == 3) else 0.65)
	if state == State.DASH and mp >= sp_cost and randf() < dash_sp_prob:
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		try_special_skill()
		_ai_dash_want = false
		_ai_attack_cooldown = _scale_attack_cooldown(1.20, prof)
		return true

	# Dash Strong (high chance vs guarding opponent to break/pressure guard)
	var strong_chance := 0.72 if active_target.state == State.GUARD else 0.48
	if randf() < strong_chance:
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		try_strong_attack()
		_ai_dash_want = false
		_ai_attack_cooldown = _scale_attack_cooldown(1.05, prof)
		return true

	# Dash Weak (fast gap-close starter)
	ai_state = AIState.ATTACK
	_ai_move_dir = Vector3.ZERO
	try_weak_attack()
	_ai_dash_want = false
	_ai_attack_cooldown = _scale_attack_cooldown(0.82, prof)
	return true


func _try_boss_wave3_pattern(
	active_target: FighterBase,
	to_target: Vector3,
	dir_to_target: Vector3,
	flat_dist: float,
	prof: Dictionary,
	cd_mult: float
) -> bool:
	var phase := get_boss_phase()
	var sp_cost: float = float(accessory_cfg.get("mp_cost", 25.0))
	var pat := _ai_boss_pattern_idx % 4

	# Phase 1 (HP > 50%): Heavy Bruiser + Charge Guard-Break + Mid-range Bolo Breath
	if phase == 1:
		if active_target.state == State.GUARD and flat_dist <= 3.3 and can_start_charge_strong():
			_begin_charge_break(dir_to_target)
			_ai_boss_pattern_idx += 1
			return true
		if pat == 1 and flat_dist >= 3.8 and flat_dist <= 9.5 and mp >= 16.0:
			_ai_boss_pattern_idx += 1
			_execute_aimed_attack(active_target, "aim_weak" if randf() < 0.6 else "aim_strong")
			_ai_attack_cooldown = 1.10 * cd_mult
			_ai_boss_recovery_timer = 0.50
			return true
		if pat == 3 and flat_dist <= 3.1 and can_start_charge_strong() and randf() < float(prof["charge_break_prob"]):
			_ai_boss_pattern_idx += 1
			_begin_charge_break(dir_to_target)
			return true
		_ai_boss_pattern_idx += 1
		return false

	# Phase 2 (HP <= 50%, Stage 1 Awakened) & Phase 3 (HP <= 30%, Stage 2 Ultimate Awakened):
	# Structured multi-pattern boss cycle with short fair recovery windows!
	var fair_rec := 0.36 if phase >= 3 else 0.54
	if pat == 0:
		_ai_boss_pattern_idx += 1
		if flat_dist >= 3.4 and flat_dist <= 10.5 and is_on_floor():
			# Pattern 0: Dash Special Rush (Ragnaraku / Gryphon / Dash Strong)
			ai_state = AIState.AMBUSH
			_ai_ambush_timer = 0.95
			_ai_ambush_flank_angle = (-1.0 if randf() < 0.5 else 1.0) * 0.18
			_ai_move_dir = _make_cliff_safe_dir(dir_to_target, 1.8, 1.5)
			_ai_dash_want = true
			start_dash()
			return true
	elif pat == 1:
		_ai_boss_pattern_idx += 1
		if flat_dist >= 2.6 and flat_dist <= 11.0 and mp >= 16.0:
			# Pattern 1: Aimed Breath / Demolition Gust
			_execute_aimed_attack(active_target, "aim_strong" if phase >= 3 else ("aim_weak" if randf() < 0.55 else "aim_strong"))
			_ai_attack_cooldown = 0.95 * cd_mult
			_ai_boss_recovery_timer = fair_rec
			return true
	elif pat == 2:
		_ai_boss_pattern_idx += 1
		if flat_dist <= 5.8 and is_on_floor() and mp >= sp_cost:
			# Pattern 2: Air Special Twister Dive (Jump -> Apex -> try_special_skill())
			facing_dir = dir_to_target
			_update_visual_facing()
			_ai_air_special_pending = true
			_ai_air_special_was_airborne = false
			_ai_air_special_timer = 0.55
			_ai_move_dir = _make_cliff_safe_dir(dir_to_target, 1.5, 1.4)
			_ai_dash_want = false
			try_jump()
			_ai_attack_cooldown = 1.05 * cd_mult
			_ai_boss_recovery_timer = fair_rec
			return true
	elif pat == 3:
		_ai_boss_pattern_idx += 1
		if flat_dist <= 4.4 and absf(to_target.y) <= 2.2:
			# Pattern 3: Ground Ultimate Special (Flaming Dragon) or Charge Guard-Break
			if active_target.state == State.GUARD and flat_dist <= 3.2 and can_start_charge_strong() and randf() < float(prof["charge_break_prob"]) * 0.65:
				_begin_charge_break(dir_to_target)
				return true
			if mp >= sp_cost:
				ai_state = AIState.ATTACK
				_ai_move_dir = Vector3.ZERO
				_ai_dash_want = false
				facing_dir = dir_to_target
				_update_visual_facing()
				try_special_skill()
				_ai_attack_cooldown = 1.15 * cd_mult
				_ai_boss_recovery_timer = fair_rec + 0.12
				return true

	return false


func _scale_attack_cooldown(base_sec: float, prof: Dictionary) -> float:
	if int(prof.get("difficulty", Difficulty.NORMAL)) == int(Difficulty.EASY):
		var cd_min := float(prof.get("attack_cd_min", 1.8))
		var cd_max := float(prof.get("attack_cd_max", 2.6))
		return randf_range(cd_min, cd_max)
	return base_sec * float(prof.get("decision_cd_mult", 1.0))


func _execute_midrange_skill(
	active_target: FighterBase,
	dir_to_target: Vector3,
	flat_dist: float,
	prof: Dictionary,
	cd_mult: float
) -> bool:
	if challenge_fair_kit_enabled and _challenge_ranged_burst_cd > 0.0:
		return false
	var sp_cost: float = float(accessory_cfg.get("mp_cost", 25.0))
	var roll := randf()

	# Awakened / HP <= 50% unlocks Aimed Special (Z+XC) and Air Special patterns!
	var unlocked_ult := is_awakened or hp <= max_hp * 0.50
	if unlocked_ult and mp >= sp_cost and roll < float(prof["special_aggression"]) * 0.45:
		if flat_dist <= 5.6 and is_on_floor() and randf() < 0.45:
			# Jump -> Air Special dive!
			facing_dir = dir_to_target
			_update_visual_facing()
			_ai_air_special_pending = true
			_ai_air_special_was_airborne = false
			_ai_air_special_timer = 0.55
			_ai_move_dir = _make_cliff_safe_dir(dir_to_target, 1.5, 1.4)
			_ai_dash_want = false
			try_jump()
			_ai_attack_cooldown = _scale_attack_cooldown(1.25, prof)
			return true
		else:
			_execute_aimed_attack(active_target, "aim_special")
			_ai_attack_cooldown = _scale_attack_cooldown(1.35, prof)
			return true

	if mp >= 16.0 and (active_target.state == State.GUARD or roll < 0.48):
		_execute_aimed_attack(active_target, "aim_strong")
		_ai_attack_cooldown = _scale_attack_cooldown(1.15, prof)
		return true
	elif mp >= 12.0:
		_execute_aimed_attack(active_target, "aim_weak")
		_ai_attack_cooldown = _scale_attack_cooldown(0.95, prof)
		return true

	return false


func _execute_close_range_offense(
	active_target: FighterBase,
	dir_to_target: Vector3,
	flat_dist: float,
	prof: Dictionary,
	eff_wave: int,
	cd_mult: float
) -> bool:
	facing_dir = dir_to_target
	_update_visual_facing()
	_ai_move_dir = Vector3.ZERO
	_ai_dash_want = false
	var is_easy := (int(prof.get("difficulty", Difficulty.NORMAL)) == int(Difficulty.EASY))
	var sp_cost: float = float(accessory_cfg.get("mp_cost", 25.0))

	# Anti-Guard Tactics: Grab or Charge Guard-Break!
	if active_target.state == State.GUARD:
		if body_morph_id == "" and flat_dist <= GRAB_RADIUS and is_on_floor() and randf() < (0.14 if is_easy else 0.48):
			if try_grab():
				ai_state = AIState.ATTACK
				_ai_attack_cooldown = _scale_attack_cooldown(1.10, prof)
				return true
		if can_start_charge_strong() and randf() < float(prof["charge_break_prob"]):
			_begin_charge_break(dir_to_target)
			return true

	# Ground Special / Ultimate
	var sp_chance := float(prof["special_aggression"]) * (0.62 if (is_awakened or hp <= max_hp * 0.50) else 0.42)
	if mp >= sp_cost and randf() < sp_chance:
		ai_state = AIState.ATTACK
		try_special_skill()
		_ai_attack_cooldown = _scale_attack_cooldown(1.35, prof)
		return true

	# Occasional Charge Guard-Break mixup on HARD / BOSS
	if can_start_charge_strong() and randf() < float(prof["charge_break_prob"]) * 0.28:
		_begin_charge_break(dir_to_target)
		return true

	# Melee Combo (scaled by combo_extend_rate & Wave)
	ai_state = AIState.ATTACK
	var roll := randf()
	if roll < 0.68:
		var extra_hits := 0
		if is_easy or eff_wave == 1:
			extra_hits = 1 if randf() < float(prof["combo_extend_rate"]) else 0
		else:
			if randf() < float(prof["combo_extend_rate"]):
				extra_hits = 2 if randf() < float(prof["combo_extend_rate"]) else 1
		_ai_combo_remaining = mini(extra_hits, CHALLENGE_SANITIZER.MAX_COMBO_CHAIN_HITS - 1) if challenge_fair_kit_enabled else extra_hits
		_ai_combo_finish_strong = (not is_easy) and _ai_combo_remaining >= 1 and randf() < float(prof["combo_extend_rate"]) * 0.65
		_ai_combo_step_timer = clampf(0.28 if is_easy else (0.24 * cd_mult), 0.14, 0.34)
		try_weak_attack()
		_ai_attack_cooldown = _scale_attack_cooldown(0.95 if (not is_easy and eff_wave != 1) else 1.30, prof)
	else:
		try_strong_attack()
		_ai_attack_cooldown = _scale_attack_cooldown(1.05 if (not is_easy and eff_wave != 1) else 1.40, prof)
		if is_easy and _ai_spacing_cd <= 0.0:
			_enter_spacing(randf_range(0.85, 1.30))
	return true


func _begin_charge_break(dir_to_target: Vector3) -> void:
	facing_dir = dir_to_target
	_update_visual_facing()
	ai_state = AIState.CHARGE_BREAK
	_ai_move_dir = dir_to_target
	_ai_dash_want = false
	_ai_combo_remaining = 0
	_ai_charge_release_target = CHARGE_BREAK_TIME + randf_range(0.04, 0.14)
	start_charge_strong()


func _execute_aimed_attack(target: FighterBase, kind: String) -> void:
	if not is_instance_valid(target):
		return
	var to_t := target.global_position - global_position
	to_t.y = 0.0
	if to_t.length_squared() > 0.001:
		facing_dir = to_t.normalized()
		_update_visual_facing()

	# Lock target & cursor cleanly; hold _ai_aim_hold_active ONLY for the synchronous cast call
	_aim_locked_target = target
	aim_cursor_pos = target.global_position
	_aim_was_active = true
	ai_state = AIState.ATTACK
	_ai_move_dir = Vector3.ZERO
	_ai_dash_want = false

	_ai_aim_hold_active = true
	if kind == "aim_special":
		try_special_skill()
	elif kind == "aim_strong":
		try_aim_strong()
	else:
		try_aim_weak()
	_ai_aim_hold_active = false
	if challenge_fair_kit_enabled:
		_challenge_ranged_burst_cd = CHALLENGE_SANITIZER.ENEMY_RANGED_BURST_COOLDOWN_SEC


# --- Spatial / Cliff / Escort Helpers ---

func _find_allied_boss() -> EnemyAIFighter:
	if team_id < 0:
		return null
	for node in get_tree().get_nodes_in_group("fighters"):
		if node == self or not is_instance_valid(node):
			continue
		if node is EnemyAIFighter:
			var ally := node as EnemyAIFighter
			if ally.team_id == team_id and not ally.is_dead_or_respawning and ally.is_boss_unit():
				return ally
	return null


func _compute_escort_flank_dir(target: FighterBase, dir_to_target: Vector3, flat_dist: float) -> Vector3:
	var boss := _find_allied_boss()
	if not is_instance_valid(boss):
		return dir_to_target
	var boss_to_tgt := target.global_position - boss.global_position
	boss_to_tgt.y = 0.0
	if boss_to_tgt.length_squared() < 0.01:
		return dir_to_target
	var boss_dir := boss_to_tgt.normalized()
	# Choose flank side perpendicular to the Boss->Player line
	var perp := Vector3(-boss_dir.z, 0.0, boss_dir.x) * _ai_strafe_sign
	var flank_pos := target.global_position + perp * 2.8 + boss_dir * 1.4
	if ArenaBuilder.is_position_near_open_edge(flank_pos, 1.8):
		flank_pos = target.global_position - perp * 2.8
	if ArenaBuilder.is_position_near_open_edge(flank_pos, 1.8):
		return dir_to_target
	var to_flank := flank_pos - global_position
	to_flank.y = 0.0
	if to_flank.length() < 0.8 or flat_dist < 2.6:
		return dir_to_target
	return to_flank.normalized()


func _compute_cliff_throw_dir() -> Vector3:
	# Aim grab throw toward the nearest open ring-out edge (or nearest barrier wall on CLOSED_ARENA for wall-splat!)
	var half_x: float = ArenaBuilder.ARENA_HALF_X
	var half_z: float = ArenaBuilder.ARENA_HALF_Z
	if ArenaBuilder.current_stage == ArenaBuilder.StageId.CLOSED_ARENA:
		half_x = ArenaBuilder.CLOSED_HALF_X
		half_z = ArenaBuilder.CLOSED_HALF_Z
	elif ArenaBuilder.current_stage == ArenaBuilder.StageId.ROOFTOP_RING:
		half_x = ArenaBuilder.ROOFTOP_HALF_X
		half_z = ArenaBuilder.ROOFTOP_HALF_Z

	var candidates: Array[Vector3] = [
		Vector3(half_x, 0.0, global_position.z),
		Vector3(-half_x, 0.0, global_position.z),
		Vector3(global_position.x if ArenaBuilder.current_stage == ArenaBuilder.StageId.CLOSED_ARENA else clampf(global_position.x, -6.5, 6.5), 0.0, half_z),
	]
	if ArenaBuilder.current_stage in [ArenaBuilder.StageId.ROOFTOP_RING, ArenaBuilder.StageId.CLOSED_ARENA]:
		candidates.append(Vector3(global_position.x, 0.0, -half_z))

	var best_dir := facing_dir
	var best_d := 999.0
	for edge_pt in candidates:
		var delta_v := edge_pt - Vector3(global_position.x, 0.0, global_position.z)
		var d := delta_v.length()
		if d < best_d and d > 0.05:
			best_d = d
			best_dir = delta_v / d
	return best_dir


func _make_cliff_safe_dir(desired: Vector3, probe_dist: float = 1.6, margin: float = 1.4) -> Vector3:
	var flat := Vector3(desired.x, 0.0, desired.z)
	if flat.length_squared() < 0.0001:
		return Vector3.ZERO
	flat = flat.normalized()
	if ArenaBuilder.current_stage == ArenaBuilder.StageId.CLOSED_ARENA:
		# Hermetic 4-wall arena: zero ring-out panic! Only steer laterally if walking nose-first into an empty wall.
		var p_pos := global_position + flat * minf(probe_dist, 1.0)
		if absf(p_pos.x) <= ArenaBuilder.CLOSED_HALF_X - 0.65 and absf(p_pos.z) <= ArenaBuilder.CLOSED_HALF_Z - 0.65:
			return flat
		if is_instance_valid(opponent):
			var to_opp := Vector3(opponent.global_position.x - global_position.x, 0.0, opponent.global_position.z - global_position.z)
			if to_opp.length_squared() > 0.01 and flat.dot(to_opp.normalized()) >= 0.45:
				return flat
		for deg in [55.0, -55.0, 110.0, -110.0]:
			var cand_c := flat.rotated(Vector3.UP, deg_to_rad(deg))
			var cp := global_position + cand_c * 1.0
			if absf(cp.x) <= ArenaBuilder.CLOSED_HALF_X - 0.65 and absf(cp.z) <= ArenaBuilder.CLOSED_HALF_Z - 0.65:
				return cand_c
		return flat
	if not ArenaBuilder.is_position_near_open_edge(global_position + flat * probe_dist, margin):
		return flat
	for deg in [50.0, -50.0, 100.0, -100.0, 145.0, -145.0]:
		var cand := flat.rotated(Vector3.UP, deg_to_rad(deg))
		if not ArenaBuilder.is_position_near_open_edge(global_position + cand * probe_dist, margin):
			return cand
	var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
	if to_center.length_squared() > 0.001:
		return to_center.normalized()
	return Vector3.ZERO


func _compute_safe_evade_dir() -> Vector3:
	var away := Vector3.BACK
	if is_instance_valid(opponent):
		var delta_vec := global_position - opponent.global_position
		delta_vec.y = 0.0
		if delta_vec.length_squared() > 0.001:
			var side := Vector3(-delta_vec.z, 0.0, delta_vec.x).normalized() * (-1.0 if randf() < 0.5 else 1.0)
			away = (delta_vec.normalized() * 0.7 + side * 0.7).normalized()
	return _make_cliff_safe_dir(away, 1.6, 1.4)


func _start_low_guard_evasion() -> void:
	_ai_evade_timer = 0.50
	_ai_dash_want = false
	_ai_pending_guard_timer = 0.0
	var away := _compute_safe_evade_dir()
	_ai_evade_dir = away
	_ai_move_dir = away
	if randf() < 0.50 and is_on_floor():
		try_jump()


# --- PVE Giant Raid Boss Scale, Aura, Poise, Reach & Pattern State Machine ---

func set_boss_giant_scale(target_total_scale: float, is_phase2: bool, accent_col: Color = Color(1.0, 0.28, 0.14)) -> void:
	boss_scale_mult = clampf(target_total_scale, 1.0, CHALLENGE_SANITIZER.BOSS_SCALE_CAP)
	pve_boss_is_phase2 = is_phase2
	scale = Vector3.ONE
	_sync_challenge_character_visuals(is_phase2)
	_sync_boss_rig_and_collider_scale()
	var eff_accent := Color(0.76, 0.94, 1.0) if challenge_character_id == "op_whitebeard" else accent_col
	_ensure_boss_aura_visual(eff_accent, is_phase2)


func _get_rig_accessory_sockets() -> Dictionary:
	if sd_rig == null:
		return {}
	return {
		"head": sd_rig.accessory_head_attach,
		"torso": sd_rig.accessory_torso_attach,
		"back": sd_rig.accessory_back_attach,
		"left_hand": sd_rig.left_hand_attach,
		"right_hand": sd_rig.right_hand_attach,
	}


func _clear_challenge_character_visuals() -> void:
	if _applied_challenge_visual_id == "" and sd_rig == null:
		return
	if sd_rig != null and (_applied_challenge_visual_id == "op_whitebeard" or ACC_WHITEBEARD.has_whitebeard_parts(_get_rig_accessory_sockets())):
		ACC_WHITEBEARD.clear_from_sockets(_get_rig_accessory_sockets(), held_item_visual)
		if is_instance_valid(sd_rig.style_ornament_root):
			sd_rig.style_ornament_root.visible = true
		if is_instance_valid(sd_rig.awakening_rig_root):
			sd_rig.awakening_rig_root.visible = true
	_applied_challenge_visual_id = ""
	_applied_challenge_visual_p2 = false


func _sync_challenge_character_visuals(is_phase2: bool) -> void:
	if sd_rig == null:
		return
	if challenge_character_id == "op_whitebeard":
		if not VfxQualityFlags.is_enabled("ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG", VfxQualityFlags.ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG):
			_clear_challenge_character_visuals()
			var wb_pal_safe := HERO_COLOR_SCRIPT.get_challenge_character_palette("op_whitebeard").duplicate()
			if is_phase2:
				wb_pal_safe["rim"] = Color(0.76, 0.94, 1.0)
			if not wb_pal_safe.is_empty():
				sd_rig._apply_palette_to_rig_mats(wb_pal_safe)
			return
		var sockets := _get_rig_accessory_sockets()
		var need_rebuild := (
			_applied_challenge_visual_id != "op_whitebeard"
			or _applied_challenge_visual_p2 != is_phase2
			or not ACC_WHITEBEARD.has_whitebeard_parts(sockets)
		)
		if need_rebuild:
			ACC_WHITEBEARD.build(sockets, is_phase2, held_item_visual)
			for sname in sockets.keys():
				var sock: Node3D = sockets[sname] as Node3D
				if sock == null:
					continue
				for ch in sock.get_children():
					if ch.has_meta(ACC_WHITEBEARD.META_TAG):
						sd_rig._disable_shadows_recursive(ch)
			sd_rig._cached_weapon_tip_z = 2.18
			_applied_challenge_visual_id = "op_whitebeard"
			_applied_challenge_visual_p2 = is_phase2
		if is_instance_valid(sd_rig.style_ornament_root):
			sd_rig.style_ornament_root.visible = false
		if is_instance_valid(sd_rig.awakening_rig_root):
			# Hide base GRAVITY_HAMMER orbital gyro/cubes so Phase 2 Whitebeard stays 100% authentic!
			sd_rig.awakening_rig_root.visible = false
		var wb_pal := HERO_COLOR_SCRIPT.get_challenge_character_palette("op_whitebeard").duplicate()
		if is_phase2:
			wb_pal["rim"] = Color(0.76, 0.94, 1.0)
		if not wb_pal.is_empty():
			sd_rig._apply_palette_to_rig_mats(wb_pal)
	elif _applied_challenge_visual_id != "":
		_clear_challenge_character_visuals()


func _resolve_boss_pattern_pose(pat_name: String) -> Dictionary:
	match pat_name:
		"QUAKE_PUNCH_CRACK":
			return {"mv_id": "x2", "m_style": "heavy_punch"}
		"NAGINATA_QUAKE_CLEAVE":
			return {"mv_id": "x1", "m_style": "overhead_slam"}
		"TREMOR_AFTERSHOCK_TRIO":
			return {"mv_id": "c3", "m_style": "heavy_punch"}
		"SEAQUAKE_TSUNAMI_RING":
			return {"mv_id": "z_special", "m_style": "overhead_slam"}
		"BOLO_BREATH_VOLLEY":
			return {"mv_id": "a_s_kaido_bolo", "m_style": "beam_cast"}
		"FLAMING_DRAGON_SAFEZONE":
			return {"mv_id": "z_xc", "m_style": "beam_cast"}
		"THUNDER_BAGUA_SWEEP":
			return {"mv_id": "x1", "m_style": "iaido_draw_slash"}
		"TOTSUKA_CLEAVE":
			return {"mv_id": "x3", "m_style": "iaido_draw_slash"}
		"AMATERASU_TRIO":
			return {"mv_id": "a_b_amaterasu", "m_style": "beam_cast"}
		"YATA_CATACLYSM_RING":
			return {"mv_id": "z_susanoo", "m_style": "overhead_slam"}
		"COLOSSAL_CLEAVE":
			return {"mv_id": "x1", "m_style": "iaido_draw_slash"}
		_:
			return {"mv_id": "z_special", "m_style": "beam_cast"}


func _get_boss_vfx_parent() -> Node:
	if vfx_parent != null and is_instance_valid(vfx_parent):
		return vfx_parent
	return get_parent()


func _emit_boss_pattern_windup_fx(pat_name: String) -> void:
	if challenge_character_id != "op_whitebeard":
		return
	var fx_p := _get_boss_vfx_parent()
	if fx_p == null or not is_instance_valid(fx_p):
		return
	var hand_pos := global_position + Vector3(0.0, 1.05 * boss_scale_mult, 0.0) + facing_dir * (0.58 * boss_scale_mult)
	if pat_name == "SEAQUAKE_TSUNAMI_RING":
		VfxHelper.spawn_whitebeard_quake_windup(fx_p, global_position + Vector3(0.0, 1.12 * boss_scale_mult, 0.0), facing_dir, 2.25, 0.56)
	elif pat_name in ["QUAKE_PUNCH_CRACK", "NAGINATA_QUAKE_CLEAVE", "TREMOR_AFTERSHOCK_TRIO"]:
		VfxHelper.spawn_whitebeard_quake_windup(fx_p, hand_pos, facing_dir, 1.75, 0.46)


func _emit_boss_pattern_impact_fx(pat_name: String) -> void:
	if challenge_character_id != "op_whitebeard":
		return
	var fx_p := _get_boss_vfx_parent()
	if fx_p == null or not is_instance_valid(fx_p):
		return
	var punch_pos := global_position + Vector3(0.0, 0.98 * boss_scale_mult, 0.0) + facing_dir * (0.85 * boss_scale_mult)
	if pat_name == "QUAKE_PUNCH_CRACK":
		VfxHelper.spawn_whitebeard_quake_windup(fx_p, punch_pos, facing_dir, 2.45, 0.44)
	elif pat_name == "SEAQUAKE_TSUNAMI_RING":
		VfxHelper.spawn_whitebeard_quake_windup(fx_p, global_position + Vector3(0.0, 0.92 * boss_scale_mult, 0.0), facing_dir, 2.55, 0.46)


func _sync_boss_rig_and_collider_scale() -> void:
	if not pve_managed_boss:
		return
	var rig_sc: float = 1.0
	if sd_rig != null and is_awakened:
		rig_sc = maxf(1.0, sd_rig.scale.x)
	var vr_scale: float = boss_scale_mult / rig_sc
	if visual_root != null:
		visual_root.scale = Vector3.ONE * vr_scale
		if _hitstop_timer <= 0.0:
			var hover_offset := 0.0
			if sd_rig != null and is_awakened and sd_rig._awakening_hover_y > 0.1:
				# Balanced hover anchoring: Phase 2 Azure Dragon (<=2.73x) hovers heroically ~0.85m above floor with 0 floor clipping!
				hover_offset = -(sd_rig._awakening_hover_y * 0.42) * vr_scale
			visual_root.position = Vector3(0.0, hover_offset, 0.0)
	if collision_shape != null and collision_shape.shape is CapsuleShape3D:
		var base_r: float = float(style_cfg.get("capsule_radius", 0.42))
		var base_h: float = float(style_cfg.get("capsule_height", 1.75))
		var cs := collision_shape.shape as CapsuleShape3D
		var target_r := base_r * boss_scale_mult
		var target_h := base_h * boss_scale_mult
		if not is_equal_approx(cs.radius, target_r) or not is_equal_approx(cs.height, target_h):
			cs.radius = target_r
			cs.height = target_h
			collision_shape.position = Vector3(0.0, target_h * 0.5, 0.0)


func _ensure_boss_aura_visual(accent_col: Color, is_phase2: bool) -> void:
	if _boss_aura_root == null or not is_instance_valid(_boss_aura_root):
		_boss_aura_root = Node3D.new()
		_boss_aura_root.name = "BossGiantAuraRoot"
		add_child(_boss_aura_root)

		_boss_aura_ring_mat = StandardMaterial3D.new()
		_boss_aura_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_boss_aura_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_boss_aura_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_boss_aura_ring_mat.no_depth_test = false
		_boss_aura_ring_mat.render_priority = 2

		var tm := TorusMesh.new()
		tm.inner_radius = 0.945
		tm.outer_radius = 1.0
		tm.rings = 32
		tm.ring_segments = 8
		_boss_aura_ring = MeshInstance3D.new()
		_boss_aura_ring.name = "BossAuraOuterRing"
		_boss_aura_ring.mesh = tm
		_boss_aura_ring.material_override = _boss_aura_ring_mat
		_boss_aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_boss_aura_ring.scale = Vector3(1.0, 0.12, 1.0)
		_boss_aura_root.add_child(_boss_aura_ring)

		_boss_aura_inner_mat = StandardMaterial3D.new()
		_boss_aura_inner_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_boss_aura_inner_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_boss_aura_inner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_boss_aura_inner_mat.render_priority = 1

		var cm := CylinderMesh.new()
		cm.top_radius = 0.85
		cm.bottom_radius = 0.85
		cm.height = 0.012
		cm.radial_segments = 28
		_boss_aura_inner = MeshInstance3D.new()
		_boss_aura_inner.name = "BossAuraInnerDisc"
		_boss_aura_inner.mesh = cm
		_boss_aura_inner.material_override = _boss_aura_inner_mat
		_boss_aura_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_boss_aura_root.add_child(_boss_aura_inner)

	var ring_col := Color(0.76, 0.94, 1.0) if challenge_character_id == "op_whitebeard" else (Color(0.95, 0.22, 0.65) if is_phase2 else accent_col.lerp(Color(1.0, 0.45, 0.14), 0.35))
	_boss_aura_ring_mat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.44 if is_phase2 else 0.32)
	_boss_aura_inner_mat.albedo_color = Color(ring_col.r * 0.45, ring_col.g * 0.35, ring_col.b * 0.45, 0.06 if is_phase2 else 0.04)
	var aura_r := boss_scale_mult * (1.14 if is_phase2 else 1.06)
	_boss_aura_root.position = Vector3(0.0, 0.055, 0.0)
	_boss_aura_root.scale = Vector3(aura_r, 1.0, aura_r)
	_boss_aura_root.visible = (boss_scale_mult > 1.05) and not is_dead_or_respawning


func _animate_boss_aura(delta: float) -> void:
	if _boss_aura_root == null or not is_instance_valid(_boss_aura_root):
		return
	var show_aura := (boss_scale_mult > 1.05) and not is_dead_or_respawning
	_boss_aura_root.visible = show_aura
	if not show_aura:
		return
	_boss_aura_pulse_t += delta
	var pulse := 1.0 + 0.045 * sin(_boss_aura_pulse_t * (5.2 if pve_boss_is_phase2 else 3.2))
	var aura_r := boss_scale_mult * (1.22 if pve_boss_is_phase2 else 1.12) * pulse
	_boss_aura_root.scale = Vector3(aura_r, 1.0, aura_r)
	_boss_aura_root.rotation.y += delta * (1.15 if pve_boss_is_phase2 else 0.55)


func begin_pve_raid_pattern(pat_res: Dictionary) -> void:
	if pat_res.is_empty():
		return
	_boss_active_pattern = str(pat_res.get("pattern", ""))
	_boss_pattern_elapsed = 0.0
	_boss_pattern_duration = maxf(0.4, float(pat_res.get("duration", 1.5)))
	_boss_leap_slammed = false
	_boss_pattern_is_leap = bool(pat_res.get("leap", false))
	_boss_pattern_recovery = 0.0
	var default_rec := 0.75 if pve_boss_is_phase2 else 0.90
	_boss_pattern_next_recovery = maxf(CHALLENGE_SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, float(pat_res.get("punish_recovery_sec", default_rec)))
	_boss_pattern_recovery_total = _boss_pattern_next_recovery
	_boss_pattern_windup_fx_fired = false
	_boss_pattern_impact_fx_fired = false
	_ai_combo_remaining = 0
	try_guard(false)
	if _boss_pattern_is_leap:
		_boss_leap_start = global_position
		_boss_leap_target = pat_res.get("leap_target", global_position)
		_boss_leap_target.y = 0.0
		var to_l := _boss_leap_target - _boss_leap_start
		to_l.y = 0.0
		if to_l.length_squared() > 0.001:
			facing_dir = to_l.normalized()
			_update_visual_facing()
	elif is_instance_valid(opponent):
		var to_o := opponent.global_position - global_position
		to_o.y = 0.0
		if to_o.length_squared() > 0.001:
			facing_dir = to_o.normalized()
			_update_visual_facing()
	_boss_pattern_windup_fx_fired = true
	_emit_boss_pattern_windup_fx(_boss_active_pattern)


func cancel_pve_raid_pattern() -> void:
	_boss_active_pattern = ""
	_boss_pattern_elapsed = 0.0
	_boss_pattern_duration = 0.0
	_boss_leap_slammed = false
	_boss_pattern_is_leap = false
	_boss_pattern_recovery = 0.0


func _step_boss_leap_physics(delta: float) -> void:
	_boss_pattern_elapsed += delta
	var dur := maxf(0.2, _boss_pattern_duration)
	var t := clampf(_boss_pattern_elapsed / dur, 0.0, 1.0)
	var horiz_t := smoothstep(0.0, 1.0, t)
	var arc_y := sin(t * PI) * 6.4
	var next_pos := Vector3(
		lerpf(_boss_leap_start.x, _boss_leap_target.x, horiz_t),
		maxf(0.05, lerpf(_boss_leap_start.y, 0.05, horiz_t) + arc_y),
		lerpf(_boss_leap_start.z, _boss_leap_target.z, horiz_t)
	)
	global_position = next_pos
	velocity = Vector3.ZERO
	knockback_vel = Vector3.ZERO
	_update_visual_facing()
	if sd_rig != null:
		_rig_update_pose(delta, int(State.MOVE), false, 0.85, "windup" if t < 0.72 else "active", "x1", t, get_weapon_archetype(), t)
	if t >= 1.0:
		var slam_pat := _boss_active_pattern
		_boss_leap_slammed = true
		_boss_pattern_is_leap = false
		global_position = Vector3(_boss_leap_target.x, 0.05, _boss_leap_target.z)
		_boss_active_pattern = ""
		_boss_pattern_recovery = maxf(CHALLENGE_SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, _boss_pattern_next_recovery)
		_boss_pattern_recovery_total = _boss_pattern_recovery
		if challenge_character_id == "op_whitebeard" and slam_pat == "NAGINATA_QUAKE_CLEAVE":
			var fx_p := _get_boss_vfx_parent()
			if fx_p != null and is_instance_valid(fx_p):
				VfxHelper.spawn_whitebeard_quake_crack(fx_p, _boss_leap_target, facing_dir, 6.4, false, 0.34)


func _update_pve_raid_boss_brain(delta: float) -> void:
	_ai_dash_want = false
	_ai_aim_hold_active = false
	_ai_pending_guard_timer = 0.0
	_ai_combo_remaining = 0

	if mp < max_mp:
		mp = minf(max_mp, mp + (8.5 if pve_boss_is_phase2 else 5.5) * delta)

	if _boss_heavy_cd > 0.0:
		_boss_heavy_cd = maxf(0.0, _boss_heavy_cd - delta)
	if _boss_pattern_recovery > 0.0:
		_boss_pattern_recovery = maxf(0.0, _boss_pattern_recovery - delta)

	# 1) Groggy Staggered Punish Window -> stay stunned cleanly!
	if pve_boss_is_staggered or state == State.STUNNED or state == State.DOWNED:
		ai_state = AIState.STUNNED
		_ai_move_dir = Vector3.ZERO
		_boss_active_pattern = ""
		try_guard(false)
		return

	var active_target := _find_nearest_enemy(48.0)
	if not is_instance_valid(active_target):
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		try_guard(false)
		return
	opponent = active_target

	var to_t := active_target.global_position - global_position
	var flat_to_t := Vector3(to_t.x, 0.0, to_t.z)
	var flat_dist := flat_to_t.length()
	var dir_to_t := flat_to_t / flat_dist if flat_dist > 0.001 else facing_dir

	# 2) Active Raid Pattern Execution (non-leap telegraphed patterns)
	if _boss_active_pattern != "" and not _boss_pattern_is_leap:
		_boss_pattern_elapsed += delta
		ai_state = AIState.ATTACK
		_ai_move_dir = Vector3.ZERO
		try_guard(false)
		var is_cone_pat := _boss_active_pattern in ["COLOSSAL_CLEAVE", "QUAKE_PUNCH_CRACK", "THUNDER_BAGUA_SWEEP", "TOTSUKA_CLEAVE"]
		if is_cone_pat:
			if _boss_pattern_elapsed <= 0.35:
				facing_dir = facing_dir.lerp(dir_to_t, clampf(delta * 8.0, 0.0, 1.0)).normalized()
		else:
			facing_dir = facing_dir.lerp(dir_to_t, clampf(delta * 4.0, 0.0, 1.0)).normalized()
		if _boss_pattern_elapsed >= _boss_pattern_duration:
			_boss_active_pattern = ""
			_boss_pattern_recovery = maxf(CHALLENGE_SANITIZER.BOSS_MIN_PUNISH_RECOVERY_SEC, _boss_pattern_next_recovery)
		return

	# 3) Post-Pattern Punish Recovery Window (boss pauses briefly so player can punish!)
	if _boss_pattern_recovery > 0.0:
		ai_state = AIState.SPACING
		_ai_move_dir = Vector3.ZERO
		facing_dir = facing_dir.lerp(dir_to_t, clampf(delta * 3.0, 0.0, 1.0)).normalized()
		return

	# 4) Cliff safety (prevent giant boss from walking off edges accidentally; disabled on CLOSED_ARENA)
	if ArenaBuilder.current_stage != ArenaBuilder.StageId.CLOSED_ARENA and ArenaBuilder.is_position_near_open_edge(global_position, 2.8):
		ai_state = AIState.CHASE
		var to_center := Vector3(-global_position.x, 0.0, -global_position.z)
		_ai_move_dir = to_center.normalized() if to_center.length_squared() > 0.01 else Vector3.ZERO
		return

	# 5) Deliberate Heavy Stalking & Occasional Weighty Boss Strike (NO C/C/C mashing!)
	var melee_reach := 2.4 * lerpf(1.0, boss_scale_mult, 0.55)
	if state in [State.IDLE, State.MOVE] and _boss_heavy_cd <= 0.0:
		if flat_dist <= melee_reach and absf(to_t.y) <= 2.4:
			facing_dir = dir_to_t
			_update_visual_facing()
			ai_state = AIState.ATTACK
			_ai_move_dir = Vector3.ZERO
			try_strong_attack()
			_boss_heavy_cd = 1.95 if pve_boss_is_phase2 else 2.55
			return
		elif flat_dist >= 11.0 and mp >= 16.0:
			_execute_aimed_attack(active_target, "aim_weak")
			_boss_heavy_cd = 2.25 if pve_boss_is_phase2 else 2.85
			return

	if flat_dist > melee_reach * 0.85:
		ai_state = AIState.CHASE
		_ai_move_dir = _make_cliff_safe_dir(dir_to_t, 2.2, 2.2) * (0.88 if pve_boss_is_phase2 else 0.76)
	else:
		ai_state = AIState.IDLE
		_ai_move_dir = Vector3.ZERO
		facing_dir = facing_dir.lerp(dir_to_t, clampf(delta * 5.0, 0.0, 1.0)).normalized()


func receive_hit(
	attacker: FighterBase,
	damage: float,
	kb_dir: Vector3,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	opens_chase: bool = false,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0,
	is_ranged_or_aoe: bool = false,
	override_hit_react: String = ""
) -> bool:
	_ai_neutral_stall_timer = 0.0
	if not pve_managed_boss or pve_boss_is_staggered:
		return super.receive_hit(attacker, damage, kb_dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase, causes_bounce, bounce_vy, is_ranged_or_aoe, override_hit_react)

	var pre_state: State = state
	var pre_move: Dictionary = _active_move
	var pre_spec: String = _special_mode
	var in_leap: bool = (_boss_pattern_is_leap and not _boss_leap_slammed)
	var landed := super.receive_hit(attacker, damage, kb_dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase, causes_bounce, bounce_vy, is_ranged_or_aoe, override_hit_react)
	# Maintain Giant Boss Poise until Stagger Gauge breaks (pve_boss_is_staggered) or Boss is defeated!
	if landed and pve_managed_boss and not pve_boss_is_staggered and hp > 0.0 and pve_enrage_windup_timer <= 0.0:
		knockback_vel = Vector3.ZERO
		if not in_leap:
			velocity.y = minf(velocity.y, 0.0)
		if state in [State.STUNNED, State.DOWNED]:
			state = pre_state if not (pre_state in [State.STUNNED, State.DOWNED]) else State.IDLE
			_hitstun_timer = 0.0
			_pending_knockdown = false
			_pending_ground_bounce = false
			_active_move = pre_move
			_special_mode = pre_spec
	return landed


func _resolve_special_slot_move(slot_key: String, ctx: Dictionary = {}) -> Dictionary:
	var mv := super._resolve_special_slot_move(slot_key, ctx)
	if challenge_fair_kit_enabled and not mv.is_empty():
		return CHALLENGE_SANITIZER.sanitize_enemy_move(mv, is_boss_unit() or pve_managed_boss, challenge_is_elite, slot_key)
	return mv


func _try_prepare_awakened_move(slot_key: String) -> bool:
	var ok := super._try_prepare_awakened_move(slot_key)
	if ok and challenge_fair_kit_enabled and not _active_move.is_empty():
		_active_move = CHALLENGE_SANITIZER.sanitize_enemy_move(_active_move, is_boss_unit() or pve_managed_boss, challenge_is_elite, slot_key)
		_special_mode = str(_active_move.get("special_mode", _special_mode))
	return ok


func _clamp_challenge_disable(hitstun: float, inflict_freeze: float) -> Vector2:
	var s := minf(hitstun, CHALLENGE_SANITIZER.MAX_HITSTUN_SEC)
	var f := minf(inflict_freeze, CHALLENGE_SANITIZER.MAX_FREEZE_SEC)
	if s + f > CHALLENGE_SANITIZER.MAX_COMBINED_DISABLE_SEC:
		var excess := (s + f) - CHALLENGE_SANITIZER.MAX_COMBINED_DISABLE_SEC
		if f > 0.0:
			var cut_f := minf(f, excess)
			f -= cut_f
			excess -= cut_f
		if excess > 0.0:
			s = maxf(0.25, s - excess)
	return Vector2(s, f)


func _perform_melee_check(
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	opens_chase: bool,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	inflict_freeze: float = 0.0,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0,
	allow_360: bool = false
) -> bool:
	var eff_r := radius * lerpf(1.0, boss_scale_mult, 0.72) if (pve_managed_boss and boss_scale_mult > 1.05) else radius
	var eff_dmg := damage
	var eff_stun := hitstun
	var eff_freeze := inflict_freeze
	var eff_breaks := breaks_guard
	if challenge_fair_kit_enabled:
		eff_dmg = minf(eff_dmg, CHALLENGE_SANITIZER.get_max_hit_damage(is_boss_unit() or pve_managed_boss, challenge_is_elite))
		var cap_df := _clamp_challenge_disable(eff_stun, eff_freeze)
		eff_stun = cap_df.x
		eff_freeze = cap_df.y
		if eff_r > CHALLENGE_SANITIZER.MAX_UNGUARDABLE_RADIUS or allow_360:
			eff_breaks = false
	return super._perform_melee_check(eff_r, eff_dmg, kb_horiz, kb_vert, eff_stun, is_strong_mp, opens_chase, fx_color, eff_breaks, causes_knockdown, eff_freeze, causes_bounce, bounce_vy, allow_360)


func _perform_line_pierce(
	length: float,
	width: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	opens_chase: bool = false,
	inflict_freeze: float = 0.0,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0
) -> void:
	var eff_l := length * lerpf(1.0, boss_scale_mult, 0.50) if (pve_managed_boss and boss_scale_mult > 1.05) else length
	var eff_w := width * lerpf(1.0, boss_scale_mult, 0.65) if (pve_managed_boss and boss_scale_mult > 1.05) else width
	var eff_dmg := damage
	var eff_stun := hitstun
	var eff_freeze := inflict_freeze
	var eff_breaks := breaks_guard
	if challenge_fair_kit_enabled:
		eff_l = minf(eff_l, CHALLENGE_SANITIZER.MAX_ENEMY_LINE_LENGTH)
		eff_dmg = minf(eff_dmg, CHALLENGE_SANITIZER.get_max_hit_damage(is_boss_unit() or pve_managed_boss, challenge_is_elite))
		var cap_df := _clamp_challenge_disable(eff_stun, eff_freeze)
		eff_stun = cap_df.x
		eff_freeze = cap_df.y
		eff_breaks = false
	super._perform_line_pierce(eff_l, eff_w, eff_dmg, kb_horiz, kb_vert, eff_stun, fx_color, eff_breaks, causes_knockdown, opens_chase, eff_freeze, causes_bounce, bounce_vy)


func _perform_aoe_at(
	center: Vector3,
	radius: float,
	damage: float,
	kb_horiz: float,
	kb_vert: float,
	hitstun: float,
	is_strong_mp: bool,
	fx_color: Color,
	breaks_guard: bool = false,
	causes_knockdown: bool = false,
	inflict_freeze: float = 0.0,
	causes_bounce: bool = false,
	bounce_vy: float = 8.0,
	opens_chase: bool = false
) -> void:
	var eff_r := radius * lerpf(1.0, boss_scale_mult, 0.65) if (pve_managed_boss and boss_scale_mult > 1.05) else radius
	var eff_dmg := damage
	var eff_stun := hitstun
	var eff_freeze := inflict_freeze
	var eff_breaks := breaks_guard
	if challenge_fair_kit_enabled:
		eff_r = minf(eff_r, CHALLENGE_SANITIZER.MAX_ENEMY_AOE_RADIUS)
		eff_dmg = minf(eff_dmg, CHALLENGE_SANITIZER.get_max_hit_damage(is_boss_unit() or pve_managed_boss, challenge_is_elite))
		var cap_df := _clamp_challenge_disable(eff_stun, eff_freeze)
		eff_stun = cap_df.x
		eff_freeze = cap_df.y
		eff_breaks = false
	super._perform_aoe_at(center, eff_r, eff_dmg, kb_horiz, kb_vert, eff_stun, is_strong_mp, fx_color, eff_breaks, causes_knockdown, eff_freeze, causes_bounce, bounce_vy, opens_chase)


func _spawn_custom_projectile(
	kind: CombatProjectile.ProjKind,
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
	if challenge_fair_kit_enabled:
		if _challenge_attack_proj_count >= CHALLENGE_SANITIZER.MAX_PROJECTILE_BURST_WITHOUT_TELEGRAPH:
			return
		_challenge_attack_proj_count += 1
		speed = minf(speed, CHALLENGE_SANITIZER.MAX_PROJECTILE_SPEED)
		dmg = minf(dmg, CHALLENGE_SANITIZER.get_max_hit_damage(is_boss_unit() or pve_managed_boss, challenge_is_elite))
		stun = minf(stun, CHALLENGE_SANITIZER.MAX_HITSTUN_SEC)
		breaks_g = false
		homing = CHALLENGE_SANITIZER.MAX_PROJECTILE_HOMING
		explode_rad = minf(explode_rad, CHALLENGE_SANITIZER.MAX_UNGUARDABLE_RADIUS)
	super._spawn_custom_projectile(kind, dir, speed, hit_rad, dmg, kbh, kbv, stun, breaks_g, homing, causes_kd, sonic_mark_dur, explode_rad, vfx_style, proj_lifetime, opens_ch)


# --- FighterBase Virtual Overrides ---

func _get_desired_move_vector() -> Vector3:
	return _ai_move_dir


func _is_aiming() -> bool:
	return _ai_aim_hold_active


func _is_dash_held() -> bool:
	return _ai_dash_want


func _is_guard_held() -> bool:
	return ai_state == AIState.GUARD
