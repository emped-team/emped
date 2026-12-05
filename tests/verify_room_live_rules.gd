extends SceneTree

# 대기방이 진행 중 경기 규칙을 바꾸지 않는지 확인하는 회귀 스위트.
# 메뉴(대기방·로비)가 열려 있어도 뒤의 경기는 계속 돈다(AI는 계속 공격한다). 그래서 대기방 카드·온라인 방 정보로
# 고른 모드·스테이지·스톡·아이템은 대기방 초안에만 담기고, '전투 시작'을 눌렀을 때만 실제 경기 규칙(main.current_mode 등)이 된다.
# 같이 확인: HQ '보스전'·대기방 챌린지가 지난 캠페인을 다시 열지 않는지, 캠페인 '재도전'이 시작 스테이지로 돌아가는지,
# 챌린지 스테이지 고정은 직접 고른 경우만(재도전도 R과 같은 아레나), 대기방 챌린지 문구가 실제로 열리는 것과 같은지,
# 로비 빠른 시작이 대기방에서 고른 스테이지·스톡·아이템을 쓰는지, 메뉴가 열린 채 PvE 버프 창이 떠도 멈추지 않는지,
# 대기방 체형 버튼이 경기 중에는 독처럼 교체 가능할 때만 바꾸되 경기가 끝났거나 탈락한 뒤에는 바꾸는지,
# 무한의 탑·보스 레이드·캠페인 대기방 문구와 스테이지 카드 표시, 그리고 가짜 네트(방장+게스트)로 온라인 방장 시작 경로 전부
# (전투 시작·R·다시 하기·로비/HQ 빠른 시작)가 대기방 초안을 쓰고 경기 끝 방송이 게스트 초안을 낡은 스테이지로 덮지 않는지.
# 같이 확인: 대기방 단상에 내 마이페이지 외형은 내 단상에만 나오는지(17번).
# 실행: godot --headless --rendering-method gl_compatibility --path <emped> -s tests/verify_room_live_rules.gd

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")

var _passed: int = 0
var _failed: int = 0

# 릴레이 없이 온라인 방장(또는 게스트)을 흉내 내는 NetManager. 보낸 패킷을 모으고, room_update 는 릴레이처럼 방 상태에 합친다.
const FAKE_NET_SRC := """
extends NetManager

var fake_online: bool = true
var fake_host: bool = true
var sent: Array = []
var room: Dictionary = {"code": "TEST", "title": "테스트 대전방", "mode": "1v1", "stage": 0, "in_game": false, "rev": 1}

func is_online() -> bool:
	return fake_online

func is_host() -> bool:
	return fake_online and fake_host

func _send_raw(obj: Dictionary) -> void:
	sent.append(obj.duplicate(true))
	if str(obj.get("t", "")) == "room_update":
		for k in ["title", "mode", "stage", "in_game"]:
			if obj.has(k):
				room[k] = obj[k]
		room["rev"] = int(room.get("rev", 1)) + 1
"""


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


func _start_offline(main: MainGame, mode: MainGame.GameMode, stage: ArenaBuilder.StageId = ArenaBuilder.StageId.SKY_ARENA) -> void:
	main.hud.close_all_modals()
	main.selected_stage = stage
	main.match_stocks = 3
	main.items_enabled = true
	main.start_mode(mode)
	await _frames(3)


func _wait_until(cond: Callable, timeout_ms: int) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < timeout_ms:
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _press_restart(main: MainGame) -> void:
	var ev := InputEventAction.new()
	ev.action = "restart"
	ev.pressed = true
	main._unhandled_input(ev)


# 대기방에서 켜진(선택 표시된) 스테이지 카드 id 목록. _set_card_btn_active 가 남기는 _c_flags 의 2번째 비트.
func _lit_stage_cards(hud) -> Array:
	var lit: Array = []
	for st_id in hud._room_stage_btns.keys():
		var b: Button = hud._room_stage_btns[st_id]
		if b.has_meta("_c_flags") and (int(b.get_meta("_c_flags")) & 2) != 0:
			lit.append(int(st_id))
	lit.sort()
	return lit


func _last_sent(fake: Node, t: String, k: String = "") -> Dictionary:
	var arr: Array = fake.get("sent")
	for i in range(arr.size() - 1, -1, -1):
		var p: Dictionary = arr[i]
		if str(p.get("t", "")) != t:
			continue
		if k == "":
			return p
		var d: Variant = p.get("data", {})
		if d is Dictionary and str((d as Dictionary).get("k", "")) == k:
			return d
	return {}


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
	_assert(str(hud._room_title_lbl.text).begins_with("[1:1 듀얼]"), "offline_room_title_follows_draft_duel", str(hud._room_title_lbl.text))
	hud._room_mode_btns[TEAM].pressed.emit()
	_assert(str(hud._room_title_lbl.text).begins_with("[2:2 팀전]"), "offline_room_title_follows_draft_team", str(hud._room_title_lbl.text))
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
	#    초안에 챕터를 넣은 대기방 → 제목·요약이 그 챕터(스토리 챕터 CH.n, 실제 웨이브 수) → '전투 시작': 그 챕터로 시작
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
	hud._room_draft_chapter_id = ch_id
	hud.toggle_waiting_room()
	await _frames(2)
	var ch_cfg: Dictionary = chapters[ch_pick]
	var ch_num := int(ch_cfg.get("chapter_num", ch_pick + 1))
	var ch_waves := (ch_cfg.get("waves", []) as Array).size()
	summary = hud._room_summary_lbl.text
	_assert(summary.begins_with("스토리 챕터 CH.%d" % ch_num) and summary.contains("%d-WAVE" % ch_waves) and main.current_mode == HQ,
		"chapter_room_setup_shows_story_chapter_and_wave_count", "%s / mode=%d" % [summary, main.current_mode])
	_assert(str(hud._room_title_lbl.text).begins_with("[스토리] CH.%d" % ch_num) and str(hud._room_right_team_hdr.text).contains("%d-WAVE" % ch_waves),
		"chapter_room_title_and_boss_header_truthful", "%s / %s" % [hud._room_title_lbl.text, hud._room_right_team_hdr.text])
	hud.close_all_modals()
	await _frames(3)
	hud.toggle_waiting_room()
	await _frames(2)
	_assert(main.current_mode == HQ and str(hud._room_title_lbl.text).begins_with("[연습장]"),
		"discarded_draft_resets_room_title", "mode=%d title=%s" % [main.current_mode, hud._room_title_lbl.text])
	hud.close_all_modals()
	await _frames(2)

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

	const SKY := ArenaBuilder.StageId.SKY_ARENA
	const ROOF := ArenaBuilder.StageId.ROOFTOP_RING
	const CLOSED := ArenaBuilder.StageId.CLOSED_ARENA
	const FFA := MainGame.GameMode.FFA_4P
	const CHAL := MainGame.GameMode.CHALLENGE

	# ------------------------------------------------------------------
	# 11. 대기방 챌린지 스테이지 고정은 스테이지 카드를 직접 눌렀을 때만. 안 누르면 챕터 원래 아레나(요약도 그 아레나).
	#     PvE 결과 '재도전'은 R과 같은 고정값으로 다시 시작한다.
	# ------------------------------------------------------------------
	main.selected_pve_chapter_id = "ch1_pirate_raid"
	var ch1_native := MainGame.stage_from_any(str(PveManager.get_chapter_wave("ch1_pirate_raid", 1).get("stage", "")))
	var live_hq_stage := ROOF if ch1_native != ROOF else CLOSED
	await _start_offline(main, HQ, live_hq_stage)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[CHAL].pressed.emit()
	summary = hud._room_summary_lbl.text
	_assert(summary.begins_with("스토리 챕터 CH.1") and summary.contains(hud._short_stage_name(ch1_native))
		and not summary.contains(hud._short_stage_name(live_hq_stage)),
		"room_challenge_summary_shows_native_arena_when_stage_not_picked", summary)
	hud._net_start_btn.pressed.emit()
	await _frames(3)
	_assert(main.pve.active_run_id == "ch1_pirate_raid" and main._pve_stage_override == -1 and main.selected_stage == ch1_native,
		"room_challenge_without_stage_pick_uses_native_arena",
		"run=%s override=%d stage=%d native=%d" % [main.pve.active_run_id, main._pve_stage_override, main.selected_stage, ch1_native])
	hud._last_pve_summary = {"mode": PveManager.PveMode.STORY_CHALLENGE, "run_id": "ch1_pirate_raid"}
	hud._pve_res_retry_btn.pressed.emit()
	await _frames(3)
	_assert(main._pve_stage_override == -1 and main.selected_stage == ch1_native, "unpinned_result_retry_keeps_native_arena",
		"override=%d stage=%d" % [main._pve_stage_override, main.selected_stage])

	await _start_offline(main, HQ, SKY)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[CHAL].pressed.emit()
	hud._room_stage_btns[CLOSED].pressed.emit()
	summary = hud._room_summary_lbl.text
	_assert(summary.contains(hud._short_stage_name(CLOSED)), "room_challenge_summary_shows_picked_arena", summary)
	_assert(_lit_stage_cards(hud) == [int(CLOSED)], "room_challenge_picked_stage_card_lit", "lit=%s" % str(_lit_stage_cards(hud)))
	hud._net_start_btn.pressed.emit()
	await _frames(3)
	_assert(main._pve_stage_override == CLOSED and main.selected_stage == CLOSED, "room_challenge_stage_pick_pins_waves",
		"override=%d stage=%d" % [main._pve_stage_override, main.selected_stage])
	_press_restart(main)
	await _frames(3)
	_assert(main._pve_stage_override == CLOSED and main.selected_stage == CLOSED, "r_keeps_room_stage_pin",
		"override=%d stage=%d" % [main._pve_stage_override, main.selected_stage])
	hud._last_pve_summary = {"mode": PveManager.PveMode.STORY_CHALLENGE, "run_id": main.pve.active_run_id}
	hud._pve_res_retry_btn.pressed.emit()
	await _frames(3)
	_assert(main._pve_stage_override == CLOSED and main.selected_stage == CLOSED, "result_retry_reuses_same_stage_pin_as_r",
		"override=%d stage=%d" % [main._pve_stage_override, main.selected_stage])

	# ------------------------------------------------------------------
	# 12. 챌린지 캠페인 도중 Esc → 대기방: 요약·제목이 그 캠페인. 모드 카드를 안 누르고 '전투 시작' → R처럼 같은 캠페인.
	#     '챌린지' 카드를 직접 누르면 요약이 스토리 챕터로 바뀌고 그대로 스토리 챕터가 열린다.
	# ------------------------------------------------------------------
	if not cids.is_empty():
		var cid2: String = cids[0]
		var camp2: Dictionary = PveManager.get_challenge_campaign(cid2)
		hud.close_all_modals()
		main.start_challenge_campaign(cid2, 2, true)
		await _frames(3)
		hud.toggle_waiting_room()
		await _frames(2)
		summary = hud._room_summary_lbl.text
		_assert(summary.begins_with("챌린지 캠페인") and summary.contains(str(camp2.get("title", "?"))) and summary.contains("STAGE 2부터"),
			"mid_campaign_room_summary_names_the_campaign", summary)
		_assert(str(hud._room_title_lbl.text).begins_with("[챌린지 캠페인]") and str(hud._room_right_team_hdr.text).contains("STAGE"),
			"mid_campaign_room_title_and_header", "%s / %s" % [hud._room_title_lbl.text, hud._room_right_team_hdr.text])
		_assert(_lit_stage_cards(hud).is_empty(), "unpinned_campaign_room_lights_no_stage_card", "lit=%s" % str(_lit_stage_cards(hud)))
		hud._room_stock_btns[5].pressed.emit()  # 규칙만 바꾸고 모드는 그대로
		hud._net_start_btn.pressed.emit()
		await _frames(3)
		_assert(main.pve.is_challenge_campaign_mode() and main.pve.active_run_id == cid2 and main.pve.current_wave == 2
			and main.match_stocks == 5 and main._pve_stage_override == -1,
			"unchanged_campaign_room_start_restarts_live_campaign",
			"campaign=%s run=%s wave=%d stocks=%d override=%d" % [str(main.pve.is_challenge_campaign_mode()), main.pve.active_run_id, main.pve.current_wave, main.match_stocks, main._pve_stage_override])
		hud.toggle_waiting_room()
		await _frames(2)
		hud._room_mode_btns[CHAL].pressed.emit()
		summary = hud._room_summary_lbl.text
		_assert(summary.begins_with("스토리 챕터"), "challenge_card_press_switches_summary_to_story", summary)
		hud._net_start_btn.pressed.emit()
		await _frames(3)
		_assert(not main.pve.is_challenge_campaign_mode() and main.pve.active_mode == PveManager.PveMode.STORY_CHALLENGE,
			"challenge_card_press_starts_story_chapter", "mode=%d run=%s" % [main.pve.active_mode, main.pve.active_run_id])

	# ------------------------------------------------------------------
	# 12b. 무한의 탑·보스 레이드 도중 대기방: 제목·요약이 1:1 듀얼이 아니라 실제로 다시 열리는 탑·레이드
	# ------------------------------------------------------------------
	hud.close_all_modals()
	main.start_endless_tower(1)
	await _frames(3)
	hud.toggle_waiting_room()
	await _frames(2)
	summary = hud._room_summary_lbl.text
	_assert(str(hud._room_title_lbl.text).begins_with("[무한의 탑]") and summary.begins_with("무한의 탑") and summary.contains("층별 아레나"),
		"tower_room_title_and_summary_truthful", "%s / %s" % [hud._room_title_lbl.text, summary])
	_assert(_lit_stage_cards(hud).is_empty(), "tower_room_lights_no_stage_card", "lit=%s" % str(_lit_stage_cards(hud)))
	hud._net_start_btn.pressed.emit()
	await _frames(3)
	_assert(main.current_mode == MainGame.GameMode.TOWER and main.pve.active_mode == PveManager.PveMode.ENDLESS_TOWER,
		"tower_room_start_restarts_tower", "mode=%d pve=%d" % [main.current_mode, main.pve.active_mode])
	var raids: Array = PveManager.get_boss_raid_presets()
	_assert(not raids.is_empty(), "raid_presets_exist")
	if not raids.is_empty():
		var raid0: Dictionary = raids[0]
		var raid_boss := str((raid0.get("boss_config", {}) as Dictionary).get("name", ""))
		var raid_stage := MainGame.stage_from_any(str(raid0.get("stage", "")))
		hud.close_all_modals()
		main.start_boss_raid(str(raid0.get("id", "")))
		await _frames(3)
		hud.toggle_waiting_room()
		await _frames(2)
		summary = hud._room_summary_lbl.text
		_assert(str(hud._room_title_lbl.text).begins_with("[보스 레이드]") and str(hud._room_title_lbl.text).contains(raid_boss)
			and summary.begins_with("보스 레이드") and summary.contains(hud._short_stage_name(raid_stage)),
			"raid_room_title_and_summary_truthful", "%s / %s / boss=%s" % [hud._room_title_lbl.text, summary, raid_boss])
		_assert(_lit_stage_cards(hud) == [int(raid_stage)], "raid_room_lights_raid_arena", "lit=%s want=%d" % [str(_lit_stage_cards(hud)), raid_stage])
		hud._net_start_btn.pressed.emit()
		await _frames(3)
		_assert(main.current_mode == MainGame.GameMode.RAID and main.pve.active_mode == PveManager.PveMode.BOSS_RAID,
			"raid_room_start_restarts_raid", "mode=%d pve=%d" % [main.current_mode, main.pve.active_mode])

	# ------------------------------------------------------------------
	# 13. 대기방에서 고른 스테이지·스톡·아이템 → 로비로 → 로비 '바로 대전'/'연습장 입장': 고른 값으로 시작(모드는 버튼)
	# ------------------------------------------------------------------
	await _start_offline(main, HQ, SKY)
	hud.show_lobby()
	await _frames(2)
	hud._lobby_tab_room_btn.pressed.emit()
	await _frames(2)
	hud._room_mode_btns[TEAM].pressed.emit()
	hud._room_stage_btns[CLOSED].pressed.emit()
	hud._room_stock_btns[5].pressed.emit()
	hud._room_item_btn.pressed.emit()
	hud.toggle_waiting_room()  # 로비로
	await _frames(2)
	_assert(hud._lobby_overlay.visible and main.current_mode == HQ and main.selected_stage == SKY and main.match_stocks == 3,
		"room_picks_stay_draft_back_in_lobby", "mode=%d stage=%d" % [main.current_mode, main.selected_stage])
	hud._lobby_quick_btn.pressed.emit()
	await _frames(3)
	_assert(main.current_mode == DUEL and main.selected_stage == CLOSED and main.match_stocks == 5 and not main.items_enabled
		and main.player.stocks == 5, "lobby_quick_duel_uses_touched_room_stage_stocks_items",
		"mode=%d stage=%d stocks=%d items=%s player_stocks=%d" % [main.current_mode, main.selected_stage, main.match_stocks, str(main.items_enabled), main.player.stocks])
	await _start_offline(main, HQ, ROOF)
	hud.show_lobby()
	await _frames(2)
	hud._lobby_tab_room_btn.pressed.emit()
	await _frames(2)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._lobby_quick_btn.pressed.emit()
	await _frames(3)
	_assert(main.current_mode == DUEL and main.selected_stage == ROOF and main.match_stocks == 3 and main.items_enabled,
		"lobby_quick_duel_without_room_picks_keeps_live_rules", "stage=%d stocks=%d" % [main.selected_stage, main.match_stocks])
	await _start_offline(main, DUEL, SKY)
	hud.show_lobby()
	await _frames(2)
	hud._lobby_tab_room_btn.pressed.emit()
	await _frames(2)
	hud._room_stage_btns[ROOF].pressed.emit()
	hud.toggle_waiting_room()
	await _frames(2)
	hud._lobby_practice_btn.pressed.emit()
	await _frames(3)
	_assert(main.current_mode == HQ and main.selected_stage == ROOF, "lobby_practice_uses_touched_room_stage",
		"mode=%d stage=%d" % [main.current_mode, main.selected_stage])

	# ------------------------------------------------------------------
	# 14. 웨이브 클리어 직후 대기방을 열어 둔 채 PvE 버프 창이 뜬다 → 메뉴를 정식으로 닫고 뜨고, 고른 뒤 멈추지 않는다
	# ------------------------------------------------------------------
	hud.close_all_modals()
	main.start_story_chapter("ch1_pirate_raid", -1)
	await _frames(3)
	var wave_before: int = main.pve.current_wave
	main._handle_pve_wave_cleared(main._match_generation)
	hud.toggle_waiting_room()  # 클리어 배너가 뜬 0.85초 안에 Esc
	await _frames(2)
	_assert(hud._room_overlay.visible and main._menu_open and main._pve_awaiting_buff, "room_open_during_wave_clear")
	var buff_shown: bool = await _wait_until(func() -> bool: return hud._pve_buff_overlay.visible, 4000)
	_assert(buff_shown, "buff_modal_shows_after_wave_clear")
	_assert(not hud._room_overlay.visible and not main._menu_open and hud._hud_layer.visible and main.player.input_blocked,
		"buff_modal_closes_open_menu_properly",
		"room=%s menu_open=%s hud=%s input_blocked=%s" % [str(hud._room_overlay.visible), str(main._menu_open), str(hud._hud_layer.visible), str(main.player.input_blocked)])
	hud._on_pve_buff_card_pressed(0)
	await _frames(3)
	_assert(not hud._has_any_modal_open() and hud._hud_layer.visible and not main._menu_open and not main.player.input_blocked
		and not main._pve_awaiting_buff and main.pve.current_wave == wave_before + 1,
		"after_buff_pick_player_is_not_frozen",
		"modal=%s hud=%s menu_open=%s input_blocked=%s wave=%d/%d" % [str(hud._has_any_modal_open()), str(hud._hud_layer.visible), str(main._menu_open), str(main.player.input_blocked), main.pve.current_wave, wave_before + 1])

	# ------------------------------------------------------------------
	# 15. 대기방 '3체형' 버튼은 경기에 나와 있으면 하단 독처럼 can_swap_loadout() 일 때만 체형을 바꾼다
	# ------------------------------------------------------------------
	await _start_offline(main, DUEL)
	hud.toggle_waiting_room()
	await _frames(2)
	var bm = load("res://scripts/body_morph_data.gd")
	var body0: String = main.player.body_morph_id
	var other_slot := -1
	for si in bm.BODY_ORDER.size():
		if str(bm.get_body_id_by_slot(si)) != body0:
			other_slot = si
			break
	_assert(other_slot >= 0, "room_body_slot_with_other_body_found", "body0=%s" % body0)
	if other_slot >= 0:
		main.player.state = FighterBase.State.STUNNED
		hud._room_squad_btns[other_slot].pressed.emit()
		_assert(main.player.body_morph_id == body0, "room_body_slot_blocked_while_stunned", "body=%s want=%s" % [main.player.body_morph_id, body0])
		main.player.state = FighterBase.State.IDLE
		hud._room_squad_btns[other_slot].pressed.emit()
		_assert(main.player.body_morph_id == str(bm.get_body_id_by_slot(other_slot)), "room_body_slot_swaps_when_allowed",
			"body=%s" % main.player.body_morph_id)
		var orig_slot: int = bm.BODY_ORDER.find(body0)
		if orig_slot >= 0:
			hud._room_squad_btns[orig_slot].pressed.emit()
	hud.close_all_modals()
	await _frames(2)

	# 15b. 경기 도중 공격·피격으로 막힐 때는 그 이유를, 부활 대기로 막힐 때는 부활 대기라고 알려 준다
	if other_slot >= 0:
		await _start_offline(main, DUEL)
		hud.toggle_waiting_room()
		await _frames(2)
		main.player.state = FighterBase.State.STUNNED
		hud._lobby_toast_lbl.text = ""
		hud._room_squad_btns[other_slot].pressed.emit()
		_assert(main.player.body_morph_id == body0 and str(hud._lobby_toast_lbl.text).contains("공격·피격"),
			"stunned_refusal_toast_says_attack_or_hit", "body=%s toast=%s" % [main.player.body_morph_id, hud._lobby_toast_lbl.text])
		main.player.state = FighterBase.State.IDLE
		hud.close_all_modals()
		await _frames(2)
		# 스톡이 남은 KO → 부활 타이머 동안은 막되 '공격·피격'이라고 하지 않는다. 다시 나오면 바뀐다.
		main.player.stocks = 3
		main.player._trigger_death("K.O.!")
		_assert(main.player.is_dead_or_respawning and main.player.stocks == 2 and not main._match_over, "mid_respawn_setup",
			"dead=%s stocks=%d over=%s" % [str(main.player.is_dead_or_respawning), main.player.stocks, str(main._match_over)])
		hud.toggle_waiting_room()
		await _frames(2)
		hud._lobby_toast_lbl.text = ""
		hud._room_squad_btns[other_slot].pressed.emit()
		var mr_toast := str(hud._lobby_toast_lbl.text)
		_assert(main.player.body_morph_id == body0 and mr_toast.contains("부활") and not mr_toast.contains("공격·피격"),
			"mid_respawn_refusal_toast_is_honest", "body=%s toast=%s" % [main.player.body_morph_id, mr_toast])
		var respawned: bool = await _wait_until(func() -> bool: return not main.player.is_dead_or_respawning, 4000)
		await _phys(2)
		main.player.state = FighterBase.State.IDLE
		hud._room_squad_btns[other_slot].pressed.emit()
		_assert(respawned and main.player.body_morph_id == str(bm.get_body_id_by_slot(other_slot)), "room_body_slot_swaps_after_respawn",
			"respawned=%s body=%s" % [str(respawned), main.player.body_morph_id])
		var back_slot: int = bm.BODY_ORDER.find(body0)
		if back_slot >= 0:
			hud._room_squad_btns[back_slot].pressed.emit()
		hud.close_all_modals()
		await _frames(2)

	# 15c. 마지막 스톡을 잃고 진 뒤(DEAD 그대로, 결과 화면) '대전 대기방' → 다음 경기용 체형·무기를 바꿀 수 있어야 한다
	if other_slot >= 0:
		await _start_offline(main, DUEL)
		main.player.stocks = 1
		main.player._trigger_death("K.O.!")
		var res_shown: bool = await _wait_until(func() -> bool: return hud._result_btn_row.visible, 5000)
		_assert(res_shown and main._match_over and main.player.is_dead_or_respawning and main.player.stocks == 0
			and not main.player.can_swap_loadout(), "duel_lost_result_row_with_dead_player",
			"row=%s over=%s dead=%s stocks=%d" % [str(res_shown), str(main._match_over), str(main.player.is_dead_or_respawning), main.player.stocks])
		var res_room_btn := _find_btn(hud._result_btn_row, "대전 대기방")
		_assert(res_room_btn != null, "result_row_room_button_found")
		if res_room_btn:
			res_room_btn.pressed.emit()
		await _frames(2)
		_assert(hud._room_overlay.visible, "room_open_from_result_row")
		hud._lobby_toast_lbl.text = ""
		hud._room_squad_btns[other_slot].pressed.emit()
		_assert(main.player.body_morph_id == str(bm.get_body_id_by_slot(other_slot)) and not str(hud._lobby_toast_lbl.text).contains("바꿀 수 없습니다"),
			"room_body_slot_swaps_after_lost_match", "body=%s toast=%s" % [main.player.body_morph_id, hud._lobby_toast_lbl.text])
		var gear_row: Node = hud._room_quick_acc_lbl.get_parent()
		var wep_next := _find_btn(gear_row, "▶")
		_assert(wep_next != null, "room_weapon_next_arrow_found")
		var wep0: String = main.player.body_weapon_id
		if wep_next:
			wep_next.pressed.emit()
		_assert(main.player.body_weapon_id != wep0, "room_weapon_arrow_swaps_after_lost_match",
			"weapon=%s before=%s" % [main.player.body_weapon_id, wep0])
		var wep_prev := _find_btn(gear_row, "◀")
		if wep_prev:
			wep_prev.pressed.emit()
		var back_slot2: int = bm.BODY_ORDER.find(body0)
		if back_slot2 >= 0:
			hud._room_squad_btns[back_slot2].pressed.emit()
		_assert(main.player.body_morph_id == body0 and main.player.body_weapon_id == wep0, "room_gear_restored_after_lost_match",
			"body=%s weapon=%s" % [main.player.body_morph_id, main.player.body_weapon_id])
		hud.close_all_modals()
		await _frames(2)

	# 15d. 스토리 챕터에서 져서 PvE 결과가 뜬 뒤 대기방 → 체형 교체 가능
	if other_slot >= 0:
		hud.close_all_modals()
		main.start_story_chapter("ch1_pirate_raid", -1)
		await _frames(3)
		main.player.stocks = 1
		main.player._trigger_death("K.O.!")
		var pve_res_shown: bool = await _wait_until(func() -> bool: return hud._pve_result_overlay.visible, 6000)
		_assert(pve_res_shown and main._match_over and main.player.is_dead_or_respawning, "story_lost_pve_result_shown",
			"result=%s over=%s" % [str(pve_res_shown), str(main._match_over)])
		hud.toggle_waiting_room()
		await _frames(2)
		_assert(hud._room_overlay.visible, "room_open_after_story_lost")
		hud._room_squad_btns[other_slot].pressed.emit()
		_assert(main.player.body_morph_id == str(bm.get_body_id_by_slot(other_slot)), "room_body_slot_swaps_after_story_lost",
			"body=%s" % main.player.body_morph_id)
		var back_slot3: int = bm.BODY_ORDER.find(body0)
		if back_slot3 >= 0:
			hud._room_squad_btns[back_slot3].pressed.emit()
		hud.close_all_modals()
		await _frames(2)

	# 15e. 2:2 팀전에서 혼자 먼저 탈락(스톡 0, 팀원이 남아 경기는 계속) → 대기방에서 다음 경기용 체형 교체 가능
	#      (온라인 게스트가 난투에서 먼저 탈락해 방장의 다음 시작을 기다리는 경우와 같은 상태: DEAD + 스톡 0 + 경기 진행 중)
	if other_slot >= 0:
		await _start_offline(main, TEAM)
		main.player.stocks = 1
		main.player._trigger_death("K.O.!")
		await _frames(2)
		_assert(not main._match_over and main.player.is_dead_or_respawning and main.player.stocks == 0, "team_player_eliminated_match_continues",
			"over=%s dead=%s stocks=%d" % [str(main._match_over), str(main.player.is_dead_or_respawning), main.player.stocks])
		hud.toggle_waiting_room()
		await _frames(2)
		hud._room_squad_btns[other_slot].pressed.emit()
		_assert(main.player.body_morph_id == str(bm.get_body_id_by_slot(other_slot)), "room_body_slot_swaps_when_eliminated_in_running_team_match",
			"body=%s" % main.player.body_morph_id)
		var back_slot4: int = bm.BODY_ORDER.find(body0)
		if back_slot4 >= 0:
			hud._room_squad_btns[back_slot4].pressed.emit()
		hud.close_all_modals()
		await _frames(2)

	# ------------------------------------------------------------------
	# 16. 가짜 네트(방장 + 게스트 1명): 온라인 방장 시작 경로 전부가 대기방 초안(=게스트에게 방송된 방 설정)을 쓴다
	# ------------------------------------------------------------------
	await _start_offline(main, HQ, SKY)
	var fake_script := GDScript.new()
	fake_script.source_code = FAKE_NET_SRC
	var src_err := fake_script.reload()
	_assert(src_err == OK, "fake_net_script_compiles", "err=%d" % src_err)
	var fake = fake_script.new()
	fake.name = "FakeNet"
	fake.room_code = "TEST"
	fake.my_peer_id = 1
	fake.host_peer_id = 1
	fake.peers = [
		{"peer_id": 1, "name": "방장", "team_id": -1, "ready": true},
		{"peer_id": 2, "name": "게스트", "team_id": -1, "ready": true},
	]
	var old_net: NetManager = main.net
	main.add_child(fake)
	main.net = fake
	fake.game_packet.connect(main._on_net_game_packet)
	fake.room_closed.connect(main._on_net_room_closed)
	fake.host_migrated.connect(main._on_net_host_migrated)
	fake.peers_updated.connect(main._on_net_peers_updated)
	hud.bind_main(main)  # HUD 의 방 신호 연결을 가짜 네트로 다시 잇는다(끝에서 로비를 연다)
	old_net.queue_free()
	await _frames(2)
	hud.close_all_modals()
	await _frames(2)

	# 16a. 방에서 1:1·천공·3스톡·아이템 ON → 전투 시작 → 온라인 듀얼
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[DUEL].pressed.emit()
	hud._room_stage_btns[SKY].pressed.emit()
	hud._room_stock_btns[3].pressed.emit()
	if not hud._room_draft_items:
		hud._room_item_btn.pressed.emit()
	hud._net_start_btn.pressed.emit()
	await _frames(3)
	var pkt := _last_sent(fake, "relay", "start")
	_assert(main.is_online_match and main.current_mode == DUEL and int(pkt.get("stage", -1)) == SKY,
		"online_room_start_uses_draft", str(pkt))

	# 16b. (1) 경기 중 방장이 대기방에서 4인 난투·결계·5스톡·아이템 OFF → Esc 로 닫고 R → 재경기(모드 그대로)도 방 설정의 스테이지·스톡·아이템
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[FFA].pressed.emit()
	hud._room_stage_btns[CLOSED].pressed.emit()
	hud._room_stock_btns[5].pressed.emit()
	hud._room_item_btn.pressed.emit()
	_assert(str(fake.room["mode"]) == "FFA" and int(fake.room["stage"]) == CLOSED, "host_room_picks_broadcast_to_guests", str(fake.room))
	_assert(main.is_online_match and main.current_mode == DUEL and main.selected_stage == SKY and main.match_stocks == 3,
		"host_room_picks_do_not_touch_live_online_match", "mode=%d stage=%d" % [main.current_mode, main.selected_stage])
	hud.toggle_waiting_room()
	await _frames(2)
	_assert(hud._room_draft_valid and hud._room_draft_stage == CLOSED, "online_room_close_keeps_draft", "stage=%d" % hud._room_draft_stage)
	var gen_on: int = main._match_generation
	_press_restart(main)
	await _frames(3)
	pkt = _last_sent(fake, "relay", "start")
	_assert(main._match_generation > gen_on and int(pkt.get("mode", -1)) == DUEL and int(pkt.get("stage", -1)) == CLOSED
		and int(pkt.get("stocks", -1)) == 5 and not bool(pkt.get("items", true)),
		"host_r_rematch_uses_room_stage_stocks_items", str(pkt))
	_assert(int(fake.room["stage"]) == CLOSED and main.selected_stage == CLOSED and main.match_stocks == 5,
		"host_r_room_broadcast_matches_draft", str(fake.room))

	# 16c. (1) 결과 '다시 하기'도 방 설정(옥상·1스톡·아이템 ON)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_stage_btns[ROOF].pressed.emit()
	hud._room_stock_btns[1].pressed.emit()
	hud._room_item_btn.pressed.emit()
	hud.toggle_waiting_room()
	await _frames(2)
	var rematch_btn := _find_btn(hud, "다시 하기 (R)")
	_assert(rematch_btn != null, "rematch_button_found")
	gen_on = main._match_generation
	if rematch_btn:
		rematch_btn.pressed.emit()
	await _frames(3)
	pkt = _last_sent(fake, "relay", "start")
	_assert(main._match_generation > gen_on and int(pkt.get("mode", -1)) == DUEL and int(pkt.get("stage", -1)) == ROOF
		and int(pkt.get("stocks", -1)) == 1 and bool(pkt.get("items", false)),
		"host_rematch_button_uses_room_draft", str(pkt))

	# 16d. (1) 로비 '바로 대전'(재경기가 아닌 시작) → 방 설정의 모드까지(2:2·결계)
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[TEAM].pressed.emit()
	hud._room_stage_btns[CLOSED].pressed.emit()
	hud.toggle_waiting_room()
	await _frames(2)
	hud.show_lobby()
	await _frames(2)
	gen_on = main._match_generation
	hud._lobby_quick_btn.pressed.emit()
	await _frames(3)
	pkt = _last_sent(fake, "relay", "start")
	_assert(main._match_generation > gen_on and int(pkt.get("mode", -1)) == TEAM and int(pkt.get("stage", -1)) == CLOSED
		and main.current_mode == TEAM and str(fake.room["mode"]) == "2v2",
		"host_lobby_quick_duel_uses_room_mode_and_stage", str(pkt))

	# 16e. (1) 로비 '연습장 입장'(온라인 연습장) → HQ 바 '1:1 대전' → 방 설정 모드(4인 난투)·스테이지(천공)
	hud.show_lobby()
	await _frames(2)
	hud._lobby_practice_btn.pressed.emit()
	await _frames(3)
	pkt = _last_sent(fake, "relay", "start")
	_assert(main.is_online_match and main.current_mode == HQ and int(pkt.get("mode", -1)) == HQ and int(pkt.get("stage", -1)) == CLOSED,
		"host_lobby_practice_online_uses_room_stage", str(pkt))
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_mode_btns[FFA].pressed.emit()
	hud._room_stage_btns[SKY].pressed.emit()
	hud.toggle_waiting_room()
	await _frames(2)
	var hq_duel_btn := _find_btn(hud._hq_bar, "1:1 대전")
	_assert(hq_duel_btn != null, "hq_bar_duel_button_found")
	gen_on = main._match_generation
	if hq_duel_btn:
		hq_duel_btn.pressed.emit()
	await _frames(3)
	pkt = _last_sent(fake, "relay", "start")
	_assert(main._match_generation > gen_on and int(pkt.get("mode", -1)) == FFA and int(pkt.get("stage", -1)) == SKY,
		"host_hq_bar_duel_uses_room_mode_and_stage", str(pkt))
	# 방 설정이 연습장이면 HQ 바 '1:1 대전'은 연습장을 다시 열지 않고 1:1 대전
	hud.show_lobby()
	await _frames(2)
	hud._lobby_practice_btn.pressed.emit()
	await _frames(3)
	if hq_duel_btn:
		hq_duel_btn.pressed.emit()
	await _frames(3)
	pkt = _last_sent(fake, "relay", "start")
	_assert(int(pkt.get("mode", -1)) == DUEL and main.current_mode == DUEL, "host_hq_bar_duel_from_practice_room_starts_duel", str(pkt))

	# 16f. (2) 경기 중 방장이 대기방에서 스테이지만 옥상으로 → 경기 끝 방송이 방 스테이지를 끝난 경기 스테이지로 덮지 않는다
	var live_on_stage: int = main.selected_stage
	hud.toggle_waiting_room()
	await _frames(2)
	hud._room_stage_btns[ROOF].pressed.emit()
	hud.toggle_waiting_room()
	await _frames(2)
	_assert(int(fake.room["stage"]) == ROOF and live_on_stage != ROOF and main.selected_stage == live_on_stage,
		"host_mid_match_stage_pick_broadcast", "room=%s live=%d" % [str(fake.room), main.selected_stage])
	fake.room["in_game"] = true
	main._finish_online_or_local_match({"text": "테스트 경기 종료", "win_peer": 1, "win_team": -9, "winner": null})
	var end_sent: bool = await _wait_until(func() -> bool: return not bool(fake.room.get("in_game", true)), 5000)
	_assert(end_sent, "online_match_end_room_update_sent")
	var end_upd := _last_sent(fake, "room_update")
	_assert(not end_upd.has("stage") and int(fake.room["stage"]) == ROOF, "match_end_broadcast_keeps_host_room_stage",
		"update=%s room=%s" % [str(end_upd), str(fake.room)])
	fake.fake_host = false  # 같은 방 정보를 받은 게스트
	fake.room_info_updated.emit(fake.room.duplicate())
	hud._room_draft_ensure()
	_assert(hud._room_draft_stage == ROOF, "guest_draft_matches_host_pick_after_match_end", "guest_draft_stage=%d" % hud._room_draft_stage)
	fake.fake_host = true

	# 16g. 방이 닫히면 초안을 버리고 오프라인 대기방 제목으로 돌아간다
	fake.fake_online = false
	fake.room_closed.emit("방이 닫혔습니다")
	await _frames(3)
	_assert(not hud._room_draft_valid and not main.is_online_match and main.current_mode == HQ,
		"room_closed_discards_draft_and_goes_offline", "valid=%s online=%s mode=%d" % [str(hud._room_draft_valid), str(main.is_online_match), main.current_mode])
	hud.toggle_waiting_room()
	await _frames(2)
	_assert(str(hud._room_title_lbl.text).begins_with("[연습장]"), "offline_title_after_room_closed", str(hud._room_title_lbl.text))

	# ------------------------------------------------------------------
	# 17. 대기방 단상 외형: 내 마이페이지 외형(몸·머리·가발·머리색)은 내 단상에만 나온다.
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
	var pre_net: NetManager = main.net
	var fake_on := FakeOnlineNet.new()
	fake_on.room_code = "TEST"
	fake_on.host_peer_id = 1
	fake_on.my_peer_id = 2
	var heavy_acc := int(BODY_MORPH.get_backing_accessory_id(BODY_MORPH.BODY_HEAVY))
	fake_on.peers = [
		{"peer_id": 1, "is_host": true, "name": "방장", "acc": heavy_acc},
		{"peer_id": 2, "is_host": false, "name": "나", "acc": heavy_acc},
	]
	main.net = fake_on
	hud._refresh_room_overlay()
	_assert(_slot_look(hud, 0) == dflt_heavy and not _slot_has_picked_tints(hud, 0), "online_host_podium_is_not_my_look",
		"host=%s want=%s my_tints_left=%s" % [_slot_look(hud, 0), dflt_heavy, str(_slot_has_picked_tints(hud, 0))])
	_assert(_slot_look(hud, 1) == _look_of_loadout(mp_heavy) and _slot_has_picked_tints(hud, 1), "online_guest_podium_is_my_look",
		"me=%s" % _slot_look(hud, 1))

	# 반대로: 온라인에서 1번(나)에 앉았다가 로컬 난투 대기방으로 → 1번 = AI 평범이. 내 마이페이지가 평범이 체형이어도 AI는 기본 외형
	_wear_mypage(hud, mp_bal)
	hud._refresh_room_overlay()
	_assert(_slot_look(hud, 1) == _look_of_loadout(mp_bal), "online_guest_podium_follows_my_new_look", "me=%s" % _slot_look(hud, 1))
	main.net = pre_net
	fake_on.free()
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
