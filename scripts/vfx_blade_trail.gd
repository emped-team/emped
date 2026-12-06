class_name BladeTrail3D
extends MeshInstance3D

## ZZZ / Guilty Gear Strive Style Real-Time 3D Bone-Tracked Ribbon Trail
## Features:
## - Catmull-Rom curve smoothing with zero-allocation ring buffer
## - Camera-view billboard fallback + axial-collapse & minimum span width guard
## - Hard-stepped 3-band anime cel shader (white-hot core -> archetype primary -> dark ink edge)
## - Direct Skeleton3D limb/weapon bone pair sampling API (`push_limb_bone_sample`)

const SLASH_SHADER := preload("res://shaders/vfx_slash.gdshader")
const TRAIL_TEX_PATH := "res://assets/textures/vfx/slash_ribbon_trail.png"

const MAX_SAMPLES := 28
const SUBDIV_PER_SEG := 5
const TELEPORT_BREAK_DIST_SQ := 9.0
const MAX_MARTIAL_ARC_CHORD_SQ := 1.65 * 1.65
const MAX_WEAPON_ARC_CHORD_SQ := 2.45 * 2.45

static var _trail_tex_checked: bool = false
static var _trail_tex_cache: Texture2D = null

var _imm: ImmediateMesh
var _mat: ShaderMaterial

var _bases: PackedVector3Array
var _tips: PackedVector3Array
var _vels: PackedVector3Array
var _ages: PackedFloat32Array
var _min_widths: PackedFloat32Array
var _head: int = 0
var _count: int = 0

var _emitting: bool = false
var _primary_color: Color = Color(0.25, 0.88, 1.0)
var _edge_color: Color = Color(0.05, 0.03, 0.08)
var _width_scale: float = 1.0
var _max_life: float = 0.14
var _default_min_width: float = 0.18
var _is_martial_limb: bool = true

var _has_prev_tip: bool = false
var _prev_tip_world: Vector3 = Vector3.ZERO
var _last_side_axis: Vector3 = Vector3.UP

var _last_manual_tick_frame: int = -1
var _manual_tick_grace: float = 0.0

func _init() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 4.5
	visible = false

	_bases = PackedVector3Array()
	_bases.resize(MAX_SAMPLES)
	_tips = PackedVector3Array()
	_tips.resize(MAX_SAMPLES)
	_vels = PackedVector3Array()
	_vels.resize(MAX_SAMPLES)
	_ages = PackedFloat32Array()
	_ages.resize(MAX_SAMPLES)
	_min_widths = PackedFloat32Array()
	_min_widths.resize(MAX_SAMPLES)

	_imm = ImmediateMesh.new()
	mesh = _imm

	_mat = ShaderMaterial.new()
	_mat.shader = SLASH_SHADER
	_mat.set_shader_parameter("trail_mode", 1.0)
	_mat.set_shader_parameter("intensity", 1.32)
	_mat.set_shader_parameter("scroll_speed", 7.8)
	_mat.set_shader_parameter("progress", 0.0)
	_mat.set_shader_parameter("cel_sharpness", 1.15)
	_mat.set_shader_parameter("head_flash", 0.45)
	_bind_optional_trail_texture()
	material_override = _mat

func _enter_tree() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY

func _bind_optional_trail_texture() -> void:
	if not _trail_tex_checked:
		_trail_tex_checked = true
		if ResourceLoader.exists(TRAIL_TEX_PATH):
			var res := ResourceLoader.load(TRAIL_TEX_PATH)
			if res is Texture2D:
				_trail_tex_cache = res as Texture2D
		elif FileAccess.file_exists(TRAIL_TEX_PATH):
			var img := Image.load_from_file(TRAIL_TEX_PATH)
			if img != null:
				if not img.has_mipmaps():
					img.generate_mipmaps()
				_trail_tex_cache = ImageTexture.create_from_image(img)
	if _trail_tex_cache != null:
		_mat.set_shader_parameter("vfx_tex", _trail_tex_cache)
		_mat.set_shader_parameter("use_vfx_tex", 1.0)
	else:
		_mat.set_shader_parameter("use_vfx_tex", 0.0)

const ELEMENT_TRAIL_STYLE := {
	"flame": {"pat": 1.0, "sec": Color(0.95, 0.26, 0.05), "core": Color(1.0, 0.96, 0.72), "speed": 9.8, "intensity": 1.38, "width_mul": 1.12},
	"lightning_haki": {"pat": 2.0, "sec": Color(0.92, 0.16, 0.28), "core": Color(1.0, 0.98, 0.78), "speed": 11.5, "intensity": 1.40, "width_mul": 1.10},
	"wind_blade": {"pat": 3.0, "sec": Color(0.14, 0.58, 0.46), "core": Color(0.94, 1.0, 0.98), "speed": 10.6, "intensity": 1.34, "width_mul": 1.14},
	"ice_prism": {"pat": 4.0, "sec": Color(0.42, 0.34, 0.96), "core": Color(0.95, 0.99, 1.0), "speed": 7.6, "intensity": 1.35, "width_mul": 1.06},
	"shadow_cyber": {"pat": 5.0, "sec": Color(0.78, 0.14, 0.52), "core": Color(0.92, 0.98, 1.0), "speed": 9.2, "intensity": 1.36, "width_mul": 1.08},
	"martial_impact": {"pat": 0.0, "sec": Color(0.96, 0.56, 0.18), "core": Color(1.0, 0.99, 0.94), "speed": 7.4, "intensity": 1.34, "width_mul": 1.04},
}

## Starts a new sword/limb ribbon trail with attribute-synced pattern, crisp 3-band cel gradient, and dark ink edge.
func begin_trail(
	primary_color: Color,
	edge_color: Color = Color(0.04, 0.02, 0.07),
	width_scale: float = 1.0,
	max_life: float = 0.22,
	element_id: String = "martial_impact"
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_SLASH_ARCS", VfxQualityFlags.ENABLE_ANIME_SLASH_ARCS):
		clear_trail()
		return
	if _mat == null or _imm == null:
		return
	var style: Dictionary = ELEMENT_TRAIL_STYLE.get(element_id, ELEMENT_TRAIL_STYLE["martial_impact"])
	var w_mul: float = float(style.get("width_mul", 1.0))
	_head = 0
	_count = 0
	_emitting = true
	_has_prev_tip = false
	_prev_tip_world = Vector3.ZERO
	_last_side_axis = Vector3.UP
	_manual_tick_grace = 0.0
	_primary_color = primary_color
	_edge_color = edge_color
	_is_martial_limb = (element_id == "martial_impact")
	var slim_mul := 0.72 if _is_martial_limb else 1.0
	_width_scale = maxf(0.14, width_scale * w_mul * slim_mul)
	_max_life = clampf(max_life, 0.05, 0.14) if _is_martial_limb else maxf(0.05, max_life)

	var pat := float(style.get("pat", 0.0))
	var sec_col: Color = style.get("sec", primary_color.darkened(0.28))
	if element_id == "lightning_haki" and primary_color.b > primary_color.r + 0.15:
		sec_col = Color(0.22, 0.58, 1.0)
	elif element_id == "martial_impact":
		sec_col = primary_color.darkened(0.32)
	var core_ref: Color = style.get("core", Color(1.0, 0.99, 0.95))
	var core_tint := primary_color.lerp(core_ref, 0.72 if pat > 0.5 else 0.80)
	_mat.set_shader_parameter("core_color", core_tint)
	_mat.set_shader_parameter("edge_color", primary_color)
	_mat.set_shader_parameter("secondary_color", sec_col)
	_mat.set_shader_parameter("use_secondary", 1.0 if pat > 0.5 else 0.45)
	_mat.set_shader_parameter("pattern_mode", pat)
	_mat.set_shader_parameter("scroll_speed", float(style.get("speed", 7.4)))
	_mat.set_shader_parameter("ink_color", edge_color)
	_mat.set_shader_parameter("trail_mode", 1.0)
	_mat.set_shader_parameter("progress", 0.0)
	_mat.set_shader_parameter("cel_sharpness", 1.18)
	_mat.set_shader_parameter("head_flash", 0.46)
	_mat.set_shader_parameter("intensity", clampf(float(style.get("intensity", 1.34)), 1.10, 1.42))

	_imm.clear_surfaces()
	visible = false

## Feeds real Skeleton3D bone pair world coordinates (e.g. ForeArm->Hand, Leg->Foot, Hand->WeaponTip)
## with automatic velocity-aware camera billboard expansion so linear thrusts/kicks NEVER collapse to 0px.
func push_limb_bone_sample(
	proximal_joint_world: Vector3,
	distal_tip_world: Vector3,
	swing_vel: Vector3 = Vector3.ZERO,
	min_width: float = 0.24
) -> void:
	if not _emitting or _imm == null or _mat == null:
		return
	if not (proximal_joint_world.is_finite() and distal_tip_world.is_finite()):
		return
	var eff_vel := swing_vel if swing_vel.is_finite() else Vector3.ZERO
	if eff_vel.length_squared() < 0.0004 and _has_prev_tip:
		eff_vel = distal_tip_world - _prev_tip_world
	# Bare-hand / martial limb detection (min_width <= 0.32): enforce snappy <= 0.14s life & ~28% slimmer sleek crescent!
	var is_bare_limb := (min_width <= 0.32)
	if is_bare_limb:
		if not _is_martial_limb:
			_is_martial_limb = true
			_width_scale = maxf(0.14, _width_scale * 0.72)
		_max_life = minf(_max_life, 0.14)
	var safe_min_w := clampf(min_width * (0.72 if is_bare_limb else 1.0), 0.12, 0.24 if is_bare_limb else 0.56)
	_append_sample(proximal_joint_world, distal_tip_world, eff_vel, safe_min_w)

## Appends a world-space (base, tip) sample along the swinging blade or limb with minimum width & view guard.
func push_sample(base_world: Vector3, tip_world: Vector3) -> void:
	if not _emitting or _imm == null or _mat == null:
		return
	if not (base_world.is_finite() and tip_world.is_finite()):
		return
	var est_vel := (tip_world - _prev_tip_world) if _has_prev_tip else Vector3.ZERO
	_append_sample(base_world, tip_world, est_vel, _default_min_width)

func _append_sample(base_world: Vector3, tip_world: Vector3, swing_vel: Vector3, min_w: float) -> void:
	_head = posmod(_head, MAX_SAMPLES)
	_count = clampi(_count, 0, MAX_SAMPLES)

	if _count > 0:
		var last_idx := (_head + _count - 1) % MAX_SAMPLES
		var tip_dist_sq := tip_world.distance_squared_to(_tips[last_idx])
		var base_dist_sq := base_world.distance_squared_to(_bases[last_idx])
		if tip_dist_sq > TELEPORT_BREAK_DIST_SQ or base_dist_sq > TELEPORT_BREAK_DIST_SQ:
			# Guard against teleport/respawn jumps stretching a ribbon across the arena
			_head = 0
			_count = 0
		elif base_dist_sq < 0.00003 and tip_dist_sq < 0.00003:
			# Freeze trail curvature cleanly during hitstop instead of stacking zero-area slices
			_ages[last_idx] = 0.0
			return

	var cam_dir := _get_camera_view_dir(tip_world)
	var resolved_span := _resolve_non_collapsing_span(base_world, tip_world, swing_vel, min_w, cam_dir)
	var safe_base := tip_world - resolved_span

	var write_idx: int
	if _count < MAX_SAMPLES:
		write_idx = (_head + _count) % MAX_SAMPLES
		_count += 1
	else:
		write_idx = _head
		_head = (_head + 1) % MAX_SAMPLES

	_bases[write_idx] = safe_base
	_tips[write_idx] = tip_world
	_vels[write_idx] = swing_vel if swing_vel.length_squared() > 0.00001 else Vector3.ZERO
	_ages[write_idx] = 0.0
	_min_widths[write_idx] = min_w

	# Prune stale pre-swing lunge samples exceeding max arc chord (prevents 2m stiff horizontal planks!)
	var max_chord_sq := MAX_MARTIAL_ARC_CHORD_SQ if _is_martial_limb else MAX_WEAPON_ARC_CHORD_SQ
	while _count > 2 and _tips[_head].distance_squared_to(tip_world) > max_chord_sq:
		_head = (_head + 1) % MAX_SAMPLES
		_count -= 1

	_has_prev_tip = true
	_prev_tip_world = tip_world

	if _count >= 2:
		_rebuild_mesh()

func _get_camera_view_dir(world_pt: Vector3) -> Vector3:
	if is_inside_tree() and get_viewport() != null:
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var to_pt := world_pt - cam.global_position
			if to_pt.length_squared() > 0.001:
				return to_pt.normalized()
			var fwd := -cam.global_transform.basis.z
			if fwd.length_squared() > 0.001:
				return fwd.normalized()
	return Vector3(0.0, -0.32, -0.947).normalized()

func _resolve_non_collapsing_span(
	raw_base: Vector3,
	raw_tip: Vector3,
	swing_vel: Vector3,
	min_w: float,
	cam_dir: Vector3
) -> Vector3:
	var raw_span := raw_tip - raw_base
	var raw_len := raw_span.length()
	var target_len := maxf(raw_len, min_w)

	var vel_sq := swing_vel.length_squared()
	if vel_sq < 0.00005:
		if raw_len > 0.005:
			var fallback_dir := raw_span / raw_len
			_last_side_axis = fallback_dir
			return fallback_dir * target_len
		return _last_side_axis * target_len

	var vel_dir := swing_vel / sqrt(vel_sq)

	# Billboard side axis strictly perpendicular to (velocity x camera_forward)
	var bb_axis := vel_dir.cross(cam_dir)
	if bb_axis.length_squared() < 0.0004:
		bb_axis = vel_dir.cross(Vector3.UP)
	if bb_axis.length_squared() < 0.0004:
		bb_axis = vel_dir.cross(Vector3.RIGHT)
	bb_axis = bb_axis.normalized()

	# Keep sign continuous with bone span / previous side axis so the ribbon never bow-ties
	if raw_len > 0.02 and bb_axis.dot(raw_span) < 0.0:
		bb_axis = -bb_axis
	elif raw_len <= 0.02 and bb_axis.dot(_last_side_axis) < 0.0:
		bb_axis = -bb_axis

	if raw_len <= 0.01:
		_last_side_axis = bb_axis
		return bb_axis * target_len

	var span_dir := raw_span / raw_len
	# 1) Axial collapse guard: fist punch or straight kick moves along bone axis -> expand via bb_axis!
	var axial_align := absf(span_dir.dot(vel_dir))
	var axial_blend := smoothstep(0.48, 0.86, axial_align)

	# 2) Camera edge-on collapse guard: if ribbon plane is edge-on to camera -> tilt toward bb_axis!
	var edge_blend := 0.0
	var ribbon_n := span_dir.cross(vel_dir)
	if ribbon_n.length_squared() > 0.0001:
		var view_dot := absf(ribbon_n.normalized().dot(cam_dir))
		edge_blend = 1.0 - smoothstep(0.10, 0.38, view_dot)
	else:
		edge_blend = 1.0

	var blend_w := clampf(maxf(axial_blend, edge_blend * 0.88), 0.0, 1.0)
	var final_dir := span_dir.lerp(bb_axis, blend_w)
	if final_dir.length_squared() < 0.0004:
		final_dir = bb_axis
	else:
		final_dir = final_dir.normalized()

	_last_side_axis = final_dir
	return final_dir * target_len

## Stops emitting new samples while letting existing segments taper and fade out naturally.
func end_trail() -> void:
	_emitting = false
	_has_prev_tip = false

## Immediately clears all trail geometry and stops emission.
func clear_trail() -> void:
	_emitting = false
	_has_prev_tip = false
	_head = 0
	_count = 0
	if _imm != null:
		_imm.clear_surfaces()
	visible = false

## Advances sample lifetimes, prunes expired segments, and rebuilds the smoothed ribbon mesh.
func tick(dt: float) -> void:
	if not is_finite(dt) or dt < 0.0:
		return
	_last_manual_tick_frame = int(Engine.get_process_frames())
	_manual_tick_grace = 0.08
	_step_trail(dt)

## Returns true while emitting or while any trail geometry remains alive.
func is_active() -> bool:
	return _emitting or _count > 0

func _process(delta: float) -> void:
	if not is_active():
		return
	var cur_frame := int(Engine.get_process_frames())
	if _manual_tick_grace > 0.0:
		if cur_frame == _last_manual_tick_frame:
			return
		_manual_tick_grace = maxf(0.0, _manual_tick_grace - delta)
		return
	_step_trail(delta)

func _step_trail(dt: float) -> void:
	if _imm == null or _mat == null:
		return
	_head = posmod(_head, MAX_SAMPLES)
	_count = clampi(_count, 0, MAX_SAMPLES)
	if _count <= 0:
		visible = false
		return

	if is_finite(dt) and dt > 0.0:
		for i in _count:
			var idx := (_head + i) % MAX_SAMPLES
			_ages[idx] += dt

		while _count > 0 and _ages[_head] >= _max_life:
			_head = (_head + 1) % MAX_SAMPLES
			_count -= 1

	if _count < 2:
		_imm.clear_surfaces()
		visible = false
		return

	if not _emitting:
		var newest_idx := (_head + _count - 1) % MAX_SAMPLES
		var fade_frac := clampf(_ages[newest_idx] / maxf(_max_life, 0.001), 0.0, 1.0)
		_mat.set_shader_parameter("progress", fade_frac * 0.88)
	else:
		_mat.set_shader_parameter("progress", 0.0)

	_rebuild_mesh()

func _ring_idx(offset: int) -> int:
	if _count <= 0:
		return 0
	return (posmod(_head, MAX_SAMPLES) + clampi(offset, 0, _count - 1)) % MAX_SAMPLES

static func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

func _rebuild_mesh() -> void:
	if _imm == null or _mat == null:
		return
	_imm.clear_surfaces()
	_count = clampi(_count, 0, MAX_SAMPLES)
	if _count < 2:
		visible = false
		return

	if is_inside_tree():
		global_transform = Transform3D.IDENTITY

	_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat)
	var seg_count := _count - 1
	var inv_segs := 1.0 / float(maxi(seg_count, 1))
	var safe_max_life := maxf(_max_life, 0.001)
	var emitted_verts := 0
	var newest_tip := _tips[_ring_idx(_count - 1)]
	var cam_dir := _get_camera_view_dir(newest_tip)
	var running_side := _last_side_axis

	for i in seg_count:
		var i1 := _ring_idx(i)
		var i2 := _ring_idx(i + 1)
		var b1 := _bases[i1]
		var b2 := _bases[i2]
		var t1 := _tips[i1]
		var t2 := _tips[i2]
		if not (b1.is_finite() and b2.is_finite() and t1.is_finite() and t2.is_finite()):
			continue
		var a1 := _ages[i1]
		var a2 := _ages[i2]
		var mw1 := maxf(_min_widths[i1], 0.14)
		var mw2 := maxf(_min_widths[i2], 0.14)

		var b0 := (b1 * 2.0 - b2) if i == 0 else _bases[_ring_idx(i - 1)]
		var t0 := (t1 * 2.0 - t2) if i == 0 else _tips[_ring_idx(i - 1)]
		var b3 := (b2 * 2.0 - b1) if i == seg_count - 1 else _bases[_ring_idx(i + 2)]
		var t3 := (t2 * 2.0 - t1) if i == seg_count - 1 else _tips[_ring_idx(i + 2)]
		if not (b0.is_finite() and t0.is_finite() and b3.is_finite() and t3.is_finite()):
			b0 = b1
			t0 = t1
			b3 = b2
			t3 = t2

		var chord_vel := t2 - t1
		var large_jump := t1.distance_squared_to(t2) > 4.0 or b1.distance_squared_to(b2) > 4.0
		var end_step := SUBDIV_PER_SEG if i == seg_count - 1 else SUBDIV_PER_SEG - 1

		for s in range(0, end_step + 1):
			var sub_t := float(s) / float(SUBDIV_PER_SEG)
			var u := clampf((float(i) + sub_t) * inv_segs, 0.0, 1.0)

			var b_pt: Vector3
			var t_pt: Vector3
			if large_jump:
				b_pt = b1.lerp(b2, sub_t)
				t_pt = t1.lerp(t2, sub_t)
			else:
				b_pt = _catmull_rom(b0, b1, b2, b3, sub_t)
				t_pt = _catmull_rom(t0, t1, t2, t3, sub_t)

			var age_here := lerpf(a1, a2, sub_t)
			var life_ratio := clampf(age_here / safe_max_life, 0.0, 1.0)
			# Razor-sleek ZZZ/Guilty Gear crescent: sharp tail taper cleanly to 0.0 at oldest vertex!
			var u_taper := pow(u, 1.45) * (1.0 - smoothstep(0.95, 1.0, u) * 0.18)
			var life_taper := 1.0 - pow(life_ratio, 1.85) * 0.68
			var eff_width := clampf(u_taper * life_taper, 0.0, 1.0) * _width_scale
			var slice_min_w := lerpf(mw1, mw2, sub_t) * u_taper

			var span := t_pt - b_pt
			var span_len := span.length()
			var seg_vel := chord_vel
			if seg_vel.length_squared() < 0.00005:
				seg_vel = _vels[i1].lerp(_vels[i2], sub_t)

			# Per-slice camera-view billboard guard so even rotating cameras never see a 0px knife edge
			if seg_vel.length_squared() >= 0.00005:
				var vdir := seg_vel.normalized()
				var bb_side := vdir.cross(cam_dir)
				if bb_side.length_squared() < 0.0004:
					bb_side = vdir.cross(Vector3.UP)
				if bb_side.length_squared() > 0.0004:
					bb_side = bb_side.normalized()
					if span_len > 0.01 and bb_side.dot(span) < 0.0:
						bb_side = -bb_side
					elif span_len <= 0.01 and bb_side.dot(running_side) < 0.0:
						bb_side = -bb_side

					if span_len < 0.01:
						span = bb_side * slice_min_w
						span_len = slice_min_w
					else:
						var sdir := span / span_len
						var rn := sdir.cross(vdir)
						var view_face := absf(rn.normalized().dot(cam_dir)) if rn.length_squared() > 0.0001 else 0.0
						var axial_c := smoothstep(0.55, 0.88, absf(sdir.dot(vdir)))
						var edge_c := 1.0 - smoothstep(0.10, 0.34, view_face)
						var rescue := clampf(maxf(axial_c, edge_c * 0.85), 0.0, 1.0)
						if rescue > 0.01:
							var blended := sdir.lerp(bb_side, rescue)
							if blended.length_squared() > 0.0004:
								span = blended.normalized() * maxf(span_len, slice_min_w)
								span_len = span.length()

			if span_len < slice_min_w:
				if span_len > 0.001:
					span = (span / span_len) * slice_min_w
				else:
					span = running_side * slice_min_w
			if span.length_squared() > 0.0001:
				running_side = span.normalized()

			var final_tip := t_pt
			var final_base := t_pt - span * eff_width
			if not (final_base.is_finite() and final_tip.is_finite()):
				continue

			_imm.surface_set_uv(Vector2(u, 0.0))
			_imm.surface_add_vertex(final_base)
			_imm.surface_set_uv(Vector2(u, 1.0))
			_imm.surface_add_vertex(final_tip)
			emitted_verts += 2

	_imm.surface_end()
	if emitted_verts < 4:
		_imm.clear_surfaces()
		visible = false
	else:
		visible = true
