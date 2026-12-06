class_name MyPagePanel
extends ColorRect

## EMPED In-Game Modular My Page (마이페이지) Overlay.
## 100% Keyboard-First Arcade Navigation (Arrows + Z/X/C/V + Q/E/1~5/F/S)
## with real-time 3D ModularAvatarAssembler SubViewport preview, 6 base bodies,
## 10 bald heads + eye printing, 10 unisex wigs + color tints, no-cost weapons,
## and 3 MP-costed skill tomes persisted to user://emped_mypage_loadout.json.

signal loadout_saved(loadout: Dictionary)
signal closed()

const LOADOUT_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const PREVIEW_VIEWPORT_SCRIPT := preload("res://scripts/ui/avatar_preview_viewport.gd")
const UIShonenTheme := preload("res://scripts/ui_shonen_theme.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")

const TAB_DEFS: Array[Dictionary] = [
	{"id": "body", "label": "1. 체형 (6)", "accent": Color(0.95, 0.42, 0.16)},
	{"id": "face", "label": "2. 얼굴 (5)", "accent": Color(0.24, 0.78, 0.96)},
	{"id": "hair", "label": "3. 헤어 (6)", "accent": Color(0.98, 0.74, 0.14)},
	{"id": "outfit", "label": "4. 의상 (2)", "accent": Color(0.22, 0.84, 0.88)},
	{"id": "weapon", "label": "5. 무기", "accent": Color(0.18, 0.78, 0.44)},
	{"id": "skills", "label": "6. 기술서", "accent": Color(0.66, 0.38, 0.94)},
]

var _built: bool = false
var _active_tab: int = 0
var _draft_loadout: Dictionary = {}
var _save_path: String = LOADOUT_STORE.get_save_path()

var _tab_btns: Array[Button] = []
var _header_badge_lbl: Label = null
var _back_top_btn: Button = null

var _left_title_lbl: Label = null
var _left_hint_lbl: Label = null
var _left_scroll: ScrollContainer = null
var _left_content_vbox: VBoxContainer = null
var _left_focus_buttons: Array[Button] = []

var _preview_viewport: PanelContainer = null
var _rot_left_btn: Button = null
var _zoom_btn: Button = null
var _rot_right_btn: Button = null
var _rot_reset_btn: Button = null

var _arch_title_lbl: Label = null
var _arch_role_lbl: Label = null
var _arch_tagline_lbl: Label = null
var _arch_combo_lbl: Label = null
var _stat_bars: Dictionary = {}
var _stat_val_lbls: Dictionary = {}

var _summary_rows: Dictionary = {}
var _eye_spacing_val_lbl: Label = null
var _eye_offset_y_val_lbl: Label = null
var _eye_scale_val_lbl: Label = null
var _eye_tune_sliders: Dictionary = {}
var _eye_tune_syncing: bool = false
var _feedback_lbl: Label = null
var _save_btn: Button = null
var _reset_btn: Button = null
var _close_btn: Button = null


func _init() -> void:
	name = "MyPagePanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = UIShonenTheme.COL_BG_CANVAS
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_build_layout()
	_draft_loadout = LOADOUT_STORE.load_mypage_loadout(_save_path)
	_refresh_all_ui(false)


func set_save_path(path: String) -> void:
	_save_path = path if not path.is_empty() else LOADOUT_STORE.get_save_path()


func get_draft_loadout() -> Dictionary:
	return _draft_loadout.duplicate(true)


func get_preview_viewport() -> PanelContainer:
	return _preview_viewport


func get_active_tab_index() -> int:
	return _active_tab


func open_panel(initial_loadout: Dictionary = {}, initial_tab: int = 0) -> void:
	_build_layout()
	if not initial_loadout.is_empty():
		_draft_loadout = LOADOUT_STORE.sanitize_loadout(initial_loadout)
	else:
		_draft_loadout = LOADOUT_STORE.load_mypage_loadout(_save_path)
	visible = true
	if _preview_viewport != null:
		_preview_viewport.set_preview_active(true)
	if _feedback_lbl != null:
		_feedback_lbl.text = "파츠 변경 시 중앙 3D 프리뷰에 즉시 반영됩니다."
		_feedback_lbl.add_theme_color_override("font_color", UIShonenTheme.COL_SUBTEXT)
	select_tab(clampi(initial_tab, 0, TAB_DEFS.size() - 1), true)
	_refresh_preview_and_summary(true)


func close_panel() -> void:
	if not visible:
		return
	visible = false
	if _preview_viewport != null:
		_preview_viewport.set_preview_active(false)
	closed.emit()


func select_tab(tab_idx: int, grab_item_focus: bool = true) -> void:
	_active_tab = clampi(tab_idx, 0, TAB_DEFS.size() - 1)
	_update_tab_button_styles()
	_rebuild_left_category_content()
	# Automatically switch camera framing for head/wig inspection vs full body
	if _preview_viewport != null:
		var want_face := (_active_tab == 1 or _active_tab == 2)
		_preview_viewport.set_zoom_mode(want_face)
		_sync_zoom_button_text()
	_wire_focus_neighbors()
	if grab_item_focus and visible:
		if not _left_focus_buttons.is_empty() and is_instance_valid(_left_focus_buttons[0]):
			_left_focus_buttons[0].call_deferred("grab_focus")
		elif _active_tab < _tab_btns.size() and is_instance_valid(_tab_btns[_active_tab]):
			_tab_btns[_active_tab].call_deferred("grab_focus")


func apply_part_selection(field_key: String, value: String) -> void:
	if field_key == "body_id":
		# Each body keeps its own face/hair/outfit: 날렵이 -> 뚱이 must not carry the look over
		_draft_loadout = LOADOUT_STORE.switch_body(_draft_loadout, value)
	elif field_key == "face_preset_idx":
		_draft_loadout["face_preset_idx"] = clampi(int(value), 0, 4)
	elif field_key == "hair_id":
		_draft_loadout["hair_id"] = value
		_draft_loadout["wig_id"] = LOADOUT_STORE.wig_id_for_hair_id(value)
	else:
		_draft_loadout[field_key] = value
	_draft_loadout = LOADOUT_STORE.sanitize_loadout(_draft_loadout)
	var need_full_rebuild := (field_key != "eye_style")
	# 목록을 다시 만들면 방금 누른 카드가 트리에서 빠지면서 포커스가 사라진다.
	# 키보드 전용 화면이라 같은 순번의 새 카드로 포커스를 되돌려 준다.
	var focus_idx := -1
	var vp := get_viewport()
	if vp != null:
		var foc := vp.gui_get_focus_owner()
		if foc is Button:
			focus_idx = _left_focus_buttons.find(foc as Button)
	_refresh_all_ui(need_full_rebuild)
	if visible and focus_idx >= 0 and focus_idx < _left_focus_buttons.size():
		_left_focus_buttons[focus_idx].grab_focus()
	if _feedback_lbl != null:
		_feedback_lbl.text = "미리보기 적용 완료 · [S] 저장 및 장착으로 확정하세요."
		_feedback_lbl.add_theme_color_override("font_color", UIShonenTheme.COL_GOLD_PALE)


func set_eye_transform_value(field_key: String, new_value: float) -> void:
	_draft_loadout[field_key] = snappedf(new_value, 0.01)
	_draft_loadout = LOADOUT_STORE.sanitize_loadout(_draft_loadout)
	if _preview_viewport != null:
		_preview_viewport.update_eye_transform_live(LOADOUT_STORE.get_eye_transform(_draft_loadout))
	_refresh_eye_tune_labels()
	_refresh_summary_only()
	if _feedback_lbl != null:
		_feedback_lbl.text = "눈 위치 1단위 실시간 반영 완료 · [S]로 저장 및 장착하세요."
		_feedback_lbl.add_theme_color_override("font_color", UIShonenTheme.COL_SKY_ACCENT)


func adjust_eye_transform(field_key: String, delta: float) -> void:
	var cur := float(_draft_loadout.get(field_key, 1.0 if field_key == "eye_scale" else 0.0))
	set_eye_transform_value(field_key, cur + delta)


func reset_eye_transform() -> void:
	_draft_loadout["eye_spacing"] = 0.0
	_draft_loadout["eye_offset_y"] = 0.0
	_draft_loadout["eye_scale"] = 1.0
	_draft_loadout = LOADOUT_STORE.sanitize_loadout(_draft_loadout)
	if _preview_viewport != null:
		_preview_viewport.update_eye_transform_live(LOADOUT_STORE.get_eye_transform(_draft_loadout))
	_refresh_eye_tune_labels()
	_refresh_summary_only()
	if _feedback_lbl != null:
		_feedback_lbl.text = "눈 간격·높이·크기를 기본값으로 초기화했습니다."
		_feedback_lbl.add_theme_color_override("font_color", UIShonenTheme.COL_GOLD_PALE)


func save_and_equip() -> Dictionary:
	var clean := LOADOUT_STORE.sanitize_loadout(_draft_loadout)
	_draft_loadout = clean
	var ok := LOADOUT_STORE.save_mypage_loadout(clean, _save_path)
	if _feedback_lbl != null:
		if ok:
			_feedback_lbl.text = "★ 저장 및 장착 완료! 로비와 인게임 매치에 즉시 반영됩니다."
			_feedback_lbl.add_theme_color_override("font_color", UIShonenTheme.COL_EMERALD.lightened(0.22))
		else:
			_feedback_lbl.text = "저장 실패: 파일 쓰기 권한을 확인하세요."
			_feedback_lbl.add_theme_color_override("font_color", UIShonenTheme.COL_CRIMSON.lightened(0.20))
	loadout_saved.emit(clean.duplicate(true))
	return {"ok": ok, "loadout": clean}


func reset_to_defaults() -> void:
	_draft_loadout = LOADOUT_STORE.get_default_loadout()
	_refresh_all_ui(true)
	if _feedback_lbl != null:
		_feedback_lbl.text = "기본 아바타 조합으로 초기화했습니다. [S]로 저장할 수 있습니다."
		_feedback_lbl.add_theme_color_override("font_color", UIShonenTheme.COL_SKY_ACCENT)


func _process(delta: float) -> void:
	if not visible or _preview_viewport == null:
		return
	if Input.is_key_pressed(KEY_C):
		_preview_viewport.rotate_by(-delta * 2.2)
	if Input.is_key_pressed(KEY_V):
		_preview_viewport.rotate_by(delta * 2.2)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		var vp := get_viewport()
		match kev.keycode:
			KEY_Z:
				# Arcade Confirm key (mouse 0% support!)
				if vp != null:
					var foc := vp.gui_get_focus_owner()
					if foc is Button and is_ancestor_of(foc):
						(foc as Button).emit_signal("pressed")
						vp.set_input_as_handled()
						return
			KEY_X, KEY_ESCAPE:
				close_panel()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_Q:
				select_tab(posmod(_active_tab - 1, TAB_DEFS.size()), true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_E:
				select_tab(posmod(_active_tab + 1, TAB_DEFS.size()), true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_1, KEY_KP_1:
				select_tab(0, true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_2, KEY_KP_2:
				select_tab(1, true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_3, KEY_KP_3:
				select_tab(2, true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_4, KEY_KP_4:
				select_tab(3, true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_5, KEY_KP_5:
				select_tab(4, true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_6, KEY_KP_6:
				select_tab(5, true)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_F:
				if _preview_viewport != null:
					_preview_viewport.toggle_zoom()
					_sync_zoom_button_text()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_R:
				if _preview_viewport != null:
					_preview_viewport.reset_rotation()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_S:
				save_and_equip()
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_C:
				if _preview_viewport != null:
					_preview_viewport.rotate_by(-0.35)
				if vp != null:
					vp.set_input_as_handled()
				return
			KEY_V:
				if _preview_viewport != null:
					_preview_viewport.rotate_by(0.35)
				if vp != null:
					vp.set_input_as_handled()
				return


func _build_layout() -> void:
	if _built:
		return
	_built = true

	UIShonenTheme.apply_shonen_backdrop(self, UIShonenTheme.COL_VERMILION)
	theme = UIShonenTheme.build_shonen_theme()

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 16)
	outer_margin.add_theme_constant_override("margin_right", 16)
	outer_margin.add_theme_constant_override("margin_top", 12)
	outer_margin.add_theme_constant_override("margin_bottom", 10)
	add_child(outer_margin)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	outer_margin.add_child(root_v)

	# -------------------------------------------------------------------------
	# 1) TOP HEADER BAR: Title + 5 Category Tabs + Back Button
	# -------------------------------------------------------------------------
	var header_panel := PanelContainer.new()
	header_panel.custom_minimum_size = Vector2(0, 52)
	header_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_header_bar_box(UIShonenTheme.COL_GOLD))
	root_v.add_child(header_panel)

	var header_h := HBoxContainer.new()
	header_h.add_theme_constant_override("separation", 10)
	header_panel.add_child(header_h)

	var title_box := VBoxContainer.new()
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 1)
	header_h.add_child(title_box)

	var title_lbl := Label.new()
	title_lbl.text = "MY PAGE // 모듈 아바타 공방"
	UIShonenTheme.style_title_label(title_lbl, 18, UIShonenTheme.COL_GOLD_PALE, 2)
	title_box.add_child(title_lbl)

	_header_badge_lbl = Label.new()
	_header_badge_lbl.text = "26파츠 모듈 v2 · 단일 커스텀 영웅"
	UIShonenTheme.style_regular_label(_header_badge_lbl, 11, UIShonenTheme.COL_SUBTEXT)
	title_box.add_child(_header_badge_lbl)

	var tabs_row := HBoxContainer.new()
	tabs_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs_row.add_theme_constant_override("separation", 6)
	header_h.add_child(tabs_row)

	_tab_btns.clear()
	for idx in range(TAB_DEFS.size()):
		var tdef := TAB_DEFS[idx]
		var tb := Button.new()
		tb.text = String(tdef["label"])
		tb.focus_mode = Control.FOCUS_ALL
		tb.custom_minimum_size = Vector2(96, 34)
		UIShonenTheme.style_button_font(tb, 12, false, 1)
		var cap_i := idx
		tb.pressed.connect(func() -> void: select_tab(cap_i, true))
		tabs_row.add_child(tb)
		_tab_btns.append(tb)

	_back_top_btn = _make_arcade_btn("◀ 로비 [X]", Color(0.24, 0.20, 0.26), 13)
	_back_top_btn.custom_minimum_size = Vector2(108, 34)
	_back_top_btn.pressed.connect(close_panel)
	header_h.add_child(_back_top_btn)

	# -------------------------------------------------------------------------
	# 2) MAIN 3-COLUMN STUDIO BODY
	# -------------------------------------------------------------------------
	var body_h := HBoxContainer.new()
	body_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_h.add_theme_constant_override("separation", 12)
	root_v.add_child(body_h)

	# --- LEFT COLUMN: Category Selection Grid (~37%) ---
	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.37
	left_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(UIShonenTheme.COL_WARM_RIM, 10, 12, 10))
	body_h.add_child(left_panel)

	var left_v := VBoxContainer.new()
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_v)

	var left_hdr_strip := PanelContainer.new()
	left_hdr_strip.add_theme_stylebox_override("panel", UIShonenTheme.make_header_strip_box(UIShonenTheme.COL_VERMILION))
	left_v.add_child(left_hdr_strip)

	var lhdr_v := VBoxContainer.new()
	lhdr_v.add_theme_constant_override("separation", 2)
	left_hdr_strip.add_child(lhdr_v)

	_left_title_lbl = Label.new()
	_left_title_lbl.text = "베이스 체형 선택 (6종)"
	UIShonenTheme.style_bold_label(_left_title_lbl, 15, UIShonenTheme.COL_IVORY, 1)
	lhdr_v.add_child(_left_title_lbl)

	_left_hint_lbl = Label.new()
	_left_hint_lbl.text = "방향키로 이동 · [Z / Enter] 선택 즉시 3D 반영"
	UIShonenTheme.style_regular_label(_left_hint_lbl, 11, UIShonenTheme.COL_SUBTEXT)
	lhdr_v.add_child(_left_hint_lbl)

	_left_scroll = ScrollContainer.new()
	_left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_v.add_child(_left_scroll)

	_left_content_vbox = VBoxContainer.new()
	_left_content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_left_content_vbox.add_theme_constant_override("separation", 8)
	_left_scroll.add_child(_left_content_vbox)

	# --- CENTER COLUMN: Live 3D SubViewport Turntable (~33%) ---
	var center_v := VBoxContainer.new()
	center_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_v.size_flags_stretch_ratio = 0.33
	center_v.add_theme_constant_override("separation", 8)
	body_h.add_child(center_v)

	_preview_viewport = PREVIEW_VIEWPORT_SCRIPT.new()
	center_v.add_child(_preview_viewport)

	var cam_ctrl_panel := PanelContainer.new()
	cam_ctrl_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(UIShonenTheme.COL_IRON_BORDER, 8, 6))
	center_v.add_child(cam_ctrl_panel)

	var cam_row := HBoxContainer.new()
	cam_row.add_theme_constant_override("separation", 6)
	cam_ctrl_panel.add_child(cam_row)

	_rot_left_btn = _make_arcade_btn("◀ 회전 [C]", Color(0.20, 0.22, 0.30), 12)
	_rot_left_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rot_left_btn.pressed.connect(func() -> void: _preview_viewport.rotate_by(-0.45))
	cam_row.add_child(_rot_left_btn)

	_zoom_btn = _make_arcade_btn("얼굴 줌 [F]", UIShonenTheme.COL_COBALT, 12)
	_zoom_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_btn.pressed.connect(func() -> void:
		_preview_viewport.toggle_zoom()
		_sync_zoom_button_text()
	)
	cam_row.add_child(_zoom_btn)

	_rot_right_btn = _make_arcade_btn("회전 ▶ [V]", Color(0.20, 0.22, 0.30), 12)
	_rot_right_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rot_right_btn.pressed.connect(func() -> void: _preview_viewport.rotate_by(0.45))
	cam_row.add_child(_rot_right_btn)

	_rot_reset_btn = _make_arcade_btn("정면 [R]", Color(0.26, 0.22, 0.20), 12)
	_rot_reset_btn.custom_minimum_size = Vector2(72, 0)
	_rot_reset_btn.pressed.connect(func() -> void: _preview_viewport.reset_rotation())
	cam_row.add_child(_rot_reset_btn)

	# --- RIGHT COLUMN: Archetype Combat Card + Summary + Actions (~30%) ---
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 0.30
	right_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_panel_box(UIShonenTheme.COL_GOLD, 10, 12, 10))
	body_h.add_child(right_panel)

	var right_v := VBoxContainer.new()
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	right_panel.add_child(right_v)

	# Archetype Combat Stats Card
	var arch_card := PanelContainer.new()
	arch_card.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(UIShonenTheme.COL_VERMILION, 10, 8))
	right_v.add_child(arch_card)

	var arch_v := VBoxContainer.new()
	arch_v.add_theme_constant_override("separation", 5)
	arch_card.add_child(arch_v)

	var arch_top := HBoxContainer.new()
	arch_top.add_theme_constant_override("separation", 8)
	arch_v.add_child(arch_top)

	_arch_title_lbl = Label.new()
	_arch_title_lbl.text = "남성 · 평범이"
	_arch_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIShonenTheme.style_title_label(_arch_title_lbl, 17, UIShonenTheme.COL_GOLD_PALE, 2)
	arch_top.add_child(_arch_title_lbl)

	_arch_role_lbl = Label.new()
	_arch_role_lbl.text = "지상 바운딩"
	UIShonenTheme.style_bold_label(_arch_role_lbl, 12, UIShonenTheme.COL_VERMILION.lightened(0.28), 1)
	arch_top.add_child(_arch_role_lbl)

	_arch_tagline_lbl = Label.new()
	_arch_tagline_lbl.text = "직관적 조작 · 지상 바운딩 & 대시 추격"
	_arch_tagline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_regular_label(_arch_tagline_lbl, 12, UIShonenTheme.COL_SUBTEXT)
	arch_v.add_child(_arch_tagline_lbl)

	_stat_bars.clear()
	_stat_val_lbls.clear()
	for sdef in [
		{"key": "hp", "label": "체력 HP", "col": UIShonenTheme.COL_EMERALD, "max": 120.0},
		{"key": "spd", "label": "기동 SPD", "col": UIShonenTheme.COL_SKY_ACCENT, "max": 100.0},
		{"key": "atk", "label": "화력 ATK", "col": UIShonenTheme.COL_VERMILION, "max": 100.0},
		{"key": "kb", "label": "넉백 KB", "col": UIShonenTheme.COL_GOLD, "max": 100.0},
	]:
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 6)
		arch_v.add_child(srow)

		var slbl := Label.new()
		slbl.text = String(sdef["label"])
		slbl.custom_minimum_size = Vector2(62, 0)
		UIShonenTheme.style_bold_label(slbl, 11, UIShonenTheme.COL_IVORY, 0)
		srow.add_child(slbl)

		var bar := ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(0, 10)
		bar.max_value = float(sdef["max"])
		bar.value = 80.0
		bar.show_percentage = false
		var bg := StyleBoxFlat.new()
		bg.bg_color = UIShonenTheme.COL_BG_WELL
		bg.set_corner_radius_all(2)
		var fill := StyleBoxFlat.new()
		fill.bg_color = sdef["col"] as Color
		fill.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		srow.add_child(bar)
		_stat_bars[String(sdef["key"])] = bar

		var vlbl := Label.new()
		vlbl.text = "100"
		vlbl.custom_minimum_size = Vector2(30, 0)
		vlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIShonenTheme.style_bold_label(vlbl, 11, (sdef["col"] as Color).lightened(0.20), 0)
		srow.add_child(vlbl)
		_stat_val_lbls[String(sdef["key"])] = vlbl

	var combo_well := PanelContainer.new()
	combo_well.add_theme_stylebox_override("panel", UIShonenTheme.make_well_box(UIShonenTheme.COL_GOLD, 8, 5))
	arch_v.add_child(combo_well)

	_arch_combo_lbl = Label.new()
	_arch_combo_lbl.text = "콤보 뼈대: C→C→X → 대시C→X"
	_arch_combo_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_bold_label(_arch_combo_lbl, 11, UIShonenTheme.COL_GOLD_PALE, 0)
	combo_well.add_child(_arch_combo_lbl)

	# Current Loadout Summary Card
	var sum_card := PanelContainer.new()
	sum_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sum_card.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(UIShonenTheme.COL_IRON_BORDER, 10, 8))
	right_v.add_child(sum_card)

	var sum_v := VBoxContainer.new()
	sum_v.add_theme_constant_override("separation", 5)
	sum_card.add_child(sum_v)

	var sum_title := Label.new()
	sum_title.text = "현재 장착 요약"
	UIShonenTheme.style_bold_label(sum_title, 13, UIShonenTheme.COL_GOLD, 1)
	sum_v.add_child(sum_title)

	_summary_rows.clear()
	for rdef in [
		{"key": "body", "label": "베이스 체형"},
		{"key": "face", "label": "얼굴 · 피부"},
		{"key": "hair", "label": "헤어 · 컬러"},
		{"key": "outfit", "label": "의상"},
		{"key": "weapon", "label": "무기 (MP 0)"},
		{"key": "skill_zx", "label": "기술 1 (Z+X)"},
		{"key": "skill_zc", "label": "기술 2 (Z+C)"},
		{"key": "skill_zxc", "label": "기술 3 (Z+XC)"},
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		sum_v.add_child(row)

		var klbl := Label.new()
		klbl.text = String(rdef["label"])
		klbl.custom_minimum_size = Vector2(88, 0)
		UIShonenTheme.style_bold_label(klbl, 11, UIShonenTheme.COL_SUBTEXT, 0)
		row.add_child(klbl)

		var vlbl := Label.new()
		vlbl.text = "-"
		vlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vlbl.clip_text = true
		vlbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		UIShonenTheme.style_bold_label(vlbl, 12, UIShonenTheme.COL_IVORY, 0)
		row.add_child(vlbl)
		_summary_rows[String(rdef["key"])] = vlbl

	# Status feedback label
	_feedback_lbl = Label.new()
	_feedback_lbl.text = "파츠 변경 시 중앙 3D 프리뷰에 즉시 반영됩니다."
	_feedback_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIShonenTheme.style_bold_label(_feedback_lbl, 11, UIShonenTheme.COL_SUBTEXT, 0)
	right_v.add_child(_feedback_lbl)

	# Action Footer Buttons
	_save_btn = _make_arcade_btn("★ 저장 및 장착 [S]", UIShonenTheme.COL_VERMILION, 15, true)
	_save_btn.custom_minimum_size = Vector2(0, 44)
	_save_btn.pressed.connect(save_and_equip)
	right_v.add_child(_save_btn)

	var sub_act_row := HBoxContainer.new()
	sub_act_row.add_theme_constant_override("separation", 8)
	right_v.add_child(sub_act_row)

	_reset_btn = _make_arcade_btn("초기화", Color(0.26, 0.22, 0.24), 12)
	_reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_btn.custom_minimum_size = Vector2(0, 34)
	_reset_btn.pressed.connect(reset_to_defaults)
	sub_act_row.add_child(_reset_btn)

	_close_btn = _make_arcade_btn("◀ 로비로 [X]", UIShonenTheme.COL_COBALT, 12)
	_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_close_btn.custom_minimum_size = Vector2(0, 34)
	_close_btn.pressed.connect(close_panel)
	sub_act_row.add_child(_close_btn)

	# -------------------------------------------------------------------------
	# 3) BOTTOM PURE-KEYBOARD ARCADE CONTROL BAR (Mouse 0% Guide)
	# -------------------------------------------------------------------------
	var footer_panel := PanelContainer.new()
	footer_panel.custom_minimum_size = Vector2(0, 32)
	footer_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_well_box(UIShonenTheme.COL_WARM_RIM, 12, 4))
	root_v.add_child(footer_panel)

	var guide_h := HBoxContainer.new()
	guide_h.alignment = BoxContainer.ALIGNMENT_CENTER
	guide_h.add_theme_constant_override("separation", 14)
	footer_panel.add_child(guide_h)

	for pair in [
		["방향키", "포커스 이동", UIShonenTheme.COL_GOLD],
		["Z / Enter", "선택 · 장착", UIShonenTheme.COL_VERMILION],
		["Q / E / 1~6", "카테고리 전환", UIShonenTheme.COL_SKY_ACCENT],
		["C / V", "3D 회전", UIShonenTheme.COL_GOLD],
		["F", "전신/얼굴 줌", UIShonenTheme.COL_SKY_ACCENT],
		["S", "저장·장착", UIShonenTheme.COL_EMERALD],
		["X / ESC", "로비 복귀", UIShonenTheme.COL_CRIMSON],
	]:
		var seg := HBoxContainer.new()
		seg.add_theme_constant_override("separation", 5)
		guide_h.add_child(seg)

		var kchip := PanelContainer.new()
		kchip.add_theme_stylebox_override("panel", UIShonenTheme.make_keycap_style(pair[2] as Color))
		seg.add_child(kchip)

		var kl := Label.new()
		kl.text = String(pair[0])
		UIShonenTheme.style_bold_label(kl, 10, UIShonenTheme.COL_IVORY, 0)
		kchip.add_child(kl)

		var dl := Label.new()
		dl.text = String(pair[1])
		UIShonenTheme.style_regular_label(dl, 11, UIShonenTheme.COL_SUBTEXT)
		seg.add_child(dl)


func _make_arcade_btn(label_txt: String, base_col: Color, font_size: int = 13, is_display: bool = false) -> Button:
	var btn := Button.new()
	btn.text = label_txt
	btn.focus_mode = Control.FOCUS_ALL
	UIShonenTheme.style_button_font(btn, font_size, is_display, 1)
	btn.add_theme_color_override("font_color", UIShonenTheme.COL_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", UIShonenTheme.COL_GOLD_PALE)
	btn.add_theme_stylebox_override("normal", UIShonenTheme.make_arcade_btn_box(base_col, "normal", 7, 10, 5, 3))
	btn.add_theme_stylebox_override("hover", UIShonenTheme.make_arcade_btn_box(base_col, "hover", 7, 10, 5, 3))
	btn.add_theme_stylebox_override("pressed", UIShonenTheme.make_arcade_btn_box(base_col, "pressed", 7, 10, 5, 3))
	btn.add_theme_stylebox_override("focus", _make_focus_ring_box(base_col))
	return btn


func _make_focus_ring_box(accent: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(accent.r * 0.35 + 0.14, accent.g * 0.30 + 0.10, accent.b * 0.24 + 0.08, 0.98)
	st.border_color = UIShonenTheme.COL_GOLD_PALE
	st.border_width_left = 4
	st.border_width_top = 3
	st.border_width_right = 4
	st.border_width_bottom = 4
	st.set_corner_radius_all(3)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	return st


func _style_option_card(btn: Button, active: bool, accent: Color) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_stylebox_override("normal", UIShonenTheme.make_shonen_card_style(active, accent, true, false))
	btn.add_theme_stylebox_override("hover", UIShonenTheme.make_shonen_card_style(active, accent, true, true))
	btn.add_theme_stylebox_override("pressed", UIShonenTheme.make_shonen_card_style(true, accent, true, true))
	btn.add_theme_stylebox_override("focus", _make_focus_ring_box(accent))


func _update_tab_button_styles() -> void:
	for i in range(_tab_btns.size()):
		var btn := _tab_btns[i]
		var accent: Color = TAB_DEFS[i]["accent"] as Color
		var is_act := (i == _active_tab)
		var tab_bg := accent.darkened(0.22) if (is_act and accent.get_luminance() > 0.55) else accent
		btn.add_theme_stylebox_override("normal", UIShonenTheme.make_shonen_tab_style(is_act, tab_bg, false))
		btn.add_theme_stylebox_override("hover", UIShonenTheme.make_shonen_tab_style(is_act, tab_bg, true))
		btn.add_theme_stylebox_override("pressed", UIShonenTheme.make_shonen_tab_style(true, tab_bg, true))
		btn.add_theme_stylebox_override("focus", _make_focus_ring_box(accent))
		btn.add_theme_color_override("font_color", Color.WHITE if is_act else UIShonenTheme.COL_SUBTEXT)


func _refresh_all_ui(force_preview: bool) -> void:
	_update_tab_button_styles()
	_rebuild_left_category_content()
	_refresh_preview_and_summary(force_preview)
	_wire_focus_neighbors()


func _refresh_preview_and_summary(force_preview: bool) -> void:
	if _draft_loadout.is_empty():
		_draft_loadout = LOADOUT_STORE.get_default_loadout()
	if _preview_viewport != null:
		_preview_viewport.apply_loadout(_draft_loadout, force_preview)
		_sync_zoom_button_text()
	_refresh_eye_tune_labels()
	_refresh_summary_only()


func _refresh_eye_tune_labels() -> void:
	var sp := float(_draft_loadout.get("eye_spacing", 0.0))
	var oy := float(_draft_loadout.get("eye_offset_y", 0.0))
	var sc := float(_draft_loadout.get("eye_scale", 1.0))
	if is_instance_valid(_eye_spacing_val_lbl):
		var sp_int := int(round(sp * 100.0))
		_eye_spacing_val_lbl.text = "%+d" % sp_int if sp_int != 0 else "0"
	if is_instance_valid(_eye_offset_y_val_lbl):
		var oy_int := int(round(oy * 100.0))
		_eye_offset_y_val_lbl.text = "%+d" % oy_int if oy_int != 0 else "0"
	if is_instance_valid(_eye_scale_val_lbl):
		_eye_scale_val_lbl.text = "%d%%" % int(round(sc * 100.0))
	_eye_tune_syncing = true
	for k in _eye_tune_sliders.keys():
		var raw_sl: Variant = _eye_tune_sliders[k]
		if is_instance_valid(raw_sl) and raw_sl is HSlider:
			var sl := raw_sl as HSlider
			var v := float(_draft_loadout.get(k, 1.0 if k == "eye_scale" else 0.0))
			if not is_equal_approx(sl.value, v):
				sl.set_value_no_signal(v)
	_eye_tune_syncing = false


func _refresh_summary_only() -> void:
	if _draft_loadout.is_empty():
		_draft_loadout = LOADOUT_STORE.get_default_loadout()

	var bmeta := LOADOUT_STORE.get_body_meta(String(_draft_loadout["body_id"]))
	var gender := String(bmeta.get("gender", "male"))
	var fmeta := LOADOUT_STORE.get_face_preset_meta(gender, int(_draft_loadout.get("face_preset_idx", 0)))
	var smeta := LOADOUT_STORE.get_skin_tint_meta(String(_draft_loadout.get("skin_tint", "natural")))
	var hrmeta := LOADOUT_STORE.get_unified_hair_meta(String(_draft_loadout.get("hair_id", "hair_01_spiky_short")))
	var tmeta := LOADOUT_STORE.get_hair_tint_meta(String(_draft_loadout["hair_tint"]))
	var ometa := LOADOUT_STORE.get_outfit_meta(String(_draft_loadout.get("outfit_id", "base")))
	var wep_meta := LOADOUT_STORE.get_weapon_meta(String(_draft_loadout["weapon_id"]))
	var cur_bid := String(_draft_loadout["body_id"])
	var cur_wid := String(_draft_loadout["weapon_id"])
	var zx_id := String(_draft_loadout["skill_zx"])
	var zc_id := String(_draft_loadout["skill_zc"])
	var zxc_id := String(_draft_loadout["skill_zxc"])
	var s_zx := LOADOUT_STORE.get_body_base_skill_display(cur_bid, "skill_zx", cur_wid) if zx_id.ends_with("_base") else LOADOUT_STORE.get_skill_meta("skill_zx", zx_id)
	var s_zc := LOADOUT_STORE.get_body_base_skill_display(cur_bid, "skill_zc", cur_wid) if zc_id.ends_with("_base") else LOADOUT_STORE.get_skill_meta("skill_zc", zc_id)
	var s_zxc := LOADOUT_STORE.get_body_base_skill_display(cur_bid, "skill_zxc", cur_wid) if zxc_id.ends_with("_base") else LOADOUT_STORE.get_skill_meta("skill_zxc", zxc_id)

	var accent: Color = bmeta.get("accent", UIShonenTheme.COL_GOLD) as Color
	if _header_badge_lbl != null:
		_header_badge_lbl.text = "%s · %s · %s" % [String(bmeta.get("label", "")), String(bmeta.get("role", "")), String(ometa.get("label", "기본 베이스"))]
	if _arch_title_lbl != null:
		_arch_title_lbl.text = String(bmeta.get("label", ""))
	if _arch_role_lbl != null:
		_arch_role_lbl.text = String(bmeta.get("role", ""))
		_arch_role_lbl.add_theme_color_override("font_color", accent.lightened(0.18))
	if _arch_tagline_lbl != null:
		_arch_tagline_lbl.text = String(bmeta.get("tagline", ""))
	if _arch_combo_lbl != null:
		_arch_combo_lbl.text = "콤보 뼈대: %s" % String(bmeta.get("combo_skeleton", ""))

	var stats: Dictionary = bmeta.get("stats", {}) as Dictionary
	for k in _stat_bars.keys():
		var val := float(stats.get(k, 80))
		(_stat_bars[k] as ProgressBar).value = val
		if _stat_val_lbls.has(k):
			(_stat_val_lbls[k] as Label).text = "%d" % int(round(val))

	if _summary_rows.has("body"):
		(_summary_rows["body"] as Label).text = "%s (%s)" % [String(bmeta.get("label", "")), String(bmeta.get("role", ""))]
	if _summary_rows.has("face"):
		(_summary_rows["face"] as Label).text = "%s · %s" % [String(fmeta.get("label", "얼굴 01")), String(smeta.get("label", "원본"))]
	if _summary_rows.has("hair"):
		(_summary_rows["hair"] as Label).text = "%s · %s" % [String(hrmeta.get("label", "")), String(tmeta.get("label", ""))]
	if _summary_rows.has("outfit"):
		(_summary_rows["outfit"] as Label).text = String(ometa.get("label", "기본 베이스"))
	if _summary_rows.has("weapon"):
		(_summary_rows["weapon"] as Label).text = "%s (MP 0)" % String(wep_meta.get("label", ""))
	if _summary_rows.has("skill_zx"):
		(_summary_rows["skill_zx"] as Label).text = "%s [MP %d]" % [String(s_zx.get("label", "")), int(s_zx.get("mp_cost", 0))]
	if _summary_rows.has("skill_zc"):
		(_summary_rows["skill_zc"] as Label).text = "%s [MP %d]" % [String(s_zc.get("label", "")), int(s_zc.get("mp_cost", 0))]
	if _summary_rows.has("skill_zxc"):
		(_summary_rows["skill_zxc"] as Label).text = "%s [MP %d]" % [String(s_zxc.get("label", "")), int(s_zxc.get("mp_cost", 0))]


func _sync_zoom_button_text() -> void:
	if _zoom_btn != null and _preview_viewport != null:
		_zoom_btn.text = "전신 뷰 [F]" if _preview_viewport.is_face_closeup() else "얼굴 줌 [F]"


func _rebuild_left_category_content() -> void:
	if _left_content_vbox == null:
		return
	_eye_spacing_val_lbl = null
	_eye_offset_y_val_lbl = null
	_eye_scale_val_lbl = null
	_eye_tune_sliders.clear()
	# 카드 pressed 핸들러(apply_part_selection)가 이 함수를 동기 호출하므로, 지금 신호를 내보내는
	# 버튼이 이 자식들 안에 있다. free()로 즉시 지우면 신호 발신 중 삭제가 된다(디버그: 무기 카드는
	# "locked object"로 재구성이 중단, 나머지는 경고 / 릴리스: 해제된 메모리 접근으로 크래시 위험).
	# 트리에서 먼저 떼어 내고 삭제는 프레임 끝으로 미룬다. 새 카드는 아래에서 바로 다시 만든다.
	for ch in _left_content_vbox.get_children():
		_left_content_vbox.remove_child(ch)
		ch.queue_free()
	_left_focus_buttons.clear()

	match _active_tab:
		0:
			_build_body_tab_items()
		1:
			_build_face_tab_items()
		2:
			_build_hair_tab_items()
		3:
			_build_outfit_tab_items()
		4:
			_build_weapon_tab_items()
		5:
			_build_skills_tab_items()


func _add_section_header(title_txt: String, sub_txt: String = "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_left_content_vbox.add_child(row)

	var tl := Label.new()
	tl.text = title_txt
	UIShonenTheme.style_bold_label(tl, 13, UIShonenTheme.COL_GOLD, 0)
	row.add_child(tl)

	if not sub_txt.is_empty():
		var sl := Label.new()
		sl.text = sub_txt
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIShonenTheme.style_regular_label(sl, 11, UIShonenTheme.COL_SUBTEXT)
		row.add_child(sl)


func _build_body_tab_items() -> void:
	_left_title_lbl.text = "1단계 · 베이스 체형 (남/녀 × 3체형 = 6종)"
	_left_hint_lbl.text = "날렵이(에어리얼) · 평범이(지상 바운딩) · 뚱이(풀차지 장외)"

	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_left_content_vbox.add_child(grid)

	var cur_body := String(_draft_loadout.get("body_id", ""))
	for b in LOADOUT_STORE.BODY_CATALOG:
		var bid := String(b["id"])
		var active := (bid == cur_body)
		var accent: Color = b["accent"] as Color
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 92)
		card.clip_contents = true
		_style_option_card(card, active, accent)
		var cap_id := bid
		card.pressed.connect(func() -> void: apply_part_selection("body_id", cap_id))
		grid.add_child(card)
		_left_focus_buttons.append(card)

		var mv := _make_card_inner_vbox(card)
		var top_r := HBoxContainer.new()
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_r.add_theme_constant_override("separation", 6)
		mv.add_child(top_r)

		var title := Label.new()
		title.text = String(b["label"])
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(title, 14, Color.WHITE, 1)
		top_r.add_child(title)

		var badge := Label.new()
		badge.text = "장착 중" if active else String(b["role"])
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(badge, 11, UIShonenTheme.COL_GOLD_PALE if active else accent.lightened(0.22), 0)
		top_r.add_child(badge)

		var tag := Label.new()
		tag.text = String(b["tagline"])
		tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_regular_label(tag, 11, UIShonenTheme.COL_IVORY if active else UIShonenTheme.COL_SUBTEXT)
		mv.add_child(tag)

		var stats_d: Dictionary = b["stats"] as Dictionary
		var stat_line := Label.new()
		stat_line.text = "HP %d · SPD %d · ATK %d · KB %d" % [
			int(stats_d.get("hp", 100)), int(stats_d.get("spd", 75)),
			int(stats_d.get("atk", 80)), int(stats_d.get("kb", 75))
		]
		stat_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(stat_line, 10, accent.lightened(0.25), 0)
		mv.add_child(stat_line)


func _build_face_tab_items() -> void:
	var bmeta := LOADOUT_STORE.get_body_meta(String(_draft_loadout.get("body_id", "body_male_balanced")))
	var gender := String(bmeta.get("gender", "male"))
	var g_label := "여성" if gender == "female" else "남성"
	_left_title_lbl.text = "얼굴 프리셋 (%s 5종) · 피부톤 · 1단위 미세조정" % g_label
	_left_hint_lbl.text = "일체형 캐릭터 전용 핸드드로잉 얼굴 5종 + 피부색 10종 + 눈 간격/높이/크기 1단위 조정"

	_add_section_header("핸드드로잉 얼굴 프리셋 (%s 5종)" % g_label, "일체형 두상 · 클릭 즉시 반영")
	var face_grid := GridContainer.new()
	face_grid.columns = 3
	face_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	face_grid.add_theme_constant_override("h_separation", 6)
	face_grid.add_theme_constant_override("v_separation", 6)
	_left_content_vbox.add_child(face_grid)

	var cur_idx := int(_draft_loadout.get("face_preset_idx", 0))
	var presets := LOADOUT_STORE.get_face_presets_for_gender(gender)
	for entry in presets:
		var fidx := int(entry.get("idx", 0))
		var active := (fidx == cur_idx)
		var accent: Color = entry.get("accent", UIShonenTheme.COL_SKY_ACCENT) as Color
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 86)
		card.clip_contents = true
		_style_option_card(card, active, accent)
		var cap_idx := str(fidx)
		card.pressed.connect(func() -> void: apply_part_selection("face_preset_idx", cap_idx))
		face_grid.add_child(card)
		_left_focus_buttons.append(card)

		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 9)
		m.add_theme_constant_override("margin_right", 6)
		m.add_theme_constant_override("margin_top", 4)
		m.add_theme_constant_override("margin_bottom", 4)
		card.add_child(m)

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 3)
		m.add_child(vb)

		var portrait_bg := ColorRect.new()
		portrait_bg.custom_minimum_size = Vector2(0, 56)
		portrait_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		portrait_bg.color = Color(0.96, 0.88, 0.82, 0.96)
		portrait_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(portrait_bg)

		var tex := LOADOUT_STORE.get_face_preset_texture(gender, fidx)
		if tex != null:
			var tr := TextureRect.new()
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			portrait_bg.add_child(tr)

		var nm := Label.new()
		nm.text = ("%s ★" % String(entry.get("label", ""))) if active else String(entry.get("label", ""))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(nm, 10, UIShonenTheme.COL_GOLD_PALE if active else Color.WHITE, 0)
		vb.add_child(nm)

	_add_section_header("피부색 (10종)", "얼굴 · 바디 통합 피부톤")
	_add_tint_grid(LOADOUT_STORE.SKIN_TINT_CATALOG, "skin_tint")

	# 1-unit eye fine-tuning panel preserved cleanly for precision adjustments
	var tune_panel := PanelContainer.new()
	tune_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(UIShonenTheme.COL_GOLD, 8, 6))
	_left_content_vbox.add_child(tune_panel)

	var tune_v := VBoxContainer.new()
	tune_v.add_theme_constant_override("separation", 4)
	tune_panel.add_child(tune_v)

	var tune_hdr := HBoxContainer.new()
	tune_hdr.add_theme_constant_override("separation", 6)
	tune_v.add_child(tune_hdr)

	var tune_title := Label.new()
	tune_title.text = "눈 위치 · 간격 · 크기 1단위 정밀 조정"
	tune_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIShonenTheme.style_bold_label(tune_title, 12, UIShonenTheme.COL_GOLD_PALE, 0)
	tune_hdr.add_child(tune_title)

	var reset_eye_btn := _make_arcade_btn("눈 위치 초기화", Color(0.28, 0.22, 0.26), 10)
	reset_eye_btn.custom_minimum_size = Vector2(92, 22)
	reset_eye_btn.pressed.connect(reset_eye_transform)
	tune_hdr.add_child(reset_eye_btn)
	_left_focus_buttons.append(reset_eye_btn)

	_eye_spacing_val_lbl = _add_eye_tune_row(tune_v, "눈 간격", "eye_spacing", -0.35, 0.35, 0.01, 0.05)
	_eye_offset_y_val_lbl = _add_eye_tune_row(tune_v, "눈 높이", "eye_offset_y", -0.20, 0.20, 0.01, 0.05)
	_eye_scale_val_lbl = _add_eye_tune_row(tune_v, "눈 크기", "eye_scale", 0.75, 1.30, 0.01, 0.05)
	_refresh_eye_tune_labels()


func _build_hair_tab_items() -> void:
	_left_title_lbl.text = "헤어 스타일 (입체 6종) · 헤어 컬러"
	_left_hint_lbl.text = "볼륨 3D 헤어 6종 + 8종 실시간 셰이더 컬러 틴트"

	_add_section_header("3D 볼륨 헤어 (6종)", "남/녀 100% 공용 호환")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 6)
	_left_content_vbox.add_child(grid)

	var cur_hair := String(_draft_loadout.get("hair_id", "hair_01_spiky_short"))
	for h in LOADOUT_STORE.UNIFIED_HAIR_CATALOG:
		var hid := String(h["id"])
		var active := (hid == cur_hair)
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 56)
		card.clip_contents = true
		_style_option_card(card, active, UIShonenTheme.COL_GOLD)
		var cap_id := hid
		card.pressed.connect(func() -> void: apply_part_selection("hair_id", cap_id))
		grid.add_child(card)
		_left_focus_buttons.append(card)

		var mv := _make_card_inner_vbox(card)
		var r1 := HBoxContainer.new()
		r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mv.add_child(r1)

		var nm := Label.new()
		nm.text = String(h["label"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(nm, 13, Color.WHITE, 0)
		r1.add_child(nm)

		var tg := Label.new()
		tg.text = "장착 ★" if active else String(h["tag"])
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(tg, 10, UIShonenTheme.COL_GOLD_PALE if active else UIShonenTheme.COL_SUBTEXT, 0)
		r1.add_child(tg)

	_add_section_header("헤어 컬러 틴트 (8종)", "실시간 셰이더 틴팅")
	_add_tint_grid(LOADOUT_STORE.HAIR_TINT_CATALOG, "hair_tint")


func _build_outfit_tab_items() -> void:
	var bmeta := LOADOUT_STORE.get_body_meta(String(_draft_loadout.get("body_id", "body_male_balanced")))
	var gender := String(bmeta.get("gender", "male"))
	var g_label := "여성 전용" if gender == "female" else "남성 전용"
	_left_title_lbl.text = "의상 (OUTFIT · 테스트 의상 2종)"
	_left_hint_lbl.text = "기본 블랙 트레이닝 베이스 <-> 스트릿 테크웨어 전투복 즉시 전환 (%s 자동 적용)" % g_label

	_add_section_header("장착 의상 선택", "%s 모델 자동 매칭" % g_label)

	var cur_outfit := String(_draft_loadout.get("outfit_id", "base"))
	for o in LOADOUT_STORE.OUTFIT_CATALOG:
		var oid := String(o["id"])
		var active := (oid == cur_outfit)
		var accent: Color = o.get("accent", UIShonenTheme.COL_SKY_ACCENT) as Color
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 108)
		card.clip_contents = true
		_style_option_card(card, active, accent)
		var cap_id := oid
		card.pressed.connect(func() -> void: apply_part_selection("outfit_id", cap_id))
		_left_content_vbox.add_child(card)
		_left_focus_buttons.append(card)

		var mv := _make_card_inner_vbox(card)
		var r1 := HBoxContainer.new()
		r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r1.add_theme_constant_override("separation", 8)
		mv.add_child(r1)

		var nm := Label.new()
		nm.text = String(o["label"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(nm, 16, Color.WHITE, 1)
		r1.add_child(nm)

		var badge := Label.new()
		badge.text = "장착 중 ★" if active else String(o["badge"])
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(badge, 11, UIShonenTheme.COL_GOLD_PALE if active else accent.lightened(0.24), 0)
		r1.add_child(badge)

		var desc := Label.new()
		desc.text = String(o["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_regular_label(desc, 12, UIShonenTheme.COL_IVORY if active else UIShonenTheme.COL_SUBTEXT)
		mv.add_child(desc)

		var sub_note := Label.new()
		sub_note.text = (
			"현재 적용 모델: %s 블랙 트레이닝 베이스" % g_label
			if oid == "base" else
			"현재 적용 모델: %s 스트릿 테크웨어 전투복 (테스트)" % g_label
		)
		sub_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(sub_note, 11, accent.lightened(0.28), 0)
		mv.add_child(sub_note)


func _build_head_eye_tab_items() -> void:
	_left_title_lbl.text = "헤드 (10종) · 눈 프린팅 스티커 (10종) · 1단위 미세조정"
	_left_hint_lbl.text = "남 5종 / 여 5종 투명 PNG 얼굴 곡면 밀착 프린팅 + 간격·높이·크기 1단위 정밀 조정"
	_eye_spacing_val_lbl = null
	_eye_offset_y_val_lbl = null
	_eye_scale_val_lbl = null
	_eye_tune_sliders.clear()

	# 1) Compact 5x2 Bald Head Selector (10 heads visible at once)
	_add_section_header("대머리 두상 (10종)", "남 01~05 · 여 01~05")
	var head_grid := GridContainer.new()
	head_grid.columns = 5
	head_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_grid.add_theme_constant_override("h_separation", 4)
	head_grid.add_theme_constant_override("v_separation", 4)
	_left_content_vbox.add_child(head_grid)

	var cur_head := String(_draft_loadout.get("head_id", ""))
	for i in range(LOADOUT_STORE.HEAD_CATALOG.size()):
		var h := LOADOUT_STORE.HEAD_CATALOG[i]
		var hid := String(h["id"])
		var active := (hid == cur_head)
		var is_male := (String(h["gender"]) == "male")
		var accent := UIShonenTheme.COL_SKY_ACCENT if is_male else Color(0.96, 0.46, 0.62)
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 30)
		card.clip_contents = true
		card.tooltip_text = "%s (%s)" % [String(h["label"]), String(h["tag"])]
		_style_option_card(card, active, accent)
		var cap_id := hid
		card.pressed.connect(func() -> void: apply_part_selection("head_id", cap_id))
		head_grid.add_child(card)
		_left_focus_buttons.append(card)

		var num := (i + 1) if is_male else (i - 4)
		var short_lbl := Label.new()
		short_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		short_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		short_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		short_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		short_lbl.text = "%s%02d%s" % ["남" if is_male else "여", num, "★" if active else ""]
		UIShonenTheme.style_bold_label(short_lbl, 11, UIShonenTheme.COL_GOLD_PALE if active else Color.WHITE, 0)
		card.add_child(short_lbl)

	var cur_eye := String(_draft_loadout.get("eye_style", "eye_male_01_hero"))

	# 2) Male Eye Printing Stickers (5종) with live PNG thumbnails
	_add_section_header("남성 눈 프린팅 (5종)", "직선 아이라인 · 강인한 눈썹")
	var male_eye_grid := GridContainer.new()
	male_eye_grid.columns = 3
	male_eye_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	male_eye_grid.add_theme_constant_override("h_separation", 5)
	male_eye_grid.add_theme_constant_override("v_separation", 5)
	_left_content_vbox.add_child(male_eye_grid)

	for e in LOADOUT_STORE.EYE_STYLE_CATALOG:
		if String(e.get("gender", "")) != "male":
			continue
		male_eye_grid.add_child(_create_eye_sticker_card(e, cur_eye))

	# 3) Female Eye Printing Stickers (5종) + None (민얼굴)
	_add_section_header("여성 눈 프린팅 (5종) · 민얼굴", "속눈썹 · 윙 아이라인 · 성별 무관 자유 장착")
	var female_eye_grid := GridContainer.new()
	female_eye_grid.columns = 3
	female_eye_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	female_eye_grid.add_theme_constant_override("h_separation", 5)
	female_eye_grid.add_theme_constant_override("v_separation", 5)
	_left_content_vbox.add_child(female_eye_grid)

	for e in LOADOUT_STORE.EYE_STYLE_CATALOG:
		var eg := String(e.get("gender", ""))
		if eg != "female" and eg != "unisex":
			continue
		female_eye_grid.add_child(_create_eye_sticker_card(e, cur_eye))

	# 4) Real-Time Eye Transform Fine-Tuning Panel (Spacing / Vertical Offset / Scale)
	var tune_panel := PanelContainer.new()
	tune_panel.add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(UIShonenTheme.COL_GOLD, 8, 6))
	_left_content_vbox.add_child(tune_panel)

	var tune_v := VBoxContainer.new()
	tune_v.add_theme_constant_override("separation", 4)
	tune_panel.add_child(tune_v)

	var tune_hdr := HBoxContainer.new()
	tune_hdr.add_theme_constant_override("separation", 6)
	tune_v.add_child(tune_hdr)

	var tune_title := Label.new()
	tune_title.text = "눈 위치 · 간격 · 크기 1단위 정밀 조정"
	tune_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIShonenTheme.style_bold_label(tune_title, 12, UIShonenTheme.COL_GOLD_PALE, 0)
	tune_hdr.add_child(tune_title)

	var reset_eye_btn := _make_arcade_btn("눈 위치 초기화", Color(0.28, 0.22, 0.26), 10)
	reset_eye_btn.custom_minimum_size = Vector2(92, 22)
	reset_eye_btn.pressed.connect(reset_eye_transform)
	tune_hdr.add_child(reset_eye_btn)
	_left_focus_buttons.append(reset_eye_btn)

	_eye_spacing_val_lbl = _add_eye_tune_row(tune_v, "눈 간격", "eye_spacing", -0.35, 0.35, 0.01, 0.05)
	_eye_offset_y_val_lbl = _add_eye_tune_row(tune_v, "눈 높이", "eye_offset_y", -0.20, 0.20, 0.01, 0.05)
	_eye_scale_val_lbl = _add_eye_tune_row(tune_v, "눈 크기", "eye_scale", 0.75, 1.30, 0.01, 0.05)
	_refresh_eye_tune_labels()


func _create_eye_sticker_card(e: Dictionary, cur_eye: String) -> Button:
	var eid := String(e["id"])
	var active := (eid == cur_eye)
	var accent: Color = e["accent"] as Color
	var card := Button.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 52)
	card.clip_contents = true
	card.tooltip_text = "%s — %s" % [String(e["label"]), String(e["desc"])]
	_style_option_card(card, active, accent)
	var cap_id := eid
	card.pressed.connect(func() -> void: apply_part_selection("eye_style", cap_id))
	_left_focus_buttons.append(card)

	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 9)
	m.add_theme_constant_override("margin_right", 6)
	m.add_theme_constant_override("margin_top", 3)
	m.add_theme_constant_override("margin_bottom", 3)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	m.add_child(vb)

	var tex := EYE_PROJECTOR.get_eye_texture(eid)
	if tex != null:
		var bg_strip := ColorRect.new()
		bg_strip.custom_minimum_size = Vector2(0, 26)
		bg_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bg_strip.color = Color(0.95, 0.87, 0.80, 0.96)
		bg_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(bg_strip)

		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg_strip.add_child(tr)
	else:
		var none_strip := ColorRect.new()
		none_strip.custom_minimum_size = Vector2(0, 26)
		none_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_strip.color = Color(0.16, 0.14, 0.18, 0.90)
		none_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(none_strip)

		var none_lbl := Label.new()
		none_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		none_lbl.text = "미적용 (원본)"
		none_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		none_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_regular_label(none_lbl, 10, UIShonenTheme.COL_SUBTEXT)
		none_strip.add_child(none_lbl)

	var nm := Label.new()
	nm.text = ("%s ★" % String(e["label"])) if active else String(e["label"])
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.clip_text = true
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(nm, 10, UIShonenTheme.COL_GOLD_PALE if active else Color.WHITE, 0)
	vb.add_child(nm)

	return card


func _make_eye_step_btn(txt: String, base_col: Color, min_w: int) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.focus_mode = Control.FOCUS_ALL
	btn.custom_minimum_size = Vector2(min_w, 24)
	UIShonenTheme.style_button_font(btn, 10, false, 1)
	btn.add_theme_color_override("font_color", UIShonenTheme.COL_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", UIShonenTheme.COL_GOLD_PALE)
	btn.add_theme_stylebox_override("normal", UIShonenTheme.make_arcade_btn_box(base_col, "normal", 4, 3, 2, 2))
	btn.add_theme_stylebox_override("hover", UIShonenTheme.make_arcade_btn_box(base_col, "hover", 4, 3, 2, 2))
	btn.add_theme_stylebox_override("pressed", UIShonenTheme.make_arcade_btn_box(base_col, "pressed", 4, 3, 2, 2))
	btn.add_theme_stylebox_override("focus", _make_focus_ring_box(base_col))
	return btn


func _add_eye_tune_row(
	parent_v: VBoxContainer,
	row_title: String,
	field_key: String,
	min_val: float,
	max_val: float,
	fine_step: float,
	coarse_step: float
) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent_v.add_child(row)

	var lbl := Label.new()
	lbl.text = row_title
	lbl.custom_minimum_size = Vector2(52, 0)
	UIShonenTheme.style_bold_label(lbl, 11, UIShonenTheme.COL_IVORY, 0)
	row.add_child(lbl)

	var cap_key := field_key
	var btn_m5 := _make_eye_step_btn("-5", Color(0.18, 0.20, 0.28), 28)
	btn_m5.pressed.connect(func() -> void: adjust_eye_transform(cap_key, -coarse_step))
	row.add_child(btn_m5)
	_left_focus_buttons.append(btn_m5)

	var btn_m1 := _make_eye_step_btn("-1", Color(0.22, 0.27, 0.38), 26)
	btn_m1.pressed.connect(func() -> void: adjust_eye_transform(cap_key, -fine_step))
	row.add_child(btn_m1)
	_left_focus_buttons.append(btn_m1)

	var slider := HSlider.new()
	slider.name = "Slider_%s" % field_key
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = fine_step
	slider.value = float(_draft_loadout.get(field_key, 1.0 if field_key == "eye_scale" else 0.0))
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(72, 22)
	slider.focus_mode = Control.FOCUS_ALL
	var sl_bg := StyleBoxFlat.new()
	sl_bg.bg_color = UIShonenTheme.COL_BG_WELL
	sl_bg.border_color = UIShonenTheme.COL_IRON_BORDER
	sl_bg.set_border_width_all(1)
	sl_bg.set_corner_radius_all(2)
	sl_bg.content_margin_top = 4
	sl_bg.content_margin_bottom = 4
	var sl_fill := StyleBoxFlat.new()
	sl_fill.bg_color = UIShonenTheme.COL_SKY_ACCENT
	sl_fill.set_corner_radius_all(2)
	var sl_fill_hi := sl_fill.duplicate() as StyleBoxFlat
	sl_fill_hi.bg_color = UIShonenTheme.COL_GOLD
	slider.add_theme_stylebox_override("slider", sl_bg)
	slider.add_theme_stylebox_override("grabber_area", sl_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", sl_fill_hi)
	slider.value_changed.connect(func(new_v: float) -> void:
		if _eye_tune_syncing:
			return
		set_eye_transform_value(cap_key, new_v)
	)
	row.add_child(slider)
	_eye_tune_sliders[field_key] = slider

	var val_lbl := Label.new()
	val_lbl.text = "100%" if field_key == "eye_scale" else "0"
	val_lbl.custom_minimum_size = Vector2(38, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIShonenTheme.style_bold_label(val_lbl, 11, UIShonenTheme.COL_SKY_ACCENT, 0)
	row.add_child(val_lbl)

	var btn_p1 := _make_eye_step_btn("+1", Color(0.22, 0.27, 0.38), 26)
	btn_p1.pressed.connect(func() -> void: adjust_eye_transform(cap_key, fine_step))
	row.add_child(btn_p1)
	_left_focus_buttons.append(btn_p1)

	var btn_p5 := _make_eye_step_btn("+5", Color(0.18, 0.20, 0.28), 28)
	btn_p5.pressed.connect(func() -> void: adjust_eye_transform(cap_key, coarse_step))
	row.add_child(btn_p5)
	_left_focus_buttons.append(btn_p5)

	return val_lbl


func _build_wig_tint_tab_items() -> void:
	_left_title_lbl.text = "가발 (10종 공용 헤어) · 헤어 컬러 · 피부색"
	_left_hint_lbl.text = "두상 소켓에 즉시 탈부착 · 헤어 8종 · 피부색 10종 (초록·파랑 같은 장난 색 포함)"

	_add_section_header("가발 파츠 (10종 + 민머리)", "남/녀 100% 공용 호환")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 6)
	_left_content_vbox.add_child(grid)

	var cur_wig := String(_draft_loadout.get("wig_id", ""))
	for w in LOADOUT_STORE.WIG_CATALOG:
		var wid := String(w["id"])
		var active := (wid == cur_wig)
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 48)
		card.clip_contents = true
		_style_option_card(card, active, UIShonenTheme.COL_GOLD)
		var cap_id := wid
		card.pressed.connect(func() -> void: apply_part_selection("wig_id", cap_id))
		grid.add_child(card)
		_left_focus_buttons.append(card)

		var mv := _make_card_inner_vbox(card)
		var r1 := HBoxContainer.new()
		r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mv.add_child(r1)

		var nm := Label.new()
		nm.text = String(w["label"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(nm, 12, Color.WHITE, 0)
		r1.add_child(nm)

		var tg := Label.new()
		tg.text = "장착" if active else String(w["tag"])
		tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(tg, 10, UIShonenTheme.COL_GOLD_PALE if active else UIShonenTheme.COL_SUBTEXT, 0)
		r1.add_child(tg)

	_add_section_header("헤어 컬러 틴트 (8종)", "실시간 셰이더 틴팅")
	_add_tint_grid(LOADOUT_STORE.HAIR_TINT_CATALOG, "hair_tint")
	_add_section_header("피부색 (10종)", "몸과 얼굴 전체에 적용")
	_add_tint_grid(LOADOUT_STORE.SKIN_TINT_CATALOG, "skin_tint")


func _add_tint_grid(catalog: Array[Dictionary], key: String) -> void:
	var tint_grid := GridContainer.new()
	tint_grid.columns = 4
	tint_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tint_grid.add_theme_constant_override("h_separation", 6)
	tint_grid.add_theme_constant_override("v_separation", 6)
	_left_content_vbox.add_child(tint_grid)

	var cur_tint := String(_draft_loadout.get(key, "natural"))
	for t in catalog:
		var tid := String(t["id"])
		var active := (tid == cur_tint)
		var sw: Color = t["swatch"] as Color
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 40)
		card.clip_contents = true
		_style_option_card(card, active, sw)
		var cap_id := tid
		card.pressed.connect(func() -> void: apply_part_selection(key, cap_id))
		tint_grid.add_child(card)
		_left_focus_buttons.append(card)

		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 10)
		m.add_theme_constant_override("margin_right", 6)
		card.add_child(m)

		var rh := HBoxContainer.new()
		rh.alignment = BoxContainer.ALIGNMENT_CENTER
		rh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_theme_constant_override("separation", 5)
		m.add_child(rh)

		var box := ColorRect.new()
		box.custom_minimum_size = Vector2(12, 12)
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		box.color = sw
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rh.add_child(box)

		var lbl := Label.new()
		lbl.text = String(t["label"])
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(lbl, 11, UIShonenTheme.COL_GOLD_PALE if active else Color.WHITE, 0)
		rh.add_child(lbl)


func _build_weapon_tab_items() -> void:
	_left_title_lbl.text = "2단계 · 장착 무기 (노코스트 기본기 · MP 0)"
	_left_hint_lbl.text = "마나 소모 없이 순수 피지컬과 심리전(C/X)을 구성 · 체형별 모션 완전 변형"

	var cur_wep := String(_draft_loadout.get("weapon_id", "bare_fist"))
	var bmeta := LOADOUT_STORE.get_body_meta(String(_draft_loadout.get("body_id", "body_male_balanced")))
	var morph_id := String(bmeta.get("body_morph_id", "body_balanced"))

	for w in LOADOUT_STORE.WEAPON_CATALOG:
		var wid := String(w["id"])
		var active := (wid == cur_wep)
		var col: Color = w["color"] as Color
		var card := Button.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 96)
		card.clip_contents = true
		_style_option_card(card, active, col)
		var cap_id := wid
		card.pressed.connect(func() -> void: apply_part_selection("weapon_id", cap_id))
		_left_content_vbox.add_child(card)
		_left_focus_buttons.append(card)

		var mv := _make_card_inner_vbox(card)
		var r1 := HBoxContainer.new()
		r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r1.add_theme_constant_override("separation", 8)
		mv.add_child(r1)

		var nm := Label.new()
		nm.text = String(w["label"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(nm, 15, Color.WHITE, 1)
		r1.add_child(nm)

		var mp_chip := Label.new()
		mp_chip.text = String(w["badge"])
		mp_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(mp_chip, 11, UIShonenTheme.COL_EMERALD.lightened(0.24), 0)
		r1.add_child(mp_chip)

		var desc := Label.new()
		desc.text = String(w["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_regular_label(desc, 11, UIShonenTheme.COL_SUBTEXT)
		mv.add_child(desc)

		var morph_lbl := Label.new()
		morph_lbl.text = "현재 체형 변형: %s" % BodyMorphData.get_weapon_morph_role_tag(morph_id, wid)
		morph_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(morph_lbl, 11, col.lightened(0.24), 0)
		mv.add_child(morph_lbl)


func _build_skills_tab_items() -> void:
	_left_title_lbl.text = "3단계 · 3분할 기술서 (마나 MP 코스트 유틸리티)"
	_left_hint_lbl.text = "모든 추가 유틸리티 기술은 공정한 MP 소모를 가집니다 (미장착 시 Base 체술 MP 0)"

	var groups := [
		{
			"title": "기술 1 · [Z+X / D+XC] 콤보 시동·연장",
			"slot_key": "skill_zx",
			"catalog": LOADOUT_STORE.SKILL_ZX_CATALOG,
		},
		{
			"title": "기술 2 · [Z+C / V+XC] 변수 창출·견제",
			"slot_key": "skill_zc",
			"catalog": LOADOUT_STORE.SKILL_ZC_CATALOG,
		},
		{
			"title": "기술 3 · [Z+XC] 지상 필살기·장외 홈런",
			"slot_key": "skill_zxc",
			"catalog": LOADOUT_STORE.SKILL_ZXC_CATALOG,
		},
	]

	for grp in groups:
		var skey := String(grp["slot_key"])
		var cur_sid := String(_draft_loadout.get(skey, ""))
		_add_section_header(String(grp["title"]), "선택 시 즉시 장착")

		var grid := GridContainer.new()
		grid.columns = 2
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", 7)
		grid.add_theme_constant_override("v_separation", 6)
		_left_content_vbox.add_child(grid)

		for sk_raw in grp["catalog"]:
			var sid := String(sk_raw["id"])
			var sk: Dictionary = LOADOUT_STORE.get_body_base_skill_display(
				String(_draft_loadout["body_id"]),
				skey,
				String(_draft_loadout["weapon_id"])
			) if sid.ends_with("_base") else sk_raw
			var active := (sid == cur_sid)
			var mp_cost := int(sk.get("mp_cost", 0))
			var accent: Color = sk["accent"] as Color
			var card := Button.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.custom_minimum_size = Vector2(0, 68)
			card.clip_contents = true
			_style_option_card(card, active, accent)
			var cap_key := skey
			var cap_id := sid
			card.pressed.connect(func() -> void: apply_part_selection(cap_key, cap_id))
			grid.add_child(card)
			_left_focus_buttons.append(card)

			var mv := _make_card_inner_vbox(card)
			var r1 := HBoxContainer.new()
			r1.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r1.add_theme_constant_override("separation", 5)
			mv.add_child(r1)

			var nm := Label.new()
			nm.text = String(sk["label"])
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nm.clip_text = true
			nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIShonenTheme.style_bold_label(nm, 12, Color.WHITE, 0)
			r1.add_child(nm)

			var mp_lbl := Label.new()
			mp_lbl.text = "MP %d" % mp_cost
			mp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIShonenTheme.style_bold_label(
				mp_lbl,
				11,
				UIShonenTheme.COL_EMERALD.lightened(0.22) if mp_cost == 0 else UIShonenTheme.COL_SKY_ACCENT,
				0
			)
			r1.add_child(mp_lbl)

			var role_lbl := Label.new()
			role_lbl.text = String(sk["role"])
			role_lbl.clip_text = true
			role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIShonenTheme.style_bold_label(role_lbl, 10, accent.lightened(0.24), 0)
			mv.add_child(role_lbl)

			var desc_lbl := Label.new()
			desc_lbl.text = String(sk["desc"])
			desc_lbl.clip_text = true
			desc_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIShonenTheme.style_regular_label(desc_lbl, 10, UIShonenTheme.COL_SUBTEXT)
			mv.add_child(desc_lbl)


func _make_card_inner_vbox(card: Button) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 5)
	m.add_theme_constant_override("margin_bottom", 5)
	card.add_child(m)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	m.add_child(vb)
	return vb


func _wire_focus_neighbors() -> void:
	# 1) Top tabs horizontal loop + down into first left item
	var first_item_path := _left_focus_buttons[0].get_path() if not _left_focus_buttons.is_empty() else NodePath()
	for i in range(_tab_btns.size()):
		var tb := _tab_btns[i]
		var prev_tb := _tab_btns[posmod(i - 1, _tab_btns.size())]
		var next_node: Control = _tab_btns[i + 1] if i + 1 < _tab_btns.size() else _back_top_btn
		tb.focus_neighbor_left = prev_tb.get_path()
		tb.focus_neighbor_right = next_node.get_path()
		if not first_item_path.is_empty():
			tb.focus_neighbor_bottom = first_item_path
	if _back_top_btn != null and not _tab_btns.is_empty():
		_back_top_btn.focus_neighbor_left = _tab_btns[_tab_btns.size() - 1].get_path()
		_back_top_btn.focus_neighbor_right = _tab_btns[0].get_path()
		if _save_btn != null:
			_back_top_btn.focus_neighbor_bottom = _save_btn.get_path()

	# 2) Left items vertical/horizontal wiring + bridge to camera controls / save button
	var active_tab_path := _tab_btns[_active_tab].get_path() if _active_tab < _tab_btns.size() else NodePath()
	var n := _left_focus_buttons.size()
	for i in range(n):
		var btn := _left_focus_buttons[i]
		if i == 0 and not active_tab_path.is_empty():
			btn.focus_neighbor_top = active_tab_path
		if i == n - 1 and _save_btn != null:
			btn.focus_neighbor_bottom = _save_btn.get_path()

	# 3) Center camera buttons <-> right action buttons
	var cam_btns := [_rot_left_btn, _zoom_btn, _rot_right_btn, _rot_reset_btn]
	for i in range(cam_btns.size()):
		var cb: Button = cam_btns[i]
		if cb == null:
			continue
		if i > 0:
			cb.focus_neighbor_left = (cam_btns[i - 1] as Button).get_path()
		elif not first_item_path.is_empty():
			cb.focus_neighbor_left = first_item_path
		if i + 1 < cam_btns.size():
			cb.focus_neighbor_right = (cam_btns[i + 1] as Button).get_path()
		elif _save_btn != null:
			cb.focus_neighbor_right = _save_btn.get_path()
		if not active_tab_path.is_empty():
			cb.focus_neighbor_top = active_tab_path

	if _save_btn != null and _reset_btn != null and _close_btn != null:
		_save_btn.focus_neighbor_top = _back_top_btn.get_path() if _back_top_btn != null else active_tab_path
		_save_btn.focus_neighbor_bottom = _reset_btn.get_path()
		if _rot_reset_btn != null:
			_save_btn.focus_neighbor_left = _rot_reset_btn.get_path()
		_reset_btn.focus_neighbor_top = _save_btn.get_path()
		_reset_btn.focus_neighbor_right = _close_btn.get_path()
		_close_btn.focus_neighbor_top = _save_btn.get_path()
		_close_btn.focus_neighbor_left = _reset_btn.get_path()
