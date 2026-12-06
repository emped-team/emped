extends RefCounted

## HeroCraft In-Game Combat HUD Polish Leaf Module (Phase C Thin-Router).
## Owns:
## 1) Symmetric 1P + 2P/AI 56x56 beveled arcade portrait frames + zero-cost 1-shot 3D face closeup baker
##    (headless procedural emblem fallback + GPU SubViewport UPDATE_ONCE -> ImageTexture -> immediate queue_free,
##     ZERO OmniLight3D, ZERO active SubViewports during combat)
## 2) Zero-allocation portrait hit-shake & crimson-ivory rim flash state machine
## 3) Clean fighter name / CPU tag / weapon subtitle formatters (zero emoji tofu, zero body-type duplication)
## 4) Slanted beveled arcade HP / MP / GD gauge builders (18px 1P / 16px 2P, specular top bevel, fiery gold trail)
## 5) Sleek Esc Pause Menu Overlay + unobtrusive compact [Esc] 메뉴 corner button

const UIShonenTheme := preload("res://scripts/ui_shonen_theme.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const MY_PAGE_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")
const MODULAR_ASSEMBLER := preload("res://scripts/rig/modular_avatar_assembler.gd")

const COL_CYAN := UIShonenTheme.COL_SKY_ACCENT
const COL_BLUE := UIShonenTheme.COL_COBALT
const COL_ORANGE := UIShonenTheme.COL_VERMILION
const COL_GOLD := UIShonenTheme.COL_GOLD
const COL_CRIMSON := UIShonenTheme.COL_CRIMSON
const COL_GREEN := UIShonenTheme.COL_EMERALD
const COL_TEXT := UIShonenTheme.COL_IVORY
const COL_SUBTEXT := UIShonenTheme.COL_SUBTEXT

const PORTRAIT_FRAME_PX := 56
const PORTRAIT_BAKE_PX := 112
const EMBLEM_PX := 72
const PORTRAIT_YAW_DEG := -10.0
const PORTRAIT_FOV := 28.0
const HIT_FLASH_DURATION := 0.24
const SHAKE_BLEED_PX := 3.0

const HIT_BORDER_PEAK := Color(1.0, 0.94, 0.88, 1.0)
const HIT_BORDER_CRIMSON := Color(0.98, 0.16, 0.22, 1.0)
const HIT_MODULATE_RED := Color(1.0, 0.40, 0.38, 1.0)

const _STATE_META_KEY := &"_herocraft_combat_hud_polish_state"


static func _get_cache_state() -> Dictionary:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var root := (ml as SceneTree).root
		if root != null:
			if not root.has_meta(_STATE_META_KEY):
				root.set_meta(_STATE_META_KEY, {
					"emblems": {},
					"portraits": {},
					"inflight": {},
					"busy": false,
					"queue": [],
				})
			return root.get_meta(_STATE_META_KEY) as Dictionary
	return {
		"emblems": {},
		"portraits": {},
		"inflight": {},
		"busy": false,
		"queue": [],
	}


# ==============================================================================
# 1. NAME & WEAPON SUBTITLE FORMATTING (ZERO DUPLICATION, ZERO EMOJI TOFU)
# ==============================================================================

static func format_opponent_hud_name(raw_name: String) -> String:
	var s := raw_name.strip_edges()
	if s.is_empty():
		return "CPU · 파이터"
	if s.begins_with("[RED] AI "):
		return "[RED] CPU · %s" % s.substr(9).strip_edges()
	if s.begins_with("[BLUE] AI "):
		return "[BLUE] CPU · %s" % s.substr(10).strip_edges()
	if s.begins_with("AI "):
		return "CPU · %s" % s.substr(3).strip_edges()
	return s


static func format_weapon_chip(weapon_id: String) -> String:
	var clean_w := weapon_id.strip_edges()
	match clean_w:
		BODY_MORPH.WEAPON_SWORD:
			return "◆ 한 자루의 검"
		BODY_MORPH.WEAPON_GLOVES:
			return "◆ 복싱 글러브"
		"gravity_hammer":
			return "◆ 중력 해머"
		BODY_MORPH.WEAPON_BARE, "":
			return "◆ 맨손 격투"
		_:
			var wm := BODY_MORPH.get_weapon_meta(clean_w)
			var wname := String(wm.get("name", "맨손 격투")).strip_edges()
			if wname == "맨손 타격":
				wname = "맨손 격투"
			return "◆ %s" % wname


static func get_weapon_chip_color(weapon_id: String) -> Color:
	var wm := BODY_MORPH.get_weapon_meta(weapon_id)
	var c: Color = wm.get("color", COL_GOLD) as Color
	return c.lightened(0.24)


# ==============================================================================
# 2. ARCADE SLANTED BEVEL HUD PANEL & GAUGES
# ==============================================================================

static func make_polished_hud_panel(accent: Color, right_accent: bool, compact_vertical: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.052, 0.050, 0.078, 0.93)
	s.border_color = Color(accent.r * 0.70 + 0.05, accent.g * 0.70 + 0.05, accent.b * 0.70 + 0.08, 0.94)
	s.border_width_left = 2 if right_accent else 5
	s.border_width_right = 5 if right_accent else 2
	s.border_width_top = 2
	s.border_width_bottom = 3
	s.set_corner_radius_all(3)
	s.skew = Vector2(-0.10, 0.0)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6 if compact_vertical else 7
	s.content_margin_bottom = 6 if compact_vertical else 7
	s.shadow_size = 5
	s.shadow_offset = Vector2(3, 3)
	s.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
	p.add_theme_stylebox_override("panel", s)
	return p


static func make_arcade_hp_row(
	fill_col: Color,
	bar_h: int = 18,
	show_val: bool = true,
	skewed: bool = true,
	mirrored: bool = false
) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(60, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if mirrored else HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(val_lbl, 11, COL_TEXT, 1)

	var stack := Control.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stack.custom_minimum_size = Vector2(0, bar_h)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var skew_vec := Vector2(-0.22, 0.0) if skewed else Vector2.ZERO
	var fill_mode_dir := ProgressBar.FILL_END_TO_BEGIN if mirrored else ProgressBar.FILL_BEGIN_TO_END

	# Deep obsidian well + fiery gold-white delayed damage trail
	var trail := ProgressBar.new()
	trail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trail.show_percentage = false
	trail.fill_mode = fill_mode_dir
	trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.032, 0.028, 0.046, 0.98)
	bg.border_color = UIShonenTheme.COL_INK_PURE
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(2)
	bg.skew = skew_vec
	var tr_fg := StyleBoxFlat.new()
	tr_fg.bg_color = Color(1.0, 0.82, 0.30, 0.96)
	tr_fg.border_color = Color(1.0, 0.96, 0.82, 0.98)
	tr_fg.border_width_top = 2
	tr_fg.set_corner_radius_all(1)
	tr_fg.skew = skew_vec
	trail.add_theme_stylebox_override("background", bg)
	trail.add_theme_stylebox_override("fill", tr_fg)
	stack.add_child(trail)

	# Foreground real HP bar with bold 3px bright top specular bevel
	var bar := ProgressBar.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	bar.fill_mode = fill_mode_dir
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clear_bg := StyleBoxEmpty.new()
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.border_color = fill_col.lightened(0.42)
	fg.border_width_top = 3
	fg.set_corner_radius_all(1)
	fg.skew = skew_vec
	bar.add_theme_stylebox_override("background", clear_bg)
	bar.add_theme_stylebox_override("fill", fg)
	stack.add_child(bar)

	if mirrored and val_lbl != null:
		hbox.add_child(val_lbl)
	hbox.add_child(stack)
	if not mirrored and val_lbl != null:
		hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "trail": trail, "val": val_lbl, "fill": fg}


static func make_slim_bar_row(
	tag: String,
	fill_col: Color,
	bar_h: int = 9,
	show_val: bool = false,
	tag_w: int = 24,
	skewed: bool = true,
	val_w: int = 48,
	mirrored: bool = false
) -> Dictionary:
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var tag_lbl: Label = null
	if tag != "" or tag_w > 0:
		tag_lbl = Label.new()
		tag_lbl.text = tag
		tag_lbl.custom_minimum_size = Vector2(tag_w, 0)
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
		tag_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(tag_lbl, 10 if bar_h <= 6 else 11, COL_SUBTEXT, 1)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size = Vector2(0, bar_h)
	bar.show_percentage = false
	bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN if mirrored else ProgressBar.FILL_BEGIN_TO_END
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var skew_vec := Vector2(-0.22, 0.0) if skewed else Vector2.ZERO
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.036, 0.032, 0.052, 0.96)
	bg.border_color = UIShonenTheme.COL_INK_PURE if skewed else UIShonenTheme.COL_IRON_BORDER
	bg.set_border_width_all(1 if bar_h <= 6 else 2)
	bg.set_corner_radius_all(1)
	bg.skew = skew_vec
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.border_color = fill_col.lightened(0.36)
	fg.border_width_top = 1 if bar_h <= 6 else 2
	fg.set_corner_radius_all(1)
	fg.skew = skew_vec
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)

	var val_lbl: Label = null
	if show_val:
		val_lbl = Label.new()
		val_lbl.custom_minimum_size = Vector2(val_w, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if mirrored else HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UIShonenTheme.style_bold_label(val_lbl, 10 if bar_h <= 6 else 11, COL_TEXT, 1)

	if mirrored:
		if val_lbl != null:
			hbox.add_child(val_lbl)
		hbox.add_child(bar)
		if tag_lbl != null:
			hbox.add_child(tag_lbl)
	else:
		if tag_lbl != null:
			hbox.add_child(tag_lbl)
		hbox.add_child(bar)
		if val_lbl != null:
			hbox.add_child(val_lbl)

	return {"container": hbox, "bar": bar, "val": val_lbl, "fill": fg}


# ==============================================================================
# 3. PORTRAIT FRAME BUILDER + HIT-FLASH / SHAKE STATE (ZERO IDLE ALLOCATIONS)
# ==============================================================================

static func _make_portrait_frame_style(accent_col: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.055, 0.068, 0.112, 0.98)
	st.border_color = accent_col
	st.set_border_width_all(3)
	st.set_corner_radius_all(3)
	st.content_margin_left = 2
	st.content_margin_right = 2
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	st.shadow_color = Color(0.0, 0.0, 0.0, 0.86)
	st.shadow_size = 3
	st.shadow_offset = Vector2(2, 2)
	return st


static func _attach_portrait_texture_to_panel(
	panel: PanelContainer,
	accent_col: Color,
	frame_size: int,
	face_right: bool
) -> Dictionary:
	panel.custom_minimum_size = Vector2(frame_size, frame_size)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.clip_contents = true
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var st := _make_portrait_frame_style(accent_col)
	panel.add_theme_stylebox_override("panel", st)

	var clip_wrap := Control.new()
	clip_wrap.name = "PortraitClip"
	clip_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_wrap.clip_contents = true
	clip_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(clip_wrap)

	var tex_rect := TextureRect.new()
	tex_rect.name = "PortraitTex"
	tex_rect.anchor_left = 0.0
	tex_rect.anchor_top = 0.0
	tex_rect.anchor_right = 1.0
	tex_rect.anchor_bottom = 1.0
	tex_rect.offset_left = -SHAKE_BLEED_PX
	tex_rect.offset_top = -SHAKE_BLEED_PX
	tex_rect.offset_right = SHAKE_BLEED_PX
	tex_rect.offset_bottom = SHAKE_BLEED_PX
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.flip_h = face_right
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.texture = get_fallback_emblem(BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, accent_col)
	clip_wrap.add_child(tex_rect)

	return {
		"portrait_panel": panel,
		"portrait_style": st,
		"portrait_tex": tex_rect,
		"base_border_col": accent_col,
		"prev_hp": -1.0,
		"hit_flash_t": 0.0,
		"portrait_sig": "",
		"c_morph": "__init__",
		"c_wep": "__init__",
		"c_asm_body": "",
		"c_asm_head": "",
		"c_asm_wig": "",
		"c_mp_sig": "",
	}


static func upgrade_player_portrait_frame(
	badge_panel: PanelContainer,
	legacy_badge_lbl: Label,
	accent_col: Color,
	frame_size: int = PORTRAIT_FRAME_PX
) -> Dictionary:
	if legacy_badge_lbl != null:
		legacy_badge_lbl.text = ""
		legacy_badge_lbl.visible = false
	return _attach_portrait_texture_to_panel(badge_panel, accent_col, frame_size, true)


static func build_opponent_portrait_frame(accent_col: Color, frame_size: int = PORTRAIT_FRAME_PX) -> Dictionary:
	var panel := PanelContainer.new()
	panel.name = "OpponentPortraitFrame"
	return _attach_portrait_texture_to_panel(panel, accent_col, frame_size, false)


static func set_portrait_base_accent(state: Dictionary, accent_col: Color) -> void:
	if state.is_empty():
		return
	state["base_border_col"] = accent_col
	if float(state.get("hit_flash_t", 0.0)) <= 0.0:
		var st: StyleBoxFlat = state.get("portrait_style", null)
		if st != null:
			st.border_color = accent_col


static func reset_portrait_hit_state(state: Dictionary, initial_hp: float) -> void:
	if state.is_empty():
		return
	state["prev_hp"] = initial_hp
	state["hit_flash_t"] = 0.0
	var st: StyleBoxFlat = state.get("portrait_style", null)
	if st != null:
		st.border_color = state.get("base_border_col", COL_CYAN) as Color
	var tex: TextureRect = state.get("portrait_tex", null)
	if tex != null:
		tex.self_modulate = Color.WHITE
		tex.offset_left = -SHAKE_BLEED_PX
		tex.offset_top = -SHAKE_BLEED_PX
		tex.offset_right = SHAKE_BLEED_PX
		tex.offset_bottom = SHAKE_BLEED_PX


static func on_fighter_hp_changed(state: Dictionary, new_hp: float) -> void:
	if state.is_empty():
		return
	var prev_hp: float = float(state["prev_hp"])
	if prev_hp >= 0.0 and new_hp < prev_hp - 0.1:
		state["hit_flash_t"] = HIT_FLASH_DURATION
	state["prev_hp"] = new_hp


## Fast-path zero-allocation tick: returns immediately with 0 writes when hit_flash_t <= 0.0.
static func tick_portrait_hit_flash(state: Dictionary, delta: float) -> void:
	var t: float = float(state["hit_flash_t"])
	if t <= 0.0:
		return
	t -= delta
	var st: StyleBoxFlat = state["portrait_style"]
	var tex: TextureRect = state["portrait_tex"]
	if t <= 0.0:
		state["hit_flash_t"] = 0.0
		if st != null:
			st.border_color = state["base_border_col"] as Color
		if tex != null:
			tex.self_modulate = Color.WHITE
			tex.offset_left = -SHAKE_BLEED_PX
			tex.offset_top = -SHAKE_BLEED_PX
			tex.offset_right = SHAKE_BLEED_PX
			tex.offset_bottom = SHAKE_BLEED_PX
		return
	state["hit_flash_t"] = t
	var k: float = clampf(t / HIT_FLASH_DURATION, 0.0, 1.0)
	if st != null:
		var base_col: Color = state["base_border_col"] as Color
		if k > 0.55:
			var hi_k := (k - 0.55) / 0.45
			st.border_color = HIT_BORDER_CRIMSON.lerp(HIT_BORDER_PEAK, hi_k)
		else:
			st.border_color = base_col.lerp(HIT_BORDER_CRIMSON, k / 0.55)
	if tex != null:
		tex.self_modulate = Color.WHITE.lerp(HIT_MODULATE_RED, k * 0.72)
		var sx: float = sin(t * 82.0) * SHAKE_BLEED_PX * k
		var sy: float = cos(t * 64.0) * 2.0 * k
		tex.offset_left = -SHAKE_BLEED_PX + sx
		tex.offset_right = SHAKE_BLEED_PX + sx
		tex.offset_top = -SHAKE_BLEED_PX + sy
		tex.offset_bottom = SHAKE_BLEED_PX + sy


# ==============================================================================
# 4. PROCEDURAL EMBLEM FALLBACK (72x72, ZERO TEXT, CACHED FOR HEADLESS + FRAME 0)
# ==============================================================================

static func get_fallback_emblem(body_morph_id: String, weapon_id: String, accent_col: Color) -> ImageTexture:
	var cache := _get_cache_state()
	var emblem_cache: Dictionary = cache["emblems"]
	var key := "%s|%s|%d" % [body_morph_id, weapon_id, accent_col.to_rgba32()]
	if emblem_cache.has(key):
		return emblem_cache[key] as ImageTexture

	var img := Image.create(EMBLEM_PX, EMBLEM_PX, false, Image.FORMAT_RGBA8)
	var bg_center := Color(0.11, 0.13, 0.20, 1.0).lerp(accent_col, 0.16)
	var bg_edge := Color(0.042, 0.048, 0.078, 1.0)
	var rim_bright := accent_col.lightened(0.36)
	var sil_fill := Color(0.15, 0.17, 0.24, 1.0)
	var sil_hi := accent_col.lightened(0.28)
	var wep_col := get_weapon_chip_color(weapon_id)

	var is_agile := (body_morph_id == BODY_MORPH.BODY_AGILE)
	var is_heavy := (body_morph_id == BODY_MORPH.BODY_HEAVY)
	var head_rx := 11.0 if is_agile else (14.5 if is_heavy else 12.5)
	var head_ry := 13.0 if is_agile else (13.8 if is_heavy else 13.2)
	var head_cx := 36.0
	var head_cy := 30.0
	var sh_w := 21.0 if is_agile else (30.0 if is_heavy else 25.0)
	var sh_cy := 60.0

	for y in EMBLEM_PX:
		var fy := float(y)
		for x in EMBLEM_PX:
			var fx := float(x)
			# Radial dark studio backdrop
			var dx_bg := (fx - 36.0) / 42.0
			var dy_bg := (fy - 32.0) / 42.0
			var r_bg := clampf(sqrt(dx_bg * dx_bg + dy_bg * dy_bg), 0.0, 1.0)
			var col := bg_center.lerp(bg_edge, r_bg)

			# Subtle diagonal arcade energy ribbon behind bust
			var diag := absf((fx * 0.72 + fy * 0.68) - 48.0)
			if diag < 9.0:
				var band := 1.0 - (diag / 9.0)
				col = col.lerp(accent_col, band * 0.24)

			# Stylized fighter bust silhouette (head + hair crest + collar/shoulders)
			var hx := (fx - head_cx) / head_rx
			var hy := (fy - head_cy) / head_ry
			var head_d := hx * hx + hy * hy

			var sx := (fx - head_cx) / sh_w
			var sy := (fy - sh_cy) / 18.0
			var shoulder_d := sx * sx + sy * sy
			var in_neck := (absf(fx - head_cx) < (5.0 if is_agile else (7.5 if is_heavy else 6.0)) and fy >= 40.0 and fy <= 50.0)

			# Archetype hair silhouette crest
			var in_hair := false
			if is_agile:
				# Swept high ponytail arc on upper-left
				var px := (fx - 24.0) / 11.0
				var py := (fy - 19.0) / 7.5
				in_hair = (px * px + py * py < 1.0) or (head_d < 1.16 and fy < 27.0)
			elif is_heavy:
				# Broad slicked brow crown
				in_hair = (head_d < 1.15 and fy < 25.0)
			else:
				# Spiky hero hair tufts
				var spike_y := 16.5 - absf(sin((fx - 20.0) * 0.42)) * 5.2
				in_hair = (absf(fx - head_cx) < 14.5 and fy >= spike_y and fy <= 26.0)

			var in_bust := (head_d <= 1.0) or (shoulder_d <= 1.0 and fy >= 46.0) or in_neck or in_hair
			if in_bust:
				var rim_k := clampf((fx - (head_cx - head_rx)) / (head_rx * 2.0), 0.0, 1.0)
				col = sil_fill.lerp(sil_fill.lightened(0.18), rim_k)
				# Crisp rim contour on right edge of silhouette
				if (head_d > 0.74 and head_d <= 1.0 and fx > head_cx - 2.0) or (shoulder_d > 0.80 and shoulder_d <= 1.0 and fy >= 46.0):
					col = col.lerp(sil_hi, 0.72)
				# Subtle visor/eye light glint (pure horizontal slit, zero text)
				if fy >= 29.0 and fy <= 32.0 and ((fx >= 29.0 and fx <= 34.0) or (fx >= 38.0 and fx <= 43.0)):
					col = rim_bright

			# Subtle geometric weapon crest in bottom-right corner
			var wx := fx - 57.0
			var wy := fy - 57.0
			if weapon_id == BODY_MORPH.WEAPON_SWORD:
				if absf(wx + wy) < 2.2 and absf(wx) < 8.5 and absf(wy) < 8.5:
					col = wep_col
			elif weapon_id == BODY_MORPH.WEAPON_GLOVES:
				var gd := (wx * wx) / 36.0 + (wy * wy) / 28.0
				if gd < 1.0:
					col = wep_col if gd < 0.72 else UIShonenTheme.COL_INK_PURE
			else:
				if absf(wx) + absf(wy) < 6.5:
					col = wep_col if (absf(wx) + absf(wy) < 4.5) else UIShonenTheme.COL_INK_PURE

			# Crisp inner hairline frame
			if x == 1 or x == EMBLEM_PX - 2 or y == 1 or y == EMBLEM_PX - 2:
				col = col.lerp(rim_bright, 0.48)

			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	emblem_cache[key] = tex
	return tex


# ==============================================================================
# 5. ONE-SHOT 3D FACE CLOSEUP BAKER (ZERO PER-FRAME COST, ZERO OMNILIGHTS)
# ==============================================================================

static func _detect_live_eye_style(sd_rig: Node3D, fallback_gender: String) -> String:
	if not is_instance_valid(sd_rig) or not sd_rig.has_method("get_modular_assembler"):
		return MY_PAGE_STORE.get_default_eye_for_gender(fallback_gender)
	var asm: Node3D = sd_rig.get_modular_assembler()
	if not is_instance_valid(asm) or not asm.has_method("get_head_wig_socket"):
		return MY_PAGE_STORE.get_default_eye_for_gender(fallback_gender)
	var sock: Node3D = asm.get_head_wig_socket()
	if not is_instance_valid(sock):
		return MY_PAGE_STORE.get_default_eye_for_gender(fallback_gender)
	var stack: Array[Node] = [sock]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				for s_idx in mi.mesh.get_surface_count():
					var mat: Material = mi.get_surface_override_material(s_idx)
					var cur := mat
					var guard := 0
					while cur != null and guard < 8:
						if cur is ShaderMaterial and bool(cur.get_meta(EYE_PROJECTOR.EYE_PASS_META_KEY, false)):
							var tex_v: Variant = (cur as ShaderMaterial).get_shader_parameter("eye_tex")
							if tex_v is Texture2D:
								var rp := (tex_v as Texture2D).resource_path
								for eid in EYE_PROJECTOR.EYE_TEXTURE_PATHS.keys():
									if String(EYE_PROJECTOR.EYE_TEXTURE_PATHS[eid]) == rp:
										return String(eid)
						cur = cur.next_pass
						guard += 1
		for ch in n.get_children():
			stack.append(ch)
	return MY_PAGE_STORE.get_default_eye_for_gender(fallback_gender)


static func resolve_fighter_portrait_loadout(
	fighter: FighterBase,
	is_player: bool,
	active_mypage_loadout: Dictionary
) -> Dictionary:
	var morph_id := BODY_MORPH.BODY_BALANCED
	var weapon_id := BODY_MORPH.WEAPON_BARE
	if is_instance_valid(fighter):
		if "body_morph_id" in fighter and String(fighter.body_morph_id) != "":
			morph_id = String(fighter.body_morph_id)
		if "body_weapon_id" in fighter and String(fighter.body_weapon_id) != "":
			weapon_id = String(fighter.body_weapon_id)

	var live_body := ""
	var live_head := ""
	var live_wig := ""
	var live_gender := ""
	var has_live_rig := false
	if is_instance_valid(fighter) and is_instance_valid(fighter.sd_rig) and fighter.sd_rig.has_method("get_modular_assembler"):
		var asm: Node3D = fighter.sd_rig.get_modular_assembler()
		if is_instance_valid(asm) and asm.has_method("get_active_modular_v2_config"):
			var lcfg: Dictionary = asm.get_active_modular_v2_config()
			live_body = String(lcfg.get("body_id", ""))
			live_head = String(lcfg.get("head_id", ""))
			live_wig = String(lcfg.get("wig_id", ""))
			live_gender = String(lcfg.get("gender", ""))
			has_live_rig = (live_body != "")

	# For 1P, prefer saved My Page loadout when its body/head/wig matches the live fighter
	if is_player and not active_mypage_loadout.is_empty():
		var clean_mp := MY_PAGE_STORE.sanitize_loadout(active_mypage_loadout)
		var mp_morph := String(MY_PAGE_STORE.get_body_meta(String(clean_mp["body_id"])).get("body_morph_id", ""))
		var matches_morph := (mp_morph == morph_id)
		var matches_live := (not has_live_rig) or (
			live_body == String(clean_mp["body_id"])
			and live_head == String(clean_mp["head_id"])
			and live_wig == String(clean_mp["wig_id"])
		)
		if matches_morph and matches_live:
			clean_mp["weapon_id"] = weapon_id
			return clean_mp

	# Synthesize exact loadout from live rig metadata (2P/AI or custom look override)
	var body_id := live_body if live_body != "" else BODY_MORPH.get_modular_v2_body_id(morph_id)
	var def_look := MY_PAGE_STORE.default_look_for_body(body_id)
	var gender := live_gender if (live_gender == "male" or live_gender == "female") else ("female" if body_id.contains("_female_") else "male")
	var eye_id := _detect_live_eye_style(fighter.sd_rig if is_instance_valid(fighter) else null, gender)
	var raw := {
		"body_id": body_id,
		"head_id": live_head if live_head != "" else String(def_look["head_id"]),
		"wig_id": live_wig if has_live_rig else String(def_look["wig_id"]),
		"eye_style": eye_id,
		"eye_spacing": 0.0,
		"eye_offset_y": 0.0,
		"eye_scale": 1.0,
		"hair_tint": "natural",
		"skin_tint": "natural",
		"weapon_id": weapon_id,
	}
	return MY_PAGE_STORE.sanitize_loadout(raw)


static func compute_appearance_signature(loadout: Dictionary) -> String:
	return "%s|%s|%s|%s|%.2f|%.2f|%.2f|%s|%s" % [
		String(loadout.get("body_id", "")),
		String(loadout.get("head_id", "")),
		String(loadout.get("wig_id", "")),
		String(loadout.get("eye_style", "")),
		float(loadout.get("eye_spacing", 0.0)),
		float(loadout.get("eye_offset_y", 0.0)),
		float(loadout.get("eye_scale", 1.0)),
		String(loadout.get("hair_tint", "natural")),
		String(loadout.get("skin_tint", "natural")),
	]


## Zero-allocation fast check for _refresh_hud(): only resolves/bakes when morph, weapon, rig part, or MyPage loadout actually changed.
static func sync_fighter_portrait_if_dirty(
	host_node: Node,
	state: Dictionary,
	fighter: FighterBase,
	is_player: bool,
	active_mypage_loadout: Dictionary,
	mypage_sig: String,
	accent_col: Color,
	force: bool = false
) -> void:
	if state.is_empty() or not is_instance_valid(fighter):
		return
	var morph_now: String = fighter.body_morph_id if "body_morph_id" in fighter else ""
	var wep_now: String = fighter.body_weapon_id if "body_weapon_id" in fighter else BODY_MORPH.WEAPON_BARE
	var asm_b := ""
	var asm_h := ""
	var asm_w := ""
	if is_instance_valid(fighter.sd_rig):
		var asm: Variant = fighter.sd_rig.get_modular_assembler() if fighter.sd_rig.has_method("get_modular_assembler") else null
		if asm != null and is_instance_valid(asm):
			asm_b = str(asm._loaded_v2_body_id)
			asm_h = str(asm._loaded_v2_head_id)
			asm_w = str(asm._loaded_v2_wig_id)
	if not force and state["c_morph"] == morph_now and state["c_wep"] == wep_now and state["c_asm_body"] == asm_b and state["c_asm_head"] == asm_h and state["c_asm_wig"] == asm_w and (not is_player or state["c_mp_sig"] == mypage_sig):
		return
	state["c_morph"] = morph_now
	state["c_wep"] = wep_now
	state["c_asm_body"] = asm_b
	state["c_asm_head"] = asm_h
	state["c_asm_wig"] = asm_w
	if is_player:
		state["c_mp_sig"] = mypage_sig
	sync_fighter_portrait(host_node, state, fighter, is_player, active_mypage_loadout, accent_col)


## Fast check used by _refresh_hud(): updates portrait only when appearance signature actually changed.
static func sync_fighter_portrait(
	host_node: Node,
	state: Dictionary,
	fighter: FighterBase,
	is_player: bool,
	active_mypage_loadout: Dictionary,
	accent_col: Color
) -> void:
	if state.is_empty() or not is_instance_valid(fighter):
		return
	var tex_rect: TextureRect = state.get("portrait_tex", null)
	if not is_instance_valid(tex_rect):
		return

	var loadout := resolve_fighter_portrait_loadout(fighter, is_player, active_mypage_loadout)
	var sig := compute_appearance_signature(loadout)
	if String(state.get("portrait_sig", "")) == sig and tex_rect.texture != null:
		return

	state["portrait_sig"] = sig
	tex_rect.set_meta("_portrait_sig", sig)

	var cache := _get_cache_state()
	var portrait_cache: Dictionary = cache["portraits"]
	var inflight: Dictionary = cache["inflight"]
	var queue: Array = cache["queue"]

	if portrait_cache.has(sig):
		tex_rect.texture = portrait_cache[sig] as ImageTexture
		return

	# Immediate Frame-0 / Headless fallback emblem (zero text!)
	var morph_id: String = fighter.body_morph_id if ("body_morph_id" in fighter and fighter.body_morph_id != "") else BODY_MORPH.BODY_BALANCED
	var wep_id: String = fighter.body_weapon_id if ("body_weapon_id" in fighter and fighter.body_weapon_id != "") else BODY_MORPH.WEAPON_BARE
	tex_rect.texture = get_fallback_emblem(morph_id, wep_id, accent_col)

	# Hard performance rule: never allocate SubViewports in headless QA
	if DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(host_node) or not host_node.is_inside_tree():
		return

	if inflight.has(sig):
		var waiters: Array = inflight[sig]
		if not waiters.has(tex_rect):
			waiters.append(tex_rect)
		return

	inflight[sig] = [tex_rect]
	queue.append({
		"host": host_node,
		"sig": sig,
		"loadout": loadout,
		"accent": accent_col,
	})
	if not bool(cache.get("busy", false)):
		_drain_portrait_bake_queue()


static func _drain_portrait_bake_queue() -> void:
	var cache := _get_cache_state()
	if bool(cache.get("busy", false)):
		return
	cache["busy"] = true
	var queue: Array = cache["queue"]
	while not queue.is_empty():
		var job: Dictionary = queue.pop_front()
		var host: Node = job.get("host", null)
		var sig: String = String(job.get("sig", ""))
		var loadout: Dictionary = job.get("loadout", {})
		var accent: Color = job.get("accent", COL_GOLD) as Color
		await _bake_one_portrait(host, sig, loadout, accent)
	cache["busy"] = false


static func _collect_world_mesh_bounds(root_node: Node, skip_node: Node = null) -> Dictionary:
	var min_p := Vector3(INF, INF, INF)
	var max_p := Vector3(-INF, -INF, -INF)
	var found := false
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if skip_node != null and n == skip_node:
			continue
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.visible and mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				var xf := mi.global_transform if mi.is_inside_tree() else mi.transform
				for cx in [0.0, 1.0]:
					for cy in [0.0, 1.0]:
						for cz in [0.0, 1.0]:
							var corner := xf * (aabb.position + Vector3(aabb.size.x * cx, aabb.size.y * cy, aabb.size.z * cz))
							min_p = min_p.min(corner)
							max_p = max_p.max(corner)
							found = true
		for ch in n.get_children():
			stack.append(ch)
	return {"found": found, "min": min_p, "max": max_p}


static func _start_portrait_idle(assembler: Node3D) -> void:
	if not is_instance_valid(assembler) or not assembler.has_method("get_animation_player"):
		return
	var ap: AnimationPlayer = assembler.get_animation_player()
	if not is_instance_valid(ap):
		return
	for clip in ["mixamo_core/Fighting_Idle", "mixamo_core/Bouncing_Fight_Idle", "base/Idle", "Idle", "action/idle"]:
		if ap.has_animation(clip):
			ap.play(clip)
			ap.advance(0.05)
			return
	for a in ap.get_animation_list():
		if String(a).to_lower().contains("idle"):
			ap.play(a)
			ap.advance(0.05)
			return


static func _frame_portrait_camera(assembler: Node3D, cam: Camera3D) -> void:
	assembler.position = Vector3.ZERO
	var bounds := _collect_world_mesh_bounds(assembler)
	var total_h := 1.80
	if bool(bounds.get("found", false)):
		var min_v: Vector3 = bounds["min"]
		var max_v: Vector3 = bounds["max"]
		if is_finite(min_v.y) and is_finite(max_v.y):
			assembler.position.y += (0.01 - min_v.y)
			total_h = clampf(max_v.y - min_v.y, 1.15, 3.20)

	# Match avatar_preview_viewport.gd:437-473 head/wig AABB closeup framing,
	# centering on the actual head mesh so tall ponytails or long hair never shift the face off-center.
	var head_center_x := 0.0
	var head_center_y := total_h * 0.89
	var head_center_z := 0.0
	var head_h := total_h * 0.145
	var sock: Node3D = assembler.get_head_wig_socket() if assembler.has_method("get_head_wig_socket") else null
	var wig_piv: Node3D = assembler.get_wig_mount_pivot() if assembler.has_method("get_wig_mount_pivot") else null
	if is_instance_valid(sock):
		var rigid_mount: Node3D = sock.get_node_or_null("RigidHeadMount") as Node3D
		var ref_root: Node3D = rigid_mount if is_instance_valid(rigid_mount) else sock
		var hb := _collect_world_mesh_bounds(ref_root, wig_piv)
		if not bool(hb.get("found", false)):
			hb = _collect_world_mesh_bounds(ref_root)
		if bool(hb.get("found", false)):
			var hmin: Vector3 = hb["min"]
			var hmax: Vector3 = hb["max"]
			var hy_mid := lerpf(hmin.y, hmax.y, 0.52)
			if is_finite(hy_mid) and hy_mid > total_h * 0.60 and hy_mid < total_h * 1.15:
				head_center_x = (hmin.x + hmax.x) * 0.5
				head_center_y = hy_mid
				head_center_z = (hmin.z + hmax.z) * 0.5
				head_h = clampf(hmax.y - hmin.y, 0.19, 0.30)

	var tan_face := tan(deg_to_rad(PORTRAIT_FOV * 0.5))
	var face_dist := clampf((head_h * 0.90) / maxf(tan_face, 0.1), 0.54, 0.78)
	var look_pt := Vector3(head_center_x, head_center_y + 0.004, head_center_z)
	var cam_pos := Vector3(head_center_x, head_center_y + 0.016, head_center_z + face_dist)
	cam.fov = PORTRAIT_FOV
	cam.look_at_from_position(cam_pos, look_pt, Vector3.UP)
	cam.reset_physics_interpolation()


static func _bake_one_portrait(host_node: Node, sig: String, loadout: Dictionary, accent_col: Color) -> void:
	var cache := _get_cache_state()
	var portrait_cache: Dictionary = cache["portraits"]
	var inflight: Dictionary = cache["inflight"]
	if not is_instance_valid(host_node) or not host_node.is_inside_tree():
		inflight.erase(sig)
		return
	var tree := host_node.get_tree()
	if tree == null:
		inflight.erase(sig)
		return

	var vp := SubViewport.new()
	vp.name = "HudPortraitBakeVP"
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_4X
	vp.size = Vector2i(PORTRAIT_BAKE_PX, PORTRAIT_BAKE_PX)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.068, 0.082, 0.135, 1.0).lerp(accent_col, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.80, 1.0)
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)

	# DirectionalLight3D ONLY (key + rim + soft front fill) — ZERO OmniLight3D!
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.96, 0.90)
	key_light.light_energy = 1.22
	key_light.shadow_enabled = false
	key_light.rotation_degrees = Vector3(-22.0, 26.0, 0.0)
	vp.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color(0.46, 0.80, 1.0).lerp(accent_col.lightened(0.25), 0.35)
	rim_light.light_energy = 1.05
	rim_light.shadow_enabled = false
	rim_light.rotation_degrees = Vector3(-14.0, -146.0, 0.0)
	vp.add_child(rim_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.light_color = Color(0.96, 0.90, 0.84)
	fill_light.light_energy = 0.28
	fill_light.shadow_enabled = false
	fill_light.rotation_degrees = Vector3(-8.0, -32.0, 0.0)
	vp.add_child(fill_light)

	var pivot := Node3D.new()
	pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pivot.rotation.y = deg_to_rad(PORTRAIT_YAW_DEG)
	vp.add_child(pivot)

	var assembler: Node3D = MODULAR_ASSEMBLER.new()
	assembler.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pivot.add_child(assembler)

	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.current = true
	cam.fov = PORTRAIT_FOV
	cam.near = 0.05
	cam.far = 20.0
	vp.add_child(cam)

	host_node.add_child(vp)

	var cfg := MY_PAGE_STORE.to_assembler_config(loadout)
	var asm_res: Dictionary = assembler.assemble_modular_v2(cfg)
	if not bool(asm_res.get("ok", false)):
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.queue_free()
		inflight.erase(sig)
		return

	_start_portrait_idle(assembler)
	EYE_PROJECTOR.apply_to_assembler(assembler, String(loadout.get("eye_style", "eye_male_01_hero")), MY_PAGE_STORE.get_eye_transform(loadout))

	# Wait 1 frame so BoneAttachment3D global transforms settle, frame closeup with interpolation OFF,
	# flush 1 frame so Camera3D transform is live in RenderingServer, then trigger single-shot render.
	await tree.process_frame
	if not is_instance_valid(vp) or not is_instance_valid(assembler) or not is_instance_valid(cam):
		if is_instance_valid(vp):
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
			vp.queue_free()
		inflight.erase(sig)
		return

	_frame_portrait_camera(assembler, cam)
	await tree.process_frame
	if not is_instance_valid(vp):
		inflight.erase(sig)
		return

	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await tree.process_frame
	await RenderingServer.frame_post_draw

	var baked_tex: ImageTexture = null
	if is_instance_valid(vp):
		var vp_tex := vp.get_texture()
		if vp_tex != null:
			var img := vp_tex.get_image()
			if img != null and not img.is_empty():
				baked_tex = ImageTexture.create_from_image(img)
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		vp.queue_free()

	if baked_tex != null:
		portrait_cache[sig] = baked_tex
		var waiters: Array = inflight.get(sig, [])
		for w_v in waiters:
			if is_instance_valid(w_v) and w_v is TextureRect:
				var tr := w_v as TextureRect
				if String(tr.get_meta("_portrait_sig", "")) == sig:
					tr.texture = baked_tex

	inflight.erase(sig)


# ==============================================================================
# 6. UNOBTRUSIVE [Esc] CORNER BUTTON & CLEAN IN-MATCH PAUSE OVERLAY
# ==============================================================================

static func build_esc_corner_button(parent: Control, on_open_pause: Callable) -> Button:
	var btn := Button.new()
	btn.name = "MatchEscHintBtn"
	btn.text = "[Esc] 메뉴"
	btn.focus_mode = Control.FOCUS_NONE
	btn.anchor_left = 0.0
	btn.anchor_right = 0.0
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = 20
	btn.offset_right = 104
	btn.offset_top = -34
	btn.offset_bottom = -12
	btn.custom_minimum_size = Vector2(82, 22)
	btn.visible = false
	UIShonenTheme.style_button_font(btn, 10, false, 0)
	btn.add_theme_color_override("font_color", Color(0.84, 0.82, 0.78, 0.90))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)

	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.05, 0.05, 0.08, 0.74)
	st.border_color = Color(0.42, 0.44, 0.54, 0.62)
	st.set_border_width_all(1)
	st.set_corner_radius_all(3)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 2
	st.content_margin_bottom = 2
	var hov := st.duplicate() as StyleBoxFlat
	hov.bg_color = Color(0.14, 0.15, 0.22, 0.92)
	hov.border_color = COL_GOLD
	btn.add_theme_stylebox_override("normal", st)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.pressed.connect(on_open_pause)
	parent.add_child(btn)
	return btn


static func build_pause_menu_overlay(
	parent: Control,
	make_screen_panel: Callable,
	make_panel_header_strip: Callable,
	make_pill_btn: Callable,
	callbacks: Dictionary
) -> Dictionary:
	var overlay := ColorRect.new()
	overlay.name = "MatchPauseOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.02, 0.04, 0.72)
	overlay.visible = false
	parent.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card: PanelContainer = make_screen_panel.call(COL_GOLD)
	card.custom_minimum_size = Vector2(376, 0)
	center.add_child(card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 10)
	card.add_child(pv)

	var hdr: PanelContainer = make_panel_header_strip.call("일시 정지 · 전투 메뉴", "PAUSE", COL_GOLD)
	pv.add_child(hdr)

	var resume_btn: Button = make_pill_btn.call("▶ 전투 계속하기 (Esc)", COL_GREEN, true)
	resume_btn.custom_minimum_size = Vector2(0, 44)
	resume_btn.pressed.connect(callbacks["resume"] as Callable)
	pv.add_child(resume_btn)

	var room_btn: Button = make_pill_btn.call("⇄ 대기방으로 이동", COL_BLUE, true)
	room_btn.custom_minimum_size = Vector2(0, 40)
	room_btn.pressed.connect(callbacks["waiting_room"] as Callable)
	pv.add_child(room_btn)

	var settings_btn: Button = make_pill_btn.call("♪ 설정 · BGM", Color(0.18, 0.30, 0.46), true)
	settings_btn.custom_minimum_size = Vector2(0, 40)
	settings_btn.pressed.connect(callbacks["settings"] as Callable)
	pv.add_child(settings_btn)

	var pad_btn: Button = make_pill_btn.call("패드 터치 UI: OFF", Color(0.20, 0.24, 0.32), true)
	pad_btn.custom_minimum_size = Vector2(0, 40)
	pad_btn.pressed.connect(callbacks["toggle_touch_pad"] as Callable)
	pv.add_child(pad_btn)

	var lobby_btn: Button = make_pill_btn.call("◀ 메인 로비", COL_CRIMSON, true)
	lobby_btn.custom_minimum_size = Vector2(0, 40)
	lobby_btn.pressed.connect(callbacks["show_lobby"] as Callable)
	pv.add_child(lobby_btn)

	return {
		"overlay": overlay,
		"card": card,
		"resume_btn": resume_btn,
		"pad_btn": pad_btn,
	}
