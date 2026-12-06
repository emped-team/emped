extends RefCounted

const UIShonenTheme := preload("res://scripts/ui_shonen_theme.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")

const COL_CYAN := UIShonenTheme.COL_SKY_ACCENT
const COL_BLUE := UIShonenTheme.COL_COBALT
const COL_ORANGE := UIShonenTheme.COL_VERMILION
const COL_GOLD := UIShonenTheme.COL_GOLD
const COL_CRIMSON := UIShonenTheme.COL_CRIMSON
const COL_GREEN := UIShonenTheme.COL_EMERALD
const COL_TEXT := UIShonenTheme.COL_IVORY
const COL_SUBTEXT := UIShonenTheme.COL_SUBTEXT


static func get_ultimate_shortcut_label() -> String:
	if InputMap.has_action("ultimate_skill"):
		for ev in InputMap.action_get_events("ultimate_skill"):
			if ev is InputEventKey:
				var kev := ev as InputEventKey
				var kc: Key = kev.physical_keycode if kev.physical_keycode != KEY_NONE else kev.keycode
				if kc != KEY_NONE:
					var ks := OS.get_keycode_string(kc).strip_edges().to_upper()
					if not ks.is_empty():
						return "Z+XC / %s" % ks
	return "Z+XC / E"


static func format_command_toggle_text(open: bool) -> String:
	return "기술표 [Tab] ▼" if open else "기술표 [Tab] ▲"


static func format_bottom_help_text(is_compact_3body: bool, ult_key: String = "") -> String:
	var uk := ult_key if ult_key != "" else get_ultimate_shortcut_label()
	if is_compact_3body:
		return "[방향×2] 대시  |  [V] 점프  |  [C] 약타  |  [X] 강타  |  [Z+C/X] 특수기  |  [%s] 필살기  |  [X+C] 가드" % uk
	return "[방향×2] 대시  |  [V] 점프  |  [C] 약타  |  [X] 강타  |  [Z+C/X] 특수기  |  [%s] 필살기  |  [X+C] 가드  |  [F] 잡기" % uk


static func format_3body_command_rows(body_morph_id: String, body_weapon_id: String, ult_key: String = "") -> Dictionary:
	var bmeta := BODY_MORPH.get_body_meta(body_morph_id)
	var wmeta := BODY_MORPH.get_weapon_meta(body_weapon_id)
	var w_short: String = str(wmeta.get("name", "맨손 타격"))
	var bcol: Color = bmeta.get("color", COL_CYAN) as Color
	# Same source as fighter_base release_charge_strong() (Heavy's X hold is the Jungwon full-charge swing, not the base slam)
	var cmv := JUNGWON_PROFILE.get_jungwon_charge_move(body_morph_id, body_weapon_id)
	var ch_lbl := str(cmv.get("label", "체형 D꾹!!"))
	if ch_lbl.contains("] "):
		ch_lbl = ch_lbl.split("] ", false, 1)[1]
	var title := "[%s × %s]" % [str(bmeta.get("name", "날렵이")), w_short]
	var uk := ult_key if ult_key != "" else get_ultimate_shortcut_label()
	var rows: Array = []
	if body_morph_id == BODY_MORPH.BODY_AGILE:
		rows = [
			{"key": "0MP 콤보", "move": "C→X(서머솔트)→V→공중 C·C→X · X꾹 %s" % ch_lbl, "col": COL_TEXT},
			{"key": "Z+C", "move": "모래차기 (근중거리 견제 · MP)", "col": COL_CYAN},
			{"key": "Z+X", "move": "회전 올려차기 (적중 시 V 추격 · MP)", "col": bcol},
			{"key": "D+XC", "move": "질풍 급습 (돌진 콤보 시동 · MP)", "col": COL_ORANGE},
			{"key": "V+XC", "move": "공중 어퍼 (적중 시 2차 V 추격 · MP)", "col": Color(0.55, 0.88, 1.0)},
			{"key": uk, "move": "질풍 3연섬 초필살기!! (30MP)", "col": COL_GOLD},
		]
	elif body_morph_id == BODY_MORPH.BODY_HEAVY:
		rows = [
			{"key": "0MP 콤보", "move": "X·X(땅찍→분쇄) · C·C·C(다운) · X꾹 %s" % ch_lbl, "col": COL_TEXT},
			{"key": "Z+C", "move": "핸드 클랩 (전방 충격파 견제 · MP)", "col": COL_CYAN},
			{"key": "Z+X", "move": "대지 강타 (다운 적 OTG 추격 · MP)", "col": COL_ORANGE},
			{"key": "D+XC", "move": "락온 불도저 (돌진 강타 · MP)", "col": COL_CRIMSON},
			{"key": "V+XC", "move": "공중 락온 찍기 (고화력 내려찍기 · MP)", "col": bcol},
			{"key": uk, "move": "대지 분쇄 진동파!! (30MP)", "col": COL_GOLD},
		]
	else:
		rows = [
			{"key": "0MP 콤보", "move": "C·C·X(1차바운드)→대시C→X · X꾹 %s" % ch_lbl, "col": COL_TEXT},
			{"key": "Z+C", "move": "더킹 훅 (회피 반격 · MP)", "col": COL_CYAN},
			{"key": "Z+X", "move": "확정 바운드 스매시 (안정 2차 바운드 · MP)", "col": bcol},
			{"key": "D+XC", "move": "마나 바운드 연장 (고숙련 대시 훅 · MP)", "col": COL_ORANGE},
			{"key": "V+XC", "move": "공중 바운드 (공중 콤보 연결 · MP)", "col": Color(0.76, 0.88, 1.0)},
			{"key": uk, "move": "크림슨 2연격 초필살기!! (30MP)", "col": COL_GOLD},
		]
	return {
		"title": title,
		"rows": rows,
	}


static func apply_command_sheet(
	title_lbl: Label,
	rows_cache: Array[Dictionary],
	player: FighterBase,
	universe_short_fn: Callable
) -> void:
	if rows_cache.is_empty() or not is_instance_valid(player):
		return
	var rows: Array = []
	if player.body_morph_id != "":
		var bw_id: String = player.body_weapon_id if "body_weapon_id" in player else BODY_MORPH.WEAPON_BARE
		var formatted := format_3body_command_rows(player.body_morph_id, bw_id, get_ultimate_shortcut_label())
		if title_lbl:
			title_lbl.text = str(formatted["title"])
		rows = formatted["rows"]
	else:
		var acc_name := str(player.accessory_cfg.get("name", ""))
		var acc_univ := str(universe_short_fn.call(str(player.accessory_cfg.get("universe", ""))))
		if title_lbl:
			title_lbl.text = "[%s] %s" % [acc_univ, acc_name]
		rows = UIShonenTheme.parse_accessory_command_rows(player.accessory_id, player.style_cfg, player.accessory_cfg)
	var count := mini(rows.size(), rows_cache.size())
	for i in count:
		var r_data: Dictionary = rows[i]
		var r_ui: Dictionary = rows_cache[i]
		var k_lbl: Label = r_ui["key_lbl"]
		var m_lbl: Label = r_ui["move_lbl"]
		var k_st: StyleBoxFlat = r_ui["key_style"]
		var row_col: Color = r_data["col"]
		k_lbl.text = str(r_data["key"])
		m_lbl.text = str(r_data["move"])
		m_lbl.add_theme_color_override("font_color", COL_TEXT if i < 2 else row_col.lightened(0.18))
		k_st.bg_color = Color(row_col.r * 0.34 + 0.07, row_col.g * 0.28 + 0.05, row_col.b * 0.24 + 0.06, 0.98)


static func build_command_sheet(
	parent: Control,
	rows_cache: Array[Dictionary],
	make_compact_pill_btn: Callable,
	on_toggle: Callable
) -> Dictionary:
	var wrap := VBoxContainer.new()
	wrap.name = "CommandCheatSheet"
	wrap.anchor_left = 1.0
	wrap.anchor_right = 1.0
	wrap.anchor_top = 1.0
	wrap.anchor_bottom = 1.0
	wrap.offset_left = -284
	wrap.offset_right = -14
	wrap.offset_top = -278
	wrap.offset_bottom = -74
	wrap.alignment = BoxContainer.ALIGNMENT_END
	wrap.add_theme_constant_override("separation", 4)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(wrap)

	var toggle_row := HBoxContainer.new()
	toggle_row.alignment = BoxContainer.ALIGNMENT_END
	toggle_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(toggle_row)

	var toggle_btn: Button = make_compact_pill_btn.call("기술표 [Tab] ▼", Color(0.24, 0.18, 0.22))
	toggle_btn.pressed.connect(on_toggle)
	toggle_row.add_child(toggle_btn)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(COL_GOLD, 8, 9, 7))
	wrap.add_child(panel)

	var cs_v := VBoxContainer.new()
	cs_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cs_v.add_theme_constant_override("separation", 3)
	panel.add_child(cs_v)

	var title_lbl := Label.new()
	title_lbl.text = "[날렵이 × 맨손 타격]"
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(title_lbl, 11, COL_GOLD, 2)
	cs_v.add_child(title_lbl)

	var cs_sep := ColorRect.new()
	cs_sep.custom_minimum_size = Vector2(0, 1)
	cs_sep.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.45)
	cs_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cs_v.add_child(cs_sep)

	var rows_vbox := VBoxContainer.new()
	rows_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows_vbox.add_theme_constant_override("separation", 2)
	cs_v.add_child(rows_vbox)

	rows_cache.clear()
	for _r_idx in 6:
		var r_h := HBoxContainer.new()
		r_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r_h.add_theme_constant_override("separation", 6)
		rows_vbox.add_child(r_h)

		var k_box := PanelContainer.new()
		k_box.custom_minimum_size = Vector2(46, 0)
		k_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var k_st := UIShonenTheme.make_keycap_style(COL_GOLD)
		k_box.add_theme_stylebox_override("panel", k_st)
		r_h.add_child(k_box)

		var k_lbl := Label.new()
		k_lbl.text = "Z+XC"
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(k_lbl, 10, Color.WHITE, 1)
		k_box.add_child(k_lbl)

		var m_lbl := Label.new()
		m_lbl.text = ""
		m_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_lbl.clip_text = true
		m_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		m_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(m_lbl, 11, COL_TEXT, 1)
		r_h.add_child(m_lbl)

		rows_cache.append({
			"key_lbl": k_lbl,
			"move_lbl": m_lbl,
			"key_style": k_st,
		})

	return {
		"wrap": wrap,
		"toggle_btn": toggle_btn,
		"panel": panel,
		"title_lbl": title_lbl,
		"rows_vbox": rows_vbox,
	}


static func build_bottom_key_bar(bottom_wrap: VBoxContainer) -> Dictionary:
	var key_bar := PanelContainer.new()
	key_bar.name = "BottomKeycapGuideStrip"
	key_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	key_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kb_st := StyleBoxFlat.new()
	kb_st.bg_color = Color(0.045, 0.045, 0.072, 0.88)
	kb_st.border_color = Color(0.30, 0.34, 0.44, 0.72)
	kb_st.border_width_left = 1
	kb_st.border_width_right = 1
	kb_st.border_width_top = 1
	kb_st.border_width_bottom = 2
	kb_st.set_corner_radius_all(4)
	kb_st.content_margin_left = 10
	kb_st.content_margin_right = 10
	kb_st.content_margin_top = 4
	kb_st.content_margin_bottom = 4
	kb_st.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	kb_st.shadow_size = 3
	kb_st.shadow_offset = Vector2(0, 2)
	key_bar.add_theme_stylebox_override("panel", kb_st)
	bottom_wrap.add_child(key_bar)

	var strip := HBoxContainer.new()
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 8)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_bar.add_child(strip)

	var key_specs: Array[Dictionary] = [
		{"key": "←→×2", "act": "대시", "col": COL_CYAN},
		{"key": "V", "act": "점프", "col": COL_GREEN},
		{"key": "C", "act": "약공격", "col": COL_TEXT},
		{"key": "X", "act": "강공격", "col": COL_ORANGE},
		{"key": "X+C", "act": "가드", "col": COL_BLUE},
		{"key": "Z+C/X", "act": "특수기", "col": COL_CYAN},
		{"key": "Z+XC", "act": "필살기", "col": COL_GOLD},
		{"key": "H", "act": "가이드", "col": COL_SUBTEXT},
	]
	for item in key_specs:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override("separation", 4)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(pair)

		var accent: Color = item["col"] as Color
		var cap := PanelContainer.new()
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cap_st := StyleBoxFlat.new()
		cap_st.bg_color = Color(0.11, 0.12, 0.17, 0.98)
		cap_st.border_color = Color(accent.r * 0.72 + 0.10, accent.g * 0.72 + 0.10, accent.b * 0.72 + 0.12, 0.92)
		cap_st.border_width_left = 1
		cap_st.border_width_right = 1
		cap_st.border_width_top = 1
		cap_st.border_width_bottom = 2
		cap_st.set_corner_radius_all(3)
		cap_st.content_margin_left = 5
		cap_st.content_margin_right = 5
		cap_st.content_margin_top = 1
		cap_st.content_margin_bottom = 1
		cap.add_theme_stylebox_override("panel", cap_st)
		pair.add_child(cap)

		var kl := Label.new()
		kl.text = str(item["key"])
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(kl, 10, Color.WHITE if accent != COL_GOLD else COL_GOLD, 0)
		cap.add_child(kl)

		var al := Label.new()
		al.text = str(item["act"])
		al.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(al, 11, COL_SUBTEXT if str(item["key"]) == "H" else COL_TEXT, 1)
		pair.add_child(al)

	# Keep _hud_help_lbl hidden inside for legacy text-update compatibility
	var help_lbl := Label.new()
	help_lbl.text = format_bottom_help_text(true, get_ultimate_shortcut_label())
	help_lbl.visible = false
	help_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(help_lbl)

	return {
		"key_bar": key_bar,
		"help_lbl": help_lbl,
		"strip": strip,
	}


static func build_tutorial_banner(
	top_center: VBoxContainer,
	make_compact_pill_btn: Callable,
	on_skip: Callable
) -> Dictionary:
	var banner_panel := PanelContainer.new()
	banner_panel.visible = false
	banner_panel.custom_minimum_size = Vector2(540, 0)
	banner_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var st := UIShonenTheme.make_panel_box(COL_GOLD, 12, 10, 6, Color(0.08, 0.09, 0.14, 0.96), Color(0.05, 0.05, 0.09, 0.96))
	banner_panel.add_theme_stylebox_override("panel", st)
	top_center.add_child(banner_panel)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 5)
	banner_panel.add_child(tv)

	var hdr_h := HBoxContainer.new()
	hdr_h.add_theme_constant_override("separation", 8)
	tv.add_child(hdr_h)

	var step_chip := PanelContainer.new()
	step_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sc_st := StyleBoxFlat.new()
	sc_st.bg_color = COL_GOLD
	sc_st.border_color = UIShonenTheme.COL_INK_PURE
	sc_st.set_border_width_all(2)
	sc_st.set_corner_radius_all(3)
	sc_st.content_margin_left = 8
	sc_st.content_margin_right = 8
	sc_st.content_margin_top = 2
	sc_st.content_margin_bottom = 2
	step_chip.add_theme_stylebox_override("panel", sc_st)
	hdr_h.add_child(step_chip)

	var step_lbl := Label.new()
	step_lbl.text = "STEP 1 / 6"
	UIShonenTheme.style_bold_label(step_lbl, 13, UIShonenTheme.COL_INK_PURE, 0)
	step_chip.add_child(step_lbl)

	var title_lbl := Label.new()
	title_lbl.text = "이동 및 대시"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_title_label(title_lbl, 17, UIShonenTheme.COL_IVORY, 2)
	hdr_h.add_child(title_lbl)

	var skip_btn: Button = make_compact_pill_btn.call("건너뛰기 → 로비", Color(0.26, 0.22, 0.26))
	skip_btn.add_theme_font_size_override("font_size", 12)
	skip_btn.pressed.connect(on_skip)
	hdr_h.add_child(skip_btn)

	var mid_h := HBoxContainer.new()
	mid_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_h.add_theme_constant_override("separation", 10)
	tv.add_child(mid_h)

	var keycaps_box := HBoxContainer.new()
	keycaps_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keycaps_box.add_theme_constant_override("separation", 5)
	mid_h.add_child(keycaps_box)

	var desc_lbl := Label.new()
	desc_lbl.text = "방향키로 이동하고 같은 방향을 두 번 눌러 대시하세요!"
	desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_regular_label(desc_lbl, 14, UIShonenTheme.COL_IVORY)
	mid_h.add_child(desc_lbl)

	var bot_row := HBoxContainer.new()
	bot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_row.add_theme_constant_override("separation", 8)
	tv.add_child(bot_row)

	var progress_lbl := Label.new()
	progress_lbl.text = "0 / 1"
	UIShonenTheme.style_bold_label(progress_lbl, 12, COL_GREEN, 1)
	bot_row.add_child(progress_lbl)

	var hint_lbl := Label.new()
	hint_lbl.text = "훈련 더미는 먼저 공격하지 않습니다 — 키감을 천천히 익혀보세요!"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint_lbl.clip_text = true
	hint_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UIShonenTheme.style_regular_label(hint_lbl, 12, COL_SUBTEXT)
	bot_row.add_child(hint_lbl)

	return {
		"panel": banner_panel,
		"step_lbl": step_lbl,
		"title_lbl": title_lbl,
		"skip_btn": skip_btn,
		"keycaps_box": keycaps_box,
		"desc_lbl": desc_lbl,
		"progress_lbl": progress_lbl,
		"hint_lbl": hint_lbl,
	}


static func apply_tutorial_state(
	step_lbl: Label,
	title_lbl: Label,
	desc_lbl: Label,
	hint_lbl: Label,
	progress_lbl: Label,
	keycaps_box: HBoxContainer,
	info: Dictionary
) -> void:
	var s_num := int(info.get("step", 1))
	var tot := int(info.get("total", 6))
	var title := str(info.get("title", ""))
	var desc := str(info.get("desc", ""))
	var hint := str(info.get("hint", ""))
	var prog := str(info.get("progress_text", ""))
	var flashed := bool(info.get("cleared_flash", false))
	var keycaps: Array = info.get("keycaps", [])
	if step_lbl:
		step_lbl.text = "STEP %d / %d" % [s_num, tot]
	if title_lbl:
		title_lbl.text = "★ STEP 완료! 다음 미션 준비 중..." if flashed else title
		title_lbl.add_theme_color_override("font_color", COL_GREEN if flashed else UIShonenTheme.COL_IVORY)
	if desc_lbl:
		desc_lbl.text = desc
	if hint_lbl:
		hint_lbl.text = hint
	if progress_lbl:
		progress_lbl.text = prog
	if keycaps_box:
		for c in keycaps_box.get_children():
			keycaps_box.remove_child(c)
			c.queue_free()
		for kc in keycaps:
			var kp := PanelContainer.new()
			kp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var kp_st := UIShonenTheme.make_keycap_style(COL_GOLD)
			kp_st.bg_color = Color(0.14, 0.12, 0.16, 0.98)
			kp_st.border_color = COL_GOLD
			kp.add_theme_stylebox_override("panel", kp_st)
			var kl := Label.new()
			kl.text = str(kc)
			kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIShonenTheme.style_bold_label(kl, 14, Color.WHITE, 0)
			kp.add_child(kl)
			keycaps_box.add_child(kp)


static func build_welcome_modal(
	parent: Control,
	make_screen_panel: Callable,
	make_panel_header_strip: Callable,
	make_sub_panel: Callable,
	make_pill_btn: Callable,
	on_start_tutorial: Callable,
	on_dismiss: Callable
) -> Dictionary:
	var overlay := ColorRect.new()
	overlay.name = "WelcomeGuideOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.02, 0.04, 0.80)
	overlay.visible = false
	parent.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card: PanelContainer = make_screen_panel.call(COL_GOLD)
	card.custom_minimum_size = Vector2(610, 0)
	center.add_child(card)

	var wv := VBoxContainer.new()
	wv.add_theme_constant_override("separation", 12)
	card.add_child(wv)

	var hdr: PanelContainer = make_panel_header_strip.call("HeroCraft 처음 오셨나요? 한눈에 가이드", "초보자 안내", COL_GOLD)
	wv.add_child(hdr)

	var intro_lbl := Label.new()
	intro_lbl.text = "HeroCraft는 키보드만으로 즐기는 오리지널 3체형 격투 액션 게임입니다."
	intro_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_bold_label(intro_lbl, 15, UIShonenTheme.COL_IVORY, 0)
	wv.add_child(intro_lbl)

	var tips_box: PanelContainer = make_sub_panel.call(COL_CYAN)
	wv.add_child(tips_box)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 6)
	tips_box.add_child(tv)

	for tip_line in [
		"1. 조작법 (마우스 0%): 방향키 이동 · [C] 약공격 · [X] 강공격 · [X+C] 가드 · [V] 점프 · [Z] 록온",
		"2. 3체형 × 공용 무기: 날렵이·평범이·뚱이와 공용 무기 조합으로 완전히 다른 콤보를 즐기세요!",
		"3. 비틱 상점 & 10초 멀티: [★ 비틱 상점]에서 승리/도발 이모션을 뽑고, [방 만들기]로 친구를 초대하세요."
	]:
		var tl := Label.new()
		tl.text = tip_line
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UIShonenTheme.style_regular_label(tl, 14, COL_TEXT)
		tv.add_child(tl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	wv.add_child(btn_row)

	var tut_btn: Button = make_pill_btn.call("★ 30초 조작 튜토리얼 시작 (추천!)", COL_GREEN, true)
	tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_btn.custom_minimum_size = Vector2(0, 48)
	UIShonenTheme.style_button_font(tut_btn, 16, true, 1)
	tut_btn.pressed.connect(on_start_tutorial)
	btn_row.add_child(tut_btn)

	var lobby_btn: Button = make_pill_btn.call("▶ 바로 로비 입장", COL_BLUE, true)
	lobby_btn.custom_minimum_size = Vector2(180, 48)
	UIShonenTheme.style_button_font(lobby_btn, 15, true, 1)
	lobby_btn.pressed.connect(on_dismiss)
	btn_row.add_child(lobby_btn)

	return {
		"overlay": overlay,
		"card": card,
	}


static func build_tutorial_complete_modal(
	parent: Control,
	make_screen_panel: Callable,
	make_panel_header_strip: Callable,
	make_pill_btn: Callable,
	on_start_duel: Callable,
	on_show_lobby: Callable
) -> Dictionary:
	var overlay := ColorRect.new()
	overlay.name = "TutorialCompleteOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.02, 0.04, 0.78)
	overlay.visible = false
	parent.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card: PanelContainer = make_screen_panel.call(COL_GREEN)
	card.custom_minimum_size = Vector2(540, 0)
	center.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	card.add_child(cv)

	var hdr: PanelContainer = make_panel_header_strip.call("튜토리얼 완료! 준비 완료!", "초보 탈출", COL_GREEN)
	cv.add_child(hdr)

	var sub_lbl := Label.new()
	sub_lbl.text = "핵심 6가지 조작을 모두 마스터했습니다! 바로 첫 대전을 즐겨보세요."
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_regular_label(sub_lbl, 15, UIShonenTheme.COL_IVORY)
	cv.add_child(sub_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	cv.add_child(btn_row)

	var ai_btn: Button = make_pill_btn.call("▶ 입문 AI와 첫 대전 시작!", COL_ORANGE, true)
	ai_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ai_btn.custom_minimum_size = Vector2(0, 48)
	UIShonenTheme.style_button_font(ai_btn, 16, true, 1)
	ai_btn.pressed.connect(on_start_duel)
	btn_row.add_child(ai_btn)

	var lobby_btn: Button = make_pill_btn.call("◀ 로비로 이동하기", COL_BLUE, true)
	lobby_btn.custom_minimum_size = Vector2(180, 48)
	UIShonenTheme.style_button_font(lobby_btn, 15, true, 1)
	lobby_btn.pressed.connect(on_show_lobby)
	btn_row.add_child(lobby_btn)

	return {
		"overlay": overlay,
		"sub_lbl": sub_lbl,
	}
