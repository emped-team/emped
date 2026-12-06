extends RefCounted

const UIShonenTheme := preload("res://scripts/ui_shonen_theme.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")

const COL_CYAN := UIShonenTheme.COL_SKY_ACCENT
const COL_BLUE := UIShonenTheme.COL_COBALT
const COL_ORANGE := UIShonenTheme.COL_VERMILION
const COL_GOLD := UIShonenTheme.COL_GOLD
const COL_CRIMSON := UIShonenTheme.COL_CRIMSON
const COL_TEXT := UIShonenTheme.COL_IVORY
const COL_SUBTEXT := UIShonenTheme.COL_SUBTEXT
const EMPTY_DICT := {}


static func evaluate_combo_grade(count: int) -> Dictionary:
	if count >= 20:
		return {
			"grade_txt": "UNBELIEVABLE!!",
			"count_col": COL_GOLD,
			"grade_bg": COL_CRIMSON,
			"grade_txt_col": COL_GOLD,
		}
	if count >= 15:
		return {
			"grade_txt": "AMAZING!!",
			"count_col": COL_CRIMSON,
			"grade_bg": Color(0.68, 0.12, 0.20, 0.98),
			"grade_txt_col": COL_GOLD,
		}
	if count >= 10:
		return {
			"grade_txt": "EXCELLENT!",
			"count_col": COL_ORANGE,
			"grade_bg": Color(0.76, 0.26, 0.08, 0.98),
			"grade_txt_col": Color.WHITE,
		}
	if count >= 5:
		return {
			"grade_txt": "GREAT!",
			"count_col": COL_GOLD,
			"grade_bg": Color(0.56, 0.36, 0.06, 0.96),
			"grade_txt_col": COL_GOLD,
		}
	return {
		"grade_txt": "GOOD!",
		"count_col": COL_CYAN,
		"grade_bg": Color(0.10, 0.24, 0.38, 0.96),
		"grade_txt_col": COL_TEXT,
	}


static func evaluate_combo_milestone(count: int, last_combo_count: int) -> Dictionary:
	if count >= 20 and last_combo_count < 20:
		return {
			"triggered": true,
			"text": "20 HIT! // UNBELIEVABLE!!",
			"color": COL_GOLD,
			"duration": 1.15,
		}
	if count >= 10 and last_combo_count < 10:
		return {
			"triggered": true,
			"text": "10 HIT! // RUSH BONUS",
			"color": COL_ORANGE,
			"duration": 0.95,
		}
	if count >= 30 and (count % 10 == 0) and last_combo_count < count:
		return {
			"triggered": true,
			"text": "%d HIT! // GODLIKE!!" % count,
			"color": COL_GOLD,
			"duration": 1.25,
		}
	return {"triggered": false}


static func apply_combo_update(
	refs: Dictionary,
	count: int,
	move_label: String,
	last_combo_count: int,
	current_milestone_timer: float
) -> Dictionary:
	var combo_box: VBoxContainer = refs.get("combo_box")
	if combo_box == null:
		return {
			"pop_scale": 1.0,
			"milestone_timer": current_milestone_timer,
			"last_combo_count": last_combo_count,
			"refresh_telemetry": false,
		}
	var count_lbl: Label = refs.get("count_lbl")
	var move_lbl: Label = refs.get("move_lbl")
	var rank_lbl: Label = refs.get("rank_lbl")
	var grade_style: StyleBoxFlat = refs.get("grade_style")
	var milestone_lbl: Label = refs.get("milestone_lbl")
	var dmg_lbl: Label = refs.get("dmg_lbl")
	var just_badge: PanelContainer = refs.get("just_badge")

	var next_milestone_timer := current_milestone_timer
	if count >= 2:
		combo_box.visible = true
		count_lbl.text = "%d HIT!" % count
		move_lbl.text = move_label

		var grade := evaluate_combo_grade(count)
		rank_lbl.text = str(grade["grade_txt"])
		rank_lbl.add_theme_color_override("font_color", grade["grade_txt_col"] as Color)
		count_lbl.add_theme_color_override("font_color", grade["count_col"] as Color)
		if grade_style:
			grade_style.bg_color = grade["grade_bg"] as Color

		# Milestone celebration banner when crossing 10 / 20 / 30 hits!
		if milestone_lbl:
			var ms := evaluate_combo_milestone(count, last_combo_count)
			if bool(ms.get("triggered", false)):
				milestone_lbl.text = str(ms["text"])
				milestone_lbl.add_theme_color_override("font_color", ms["color"] as Color)
				milestone_lbl.visible = true
				next_milestone_timer = float(ms["duration"])

		var next_pop := 1.14 if count >= 10 else 1.10
		combo_box.pivot_offset = Vector2(combo_box.size.x, combo_box.size.y * 0.5)
		return {
			"pop_scale": next_pop,
			"milestone_timer": next_milestone_timer,
			"last_combo_count": count,
			"refresh_telemetry": true,
		}
	else:
		combo_box.visible = false
		combo_box.scale = Vector2.ONE
		if milestone_lbl:
			milestone_lbl.visible = false
			next_milestone_timer = 0.0
		if dmg_lbl:
			dmg_lbl.visible = false
		if just_badge:
			just_badge.visible = false
		return {
			"pop_scale": 1.0,
			"milestone_timer": next_milestone_timer,
			"last_combo_count": 0,
			"refresh_telemetry": false,
		}


static func tick_combo_visuals(
	delta: float,
	combo_box: VBoxContainer,
	milestone_lbl: Label,
	pop_scale: float,
	milestone_timer: float
) -> Vector2:
	var next_pop := pop_scale
	var next_ms := milestone_timer
	if combo_box != null and combo_box.visible and next_pop > 1.0:
		next_pop = lerpf(next_pop, 1.0, clampf(delta * 16.0, 0.0, 1.0))
		if absf(next_pop - 1.0) < 0.005:
			next_pop = 1.0
		var piv_tgt := Vector2(combo_box.size.x, combo_box.size.y * 0.5)
		if combo_box.pivot_offset != piv_tgt:
			combo_box.pivot_offset = piv_tgt
		combo_box.scale = Vector2.ONE * next_pop

	if next_ms > 0.0:
		next_ms -= delta
		if next_ms <= 0.0 and milestone_lbl:
			milestone_lbl.visible = false
	return Vector2(next_pop, next_ms)


static func format_damage_label(dmg_tenths: int) -> String:
	return "누적 대미지: %.1f" % (float(dmg_tenths) * 0.1)


static func format_combo_dmg_badge(dmg_tenths: int) -> String:
	return "%.1f DMG" % (float(dmg_tenths) * 0.1)


static func format_max_damage_label(max_tenths: int) -> String:
	return "최고 기록: %.1f" % (float(max_tenths) * 0.1)


static func format_frame_info(st_f: int, rec_f: int) -> Dictionary:
	if st_f > 0 or rec_f > 0:
		return {
			"text": "발생 %dF · 후딜 %dF" % [st_f, rec_f],
			"color": Color(0.76, 0.94, 1.0),
		}
	return {
		"text": "발생 --F · 후딜 --F",
		"color": COL_SUBTEXT,
	}


static func apply_telemetry(
	refs: Dictionary,
	mp_decay_chip: PanelContainer,
	show_lab: bool,
	c_dmg: float,
	c_max: float,
	st_f: int,
	rec_f: int,
	cache_lab_vis: int,
	cache_dmg_tenths: int,
	cache_max_tenths: int,
	cache_st_f: int,
	cache_rec_f: int
) -> Dictionary:
	if mp_decay_chip:
		mp_decay_chip.visible = false

	var lab_i := 1 if show_lab else 0
	var dmg_tenths := int(round(maxf(0.0, c_dmg) * 10.0))
	var max_tenths := int(round(maxf(0.0, c_max) * 10.0))
	var dirty := false

	if lab_i != cache_lab_vis:
		dirty = true
		var training_panel: PanelContainer = refs.get("training_panel")
		if training_panel:
			training_panel.visible = show_lab

	if dmg_tenths != cache_dmg_tenths:
		dirty = true
		var training_dmg_lbl: Label = refs.get("training_dmg_lbl")
		if training_dmg_lbl:
			training_dmg_lbl.text = format_damage_label(dmg_tenths)
			training_dmg_lbl.add_theme_color_override("font_color", COL_CYAN.lightened(0.28) if dmg_tenths > 0 else COL_TEXT)
		var combo_dmg_lbl: Label = refs.get("combo_dmg_lbl")
		if combo_dmg_lbl:
			combo_dmg_lbl.visible = (dmg_tenths > 0)
			if dmg_tenths > 0:
				combo_dmg_lbl.text = format_combo_dmg_badge(dmg_tenths)

	if max_tenths != cache_max_tenths:
		dirty = true
		var training_max_lbl: Label = refs.get("training_max_lbl")
		if training_max_lbl:
			training_max_lbl.text = format_max_damage_label(max_tenths)

	# CEO/JW directive: completely disable/hide JUST! / JUST CANCEL popup & counter UI
	var training_just_panel: PanelContainer = refs.get("training_just_panel")
	if training_just_panel != null and training_just_panel.visible:
		training_just_panel.visible = false
	var training_just_lbl: Label = refs.get("training_just_lbl")
	if training_just_lbl != null and training_just_lbl.text != "":
		training_just_lbl.text = ""
	var combo_just_badge: PanelContainer = refs.get("combo_just_badge")
	if combo_just_badge != null and combo_just_badge.visible:
		combo_just_badge.visible = false
	var combo_just_lbl: Label = refs.get("combo_just_lbl")
	if combo_just_lbl != null and combo_just_lbl.text != "":
		combo_just_lbl.text = ""

	if st_f != cache_st_f or rec_f != cache_rec_f:
		dirty = true
		var frame_lbl: Label = refs.get("training_frame_lbl")
		if frame_lbl:
			var fi := format_frame_info(st_f, rec_f)
			frame_lbl.text = str(fi["text"])
			frame_lbl.add_theme_color_override("font_color", fi["color"] as Color)

	if not dirty:
		return EMPTY_DICT
	return {
		"lab_vis": lab_i,
		"dmg_tenths": dmg_tenths,
		"max_tenths": max_tenths,
		"st_f": st_f,
		"rec_f": rec_f,
	}


static func format_dummy_mode_label(dummy_mode: int) -> String:
	match dummy_mode:
		EnemyAIFighter.BrainMode.DUMMY_IDLE:
			return "더미:대기"
		EnemyAIFighter.BrainMode.DUMMY_GUARD:
			return "더미:가드"
		EnemyAIFighter.BrainMode.DUMMY_ATTACK:
			return "더미:반격"
	return ""


static func build_hq_training_bars(
	top_center: VBoxContainer,
	make_compact_pill_btn: Callable,
	callbacks: Dictionary
) -> Dictionary:
	var hq_bar := HBoxContainer.new()
	hq_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	hq_bar.add_theme_constant_override("separation", 5)
	top_center.add_child(hq_bar)

	var btn_lobby: Button = make_compact_pill_btn.call("로비", Color(0.24, 0.20, 0.24))
	btn_lobby.pressed.connect(callbacks["show_lobby"] as Callable)
	hq_bar.add_child(btn_lobby)

	var btn_room: Button = make_compact_pill_btn.call("대기방", COL_BLUE)
	btn_room.pressed.connect(callbacks["toggle_waiting_room"] as Callable)
	hq_bar.add_child(btn_room)

	var dummy_btn: Button = make_compact_pill_btn.call("더미:대기", Color(0.26, 0.22, 0.24))
	dummy_btn.pressed.connect(callbacks["cycle_dummy"] as Callable)
	hq_bar.add_child(dummy_btn)

	var btn_quick: Button = make_compact_pill_btn.call("1:1 대전", COL_ORANGE)
	btn_quick.pressed.connect(callbacks["quick_duel"] as Callable)
	hq_bar.add_child(btn_quick)

	var btn_chal: Button = make_compact_pill_btn.call("보스전", COL_CRIMSON)
	btn_chal.pressed.connect(callbacks["start_boss"] as Callable)
	hq_bar.add_child(btn_chal)

	var pad_toggle_btn: Button = make_compact_pill_btn.call("패드:OFF", Color(0.18, 0.24, 0.30))
	pad_toggle_btn.pressed.connect(callbacks["toggle_touch_pad"] as Callable)
	hq_bar.add_child(pad_toggle_btn)

	var hq_sub_bar := HBoxContainer.new()
	hq_sub_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	hq_sub_bar.add_theme_constant_override("separation", 6)
	top_center.add_child(hq_sub_bar)

	var hq_profile_btn: Button = make_compact_pill_btn.call("전투: 정원 표준", Color(0.42, 0.22, 0.08))
	hq_profile_btn.visible = false
	hq_profile_btn.pressed.connect(callbacks["toggle_profile"] as Callable)
	hq_sub_bar.add_child(hq_profile_btn)

	var hq_emote_shop_btn: Button = make_compact_pill_btn.call("★ 비틱 상점", Color(0.42, 0.28, 0.08))
	hq_emote_shop_btn.pressed.connect(callbacks["toggle_emote_shop"] as Callable)
	hq_sub_bar.add_child(hq_emote_shop_btn)

	var hq_mypage_btn: Button = make_compact_pill_btn.call("★ 마이페이지", COL_ORANGE)
	hq_mypage_btn.pressed.connect(callbacks["toggle_my_page"] as Callable)
	hq_sub_bar.add_child(hq_mypage_btn)

	var hq_settings_btn: Button = make_compact_pill_btn.call("♪ 설정 · BGM", Color(0.16, 0.28, 0.44))
	hq_settings_btn.pressed.connect(callbacks["toggle_settings"] as Callable)
	hq_sub_bar.add_child(hq_settings_btn)

	return {
		"hq_bar": hq_bar,
		"dummy_btn": dummy_btn,
		"pad_toggle_btn": pad_toggle_btn,
		"hq_sub_bar": hq_sub_bar,
		"hq_profile_btn": hq_profile_btn,
		"hq_emote_shop_btn": hq_emote_shop_btn,
		"hq_mypage_btn": hq_mypage_btn,
		"hq_settings_btn": hq_settings_btn,
	}


static func build_combo_counter(parent: Control) -> Dictionary:
	var combo_box := VBoxContainer.new()
	combo_box.name = "ComboCounterRoot"
	combo_box.anchor_left = 1.0
	combo_box.anchor_right = 1.0
	combo_box.anchor_top = 0.45
	combo_box.anchor_bottom = 0.45
	combo_box.offset_left = -296
	combo_box.offset_right = -24
	combo_box.offset_top = -18
	combo_box.offset_bottom = 122
	combo_box.add_theme_constant_override("separation", 0)
	combo_box.visible = false
	combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(combo_box)

	var plate := PanelContainer.new()
	plate.name = "ComboObsidianPlate"
	plate.size_flags_horizontal = Control.SIZE_SHRINK_END
	plate.custom_minimum_size = Vector2(212, 0)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var plate_style := StyleBoxFlat.new()
	plate_style.bg_color = Color(0.04, 0.04, 0.07, 0.88)
	plate_style.border_color = COL_GOLD
	plate_style.border_width_left = 1
	plate_style.border_width_top = 1
	plate_style.border_width_right = 5
	plate_style.border_width_bottom = 2
	plate_style.skew = Vector2(-0.16, 0.0)
	plate_style.set_corner_radius_all(3)
	plate_style.content_margin_left = 16
	plate_style.content_margin_right = 16
	plate_style.content_margin_top = 8
	plate_style.content_margin_bottom = 10
	plate_style.shadow_size = 8
	plate_style.shadow_offset = Vector2(3, 4)
	plate_style.shadow_color = Color(0.0, 0.0, 0.0, 0.84)
	plate.add_theme_stylebox_override("panel", plate_style)
	combo_box.add_child(plate)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 2)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(stack)

	var grade_align := HBoxContainer.new()
	grade_align.alignment = BoxContainer.ALIGNMENT_END
	grade_align.add_theme_constant_override("separation", 6)
	grade_align.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(grade_align)

	var just_badge := PanelContainer.new()
	just_badge.visible = false
	just_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jb_st := StyleBoxFlat.new()
	jb_st.bg_color = Color(0.10, 0.06, 0.02, 0.96)
	jb_st.border_color = COL_GOLD
	jb_st.set_border_width_all(2)
	jb_st.skew = Vector2(-0.20, 0.0)
	jb_st.set_corner_radius_all(2)
	jb_st.content_margin_left = 8
	jb_st.content_margin_right = 8
	jb_st.content_margin_top = 2
	jb_st.content_margin_bottom = 2
	just_badge.add_theme_stylebox_override("panel", jb_st)
	grade_align.add_child(just_badge)

	var just_lbl := Label.new()
	just_lbl.text = ""
	just_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(just_lbl, 14, COL_GOLD, 3)
	just_badge.add_child(just_lbl)

	var grade_panel := PanelContainer.new()
	grade_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grade_style := StyleBoxFlat.new()
	grade_style.bg_color = COL_CRIMSON
	grade_style.border_color = UIShonenTheme.COL_INK_PURE
	grade_style.border_width_left = 3
	grade_style.border_width_top = 2
	grade_style.border_width_right = 3
	grade_style.border_width_bottom = 3
	grade_style.skew = Vector2(-0.20, 0.0)
	grade_style.set_corner_radius_all(2)
	grade_style.content_margin_left = 10
	grade_style.content_margin_right = 10
	grade_style.content_margin_top = 2
	grade_style.content_margin_bottom = 2
	grade_panel.add_theme_stylebox_override("panel", grade_style)
	grade_align.add_child(grade_panel)

	var rank_lbl := Label.new()
	rank_lbl.text = "GOOD!"
	rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_title_label(rank_lbl, 14, COL_GOLD, 3)
	rank_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.98))
	rank_lbl.add_theme_constant_override("outline_size", 3)
	grade_panel.add_child(rank_lbl)

	var count_lbl := Label.new()
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_lbl.add_theme_font_override("font", UIShonenTheme.get_display_font())
	count_lbl.add_theme_font_size_override("font_size", 48)
	count_lbl.add_theme_color_override("font_color", COL_GOLD)
	count_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.98))
	count_lbl.add_theme_constant_override("outline_size", 7)
	count_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	count_lbl.add_theme_constant_override("shadow_offset_x", 2)
	count_lbl.add_theme_constant_override("shadow_offset_y", 2)
	count_lbl.add_theme_constant_override("shadow_outline_size", 3)
	stack.add_child(count_lbl)

	var dmg_lbl := Label.new()
	dmg_lbl.text = "0.0 DMG"
	dmg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dmg_lbl.visible = false
	dmg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dmg_lbl.add_theme_font_override("font", UIShonenTheme.get_display_font())
	dmg_lbl.add_theme_font_size_override("font_size", 16)
	dmg_lbl.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0))
	dmg_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.98))
	dmg_lbl.add_theme_constant_override("outline_size", 5)
	dmg_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	dmg_lbl.add_theme_constant_override("shadow_offset_x", 2)
	dmg_lbl.add_theme_constant_override("shadow_offset_y", 2)
	dmg_lbl.add_theme_constant_override("shadow_outline_size", 2)
	stack.add_child(dmg_lbl)

	var milestone_lbl := Label.new()
	milestone_lbl.text = "10 HIT!"
	milestone_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	milestone_lbl.visible = false
	milestone_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	milestone_lbl.add_theme_font_override("font", UIShonenTheme.get_display_font())
	milestone_lbl.add_theme_font_size_override("font_size", 15)
	milestone_lbl.add_theme_color_override("font_color", COL_GOLD)
	milestone_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.98))
	milestone_lbl.add_theme_constant_override("outline_size", 4)
	milestone_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	milestone_lbl.add_theme_constant_override("shadow_offset_x", 2)
	milestone_lbl.add_theme_constant_override("shadow_offset_y", 2)
	stack.add_child(milestone_lbl)

	var move_lbl := Label.new()
	move_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	move_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	move_lbl.add_theme_font_override("font", UIShonenTheme.get_ui_font())
	move_lbl.add_theme_font_size_override("font_size", 14)
	move_lbl.add_theme_color_override("font_color", COL_TEXT)
	move_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.98))
	move_lbl.add_theme_constant_override("outline_size", 4)
	move_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	move_lbl.add_theme_constant_override("shadow_offset_x", 2)
	move_lbl.add_theme_constant_override("shadow_offset_y", 2)
	stack.add_child(move_lbl)

	return {
		"combo_box": combo_box,
		"plate": plate,
		"plate_style": plate_style,
		"just_badge": just_badge,
		"just_lbl": just_lbl,
		"grade_panel": grade_panel,
		"grade_style": grade_style,
		"rank_lbl": rank_lbl,
		"count_lbl": count_lbl,
		"dmg_lbl": dmg_lbl,
		"milestone_lbl": milestone_lbl,
		"move_lbl": move_lbl,
	}


static func build_training_combo_panel(parent: Control) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = "TrainingComboLabPanel"
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 0.50
	panel.anchor_bottom = 0.50
	panel.offset_left = 24
	panel.offset_right = 282
	panel.offset_top = -56
	panel.offset_bottom = 0
	panel.custom_minimum_size = Vector2(258, 0)
	panel.visible = false
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clab_st := StyleBoxFlat.new()
	clab_st.bg_color = Color(0.068, 0.052, 0.072, 0.92)
	clab_st.border_color = UIShonenTheme.COL_INK_PURE
	clab_st.border_width_left = 5
	clab_st.border_width_top = 2
	clab_st.border_width_right = 2
	clab_st.border_width_bottom = 3
	clab_st.set_corner_radius_all(3)
	clab_st.content_margin_left = 10
	clab_st.content_margin_right = 10
	clab_st.content_margin_top = 8
	clab_st.content_margin_bottom = 8
	clab_st.shadow_size = 4
	clab_st.shadow_offset = Vector2(2, 2)
	clab_st.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	panel.add_theme_stylebox_override("panel", clab_st)
	parent.add_child(panel)

	var clab_v := VBoxContainer.new()
	clab_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_v.add_theme_constant_override("separation", 5)
	panel.add_child(clab_v)

	var clab_head := HBoxContainer.new()
	clab_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_head.add_theme_constant_override("separation", 6)
	clab_v.add_child(clab_head)

	var clab_title := Label.new()
	clab_title.text = "콤보 연구 계기판"
	clab_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clab_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(clab_title, 12, COL_GOLD, 2)
	clab_head.add_child(clab_title)

	var just_panel := PanelContainer.new()
	just_panel.visible = false
	just_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var just_style := StyleBoxFlat.new()
	just_style.bg_color = Color(0.16, 0.13, 0.10, 0.94)
	just_style.border_color = COL_GOLD.darkened(0.35)
	just_style.set_border_width_all(1)
	just_style.set_corner_radius_all(2)
	just_style.content_margin_left = 6
	just_style.content_margin_right = 6
	just_style.content_margin_top = 1
	just_style.content_margin_bottom = 1
	just_panel.add_theme_stylebox_override("panel", just_style)
	clab_head.add_child(just_panel)

	var just_lbl := Label.new()
	just_lbl.text = ""
	just_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(just_lbl, 10, COL_GOLD, 1)
	just_panel.add_child(just_lbl)

	var clab_sep := ColorRect.new()
	clab_sep.custom_minimum_size = Vector2(0, 1)
	clab_sep.color = Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.35)
	clab_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_v.add_child(clab_sep)

	var clab_dmg_row := HBoxContainer.new()
	clab_dmg_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clab_dmg_row.add_theme_constant_override("separation", 6)
	clab_v.add_child(clab_dmg_row)

	var dmg_lbl := Label.new()
	dmg_lbl.text = "누적 대미지: 0.0"
	dmg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dmg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(dmg_lbl, 11, COL_TEXT, 1)
	clab_dmg_row.add_child(dmg_lbl)

	var max_lbl := Label.new()
	max_lbl.text = "최고 기록: 0.0"
	max_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	max_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(max_lbl, 11, COL_GOLD, 1)
	clab_dmg_row.add_child(max_lbl)

	var frame_lbl := Label.new()
	frame_lbl.text = "발생 --F · 후딜 --F"
	frame_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(frame_lbl, 11, COL_SUBTEXT, 1)
	clab_v.add_child(frame_lbl)

	var tip_lbl := Label.new()
	tip_lbl.text = "C·X 기본 콤보와 점프/대시 연계로 대미지·프레임을 확인하세요!"
	tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_regular_label(tip_lbl, 10, COL_SUBTEXT)
	clab_v.add_child(tip_lbl)

	return {
		"panel": panel,
		"just_panel": just_panel,
		"just_style": just_style,
		"just_lbl": just_lbl,
		"dmg_lbl": dmg_lbl,
		"max_lbl": max_lbl,
		"frame_lbl": frame_lbl,
		"tip_lbl": tip_lbl,
	}


static func build_training_loadout_dock(parent: Control, make_dock_btn: Callable) -> Dictionary:
	var bottom_wrap := VBoxContainer.new()
	bottom_wrap.anchor_left = 0.0
	bottom_wrap.anchor_right = 1.0
	bottom_wrap.anchor_top = 1.0
	bottom_wrap.anchor_bottom = 1.0
	bottom_wrap.offset_left = 12
	bottom_wrap.offset_right = -12
	bottom_wrap.offset_top = -66
	bottom_wrap.offset_bottom = -8
	bottom_wrap.add_theme_constant_override("separation", 4)
	bottom_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bottom_wrap)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 4)
	dock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_wrap.add_child(dock_row)

	var dock_univ_btn: Button = make_dock_btn.call("3체형")
	dock_univ_btn.visible = false
	dock_row.add_child(dock_univ_btn)

	var dock_acc_container := HBoxContainer.new()
	dock_acc_container.add_theme_constant_override("separation", 3)
	dock_acc_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dock_row.add_child(dock_acc_container)

	return {
		"bottom_wrap": bottom_wrap,
		"dock_univ_btn": dock_univ_btn,
		"dock_acc_container": dock_acc_container,
	}


static func rebuild_dock_accessories(
	dock_acc_container: HBoxContainer,
	dock_univ_btn: Button,
	quick_acc_btns: Dictionary,
	quick_weapon_btns: Dictionary,
	elite_order: Array[CharacterStyleData.AccessoryId],
	player: FighterBase,
	get_elite_meta: Callable,
	make_dock_btn: Callable,
	style_dock_btn: Callable,
	on_pick_body: Callable,
	on_pick_weapon: Callable
) -> void:
	if dock_acc_container == null:
		return
	for c in dock_acc_container.get_children():
		dock_acc_container.remove_child(c)
		c.queue_free()
	quick_acc_btns.clear()
	quick_weapon_btns.clear()

	if dock_univ_btn:
		dock_univ_btn.visible = false

	for idx in elite_order.size():
		var a_id := elite_order[idx]
		var meta: Dictionary = get_elite_meta.call(int(a_id))
		var h_col: Color = meta.get("color", COL_GOLD) as Color
		var bid := str(meta.get("body_id", ""))
		var lbl := "%d %s" % [idx + 1, str(meta["name"])]
		var b: Button = make_dock_btn.call(lbl)
		b.pressed.connect(on_pick_body.bind(bid, a_id))
		dock_acc_container.add_child(b)
		quick_acc_btns[a_id] = b
		var is_active := is_instance_valid(player) and player.accessory_id == a_id
		style_dock_btn.call(b, is_active, h_col)

	var w_sep := VSeparator.new()
	w_sep.custom_minimum_size = Vector2(2, 18)
	dock_acc_container.add_child(w_sep)
	var cur_bw: String = player.body_weapon_id if (is_instance_valid(player) and "body_weapon_id" in player) else BODY_MORPH.WEAPON_BARE
	for w_id in BODY_MORPH.WEAPON_ORDER:
		var wm := BODY_MORPH.get_weapon_meta(w_id)
		var w_col: Color = wm.get("color", COL_GOLD) as Color
		var wb: Button = make_dock_btn.call(str(wm.get("short", "맨손")))
		wb.pressed.connect(on_pick_weapon.bind(w_id))
		dock_acc_container.add_child(wb)
		quick_weapon_btns[w_id] = wb
		style_dock_btn.call(wb, w_id == cur_bw, w_col)
