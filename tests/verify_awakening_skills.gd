extends SceneTree

# EMPED Wave 7E - Automated Awakened Transformation Skills QA Suite (13th QA Suite)
# Run with: godot --headless --rendering-method gl_compatibility --path <emped> -s res://tests/verify_awakening_skills.gd

var _failures: Array[String] = []
var _passed: int = 0

const LOL_ORIG_IDS: Array[int] = [1, 2, 14, 15, 16, 17]
const ALL_SLOTS: Array[String] = ["a_s", "a_b", "a_x", "d_x", "j_x"]


func _initialize() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % name)
	else:
		var msg := "[FAIL] %s%s" % [name, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)


func _step(frames: int) -> void:
	for _i in frames:
		await physics_frame


func _settle_on_floor(a: FighterBase, b: FighterBase = null) -> void:
	for _i in 12:
		await physics_frame
		if a.is_on_floor() and (b == null or b.is_on_floor()):
			break


func _trigger_slot(p: FighterBase, slot: String) -> void:
	p.mp = 100.0
	p._active_move = {}
	p._special_mode = ""
	p._attack_elapsed = 0.0
	p._attack_hit_done = false
	p._multi_hit_stage = 0
	p.sonic_mark_target = null
	p.sonic_mark_timer = 0.0
	match slot:
		"a_s":
			p.state = FighterBase.State.IDLE
			p.try_aim_weak()
		"a_b":
			p.state = FighterBase.State.IDLE
			p.try_aim_strong()
		"a_x":
			p.state = FighterBase.State.IDLE
			p.try_special_skill()
		"d_x":
			p.state = FighterBase.State.DASH
			p.try_special_skill()
		"j_x":
			p.state = FighterBase.State.MOVE
			p.velocity.y = 7.0
			await _step(2)
			p.try_special_skill()


func _run_all() -> void:
	# ------------------------------------------------------------------
	# 1) AwakeningMovesLoLOrig module contract & exact label / balance audit
	# ------------------------------------------------------------------
	var sup_ids := AwakeningMovesLoLOrig.get_supported_ids()
	var sup_exact := (sup_ids.size() == 6)
	for req_id in LOL_ORIG_IDS:
		if not (req_id in sup_ids):
			sup_exact = false
	_assert(sup_exact, "lol_orig_supported_ids_exact_6", "ids=%s" % str(sup_ids))

	var expected_titles := {
		1: {"a_s": "[각성] 하이퍼 플라즈마 3연검기", "a_b": "[각성] 오버드라이브 궤도 레이저", "a_x": "[각성] 차원 절단 광속 일섬!!"},
		2: {"a_s": "[각성] 성좌 블랙홀 인력탄", "a_b": "[각성] 성좌 대지 분쇄타", "a_x": "[각성] 성좌 메테오 임팩트!!"},
		14: {"a_s": "[각성] 강철 폭풍 회오리", "a_b": "[각성] 질풍 쌍연참", "a_x": "[각성] 어둠의 최후의 숨결!!"},
		15: {"a_s": "[각성] 폭풍용 음파 충격탄", "a_b": "[각성] 뇌룡 공명의 일격", "a_x": "[각성] 폭풍용의 분노 각성킥!!"},
		16: {"a_s": "[각성] 은하계 그림자 3중 표창", "a_b": "[각성] 그림자 분신 교차참", "a_x": "[각성] 죽음의 표식·은하계 폭살!!"},
		17: {"a_s": "[각성] 우주 빛의 속박 연발", "a_b": "[각성] 광휘의 특이점 대폭발", "a_x": "[각성] 초광속 파이널 스파크!!"},
	}

	var lol_orig_schema_ok := true
	var lol_orig_schema_err := ""
	for acc_id in LOL_ORIG_IDS:
		var mset := CharacterStyleData.get_awakened_moves(acc_id)
		for slot in ALL_SLOTS:
			if not mset.has(slot) or not (mset[slot] is Dictionary):
				lol_orig_schema_ok = false
				lol_orig_schema_err += "[acc=%d missing=%s] " % [acc_id, slot]
				continue
			var mv: Dictionary = mset[slot]
			var dmg := float(mv.get("damage", -1.0))
			var lbl := str(mv.get("label", ""))
			if not bool(mv.get("awakened_skill", false)) or not lbl.begins_with("[각성]"):
				lol_orig_schema_ok = false
				lol_orig_schema_err += "[acc=%d slot=%s flag/lbl=%s] " % [acc_id, slot, lbl]
			if expected_titles[acc_id].has(slot) and lbl != str(expected_titles[acc_id][slot]):
				lol_orig_schema_ok = false
				lol_orig_schema_err += "[acc=%d slot=%s lbl=%s!=%s] " % [acc_id, slot, lbl, str(expected_titles[acc_id][slot])]
			match slot:
				"a_s":
					if dmg < 6.5 or dmg > 8.5:
						lol_orig_schema_ok = false
						lol_orig_schema_err += "[acc=%d a_s dmg=%.2f] " % [acc_id, dmg]
				"a_b":
					if dmg < 10.0 or dmg > 13.0:
						lol_orig_schema_ok = false
						lol_orig_schema_err += "[acc=%d a_b dmg=%.2f] " % [acc_id, dmg]
				"a_x":
					var has_armor := bool(mv.get("hyper_armor", false)) or bool(mv.get("super_armor", false))
					var has_gb := bool(mv.get("breaks_guard", false))
					if dmg < 19.0 or dmg > 24.0 or not has_armor or not has_gb:
						lol_orig_schema_ok = false
						lol_orig_schema_err += "[acc=%d a_x dmg=%.2f armor=%s gb=%s] " % [acc_id, dmg, str(has_armor), str(has_gb)]
	_assert(lol_orig_schema_ok, "lol_orig_6_heroes_all_5_slots_balance_and_titles", lol_orig_schema_err)

	# ------------------------------------------------------------------
	# 2) Unified CharacterStyleData Dynamic Loader & 19-Hero Labels Audit
	# ------------------------------------------------------------------
	var has_op := ResourceLoader.exists("res://scripts/awakening_moves_onepiece.gd")
	var has_nr := ResourceLoader.exists("res://scripts/awakening_moves_naruto.gd")
	var loaded_ids := CharacterStyleData.get_loaded_awakened_accessory_ids()
	var coverage_ok := true
	for req_id in LOL_ORIG_IDS:
		if not (req_id in loaded_ids):
			coverage_ok = false
	if has_op and has_nr:
		coverage_ok = coverage_ok and (loaded_ids.size() == 19)

	var loaded_schema_ok := true
	var loaded_schema_err := ""
	for lid in loaded_ids:
		var mset := CharacterStyleData.get_awakened_moves(lid)
		for slot in ALL_SLOTS:
			if not mset.has(slot) or not (mset[slot] is Dictionary):
				loaded_schema_ok = false
				loaded_schema_err += "[lid=%d missing=%s] " % [lid, slot]
				continue
			var mv: Dictionary = mset[slot]
			var dmg := float(mv.get("damage", 0.0))
			if not bool(mv.get("awakened_skill", false)):
				loaded_schema_ok = false
				loaded_schema_err += "[lid=%d slot=%s not awakened_skill] " % [lid, slot]
			if slot == "a_s" and (dmg < 6.0 or dmg > 9.5):
				loaded_schema_ok = false
				loaded_schema_err += "[lid=%d a_s=%.1f] " % [lid, dmg]
			elif slot == "a_b" and (dmg < 9.0 or dmg > 14.0):
				loaded_schema_ok = false
				loaded_schema_err += "[lid=%d a_b=%.1f] " % [lid, dmg]
			elif slot == "a_x" and (dmg < 18.0 or dmg > 25.0):
				loaded_schema_ok = false
				loaded_schema_err += "[lid=%d a_x=%.1f] " % [lid, dmg]

	_assert(
		coverage_ok and loaded_schema_ok,
		"unified_loader_dynamic_modules_valid",
		"op=%s nr=%s loaded=%d/19 %s" % [str(has_op), str(has_nr), loaded_ids.size(), loaded_schema_err]
	)

	var labels_ok := true
	var labels_err := ""
	for a_enum in CharacterStyleData.get_all_accessory_ids():
		var aid := int(a_enum)
		var norm_lbls := CharacterStyleData.get_active_special_labels(aid, false)
		var awk_lbls := CharacterStyleData.get_active_special_labels(aid, true)
		for slot in ALL_SLOTS:
			var nl := str(norm_lbls.get(slot, ""))
			var al := str(awk_lbls.get(slot, ""))
			if nl == "" or al == "" or not al.begins_with("[각성]") or nl == al:
				labels_ok = false
				labels_err += "[acc=%d slot=%s nl=%s al=%s] " % [aid, slot, nl, al]
	_assert(labels_ok, "active_special_labels_all_19_normal_vs_awakened", labels_err)

	# ------------------------------------------------------------------
	# 3) Live FighterBase Combat Test: Normal <-> Awakened Skill Swap & Real Damage
	# ------------------------------------------------------------------
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await _step(12)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)

	var player: FighterBase = main.get_node("Player")
	var enemy: FighterBase = main.get_node("EnemyAI")
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
		(enemy as EnemyAIFighter)._ai_attack_cooldown = 999.0
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false

	var sig_events: Array[Dictionary] = []
	player.awakened_skill_triggered.connect(func(_ftr: FighterBase, slot: String, move_id: String, move_label: String) -> void:
		sig_events.append({"slot": slot, "id": move_id, "label": move_label})
	)

	var swap_ok := true
	var swap_err := ""
	var live_hit_ok := true
	var live_hit_err := ""

	for acc_id in loaded_ids:
		player.reset_for_match(Vector3(-1.2, 0.05, 0.0), Vector3.RIGHT)
		enemy.reset_for_match(Vector3(1.2, 0.05, 0.0), Vector3.LEFT)
		if enemy is EnemyAIFighter:
			(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
			(enemy as EnemyAIFighter)._ai_attack_cooldown = 999.0
		player.equip_accessory(acc_id as CharacterStyleData.AccessoryId)
		enemy.max_hp = 500.0
		enemy.hp = 500.0
		await _step(2)

		# Phase A: Non-awakened IDs must remain normal
		var normal_ids := {}
		for slot in ALL_SLOTS:
			player.reset_for_match(Vector3(-1.2, 0.02, 0.0), Vector3.RIGHT)
			if int(player.accessory_id) != acc_id:
				player.equip_accessory(acc_id as CharacterStyleData.AccessoryId)
			await _settle_on_floor(player)
			await _trigger_slot(player, slot)
			var mid := str(player._active_move.get("id", ""))
			var is_awk_mv := bool(player._active_move.get("awakened_skill", false))
			normal_ids[slot] = mid
			if mid == "" or is_awk_mv:
				swap_ok = false
				swap_err += "[acc=%d norm slot=%s mid=%s awk=%s] " % [acc_id, slot, mid, str(is_awk_mv)]
			await _step(4)

		# Phase B: Activate Awakening -> all 5 special slots switch & deal real damage
		for slot in ALL_SLOTS:
			player.reset_for_match(Vector3(-1.2, 0.02, 0.0), Vector3.RIGHT)
			enemy.reset_for_match(Vector3(1.0, 0.02, 0.0), Vector3.LEFT)
			if enemy is EnemyAIFighter:
				(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
				(enemy as EnemyAIFighter)._ai_attack_cooldown = 999.0
			if int(player.accessory_id) != acc_id:
				player.equip_accessory(acc_id as CharacterStyleData.AccessoryId)
			enemy.max_hp = 500.0
			enemy.hp = 500.0
			await _settle_on_floor(player, enemy)

			player.awakening_used_this_round = false
			player.awakening_gauge = 100.0
			var awk_ok := player.try_activate_awakening()
			if not awk_ok or not player.is_awakened:
				swap_ok = false
				swap_err += "[acc=%d failed_awaken] " % acc_id
				break

			var pre_sig_cnt := sig_events.size()
			var pre_hp := enemy.hp
			await _trigger_slot(player, slot)

			var awk_mid := str(player._active_move.get("id", ""))
			var awk_lbl := str(player._active_move.get("label", ""))
			var is_awk_flag := bool(player._active_move.get("awakened_skill", false))
			var sig_fired := (sig_events.size() == pre_sig_cnt + 1 and str(sig_events.back().get("slot", "")) == slot)
			var evt_ok := (str(player.last_awakened_skill_event.get("slot", "")) == slot and str(player.last_awakened_skill_event.get("id", "")) == awk_mid)
			var diff_from_norm := (awk_mid != str(normal_ids.get(slot, "")))

			if not (is_awk_flag and awk_lbl.begins_with("[각성]") and sig_fired and evt_ok and diff_from_norm):
				swap_ok = false
				swap_err += "[acc=%d slot=%s flag=%s lbl=%s sig=%s evt=%s diff=%s(%s/%s)] " % [
					acc_id, slot, str(is_awk_flag), awk_lbl, str(sig_fired), str(evt_ok), str(diff_from_norm), awk_mid, str(normal_ids.get(slot, ""))
				]

			if slot == "a_x":
				if not bool(player._active_move.get("hyper_armor", false)) or not bool(player._active_move.get("breaks_guard", false)):
					swap_ok = false
					swap_err += "[acc=%d a_x missing ha/gb] " % acc_id

			# Step frames to verify real impact & clean recovery
			for _f in 52:
				await physics_frame
				if _f >= 18 and enemy.hp < pre_hp - 0.1 and not (player.state in [FighterBase.State.ATTACK, FighterBase.State.STUNNED]):
					break
			if not player.global_position.is_finite() or not player.velocity.is_finite():
				live_hit_ok = false
				live_hit_err += "[acc=%d slot=%s nan] " % [acc_id, slot]
			if enemy.hp >= pre_hp - 0.1:
				live_hit_ok = false
				live_hit_err += "[acc=%d slot=%s no_dmg hp=%.1f/%.1f] " % [acc_id, slot, enemy.hp, pre_hp]
			if player.state in [FighterBase.State.ATTACK, FighterBase.State.STUNNED] and player._state_stuck_timer > 1.0:
				live_hit_ok = false
				live_hit_err += "[acc=%d slot=%s stuck st=%d] " % [acc_id, slot, int(player.state)]

		# Phase C: End awakening -> reverts cleanly back to normal skill
		player.reset_for_match(Vector3(-1.2, 0.02, 0.0), Vector3.RIGHT)
		if int(player.accessory_id) != acc_id:
			player.equip_accessory(acc_id as CharacterStyleData.AccessoryId)
		await _settle_on_floor(player)
		player.awakening_used_this_round = false
		player.awakening_gauge = 100.0
		player.try_activate_awakening()
		player._end_awakening()
		await _trigger_slot(player, "a_x")
		var reverted_id := str(player._active_move.get("id", ""))
		var reverted_awk := bool(player._active_move.get("awakened_skill", false))
		if reverted_awk or reverted_id != str(normal_ids.get("a_x", "")):
			swap_ok = false
			swap_err += "[acc=%d revert failed id=%s expected=%s awk=%s] " % [acc_id, reverted_id, str(normal_ids.get("a_x", "")), str(reverted_awk)]
		await _step(4)

	_assert(swap_ok, "fighter_base_awakened_skill_swap_and_callout_signal", swap_err)
	_assert(live_hit_ok, "fighter_base_awakened_skills_deal_real_damage_and_recover", live_hit_err)

	# ------------------------------------------------------------------
	# 4) Awakened Mechanics: Lux a_x Guard-Break, Cyber a_x Hyper-Armor, Lee Sin Awakened Q1->Q2, Custom Lab Isolation
	# ------------------------------------------------------------------
	# 4a) Lux awakened a_x shatters Guard
	player.reset_for_match(Vector3(-2.0, 0.02, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.0, 0.02, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LUX)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	enemy.guard_hp = 100.0
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD)
	await _settle_on_floor(player, enemy)
	await _step(2)
	player.awakening_used_this_round = false
	player.awakening_gauge = 100.0
	player.try_activate_awakening()
	var pre_guard_st := enemy.state
	var guard_crushed_arr: Array[bool] = [false]
	var crush_cb := func(_ftr: FighterBase) -> void:
		guard_crushed_arr[0] = true
	enemy.guard_crushed.connect(crush_cb)
	await _trigger_slot(player, "a_x")
	await _step(24)
	if enemy.guard_crushed.is_connected(crush_cb):
		enemy.guard_crushed.disconnect(crush_cb)
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	var lux_gb_ok := (pre_guard_st == FighterBase.State.GUARD and guard_crushed_arr[0] and enemy.state == FighterBase.State.STUNNED and enemy.hp <= 280.0)
	var lux_dbg := "pre=%d,crush=%s,st=%d,hp=%.1f" % [int(pre_guard_st), str(guard_crushed_arr[0]), int(enemy.state), enemy.hp]

	# 4b) Cyber Blade awakened a_x Hyper-Armor absorbs poke without stun
	player.reset_for_match(Vector3(-1.0, 0.02, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.0, 0.02, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.CYBER_BLADE)
	await _settle_on_floor(player, enemy)
	player.awakening_used_this_round = false
	player.awakening_gauge = 100.0
	player.try_activate_awakening()
	await _step(2)
	await _trigger_slot(player, "a_x")
	player.invincible_timer = 0.0
	player.wakeup_invincible_timer = 0.0
	var p_hp_pre := player.hp
	var ha_hit := player.receive_hit(enemy, 2.2, Vector3.LEFT, 10.0, 3.0, 0.50, Color.WHITE)
	# Counter-hit (1.15x during ATTACK) reduced to 70% chip damage by Hyper-Armor!
	var ha_max_expected := 2.2 * 1.15 * enemy.get_str_mult() * player.get_def_mult() * 0.72 + 0.10
	var cyber_ha_ok := (ha_hit and player.state == FighterBase.State.ATTACK and player.knockback_vel.length() < 0.1 and player.hp < p_hp_pre and player.hp >= p_hp_pre - ha_max_expected)
	var cyber_dbg := "hit=%s,st=%d,id=%s,ha=%s,kb=%.2f,hp=%.1f->%.1f" % [
		str(ha_hit), int(player.state), str(player._active_move.get("id", "")),
		str(bool(player._active_move.get("hyper_armor", false))), player.knockback_vel.length(), p_hp_pre, player.hp
	]

	# 4c) Lee Sin awakened Q1 -> Sonic Mark -> Awakened Q2 follow-up
	player.reset_for_match(Vector3(-2.5, 0.02, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.5, 0.02, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.LOL_LEESIN)
	await _settle_on_floor(player, enemy)
	player.awakening_used_this_round = false
	player.awakening_gauge = 100.0
	player.try_activate_awakening()
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(2)
	player.mp = 100.0
	player.try_aim_weak()
	var q1_awk_id := str(player._active_move.get("id", ""))
	for _f in 26:
		await _step(1)
		if player._is_leesin_q2_ready():
			break
	var marked_ok := player._is_leesin_q2_ready() and player.sonic_mark_target == enemy
	var pre_q2_hp := enemy.hp
	player.state = FighterBase.State.IDLE
	player.try_aim_weak()
	var q2_awk_id := str(player._active_move.get("id", ""))
	await _step(28)
	var q2_hit_ok := (q1_awk_id == "awk_a_s_leesin_sonic" and marked_ok and q2_awk_id == "awk_a_s_leesin_q2" and enemy.hp < pre_q2_hp - 4.0)
	var leesin_dbg := "q1=%s,mark=%s,q2=%s,hp=%.1f->%.1f" % [q1_awk_id, str(marked_ok), q2_awk_id, pre_q2_hp, enemy.hp]

	# 4d) 3-Body mode isolation even if is_awakened is forced true
	player.reset_for_match(Vector3(-1.0, 0.02, 0.0), Vector3.RIGHT)
	await _settle_on_floor(player)
	player.equip_body_morph(BodyMorphData.BODY_BALANCED, true)
	player.is_awakened = true
	player.mp = 100.0
	player.try_special_skill()
	var body_mid := str(player._active_move.get("id", ""))
	var body_isolated_ok := (body_mid != "" and not bool(player._active_move.get("awakened_skill", false)))
	player.is_awakened = false

	_assert(
		lux_gb_ok and cyber_ha_ok and q2_hit_ok and body_isolated_ok,
		"awakened_guard_break_hyper_armor_leesin_q2_and_3body_isolation",
		"lux_gb=%s(%s) cyber_ha=%s(%s) leesin_q2=%s(%s) body3=%s(id=%s)" % [
			str(lux_gb_ok), lux_dbg, str(cyber_ha_ok), cyber_dbg, str(q2_hit_ok), leesin_dbg, str(body_isolated_ok), body_mid
		]
	)

	main.queue_free()
	await _step(2)
	print("=== AWAKENING SKILLS VERIFY: %d passed, %d failed (loaded=%d/19) ===" % [_passed, _failures.size(), loaded_ids.size()])
	quit(0 if _failures.is_empty() else 1)
