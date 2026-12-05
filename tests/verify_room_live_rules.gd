extends SceneTree

# 대기방이 진행 중 경기 규칙을 바꾸지 않는지 확인하는 회귀 스위트.
# 메뉴(대기방·로비)가 열려 있어도 뒤의 경기는 계속 돈다(AI는 계속 공격한다). 그래서 대기방 카드·로비
# '대기방 설정'·온라인 방 정보로 고른 모드·스테이지·스톡·아이템은 대기방 초안에만 담기고,
# '전투 시작'을 눌렀을 때만 실제 경기 규칙(main.current_mode 등)이 된다.
# 같이 확인: HQ '보스전'·대기방 챌린지가 지난 캠페인을 다시 열지 않는지, 캠페인 '재도전'이 시작 스테이지로 돌아가는지.
# 같이 확인: 대기방 단상에 내 마이페이지 외형은 내 단상에만 나오는지(11번).
# 실행: godot --headless --rendering-method gl_compatibility --path <emped> -s tests/verify_room_live_rules.gd

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")

var _passed: int = 0
var _failed: int = 0


# 릴레이 없이 '코드로 들어간 온라인 방'을 흉내 낸다. 대기방이 읽는 is_online/is_host 만 바꾸고 소켓은 열지 않는다.
class FakeOnlineNet extends NetManager:
	func is_online() -> bool:
		return true

	func is_host() -> bool:
		return my_peer_id == host_peer_id


func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s%s" % [label, (" — " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s%s" % [label, (" — " + detail) if detail != "" else ""])


func _initialize() -> void:
	call_deferred("_run")


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _phys(n: int) -> void:
	for _i in n:
		await physics_frame


func _find_btns(node: Node, txt: String, out: Array) -> void:
	if node is Button and (node as Button).text == txt:
		out.append(node)
	for c in node.get_children():
		_find_btns(c, txt, out)


func _find_btn(node: Node, txt: String) -> Button:
	var found: Array = []
	_find_btns(node, txt, found)
	return found[0] as Button if not found.is_empty() else null


func _mypage_look(body_id: String, wig_id: String) -> Dictionary:
	var lo := MY_PAGE_STORE.switch_body(MY_PAGE_STORE.get_default_loadout(), body_id)
	lo["wig_id"] = wig_id
	lo["hair_tint"] = "silver"
	lo["weapon_id"] = BODY_MORPH.WEAPON_GLOVES
	return MY_PAGE_STORE.sanitize_loadout(lo)


func _look_of_loadout(lo: Dictionary) -> String:
	return "%s|%s|%s" % [lo["body_id"], lo["head_id"], lo["wig_id"]]


# 마이페이지 '저장 및 장착'과 같은 적용(플레이어 리그에 입힘). 저장 파일은 건드리지 않는다.
func _wear_mypage(hud, lo: Dictionary) -> void:
	hud._active_mypage_loadout = lo.duplicate(true)
	hud._apply_mypage_loadout_to_player(hud._active_mypage_loadout, false)


func _rig_look(rig) -> String:
	if rig == null or not is_instance_valid(rig):
		return "<no rig>"
	var asm = rig.get_modular_assembler()
	if asm == null or not is_instance_valid(asm):
		return "<no v2 body>"
	return "%s|%s|%s" % [asm._loaded_v2_body_id, asm._loaded_v2_head_id, asm._loaded_v2_wig_id]


func _slot_rig(hud, idx: int):
	var slots: Array = hud._room_3d_stage.get("slots", [])
	return (slots[idx] as Dictionary).get("rig", null) if idx < slots.size() else null


func _slot_look(hud, idx: int) -> String:
	return _rig_look(_slot_rig(hud, idx))


# 단상 리그에 마이페이지에서 고른 피부·머리색이 남아 있는지
func _slot_has_picked_tints(hud, idx: int) -> bool:
	var rig = _slot_rig(hud, idx)
	var asm = rig.get_modular_assembler() if rig != null else null
	return asm != null and not (asm._picked_tints as Dictionary).is_empty()


func _start_offline(main: MainGame, mode: MainGame.GameMode) -> void:
	main.hud.close_all_modals()
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.match_stocks = 3
	main.items_enabled = true
	main.start_mode(mode)
	await _frames(3)


func _run() -> void:
	print("=== VERIFY ROOM LIVE RULES START ===")
	var main: MainGame = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(6)
	var hud = main.hud
	const DUEL := MainGame.GameMode.DUEL_1V1
	const TEAM := MainGame.GameMode.TEAM_2V2
	const HQ := MainGame.GameMode.HQ_TRAINING

	# ------------------------------------------------------------------
	# 1. 1:1 듀얼 도중 대기방을 연 채로 2:2·결계·5스톡·아이템 OFF 를 고른다 → 열린 동안에도 경기 규칙 그대로
	# ------------------------------------------------------------------
	await _start_offline(main, DUEL)
	var gen0: int = main._match_generation
	hud.toggle_waiting_room()
	await _frames(2)
	_assert(hud._room_overlay.visible and main._menu_open, "room_open_mid_duel")
	hud._room_mode_btns[TEAM].pressed.emit()
	hud._room_stage_btns[ArenaBuilder.StageId.CLOSED_ARENA].pressed.emit()
	hud._room_stock_btns[5].pressed.emit()
	hud._room_item_btn.pressed.emit()
	_assert(
		main.current_mode == DUEL and main.selected_stage == ArenaBuilder.StageId.SKY_ARENA
		and main.match_stocks == 3 and main.items_enabled,
		"room_picks_do_not_touch_live_rules_while_open",
		"mode=%d stage=%d stocks=%d items=%s" % [main.current_mode, main.selected_stage, main.match_stocks, str(main.items_enabled)]
	)
	var summary: String = hud._room_summary_lbl.text
	_assert(summary.begins_with("2:2") and summary.contains("5스톡") and summary.contains("아이템 OFF"),
		"room_overlay_shows_draft_selection", summary)
	# 대기방이 열린 채 경기가 계속 돈다(물리 1초)
	await _phys(60)
	_assert(main.current_mode == DUEL and main._match_generation == gen0 and not main._match_over,
		"live_duel_keeps_running_under_duel_rules_while_room_open", "mode=%d over=%s" % [main.current_mode, str(main._match_over)])
	# 열린 동안 플레이어가 KO(스톡 남음) → 듀얼 규칙: 경기 계속, 2:2 패배로 끝나면 안 된다
	main.player.stocks = 2
	main._on_fighter_ko_or_ringout(main.player, "K.O.!")
	_assert(not main._match_over and main.player.stocks == 2, "player_ko_while_room_open_uses_duel_rules",
		"over=%s player_stocks=%d" % [str(main._match_over), main.player.stocks])
	main.enemy_ai.stocks = 2
	main._on_fighter_ko_or_ringout(main.enemy_ai, "K.O.!")
	_assert(not main._match_over, "enemy_ko_while_room_open_does_not_end_duel", "over=%s" % str(main._match_over))

	# Esc 로 닫기(전투 시작 없이) → 같은 경기, 규칙 그대로, 초안은 버린다
	hud.toggle_waiting_room()
	await _frames(3)
	_assert(not hud._room_overlay.visible and main._match_generation == gen0 and main.current_mode == DUEL
		and main.selected_stage == ArenaBuilder.StageId.SKY_ARENA and main.match_stocks == 3 and main.items_enabled,
		"esc_close_keeps_live_rules", "mode=%d gen=%d/%d" % [main.current_mode, main._match_generation, gen0])
	_assert(str(hud._mode_pill_lbl.text).begins_with("1:1 듀얼"), "hud_mode_pill_still_duel", str(hud._mode_pill_lbl.text))
	main.enemy_ai.stocks = 1
	main._on_fighter_ko_or_ringout(main.enemy_ai, "K.O.!")
	_assert(not main._match_over, "enemy_ko_after_close_does_not_end_duel", "over=%s" % str(main._match_over))
	hud.toggle_waiting_room()
	await _frames(2)
	summary = hud._room_summary_lbl.text
	_assert(summary.begins_with("1:1") and summary.contains("3스톡") and summary.contains("아이템 ON"),
		"reopened_room_shows_live_rules_not_discarded_draft", summary)
	hud.toggle_waiting_room()
	await _frames(2)

	# ------------------------------------------------------------------
	# 2. 듀얼 도중 대기방에서 '연습장'을 고른 채 KO → 스톡 99(연습장 규칙)가 박히면 안 된다
	# ------------------------------------------------------------------
	await _start_offline(main, DUEL)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[HQ].pressed.emit()
	main.player.stocks = 2
	main._on_fighter_ko_or_ringout(main.player, "K.O.!")
	_assert(main.player.stocks == 2 and main.current_mode == DUEL, "hq_pick_while_open_does_not_give_99_stocks",
		"player_stocks=%d mode=%d" % [main.player.stocks, main.current_mode])
	var close_btn := _find_btn(hud._room_overlay, "닫기")
	_assert(close_btn != null, "room_close_button_found")
	if close_btn:
		close_btn.pressed.emit()
	await _frames(3)
	_assert(main.current_mode == DUEL and main.player.stocks == 2, "close_button_keeps_duel_and_stocks",
		"mode=%d player_stocks=%d" % [main.current_mode, main.player.stocks])

	# ------------------------------------------------------------------
	# 3. PvE(스토리 챕터) 도중 대기방에서 1:1·아이템 토글 → PvE 판정·아이템 설정 그대로
	# ------------------------------------------------------------------
	main.hud.close_all_modals()
	main.items_enabled = true
	main.start_story_chapter()
	await _frames(3)
	var pve_gen: int = main._match_generation
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[DUEL].pressed.emit()
	hud._room_item_btn.pressed.emit()
	_assert(main.current_mode == MainGame.GameMode.CHALLENGE and main._is_pve_mode() and main.items_enabled,
		"pve_stays_pve_while_room_open", "mode=%d items=%s" % [main.current_mode, str(main.items_enabled)])
	hud.toggle_waiting_room()
	await _frames(3)
	_assert(main.current_mode == MainGame.GameMode.CHALLENGE and main._match_generation == pve_gen and main.items_enabled,
		"pve_close_keeps_mode_and_items", "mode=%d items=%s" % [main.current_mode, str(main.items_enabled)])

	# ------------------------------------------------------------------
	# 4. 대기방 '전투 시작'은 고른 값을 새 경기에 그대로 반영
	# ------------------------------------------------------------------
	await _start_offline(main, HQ)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[DUEL].pressed.emit()
	hud._room_stage_btns[ArenaBuilder.StageId.CLOSED_ARENA].pressed.emit()
	hud._room_stock_btns[5].pressed.emit()
	hud._room_item_btn.pressed.emit()
	var gen1: int = main._match_generation
	hud._net_start_btn.pressed.emit()
	await _frames(3)
	_assert(main._match_generation > gen1 and main.current_mode == DUEL and not hud._room_overlay.visible,
		"room_start_commits_mode", "mode=%d" % main.current_mode)
	_assert(main.selected_stage == ArenaBuilder.StageId.CLOSED_ARENA and main.match_stocks == 5 and not main.items_enabled
		and main.player.stocks == 5, "room_start_commits_stage_stocks_items",
		"stage=%d stocks=%d items=%s player_stocks=%d" % [main.selected_stage, main.match_stocks, str(main.items_enabled), main.player.stocks])

	# ------------------------------------------------------------------
	# 5. 경기 중 로비 → 로비 '대기방' 탭 → 챌린지 고르고 → 로비로/닫기: 진행 중 경기 그대로
	#    챕터 카드 '대기방 설정'(초안에 모드·스테이지·챕터·제목을 넣고 대기방을 연다)과 같은 초안 → '전투 시작': 그 챕터로 시작
	#    (지금 로비는 챕터 카드 목록(_chal_dynamic_vbox)을 만들지 않아서 카드 버튼 대신 같은 초안을 직접 넣는다)
	# ------------------------------------------------------------------
	var chapters: Array = PveManager.get_all_chapters()
	_assert(chapters.size() >= 2, "story_chapters_exist", "n=%d" % chapters.size())
	var ch_pick := 1 if chapters.size() >= 2 else 0
	var ch_id := str((chapters[ch_pick] as Dictionary).get("id", ""))
	await _start_offline(main, HQ)
	var gen_lb: int = main._match_generation
	hud.show_lobby()
	await _frames(2)
	_assert(hud._lobby_tab_room_btn != null, "lobby_room_tab_button_found")
	if hud._lobby_tab_room_btn != null:
		hud._lobby_tab_room_btn.pressed.emit()
	else:
		hud.toggle_waiting_room()
	await _frames(2)
	_assert(hud._room_overlay.visible and hud._room_return_to_lobby, "room_opened_from_lobby")
	hud._room_mode_btns[MainGame.GameMode.CHALLENGE].pressed.emit()
	_assert(main.current_mode == HQ, "lobby_room_pick_does_not_touch_live_mode", "mode=%d" % main.current_mode)
	hud.toggle_waiting_room()  # 로비에서 열었으니 로비로 돌아간다
	await _frames(2)
	_assert(hud._lobby_overlay.visible and main.current_mode == HQ, "room_back_to_lobby_keeps_live_mode", "mode=%d" % main.current_mode)
	hud.close_all_modals()
	await _frames(3)
	_assert(main.current_mode == HQ and main._match_generation == gen_lb, "lobby_close_keeps_live_match", "mode=%d" % main.current_mode)

	hud.show_lobby()
	await _frames(2)
	hud._room_draft_ensure()
	hud._room_draft_mode = MainGame.GameMode.CHALLENGE
	hud._room_draft_stage = ArenaBuilder.StageId.ROOFTOP_RING
	hud._room_draft_chapter_id = ch_id
	hud._room_selected_title = "[스토리] 테스트 챕터"
	hud.toggle_waiting_room()
	await _frames(2)
	_assert(str(hud._room_summary_lbl.text).begins_with("3-WAVE") and main.current_mode == HQ,
		"chapter_room_setup_shows_challenge_draft", "%s / mode=%d" % [hud._room_summary_lbl.text, main.current_mode])
	hud.close_all_modals()
	await _frames(3)
	_assert(main.current_mode == HQ and hud._room_selected_title == hud.ROOM_DEFAULT_TITLE,
		"discarded_draft_resets_room_title", "mode=%d title=%s" % [main.current_mode, hud._room_selected_title])

	hud.show_lobby()
	await _frames(2)
	hud._room_draft_ensure()
	hud._room_draft_mode = MainGame.GameMode.CHALLENGE
	hud._room_draft_chapter_id = ch_id
	hud.toggle_waiting_room()
	await _frames(2)
	hud._net_start_btn.pressed.emit()
	await _frames(3)
	_assert(main.pve.active_mode == PveManager.PveMode.STORY_CHALLENGE and main.pve.active_run_id == ch_id,
		"room_start_runs_draft_chapter", "mode=%d run=%s want=%s" % [main.pve.active_mode, main.pve.active_run_id, ch_id])

	# ------------------------------------------------------------------
	# 6. 온라인 방 정보(room_created / room_info_updated)는 초안에만 → 로컬 경기 규칙 그대로
	# ------------------------------------------------------------------
	await _start_offline(main, DUEL)
	hud._apply_room_info_to_draft({"mode": "2v2", "stage": int(ArenaBuilder.StageId.CLOSED_ARENA), "title": "테스트 대전방"}, "TEST")
	_assert(main.current_mode == DUEL and main.selected_stage == ArenaBuilder.StageId.SKY_ARENA,
		"room_info_does_not_touch_live_rules", "mode=%d stage=%d" % [main.current_mode, main.selected_stage])
	_assert(hud._room_draft_mode == TEAM and hud._room_draft_stage == ArenaBuilder.StageId.CLOSED_ARENA,
		"room_info_goes_to_draft", "draft_mode=%d draft_stage=%d" % [hud._room_draft_mode, hud._room_draft_stage])

	# ------------------------------------------------------------------
	# 7. 초안을 잡은 뒤 메뉴를 거치지 않고 새 경기가 시작되면(오프라인) 다음에 열 때 그 경기 기준으로 다시 채운다
	# ------------------------------------------------------------------
	await _start_offline(main, DUEL)
	hud._room_draft_ensure()
	main.start_mode(MainGame.GameMode.FFA_4P)
	await _frames(3)
	hud._room_draft_ensure()
	_assert(hud._room_draft_mode == MainGame.GameMode.FFA_4P, "stale_draft_refills_after_new_match", "draft_mode=%d" % hud._room_draft_mode)

	# ------------------------------------------------------------------
	# 8. 듀얼 중 대기방에서 '연습장' 고르고 로비 → 마이룸 '연습장에서 써보기' → 실제로 연습장 시작
	# ------------------------------------------------------------------
	await _start_offline(main, DUEL)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[HQ].pressed.emit()
	hud.show_lobby()
	await _frames(2)
	hud.toggle_myroom()
	await _frames(2)
	var gen_mr: int = main._match_generation
	var try_hq := _find_btn(hud._myroom_overlay, "연습장에서 써보기")
	_assert(try_hq != null, "myroom_try_in_hq_button_found")
	if try_hq:
		try_hq.pressed.emit()
	await _frames(3)
	_assert(main.current_mode == HQ and main._match_generation > gen_mr, "myroom_try_in_hq_starts_hq",
		"mode=%d gen=%d/%d" % [main.current_mode, main._match_generation, gen_mr])

	# ------------------------------------------------------------------
	# 9. 대기방에서 바꾸고 닫은 뒤 R → 하던 모드 그대로 다시
	# ------------------------------------------------------------------
	await _start_offline(main, DUEL)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[MainGame.GameMode.FFA_4P].pressed.emit()
	hud.toggle_waiting_room()
	await _frames(2)
	var gen_r: int = main._match_generation
	var ev := InputEventAction.new()
	ev.action = "restart"
	ev.pressed = true
	main._unhandled_input(ev)
	await _frames(3)
	_assert(main.current_mode == DUEL and main._match_generation > gen_r, "r_restart_replays_live_mode", "mode=%d" % main.current_mode)

	# ------------------------------------------------------------------
	# 10. 캠페인 뒤 HQ '보스전' / 대기방 챌린지 → 스토리 챕터 (캠페인 재진입 금지)
	# ------------------------------------------------------------------
	var cids: Array = PveManager.get_challenge_campaign_ids()
	_assert(not cids.is_empty(), "campaign_ids_exist")
	if not cids.is_empty():
		var cid: String = cids[0]
		main.hud.close_all_modals()
		main.start_challenge_campaign(cid, 2, true)
		await _frames(3)
		_assert(main.pve.is_challenge_campaign_mode(), "campaign_started")
		main.start_mode(HQ)
		await _frames(3)
		var boss_btn := _find_btn(hud._hq_bar, "보스전")
		_assert(boss_btn != null, "hq_boss_button_found")
		if boss_btn:
			boss_btn.pressed.emit()
		await _frames(3)
		_assert(main.pve.active_mode == PveManager.PveMode.STORY_CHALLENGE and main.pve.active_run_id == main.selected_pve_chapter_id,
			"hq_boss_button_starts_story_chapter", "mode=%d run=%s" % [main.pve.active_mode, main.pve.active_run_id])

		main.start_challenge_campaign(cid, 2, true)
		await _frames(3)
		main.start_mode(HQ)
		await _frames(3)
		hud.toggle_waiting_room()
		await _frames(2)
		hud._room_mode_btns[MainGame.GameMode.CHALLENGE].pressed.emit()
		hud._net_start_btn.pressed.emit()
		await _frames(3)
		_assert(main.pve.active_mode == PveManager.PveMode.STORY_CHALLENGE, "room_challenge_starts_story_chapter",
			"mode=%d run=%s" % [main.pve.active_mode, main.pve.active_run_id])

		# 캠페인 결과 '재도전' → 시작했던 스테이지부터
		main.hud.close_all_modals()
		var camp: Dictionary = PveManager.get_challenge_campaign(cid)
		var last_s := maxi(1, int(camp.get("stage_count", 6)))
		main.start_challenge_campaign(cid, last_s, true)
		await _frames(3)
		_assert(main.pve.current_wave == last_s, "campaign_started_at_last_stage", "wave=%d last=%d" % [main.pve.current_wave, last_s])
		hud._last_pve_summary = {"mode": PveManager.PveMode.CHALLENGE_CAMPAIGN, "run_id": cid}
		hud._pve_res_retry_btn.pressed.emit()
		await _frames(3)
		_assert(main.pve.is_challenge_campaign_mode() and main.pve.current_wave == last_s, "campaign_retry_restarts_same_stage",
			"wave=%d expected=%d" % [main.pve.current_wave, last_s])

	# ------------------------------------------------------------------
	# 11. 대기방 단상 외형: 내 마이페이지 외형(몸·머리·가발·머리색)은 내 단상에만 나온다.
	#     단상 리그는 같은 체형의 몸이 이미 있으면 그대로 다시 쓰기 때문에, 내 외형을 그렸던 단상이
	#     다른 사람(온라인 방장·로컬 AI)을 그릴 때 내 외형이 남으면 안 된다.
	#     튜토리얼처럼 다른 체형을 강제로 입은 동안에는 1P 단상도 실제로 싸우는 몸을 그린다.
	# ------------------------------------------------------------------
	var saved_mp: Dictionary = hud._active_mypage_loadout.duplicate(true)
	var dflt_heavy := _look_of_loadout(ModularAvatarAssembler._default_v2_loadout_for_body_morph(BODY_MORPH.BODY_HEAVY))
	var dflt_bal := _look_of_loadout(ModularAvatarAssembler._default_v2_loadout_for_body_morph(BODY_MORPH.BODY_BALANCED))
	var mp_heavy := _mypage_look("body_female_heavy", "wig_06_wolf_cut")
	var mp_bal := _mypage_look("body_female_balanced", "wig_06_wolf_cut")
	await _start_offline(main, DUEL)
	_wear_mypage(hud, mp_heavy)
	hud.toggle_waiting_room()
	await _frames(2)
	_assert(_slot_look(hud, 0) == _look_of_loadout(mp_heavy) and _rig_look(main.player.sd_rig) == _look_of_loadout(mp_heavy),
		"local_1p_podium_shows_my_mypage_look", "podium=%s player=%s" % [_slot_look(hud, 0), _rig_look(main.player.sd_rig)])

	# 코드로 들어간 온라인 방(로컬 대기방을 거쳐 들어가므로 0번 단상에는 이미 내 외형이 있다): 0번 = 방장(뚱이), 1번 = 나
	var real_net: NetManager = main.net
	var fake := FakeOnlineNet.new()
	fake.room_code = "TEST"
	fake.host_peer_id = 1
	fake.my_peer_id = 2
	var heavy_acc := int(BODY_MORPH.get_backing_accessory_id(BODY_MORPH.BODY_HEAVY))
	fake.peers = [
		{"peer_id": 1, "is_host": true, "name": "방장", "acc": heavy_acc},
		{"peer_id": 2, "is_host": false, "name": "나", "acc": heavy_acc},
	]
	main.net = fake
	hud._refresh_room_overlay()
	_assert(_slot_look(hud, 0) == dflt_heavy and not _slot_has_picked_tints(hud, 0), "online_host_podium_is_not_my_look",
		"host=%s want=%s my_tints_left=%s" % [_slot_look(hud, 0), dflt_heavy, str(_slot_has_picked_tints(hud, 0))])
	_assert(_slot_look(hud, 1) == _look_of_loadout(mp_heavy) and _slot_has_picked_tints(hud, 1), "online_guest_podium_is_my_look",
		"me=%s" % _slot_look(hud, 1))

	# 반대로: 온라인에서 1번(나)에 앉았다가 로컬 난투 대기방으로 → 1번 = AI 평범이. 내 마이페이지가 평범이 체형이어도 AI는 기본 외형
	_wear_mypage(hud, mp_bal)
	hud._refresh_room_overlay()
	_assert(_slot_look(hud, 1) == _look_of_loadout(mp_bal), "online_guest_podium_follows_my_new_look", "me=%s" % _slot_look(hud, 1))
	main.net = real_net
	fake.free()
	hud._room_mode_btns[MainGame.GameMode.FFA_4P].pressed.emit()
	await _frames(2)
	_assert(_slot_look(hud, 1) == dflt_bal and not _slot_has_picked_tints(hud, 1), "local_ai_podium_after_online_is_not_my_look",
		"ai=%s want=%s my_tints_left=%s" % [_slot_look(hud, 1), dflt_bal, str(_slot_has_picked_tints(hud, 1))])
	_assert(_slot_look(hud, 0) == _look_of_loadout(mp_bal), "local_1p_podium_back_to_my_look", "1p=%s" % _slot_look(hud, 0))

	# 튜토리얼처럼 날렵이를 강제로 입으면(마이페이지는 뚱이) 1P 단상 = 실제로 싸우는 날렵이
	_wear_mypage(hud, mp_heavy)
	hud._refresh_room_overlay()
	main.player.equip_body_morph(BODY_MORPH.BODY_AGILE, true)
	hud._refresh_room_overlay()
	var fighter_look := _rig_look(main.player.sd_rig)
	_assert(main.player.body_morph_id == BODY_MORPH.BODY_AGILE and _slot_look(hud, 0) == fighter_look,
		"forced_body_podium_matches_fighter", "podium=%s fighter=%s" % [_slot_look(hud, 0), fighter_look])

	hud.close_all_modals()
	await _frames(2)
	_wear_mypage(hud, saved_mp)

	main.hud.close_all_modals()
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.match_stocks = 3
	main.items_enabled = true
	main.queue_free()
	await _frames(2)
	print("=== VERIFY ROOM LIVE RULES: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
