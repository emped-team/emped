extends SceneTree

# EMPED Wave 10A - Combat Depth, Skill Decoupling, MP=0 Economy, 100-deg Lock-On & Technical Combo Ceiling (15th QA Suite)
# Run with: godot --headless --rendering-method gl_compatibility --path <emped> -s res://tests/verify_wave10_combat_depth.gd

const SKILL_REG := preload("res://scripts/skill_registry.gd")

var _failures: Array[String] = []
var _passed: int = 0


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


func _contains_hanja(txt: String) -> bool:
	for i in txt.length():
		var code := txt.unicode_at(i)
		if code >= 0x4E00 and code <= 0x9FFF:
			return true
	return false


func _collect_gd_scripts(root_dir: String) -> Array[String]:
	var out: Array[String] = []
	var stack: Array[String] = [root_dir]
	while not stack.is_empty():
		var dir_path: String = stack.pop_back()
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		dir.list_dir_begin()
		while true:
			var entry := dir.get_next()
			if entry == "":
				break
			if entry.begins_with("."):
				continue
			var full_path := dir_path.path_join(entry)
			if dir.current_is_dir():
				stack.append(full_path)
			elif entry.ends_with(".gd"):
				out.append(full_path)
		dir.list_dir_end()
	out.sort()
	return out


func _wait_for_hit(attacker: FighterBase, max_frames: int = 35) -> bool:
	for _f in max_frames:
		await _step(1)
		if attacker._attack_landed_this_move:
			return true
	return false


func _wait_for_hit_finished(attacker: FighterBase, max_frames: int = 45) -> bool:
	for _f in max_frames:
		await _step(1)
		if attacker._attack_landed_this_move:
			var th := maxi(1, int(attacker._active_move.get("hits", 1)))
			if th <= 1 or attacker._multi_hit_stage >= th:
				return true
	return false


func _run_all() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await _step(14)

	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)

	var player: FighterBase = main.get_node("Player")
	var enemy: FighterBase = main.get_node("EnemyAI")
	if enemy is EnemyAIFighter:
		(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)

	# ==================================================================
	# 1. SkillRegistry 19x5 Completeness + Zero CJK Hanja Verification
	# ==================================================================
	var acc_ids := CharacterStyleData.get_all_accessory_ids()
	var reg_missing: Array[String] = []
	var hanja_labels: Array[String] = []
	for acc_id in acc_ids:
		for sk in SKILL_REG.SLOTS:
			var mv: Dictionary = SKILL_REG.get_slot_move(int(acc_id), sk)
			if mv.is_empty() or float(mv.get("damage", 0.0)) <= 0.0 or bool(mv.get("gains_mp", true)):
				reg_missing.append("%d:%s" % [int(acc_id), sk])
			elif int(mv.get("source_accessory_id", -1)) != int(acc_id):
				reg_missing.append("src(%d:%s)" % [int(acc_id), sk])
			elif _contains_hanja(str(mv.get("label", ""))):
				hanja_labels.append(str(mv.get("label", "")))

	var all_skill_ids: Array[String] = SKILL_REG.list_all_skill_ids()
	var cat_sizes_ok := true
	for sk in SKILL_REG.SLOTS:
		if SKILL_REG.get_catalog_by_slot(sk).size() < 19:
			cat_sizes_ok = false

	var module_paths: Array[String] = _collect_gd_scripts("res://scripts/modules")
	var hanja_scan_paths: Array[String] = [
		"res://scripts/skill_registry.gd",
		"res://scripts/character_style_data.gd",
		"res://scripts/fighter_base.gd",
		"res://scripts/sd_character_rig.gd",
		"res://scripts/ui.gd",
	]
	hanja_scan_paths.append_array(module_paths)

	var file_contents: Dictionary = {}
	var unreadable_files: Array[String] = []
	var script_hanja_hits := 0
	var script_hanja_files: Array[String] = []
	for path in hanja_scan_paths:
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			unreadable_files.append(path)
			continue
		var content := f.get_as_text()
		f.close()
		file_contents[path] = content
		if _contains_hanja(content):
			script_hanja_hits += 1
			script_hanja_files.append(path)

	var ip_re := RegEx.new()
	var ip_re_ok := ip_re.compile("\\b(zoro|naruto|luffy|itachi|kaido|pain)_") == OK
	var ip_scan_paths: Array[String] = ["res://scripts/fighter_base.gd"]
	ip_scan_paths.append_array(module_paths)
	var banned_ip_hits: Array[String] = []
	if ip_re_ok:
		for path in ip_scan_paths:
			var content: String = str(file_contents.get(path, ""))
			var m := ip_re.search(content)
			if m != null:
				banned_ip_hits.append("%s:%s" % [path, m.get_string()])

	var class_name_re := RegEx.new()
	var static_var_re := RegEx.new()
	var mod_re_ok := class_name_re.compile("(?m)^\\s*class_name\\s+") == OK and static_var_re.compile("(?m)^\\s*static\\s+var\\s+") == OK
	var module_class_name_hits: Array[String] = []
	var module_static_var_hits: Array[String] = []
	if mod_re_ok:
		for path in module_paths:
			var content: String = str(file_contents.get(path, ""))
			if class_name_re.search(content) != null:
				module_class_name_hits.append(path)
			if static_var_re.search(content) != null:
				module_static_var_hits.append(path)

	_assert(
		acc_ids.size() == 19 and reg_missing.is_empty() and all_skill_ids.size() >= 98 and cat_sizes_ok and hanja_labels.is_empty() and script_hanja_hits == 0 and unreadable_files.is_empty() and module_paths.size() >= 9,
		"skill_registry_19x5_complete_and_zero_hanja",
		"acc=%d missing=%s ids=%d hanja_lbl=%d script_hanja=%d(%s) unread=%s mods=%d" % [
			acc_ids.size(), str(reg_missing), all_skill_ids.size(), hanja_labels.size(),
			script_hanja_hits, str(script_hanja_files), str(unreadable_files), module_paths.size()
		]
	)
	_assert(
		ip_re_ok and unreadable_files.is_empty() and module_paths.size() >= 9 and banned_ip_hits.is_empty(),
		"source_scan_zero_banned_ip_prefixes",
		"re_ok=%s mods=%d hits=%s" % [str(ip_re_ok), module_paths.size(), str(banned_ip_hits)]
	)
	_assert(
		mod_re_ok and unreadable_files.is_empty() and module_paths.size() >= 9 and module_class_name_hits.is_empty() and module_static_var_hits.is_empty(),
		"modules_zero_class_name_and_static_var",
		"re_ok=%s mods=%d class_name=%s static_var=%s" % [str(mod_re_ok), module_paths.size(), str(module_class_name_hits), str(module_static_var_hits)]
	)

	# ==================================================================
	# 2. Body / Skill 100% Decoupling (Source Override + Slot Override + LeeSin Q2)
	# ==================================================================
	player.training_infinite_mp = false
	enemy.training_infinite_mp = false
	player.reset_for_match(Vector3(-2.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.0, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.RUBBER_FIST)
	player.mp = 100.0
	await _step(4)

	# A) Source accessory swap while body stays Luffy
	player.set_skill_source_accessory(CharacterStyleData.AccessoryId.OP_SHANKS)
	player.try_aim_strong()
	var shanks_ab_ok := (
		int(player.accessory_id) == int(CharacterStyleData.AccessoryId.RUBBER_FIST)
		and str(player._active_move.get("id", "")) == "a_b_shanks_haki"
		and player._special_mode == "aim_shanks_haki"
	)
	player.state = FighterBase.State.IDLE
	player.mp = 100.0
	player.try_special_skill()
	var shanks_ax_elem := player._resolve_move_vfx_element(player._active_move, player._special_mode)
	var shanks_ax_ok := str(player._active_move.get("id", "")) == "z_kamusari" and shanks_ax_elem == "lightning_haki"

	# B) Individual slot overrides on Luffy body (Itachi a_s + Kaido a_b + Law a_x)
	player.state = FighterBase.State.IDLE
	player.mp = 100.0
	player.set_decoupled_skill("a_s", "a_s_itachi_fireball")
	player.set_decoupled_skill("a_b", "a_b_kaido_gust")
	player.set_decoupled_skill("a_x", "z_gamma")
	player.try_aim_weak()
	var raven_as_elem := player._resolve_move_vfx_element(player._active_move, player._special_mode)
	var slot_as_ok := str(player._active_move.get("id", "")) == "a_s_itachi_fireball" and raven_as_elem == "flame"
	player.state = FighterBase.State.IDLE
	player.try_aim_strong()
	var slot_ab_ok := str(player._active_move.get("id", "")) == "a_b_kaido_gust"
	player.state = FighterBase.State.IDLE
	player.try_special_skill()
	var slot_ax_ok := str(player._active_move.get("id", "")) == "z_gamma"

	# C) Decoupled Lee Sin Q1 -> Sonic Mark -> 0-MP Q2 recast on Luffy body!
	player.state = FighterBase.State.IDLE
	player.set_decoupled_skill("a_s", "a_s_leesin_q")
	player.apply_sonic_mark(enemy, 3.0)
	player.mp = 0.0
	player.try_aim_weak()
	var decoupled_q2_ok := player._special_mode == "aim_leesin_q2" and str(player._active_move.get("id", "")) == "a_s_leesin_q2"

	# D) clear_decoupled_skills restores native kit
	player.clear_decoupled_skills()
	player.state = FighterBase.State.IDLE
	player.mp = 100.0
	player.try_aim_weak()
	var clear_ok := str(player._active_move.get("id", "")) == "a_s_pistol" and player.skill_source_accessory_id == -1

	_assert(
		shanks_ab_ok and shanks_ax_ok and slot_as_ok and slot_ab_ok and slot_ax_ok and decoupled_q2_ok and clear_ok,
		"character_body_and_skill_100pct_decoupled",
		"sab=%s sax=%s as=%s ab=%s ax=%s q2=%s clr=%s" % [str(shanks_ab_ok), str(shanks_ax_ok), str(slot_as_ok), str(slot_ab_ok), str(slot_ax_ok), str(decoupled_q2_ok), str(clear_ok)]
	)

	# ==================================================================
	# 3. MP Economy Overhaul (0 Start/Respawn, 0 Passive/Def, +2.5/+3.0/+1.5/OTG+3.0, 0 Special/Proj, 6s Decay)
	# ==================================================================
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	var start_mp_zero := is_equal_approx(player.mp, 0.0) and is_equal_approx(enemy.mp, 0.0)
	player.mp = 33.0
	player.respawn_at_center(Vector3(-0.7, 0.05, 0.0))
	var respawn_mp_zero := is_equal_approx(player.mp, 0.0)

	# Zero passive regen + zero hit/guard taken MP gain (while Awakening gauge still charges on hit!)
	player.mp = 20.0
	enemy.mp = 20.0
	enemy.awakening_gauge = 0.0
	await _step(90) # 1.5s
	var no_passive_ok := is_equal_approx(player.mp, 20.0)
	enemy.state = FighterBase.State.GUARD
	enemy.facing_dir = Vector3.LEFT
	enemy.guard_hp = 100.0
	enemy.receive_hit(player, 10.0, Vector3.RIGHT, 2.0, 0.0, 0.3, Color.WHITE)
	var no_guard_mp_ok := is_equal_approx(enemy.mp, 20.0) and enemy.awakening_gauge > 5.0
	enemy.state = FighterBase.State.IDLE
	var pre_awk := enemy.awakening_gauge
	enemy.receive_hit(player, 10.0, Vector3.RIGHT, 2.0, 0.0, 0.3, Color.WHITE)
	var no_hit_taken_mp_ok := is_equal_approx(enemy.mp, 20.0 + FighterBase.HIT_TAKEN_MP_GAIN) and enemy.awakening_gauge > pre_awk + 5.0

	# Basic hit rewards: Weak +2.5, Strong +3.0, Guard Pressure +1.5, OTG Down Hit +3.0, Special/Proj +0.0
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)

	player.try_weak_attack()
	var weak_hit := await _wait_for_hit(player)
	var mp_after_weak := player.mp
	await _step(30)

	player.state = FighterBase.State.IDLE
	player._combo_reset_timer = 0.0
	player.try_strong_attack()
	var strong_hit := await _wait_for_hit(player)
	var mp_after_strong := player.mp
	await _step(35)

	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_GUARD)
	await _step(4)
	player.try_weak_attack()
	var gp_hit := await _wait_for_hit(player)
	var mp_after_gp := player.mp
	await _step(30)

	# Down OTG Hit grants STRONG_HIT_MP_GAIN (+3.0 MP)
	# d7be20d strict OTG gate: only a victim in hit_state DOWNED_OTG_PICKUP (open _otg_window_timer)
	# takes ONE down hit, and only from an otg_capable/hits_downed move. The old setup (force
	# State.DOWNED + a plain weak attack) is refused by design, so knock down through
	# _enter_downed_state and land the Heavy ground-pound C3 (otg_capable).
	(enemy as EnemyAIFighter).set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	enemy.try_guard(false)
	var otg_prev_acc := player.accessory_id # restored after the OTG check so the later MP cases run unchanged
	player.equip_body_morph(BodyMorphData.BODY_HEAVY, true)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	await _step(4)
	enemy._last_attacker = player
	enemy._enter_downed_state(false, enemy.global_position)
	var otg_gate_open := enemy.hit_state == FighterBase.HitState.DOWNED_OTG_PICKUP and enemy._otg_window_timer > 0.0
	player.mp = 0.0
	player._combo_kind = "c"
	player._combo_step = 2
	player._combo_reset_timer = 0.85
	player.try_weak_attack() # fires Heavy C3 ground pound directly
	var otg_mv_ok := str(player._active_move.get("id", "")) == "c3" and bool(player._active_move.get("otg_capable", false))
	var otg_hit := await _wait_for_hit(player, 60)
	otg_hit = otg_hit and otg_gate_open and otg_mv_ok and enemy._down_otg_used
	var mp_after_otg := player.mp
	await _step(30)
	player.equip_accessory(otg_prev_acc)

	# Projectile hit grants 0.0 MP even with allow_mp_gain=true
	player.mp = 25.0
	player.on_attack_landed(true, enemy, false, true, true, false, false)
	var proj_zero_mp := is_equal_approx(player.mp, 25.0)

	# Zero Non-Combat MP Auto-Decay (GetAmped intuitive MP): waiting 7.3s+ never evaporates earned MP!
	player.reset_for_match(Vector3(-4.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(4.0, 0.05, 0.0), Vector3.LEFT)
	player.mp = 30.0
	player.mp_noncombat_idle_sec = 0.0
	player.is_mp_decaying = false
	await _step(180) # 3.0s
	player.try_weak_attack() # air whiff far from enemy
	await _step(258) # total ~7.3s idle + whiff
	var zero_decay_ok := is_equal_approx(FighterBase.MP_NONCOMBAT_DECAY_PER_SEC, 0.0) and is_equal_approx(player.mp, 30.0) and not player.is_mp_decaying
	# Landing a basic hit still gains +2.5 MP cleanly
	player.global_position = Vector3(-0.7, 0.05, 0.0)
	enemy.global_position = Vector3(0.7, 0.05, 0.0)
	player.state = FighterBase.State.IDLE
	player.try_weak_attack()
	await _wait_for_hit(player)
	var post_hit_mp_gain := is_equal_approx(player.mp, 32.5) and not player.is_mp_decaying

	_assert(
		start_mp_zero and respawn_mp_zero and no_passive_ok and no_guard_mp_ok and no_hit_taken_mp_ok,
		"mp_zero_start_respawn_and_zero_passive_or_taken",
		"s0=%s r0=%s pass=%s gd=%s ht=%s" % [str(start_mp_zero), str(respawn_mp_zero), str(no_passive_ok), str(no_guard_mp_ok), str(no_hit_taken_mp_ok)]
	)
	_assert(
		weak_hit and is_equal_approx(mp_after_weak, 2.5) and strong_hit and is_equal_approx(mp_after_strong, 5.5) and gp_hit and is_equal_approx(mp_after_gp, 1.5) and otg_hit and is_equal_approx(mp_after_otg, 3.0) and proj_zero_mp,
		"mp_basic_hit_only_25_30_15_otg30_proj0",
		"w=%.2f s=%.2f gp=%.2f otg=%.2f(hit=%s)" % [mp_after_weak, mp_after_strong - 2.5, mp_after_gp, mp_after_otg, str(otg_hit)]
	)
	_assert(
		zero_decay_ok and post_hit_mp_gain,
		"mp_zero_noncombat_decay_and_hit_gain",
		"zero_dec=%s mp=%.2f gain_ok=%s dec_flag=%s" % [str(zero_decay_ok), player.mp, str(post_hit_mp_gain), str(player.is_mp_decaying)]
	)

	# ==================================================================
	# 4. Front 75-deg (+-37.5 deg, 3.2m) Aim-Assist Micro Lock-On vs 42/55/150/180 deg Sidestep/Rear
	# ==================================================================
	# Inside 75-deg (30 deg @ 2.5m) -> snaps cleanly
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.165, 0.05, 1.25), Vector3.LEFT) # ~2.5m, ~30 deg (inside +-37.5 deg)
	await _step(4)
	player.try_weak_attack()
	var to_30 := (enemy.global_position - player.global_position)
	to_30.y = 0.0
	var inside_30_dot := player.facing_dir.dot(to_30.normalized())
	var inside_75_ok := inside_30_dot >= 0.96

	# Just inside 75-deg (35 deg @ 2.4m) -> snaps cleanly
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.966, 0.05, 1.377), Vector3.LEFT) # ~2.4m, ~35 deg (inside +-37.5 deg)
	await _step(4)
	player.try_weak_attack()
	var to_35 := (enemy.global_position - player.global_position)
	to_35.y = 0.0
	var inside_35_ok := player.facing_dir.dot(to_35.normalized()) >= 0.96

	# Strictly outside 75-deg: 42 deg @ 2.4m -> MUST NOT snap!
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.784, 0.05, 1.606), Vector3.LEFT) # ~2.4m, ~42 deg (> 37.5 deg)
	await _step(4)
	player.try_weak_attack()
	var outside_42_ok := player.facing_dir.x > 0.98 and absf(player.facing_dir.z) < 0.02

	# 55 deg @ 2.2m -> MUST NOT snap!
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(1.26, 0.05, 1.80), Vector3.LEFT) # ~2.2m, ~55 deg
	await _step(4)
	player.try_weak_attack()
	var outside_55_ok := player.facing_dir.x > 0.98 and absf(player.facing_dir.z) < 0.02

	# 150 deg rear-flank & 180 deg behind -> MUST NOT snap (no awkward 180 turn!)
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-1.90, 0.05, 1.10), Vector3.RIGHT) # ~2.2m, 150 deg
	await _step(4)
	player.try_weak_attack()
	var outside_150_ok := player.facing_dir.x > 0.98 and absf(player.facing_dir.z) < 0.02

	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(-1.80, 0.05, 0.0), Vector3.RIGHT) # 1.8m, 180 deg behind
	await _step(4)
	player.try_weak_attack()
	var outside_180_ok := player.facing_dir.x > 0.98 and absf(player.facing_dir.z) < 0.02

	# _find_enemy_in_direction (Z lock-on / body special lock) also enforces front 75-deg (+-37.5 deg)
	player.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3.RIGHT)
	enemy.reset_for_match(Vector3(2.165, 0.05, 1.25), Vector3.LEFT) # 30 deg
	var dir_in30_ok := player._find_enemy_in_direction(Vector3.RIGHT, 5.0) == enemy
	enemy.reset_for_match(Vector3(1.54, 0.05, 1.84), Vector3.LEFT) # ~50 deg (> 37.5 deg)
	var dir_out50_ok := player._find_enemy_in_direction(Vector3.RIGHT, 5.0) == null

	_assert(
		inside_75_ok and inside_35_ok and outside_42_ok and outside_55_ok and outside_150_ok and outside_180_ok and dir_in30_ok and dir_out50_ok,
		"front_75deg_micro_lock_strict_37p5deg_boundary",
		"in30=%.3f in35=%s out42=%s out55=%s out150=%s out180=%s dirIn30=%s dirOut50=%s" % [
			inside_30_dot, str(inside_35_ok), str(outside_42_ok), str(outside_55_ok),
			str(outside_150_ok), str(outside_180_ok), str(dir_in30_ok), str(dir_out50_ok)
		]
	)

	# ==================================================================
	# 5. Technical Combo Ceiling: Just-Frame 0.085s, Dash Cancel (cap 1), Jump Cancel, Telemetry, +4~7+ Dmg
	# ==================================================================
	# Measure late timing (>0.085s) must NOT trigger Just-Frame
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	player.reset_combo_lab_records()
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)

	player.try_weak_attack()
	await _wait_for_hit_finished(player)
	await _step(6) # ~0.100s > 0.085s JUST_FRAME_WINDOW!
	player.try_weak_attack()
	var late_no_jf := player.combo_just_count == 0
	await _step(35)

	# Clean reset for Beginner route C->C->C->X (waiting past 0.12s each step so no accidental JUST!)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	player.reset_combo_lab_records()
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	player.try_weak_attack() # C1
	await _wait_for_hit_finished(player)
	await _step(7)
	player.try_weak_attack() # C2
	await _wait_for_hit_finished(player)
	await _step(8)
	player.try_weak_attack() # C3
	await _wait_for_hit_finished(player)
	await _step(8)
	player.try_strong_attack() # CX
	await _wait_for_hit_finished(player)
	await _step(12)
	var beg_dmg := 300.0 - enemy.hp
	var beg_startup_f := player.last_move_startup_f
	var beg_rec_f := player.last_move_recovery_f

	# Technical Route A (Wind Katana): C1 -> JUST! C2 -> JUST! Dash Cancel -> D+C -> JUST! Jump Cancel -> V+X (+ OTG follow-up when downed!)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.WIND_KATANA)
	player.reset_combo_lab_records()
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)

	player.try_weak_attack() # C1
	await _wait_for_hit_finished(player)
	await _step(1) # ~0.017s inside 0.085s JUST window!
	player.try_weak_attack() # JUST! C2
	var jf1_ok := player.combo_just_count == 1 and bool(player._active_move.get("_just_frame_empowered", false)) and player.last_just_frame_timer > 0.7
	var c2_startup_jf := player.last_move_startup_f
	await _wait_for_hit_finished(player)
	await _step(1) # ~0.017s after Hit 2, inside JUST window!
	player.start_dash() # JUST! Dash Cancel!
	var dash_cancel_ok := player.state == FighterBase.State.DASH and player.combo_dash_cancels_used == 1 and player.combo_just_count == 2
	await _step(1)
	player.try_weak_attack() # Empowered D+C
	var dc_empowered := str(player._active_move.get("id", "")) == "d_c" and bool(player._active_move.get("_just_frame_empowered", false))
	await _wait_for_hit_finished(player)
	# Verify second dash cancel in same combo is capped (1 max!)
	player.start_dash()
	var dash_cap_ok := player.state == FighterBase.State.ATTACK and player.combo_dash_cancels_used == 1
	await _step(1)
	var jc_ready := player._can_jump_cancel_now()
	player.try_jump() # JUST! Jump Cancel!
	var jump_cancel_ok := player.state != FighterBase.State.ATTACK and player.combo_just_count == 3
	await _step(3)
	player.try_strong_attack() # Empowered V+X aerial slam!
	await _wait_for_hit_finished(player)
	await _step(16)
	var pre_otg_dmg := 300.0 - enemy.hp
	# Wait until bounced enemy lands into DOWNED and confirm 1 legal OTG Down Attack
	for _df in 95:
		if enemy.state == FighterBase.State.DOWNED and not enemy._down_otg_used:
			break
		await _step(1)
	if enemy.state == FighterBase.State.DOWNED:
		var otg_diff := enemy.global_position - player.global_position
		otg_diff.y = 0.0
		if otg_diff.length() > 1.0:
			player.global_position = enemy.global_position - otg_diff.normalized() * 0.9
			player.facing_dir = otg_diff.normalized()
		player.state = FighterBase.State.IDLE
		player._combo_reset_timer = 0.0
		player.try_weak_attack()
		await _wait_for_hit_finished(player)
		await _step(6)
	var adv_dmg := 300.0 - enemy.hp

	# Also verify pure 5-move non-OTG Just-Frame + Jump Cancel ceiling on FLAME_GAUNTLET:
	# Beginner (C->C->C->X) vs Technical (C1 -> JUST! C2 -> JUST! Dash Cancel -> D+C -> JUST! Jump Cancel -> V+X)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.reset_combo_lab_records()
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	player.try_weak_attack()
	await _wait_for_hit_finished(player)
	await _step(7)
	player.try_weak_attack()
	await _wait_for_hit_finished(player)
	await _step(8)
	player.try_weak_attack()
	await _wait_for_hit_finished(player)
	await _step(8)
	player.try_strong_attack()
	await _wait_for_hit_finished(player)
	await _step(12)
	var flame_beg_dmg := 300.0 - enemy.hp

	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	player.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	player.reset_combo_lab_records()
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	player.try_weak_attack() # C1
	await _wait_for_hit_finished(player)
	await _step(1)
	player.try_weak_attack() # JUST! C2
	await _wait_for_hit_finished(player)
	await _step(1)
	player.start_dash() # JUST! Dash Cancel
	await _step(1)
	player.try_weak_attack() # Empowered D+C
	await _wait_for_hit_finished(player)
	await _step(1)
	player.try_jump() # JUST! Jump Cancel
	await _step(3)
	player.try_strong_attack() # Empowered V+X
	await _wait_for_hit_finished(player)
	await _step(16)
	var flame_adv_dmg := 300.0 - enemy.hp

	print("[INFO] Wave10A combo breakdown: ronin_beg=%.2f pre_otg=%.2f ronin_adv=%.2f (+%.2f) | flame_beg=%.2f flame_adv=%.2f (+%.2f)" % [beg_dmg, pre_otg_dmg, adv_dmg, adv_dmg - beg_dmg, flame_beg_dmg, flame_adv_dmg, flame_adv_dmg - flame_beg_dmg])
	var telemetry_ok := absf(player.combo_total_damage - flame_adv_dmg) < 0.05 and player.combo_max_damage >= flame_adv_dmg - 0.05 and beg_startup_f > 0 and beg_rec_f > 0 and c2_startup_jf > 0
	var dmg_gap := maxf(adv_dmg - beg_dmg, flame_adv_dmg - flame_beg_dmg)

	# Verify reset_combo_lab_records clears max/total
	player.reset_combo_lab_records()
	var reset_telem_ok := is_equal_approx(player.combo_total_damage, 0.0) and is_equal_approx(player.combo_max_damage, 0.0) and player.combo_just_count == 0

	# Verify IPS forced knockdown at >=5 hits still works cleanly (no infinite!)
	player.reset_for_match(Vector3(-0.7, 0.05, 0.0), Vector3.RIGHT)
	enemy.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	enemy.reset_for_match(Vector3(0.7, 0.05, 0.0), Vector3.LEFT)
	enemy.max_hp = 300.0
	enemy.hp = 300.0
	await _step(4)
	for _h in 5:
		enemy.receive_hit(player, 2.0, Vector3.RIGHT, 1.0, 0.0, 0.5, Color.WHITE)
	enemy.receive_hit(player, 2.0, Vector3.RIGHT, 1.0, 0.0, 0.5, Color.WHITE)
	var ips_kd_ok := enemy._victim_ips_kd_forced

	_assert(
		late_no_jf and jf1_ok and dash_cancel_ok and dc_empowered and dash_cap_ok and jc_ready and jump_cancel_ok,
		"just_frame_dash_cancel_cap1_and_jump_cancel",
		"late=%s jf1=%s dc=%s dce=%s cap=%s jcr=%s jc=%s" % [str(late_no_jf), str(jf1_ok), str(dash_cancel_ok), str(dc_empowered), str(dash_cap_ok), str(jc_ready), str(jump_cancel_ok)]
	)
	_assert(
		dmg_gap >= 4.0 and telemetry_ok and reset_telem_ok and ips_kd_ok,
		"skilled_combo_ceiling_plus_4_to_7_dmg_telemetry_and_ips",
		"beg=%.2f adv=%.2f gap=%.2f telem=%s rst=%s ips=%s" % [beg_dmg, adv_dmg, dmg_gap, str(telemetry_ok), str(reset_telem_ok), str(ips_kd_ok)]
	)

	main.queue_free()
	await _step(2)
	print("=== WAVE 10A COMBAT DEPTH VERIFY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
