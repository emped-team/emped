class_name AvatarPreviewViewport
extends PanelContainer

## Dedicated 3D SubViewport studio turntable for EMPED My Page.
## Mounts ModularAvatarAssembler with 3-point studio lighting, smooth keyboard/mouse
## turntable rotation, Full-Body <-> Face/Neck Closeup zoom, hair tinting, eye-print
## overlay feedback, and live weapon prop preview.

const LOADOUT_STORE := preload("res://scripts/ui/mypage_loadout_store.gd")
const UIShonenTheme := preload("res://scripts/ui_shonen_theme.gd")
const EYE_PROJECTOR := preload("res://scripts/ui/eye_sticker_projector.gd")

const ZOOM_FULL_CAM_POS := Vector3(0.0, 1.02, 3.05)
const ZOOM_FULL_LOOK_AT := Vector3(0.0, 0.90, 0.0)
const ZOOM_FULL_FOV := 34.0

const ZOOM_FACE_CAM_POS := Vector3(0.0, 1.50, 0.98)
const ZOOM_FACE_LOOK_AT := Vector3(0.0, 1.46, 0.0)
const ZOOM_FACE_FOV := 28.0

var _svc: SubViewportContainer = null
var _vp: SubViewport = null
var _cam: Camera3D = null
var _turntable: Node3D = null
var _assembler: ModularAvatarAssembler = null
var _ring_mat: StandardMaterial3D = null
var _eye_overlay_root: Node3D = null
var _weapon_preview_root: Node3D = null
var _status_chip_lbl: Label = null
var _zoom_chip_lbl: Label = null

var _full_cam_pos: Vector3 = Vector3(0.0, 1.05, 3.35)
var _full_look_at: Vector3 = Vector3(0.0, 0.94, 0.0)
var _face_cam_pos: Vector3 = Vector3(0.0, 1.66, 0.96)
var _face_look_at: Vector3 = Vector3(0.0, 1.62, 0.0)

var _target_yaw: float = 0.22
var _current_yaw: float = 0.22
var _face_closeup: bool = false
var _zoom_blend: float = 0.0
var _auto_spin: bool = false
var _dragging: bool = false
var _last_sig: String = ""
var _last_mesh_sig: String = ""
var _last_eye_id: String = ""
var _last_assembly_ok: bool = false
var _last_triangle_count: int = 0
var _active_loadout: Dictionary = {}
var _idle_time: float = 0.0


func _init() -> void:
	name = "AvatarPreviewViewport"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(340, 360)
	clip_contents = true


func _ready() -> void:
	_build_stage()


func _build_stage() -> void:
	if _svc != null:
		return

	add_theme_stylebox_override("panel", UIShonenTheme.make_sub_panel_box(UIShonenTheme.COL_GOLD, 3, 3))

	var overlay_box := Control.new()
	overlay_box.name = "PreviewOverlayBox"
	overlay_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	overlay_box.clip_contents = true
	add_child(overlay_box)

	_svc = SubViewportContainer.new()
	_svc.name = "ModularPreviewSVC"
	_svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_svc.stretch = true
	_svc.mouse_filter = Control.MOUSE_FILTER_STOP
	_svc.gui_input.connect(_on_preview_gui_input)
	overlay_box.add_child(_svc)

	_vp = SubViewport.new()
	_vp.name = "ModularPreviewSubViewport"
	_vp.own_world_3d = true
	_vp.transparent_bg = false
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = Vector2i(512, 600)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if DisplayServer.get_name() != "headless" else SubViewport.UPDATE_DISABLED
	_svc.add_child(_vp)

	# Studio WorldEnvironment (balanced matte cel studio — zero whiteout on pale peach skin)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.055, 0.068, 0.112, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.60, 0.72, 1.0)
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	var we := WorldEnvironment.new()
	we.environment = env
	_vp.add_child(we)

	# 3-Point Matte Studio Lighting: Neutral-Warm Key + Cool Rim + Soft Front Fill (~30% reduced vs prior over-exposure)
	var key_light := DirectionalLight3D.new()
	key_light.name = "StudioKeyLight"
	key_light.light_color = Color(1.0, 0.96, 0.91)
	key_light.light_energy = 1.15
	key_light.shadow_enabled = false
	key_light.rotation_degrees = Vector3(-26.0, 28.0, 0.0)
	_vp.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.name = "StudioRimLight"
	rim_light.light_color = Color(0.46, 0.78, 1.0)
	rim_light.light_energy = 0.80
	rim_light.shadow_enabled = false
	rim_light.rotation_degrees = Vector3(-16.0, -148.0, 0.0)
	_vp.add_child(rim_light)

	var fill_light := OmniLight3D.new()
	fill_light.name = "StudioFillLight"
	fill_light.light_color = Color(0.96, 0.88, 0.78)
	fill_light.light_energy = 0.55
	fill_light.omni_range = 6.5
	fill_light.position = Vector3(-1.3, 1.45, 2.2)
	_vp.add_child(fill_light)

	# Background studio halo ring
	var halo := MeshInstance3D.new()
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var htor := TorusMesh.new()
	htor.inner_radius = 1.12
	htor.outer_radius = 1.16
	htor.rings = 36
	htor.ring_segments = 8
	halo.mesh = htor
	halo.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	halo.position = Vector3(0.0, 1.02, -1.55)
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color(0.98, 0.74, 0.14, 0.34)
	hmat.emission_enabled = true
	hmat.emission = Color(0.98, 0.74, 0.14)
	hmat.emission_energy_multiplier = 0.55
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.material_override = hmat
	_vp.add_child(halo)

	# Turntable pivot + podium pedestal
	_turntable = Node3D.new()
	_turntable.name = "TurntablePivot"
	_turntable.rotation.y = _current_yaw
	_vp.add_child(_turntable)

	var base := MeshInstance3D.new()
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bcyl := CylinderMesh.new()
	bcyl.top_radius = 0.64
	bcyl.bottom_radius = 0.74
	bcyl.height = 0.10
	bcyl.radial_segments = 28
	base.mesh = bcyl
	base.position = Vector3(0.0, -0.05, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.11, 0.12, 0.18)
	bmat.metallic = 0.58
	bmat.roughness = 0.30
	base.material_override = bmat
	_turntable.add_child(base)

	var ring := MeshInstance3D.new()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rtor := TorusMesh.new()
	rtor.inner_radius = 0.62
	rtor.outer_radius = 0.69
	rtor.rings = 32
	rtor.ring_segments = 8
	ring.mesh = rtor
	ring.position = Vector3(0.0, 0.005, 0.0)
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = UIShonenTheme.COL_GOLD
	_ring_mat.emission_enabled = true
	_ring_mat.emission = UIShonenTheme.COL_GOLD
	_ring_mat.emission_energy_multiplier = 1.45
	ring.material_override = _ring_mat
	_turntable.add_child(ring)

	_assembler = ModularAvatarAssembler.new()
	_assembler.name = "MyPageAvatarAssembler"
	_turntable.add_child(_assembler)

	_eye_overlay_root = Node3D.new()
	_eye_overlay_root.name = "EyePrintOverlay"
	_turntable.add_child(_eye_overlay_root)

	_weapon_preview_root = Node3D.new()
	_weapon_preview_root.name = "WeaponPreviewProp"
	_turntable.add_child(_weapon_preview_root)

	_cam = Camera3D.new()
	_cam.name = "StudioCamera"
	_cam.current = true
	_cam.fov = ZOOM_FULL_FOV
	_cam.near = 0.08
	_cam.far = 40.0
	_vp.add_child(_cam)
	_apply_camera_transform(0.0)

	# Top-left status chip (live 3D assembly info)
	var top_chip := PanelContainer.new()
	top_chip.anchor_left = 0.0
	top_chip.anchor_top = 0.0
	top_chip.offset_left = 10
	top_chip.offset_top = 10
	top_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip_st := StyleBoxFlat.new()
	chip_st.bg_color = Color(0.04, 0.05, 0.09, 0.84)
	chip_st.border_color = UIShonenTheme.COL_GOLD
	chip_st.border_width_left = 3
	chip_st.border_width_top = 1
	chip_st.border_width_right = 1
	chip_st.border_width_bottom = 1
	chip_st.set_corner_radius_all(3)
	chip_st.content_margin_left = 9
	chip_st.content_margin_right = 9
	chip_st.content_margin_top = 4
	chip_st.content_margin_bottom = 4
	top_chip.add_theme_stylebox_override("panel", chip_st)
	overlay_box.add_child(top_chip)

	_status_chip_lbl = Label.new()
	_status_chip_lbl.text = "LIVE 3D MODULAR V2"
	_status_chip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_status_chip_lbl, 11, UIShonenTheme.COL_GOLD_PALE, 0)
	top_chip.add_child(_status_chip_lbl)

	# Top-right camera mode badge
	var zoom_chip := PanelContainer.new()
	zoom_chip.anchor_left = 1.0
	zoom_chip.anchor_right = 1.0
	zoom_chip.anchor_top = 0.0
	zoom_chip.offset_left = -148
	zoom_chip.offset_right = -10
	zoom_chip.offset_top = 10
	zoom_chip.offset_bottom = 34
	zoom_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zoom_chip.add_theme_stylebox_override("panel", chip_st.duplicate())
	overlay_box.add_child(zoom_chip)

	_zoom_chip_lbl = Label.new()
	_zoom_chip_lbl.text = "전신 뷰 [F: 얼굴 줌]"
	_zoom_chip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_chip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIShonenTheme.style_bold_label(_zoom_chip_lbl, 11, UIShonenTheme.COL_SKY_ACCENT, 0)
	zoom_chip.add_child(_zoom_chip_lbl)


func _process(delta: float) -> void:
	if not visible or _turntable == null:
		return
	_idle_time += delta
	if _auto_spin and not _dragging:
		_target_yaw += delta * 0.45
	_current_yaw = lerpf(_current_yaw, _target_yaw, clampf(delta * 10.0, 0.0, 1.0))
	_turntable.rotation.y = _current_yaw

	var target_blend := 1.0 if _face_closeup else 0.0
	if absf(_zoom_blend - target_blend) > 0.001:
		_zoom_blend = lerpf(_zoom_blend, target_blend, clampf(delta * 8.5, 0.0, 1.0))
		_apply_camera_transform(_zoom_blend)

	# Advance idle animation cleanly if mounted in MANUAL callback mode
	if is_instance_valid(_assembler):
		var ap := _assembler.get_animation_player()
		if is_instance_valid(ap) and ap.current_animation != "":
			ap.advance(delta)


func _apply_camera_transform(blend: float) -> void:
	if _cam == null:
		return
	var pos := _full_cam_pos.lerp(_face_cam_pos, blend)
	var look := _full_look_at.lerp(_face_look_at, blend)
	_cam.fov = lerpf(ZOOM_FULL_FOV, ZOOM_FACE_FOV, blend)
	_cam.look_at_from_position(pos, look, Vector3.UP)


func set_preview_active(active: bool) -> void:
	if _vp == null:
		return
	if DisplayServer.get_name() == "headless":
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED


func force_render_once() -> void:
	if _vp != null and DisplayServer.get_name() != "headless":
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func rotate_by(delta_rad: float) -> void:
	_target_yaw += delta_rad


func reset_rotation() -> void:
	_target_yaw = 0.22


func set_zoom_mode(face_closeup: bool, immediate: bool = false) -> void:
	_face_closeup = face_closeup
	if immediate:
		_zoom_blend = 1.0 if _face_closeup else 0.0
		_apply_camera_transform(_zoom_blend)
	if _zoom_chip_lbl != null:
		_zoom_chip_lbl.text = "얼굴 줌 [F: 전신 뷰]" if _face_closeup else "전신 뷰 [F: 얼굴 줌]"


func toggle_zoom() -> void:
	set_zoom_mode(not _face_closeup)


func is_face_closeup() -> bool:
	return _face_closeup


func get_assembler() -> ModularAvatarAssembler:
	return _assembler


func get_last_assembly_stats() -> Dictionary:
	return {
		"ok": _last_assembly_ok,
		"triangles": _last_triangle_count,
		"signature": _last_sig,
	}


func apply_loadout(loadout: Dictionary, force: bool = false) -> Dictionary:
	_build_stage()
	var clean := LOADOUT_STORE.sanitize_loadout(loadout)
	var sig := LOADOUT_STORE.get_loadout_signature(clean)
	if not force and sig == _last_sig and _last_assembly_ok:
		return {"ok": true, "reused": true}

	var mesh_sig := "%s|%s|%s|%d|%s|%s|%s|%s" % [
		clean["body_id"], clean["head_id"], clean["outfit_id"], int(clean["face_preset_idx"]),
		clean["wig_id"], clean["hair_tint"], clean["skin_tint"], clean["weapon_id"]
	]
	var eye_id := String(clean["eye_style"])
	var eye_xf := LOADOUT_STORE.get_eye_transform(clean)

	_active_loadout = clean.duplicate(true)
	_last_sig = sig

	# Fast 60fps path: if only eye transform or eye sticker changed, update Tampo-Print shader without rebuilding GLBs!
	if not force and _last_assembly_ok and mesh_sig == _last_mesh_sig:
		if eye_id == _last_eye_id and eye_id != "none":
			if EYE_PROJECTOR.update_eye_transform_on_assembler(_assembler, eye_xf):
				return {"ok": true, "reused": true, "fast_eye_transform": true}
		EYE_PROJECTOR.apply_to_assembler(_assembler, eye_id, eye_xf)
		_last_eye_id = eye_id
		return {"ok": true, "reused": true, "fast_eye_swap": true}

	var cfg := LOADOUT_STORE.to_assembler_config(clean)
	var res := _assembler.assemble_modular_v2(cfg)
	_last_assembly_ok = bool(res.get("ok", false))
	_last_mesh_sig = mesh_sig
	_last_eye_id = eye_id

	var outfit_id := String(clean.get("outfit_id", "base"))
	var face_idx := int(clean.get("face_preset_idx", 0))
	if _assembler.has_method("set_unified_outfit"):
		_assembler.call("set_unified_outfit", outfit_id)
	if _assembler.has_method("set_face_preset"):
		_assembler.call("set_face_preset", face_idx)

	# Start idle pose first, then ground feet cleanly & compute exact Full-Body + Face-Closeup framing
	_start_preview_idle_animation()
	_ground_and_frame_assembled_avatar()
	_apply_hair_tint(String(clean["hair_tint"]))
	_apply_eye_print_overlay(eye_id, eye_xf)
	_apply_weapon_preview_prop(String(clean["weapon_id"]))

	var bmeta := LOADOUT_STORE.get_body_meta(String(clean["body_id"]))
	var accent: Color = bmeta.get("accent", UIShonenTheme.COL_GOLD) as Color
	if _ring_mat != null:
		_ring_mat.albedo_color = accent
		_ring_mat.emission = accent

	_last_triangle_count = _assembler.get_visible_triangle_count()
	if _status_chip_lbl != null:
		var b_short := String(bmeta.get("short", "통합 캐릭터"))
		var outfit_tag := " · 테크웨어" if outfit_id == "techwear" else ""
		_status_chip_lbl.text = "LIVE 3D · %s%s (%d Tris)" % [b_short, outfit_tag, _last_triangle_count]

	return res


func update_eye_transform_live(eye_transform: Dictionary) -> void:
	if _assembler == null:
		return
	var eye_id := String(_active_loadout.get("eye_style", "eye_male_01_hero"))
	_active_loadout["eye_spacing"] = float(eye_transform.get("spacing", _active_loadout.get("eye_spacing", 0.0)))
	_active_loadout["eye_offset_y"] = float(eye_transform.get("offset_y", _active_loadout.get("eye_offset_y", 0.0)))
	_active_loadout["eye_scale"] = float(eye_transform.get("scale", _active_loadout.get("eye_scale", 1.0)))
	_last_sig = LOADOUT_STORE.get_loadout_signature(_active_loadout)
	if eye_id == "none":
		return
	if not EYE_PROJECTOR.update_eye_transform_on_assembler(_assembler, eye_transform):
		EYE_PROJECTOR.apply_to_assembler(_assembler, eye_id, eye_transform)


func _collect_world_mesh_bounds(root_node: Node) -> Dictionary:
	var min_p := Vector3(INF, INF, INF)
	var max_p := Vector3(-INF, -INF, -INF)
	var found := false
	var stack: Array[Node] = [root_node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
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


func _ground_and_frame_assembled_avatar() -> void:
	if _assembler == null:
		return
	_assembler.position = Vector3.ZERO
	var bounds := _collect_world_mesh_bounds(_assembler)
	var total_h := 1.80
	if bool(bounds.get("found", false)):
		var min_v: Vector3 = bounds["min"]
		var max_v: Vector3 = bounds["max"]
		if is_finite(min_v.y) and is_finite(max_v.y):
			# Place feet cleanly onto top surface of podium deck (y = 0.01)
			var delta_y := 0.01 - min_v.y
			_assembler.position.y += delta_y
			total_h = clampf(max_v.y - min_v.y, 1.15, 3.20)

	# Full-body camera: generous top & bottom headroom (podium ring + hair crown both clearly inside frame)
	var full_center_y := total_h * 0.50
	var tan_full := tan(deg_to_rad(ZOOM_FULL_FOV * 0.5))
	var full_dist := clampf((total_h * 0.62) / maxf(tan_full, 0.1), 2.85, 5.40)
	_full_look_at = Vector3(0.0, full_center_y, 0.0)
	_full_cam_pos = Vector3(0.0, full_center_y + 0.10, full_dist)

	# Face / Neck / Wig closeup camera: tight portrait frame around actual head mesh so eyes & eyelashes read crisply
	var head_center_y := total_h * 0.89
	var head_h := total_h * 0.145
	var sock := _assembler.get_head_wig_socket()
	if is_instance_valid(sock):
		var rigid_mount := sock.get_node_or_null("RigidHeadMount")
		var hb := _collect_world_mesh_bounds(rigid_mount if rigid_mount != null else sock)
		if bool(hb.get("found", false)):
			var hmin: Vector3 = hb["min"]
			var hmax: Vector3 = hb["max"]
			var hy_mid := lerpf(hmin.y, hmax.y, 0.56)
			if is_finite(hy_mid) and hy_mid > total_h * 0.60 and hy_mid < total_h * 1.15:
				head_center_y = hy_mid
				head_h = clampf(hmax.y - hmin.y, 0.18, 0.42)
	var tan_face := tan(deg_to_rad(ZOOM_FACE_FOV * 0.5))
	var face_dist := clampf((head_h * 1.05) / maxf(tan_face, 0.1), 0.72, 1.32)
	_face_look_at = Vector3(0.0, head_center_y, 0.0)
	_face_cam_pos = Vector3(0.0, head_center_y + 0.02, face_dist)
	_apply_camera_transform(_zoom_blend)


func _apply_hair_tint(tint_id: String) -> void:
	if _assembler == null:
		return
	var wig_pivot := _assembler.get_wig_mount_pivot()
	if wig_pivot == null:
		return
	var tmeta := LOADOUT_STORE.get_hair_tint_meta(tint_id)
	var tint_col: Color = tmeta.get("color", Color.WHITE) as Color
	var swatch_col: Color = tmeta.get("swatch", UIShonenTheme.COL_GOLD) as Color
	_apply_tint_recursive(wig_pivot, tint_col, swatch_col)


func _apply_tint_recursive(node: Node, tint_col: Color, ring_col: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.get_surface_override_material(s_idx)
				if mat == null:
					mat = mi.mesh.surface_get_material(s_idx)
				if mat is ShaderMaterial:
					var sm := (mat as ShaderMaterial).duplicate() as ShaderMaterial
					var base_alb: Variant = sm.get_shader_parameter("albedo_color")
					var alb_c: Color = base_alb if base_alb is Color else Color.WHITE
					sm.set_shader_parameter("albedo_color", Color(
						clampf(alb_c.r * tint_col.r, 0.05, 1.45),
						clampf(alb_c.g * tint_col.g, 0.05, 1.45),
						clampf(alb_c.b * tint_col.b, 0.05, 1.45),
						1.0
					))
					sm.set_shader_parameter("hair_highlight_tint", ring_col.lightened(0.28))
					mi.set_surface_override_material(s_idx, sm)
				elif mat is StandardMaterial3D:
					var bm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					bm.albedo_color = Color(
						clampf(bm.albedo_color.r * tint_col.r, 0.05, 1.45),
						clampf(bm.albedo_color.g * tint_col.g, 0.05, 1.45),
						clampf(bm.albedo_color.b * tint_col.b, 0.05, 1.45),
						1.0
					)
					mi.set_surface_override_material(s_idx, bm)
	for child in node.get_children():
		_apply_tint_recursive(child, tint_col, ring_col)


func _apply_eye_print_overlay(eye_style_id: String, eye_xf: Dictionary = {}) -> void:
	if _eye_overlay_root != null:
		for ch in _eye_overlay_root.get_children():
			ch.queue_free()
	if _assembler == null:
		return
	EYE_PROJECTOR.apply_to_assembler(_assembler, eye_style_id, eye_xf)


func _apply_weapon_preview_prop(weapon_id: String) -> void:
	if _weapon_preview_root == null:
		return
	for ch in _weapon_preview_root.get_children():
		ch.queue_free()

	if weapon_id == "bare_fist":
		return

	if weapon_id == "blade_sword":
		# Sleek floating display katana/blade beside the right hip so user sees weapon selection instantly
		var blade_holder := Node3D.new()
		blade_holder.position = Vector3(0.46, 0.96, 0.06)
		blade_holder.rotation_degrees = Vector3(12.0, -18.0, -24.0)
		_weapon_preview_root.add_child(blade_holder)

		var blade := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.032, 0.96, 0.010)
		blade.mesh = bm
		blade.position = Vector3(0.0, 0.34, 0.0)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = Color(0.74, 0.92, 1.0)
		bmat.metallic = 0.85
		bmat.roughness = 0.16
		bmat.emission_enabled = true
		bmat.emission = Color(0.26, 0.80, 1.0)
		bmat.emission_energy_multiplier = 0.55
		blade.material_override = bmat
		blade_holder.add_child(blade)

		var guard := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(0.14, 0.028, 0.045)
		guard.mesh = gm
		guard.position = Vector3(0.0, -0.14, 0.0)
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = UIShonenTheme.COL_GOLD
		gmat.metallic = 0.72
		gmat.roughness = 0.25
		guard.material_override = gmat
		blade_holder.add_child(guard)

		var grip := MeshInstance3D.new()
		var hlm := CylinderMesh.new()
		hlm.top_radius = 0.018
		hlm.bottom_radius = 0.020
		hlm.height = 0.24
		grip.mesh = hlm
		grip.position = Vector3(0.0, -0.27, 0.0)
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.14, 0.10, 0.16)
		grip.material_override = hmat
		blade_holder.add_child(grip)
	elif weapon_id == "boxing_gloves":
		# Pair of stylized crimson fighting gloves showcased cleanly at waist height
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(0.92, 0.18, 0.18)
		gmat.roughness = 0.32
		gmat.emission_enabled = true
		gmat.emission = Color(0.86, 0.18, 0.14)
		gmat.emission_energy_multiplier = 0.24
		var cuff_mat := StandardMaterial3D.new()
		cuff_mat.albedo_color = Color(0.96, 0.94, 0.88)
		cuff_mat.roughness = 0.45

		for side in [-1.0, 1.0]:
			var gp := Node3D.new()
			gp.position = Vector3(side * 0.42, 0.88, 0.16)
			gp.rotation_degrees = Vector3(14.0, side * -18.0, side * 12.0)
			_weapon_preview_root.add_child(gp)

			var glove := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.092
			sm.height = 0.165
			glove.mesh = sm
			glove.material_override = gmat
			gp.add_child(glove)

			var cuff := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.056
			cm.bottom_radius = 0.062
			cm.height = 0.08
			cuff.mesh = cm
			cuff.position = Vector3(0.0, -0.095, 0.0)
			cuff.material_override = cuff_mat
			gp.add_child(cuff)


func _start_preview_idle_animation() -> void:
	if _assembler == null:
		return
	var ap := _assembler.get_animation_player()
	if not is_instance_valid(ap):
		return
	var candidates := [
		"mixamo_core/Fighting_Idle",
		"mixamo_core/Bouncing_Fight_Idle",
		"base/Idle",
		"Idle",
		"action/idle",
	]
	for clip in candidates:
		if ap.has_animation(clip):
			ap.play(clip)
			ap.advance(0.05)
			return
	var anims := ap.get_animation_list()
	for a in anims:
		if String(a).to_lower().contains("idle"):
			ap.play(a)
			ap.advance(0.05)
			return


func _on_preview_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_zoom_mode(true)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_zoom_mode(false)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_target_yaw += mm.relative.x * 0.012
