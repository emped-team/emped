extends SceneTree

# Headless verification suite for EMPED Challenge Mode (3 Theme Campaigns, 19-Hero Recycling,
# Giant Boss Whitebeard/Kaido/Itachi <= 2.75x, Anti-BS 0-Violations, Softlock-Free 18-Stage Clear,
# and ?lab=1 Prototype IP Exposure Gate).
# Run with: godot --headless --rendering-method gl_compatibility --path <emped> -s tests/verify_challenge_mode.gd

const PveMgrScript := preload("res://scripts/pve_manager.gd")
const StyleDataScript := preload("res://scripts/character_style_data.gd")
const ArenaScript := preload("res://scripts/arena_builder.gd")
const ChallengeData := preload("res://scripts/challenge/challenge_campaign_data.gd")
const ChallengeBossPats := preload("res://scripts/challenge/challenge_boss_patterns.gd")
const ChallengeSanitizer := preload("res://scripts/challenge/challenge_skill_sanitizer.gd")
const LabGate := preload("res://scripts/challenge/challenge_lab_gate.gd")
const HeroColorScriptRef := preload("res://scripts/rig/hero_color_script.gd")
const VfxQualityFlagsRef := preload("res://scripts/vfx_quality_flags.gd")

var _passed: int = 0
var _failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		var msg := "[FAIL] %s%s" % [label, (": " + detail) if detail != "" else ""]
		_failures.append(msg)
		printerr(msg)


func _tick_physics(frames: int) -> void:
	for _i in frames:
		await physics_frame


func _run_all() -> void:
	print("=== VERIFY CHALLENGE MODE START ===")
	LabGate.clear_test_override()

	# ------------------------------------------------------------------
	# 1. 3 Theme Campaigns Data, 5~8 Stages, 1~3 min Pacing, Arena Spawns & All 19 Heroes Recycled
	# ------------------------------------------------------------------
	var campaigns := ChallengeData.get_all_campaigns()
	_assert(campaigns.size() == 3, "three_theme_campaigns_defined", "count=%d" % campaigns.size())

	var expected_cids := ["grand_line", "marineford", "ninja_war"]
	var got_cids := ChallengeData.get_campaign_ids()
	_assert(got_cids == expected_cids, "campaign_ids_match_grandline_marineford_ninjawar", "got=%s" % str(got_cids))

	var stage_counts_ok := true
	var pacing_ok := true
	var refs_ok := true
	var spawns_ok := true
	var bosses_ok := true
	var struct_detail := ""
	var prev_stage := ArenaScript.current_stage

	for c in campaigns:
		var cid := str(c["id"])
		var stages: Array = c.get("stages", [])
		if stages.size() < 5 or stages.size() > 8:
			stage_counts_ok = false
			struct_detail += "[%s:stages=%d] " % [cid, stages.size()]
		for s_idx in stages.size():
			var st: Dictionary = stages[s_idx]
			var par_s := float(st.get("par_time_sec", 0.0))
			if par_s < 60.0 or par_s > 180.0:
				pacing_ok = false
				struct_detail += "[%s:S%d par=%.1f] " % [cid, s_idx + 1, par_s]
			ArenaScript.current_stage = ArenaScript.StageId.ROOFTOP_RING if str(st.get("stage", "")) == "ROOFTOP_RING" else ArenaScript.StageId.SKY_ARENA
			var enemies: Array = st.get("enemies", [])
			if enemies.is_empty():
				refs_ok = false
				struct_detail += "[%s:S%d empty_enemies] " % [cid, s_idx + 1]
			for e_raw in enemies:
				var e: Dictionary = e_raw
				if StyleDataScript.get_style_config(e["style_id"]).is_empty() or StyleDataScript.get_accessory_config(e["accessory_id"]).is_empty():
					refs_ok = false
					struct_detail += "[bad_ref:%s/S%d/%s] " % [cid, s_idx + 1, str(e.get("name", ""))]
				var sp: Vector3 = e["spawn_pos"]
				if ArenaScript.is_position_near_open_edge(sp, 1.5):
					spawns_ok = false
					struct_detail += "[edge_spawn:%s/S%d/%s@%s] " % [cid, s_idx + 1, str(e.get("name", "")), str(sp)]
		var final_st: Dictionary = stages[stages.size() - 1]
		var bcfg: Dictionary = final_st.get("boss_config", {})
		var b_scale := float(bcfg.get("boss_scale", 1.0))
		var p2_scale := b_scale * float(bcfg.get("phase2_scale_mult", 1.0))
		if bcfg.is_empty() or b_scale < 2.0 or b_scale > PveMgrScript.BOSS_SCALE_CAP or p2_scale > PveMgrScript.BOSS_SCALE_CAP + 0.001:
			bosses_ok = false
			struct_detail += "[boss_scale:%s p1=%.2f p2=%.2f] " % [cid, b_scale, p2_scale]
		if not ChallengeBossPats.has_kit(str(bcfg.get("boss_kit_id", ""))):
			bosses_ok = false
			struct_detail += "[boss_kit_missing:%s] " % cid
	ArenaScript.current_stage = prev_stage as ArenaScript.StageId

	_assert(stage_counts_ok and pacing_ok and refs_ok and spawns_ok and bosses_ok, "all_3_campaigns_stages_pacing_refs_spawns_and_giant_boss_caps", struct_detail)

	var recycled_ids := ChallengeData.get_recycled_accessory_ids()
	_assert(recycled_ids.size() == 19, "all_19_roster_accessories_recycled_in_challenge_campaigns", "count=%d ids=%s" % [recycled_ids.size(), str(recycled_ids)])

	# Verify Titan Colossus boss metadata in Iron Fortress Stage 6 & zero op_/nr_ IP character IDs across all campaigns
	var mf_s6 := ChallengeData.get_stage("marineford", 6)
	var titan_cfg: Dictionary = mf_s6.get("boss_config", {})
	var ip_char_id_leaks: Array[String] = []
	for c_ip in campaigns:
		for st_ip in c_ip.get("stages", []):
			var b_ip: Dictionary = st_ip.get("boss_config", {})
			var bcid := str(b_ip.get("challenge_character_id", ""))
			if bcid.begins_with("op_") or bcid.begins_with("nr_") or bcid.find("whitebeard") >= 0:
				ip_char_id_leaks.append("boss:" + bcid)
			for e_ip in st_ip.get("enemies", []):
				var ecid := str((e_ip as Dictionary).get("challenge_character_id", ""))
				if ecid.begins_with("op_") or ecid.begins_with("nr_") or ecid.find("whitebeard") >= 0:
					ip_char_id_leaks.append("enemy:" + ecid)
	var titan_ok := (
		str(titan_cfg.get("id", "")) == "boss_challenge_titan"
		and str(titan_cfg.get("boss_kit_id", "")) == ChallengeBossPats.KIT_TITAN_QUAKE
		and str(titan_cfg.get("challenge_character_id", "")) == "titan_colossus"
		and float(titan_cfg.get("boss_scale", 0.0)) >= 2.35
		and float(titan_cfg.get("boss_scale", 0.0)) * float(titan_cfg.get("phase2_scale_mult", 1.0)) <= PveMgrScript.BOSS_SCALE_CAP
		and ip_char_id_leaks.is_empty()
	)
	_assert(titan_ok, "iron_fortress_stage6_giant_boss_titan_original_contract", "scale=%.2f kit=%s leaks=%s" % [float(titan_cfg.get("boss_scale", 0.0)), str(titan_cfg.get("boss_kit_id", "")), str(ip_char_id_leaks)])

	# ------------------------------------------------------------------
	# 2. Anti-BS ("사기 스킬 0개") Exhaustive Static Audit (19 Heroes x Normal+Awakened + All Boss Kits)
	# ------------------------------------------------------------------
	var kit_violations: Array[String] = []
	var total_audited_moves := 0
	for acc_id in StyleDataScript.get_all_accessory_ids():
		for tier in [{"boss": false, "elite": false}, {"boss": false, "elite": true}, {"boss": true, "elite": true}]:
			var is_b := bool(tier["boss"])
			var is_e := bool(tier["elite"])
			var kit := ChallengeSanitizer.get_sanitized_kit_for_accessory(int(acc_id), is_b, is_e)
			for group_key in ["normal", "awakened"]:
				var grp: Dictionary = kit.get(group_key, {})
				for slot in grp.keys():
					var mv: Dictionary = grp[slot]
					total_audited_moves += 1
					var res := ChallengeSanitizer.audit_move_fairness(mv, is_b, is_e)
					if not bool(res["fair"]):
						for v in res["violations"]:
							kit_violations.append("acc=%d/%s/%s:%s" % [int(acc_id), group_key, str(slot), str(v)])
	_assert(
		total_audited_moves >= 19 * 5 * 3 and kit_violations.is_empty(),
		"zero_bs_skills_across_all_19_heroes_normal_and_awakened",
		"audited=%d violations=%s" % [total_audited_moves, str(kit_violations.slice(0, 5))]
	)

	# Explicitly test sanitizing a synthetic worst-case BS skill (oneshot + 3.5s freeze + homing + full-screen unguardable + 8 projectiles + teleport)
	var synth_bs := {
		"id": "synth_bs_nuke",
		"special_mode": "aim_hiraishin",
		"damage": 99.0,
		"hitstun": 2.4,
		"inflict_freeze": 1.8,
		"breaks_guard": true,
		"radius": 20.0,
		"aoe_radius": 20.0,
		"spawns_projectile": true,
		"proj_count": 8,
		"proj_speed": 55.0,
		"proj_homing": 9.5,
		"hits": 9,
		"windup": 0.02,
		"recovery": 0.05,
		"causes_knockdown": false,
		"hitbox_shape": "aoe",
	}
	var clean_synth := ChallengeSanitizer.sanitize_enemy_move(synth_bs, false, false, "a_x")
	var audit_synth := ChallengeSanitizer.audit_move_fairness(clean_synth, false, false)
	_assert(
		bool(audit_synth["fair"])
		and float(clean_synth["damage"]) <= ChallengeSanitizer.MAX_REGULAR_ENEMY_DAMAGE
		and (float(clean_synth["hitstun"]) + float(clean_synth.get("inflict_freeze", 0.0))) < 2.0
		and not bool(clean_synth["breaks_guard"])
		and float(clean_synth["proj_homing"]) == 0.0
		and int(clean_synth["proj_count"]) <= 2
		and not ChallengeSanitizer.is_forbidden_special_mode(str(clean_synth["special_mode"])),
		"sanitizer_neutralizes_worst_case_bs_move",
		"clean=%s violations=%s" % [str(clean_synth.get("special_mode", "")), str(audit_synth["violations"])]
	)

	# Audit ALL 3 Giant Bosses (Kaido, Whitebeard, Itachi) across Phase 1 & Phase 2 patterns (4 patterns x 2 phases x 3 bosses = 24)
	var boss_pat_violations: Array[String] = []
	var boss_pats_checked := 0
	var pve_audit = PveMgrScript.new()
	for cid in expected_cids:
		pve_audit.start_challenge_campaign(cid, 6, 1)
		for phase_num in [1, 2]:
			if phase_num == 2:
				pve_audit.apply_boss_hit(150.0, 0.0, true)
				pve_audit.tick_boss(2.0)
			var bst := pve_audit.get_boss_state()
			if float(bst["effective_boss_scale"]) > PveMgrScript.BOSS_SCALE_CAP + 0.001:
				boss_pat_violations.append("%s_p%d:scale_over_cap(%.2f)" % [cid, phase_num, float(bst["effective_boss_scale"])])
			for p_idx in 4:
				var pres := pve_audit.start_boss_raid_pattern(Vector3(5.4, 0.0, 0.0), Vector3(-5.0, 0.0, 0.0), p_idx, 23.0, 17.5)
				boss_pats_checked += 1
				if float(pres.get("punish_recovery_sec", 0.0)) < ChallengeSanitizer.BOSS_MIN_PUNISH_RECOVERY_SEC:
					boss_pat_violations.append("%s_p%d_pat%d:punish_too_short" % [cid, phase_num, p_idx])
				for tel in pres.get("telegraphs", []):
					var tres := ChallengeSanitizer.audit_boss_telegraph_fairness(tel as Dictionary, 23.0, 17.5)
					if not bool(tres["fair"]):
						boss_pat_violations.append("%s_p%d_pat%d:%s" % [cid, phase_num, p_idx, str(tres["violations"])])
				# Tick pending delayed telegraphs and audit them too!
				for _step in 6:
					var tick_r := pve_audit.tick_boss(0.45, Vector3(-3.0, 0.0, 2.0))
					for sp_t in tick_r.get("spawned_telegraphs", []):
						var sres := ChallengeSanitizer.audit_boss_telegraph_fairness(sp_t as Dictionary, 23.0, 17.5)
						if not bool(sres["fair"]):
							boss_pat_violations.append("%s_p%d_pat%d_pend:%s" % [cid, phase_num, p_idx, str(sres["violations"])])
				pve_audit.tick_boss(3.0)

	_assert(
		boss_pats_checked == 24 and boss_pat_violations.is_empty(),
		"all_24_giant_boss_patterns_telegraphed_dodgeable_guardable_with_punish_gap",
		"checked=%d violations=%s" % [boss_pats_checked, str(boss_pat_violations.slice(0, 5))]
	)

	# ------------------------------------------------------------------
	# 3. ?lab=1 Gate Pure Parser Tests
	# ------------------------------------------------------------------
	var gate_parser_ok := (
		not LabGate.parse_lab_flag_from_search("")
		and not LabGate.parse_lab_flag_from_search("?room=ABCD")
		and not LabGate.parse_lab_flag_from_search("?lab=0")
		and not LabGate.parse_lab_flag_from_search("?lab=false")
		and LabGate.parse_lab_flag_from_search("?lab=1")
		and LabGate.parse_lab_flag_from_search("?room=ABCD&lab=1")
		and LabGate.parse_lab_flag_from_search("?foo=bar&lab=true#hash")
	)
	_assert(gate_parser_ok, "lab_query_param_parser_exact")

	# ------------------------------------------------------------------
	# 4. Live MainGame Scene Integration: ?lab=1 Gate UI, 3 Campaigns x 6 Stages Clearability,
	#    Whitebeard Giant Boss Runtime & Runtime Anti-BS Enforcement (0 Softlocks!)
	# ------------------------------------------------------------------
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	root.add_child(vp)

	var main: MainGame = load("res://main.tscn").instantiate()
	vp.add_child(main)
	await _tick_physics(6)

	# 4A) ?lab=1 Gate Behavior on Simulated Public Web vs ?lab=1 Web vs PC/Headless
	LabGate.set_test_override(true, "")
	main.hud.show_lobby()
	await process_frame
	var web_default_hidden := (
		not main.is_challenge_lab_unlocked()
		and main.hud._lobby_tab_challenge_btn != null
		and not main.hud._lobby_tab_challenge_btn.visible
		and not main.hud.open_challenge_campaigns()
		and not main.hud._challenge_campaign_overlay.visible
		and not main.start_challenge_campaign("marineford", 1)
	)
	LabGate.set_test_override(true, "?room=A7K2")
	main.hud.refresh_challenge_lab_gate()
	var web_room_only_hidden := not main.is_challenge_lab_unlocked() and not main.hud._lobby_tab_challenge_btn.visible

	LabGate.set_test_override(true, "?room=A7K2&lab=1")
	main.hud.show_lobby()
	await process_frame
	var web_lab1_unlocked := (
		main.is_challenge_lab_unlocked()
		and main.hud._lobby_tab_challenge_btn.visible
		and main.hud.open_challenge_campaigns("marineford")
		and main.hud._challenge_campaign_overlay.visible
	)
	await process_frame
	await process_frame

	# Verify Challenge Campaign Modal layout fits cleanly inside multiple resolutions
	var ui_layout_errs := 0
	for sz in [Vector2i(1152, 864), Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1920, 1080)]:
		vp.size = sz
		await process_frame
		await process_frame
		var screen := Rect2(Vector2(-1, -1), Vector2(sz) + Vector2(2, 2))
		ui_layout_errs += _count_offscreen(main.hud._challenge_campaign_overlay, screen)
	vp.size = Vector2i(1280, 720)
	LabGate.clear_test_override()
	var pc_default_unlocked := main.is_challenge_lab_unlocked()
	main.hud.close_all_modals()
	await process_frame

	_assert(
		web_default_hidden and web_room_only_hidden and web_lab1_unlocked and pc_default_unlocked and ui_layout_errs == 0,
		"lab1_web_gate_hides_on_public_web_and_shows_clean_ui_on_lab1_and_pc",
		"pub_hide=%s room_hide=%s lab1=%s pc=%s layout_errs=%d" % [str(web_default_hidden), str(web_room_only_hidden), str(web_lab1_unlocked), str(pc_default_unlocked), ui_layout_errs]
	)

	# 4B) Playable All 3 Campaigns x 6 Stages = 18 Stages Clearability & Zero Softlocks
	var all_18_stages_ok := true
	var stage_fail_detail := ""
	var total_stages_cleared := 0
	var wb_runtime_ok := false

	for cid in expected_cids:
		var started := main.start_challenge_campaign(cid, 1)
		await _tick_physics(3)
		if not started or not main.pve.run_active or not main.pve.is_challenge_campaign_mode():
			all_18_stages_ok = false
			stage_fail_detail += "[start_fail:%s] " % cid
			continue

		for s_num in range(1, 7):
			if main.pve.current_wave != s_num:
				all_18_stages_ok = false
				stage_fail_detail += "[wave_mismatch:%s@%d!=%d] " % [cid, main.pve.current_wave, s_num]
				break

			# Verify every spawned enemy has fair kit active and valid HP
			var stage_enemies: Array[EnemyAIFighter] = []
			for f in main._all_fighters:
				if f is EnemyAIFighter and is_instance_valid(f) and f.team_id == 1:
					stage_enemies.append(f as EnemyAIFighter)
			if stage_enemies.is_empty():
				all_18_stages_ok = false
				stage_fail_detail += "[no_enemies:%s/S%d] " % [cid, s_num]
				break
			for ef in stage_enemies:
				if not ef.challenge_fair_kit_enabled or ef.hp <= 0.0:
					all_18_stages_ok = false
					stage_fail_detail += "[unfair_or_dead:%s/S%d/%s] " % [cid, s_num, ef.fighter_name]

			if s_num == 6:
				# Final Giant Boss Stage verification (Scale, Phase 1 -> Stagger -> Phase 2 -> Quake/Boss Patterns -> Punish -> Defeat)
				var boss_f := main._pve_boss_fighter
				var bst := main.pve.get_boss_state()
				if not is_instance_valid(boss_f) or not boss_f.pve_managed_boss:
					all_18_stages_ok = false
					stage_fail_detail += "[no_boss_node:%s] " % cid
					break
				if boss_f.boss_scale_mult < 2.0 or boss_f.boss_scale_mult > PveMgrScript.BOSS_SCALE_CAP:
					all_18_stages_ok = false
					stage_fail_detail += "[boss_scale_bad:%s=%.2f] " % [cid, boss_f.boss_scale_mult]

				# Trigger a boss pattern, verify telegraph & punish recovery
				var pat0 := main.pve.start_boss_raid_pattern(boss_f.global_position, main.player.global_position, 0, 23.0, 17.5)
				boss_f.begin_pve_raid_pattern(pat0)
				await _tick_physics(4)
				# Counter-break stagger during telegraph!
				var cb := main.pve.apply_boss_hit(15.0, 120.0, true)
				if not bool(cb["telegraph_interrupted"]) or not bool(cb["stagger_triggered"]):
					all_18_stages_ok = false
					stage_fail_detail += "[counter_break_fail:%s] " % cid
				# Recover stagger
				main.pve.tick_boss(5.2)
				# Drop <= 50% HP -> Phase 2 transition -> Phase 2 completion
				var p2h := main.pve.apply_boss_hit(boss_f.max_hp * 0.55, 0.0, true)
				main.pve.tick_boss(2.0)
				var bst_p2 := main.pve.get_boss_state()
				if not bool(p2h["phase_changed"]) or int(bst_p2["state"]) != PveMgrScript.BossState.PHASE_2 or float(bst_p2["effective_boss_scale"]) > PveMgrScript.BOSS_SCALE_CAP:
					all_18_stages_ok = false
					stage_fail_detail += "[phase2_fail:%s state=%s sc=%.2f] " % [cid, str(bst_p2["state_name"]), float(bst_p2["effective_boss_scale"])]

				if cid == "marineford":
					# Deep runtime verification of Titan Quake patterns + leap + punish recovery
					var pat_leap := main.pve.start_boss_raid_pattern(boss_f.global_position, main.player.global_position, 1, 23.0, 17.5)
					boss_f.begin_pve_raid_pattern(pat_leap)
					await _tick_physics(8)
					var pat_ring := main.pve.start_boss_raid_pattern(boss_f.global_position, main.player.global_position, 3, 23.0, 17.5)
					boss_f.begin_pve_raid_pattern(pat_ring)
					wb_runtime_ok = (
						boss_f.challenge_character_id == "titan_colossus"
						and str(bst_p2["boss_kit_id"]) == ChallengeBossPats.KIT_TITAN_QUAKE
						and str(pat_leap["pattern"]) == "TITAN_QUAKE_CLEAVE"
						and bool(pat_leap["leap"])
						and str(pat_ring["pattern"]) == "SEAQUAKE_TSUNAMI_RING"
						and float(pat_ring["safezone_radius"]) >= 4.0
						and float(pat_ring["punish_recovery_sec"]) >= 0.85
						and boss_f._boss_pattern_next_recovery >= 0.85
					)

				# Defeat boss & finish run cleanly
				main.pve.apply_boss_hit(9999.0, 0.0, true)
				var fin := main.pve.finish_run(true)
				if not bool(fin["cleared"]) or not bool(fin["boss_defeated"]) or main.pve.run_active:
					all_18_stages_ok = false
					stage_fail_detail += "[finish_fail:%s] " % cid
				total_stages_cleared += 1
			else:
				# Simulate stage clear -> buff roll -> advance to next stage (verifies zero softlocks!)
				var choices := main.pve.roll_buff_choices(3)
				if not choices.is_empty():
					main.pve.apply_buff(str((choices[0] as Dictionary)["id"]))
				var nxt := main.pve.advance_challenge_stage()
				if nxt.is_empty():
					all_18_stages_ok = false
					stage_fail_detail += "[advance_softlock:%s/S%d] " % [cid, s_num]
					break
				main._spawn_current_pve_wave()
				await _tick_physics(2)
				total_stages_cleared += 1

	_assert(
		all_18_stages_ok and total_stages_cleared == 18,
		"all_3_campaigns_18_stages_clearable_with_zero_softlocks",
		"cleared=%d/18 detail=%s" % [total_stages_cleared, stage_fail_detail]
	)
	_assert(wb_runtime_ok, "titan_runtime_quake_leap_safezone_and_punish_window_verified")

	# 4C) Live EnemyAIFighter Runtime Anti-BS Enforcement (Projectile Homing=0, Burst<=2, Teleport Remapped)
	main.start_challenge_campaign("marineford", 3) # Stage 3: Aokiji + Kizaru
	await _tick_physics(3)
	var aokiji_ai := main.enemy_ai
	var aokiji_ax := aokiji_ai._resolve_special_slot_move("a_x", {})
	var aokiji_ab := aokiji_ai._resolve_special_slot_move("a_b", {})
	var aokiji_ok := (
		aokiji_ai.challenge_fair_kit_enabled
		and float(aokiji_ax.get("hitstun", 9.0)) + float(aokiji_ax.get("inflict_freeze", 0.0)) < 2.0
		and not bool(aokiji_ax.get("breaks_guard", true))
		and str(aokiji_ax.get("special_mode", "")) != "ice_age"
		and float(aokiji_ab.get("hitstun", 9.0)) <= ChallengeSanitizer.MAX_HITSTUN_SEC
	)

	# Clear projectiles & attempt to spawn 5 homing guard-breaking shots via EnemyAIFighter._spawn_custom_projectile
	for p in main.projectiles_node.get_children():
		p.queue_free()
	await process_frame
	aokiji_ai._challenge_attack_proj_count = 0
	for _k in 5:
		aokiji_ai._spawn_custom_projectile(
			CombatProjectile.ProjKind.ICE_SPEAR,
			Vector3.LEFT,
			38.0,
			1.2,
			28.0,
			18.0,
			4.0,
			2.6,
			true,
			8.0,
			false,
			0.0,
			6.0,
			"aokiji_ice_partisan"
		)
	var live_projs: Array[CombatProjectile] = []
	for p in main.projectiles_node.get_children():
		if p is CombatProjectile:
			live_projs.append(p as CombatProjectile)
	var proj_fair_ok := live_projs.size() == 2
	for pr in live_projs:
		if pr.homing_strength > 0.001 or pr.breaks_guard or pr.hitstun > ChallengeSanitizer.MAX_HITSTUN_SEC + 0.01 or pr.damage > ChallengeSanitizer.MAX_REGULAR_ENEMY_DAMAGE + 0.01:
			proj_fair_ok = false
	_assert(
		aokiji_ok and proj_fair_ok,
		"live_enemy_ai_runtime_enforces_zero_homing_burst_cap_and_disable_cap",
		"aokiji_ok=%s fair_flag=%s ax_sm=%s ax_bg=%s ax_st=%.4f ab_st=%.4f spawned=%d fair=%s" % [
			str(aokiji_ok),
			str(aokiji_ai.challenge_fair_kit_enabled),
			str(aokiji_ax.get("special_mode", "")),
			str(aokiji_ax.get("breaks_guard", true)),
			float(aokiji_ax.get("hitstun", -1.0)),
			float(aokiji_ab.get("hitstun", -1.0)),
			live_projs.size(),
			str(proj_fair_ok),
		]
	)

	# 4D) Live Whitebeard Seaquake Ring Safezone Dodge & Guardability Proof
	main.start_challenge_campaign("marineford", 6)
	await _tick_physics(3)
	var wb_boss := main._pve_boss_fighter
	main.player.invincible_timer = 0.0
	main.player.hp = main.player.max_hp
	var ring_pat := main.pve.start_boss_raid_pattern(wb_boss.global_position, main.player.global_position, 3, 23.0, 17.5)
	var safe_c: Vector3 = ring_pat.get("safezone_center", wb_boss.global_position)
	# Place player inside inner safezone (1.5m from center, well inside >=4.2m safezone) -> 0 damage on detonation!
	main.player.global_position = Vector3(safe_c.x + 1.5, 0.25, safe_c.z)
	var hp_before_safe := main.player.hp
	var det_tick := main.pve.tick_boss(2.2)
	var safezone_dodged := (det_tick.get("detonated_telegraphs", []) as Array).size() >= 1 and is_equal_approx(main.player.hp, hp_before_safe)

	# Now place player in the quake cone, facing boss and guarding -> guardable (not guard-crushed in 1 hit & reduced chip)!
	main.player.invincible_timer = 0.0
	main.player.hp = main.player.max_hp
	main.player.guard_hp = main.player.max_guard_hp
	var cone_pat := main.pve.start_boss_raid_pattern(wb_boss.global_position, main.player.global_position, 0, 23.0, 17.5)
	var to_wb := wb_boss.global_position - main.player.global_position
	to_wb.y = 0.0
	main.player.global_position = wb_boss.global_position + Vector3(-4.0, 0.25, 0.0)
	main.player.facing_dir = Vector3.RIGHT
	main.player.state = FighterBase.State.GUARD
	var hp_before_guard := main.player.hp
	var det_cone := main.pve.tick_boss(2.0)
	var cone_guardable := (
		(det_cone.get("detonated_telegraphs", []) as Array).size() >= 1
		and not main.player._is_guard_crushed
		and (hp_before_guard - main.player.hp) <= 5.0
	)
	_assert(
		safezone_dodged and cone_guardable,
		"titan_quake_safezone_dodge_and_front_guard_verified",
		"safe_dodge=%s guardable=%s guard_dmg=%.1f" % [str(safezone_dodged), str(cone_guardable), hp_before_guard - main.player.hp]
	)

	# 4E) Titan Colossus Original 60-30-10 Palette, Legacy Whitebeard Script Purge & A-Grade Quake VFX Contract
	var titan_pal: Dictionary = HeroColorScriptRef.get_challenge_character_palette("titan_colossus")
	var titan_coat_c: Color = titan_pal.get("coat_primary", Color.WHITE) as Color
	var titan_crest_c: Color = titan_pal.get("crest_white", Color.WHITE) as Color
	var titan_char_c: Color = titan_pal.get("charcoal_armor", Color.BLACK) as Color
	var titan_pal_ok := (
		not titan_pal.is_empty()
		and bool(titan_pal.get("bare_chest", false))
		and titan_coat_c.r <= 0.92 and titan_coat_c.g <= 0.92 and titan_coat_c.b <= 0.92
		and titan_crest_c.r <= 0.92 and titan_crest_c.g <= 0.92 and titan_crest_c.b <= 0.92
		and titan_char_c.r >= 0.10 and titan_char_c.g >= 0.10 and titan_char_c.b >= 0.10
		and titan_pal.has("gold_trim")
		and titan_pal.has("quake_rim")
		and HeroColorScriptRef.get_challenge_character_palette("op_whitebeard").is_empty()
	)
	_assert(
		titan_pal_ok,
		"titan_colossus_60_30_10_color_script_palette_valid",
		"coat=%s crest=%s charcoal=%s" % [titan_coat_c.to_html(false), titan_crest_c.to_html(false), titan_char_c.to_html(false)]
	)

	var vfx_flags: Dictionary = VfxQualityFlagsRef.get_all_flags()
	var quake_flag_ok := (
		VfxQualityFlagsRef.ENABLE_TITAN_QUAKE_CRACK
		and bool(vfx_flags.get("ENABLE_TITAN_QUAKE_CRACK", false))
	)
	_assert(quake_flag_ok, "vfx_quality_flag_titan_quake_crack_enabled")

	var legacy_wb_script_purged := not ResourceLoader.exists("res://scripts/rig/acc_onepiece_whitebeard.gd")
	var boss_rig_gated_off := (
		not VfxQualityFlagsRef.ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG
		and not bool(vfx_flags.get("ENABLE_UNAUDITED_PROTOTYPE_BOSS_RIG", true))
	)
	var wb_rig := wb_boss.sd_rig
	var wb_parts_p1_quarantined := (
		wb_rig != null
		and wb_rig.accessory_head_attach.get_node_or_null("WhitebeardBandana") == null
		and wb_rig.accessory_head_attach.get_node_or_null("WhitebeardCrescentMustache") == null
		and wb_rig.accessory_torso_attach.get_node_or_null("WhitebeardMuscularTorso") == null
		and wb_rig.accessory_back_attach.get_node_or_null("WhitebeardCaptainCoat") == null
		and wb_rig.right_hand_attach.get_node_or_null("WhitebeardMurakumogiri") == null
	)
	# Verify Phase 2 awakening + rescale stays <= BOSS_SCALE_CAP with 0 legacy IP boss meshes
	wb_boss.awakening_gauge = wb_boss.max_awakening_gauge
	wb_boss.try_activate_awakening()
	wb_boss.set_boss_giant_scale(2.70, true, Color(0.76, 0.94, 1.0))
	await _tick_physics(2)
	var wb_parts_p2_quarantined := (
		wb_rig != null
		and wb_boss.boss_scale_mult <= PveMgrScript.BOSS_SCALE_CAP + 0.001
		and wb_rig.accessory_head_attach.get_node_or_null("WhitebeardCrescentMustache") == null
		and wb_rig.right_hand_attach.get_node_or_null("WhitebeardMurakumogiri") == null
		and wb_rig.accessory_back_attach.get_node_or_null("WhitebeardCaptainCoat") == null
	)
	# Verify A-grade Quake VFX + theme-coded telegraphs execute cleanly without error
	VfxHelper.spawn_titan_quake_windup(main.effects_node, wb_boss.global_position + Vector3(0.0, 2.2, 0.0), Vector3.LEFT, 1.8, 0.35)
	VfxHelper.spawn_titan_quake_crack(main.effects_node, wb_boss.global_position, Vector3.LEFT, 6.2, false, 0.34)
	VfxHelper.spawn_titan_quake_crack(main.effects_node, wb_boss.global_position, Vector3.LEFT, 12.6, true, 0.34)
	var tel_entry := VfxHelper.create_pve_telegraph_visual(main.effects_node, {
		"id": "titan_seaquake_tsunami_ring",
		"pattern": "SEAQUAKE_TSUNAMI_RING",
		"shape": "ring",
		"origin": wb_boss.global_position,
		"dir": Vector3.LEFT,
		"radius": 12.6,
		"safezone_ratio": 0.34,
		"color": Color(0.32, 0.74, 1.0),
		"quake_fx": true,
	})
	var tel_theme_ok := int(tel_entry.get("theme_mode", 0)) == 1 and is_equal_approx(float(tel_entry.get("safezone_ratio", 0.0)), 0.34)
	VfxHelper.update_pve_telegraph_visual(tel_entry, 0.96, 0.5)
	VfxHelper.recycle_pve_telegraph_visual(tel_entry)
	await _tick_physics(2)

	# Verify resetting away from Titan Colossus leaves 0 leaked nodes
	wb_boss.reset_for_match(Vector3(4.0, 0.25, 0.0), Vector3.LEFT)
	await process_frame
	var wb_cleanup_ok := (
		wb_rig != null
		and wb_rig.accessory_head_attach.get_node_or_null("WhitebeardCrescentMustache") == null
		and wb_rig.right_hand_attach.get_node_or_null("WhitebeardMurakumogiri") == null
	)
	_assert(
		legacy_wb_script_purged and boss_rig_gated_off and wb_parts_p1_quarantined and wb_parts_p2_quarantined and tel_theme_ok and wb_cleanup_ok,
		"titan_boss_ip_mesh_purged_and_quake_vfx_verified",
		"wb_purged=%s flag_off=%s p1_clean=%s p2_clean=%s tel_theme=%s clean=%s" % [str(legacy_wb_script_purged), str(boss_rig_gated_off), str(wb_parts_p1_quarantined), str(wb_parts_p2_quarantined), str(tel_theme_ok), str(wb_cleanup_ok)]
	)

	# ------------------------------------------------------------------
	# 4F) PVE / 3-Body Zero Third-Party IP Callout Leak Gate (W35B P2 Regression):
	#     Exercises PVE '공간 전술가' (OP_LAW), '천공 질풍 검객' (WIND_KATANA), and '[BOSS] 진홍 검제' (OP_SHANKS)
	#     across basic chains, specials, Shambles room-swap, awakening activation, awakened skills,
	#     _end_awakening() rig-morph retention, combo_updated HUD tags, and 3D Label3D popups!
	# ------------------------------------------------------------------
	var ip_leaks: Array[String] = []
	var captured_texts: Array[String] = []
	var rig_morph_preserved := true
	var tested_targets := {"OP_LAW": false, "WIND_KATANA": false, "OP_SHANKS": false}
	var required_tokens := ["ROOM", "샴블즈", "감마 나이프", "삼도류", "카무사리", "패왕"]
	var token_list_ok := true
	for req_t in required_tokens:
		if not FighterBase._RIG_MORPH_FORBIDDEN_IP_TOKENS.has(req_t):
			token_list_ok = false
			ip_leaks.append("missing_token:%s" % req_t)
	# The leak scanner below iterates this same list, so a silently shortened list blinds it (d7be20d cut it from 135 to 62 tokens).
	# Guard the list size instead of duplicating blocked names here.
	const MIN_FORBIDDEN_TOKENS := 135
	if FighterBase._RIG_MORPH_FORBIDDEN_IP_TOKENS.size() < MIN_FORBIDDEN_TOKENS:
		token_list_ok = false
		ip_leaks.append("token_list_shrunk:%d<%d" % [FighterBase._RIG_MORPH_FORBIDDEN_IP_TOKENS.size(), MIN_FORBIDDEN_TOKENS])

	var scan_text := func(ctx_tag: String, txt: String) -> void:
		if txt.strip_edges() == "":
			return
		captured_texts.append(txt)
		for tok in FighterBase._RIG_MORPH_FORBIDDEN_IP_TOKENS:
			if txt.contains(tok):
				ip_leaks.append("%s->'%s'(tok=%s)" % [ctx_tag, txt, tok])
				break

	var scan_live_label3ds := func(ctx_tag: String) -> void:
		for ch in main.effects_node.get_children():
			if ch is Label3D:
				scan_text.call(ctx_tag + "/Label3D", (ch as Label3D).text)

	var exercise_pve_enemy := func(ef: EnemyAIFighter, tag_name: String) -> void:
		if not is_instance_valid(ef):
			ip_leaks.append("invalid_enemy:%s" % tag_name)
			return
		var want_bm := str(ef.get_meta("pve_vis_bm", ""))
		if want_bm == "" or not ef._has_rig_body_morph() or str(ef.sd_rig.get("_body_morph_id")) != want_bm:
			rig_morph_preserved = false
			ip_leaks.append("%s:spawn_rig_morph_lost(meta=%s rig=%s)" % [tag_name, want_bm, str(ef.sd_rig.get("_body_morph_id"))])

		var combo_cb := func(_cnt: int, ctag: String) -> void:
			scan_text.call(tag_name + "/combo_updated", ctag)
		var awk_cb := func(_ftr: FighterBase, _slot: String, _mid: String, mlbl: String) -> void:
			scan_text.call(tag_name + "/awakened_sig", mlbl)
		ef.combo_updated.connect(combo_cb)
		ef.awakened_skill_triggered.connect(awk_cb)

		# 1) Normal basic moves (C1..C5, X1..X3, cx_branch, dash_c, dash_x, air_c, air_x)
		for pass_awk in [false, true]:
			if pass_awk:
				ef.state = FighterBase.State.IDLE
				ef.awakening_used_this_round = false
				ef.awakening_gauge = 100.0
				ef.try_activate_awakening()
				await process_frame
				scan_live_label3ds.call(tag_name + "/awaken_activate")
				if str(ef.sd_rig.get("_awakening_form")) != "core_aura":
					rig_morph_preserved = false
					ip_leaks.append("%s:awk_form_not_core_aura(%s)" % [tag_name, str(ef.sd_rig.get("_awakening_form"))])

			for mv in ef._get_c_combo_chain():
				ef._start_move(mv, "ground_c")
				scan_text.call(tag_name + "/basic_c", str(ef._active_move.get("label", "")))
				ef.on_attack_landed(false, main.player, false)
			for mv in ef._get_x_combo_chain():
				ef._start_move(mv, "ground_x")
				scan_text.call(tag_name + "/basic_x", str(ef._active_move.get("label", "")))
				ef.on_attack_landed(true, main.player, false)
			var cx_mv := ef._get_cx_branch_move(1)
			if not cx_mv.is_empty():
				ef._start_move(cx_mv, "ground_x")
				scan_text.call(tag_name + "/basic_cx", str(ef._active_move.get("label", "")))
				ef.on_attack_landed(true, main.player, false)
			var basic_pairs := [["dash_c", "d_c", "dash_c"], ["dash_x", "d_x", "dash_x"], ["air_c", "air_c", "air_c"], ["air_x", "air_x", "air_x"]]
			for bp in basic_pairs:
				var cfg_k: String = bp[0]
				var slot_b: String = bp[1]
				var kind_t: String = bp[2]
				if ef.style_cfg.has(cfg_k):
					var bmv := ef._get_accessory_basic_move(ef.style_cfg[cfg_k], slot_b, 0)
					if not bmv.is_empty():
						ef._start_move(bmv, kind_t)
						scan_text.call(tag_name + "/basic_" + slot_b, str(ef._active_move.get("label", "")))
						ef.on_attack_landed(false, main.player, false)

			# 2) All 5 Special / Awakened Special slots (a_s, a_b, a_x, d_x, j_x) + OP_LAW active ROOM swap!
			for sp_slot in ["a_s", "a_b", "a_x", "d_x", "j_x"]:
				ef.mp = ef.max_mp
				ef._air_special_used = false
				if not pass_awk and sp_slot == "a_b" and int(ef.accessory_id) == int(CharacterStyleData.AccessoryId.OP_LAW):
					ef.challenge_fair_kit_enabled = false
					ef.global_position = Vector3(2.5, 0.25, 0.0)
					main.player.global_position = Vector3(-0.5, 0.25, 0.0)
					ef.active_law_room_pos = Vector3(1.0, 0.25, 0.0)
					ef.active_law_room_radius = 6.0
					ef.active_law_room_timer = 4.0
				ef.state = FighterBase.State.DASH if sp_slot == "d_x" else FighterBase.State.IDLE
				if sp_slot == "j_x":
					ef.global_position.y = 2.2
					ef.velocity.y = 2.0
				if sp_slot == "a_s":
					ef.try_aim_weak()
				elif sp_slot == "a_b":
					ef.try_aim_strong()
				else:
					ef.try_special_skill()
				scan_text.call(tag_name + "/sp_" + sp_slot, str(ef._active_move.get("label", "")))
				if pass_awk:
					scan_text.call(tag_name + "/awk_evt_" + sp_slot, str(ef.last_awakened_skill_event.get("label", "")))
				await _tick_physics(6)
				scan_live_label3ds.call(tag_name + "/sp_fx_" + sp_slot)

			if pass_awk:
				ef._end_awakening()
				if str(ef.sd_rig.get("_body_morph_id")) != want_bm or not ef._has_rig_body_morph():
					rig_morph_preserved = false
					ip_leaks.append("%s:end_awk_lost_rig_morph(got=%s want=%s)" % [tag_name, str(ef.sd_rig.get("_body_morph_id")), want_bm])

		ef.combo_updated.disconnect(combo_cb)
		ef.awakened_skill_triggered.disconnect(awk_cb)

	# Spawn Ch1 Wave 2 ('천공 질풍 검객' WIND_KATANA + '공간 전술가' OP_LAW) & Ch2 Wave 2 ('공간 전술가' OP_LAW)
	main.start_story_chapter("ch1_pirate_raid", -1)
	main.pve.advance_story_wave() # -> Wave 2
	main._spawn_current_pve_wave()
	await _tick_physics(3)
	for f in main._all_fighters:
		if f is EnemyAIFighter and is_instance_valid(f) and f.team_id == 1:
			var ef := f as EnemyAIFighter
			if int(ef.accessory_id) == int(CharacterStyleData.AccessoryId.OP_LAW):
				tested_targets["OP_LAW"] = true
				await exercise_pve_enemy.call(ef, "공간전술가_OP_LAW")
			elif int(ef.accessory_id) == int(CharacterStyleData.AccessoryId.WIND_KATANA):
				tested_targets["WIND_KATANA"] = true
				await exercise_pve_enemy.call(ef, "천공질풍검객_WIND_KATANA")

	# Spawn Ch1 Wave 4 ('[BOSS] 진홍 검제' OP_SHANKS)
	main.pve.advance_story_wave() # -> Wave 3
	main.pve.advance_story_wave() # -> Wave 4 (Giant Boss OP_SHANKS)
	main._spawn_current_pve_wave()
	await _tick_physics(3)
	for f in main._all_fighters:
		if f is EnemyAIFighter and is_instance_valid(f) and f.team_id == 1:
			var ef := f as EnemyAIFighter
			if int(ef.accessory_id) == int(CharacterStyleData.AccessoryId.OP_SHANKS):
				tested_targets["OP_SHANKS"] = true
				await exercise_pve_enemy.call(ef, "진홍검제_OP_SHANKS")

	var all_targets_covered := bool(tested_targets["OP_LAW"]) and bool(tested_targets["WIND_KATANA"]) and bool(tested_targets["OP_SHANKS"])
	_assert(
		token_list_ok and all_targets_covered and rig_morph_preserved and captured_texts.size() >= 60 and ip_leaks.is_empty(),
		"pve_zero_ip_callout_leak_across_op_law_wind_katana_op_shanks_and_label3d",
		"targets=%s rig_ok=%s checked=%d leaks=%s" % [str(tested_targets), str(rig_morph_preserved), captured_texts.size(), str(ip_leaks.slice(0, 6))]
	)

	LabGate.clear_test_override()
	vp.queue_free()
	await process_frame

	print("=== CHALLENGE MODE VERIFY SUMMARY: %d passed, %d failed ===" % [_passed, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _count_offscreen(node: Node, screen: Rect2) -> int:
	if node == null:
		return 0
	var errs := 0
	for child in node.get_children():
		if child is SubViewport:
			continue
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree():
				continue
			if c.size.x > 1.0 and c.size.y > 1.0:
				var r := c.get_global_rect()
				if not screen.encloses(r):
					printerr("[CHALLENGE UI OFF-SCREEN] %s rect=%s screen=%s" % [c.name, str(r), str(screen)])
					errs += 1
			if c is ScrollContainer:
				continue
		errs += _count_offscreen(child, screen)
	return errs
