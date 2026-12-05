extends SceneTree

# Multi-resolution headless UI layout & visual-regression guard:
# Verifies In-Match HUD (Elite-6 squad dock & 4P FFA non-overlap),
# Battle FX, Clean Elite-6 Main Lobby (0 enhancement/currency clutter),
# Full-Screen Waiting Room (1v1, 2v2, HQ Training w/ Kaido Dragon awakened + Online Adv),
# Clean Elite-6 MyRoom Armory, PVE 3-Choice Buff Modal, and PVE Result Modal
# across 1280x720, 1366x768, 1600x900, 1920x1080, 1600x720, and 1152x864.

const SIZES: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1366, 768),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(1600, 720),
	Vector2i(1152, 864),
]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var failed := 0
	var checked := 0

	for sz in SIZES:
		var vp := SubViewport.new()
		vp.size = sz
		root.add_child(vp)

		var main: MainGame = load("res://main.tscn").instantiate()
		vp.add_child(main)
		await process_frame
		await process_frame
		await process_frame

		var screen := Rect2(Vector2(-1, -1), Vector2(sz) + Vector2(2, 2))

		# Verify Single-Character 3-Body HUD (zero mid-match tag swap clutter, zero legacy class wording)
		main.player.equip_body_morph("body_balanced", true)
		await process_frame

		# 1) Check In-Match HUD + HUD left/center non-overlap
		main.hud.close_all_modals()
		main.hud._rebuild_dock_accessories()
		await process_frame
		await process_frame
		var p_name_txt: String = main.hud._p_name_lbl.text
		if p_name_txt.contains("스파이") or not p_name_txt.contains("평범이"):
			failed += 1
			printerr("[HUD PURE MERC NAME] %s -> %s" % [str(sz), p_name_txt])
		if "_quick_squad_btns" in main.hud or InputMap.has_action("style_brawler") or main.player.has_method("try_tag_switch_mercenary"):
			failed += 1
			printerr("[HUD NO MIDMATCH SWAP] Legacy F1~F4 / _quick_squad_btns / try_tag_switch_mercenary must be deleted at %s" % str(sz))
		if p_name_txt.contains("강화+") or (main.hud._p_mp_decay_chip != null and main.hud._p_mp_decay_chip.visible):
			failed += 1
			printerr("[HUD CLEAN CHECK] Unexpected enhancement badge or MP decay warning at %s -> %s" % [str(sz), p_name_txt])
		failed += _check_no_legacy_class_text(main.hud, "HUD@%s" % str(sz))
		var pill_txt: String = main.hud._mode_pill_lbl.text
		if pill_txt.contains("3D 연습장") or pill_txt.contains("3D 본부"):
			failed += 1
			printerr("[HUD 3D WORDING] %s -> %s" % [str(sz), pill_txt])
		if main.hud._p_awk_bar == null:
			failed += 1
			printerr("[HUD AWK BAR] Missing _p_awk_bar at %s" % str(sz))
		if main.hud._hud_left_panel != null and main.hud._hud_top_center != null:
			var lr: Rect2 = main.hud._hud_left_panel.get_global_rect()
			var cr: Rect2 = main.hud._hud_top_center.get_global_rect()
			if lr.intersects(cr):
				failed += 1
				printerr("[HUD OVERLAP] left_panel %s overlaps top_center %s at %s" % [lr, cr, str(sz)])
		main.hud.set_command_sheet_open(true)
		await process_frame
		if not main.hud._cmd_sheet_panel.visible or main.hud._cmd_sheet_rows_cache.size() != 6:
			failed += 1
			printerr("[HUD CMD SHEET] Expected visible 6-row cheat sheet at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "HUD@%s" % str(sz))
		checked += 1

		# 1B) Check In-Match Battle FX + 4P FFA Opponent Cards non-overlap with Combo Box
		main.start_mode(MainGame.GameMode.FFA_4P)
		await process_frame
		await process_frame
		main.hud.close_all_modals()
		main.hud.toggle_command_sheet()
		if main.hud._cmd_sheet_panel.visible:
			failed += 1
			printerr("[HUD CMD SHEET TOGGLE] Expected collapsed after toggle at %s" % str(sz))
		main.hud.show_awakening_cutin("구미 차크라 모드 각성!!", Color(1.0, 0.56, 0.08), "나루토")
		main.hud.show_ko_stamp("K.O.!!", Color(0.92, 0.16, 0.22), "ROUND FINISH")
		main.hud._on_player_combo_updated(10, "풍둔 나선수리검!")
		main.hud._on_player_combo_updated(20, "미수옥 브레스!")
		await process_frame
		await process_frame
		if not main.hud._cutin_root.visible or not main.hud._ko_root.visible:
			failed += 1
			printerr("[HUD BATTLE FX] Cut-in or KO stamp did not become visible at %s" % str(sz))
		if main.hud._combo_rank_lbl.text != "UNBELIEVABLE!!" or not main.hud._combo_milestone_lbl.text.contains("20 HIT"):
			failed += 1
			printerr("[HUD COMBO GRADE] Expected UNBELIEVABLE!! + 20 HIT at %s, got %s / %s" % [str(sz), main.hud._combo_rank_lbl.text, main.hud._combo_milestone_lbl.text])
		if main.hud._combo_box.visible and main.hud._others_container != null and main.hud._others_container.is_visible_in_tree():
			var combo_r: Rect2 = main.hud._combo_box.get_global_rect()
			var others_r: Rect2 = main.hud._others_container.get_global_rect()
			if combo_r.intersects(others_r):
				failed += 1
				printerr("[HUD FFA COMBO OVERLAP] combo_box %s intersects _others_container %s at %s" % [combo_r, others_r, str(sz)])
		failed += _check_visible_controls(main.hud, screen, "HUDBattleFX@%s" % str(sz))
		checked += 1
		main.hud.reset_banners()
		main.hud._on_player_combo_updated(0, "")
		main.hud.set_command_sheet_open(true)
		main.start_mode(MainGame.GameMode.HQ_TRAINING)
		await process_frame

		# 2) Check Clean 3-Body Main Lobby (3 body cards, 0 enhancement/currency clutter, chat focus)
		main.player.equip_body_morph("body_agile", true)
		main.hud.show_lobby()
		main.hud.set_lobby_main_tab("normal")
		await process_frame
		await process_frame
		if main.hud._lobby_acc_btns.size() != 3:
			failed += 1
			printerr("[LOBBY 3-BODY COUNT] Expected 3 core bodies in Main Lobby, got %d" % main.hud._lobby_acc_btns.size())
		if main.hud._lobby_squad_btns.size() != 4:
			failed += 1
			printerr("[LOBBY SQUAD COUNT] Expected 4 squad slot btns, got %d" % main.hud._lobby_squad_btns.size())
		failed += _check_no_legacy_class_text(main.hud._lobby_overlay, "Lobby@%s" % str(sz))
		var lobby_norm_txt := _collect_visible_text(main.hud._lobby_overlay)
		for forbidden in ["강화", "강화석", "보스코어", "GM", "크리스탈", "일일 미션", "무한의 탑", "10000%"]:
			if lobby_norm_txt.contains(forbidden):
				failed += 1
				printerr("[LOBBY DECLUTTER BUG] Found forbidden '%s' in visible lobby text at %s" % [forbidden, str(sz)])
		if main.hud._lobby_quick_btn == null or not main.hud._lobby_quick_btn.visible or main.hud._lobby_multi_btn == null or not main.hud._lobby_multi_btn.visible or main.hud._lobby_practice_btn == null or not main.hud._lobby_practice_btn.visible:
			failed += 1
			printerr("[LOBBY PRIMARY CTAS] Expected 3 primary CTA buttons visible at %s" % str(sz))
		if not main.hud._lobby_chat_edit.get_global_rect().size.y >= 24.0:
			failed += 1
			printerr("[LOBBY CHAT HEIGHT] Lobby chat input too short at %s" % str(sz))
		main.hud._lobby_chat_edit.grab_focus()
		main.hud._lobby_chat_edit.text = "테스트 채팅"
		main.hud._on_lobby_chat_submitted("테스트 채팅")
		await process_frame
		await process_frame
		if not main.hud._lobby_chat_edit.keep_editing_on_text_submit or vp.gui_get_focus_owner() != main.hud._lobby_chat_edit:
			failed += 1
			printerr("[LOBBY CHAT FOCUS] Expected focus retained on _lobby_chat_edit at %s, got %s" % [str(sz), str(vp.gui_get_focus_owner())])
		failed += _check_visible_controls(main.hud, screen, "LobbyNormal@%s" % str(sz))
		checked += 1

		# 3) Check Full-Screen Waiting Room across 1v1, 2v2, and HQ Training (w/ Awakened Kaido Dragon + Online Adv Box)
		main.hud.close_all_modals()
		main.player.equip_accessory(CharacterStyleData.AccessoryId.OP_KAIDO)
		await process_frame
		await process_frame
		main.player.try_activate_awakening()
		await process_frame
		main.hud.toggle_waiting_room()
		var room_modes := [
			{"mode": MainGame.GameMode.DUEL_1V1, "stage": ArenaBuilder.StageId.SKY_ARENA, "adv": false, "tag": "Waiting1v1"},
			{"mode": MainGame.GameMode.TEAM_2V2, "stage": ArenaBuilder.StageId.CLOSED_ARENA, "adv": false, "tag": "Waiting2v2ClosedArena"},
			{"mode": MainGame.GameMode.HQ_TRAINING, "stage": ArenaBuilder.StageId.ROOFTOP_RING, "adv": true, "tag": "WaitingTrainingKaidoOnline"},
		]
		for rm in room_modes:
			# 대기방은 진행 중 경기 규칙이 아니라 대기방 초안을 보여 주므로, 대기방 카드를 눌러서 고른다
			main.hud._room_mode_btns[rm["mode"]].pressed.emit()
			main.hud._room_stage_btns[rm["stage"]].pressed.emit()
			if main.hud._room_net_adv_box != null:
				main.hud._room_net_adv_box.visible = bool(rm["adv"])
			main.hud._refresh_room_overlay()
			await process_frame
			await process_frame
			await process_frame
			if main.hud._room_stage_btns.size() != 3:
				failed += 1
				printerr("[ROOM 3 STAGES] Expected 3 stage buttons at %s, got %d" % [str(sz), main.hud._room_stage_btns.size()])
			if rm["stage"] == ArenaBuilder.StageId.CLOSED_ARENA and not main.hud._room_stage_preview_lbl.text.contains("결계 격투장"):
				failed += 1
				printerr("[ROOM CLOSED ARENA LABEL] Unexpected label at %s -> %s" % [str(sz), main.hud._room_stage_preview_lbl.text])
			failed += _check_waiting_room_invariants(main.hud, sz, screen, "%s@%s" % [rm["tag"], str(sz)], bool(rm["mode"] == MainGame.GameMode.HQ_TRAINING))
			failed += _check_visible_controls(main.hud, screen, "%s@%s" % [rm["tag"], str(sz)])
			checked += 1
		main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
		if main.hud._room_net_adv_box != null:
			main.hud._room_net_adv_box.visible = false

		# 4) Check Clean Elite-6 MyRoom Armory (0 enhancement/currency clutter + non-squish)
		main.hud.toggle_myroom()
		await process_frame
		await process_frame
		await process_frame
		if not main.hud._myroom_overlay.visible or main.hud._myroom_acc_btns.size() != 3:
			failed += 1
			printerr("[MYROOM] Overlay missing or expected 3 Core bodies at %s (got %d)" % [str(sz), main.hud._myroom_acc_btns.size()])
		var myroom_txt := _collect_visible_text(main.hud._myroom_overlay)
		for forbidden in ["강화", "강화석", "보스코어", "GM", "크리스탈", "19종", "10000%"]:
			if myroom_txt.contains(forbidden):
				failed += 1
				printerr("[MYROOM DECLUTTER BUG] Found forbidden '%s' in MyRoom text at %s" % [forbidden, str(sz)])
		if main.hud._myroom_squad_btns.size() != 4:
			failed += 1
			printerr("[MYROOM SQUAD COUNT] Expected 4 squad btns, got %d" % main.hud._myroom_squad_btns.size())
		failed += _check_no_legacy_class_text(main.hud._myroom_overlay, "MyRoom@%s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "MyRoom@%s" % str(sz))
		checked += 1

		# 6) Check PVE 3-Choice Roguelite Buff Modal
		main.hud.close_all_modals()
		var dummy_choices := main.pve.roll_buff_choices(3)
		main.hud.show_pve_buff_modal(dummy_choices, true, 2, 2)
		await process_frame
		await process_frame
		if not main.hud._pve_buff_overlay.visible:
			failed += 1
			printerr("[PVE BUFF MODAL] Overlay not visible at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "PveBuffModal@%s" % str(sz))
		checked += 1
		main.hud.close_all_modals()

		# 7) Check PVE S/A/B/C Rank & Reward Settlement Modal
		var mock_summary := {
			"cleared": true,
			"mode": PveManager.PveMode.STORY_CHALLENGE,
			"run_id": "ch1_pirate_raid",
			"reached_wave": 4,
			"reached_floor": 0,
			"active_buffs": [{"id": "berserk_core", "name": "광전사의 투지", "stacks": 2}],
			"rank_result": {
				"rank": "S",
				"score": 960,
				"grade_title": "전설의 전사",
				"breakdown": {"time_score": 250, "survival_score": 240, "combo_score": 230, "ko_score": 240},
			},
		}
		var mock_reward := {
			"rewards": {"gold": 480, "enhance_stones": 6, "boss_cores": 2, "crystals": 50, "xp": 320, "first_clear_crystals": 50},
			"level_up": {"leveled_up": true, "old_level": 1, "new_level": 2, "bonus_gold": 100, "bonus_crystals": 15},
			"new_record": true,
		}
		main.hud.show_pve_result_modal(mock_summary, mock_reward)
		await process_frame
		await process_frame
		if not main.hud._pve_result_overlay.visible or main.hud._pve_res_rank_lbl.text != "S":
			failed += 1
			printerr("[PVE RESULT MODAL] Not visible or wrong rank at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "PveResultModal@%s" % str(sz))
		checked += 1
		main.hud.close_all_modals()

		# 8) Check Settings Modal (_settings_overlay: 4 Maple BGM tracks + Dynamic Camera toggle)
		main.hud.toggle_settings_modal()
		await process_frame
		await process_frame
		if main.hud._settings_overlay == null or not main.hud._settings_overlay.visible or main.hud._settings_bgm_btns.size() != 5:
			failed += 1
			printerr("[SETTINGS MODAL] Not visible or missing BGM buttons at %s (btns=%d)" % [str(sz), main.hud._settings_bgm_btns.size()])
		# BGM is off by default: the header must match the real mute state and the on/off switch must be visible
		var bgm_hdr: String = main.hud._settings_active_bgm_lbl.text
		var bgm_pwr: Button = main.hud._settings_bgm_power_btn
		var bgm_off: bool = main.bgm.is_muted()
		var hdr_ok := (bgm_hdr.contains("꺼짐") and not bgm_hdr.contains("재생 중")) if bgm_off else bgm_hdr.contains("재생 중")
		var pwr_ok := bgm_pwr != null and bgm_pwr.is_visible_in_tree() and bgm_pwr.text.contains("켜기" if bgm_off else "끄기")
		if not hdr_ok or not pwr_ok:
			failed += 1
			printerr("[SETTINGS BGM STATE] muted=%s header='%s' power='%s' at %s" % [str(bgm_off), bgm_hdr, bgm_pwr.text if bgm_pwr != null else "<none>", str(sz)])
		failed += _check_visible_controls(main.hud, screen, "SettingsModal@%s" % str(sz))
		checked += 1
		main.hud.close_all_modals()

		# 9) Check PVP Emote Random Box Shop & Locker (_emote_shop_overlay: 3D Podium + 13 Locker items)
		main.hud.toggle_emote_shop()
		await process_frame
		await process_frame
		if main.hud._emote_shop_overlay == null or not main.hud._emote_shop_overlay.visible or main.hud._emote_locker_vbox == null or main.hud._emote_locker_vbox.get_child_count() != 13:
			failed += 1
			printerr("[EMOTE SHOP MODAL] Not visible or locker!=13 at %s" % str(sz))
		failed += _check_visible_controls(main.hud, screen, "EmoteShopModal@%s" % str(sz))
		checked += 1
		main.hud.close_all_modals()

		vp.queue_free()
		await process_frame

	print("=== UI LAYOUT VERIFY: %d screens checked, %d violations ===" % [checked, failed])
	quit(0 if failed == 0 else 1)

func _check_no_legacy_class_text(root_node: Node, tag: String) -> int:
	if root_node == null:
		return 0
	var vis_txt := _collect_visible_text(root_node)
	var errs := 0
	for legacy_word in ["격투가", "스파이", "에스퍼", "검사", "기본 클래스", "기본 스타일", "실시간 체형 교체", "F1~F4", "F1~F3", "4인 용병 덱"]:
		if vis_txt.contains(legacy_word):
			printerr("[PURE MERC LEGACY TEXT] %s contains '%s'" % [tag, legacy_word])
			errs += 1
	return errs

func _check_waiting_room_invariants(hud: GameHUD, sz: Vector2i, screen: Rect2, tag: String, expect_susanoo_zoom: bool) -> int:
	var errs := 0
	if hud._room_squad_btns.size() != 4:
		printerr("[ROOM SQUAD COUNT] %s squad_btns=%d" % [tag, hud._room_squad_btns.size()])
		errs += 1
	errs += _check_no_legacy_class_text(hud._room_overlay, tag)
	# Top subtitle must fit cleanly with left margin >= 8 and no string overflow
	if hud._room_summary_lbl == null or not hud._room_summary_lbl.is_visible_in_tree():
		printerr("[ROOM SUMMARY MISSING] %s" % tag)
		errs += 1
	else:
		var sr := hud._room_summary_lbl.get_global_rect()
		if sr.position.x < 8.0 or sr.end.x > float(sz.x) - 8.0 or sr.size.x < 160.0:
			printerr("[ROOM SUMMARY BOUNDS] %s rect=%s sz=%s" % [tag, sr, str(sz)])
			errs += 1
		errs += _assert_label_fits(hud._room_summary_lbl, "%s.summary" % tag)

	# Bottom chat area & input box + right-panel GAME START button must stay inside screen bounds
	if hud._room_rchat_panel == null or hud._room_chat_edit == null or hud._net_start_btn == null:
		printerr("[ROOM BOTTOM/START MISSING] %s" % tag)
		return errs + 1

	var rchat_r := hud._room_rchat_panel.get_global_rect()
	var edit_r := hud._room_chat_edit.get_global_rect()
	var start_r := hud._net_start_btn.get_global_rect()
	if not screen.encloses(rchat_r) or rchat_r.size.y < 110.0:
		printerr("[ROOM CHAT PANEL] %s rect=%s screen=%s" % [tag, rchat_r, screen])
		errs += 1
	if not screen.encloses(edit_r) or edit_r.size.y < 24.0 or edit_r.end.y > float(sz.y) - 4.0:
		printerr("[ROOM CHAT INPUT CLIPPED] %s rect=%s sz=%s" % [tag, edit_r, str(sz)])
		errs += 1
	if not screen.encloses(start_r) or start_r.size.y < 32.0 or start_r.end.x > float(sz.x) - 4.0:
		printerr("[ROOM START BTN CLIPPED] %s rect=%s sz=%s" % [tag, start_r, str(sz)])
		errs += 1

	# Check Right Panel does not overflow screen horizontally or vertically
	if hud._room_right_panel != null:
		var rr := hud._room_right_panel.get_global_rect()
		if not screen.encloses(rr):
			printerr("[ROOM RIGHT PANEL OVERFLOW] %s rect=%s screen=%s" % [tag, rr, screen])
			errs += 1

	# Verify 4 independent clipped slot SubViewports and non-overlapping slot cards
	var r_slots: Array = hud._room_3d_stage.get("slots", [])
	if r_slots.size() != 4 or hud._room_slot_cards.size() != 4:
		printerr("[ROOM SLOTS COUNT] %s slots=%d cards=%d" % [tag, r_slots.size(), hud._room_slot_cards.size()])
		return errs + 1

	var seen_vps: Dictionary = {}
	var active_rects: Array[Rect2] = []
	for i in 4:
		var sl: Dictionary = r_slots[i]
		var svc: SubViewportContainer = sl.get("container", null)
		var vp_slot: SubViewport = sl.get("viewport", null)
		var card: PanelContainer = hud._room_slot_cards[i].get("panel", null)
		if svc == null or vp_slot == null or card == null:
			printerr("[ROOM SLOT NULL] %s idx=%d" % [tag, i])
			errs += 1
			continue
		if seen_vps.has(vp_slot.get_instance_id()):
			printerr("[ROOM SHARED SUBVIEWPORT] %s idx=%d" % [tag, i])
			errs += 1
		seen_vps[vp_slot.get_instance_id()] = true
		if not card.clip_contents or not svc.clip_contents:
			printerr("[ROOM SLOT CLIP OFF] %s idx=%d card.clip=%s svc.clip=%s" % [tag, i, str(card.clip_contents), str(svc.clip_contents)])
			errs += 1
		if card.is_visible_in_tree():
			var cr := card.get_global_rect()
			var svr := svc.get_global_rect()
			var cr_tol := Rect2(cr.position - Vector2(1, 1), cr.size + Vector2(2, 2))
			if not cr_tol.encloses(svr):
				printerr("[ROOM SLOT 3D OVERFLOW CARD] %s idx=%d svc=%s card=%s" % [tag, i, svr, cr])
				errs += 1
			active_rects.append(cr)

	for i in range(active_rects.size() - 1):
		var a := active_rects[i]
		var b := active_rects[i + 1]
		if a.end.x > b.position.x + 1.0:
			printerr("[ROOM SLOT CARD OVERLAP] %s slot%d=%s slot%d=%s" % [tag, i, a, i + 1, b])
			errs += 1

	if expect_susanoo_zoom:
		var s0: Dictionary = r_slots[0]
		var cam0: Camera3D = s0.get("camera", null)
		var f0 := str(s0.get("form_id", ""))
		if not (f0 in ["kaido_dragon", "susanoo"]) or cam0 == null or cam0.position.z < 4.4:
			printerr("[ROOM GIANT ZOOM] %s form=%s cam_z=%.2f" % [tag, f0, cam0.position.z if cam0 else -1.0])
			errs += 1

	return errs

func _assert_label_fits(lbl: Label, tag: String) -> int:
	if lbl == null or not lbl.is_visible_in_tree() or lbl.text.is_empty():
		return 0
	var font: Font = lbl.get_theme_font("font")
	var fsize: int = lbl.get_theme_font_size("font_size")
	if font == null:
		return 0
	var txt_w: float = font.get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	if txt_w > lbl.size.x + 2.0:
		printerr("[TEXT CLIPPING] %s width=%.1f < text_w=%.1f (font=%dpx) text='%s'" % [tag, lbl.size.x, txt_w, fsize, lbl.text])
		return 1
	return 0

func _collect_visible_text(node: Node) -> String:
	var out := ""
	if node is Label:
		out += (node as Label).text + "\n"
	elif node is Button:
		out += (node as Button).text + "\n"
	for ch in node.get_children():
		out += _collect_visible_text(ch)
	return out

func _check_visible_controls(hud: Node, screen: Rect2, tag: String) -> int:
	var result := {"errs": 0, "count": 0}
	_walk_controls(hud, hud, screen, tag, result)
	if int(result["count"]) == 0:
		printerr("[UI EMPTY SCREEN] %s had 0 visible controls!" % tag)
		return int(result["errs"]) + 1
	return int(result["errs"])

func _walk_controls(root_hud: Node, node: Node, screen: Rect2, tag: String, result: Dictionary) -> void:
	for child in node.get_children():
		if child is SubViewport:
			continue
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree():
				continue
			if c.size.x > 1.0 and c.size.y > 1.0:
				result["count"] = int(result["count"]) + 1
				var r := c.get_global_rect()
				if not screen.encloses(r):
					result["errs"] = int(result["errs"]) + 1
					printerr("[UI OFF-SCREEN] %s -> %s rect=%s screen=%s" % [tag, root_hud.get_path_to(c), r, screen])
			if c is ScrollContainer:
				continue
		_walk_controls(root_hud, child, screen, tag, result)
