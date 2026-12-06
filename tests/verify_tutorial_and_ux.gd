extends SceneTree

const UIShonenTheme := preload("res://scripts/ui_shonen_theme.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")

# Wave 7A QA Suite 12: Embedded Font Readability, First-Boot 30s Interactive Tutorial,
# Beginner EASY AI Separation, Simplified 4-Slot Squad Lobby UX, and 10s Multi UX.

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred("_run")


func _tick_physics(frames: int) -> void:
	for _i in frames:
		await physics_frame


func _mypage_morph(main: MainGame) -> String:
	var lo: Dictionary = main.hud._active_mypage_loadout
	return String(MY_PAGE_STORE.get_body_meta(String(lo.get("body_id", ""))).get("body_morph_id", ""))


func _collect_visible_text(node: Node, out: Array[String]) -> void:
	if node is Control:
		var c := node as Control
		if not c.visible:
			return
		if c is Label:
			var t := (c as Label).text.strip_edges()
			if t != "":
				out.append(t)
		elif c is Button:
			var b := (c as Button).text.strip_edges()
			if b != "":
				out.append(b)
	for child in node.get_children():
		_collect_visible_text(child, out)


func _run() -> void:
	print("=== VERIFY TUTORIAL AND BEGINNER UX START ===")

	# ------------------------------------------------------------------
	# 1. Embedded NanumGothic Font Readability (Zero SystemFont)
	# ------------------------------------------------------------------
	var f_reg := UIShonenTheme.get_regular_font()
	var f_ui := UIShonenTheme.get_ui_font()
	var f_disp := UIShonenTheme.get_display_font()
	_assert(
		f_reg is FontVariation and (f_reg as FontVariation).base_font != null and not ((f_reg as FontVariation).base_font is SystemFont),
		"embedded_font_regular_no_systemfont",
		"class=%s base=%s" % [f_reg.get_class(), (f_reg as FontVariation).base_font.get_class() if f_reg is FontVariation else "none"]
	)
	_assert(
		f_ui is FontVariation and absf((f_ui as FontVariation).variation_embolden - 0.25) < 0.01
		and f_disp is FontVariation and absf((f_disp as FontVariation).variation_embolden - 0.45) < 0.01,
		"embedded_font_3_weight_variations",
		"ui=%.2f disp=%.2f" % [
			(f_ui as FontVariation).variation_embolden if f_ui is FontVariation else -1.0,
			(f_disp as FontVariation).variation_embolden if f_disp is FontVariation else -1.0,
		]
	)
	var test_lbl := Label.new()
	UIShonenTheme.style_bold_label(test_lbl, 14, Color.WHITE, 4)
	_assert(
		test_lbl.get_theme_constant("outline_size") <= 1,
		"small_label_outline_clamped_to_1",
		"outline=%d" % test_lbl.get_theme_constant("outline_size")
	)
	test_lbl.queue_free()

	# ------------------------------------------------------------------
	# 2. Scene Boot, First-Launch Auto-Tutorial Flag & Lobby UX
	# ------------------------------------------------------------------
	var main: MainGame = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _tick_physics(6)

	var tmp_flag := "user://emped_tut_test_flag.tmp"
	if FileAccess.file_exists(tmp_flag):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_flag))
	_assert(
		main.should_auto_start_tutorial(true, tmp_flag) == true,
		"first_boot_requires_auto_tutorial_when_flag_missing"
	)
	main.mark_tutorial_done(tmp_flag, true)
	_assert(
		main.should_auto_start_tutorial(true, tmp_flag) == false,
		"subsequent_boot_skips_auto_tutorial_after_flag_saved"
	)
	if FileAccess.file_exists(tmp_flag):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_flag))

	# Verify Clean Elite-6 Lobby, Welcome Modal & Zero Enhancement/Currency Clutter
	main.hud.show_lobby()
	await process_frame
	await process_frame

	_assert(
		main.hud._lobby_left_enh_box == null and main.hud._lobby_enh_btn == null and main.hud._lobby_currency_lbl == null,
		"lobby_enhancement_and_currency_removed_cleanly"
	)
	_assert(
		not ("ELITE_DEFAULT_SQUAD" in main.hud)
		and not ("mercenary_squad" in main.player)
		and not main.player.has_method("try_tag_switch_mercenary")
		and not InputMap.has_action("style_brawler")
		and main.hud._lobby_squad_btns.size() == 4
		and main.hud._lobby_squad_hint_lbl != null
		and main.hud._lobby_squad_hint_lbl.text.find("완전 변형") >= 0
		and main.hud._lobby_acc_btns.size() == 3
		and main.player.body_morph_id == BODY_MORPH.BODY_BALANCED,
		"lobby_3body_single_fighter_and_shared_weapons",
		"acc_btns=%d bm=%s hint=%s" % [main.hud._lobby_acc_btns.size(), main.player.body_morph_id, main.hud._lobby_squad_hint_lbl.text]
	)
	var badge_cnt := 0
	for a_id in main.hud._lobby_acc_badge_lbls.keys():
		var bl: Label = main.hud._lobby_acc_badge_lbls[a_id]
		if bl.text.strip_edges() != "":
			badge_cnt += 1
	_assert(
		badge_cnt == 3,
		"lobby_shows_3_equipped_badges_on_3body_roster",
		"badges=%d" % badge_cnt
	)
	_assert(
		main.hud._lobby_quick_btn != null and main.hud._lobby_quick_btn.visible
		and main.hud._lobby_multi_btn != null and main.hud._lobby_multi_btn.visible
		and main.hud._lobby_practice_btn != null and main.hud._lobby_practice_btn.visible,
		"lobby_3_primary_action_buttons_visible"
	)

	var lobby_texts: Array[String] = []
	_collect_visible_text(main.hud._lobby_overlay, lobby_texts)
	var joined_lobby := "\n".join(lobby_texts)
	var clean_lobby := (
		joined_lobby.find("MODE FILTER") < 0
		and joined_lobby.find("CH-01") < 0
		and joined_lobby.find("BATTLE LIST") < 0
		and joined_lobby.find("QUICK START") < 0
		and joined_lobby.find("강화") < 0
		and joined_lobby.find("강화석") < 0
		and joined_lobby.find("보스코어") < 0
		and joined_lobby.find("크리스탈") < 0
		and joined_lobby.find("GM") < 0
		and joined_lobby.find("일일 미션") < 0
		and joined_lobby.find("용병 덱") < 0
		and joined_lobby.find("F1~F4") < 0
	)
	_assert(clean_lobby, "lobby_decluttered_and_zero_enhancement_currency")

	# Welcome modal reopenable via Guide button
	main.hud.open_welcome_modal()
	await process_frame
	_assert(main.hud._welcome_overlay != null and main.hud._welcome_overlay.visible, "welcome_modal_opens_on_guide")
	main.hud.dismiss_welcome_modal()
	_assert(not main.hud._welcome_overlay.visible, "welcome_modal_dismisses_cleanly")

	# ------------------------------------------------------------------
	# 3. Playable 30s 6-Step Tutorial against Passive DUMMY_IDLE Dummy (Luffy vs LeeSin)
	# ------------------------------------------------------------------
	# The tutorial forces the agile body; skipping it must hand back the saved My Page body
	var mp_morph := _mypage_morph(main)
	main.start_tutorial()
	await _tick_physics(4)
	main.skip_tutorial(false)
	await _tick_physics(2)
	_assert(
		mp_morph != "" and main.player.body_morph_id == mp_morph
		and main.hud._lobby_loadout_lbl.text.begins_with(str(BODY_MORPH.get_body_meta(mp_morph).get("short", "?"))),
		"tutorial_skip_restores_mypage_body",
		"bm=%s want=%s label=%s" % [main.player.body_morph_id, mp_morph, main.hud._lobby_loadout_lbl.text]
	)

	main.start_tutorial()
	await _tick_physics(6)
	_assert(
		main.is_tutorial_active()
		and main.tutorial.current_step == 0
		and main.player.body_morph_id == BODY_MORPH.BODY_AGILE
		and main.enemy_ai.body_morph_id == BODY_MORPH.BODY_BALANCED
		and main.enemy_ai.brain_mode == EnemyAIFighter.BrainMode.DUMMY_IDLE
		and main.hud._tutorial_banner_panel != null
		and main.hud._tutorial_banner_panel.visible,
		"tutorial_starts_with_agile_vs_balanced_idle_dummy",
		"step=%d p_bm=%s e_bm=%s mode=%d" % [main.tutorial.current_step, main.player.body_morph_id, main.enemy_ai.body_morph_id, int(main.enemy_ai.brain_mode)]
	)

	# Confirm dummy stays peaceful during 25 frames
	var dummy_attacked := false
	for _i in 25:
		await physics_frame
		if main.enemy_ai.state == FighterBase.State.ATTACK:
			dummy_attacked = true
	_assert(not dummy_attacked, "tutorial_dummy_never_attacks_player")

	# Step 1 -> 2: Real Move + Dash via Godot input actions
	Input.action_press("move_right")
	Input.action_press("dash")
	await _tick_physics(15)
	Input.action_release("dash")
	Input.action_release("move_right")
	await _tick_physics(35)
	_assert(main.tutorial.current_step == 1, "tutorial_step1_to_step2_move_dash", "step=%d" % main.tutorial.current_step)

	# Step 2 -> 3: Real Weak C combo hits on DUMMY_IDLE
	main.player.global_position = Vector3(0.0, 0.25, 0.0)
	main.enemy_ai.global_position = Vector3(1.5, 0.25, 0.0)
	main.player.facing_dir = Vector3.RIGHT
	for _h in 3:
		main.player.try_weak_attack()
		await _tick_physics(12)
	# Poll instead of a fixed budget: the step clears on the 3rd landed C, then the 0.45 s CLEAR banner
	# runs before the index advances, and the C1-C3 tempo (Jungwon timings) decides when that lands.
	var step2_wait := 0
	while main.tutorial.current_step < 2 and step2_wait < 120:
		await physics_frame
		step2_wait += 1
	_assert(
		main.tutorial.current_step == 2,
		"tutorial_step2_to_step3_weak_combo_3hits",
		"step=%d waited=%df after the 3rd C press" % [main.tutorial.current_step, step2_wait]
	)

	# Step 3 -> 4: Real Strong X hit on DUMMY_IDLE
	main.player.state = FighterBase.State.IDLE
	main.player.global_position = Vector3(0.0, 0.25, 0.0)
	main.enemy_ai.global_position = Vector3(1.45, 0.25, 0.0)
	main.player.facing_dir = Vector3.RIGHT
	main.player.try_strong_attack()
	await _tick_physics(45)
	_assert(main.tutorial.current_step == 3, "tutorial_step3_to_step4_strong_attack", "step=%d" % main.tutorial.current_step)

	# Step 4 -> 5: Real X+C Guard stance (wait for player to touch floor if Step 3 launched skyward!)
	for _lw in 40:
		if main.player.is_on_floor():
			break
		await physics_frame
	main.player.state = FighterBase.State.IDLE
	Input.action_press("attack_weak")
	Input.action_press("attack_strong")
	await _tick_physics(18)
	Input.action_release("attack_weak")
	Input.action_release("attack_strong")
	await _tick_physics(38)
	_assert(main.tutorial.current_step == 4, "tutorial_step4_to_step5_guard", "step=%d" % main.tutorial.current_step)

	# Step 5 -> 6: Real Z Lock-On Skill (try_aim_weak)
	main.player.state = FighterBase.State.IDLE
	Input.action_press("skill_special")
	main.player.try_aim_weak()
	await _tick_physics(12)
	Input.action_release("skill_special")
	await _tick_physics(38)
	_assert(main.tutorial.current_step == 5, "tutorial_step5_to_step6_lockon_skill", "step=%d" % main.tutorial.current_step)

	# Step 6 -> Complete: Body Charge D꾹 + Awakening (no mid-match tag swap!)
	main.player.state = FighterBase.State.IDLE
	main.player.start_charge_strong()
	await _tick_physics(22)
	main.player.release_charge_strong()
	await _tick_physics(24)
	main.player.state = FighterBase.State.IDLE
	main.player.awakening_gauge = 100.0
	main.player.try_activate_awakening()
	await _tick_physics(45)
	_assert(
		main.tutorial.completed and not main.is_tutorial_active()
		and main.hud._tutorial_complete_overlay != null and main.hud._tutorial_complete_overlay.visible,
		"tutorial_step6_charge_and_awaken_completes_tutorial"
	)
	# Completion hands back the My Page body too (forced here so a stuck step above cannot hide it)
	if not main.tutorial.completed:
		main.tutorial.active = false
		main.tutorial.completed = true
		main.tutorial.tutorial_completed.emit(30.0)
		await _tick_physics(2)
	_assert(
		not main.is_tutorial_active() and main.player.body_morph_id == mp_morph,
		"tutorial_complete_restores_mypage_body",
		"bm=%s want=%s" % [main.player.body_morph_id, mp_morph]
	)

	# ------------------------------------------------------------------
	# 4. Beginner EASY AI Separation (NORMAL default untouched!)
	# ------------------------------------------------------------------
	var default_ai := EnemyAIFighter.new()
	_assert(
		default_ai.get_effective_difficulty() == EnemyAIFighter.Difficulty.NORMAL
		and default_ai.get_easy_cooldown_range() == Vector2(1.8, 2.6),
		"default_ai_remains_normal_with_easy_range_1_8_to_2_6"
	)
	default_ai.queue_free()

	main.start_beginner_duel()
	await _tick_physics(4)
	_assert(
		main.current_mode == MainGame.GameMode.DUEL_1V1
		and main.selected_ai_difficulty == EnemyAIFighter.Difficulty.EASY
		and main.enemy_ai.difficulty == EnemyAIFighter.Difficulty.EASY,
		"beginner_duel_uses_easy_ai",
		"diff=%d" % int(main.enemy_ai.difficulty)
	)
	# The opponent is picked from the player's own body, not the tutorial's agile one (no mirror match)
	_assert(
		main.player.body_morph_id == mp_morph and main.enemy_ai.body_morph_id != mp_morph,
		"first_duel_after_tutorial_opponent_not_mirror",
		"p=%s e=%s" % [main.player.body_morph_id, main.enemy_ai.body_morph_id]
	)

	# Waiting Room AI difficulty buttons + collapsed advanced URL + cold-start constant
	main.hud.toggle_waiting_room()
	await process_frame
	_assert(
		main.hud._room_ai_diff_btns.size() == 3
		and main.hud._room_net_adv_box != null
		and not main.hud._room_net_adv_box.visible,
		"waiting_room_has_3_ai_diff_btns_and_hides_wss_url"
	)
	_assert(
		NetManager.PUBLIC_COLD_START_BUDGET_SEC >= 65.0
		and NetManager.build_share_url("ROOM", NetManager.DEFAULT_RELAY_URL).find("?room=ROOM") >= 0,
		"multi_65s_cold_start_and_share_link_ready"
	)

	main.queue_free()
	await process_frame
	print("=== TUTORIAL AND BEGINNER UX VERIFY: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
