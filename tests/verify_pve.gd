extends SceneTree

# Headless verification suite for EMPED PveManager & PVE core logic.
# Run with: godot --headless --path <emped> -s tests/verify_pve.gd

const PveMgrScript := preload("res://scripts/pve_manager.gd")
const StyleDataScript := preload("res://scripts/character_style_data.gd")
const ArenaScript := preload("res://scripts/arena_builder.gd")

var _passed: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		var msg := "[FAIL] %s%s" % [label, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)


func _run_all() -> void:
	var pve = PveMgrScript.new()
	pve.set_seed(424242)

	# ------------------------------------------------------------------
	# 1. Story Challenge Chapters (4 Chapters x 4 Waves + CharacterStyleData integrity)
	# ------------------------------------------------------------------
	var chapters: Array = pve.get_all_chapters()
	_assert(chapters.size() == 4, "story_chapters_count_is_4", "got=%d" % chapters.size())

	var expected_ids := ["ch1_pirate_raid", "ch2_kaido_descent", "ch3_akatsuki_susanoo", "ch4_lol_rift"]
	var all_style_refs_ok := true
	var style_ref_detail := ""
	var all_boss_waves_ok := true

	for idx in expected_ids.size():
		var cid: String = expected_ids[idx]
		var ch: Dictionary = pve.get_chapter(cid)
		var waves: Array = ch.get("waves", [])
		if ch.is_empty() or waves.size() != 4:
			all_boss_waves_ok = false
			style_ref_detail += "[missing/waves!=4:%s] " % cid
			continue
		for w in waves:
			var wd: Dictionary = w
			for e in wd.get("enemies", []):
				var ed: Dictionary = e
				var st_cfg: Dictionary = StyleDataScript.get_style_config(ed["style_id"])
				var ac_cfg: Dictionary = StyleDataScript.get_accessory_config(ed["accessory_id"])
				if st_cfg.is_empty() or ac_cfg.is_empty():
					all_style_refs_ok = false
					style_ref_detail += "[bad_ref:%s/%s] " % [str(ed.get("name", "")), cid]
		var final_wave: Dictionary = waves[3]
		var bcfg: Dictionary = final_wave.get("boss_config", {})
		if bcfg.is_empty() or (bcfg.get("telegraphs", []) as Array).is_empty():
			all_boss_waves_ok = false
			style_ref_detail += "[missing_boss:%s] " % cid

	_assert(all_style_refs_ok and all_boss_waves_ok, "story_chapters_waves_and_style_refs_valid", style_ref_detail)

	# Story flow wave 1 -> 4 + 4P co-op scaling
	var ch1_w1: Dictionary = pve.start_story_chapter("ch1_pirate_raid", 1)
	_assert(pve.current_wave == 1 and (ch1_w1.get("enemies", []) as Array).size() == 2, "story_start_wave_1")
	pve.advance_story_wave()
	pve.advance_story_wave()
	var ch1_w4: Dictionary = pve.advance_story_wave()
	var w4_boss_state: Dictionary = pve.get_boss_state()
	_assert(pve.current_wave == 4 and int(w4_boss_state["state"]) == PveMgrScript.BossState.PHASE_1 and float(w4_boss_state["max_hp"]) == 155.0 and float(w4_boss_state["boss_scale"]) >= 2.0, "story_wave4_auto_inits_giant_boss", "state=%s hp=%.1f scale=%.2f" % [str(w4_boss_state["state_name"]), float(w4_boss_state["max_hp"]), float(w4_boss_state["boss_scale"])])

	var raid_4p: Dictionary = pve.start_boss_raid("raid_ch2_kaido_descent", 4)
	var raid_4p_boss: Dictionary = pve.get_boss_state()
	_assert(not raid_4p.is_empty() and float(raid_4p_boss["max_hp"]) > 750.0 and float(raid_4p_boss["max_stagger"]) > 180.0 and float(raid_4p_boss["boss_scale"]) >= 2.35, "boss_raid_4p_coop_scaling", "hp=%.1f stag=%.1f scale=%.2f" % [float(raid_4p_boss["max_hp"]), float(raid_4p_boss["max_stagger"]), float(raid_4p_boss["boss_scale"])])

	# ------------------------------------------------------------------
	# 2. Endless Tower Dynamic Floor Generator (Floors 1..20 scaling & types)
	# ------------------------------------------------------------------
	pve.start_endless_run(1, 1)
	var prev_hp_scale := 0.0
	var prev_atk_scale := 0.0
	var prev_react_scale := 0.0
	var scaling_ok := true
	var types_ok := true
	var endless_refs_ok := true
	var endless_detail := ""

	for f in range(1, 21):
		var fd: Dictionary = pve.build_endless_floor(f)
		var hs := float(fd["hp_scale"])
		var aks := float(fd["atk_scale"])
		var rs := float(fd["reaction_scale"])
		if hs <= prev_hp_scale or aks <= prev_atk_scale or rs < prev_react_scale:
			scaling_ok = false
			endless_detail += "[scale_fail@F%d] " % f
		prev_hp_scale = hs
		prev_atk_scale = aks
		prev_react_scale = rs

		var ftype := str(fd["floor_type"])
		var exp_type := "boss" if (f % 5 == 0) else ("elite" if (f % 3 == 0) else "normal")
		if ftype != exp_type:
			types_ok = false
			endless_detail += "[type_fail@F%d:%s!=%s] " % [f, ftype, exp_type]
		if ftype == "boss" and (fd.get("boss_config", {}) as Dictionary).is_empty():
			types_ok = false
			endless_detail += "[boss_cfg_missing@F%d] " % f

		for e in fd.get("enemies", []):
			var ed: Dictionary = e
			if StyleDataScript.get_style_config(ed["style_id"]).is_empty() or StyleDataScript.get_accessory_config(ed["accessory_id"]).is_empty():
				endless_refs_ok = false
				endless_detail += "[bad_ref@F%d] " % f

	# Advance to floor 5 boss floor and verify boss auto-initialization
	pve.start_endless_run(4, 1)
	var f5: Dictionary = pve.advance_endless_floor()
	var f5_boss: Dictionary = pve.get_boss_state()
	_assert(
		scaling_ok and types_ok and endless_refs_ok and str(f5["floor_type"]) == "boss" and int(f5_boss["state"]) == PveMgrScript.BossState.PHASE_1,
		"endless_tower_floors_1_to_20_scaling_and_boss",
		endless_detail
	)

	# ------------------------------------------------------------------
	# 3. 18 Roguelite Buff Cards, 3-Choice Deduplication & Aggregated Modifiers
	# ------------------------------------------------------------------
	pve.reset_run()
	var pool: Array = pve.get_all_buffs()
	var pool_ids := {}
	for b in pool:
		pool_ids[str((b as Dictionary)["id"])] = true
	_assert(pool.size() == 18 and pool_ids.size() == 18, "buff_pool_has_18_unique_cards", "size=%d uniq=%d" % [pool.size(), pool_ids.size()])

	var no_dups_across_50 := true
	for _i in 50:
		var choices: Array = pve.roll_buff_choices(3)
		if choices.size() != 3:
			no_dups_across_50 = false
			break
		var c0 := str((choices[0] as Dictionary)["id"])
		var c1 := str((choices[1] as Dictionary)["id"])
		var c2 := str((choices[2] as Dictionary)["id"])
		if c0 == c1 or c1 == c2 or c0 == c2:
			no_dups_across_50 = false
			break
	_assert(no_dups_across_50, "roll_buff_choices_3_no_duplicates_50_trials")

	# Stack & aggregate core modifiers
	pve.apply_buff("berserker_blood")
	pve.apply_buff("berserker_blood")
	pve.apply_buff("infinite_chakra")
	pve.apply_buff("hyper_awakening")
	pve.apply_buff("vampiric_fists")
	pve.apply_buff("combo_critical")
	pve.apply_buff("bungee_knockback")
	pve.apply_buff("aegis_shield")
	pve.apply_buff("aegis_shield")
	pve.apply_buff("tactical_haste")
	pve.apply_buff("stagger_breaker")

	var mods: Dictionary = pve.get_aggregated_modifiers()
	var mods_ok := (
		is_equal_approx(float(mods["atk_mult"]), 1.56)
		and is_equal_approx(float(mods["mp_regen_mult"]), 2.0)
		and is_equal_approx(float(mods["awakening_duration_bonus"]), 6.0)
		and is_equal_approx(float(mods["lifesteal_pct"]), 0.14)
		and is_equal_approx(float(mods["crit_chance"]), 0.22)
		and is_equal_approx(float(mods["crit_damage_mult"]), 1.85)
		and is_equal_approx(float(mods["knockback_mult"]), 1.28)
		and is_equal_approx(float(mods["wave_shield"]), 70.0)
		and is_equal_approx(float(mods["cooldown_reduction"]), 0.18)
		and is_equal_approx(float(mods["mp_cost_mult"]), 0.85)
		and is_equal_approx(float(mods["stagger_damage_mult"]), 1.40)
		and int(mods["buff_count"]) == 11
	)
	_assert(mods_ok, "roguelite_buff_aggregated_modifiers_exact", "mods=%s" % str(mods))

	var hit_calc: Dictionary = pve.compute_player_hit_damage(100.0, 1.0, false, false, false, 6, true)
	# 100 * 1.56 (ATK) * 1.85 (CRIT) = 288.6, lifesteal 14% = 40.4
	_assert(is_equal_approx(float(hit_calc["damage"]), 288.6) and is_equal_approx(float(hit_calc["lifesteal_heal"]), 40.4), "compute_player_hit_damage_crit_and_lifesteal", str(hit_calc))

	# Verify max_stacks cap excludes maxed buff from future rolls
	var max_res: Dictionary = pve.apply_buff("infinite_chakra") # stack 2 of 2
	var over_res: Dictionary = pve.apply_buff("infinite_chakra") # should reject
	var never_rolled_maxed := true
	for _j in 30:
		for c in pve.roll_buff_choices(3):
			if str((c as Dictionary)["id"]) == "infinite_chakra":
				never_rolled_maxed = false
	_assert(bool(max_res["ok"]) and (not bool(over_res["ok"])) and never_rolled_maxed, "buff_max_stack_cap_and_roll_exclusion")

	# ------------------------------------------------------------------
	# 4. Boss Stagger (Groggy), Telegraph Interrupt & HP 50% Phase 2 Awakening
	# ------------------------------------------------------------------
	pve.reset_run()
	pve.start_story_chapter("ch2_kaido_descent", 1)
	pve.advance_story_wave()
	pve.advance_story_wave()
	pve.advance_story_wave() # Wave 4 -> Giant Boss Kaido (max_hp=205, max_stagger=68, stagger_dmg_mult=1.70, boss_scale=2.50)

	var tel1: Dictionary = pve.spawn_boss_telegraph(Vector3(7.0, 0.0, 0.0), Vector3.ZERO, 0)
	var tick_mid: Dictionary = pve.tick_boss(0.5)
	var tel_progress_ok := not tel1.is_empty() and float((tick_mid["boss_state"]["telegraphs"][0] as Dictionary)["progress"]) > 0.25

	# Interrupt active telegraph with heavy stagger hits: 68 / (1.35 * 1.15) ~= 43.8 -> 50 stagger triggers STAGGERED immediately!
	var hit_stag: Dictionary = pve.apply_boss_hit(20.0, 50.0, true)
	var st_staggered: Dictionary = pve.get_boss_state()
	var staggered_ok := (
		bool(hit_stag["stagger_triggered"])
		and int(st_staggered["state"]) == PveMgrScript.BossState.STAGGERED
		and (st_staggered["telegraphs"] as Array).is_empty()
	)

	# Burst damage during Staggered gets 1.70x multiplier (10 * 1.70 = 17.0)
	var hit_burst: Dictionary = pve.apply_boss_hit(10.0, 0.0, false)
	var burst_ok := is_equal_approx(float(hit_burst["applied_damage"]), 17.0)

	# Recover from stagger -> returns to PHASE_1 and bumps max_stagger
	var tick_rec: Dictionary = pve.tick_boss(5.0)
	var st_rec: Dictionary = tick_rec["boss_state"]
	var rec_ok := bool(tick_rec["recovered_stagger"]) and int(st_rec["state"]) == PveMgrScript.BossState.PHASE_1 and float(st_rec["max_stagger"]) > 68.0

	# Drop HP <= 50% (currently 205 - 20 - 17 = 168; hitting 75 drops to 93 <= 102.5) -> PHASE_TRANSITION
	var hit_p2: Dictionary = pve.apply_boss_hit(75.0, 10.0, true)
	var st_trans: Dictionary = pve.get_boss_state()
	var hit_invuln: Dictionary = pve.apply_boss_hit(50.0, 50.0, true)
	var tick_p2: Dictionary = pve.tick_boss(1.5)
	var st_p2: Dictionary = tick_p2["boss_state"]

	# Spawn Phase 2 exclusive telegraph (index 2: drake_flaming_dragon) and detonate it
	var tel_p2: Dictionary = pve.spawn_boss_telegraph(Vector3.ZERO, Vector3.ZERO, 2)
	var tick_det: Dictionary = pve.tick_boss(2.0)
	var detonated_list: Array = tick_det["detonated_telegraphs"]

	var phase2_ok := (
		bool(hit_p2["phase_changed"])
		and int(st_trans["state"]) == PveMgrScript.BossState.PHASE_TRANSITION
		and bool(hit_invuln["invulnerable"])
		and float(hit_invuln["applied_damage"]) == 0.0
		and bool(tick_p2["finished_transition"])
		and int(st_p2["state"]) == PveMgrScript.BossState.PHASE_2
		and str(st_p2["awakening_form"]) == "drake_dragon"
		and float(st_p2["effective_boss_scale"]) > float(st_rec["effective_boss_scale"])
		and float(st_p2["effective_boss_scale"]) <= 2.75
		and str(tel_p2.get("id", "")) == "drake_flaming_dragon"
		and detonated_list.size() == 1
	)

	# Defeat boss
	var hit_kill: Dictionary = pve.apply_boss_hit(200.0, 0.0, true)
	var st_dead: Dictionary = pve.get_boss_state()
	_assert(
		tel_progress_ok and staggered_ok and burst_ok and rec_ok and phase2_ok and bool(hit_kill["defeated"]) and int(st_dead["state"]) == PveMgrScript.BossState.DEFEATED,
		"boss_stagger_telegraph_and_phase2_state_machine",
		"tel=%s stag=%s burst=%s rec=%s p2=%s dead=%s" % [str(tel_progress_ok), str(staggered_ok), str(burst_ok), str(rec_ok), str(phase2_ok), str(hit_kill.get("defeated", false))]
	)

	# ------------------------------------------------------------------
	# 4B. Giant Boss Scale Contract (>=2.0) & 4-Pattern Raid Rotation
	# ------------------------------------------------------------------
	var all_scales_ok := true
	var scale_detail := ""
	for cid in expected_ids:
		var ch_d: Dictionary = pve.get_chapter(cid)
		var b_d: Dictionary = (ch_d["waves"][3] as Dictionary).get("boss_config", {})
		var bs := float(b_d.get("boss_scale", 1.0))
		var bhp := float(b_d.get("max_hp", 0.0))
		if bs < 2.0 or bhp < 140.0 or bhp > 210.0:
			all_scales_ok = false
			scale_detail += "[ch:%s scale=%.2f hp=%.1f] " % [cid, bs, bhp]
	for r_preset in pve.get_boss_raid_presets():
		var rb: Dictionary = (r_preset as Dictionary).get("boss_config", {})
		var rbs := float(rb.get("boss_scale", 1.0))
		var rbhp := float(rb.get("max_hp", 0.0))
		if rbs < 2.0 or rbhp < 200.0 or rbhp > 280.0:
			all_scales_ok = false
			scale_detail += "[raid:%s scale=%.2f hp=%.1f] " % [str(r_preset.get("id", "")), rbs, rbhp]
	_assert(all_scales_ok, "giant_boss_scale_ge_2_and_2a_balanced_hp_bands", scale_detail)

	pve.reset_run()
	pve.start_boss_raid("raid_ch2_kaido_descent", 1)
	var pat_seen: Array[String] = []
	var pat_shapes_ok := true
	var pat_dmg_ok := true
	for _pi in 4:
		var pat_res: Dictionary = pve.start_boss_raid_pattern(Vector3(5.4, 0.0, 0.0), Vector3(-5.2, 0.0, 0.0), -1, 23.0, 17.5)
		var pname := str(pat_res.get("pattern", ""))
		pat_seen.append(pname)
		var t_arr: Array = pat_res.get("telegraphs", [])
		if t_arr.is_empty():
			pat_shapes_ok = false
		else:
			var t0: Dictionary = t_arr[0]
			var tdmg := float(t0.get("damage", 0.0))
			if tdmg < 10.0 or tdmg > 20.0:
				pat_dmg_ok = false
			if pname == "COLOSSAL_CLEAVE" and str(t0.get("shape", "")) != "cone":
				pat_shapes_ok = false
			elif pname == "LEAP_SLAM" and (not bool(pat_res.get("leap", false)) or str(t0.get("shape", "")) != "circle"):
				pat_shapes_ok = false
			elif pname == "TRIPLE_BARRAGE":
				var tr1: Dictionary = pve.tick_boss(0.46, Vector3(-3.0, 0.0, 2.0))
				var tr2: Dictionary = pve.tick_boss(0.46, Vector3(1.5, 0.0, -3.5))
				var sp1: Array = tr1.get("spawned_telegraphs", [])
				var sp2: Array = tr2.get("spawned_telegraphs", [])
				if sp1.size() != 1 or sp2.size() != 1:
					pat_shapes_ok = false
			elif pname == "CATACLYSM_SAFEZONE" and (str(t0.get("shape", "")) != "ring" or float(pat_res.get("safezone_radius", 0.0)) < 3.5):
				pat_shapes_ok = false
		pve.tick_boss(3.0)
	var expected_pat_order := ["COLOSSAL_CLEAVE", "LEAP_SLAM", "TRIPLE_BARRAGE", "CATACLYSM_SAFEZONE"]
	_assert(
		pat_seen == expected_pat_order and pat_shapes_ok and pat_dmg_ok,
		"raid_boss_4_pattern_rotation_barrage_and_safezone",
		"seen=%s shapes=%s dmg=%s" % [str(pat_seen), str(pat_shapes_ok), str(pat_dmg_ok)]
	)

	# Verify interrupting mid-TRIPLE_BARRAGE cancels queued pending shots cleanly
	pve.start_boss_raid_pattern(Vector3(5.4, 0.0, 0.0), Vector3(-4.0, 0.0, 0.0), PveMgrScript.BossPattern.TRIPLE_BARRAGE, 23.0, 17.5)
	var pre_int_st: Dictionary = pve.get_boss_state()
	var brk_barrage: Dictionary = pve.apply_boss_hit(10.0, 200.0, true)
	var post_int_st: Dictionary = pve.get_boss_state()
	_assert(
		int(pre_int_st["pending_telegraph_count"]) == 2 and bool(brk_barrage["telegraph_interrupted"]) and int(post_int_st["pending_telegraph_count"]) == 0,
		"stagger_interrupt_cancels_pending_triple_barrage"
	)

	# ------------------------------------------------------------------
	# 5. Run Rank Evaluator (S / A / B / C) & Time Attack / Finish Run
	# ------------------------------------------------------------------
	var r_s: Dictionary = pve.evaluate_run_rank(65.0, 10.0, 22, 8)
	var r_a: Dictionary = pve.evaluate_run_rank(110.0, 70.0, 12, 6)
	var r_b: Dictionary = pve.evaluate_run_rank(155.0, 150.0, 7, 5)
	var r_c: Dictionary = pve.evaluate_run_rank(260.0, 280.0, 2, 2)

	var ranks_ok := (
		str(r_s["rank"]) == "S" and is_equal_approx(float(r_s["reward_mult"]), 2.0)
		and str(r_a["rank"]) == "A" and is_equal_approx(float(r_a["reward_mult"]), 1.5)
		and str(r_b["rank"]) == "B" and is_equal_approx(float(r_b["reward_mult"]), 1.15)
		and str(r_c["rank"]) == "C" and is_equal_approx(float(r_c["reward_mult"]), 1.0)
	)
	_assert(
		ranks_ok,
		"evaluate_run_rank_S_A_B_C_and_multipliers",
		"S=%s(%d) A=%s(%d) B=%s(%d) C=%s(%d)" % [r_s["rank"], r_s["score"], r_a["rank"], r_a["score"], r_b["rank"], r_b["score"], r_c["rank"], r_c["score"]]
	)

	pve.start_time_attack("ch1_pirate_raid", 1)
	pve.record_combat_metrics(78.0, 12.0, 20, 8)
	var ta_res: Dictionary = pve.finish_run(true)
	_assert(
		bool(ta_res["cleared"]) and str(ta_res["rank_result"]["rank"]) == "S" and not pve.run_active,
		"time_attack_and_finish_run_summary",
		str(ta_res.get("rank_result", {}))
	)

	# ------------------------------------------------------------------
	# 6. Arena Spawn Safety, Full 18-Buff Exhaustion, Stagger Decay & Signals
	# ------------------------------------------------------------------
	var spawn_safe_ok := true
	var spawn_detail := ""
	var prev_stage: int = ArenaScript.current_stage
	for ch in pve.get_all_chapters():
		for w in (ch as Dictionary).get("waves", []):
			var wd: Dictionary = w
			ArenaScript.current_stage = ArenaScript.StageId.ROOFTOP_RING if str(wd.get("stage", "")) == "ROOFTOP_RING" else ArenaScript.StageId.SKY_ARENA
			for e in wd.get("enemies", []):
				var pos: Vector3 = (e as Dictionary)["spawn_pos"]
				if ArenaScript.is_position_near_open_edge(pos, 1.5):
					spawn_safe_ok = false
					spawn_detail += "[ch_edge:%s@%s] " % [str((e as Dictionary)["name"]), str(pos)]
	for f in range(1, 21):
		var fd: Dictionary = pve.build_endless_floor(f)
		ArenaScript.current_stage = ArenaScript.StageId.ROOFTOP_RING if str(fd.get("stage", "")) == "ROOFTOP_RING" else ArenaScript.StageId.SKY_ARENA
		for e in fd.get("enemies", []):
			var pos: Vector3 = (e as Dictionary)["spawn_pos"]
			if ArenaScript.is_position_near_open_edge(pos, 1.5):
				spawn_safe_ok = false
				spawn_detail += "[f%d_edge:%s@%s] " % [f, str((e as Dictionary)["name"]), str(pos)]
	ArenaScript.current_stage = prev_stage as ArenaScript.StageId
	_assert(spawn_safe_ok, "all_pve_spawns_safe_inside_arena_bounds", spawn_detail)

	# Exhaust nearly all buff stacks and verify <3 remaining returns gracefully without duplicates
	pve.reset_run()
	var applied_all_18 := true
	for b in pve.get_all_buffs():
		var bid := str((b as Dictionary)["id"])
		var m_stacks := int((b as Dictionary)["max_stacks"])
		for _s in m_stacks:
			var res: Dictionary = pve.apply_buff(bid)
			if not bool(res["ok"]):
				applied_all_18 = false
	var empty_roll: Array = pve.roll_buff_choices(3)
	_assert(applied_all_18 and empty_roll.is_empty(), "all_18_buffs_stackable_to_max_and_exhaust_cleanly")

	# Verify all 12 signals fire (10 core + telegraph_interrupted + enrage_completed) + enrage ratio + counter break + summary fields
	var sig_counts := {
		"run_started": 0,
		"wave_changed": 0,
		"buff_applied": 0,
		"boss_phase_changed": 0,
		"boss_staggered": 0,
		"boss_stagger_recovered": 0,
		"boss_telegraph_started": 0,
		"boss_telegraph_detonated": 0,
		"boss_telegraph_interrupted": 0,
		"boss_enrage_completed": 0,
		"boss_defeated": 0,
		"run_completed": 0,
	}
	var spve = PveMgrScript.new()
	spve.run_started.connect(func(_m, _id): sig_counts["run_started"] += 1)
	spve.wave_changed.connect(func(_w, _d): sig_counts["wave_changed"] += 1)
	spve.buff_applied.connect(func(_bid, _st, _mods): sig_counts["buff_applied"] += 1)
	spve.boss_phase_changed.connect(func(_ph, _fm, _tt): sig_counts["boss_phase_changed"] += 1)
	spve.boss_staggered.connect(func(_dur, _mult): sig_counts["boss_staggered"] += 1)
	spve.boss_stagger_recovered.connect(func(_ns): sig_counts["boss_stagger_recovered"] += 1)
	spve.boss_telegraph_started.connect(func(_t): sig_counts["boss_telegraph_started"] += 1)
	spve.boss_telegraph_detonated.connect(func(_t): sig_counts["boss_telegraph_detonated"] += 1)
	spve.boss_telegraph_interrupted.connect(func(_arr): sig_counts["boss_telegraph_interrupted"] += 1)
	spve.boss_enrage_completed.connect(func(_fm, _tt): sig_counts["boss_enrage_completed"] += 1)
	spve.boss_defeated.connect(func(_bid): sig_counts["boss_defeated"] += 1)
	spve.run_completed.connect(func(_res): sig_counts["run_completed"] += 1)

	spve.start_boss_raid("raid_ch3_akatsuki_susanoo", 2)
	spve.apply_buff("stagger_breaker")
	spve.apply_boss_hit(15.0, 50.0, false)
	var stag_before_decay: float = float(spve.get_boss_state()["stagger"])
	spve.tick_boss(5.5) # 4.0s delay + 1.5s decay
	var stag_after_decay: float = float(spve.get_boss_state()["stagger"])
	spve.spawn_boss_telegraph(Vector3.ZERO, Vector3.LEFT, 0)
	spve.tick_boss(2.0) # detonates telegraph
	spve.apply_boss_hit(10.0, 150.0, true) # triggers stagger
	spve.tick_boss(5.0) # recovers stagger
	# Test telegraph counter hit & counter break interrupt
	spve.spawn_boss_telegraph(Vector3.ZERO, Vector3.LEFT, 0)
	var hit_cnt_chip: Dictionary = spve.apply_boss_hit(5.0, 15.0, true)
	var hit_cnt_brk: Dictionary = spve.apply_boss_hit(10.0, 200.0, true)
	spve.tick_boss(5.0) # recovers stagger
	# Drop <=50% -> Phase 2 Enrage Windup Telegraph
	spve.apply_boss_hit(220.0, 0.0, true)
	var st_enr_start: Dictionary = spve.get_boss_state()
	spve.tick_boss(0.7)
	var st_enr_mid: Dictionary = spve.get_boss_state()
	spve.tick_boss(1.3) # completes transition -> PHASE_2
	var st_enr_end: Dictionary = spve.get_boss_state()
	spve.apply_boss_hit(999.0, 0.0, true) # defeats boss
	var st_dead_chk: Dictionary = spve.get_boss_state()
	var fail_res: Dictionary = spve.finish_run(false, 95.0)

	var all_sigs_fired := true
	for k in sig_counts.keys():
		if int(sig_counts[k]) < 1:
			all_sigs_fired = false
	_assert(
		all_sigs_fired and stag_after_decay < stag_before_decay and not bool(fail_res["cleared"]) and is_equal_approx(float(fail_res["rank_result"]["reward_mult"]), 0.50),
		"signals_stagger_decay_and_failed_run_handling",
		"sigs=%s decay=%.1f->%.1f" % [str(sig_counts), stag_before_decay, stag_after_decay]
	)

	var enrage_prog_ok := (
		bool(st_enr_start["is_enrage_telegraph"])
		and is_equal_approx(float(st_enr_start["enrage_telegraph_ratio"]), 0.0)
		and bool(st_enr_mid["is_enrage_telegraph"])
		and float(st_enr_mid["enrage_telegraph_ratio"]) > 0.35
		and float(st_enr_mid["enrage_telegraph_ratio"]) < 0.70
		and not bool(st_enr_end["is_enrage_telegraph"])
		and is_equal_approx(float(st_enr_end["enrage_telegraph_ratio"]), 1.0)
		and int(st_enr_end["state"]) == PveMgrScript.BossState.PHASE_2
	)
	_assert(
		enrage_prog_ok,
		"boss_enrage_telegraph_ratio_progression",
		"start=%.2f mid=%.2f end=%.2f" % [float(st_enr_start["enrage_telegraph_ratio"]), float(st_enr_mid["enrage_telegraph_ratio"]), float(st_enr_end["enrage_telegraph_ratio"])]
	)

	var counter_brk_ok := (
		bool(hit_cnt_chip["telegraph_counter_hit"])
		and not bool(hit_cnt_chip["telegraph_interrupted"])
		and bool(hit_cnt_brk["telegraph_interrupted"])
		and int(st_dead_chk["telegraph_interrupt_count"]) == 1
		and int(st_dead_chk["boss_stagger_count"]) == 2
		and bool(st_dead_chk["boss_defeated"])
		and spve.is_boss_defeated()
	)
	_assert(
		counter_brk_ok,
		"boss_telegraph_counter_break_and_boss_defeated_fields",
		"chip=%s brk=%s cnt=%d stag=%d dead=%s" % [str(hit_cnt_chip.get("telegraph_counter_hit", false)), str(hit_cnt_brk.get("telegraph_interrupted", false)), int(st_dead_chk["telegraph_interrupt_count"]), int(st_dead_chk["boss_stagger_count"]), str(st_dead_chk["boss_defeated"])]
	)

	var buffs_arr: Array = fail_res.get("active_buffs", [])
	var bd: Dictionary = (fail_res["rank_result"] as Dictionary).get("breakdown", {})
	var bd_inp: Dictionary = (fail_res["rank_result"] as Dictionary).get("inputs", {})
	var summary_fields_ok := (
		buffs_arr.size() == 1
		and buffs_arr[0] is Dictionary
		and str((buffs_arr[0] as Dictionary).get("id", "")) == "stagger_breaker"
		and int(fail_res["telegraph_interrupt_count"]) == 1
		and int(fail_res["boss_stagger_count"]) == 2
		and bool(fail_res["boss_defeated"])
		and bd.has("technique_score") and int(bd["technique_score"]) > 0
		and int(bd_inp["telegraph_interrupt_count"]) == 1
		and int(bd_inp["boss_stagger_count"]) == 2
		and bool(bd_inp["boss_defeated"])
	)
	_assert(
		summary_fields_ok,
		"pve_run_summary_breakdown_and_active_buff_dicts",
		"buffs=%s bd=%s inp=%s" % [str(buffs_arr), str(bd), str(bd_inp)]
	)

	# ------------------------------------------------------------------
	# 7. Wave 5~6 Boss Counter Rewards (+MP/CDR, 1.35x), 3-Stagger & Phase 2 Metadata
	# ------------------------------------------------------------------
	var wpve = PveMgrScript.new()
	var counter_sig := {"count": 0}
	wpve.boss_counter_reward.connect(func(_info): counter_sig["count"] += 1)
	wpve.start_boss_raid("raid_ch4_lol_rift", 1)

	# Verify chapter difficulty curve (monotonically rising recommended_power & phase2_atk_mult) + Phase 2 metadata
	var prev_power := 0
	var prev_p2_atk := 0.0
	var curve_ok := true
	var meta_ok := true
	for cid in expected_ids:
		var ch_d: Dictionary = wpve.get_chapter(cid)
		var rp := int(ch_d.get("recommended_power", 0))
		var bcfg_d: Dictionary = (ch_d["waves"][3] as Dictionary).get("boss_config", {})
		var p2_atk := float(bcfg_d.get("phase2_atk_mult", 1.0))
		if rp <= prev_power or p2_atk <= prev_p2_atk:
			curve_ok = false
		prev_power = rp
		prev_p2_atk = p2_atk
		if str(bcfg_d.get("phase2_callout", "")).strip_edges() == "" or str(bcfg_d.get("archetype_tip", "")).strip_edges() == "" or float(bcfg_d.get("counter_bonus_mp", 0.0)) <= 0.0 or not is_equal_approx(float(bcfg_d.get("stagger_reward_mult", 0.0)), 1.35):
			meta_ok = false
	_assert(curve_ok and meta_ok, "wave5_chapter_difficulty_curve_and_boss_metadata")

	# Telegraph counter chip (1.35x damage/reward + MP/CDR) & full Counter Break (+32 MP, >=2.5s CDR)
	wpve.start_boss_raid_pattern(Vector3(5.4, 0.0, 0.0), Vector3(-4.0, 0.0, 0.0), PveMgrScript.BossPattern.COLOSSAL_CLEAVE, 19.0, 15.0)
	var cnt_chip: Dictionary = wpve.apply_boss_hit(10.0, 15.0, true)
	var cnt_chip_ok := (
		bool(cnt_chip["telegraph_counter_hit"])
		and is_equal_approx(float(cnt_chip["applied_damage"]), 13.5)
		and is_equal_approx(float(cnt_chip["stagger_reward_mult"]), 1.35)
		and is_equal_approx(float(cnt_chip["counter_bonus_mp"]), 12.0)
		and float(cnt_chip["counter_cooldown_reduction_sec"]) > 0.0
	)
	var cnt_brk: Dictionary = wpve.apply_boss_hit(10.0, 120.0, true)
	var cnt_brk_ok := (
		bool(cnt_brk["telegraph_interrupted"])
		and bool(cnt_brk["stagger_triggered"])
		and is_equal_approx(float(cnt_brk["stagger_reward_mult"]), 1.35)
		and is_equal_approx(float(cnt_brk["counter_bonus_mp"]), 32.0)
		and float(cnt_brk["counter_cooldown_reduction_sec"]) >= 2.5
		and int(counter_sig["count"]) >= 2
	)
	_assert(cnt_chip_ok and cnt_brk_ok, "wave5_telegraph_counter_reward_135x_mp_and_cdr", "chip=%s brk=%s sig=%d" % [str(cnt_chip), str(cnt_brk), int(counter_sig["count"])])

	# Recover stagger, reach 2nd & 3rd staggers (triple stagger resonance) + Phase 2 metadata check
	wpve.tick_boss(5.0)
	wpve.apply_boss_hit(5.0, 160.0, true) # 2nd stagger
	wpve.tick_boss(5.0)
	var stag3_hit: Dictionary = wpve.apply_boss_hit(5.0, 180.0, true) # 3rd stagger -> triple stagger!
	var triple_ok := (
		int(stag3_hit["consecutive_stagger_count"]) == 3
		and bool(stag3_hit["triple_stagger_triggered"])
		and bool(stag3_hit["triple_stagger_achieved"])
		and float(stag3_hit["counter_bonus_mp"]) >= 30.0
	)
	wpve.tick_boss(5.0)
	var p2_hit: Dictionary = wpve.apply_boss_hit(120.0, 0.0, true) # drop <= 50% -> Phase 2
	var p2_tick: Dictionary = wpve.tick_boss(1.6)
	var p2_pat: Dictionary = wpve.start_boss_raid_pattern(Vector3(5.4, 0.0, 0.0), Vector3(-4.0, 0.0, 0.0), PveMgrScript.BossPattern.LEAP_SLAM, 19.0, 15.0)
	var p2_meta_ok := (
		bool(p2_hit["phase_changed"])
		and str(p2_hit.get("phase2_callout", "")) != ""
		and str(p2_tick.get("phase2_callout", "")) != ""
		and str(p2_pat.get("phase2_callout", "")) != ""
		and float(p2_pat.get("counter_bonus_mp", 0.0)) >= 30.0
		and str(p2_pat.get("archetype_tip", "")) != ""
		and str(p2_pat.get("pattern_tip", "")) != ""
		and is_equal_approx(float(p2_pat.get("stagger_reward_mult", 0.0)), 1.35)
	)
	wpve.apply_boss_hit(500.0, 0.0, true)
	var w5_sum: Dictionary = wpve.finish_run(true, 55.0)
	var w5_sum_ok := (
		is_equal_approx(float(w5_sum["stagger_reward_mult"]), 1.35)
		and bool(w5_sum["triple_stagger_achieved"])
		and int(w5_sum["consecutive_stagger_count"]) == 3
		and float(w5_sum["counter_mp_recovered_total"]) > 60.0
		and float(w5_sum["counter_cdr_total_sec"]) > 5.0
		and int((w5_sum["rank_result"] as Dictionary)["breakdown"]["triple_stagger_bonus"]) == 20
	)
	_assert(triple_ok and p2_meta_ok and w5_sum_ok, "wave5_triple_stagger_and_phase2_pattern_metadata")

	# Verify archetype raid advice aligns with Wave 5 HP (108 / 100 / 92)
	var adv_close: Dictionary = PveMgrScript.get_archetype_raid_advice(StyleDataScript.AccessoryId.OP_KAIDO)
	var adv_mid: Dictionary = PveMgrScript.get_archetype_raid_advice(StyleDataScript.AccessoryId.CYBER_BLADE)
	var adv_ranged: Dictionary = PveMgrScript.get_archetype_raid_advice(StyleDataScript.AccessoryId.LOL_LUX)
	_assert(
		str(adv_close["archetype"]) == "close" and is_equal_approx(float(adv_close["base_hp"]), 108.0)
		and str(adv_mid["archetype"]) == "mid" and is_equal_approx(float(adv_mid["base_hp"]), 100.0)
		and str(adv_ranged["archetype"]) == "ranged" and is_equal_approx(float(adv_ranged["base_hp"]), 92.0),
		"wave5_archetype_raid_advice_hp_contract"
	)

	# Verify consecutive stagger streak resets cleanly on player KO without wiping total boss_stagger_count
	wpve.reset_boss_consecutive_stagger()
	_assert(wpve.consecutive_stagger_count == 0 and wpve.boss_stagger_count == 3, "reset_consecutive_stagger_preserves_total")

	print("=== PVE VERIFY SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)
