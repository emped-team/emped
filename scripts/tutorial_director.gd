class_name TutorialDirector
extends Node

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

signal state_changed(info: Dictionary)
signal step_cleared(step_idx: int, title: String)
signal tutorial_completed(elapsed_sec: float)
signal tutorial_stopped

const STEP_DEFS: Array[Dictionary] = [
	{
		"step": 1,
		"total": 6,
		"title": "이동과 대시",
		"keycaps": ["← → ↑ ↓", "같은 방향 × 2"],
		"desc": "방향키로 이동한 뒤, 같은 방향키를 두 번 빠르게 눌러 대시하세요!",
		"hint": "Tip. 방향키를 한 번 누르면 걷고, 빠르게 두 번 누르면 대시합니다.",
	},
	{
		"step": 2,
		"total": 6,
		"title": "기본 3연타 콤보",
		"keycaps": ["C", "C", "C"],
		"desc": "훈련 더미 가까이 다가가서 [C] 키를 3번 연속 눌러 적중시키세요!",
		"hint": "Tip. 더미 앞에서 [C] 키를 연속으로 톡톡톡 눌러보세요.",
	},
	{
		"step": 3,
		"total": 6,
		"title": "강공격 날리기",
		"keycaps": ["X"],
		"desc": "훈련 더미 앞에서 [X] 키를 눌러 강공격으로 적중시키세요!",
		"hint": "Tip. [C] 콤보 뒤에 [X]를 누르면 상대를 공중으로 띄울 수도 있습니다.",
	},
	{
		"step": 4,
		"total": 6,
		"title": "가드 (방어 자세)",
		"keycaps": ["X + C 동시"],
		"desc": "[X]와 [C] 키를 동시에 눌러 푸른 방어 방패를 펼쳐보세요!",
		"hint": "Tip. 적의 공격을 가드로 막은 직후 [C] 또는 [X]를 누르면 반격기가 나갑니다.",
	},
	{
		"step": 5,
		"total": 6,
		"title": "락온 필살 스킬",
		"keycaps": ["Z (꾹)", "+ C 또는 X"],
		"desc": "[Z] 키를 누른 채 [C] 또는 [X]를 눌러 원거리·필살 스킬을 발동하세요!",
		"hint": "Tip. [Z]를 누르고 있으면 가까운 적에게 황금빛 조준선(락온)이 고정됩니다.",
	},
	{
		"step": 6,
		"total": 6,
		"title": "체형 D꾹 강타 (시그니처)",
		"keycaps": ["X (꾹)", "→ V"],
		"desc": "[X] 키를 꾹 눌러 체형 D꾹(상디식 올려차기/바운딩/세비지 땅찍)을 발동하세요!",
		"hint": "Tip. 날렵이는 D+X/X꾹 올려차기 후 [V]로 공중 추격, 평범이는 바운딩, 뚱이는 세비지 땅찍!",
	},
]

var active: bool = false
var completed: bool = false
var current_step: int = 0
var elapsed_sec: float = 0.0

var _player: FighterBase = null
var _dummy: EnemyAIFighter = null
var _advance_timer: float = 0.0
var _step_cleared_flash: bool = false

# Step-specific tracking state
var _step1_start_pos: Vector3 = Vector3.ZERO
var _step1_moved: bool = false
var _step1_dashed: bool = false
var _step2_hits: int = 0
var _step2_last_cast_seq: int = -1
var _step2_last_multi_stage: int = 0
var _step2_prev_dummy_hp: float = 100.0
var _step3_landed: bool = false
var _step3_prev_dummy_hp: float = 100.0
var _step4_guard_hold: float = 0.0
var _step5_skill_cast: bool = false
var _step6_charged: bool = false
var _last_progress_sig: String = ""


func start_tutorial(player_ref: FighterBase, dummy_ref: EnemyAIFighter) -> void:
	_player = player_ref
	_dummy = dummy_ref
	active = true
	completed = false
	current_step = 0
	elapsed_sec = 0.0
	_advance_timer = 0.0
	_step_cleared_flash = false

	if is_instance_valid(_player):
		_player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
		_player.training_infinite_mp = true
		_player.input_blocked = false
		_player.awakening_gauge = 0.0
		if _player.is_awakened:
			_player._end_awakening()

	if is_instance_valid(_dummy):
		_dummy.equip_body_morph(BODY_MORPH.BODY_BALANCED, true)
		_dummy.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		_dummy.fighter_name = "훈련 더미 · 평범이"
		_dummy.hp = _dummy.max_hp
		_dummy.guard_hp = _dummy.max_guard_hp

	_enter_step(0)


func stop_tutorial(emit_stop: bool = true) -> void:
	if not active and not completed:
		return
	active = false
	_advance_timer = 0.0
	_step_cleared_flash = false
	_player = null
	_dummy = null
	if emit_stop:
		tutorial_stopped.emit()


func get_current_info() -> Dictionary:
	var idx := clampi(current_step, 0, STEP_DEFS.size() - 1)
	var def: Dictionary = STEP_DEFS[idx]
	return {
		"active": active,
		"completed": completed,
		"step_index": idx,
		"step": int(def["step"]),
		"total": int(def["total"]),
		"title": str(def["title"]),
		"keycaps": def["keycaps"],
		"desc": str(def["desc"]),
		"hint": str(def["hint"]),
		"progress_text": _build_progress_text(),
		"cleared_flash": _step_cleared_flash,
	}


func _enter_step(idx: int) -> void:
	current_step = clampi(idx, 0, STEP_DEFS.size() - 1)
	_advance_timer = 0.0
	_step_cleared_flash = false

	_step1_moved = false
	_step1_dashed = false
	_step2_hits = 0
	_step2_last_cast_seq = -1
	_step2_last_multi_stage = 0
	_step3_landed = false
	_step4_guard_hold = 0.0
	_step5_skill_cast = false
	_step6_charged = false

	if is_instance_valid(_player):
		_step1_start_pos = _player.global_position
		_step2_last_cast_seq = _player._attack_cast_seq
		_player.training_infinite_mp = true
		_player.mp = _player.max_mp
		if current_step == 5:
			_player.awakening_used_this_round = false
			_player.awakening_gauge = 0.0
			_player.stats_changed.emit()

	if is_instance_valid(_dummy):
		_dummy.hp = _dummy.max_hp
		_dummy.guard_hp = _dummy.max_guard_hp
		_dummy.state = FighterBase.State.IDLE
		_dummy.velocity = Vector3.ZERO
		_dummy.knockback_vel = Vector3.ZERO
		_dummy._hitstun_timer = 0.0
		_dummy._pending_knockdown = false
		_dummy._pending_ground_bounce = false
		_dummy._ground_bounce_done = false
		_dummy._victim_combo_hits = 0
		_dummy._victim_stun_accum = 0.0
		_dummy._victim_ips_kd_forced = false
		_dummy._down_otg_used = false
		_dummy._down_hit_recovery = false
		_dummy.invincible_timer = 0.0
		_dummy.wakeup_invincible_timer = 0.0
		_step2_prev_dummy_hp = _dummy.hp
		_step3_prev_dummy_hp = _dummy.hp
		# Keep dummy peacefully within quick strike distance for melee steps
		if current_step in [1, 2] and is_instance_valid(_player):
			var d_flat := Vector2(_dummy.global_position.x - _player.global_position.x, _dummy.global_position.z - _player.global_position.z).length()
			if d_flat > 6.5 or _dummy.is_dead_or_respawning:
				var target_pos := _player.global_position + Vector3(2.1, 0.25, 0.0)
				if absf(target_pos.x) > 8.5:
					target_pos.x = _player.global_position.x - 2.1
				_dummy.reset_for_match(target_pos, Vector3.LEFT)
				_dummy.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
				_dummy.fighter_name = "훈련 더미 · 평범이"

	_emit_state_if_changed(true)


func _build_progress_text() -> String:
	if _step_cleared_flash:
		return "완료! 다음 단계로 이동합니다..."
	match current_step:
		0:
			var m_s := "이동 완료" if _step1_moved else "방향키 이동 대기"
			var d_s := "대시 완료" if _step1_dashed else "같은 방향 2번 대시 대기"
			return "%s  ·  %s" % [m_s, d_s]
		1:
			return "기본 공격 적중: %d / 3회" % mini(_step2_hits, 3)
		2:
			return "강공격 [X] 적중 대기 (0 / 1)" if not _step3_landed else "강공격 적중 완료! (1 / 1)"
		3:
			return "[X + C] 동시 누르기 대기" if _step4_guard_hold <= 0.0 else "가드 자세 확인 중..."
		4:
			return "[Z] 누른 채 [C] 또는 [X] 스킬 발동 대기" if not _step5_skill_cast else "락온 스킬 발동 완료!"
		5:
			return "체형 D꾹 발동 완료!" if _step6_charged else "[X] 키를 꾹 눌러 체형 D꾹 강타 발동 대기"
	return ""


func _emit_state_if_changed(force: bool = false) -> void:
	var prog := _build_progress_text()
	var sig := "%d:%s:%s:%s" % [current_step, str(active), str(_step_cleared_flash), prog]
	if force or sig != _last_progress_sig:
		_last_progress_sig = sig
		state_changed.emit(get_current_info())


func _mark_current_step_done() -> void:
	if _step_cleared_flash:
		return
	_step_cleared_flash = true
	_advance_timer = 0.45
	var def: Dictionary = STEP_DEFS[current_step]
	step_cleared.emit(current_step, str(def["title"]))
	if is_instance_valid(_player) and is_instance_valid(_player.vfx_parent):
		VfxHelper.spawn_floating_text(_player.vfx_parent, _player.global_position + Vector3(0.0, 2.3, 0.0), "STEP %d CLEAR!" % int(def["step"]), Color(0.28, 0.96, 0.54), 1.15)
		SfxHelper.play(_player.vfx_parent, "hit_counter", -6.0, 1.18)
	_emit_state_if_changed(true)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if not is_instance_valid(_player):
		return

	elapsed_sec += delta

	# Keep player MP full and dummy strictly passive (NEVER attacks first!)
	_player.training_infinite_mp = true
	_player.mp = _player.max_mp
	if is_instance_valid(_dummy):
		if _dummy.brain_mode != EnemyAIFighter.BrainMode.DUMMY_IDLE:
			_dummy.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		if _dummy.is_dead_or_respawning or _dummy.global_position.y < -4.0:
			_dummy.respawn_at_center(Vector3(2.2, 1.2, 0.0))
			_dummy.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		elif _dummy.hp < 35.0:
			_dummy.hp = _dummy.max_hp
			_dummy.stats_changed.emit()

	if _step_cleared_flash:
		_advance_timer -= delta
		if _advance_timer <= 0.0:
			if current_step + 1 >= STEP_DEFS.size():
				active = false
				completed = true
				_step_cleared_flash = false
				_emit_state_if_changed(true)
				tutorial_completed.emit(elapsed_sec)
			else:
				_enter_step(current_step + 1)
		return

	if _player.input_blocked:
		return

	match current_step:
		0:
			_tick_step1()
		1:
			_tick_step2()
		2:
			_tick_step3()
		3:
			_tick_step4(delta)
		4:
			_tick_step5()
		5:
			_tick_step6()

	_emit_state_if_changed(false)


func _tick_step1() -> void:
	var moved_dist := Vector2(_player.global_position.x - _step1_start_pos.x, _player.global_position.z - _step1_start_pos.z).length()
	if moved_dist >= 0.35 or _player.state == FighterBase.State.MOVE or _player.state == FighterBase.State.DASH:
		_step1_moved = true
	if _player.state == FighterBase.State.DASH:
		_step1_dashed = true
	if _step1_moved and _step1_dashed:
		_mark_current_step_done()


func _tick_step2() -> void:
	var move_id := str(_player._active_move.get("id", ""))
	var is_c_move := (
		move_id.begins_with("c")
		or move_id == "d_c"
		or move_id == "air_c"
		or _player._combo_kind == "c"
	) and not move_id.begins_with("a_") and not move_id.begins_with("z_")

	var cast_seq := _player._attack_cast_seq
	var multi_st := _player._multi_hit_stage
	var dummy_took_dmg := is_instance_valid(_dummy) and (_dummy.hp < _step2_prev_dummy_hp - 0.05)
	if is_instance_valid(_dummy):
		_step2_prev_dummy_hp = _dummy.hp

	if is_c_move and ((_player._attack_landed_this_move and (cast_seq != _step2_last_cast_seq or multi_st > _step2_last_multi_stage)) or dummy_took_dmg):
		_step2_last_cast_seq = cast_seq
		_step2_last_multi_stage = multi_st
		_step2_hits += 1

	if _player._hit_combo_count >= 3 and is_c_move:
		_step2_hits = maxi(_step2_hits, 3)

	if _step2_hits >= 3:
		_mark_current_step_done()


func _tick_step3() -> void:
	var move_id := str(_player._active_move.get("id", ""))
	var is_x_move := (
		move_id.begins_with("x")
		or move_id == "cx_branch"
		or move_id == "d_x"
		or move_id == "air_x"
		or move_id == "charge_strong"
		or _player._special_mode == "charge_break"
		or _player._combo_kind == "x"
	)
	var dummy_took_dmg := is_instance_valid(_dummy) and (_dummy.hp < _step3_prev_dummy_hp - 0.05)
	if is_instance_valid(_dummy):
		_step3_prev_dummy_hp = _dummy.hp

	if is_x_move and (_player._attack_landed_this_move or dummy_took_dmg):
		_step3_landed = true
		_mark_current_step_done()


func _tick_step4(delta: float) -> void:
	if _player.state == FighterBase.State.GUARD:
		_step4_guard_hold += delta
		if _step4_guard_hold >= 0.08:
			_mark_current_step_done()


func _tick_step5() -> void:
	if _player.state == FighterBase.State.ATTACK:
		var move_id := str(_player._active_move.get("id", ""))
		var spec := _player._special_mode
		var is_lock_skill := (
			move_id.begins_with("a_s_")
			or move_id.begins_with("a_b_")
			or spec.begins_with("aim_")
			or spec.begins_with("drake_inferno")
			or spec.begins_with("drake_demolition")
			or (Input.is_action_pressed("skill_special") and (move_id.begins_with("z_") or spec != ""))
		)
		if is_lock_skill:
			_step5_skill_cast = true
			_mark_current_step_done()


func _tick_step6() -> void:
	var mv_id := str(_player._active_move.get("id", ""))
	if (
		_player.state == FighterBase.State.CHARGING
		or mv_id.find("charge") >= 0
		or _player._special_mode == "charge_break"
		or mv_id == "aqua_v_launch"
		or mv_id == "d_x"
	):
		_step6_charged = true
	if _step6_charged and _player.state != FighterBase.State.CHARGING:
		_mark_current_step_done()
