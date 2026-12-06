class_name CameraRig
extends Node3D

const IMPACT_SHADER := preload("res://shaders/vfx_impact_frame.gdshader")
const DYNAMIC_TRACKING_SETTING_KEY := "herocraft/camera_dynamic_tracking"
const SETTINGS_PATH := "user://emped_camera_settings.json"
const SETTINGS_PATH_HEADLESS := "user://emped_camera_settings_headless.json"

const CLASSIC_FOV := 52.0
const TELEPHOTO_FOV := 40.0
const CLASSIC_OFFSET := Vector3(0.0, 9.6, 13.0)
const TELEPHOTO_OFFSET := Vector3(0.0, 11.35, 15.65)

const DASH_SPEED_THRESHOLD := 6.8
const DASH_SPEED_SPAN := 5.5
const DASH_FOV_MAX_BONUS := 3.8
const DASH_SPRING_LAG_MAX := 0.48
const VELOCITY_LEAD_MAX := 1.35
const TRACK_LATERAL_MAX := 0.85
const TRACK_YAW_MAX_DEG := 4.0
const TRACK_ROLL_MAX_DEG := 1.1
const TRACKING_STOP_SPEED := 0.6

@export var follow_speed: float = 10.5
@export var base_offset: Vector3 = TELEPHOTO_OFFSET
@export var pitch_degrees: float = -35.5
@export var base_fov: float = TELEPHOTO_FOV

var targets: Array[Node3D] = []
var target_a: Node3D
var target_b: Node3D
var camera: Camera3D
var boss_scale_hint: float = 1.0
var _boss_hint_smooth: float = 1.0
var _facing_look_smooth: Vector3 = Vector3.ZERO

# Dynamic telephoto + movement tracking states
var _active_base_fov: float = TELEPHOTO_FOV
var _active_base_offset: Vector3 = TELEPHOTO_OFFSET
var _vel_smooth: Vector3 = Vector3.ZERO
var _velocity_lead_smooth: Vector3 = Vector3.ZERO
var _last_applied_move_lead: Vector3 = Vector3.ZERO
var _speed_fov_current: float = 0.0
var _chase_lag_offset: Vector3 = Vector3.ZERO
var _chase_lag_vel: Vector3 = Vector3.ZERO
var _track_lateral_offset: float = 0.0
var _track_yaw_deg: float = 0.0
var _track_roll_deg: float = 0.0
var _last_engage_alpha: float = 0.0
var _last_focus: Vector3 = Vector3.ZERO

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _fov_punch: float = 0.0
var _fov_kick_target: float = 0.0
var _fov_kick_current: float = 0.0
var _fov_kick_timer: float = 0.0
var _fov_kick_dur: float = 0.0
var _slowmo_timer: float = 0.0

var _punch_offset: Vector3 = Vector3.ZERO
var _punch_vel: Vector3 = Vector3.ZERO
var _punch_roll: float = 0.0
var _punch_roll_vel: float = 0.0

var _dramatic_target: Vector3 = Vector3.ZERO
var _dramatic_weight: float = 0.0
var _dramatic_timer: float = 0.0
var _dramatic_total_dur: float = 0.0

var _impact_layer: CanvasLayer = null
var _impact_rect: ColorRect = null
var _impact_mat: ShaderMaterial = null
var _impact_frames_left: int = 0
var _impact_timer: float = 0.0
var _impact_total_dur: float = 0.0
var _speedline_timer: float = 0.0
var _speedline_total_dur: float = 0.0
var _impact_accent: Color = Color.WHITE

static func _get_settings_path() -> String:
	return SETTINGS_PATH_HEADLESS if DisplayServer.get_name() == "headless" else SETTINGS_PATH

static func load_dynamic_tracking_setting() -> bool:
	var path := _get_settings_path()
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary and (parsed as Dictionary).has("dynamic_tracking"):
				var val := bool((parsed as Dictionary)["dynamic_tracking"])
				ProjectSettings.set_setting(DYNAMIC_TRACKING_SETTING_KEY, val)
				return val
	ProjectSettings.set_setting(DYNAMIC_TRACKING_SETTING_KEY, true)
	return true

static func save_dynamic_tracking_setting(enabled: bool) -> void:
	var path := _get_settings_path()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"dynamic_tracking": enabled}))
		f.close()

static func set_dynamic_tracking_enabled(enabled: bool, save_now: bool = true) -> void:
	ProjectSettings.set_setting(DYNAMIC_TRACKING_SETTING_KEY, enabled)
	if save_now:
		save_dynamic_tracking_setting(enabled)

static func is_dynamic_tracking_enabled() -> bool:
	return bool(ProjectSettings.get_setting(DYNAMIC_TRACKING_SETTING_KEY, true))

func reset_tracking_state() -> void:
	var dyn_enabled := is_dynamic_tracking_enabled()
	_active_base_fov = base_fov if dyn_enabled else CLASSIC_FOV
	_active_base_offset = base_offset if dyn_enabled else CLASSIC_OFFSET
	_vel_smooth = Vector3.ZERO
	_velocity_lead_smooth = Vector3.ZERO
	_last_applied_move_lead = Vector3.ZERO
	_speed_fov_current = 0.0
	_chase_lag_offset = Vector3.ZERO
	_chase_lag_vel = Vector3.ZERO
	_track_lateral_offset = 0.0
	_track_yaw_deg = 0.0
	_track_roll_deg = 0.0
	_last_engage_alpha = 0.0
	_last_focus = Vector3.ZERO
	if camera != null:
		camera.fov = _active_base_fov
		camera.position = Vector3.ZERO
		camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)

func get_tracking_snapshot() -> Dictionary:
	return {
		"dynamic_tracking": is_dynamic_tracking_enabled(),
		"fov": camera.fov if camera != null else _active_base_fov,
		"active_base_fov": _active_base_fov,
		"active_base_offset": _active_base_offset,
		"speed_fov": _speed_fov_current,
		"vel_smooth": _vel_smooth,
		"velocity_lead": _velocity_lead_smooth,
		"move_lead": _last_applied_move_lead,
		"chase_lag": _chase_lag_offset,
		"lateral_offset": _track_lateral_offset,
		"yaw_deg": camera.rotation_degrees.y if camera != null else _track_yaw_deg,
		"roll_deg": camera.rotation_degrees.z if camera != null else _track_roll_deg,
		"track_yaw_deg": _track_yaw_deg,
		"track_roll_deg": _track_roll_deg,
		"engage_alpha": _last_engage_alpha,
		"focus": _last_focus,
	}

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var dyn_enabled := load_dynamic_tracking_setting()
	_active_base_fov = base_fov if dyn_enabled else CLASSIC_FOV
	_active_base_offset = base_offset if dyn_enabled else CLASSIC_OFFSET
	camera = get_node_or_null("Camera3D")
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = _active_base_fov
	camera.current = true
	camera.rotation_degrees = Vector3(pitch_degrees, 0.0, 0.0)
	position = _active_base_offset
	_setup_impact_overlay()

func _setup_impact_overlay() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_impact_layer = CanvasLayer.new()
	_impact_layer.name = "ImpactFrameLayer"
	_impact_layer.layer = 90
	add_child(_impact_layer)

	_impact_rect = ColorRect.new()
	_impact_rect.name = "ImpactFrameRect"
	_impact_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_impact_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_impact_rect.visible = false

	_impact_mat = ShaderMaterial.new()
	_impact_mat.shader = IMPACT_SHADER
	_impact_mat.set_shader_parameter("flash_alpha", 0.0)
	_impact_mat.set_shader_parameter("impact_mode", 0)
	_impact_mat.set_shader_parameter("speedline_alpha", 0.0)
	_impact_mat.set_shader_parameter("accent_color", Color.WHITE)
	_impact_mat.set_shader_parameter("focus_uv", Vector2(0.5, 0.5))
	VfxHelper._bind_optional_vfx_tex(_impact_mat, PackedStringArray([
		"res://assets/textures/vfx/manga_speedlines.png",
		"res://assets/textures/vfx/impact_speedlines.png",
	]))
	_impact_rect.material = _impact_mat
	_impact_layer.add_child(_impact_rect)

func set_targets(a: Node3D, b: Node3D) -> void:
	target_a = a
	target_b = b
	targets.clear()
	if is_instance_valid(a):
		targets.append(a)
	if is_instance_valid(b):
		targets.append(b)

func set_fighters(fighter_list: Array) -> void:
	targets.clear()
	for f in fighter_list:
		if is_instance_valid(f) and f is Node3D:
			targets.append(f)
	target_a = targets[0] if targets.size() > 0 else null
	target_b = targets[1] if targets.size() > 1 else null

func set_boss_scale_hint(scale_hint: float) -> void:
	boss_scale_hint = clampf(scale_hint, 1.0, 3.0)

func add_shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)

func add_fov_punch(degrees: float) -> void:
	_fov_punch = maxf(_fov_punch, degrees)

## Applies a directional knock-punch camera impulse along hit_dir with elastic spring recovery.
func punch_impact(hit_dir: Vector3, intensity: float = 1.0) -> void:
	var dir := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.RIGHT
	var power := clampf(intensity, 0.1, 3.0)
	var kick := Vector3(dir.x, dir.y * 0.45, dir.z * 0.72) * (power * 0.44)
	_punch_offset += kick * 0.52
	_punch_vel += kick * 14.5
	_punch_roll += -dir.x * power * 1.45
	_punch_roll_vel += -dir.x * power * 28.0
	add_shake(clampf(power * 0.14, 0.0, 0.36))

## Temporarily kicks camera FOV by delta_fov (negative zooms in on impact, positive widens on dash) and eases back.
func kick_fov(delta_fov: float, duration: float = 0.16) -> void:
	_fov_kick_target = clampf(delta_fov, -18.0, 18.0)
	_fov_kick_dur = maxf(0.04, duration)
	_fov_kick_timer = _fov_kick_dur

## Smoothly biases the camera focus toward target_pos for a dramatic anime beat before releasing.
func set_dramatic_focus(target_pos: Vector3, weight: float = 0.35, duration: float = 0.30) -> void:
	_dramatic_target = _clamped_focus(target_pos)
	_dramatic_weight = clampf(weight, 0.0, 0.92)
	_dramatic_total_dur = maxf(0.04, duration)
	_dramatic_timer = _dramatic_total_dur

func trigger_slowmo(scale_val: float = 0.25, real_duration: float = 0.16) -> void:
	if DisplayServer.get_name() == "headless":
		return
	Engine.time_scale = clampf(scale_val, 0.1, 1.0)
	_slowmo_timer = maxf(_slowmo_timer, real_duration)

## Triggers a coordinated anime boss beat (focus pull + FOV kick + slowmo + shake).
func trigger_boss_dramatic_beat(
	focus_pos: Vector3,
	slow_scale: float = 0.26,
	slow_dur: float = 0.16,
	fov_delta: float = -4.5,
	focus_weight: float = 0.42,
	focus_dur: float = 0.42,
	shake: float = 0.65
) -> void:
	add_shake(shake)
	kick_fov(fov_delta, maxf(0.12, focus_dur * 0.85))
	set_dramatic_focus(focus_pos, focus_weight, focus_dur)
	if slow_dur > 0.0 and slow_scale < 0.99:
		trigger_slowmo(slow_scale, slow_dur)

## Triggers a clean fighting-game Ultimate startup super-flash beat (brief zoom-in + focus pull + 0.16s dramatic freeze, ZERO muddy full-screen B&W speedlines).
func trigger_ultimate_startup(focus_pos: Vector3, _accent: Color = Color(1.0, 0.78, 0.20)) -> void:
	add_shake(0.32)
	kick_fov(-6.2, 0.28)
	set_dramatic_focus(focus_pos, 0.55, 0.34)
	trigger_slowmo(0.22, 0.16)

func trigger_impact_frame(frames: int = 1, accent: Color = Color.WHITE, _speedline_dur: float = 0.0) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_IMPACT_FRAME_AND_SPEEDLINES", VfxQualityFlags.ENABLE_IMPACT_FRAME_AND_SPEEDLINES):
		return
	if DisplayServer.get_name() == "headless":
		return
	# Clean camera punch-in & subtle trauma shake ONLY — ZERO monochrome radial speedline overlay!
	var intensity := clampf(float(maxi(frames, 1)), 1.0, 2.0)
	_impact_accent = accent
	add_shake(0.18 * intensity)
	kick_fov(-2.4 * intensity, 0.14)
	_impact_frames_left = 0
	_impact_timer = 0.0
	_impact_total_dur = 0.0
	_speedline_timer = 0.0
	_speedline_total_dur = 0.0
	_apply_impact_uniforms()

func _apply_impact_uniforms() -> void:
	if _impact_mat == null or _impact_rect == null:
		return
	# Strictly zero monochrome radial speedlines & B&W ink overlay so characters stay 100% readable!
	_impact_mat.set_shader_parameter("flash_alpha", 0.0)
	_impact_mat.set_shader_parameter("impact_mode", 0)
	_impact_mat.set_shader_parameter("speedline_alpha", 0.0)
	_impact_rect.visible = false

func _process(delta: float) -> void:
	var real_dt := delta / maxf(Engine.time_scale, 0.05)
	if _slowmo_timer > 0.0:
		_slowmo_timer -= real_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 1.0

	if _impact_mat != null and _impact_rect != null:
		if _impact_timer > 0.0 or _impact_frames_left > 0:
			_impact_timer = maxf(0.0, _impact_timer - real_dt)
			if _impact_frames_left > 0:
				_impact_frames_left -= 1
			if _impact_timer <= 0.0 and _impact_frames_left <= 0:
				_impact_total_dur = 0.0
		if _speedline_timer > 0.0:
			_speedline_timer = maxf(0.0, _speedline_timer - real_dt)
			if _speedline_timer <= 0.0:
				_speedline_total_dur = 0.0
		if _impact_timer > 0.0 or _impact_frames_left > 0 or _speedline_timer > 0.0 or _impact_rect.visible:
			_apply_impact_uniforms()

	var dynamic_tracking := is_dynamic_tracking_enabled()
	var target_base_fov := base_fov if dynamic_tracking else CLASSIC_FOV
	var target_base_offset := base_offset if dynamic_tracking else CLASSIC_OFFSET
	var mode_lerp := clampf(real_dt * 8.5, 0.0, 1.0)
	_active_base_fov = lerpf(_active_base_fov, target_base_fov, mode_lerp)
	_active_base_offset = _active_base_offset.lerp(target_base_offset, mode_lerp)

	_boss_hint_smooth = lerpf(_boss_hint_smooth, boss_scale_hint, clampf(real_dt * 4.5, 0.0, 1.0))
	var boss_zoom_extra := clampf((_boss_hint_smooth - 1.0) * 1.6, 0.0, 2.8)
	var boss_y_lift := clampf((_boss_hint_smooth - 1.0) * 0.45, 0.0, 0.85)
	var boss_fov_bonus := clampf((_boss_hint_smooth - 1.0) * 2.1, 0.0, 3.8)

	var primary := _resolve_primary_player()
	var focus := Vector3.ZERO
	var duel_dist := 0.0
	var engage_alpha := 0.0
	var zoom_extra := 0.0
	var raw_vel := Vector3.ZERO
	_last_applied_move_lead = Vector3.ZERO

	if is_instance_valid(primary):
		var p_raw := _clamped_focus(_get_node_pos(primary))
		var player_anchor := Vector3(p_raw.x, maxf(p_raw.y, 0.0) * 0.72 + 1.05, p_raw.z)

		var rv: Variant = primary.get("velocity")
		if rv is Vector3 and (rv as Vector3).is_finite():
			raw_vel = Vector3((rv as Vector3).x, 0.0, (rv as Vector3).z)
		var vel_rate := 10.5 if raw_vel.length_squared() > 0.01 else 12.0
		_vel_smooth = _vel_smooth.lerp(raw_vel, clampf(real_dt * vel_rate, 0.0, 1.0))
		if _vel_smooth.length_squared() < 0.0001 and raw_vel.length_squared() < 0.0001:
			_vel_smooth = Vector3.ZERO

		var raw_face: Variant = primary.get("facing_dir")
		var target_face := Vector3.ZERO
		if raw_face is Vector3 and (raw_face as Vector3).is_finite():
			var fv := Vector3((raw_face as Vector3).x, 0.0, (raw_face as Vector3).z)
			if fv.length_squared() > 0.0001:
				target_face = fv.normalized()
		if _facing_look_smooth.length_squared() < 0.0001 and target_face.length_squared() > 0.0001:
			_facing_look_smooth = target_face
		elif target_face.length_squared() > 0.0001:
			_facing_look_smooth = _facing_look_smooth.lerp(target_face, clampf(real_dt * 6.5, 0.0, 1.0))
		else:
			_facing_look_smooth = _facing_look_smooth.lerp(Vector3.ZERO, clampf(real_dt * 6.5, 0.0, 1.0))

		var enemy_info := _find_focus_enemy(primary, p_raw)
		var enemy: Node3D = enemy_info.get("node", null)
		var enemy_dist: float = float(enemy_info.get("dist", 0.0))
		var is_z_locked: bool = bool(enemy_info.get("locked", false))

		var enemy_lead := Vector3.ZERO
		var e_raw := Vector3.ZERO
		var has_enemy := is_instance_valid(enemy)
		if has_enemy:
			e_raw = _clamped_focus(_get_node_pos(enemy))
			var lead_vec := Vector3(e_raw.x - p_raw.x, (e_raw.y - p_raw.y) * 0.35, e_raw.z - p_raw.z)
			if is_z_locked and enemy_dist <= 16.0:
				engage_alpha = 1.0
			elif enemy_dist <= 14.0:
				engage_alpha = 1.0
			elif enemy_dist < 16.0:
				engage_alpha = 1.0 - (enemy_dist - 14.0) * 0.5
			else:
				engage_alpha = 0.0

			var lead_weight := 0.22 if (is_z_locked or enemy_dist <= 9.0) else 0.15
			var max_lead := 2.8 if is_z_locked else 2.4
			var lead_xz := Vector2(lead_vec.x, lead_vec.z) * lead_weight
			if lead_xz.length() > max_lead:
				lead_xz = lead_xz.normalized() * max_lead
			var lead_y := clampf(lead_vec.y * lead_weight, -1.2, 1.8)
			enemy_lead = Vector3(lead_xz.x, lead_y, lead_xz.y)
			duel_dist = minf(enemy_dist, 14.0)

		zoom_extra = clampf((duel_dist - 5.5) * 0.24, 0.0, 4.2) * engage_alpha

		# Smooth horizontal velocity look-ahead (clamped <= 1.35m)
		var speed_xz_now := Vector2(_vel_smooth.x, _vel_smooth.z).length()
		var target_vel_lead := Vector3.ZERO
		if dynamic_tracking and speed_xz_now > 0.35:
			target_vel_lead = _vel_smooth * 0.145
			var vl_len := target_vel_lead.length()
			if vl_len > VELOCITY_LEAD_MAX:
				target_vel_lead = (target_vel_lead / vl_len) * VELOCITY_LEAD_MAX
		var lead_lerp := clampf(real_dt * (7.5 if target_vel_lead.length_squared() > 0.001 else 8.8), 0.0, 1.0)
		_velocity_lead_smooth = _velocity_lead_smooth.lerp(target_vel_lead, lead_lerp)
		if _velocity_lead_smooth.length_squared() < 0.0001 and target_vel_lead.length_squared() < 0.0001:
			_velocity_lead_smooth = Vector3.ZERO

		if dynamic_tracking:
			var idle_lead := _facing_look_smooth * 0.55
			var move_lead := _velocity_lead_smooth * (0.62 if engage_alpha > 0.5 else 1.0)
			_last_applied_move_lead = move_lead
			var tactical_lead := idle_lead.lerp(enemy_lead, engage_alpha) + move_lead
			if engage_alpha <= 0.5:
				var comb_xz := Vector2(tactical_lead.x, tactical_lead.z)
				if comb_xz.length() > 1.75:
					comb_xz = comb_xz.normalized() * 1.75
					tactical_lead.x = comb_xz.x
					tactical_lead.z = comb_xz.y
			focus = player_anchor + tactical_lead
			if has_enemy and engage_alpha > 0.5:
				focus = _clamp_safe_engagement_focus(
					focus, p_raw, e_raw, engage_alpha, zoom_extra, boss_zoom_extra, boss_fov_bonus
				)
			focus = _clamped_focus(focus)
		else:
			var idle_lead := _facing_look_smooth * 0.65
			var tactical_lead := idle_lead.lerp(enemy_lead, engage_alpha)
			focus = _clamped_focus(player_anchor + tactical_lead)
	else:
		_vel_smooth = _vel_smooth.lerp(Vector3.ZERO, clampf(real_dt * 12.0, 0.0, 1.0))
		_velocity_lead_smooth = _velocity_lead_smooth.lerp(Vector3.ZERO, clampf(real_dt * 8.8, 0.0, 1.0))

	_last_engage_alpha = engage_alpha

	var dramatic_pull := 0.0
	if _dramatic_timer > 0.0:
		_dramatic_timer = maxf(0.0, _dramatic_timer - real_dt)
		var d_frac := clampf(_dramatic_timer / maxf(_dramatic_total_dur, 0.001), 0.0, 1.0)
		var eff_w := _dramatic_weight * minf(1.0, d_frac / 0.35)
		focus = focus.lerp(_dramatic_target, eff_w)
		dramatic_pull = eff_w

	focus.y += boss_y_lift
	_last_focus = focus

	# Dash / high-speed dynamic FOV (+3.8 deg) + chase spring lag (-vel_dir * 0.48 * speed_alpha)
	var speed_xz := Vector2(_vel_smooth.x, _vel_smooth.z).length()
	var raw_speed_xz := Vector2(raw_vel.x, raw_vel.z).length()
	var impact_zoom_active := (_fov_punch > 0.6) or (_fov_kick_timer > 0.0 and _fov_kick_target < -0.5)
	var impact_keep := 0.0 if impact_zoom_active else 1.0

	var speed_alpha := 0.0
	var target_speed_fov := 0.0
	var target_chase_lag := Vector3.ZERO
	if dynamic_tracking:
		speed_alpha = clampf((speed_xz - DASH_SPEED_THRESHOLD) / DASH_SPEED_SPAN, 0.0, 1.0)
		if is_instance_valid(primary) and primary is FighterBase and raw_speed_xz >= 5.2:
			var f_state := (primary as FighterBase).state
			if f_state == FighterBase.State.DASH or f_state == FighterBase.State.CHASE_DASH:
				speed_alpha = maxf(speed_alpha, clampf((raw_speed_xz - 5.0) / 3.5, 0.0, 0.55))
		target_speed_fov = DASH_FOV_MAX_BONUS * speed_alpha * impact_keep
		if speed_alpha > 0.001 and speed_xz > 0.001 and impact_keep > 0.001:
			var vel_dir := Vector3(_vel_smooth.x, 0.0, _vel_smooth.z) / speed_xz
			target_chase_lag = -vel_dir * (DASH_SPRING_LAG_MAX * speed_alpha * impact_keep)

	var sfov_rate := 28.0 if impact_zoom_active else (9.0 if target_speed_fov > _speed_fov_current else 13.0)
	_speed_fov_current = lerpf(_speed_fov_current, target_speed_fov, clampf(real_dt * sfov_rate, 0.0, 1.0))
	if absf(_speed_fov_current) < 0.002 and target_speed_fov < 0.001:
		_speed_fov_current = 0.0

	if (target_chase_lag - _chase_lag_offset).length_squared() > 0.00001 or _chase_lag_vel.length_squared() > 0.0001:
		var lag_dt := minf(real_dt, 0.033)
		var lag_accel := (target_chase_lag - _chase_lag_offset) * 125.0 - _chase_lag_vel * 20.5
		_chase_lag_vel += lag_accel * lag_dt
		_chase_lag_offset += _chase_lag_vel * lag_dt
		if _chase_lag_offset.length() > DASH_SPRING_LAG_MAX * 1.25:
			_chase_lag_offset = _chase_lag_offset.normalized() * (DASH_SPRING_LAG_MAX * 1.25)
	else:
		_chase_lag_offset = target_chase_lag
		_chase_lag_vel = Vector3.ZERO

	# Directional lateral offset + restrained yaw swing (+/-4.0 deg) & banking roll (+/-1.1 deg)
	var target_lat_offset := 0.0
	var target_yaw_deg := 0.0
	var target_roll_deg := 0.0
	var is_actively_moving := dynamic_tracking and speed_xz >= TRACKING_STOP_SPEED and raw_speed_xz >= TRACKING_STOP_SPEED
	if is_actively_moving:
		var ctrl_damp := 1.0
		if is_instance_valid(primary) and primary is FighterBase:
			var st := (primary as FighterBase).state
			if st == FighterBase.State.STUNNED or st == FighterBase.State.DOWNED:
				ctrl_damp = 0.30
		target_lat_offset = clampf(_vel_smooth.x * 0.08, -TRACK_LATERAL_MAX, TRACK_LATERAL_MAX)
		target_yaw_deg = clampf(-_vel_smooth.x * 0.34, -TRACK_YAW_MAX_DEG, TRACK_YAW_MAX_DEG) * ctrl_damp
		target_roll_deg = clampf(-_vel_smooth.x * 0.09, -TRACK_ROLL_MAX_DEG, TRACK_ROLL_MAX_DEG) * ctrl_damp

	var track_lerp := clampf(real_dt * (7.8 if is_actively_moving else 11.5), 0.0, 1.0)
	_track_lateral_offset = lerpf(_track_lateral_offset, target_lat_offset, track_lerp)
	_track_yaw_deg = clampf(lerpf(_track_yaw_deg, target_yaw_deg, track_lerp), -TRACK_YAW_MAX_DEG, TRACK_YAW_MAX_DEG)
	_track_roll_deg = clampf(lerpf(_track_roll_deg, target_roll_deg, track_lerp), -TRACK_ROLL_MAX_DEG, TRACK_ROLL_MAX_DEG)
	if not is_actively_moving:
		if absf(_track_lateral_offset) < 0.001:
			_track_lateral_offset = 0.0
		if absf(_track_yaw_deg) < 0.002:
			_track_yaw_deg = 0.0
		if absf(_track_roll_deg) < 0.002:
			_track_roll_deg = 0.0

	var desired_pos := focus + _active_base_offset + Vector3(
		_track_lateral_offset + _chase_lag_offset.x,
		zoom_extra * 0.78 + boss_zoom_extra * 0.72 - dramatic_pull * 1.35,
		zoom_extra * 0.88 + boss_zoom_extra * 0.94 - dramatic_pull * 1.45 + _chase_lag_offset.z
	)
	desired_pos = _clamp_camera_world_pos(desired_pos)
	var eff_follow := follow_speed * (1.45 if dramatic_pull > 0.01 else 1.0)
	if desired_pos.is_finite():
		global_position = global_position.lerp(desired_pos, clampf(eff_follow * real_dt, 0.0, 1.0))

	# Combine legacy add_fov_punch + bidirectional kick_fov + giant boss wide framing + dash speed FOV
	var fov_kick_target_here := 0.0
	if _fov_kick_timer > 0.0:
		_fov_kick_timer = maxf(0.0, _fov_kick_timer - real_dt)
		var k_frac := clampf(_fov_kick_timer / maxf(_fov_kick_dur, 0.001), 0.0, 1.0)
		var env := 1.0 if k_frac > 0.72 else pow(k_frac / 0.72, 1.6)
		fov_kick_target_here = _fov_kick_target * env
	_fov_kick_current = lerpf(_fov_kick_current, fov_kick_target_here, clampf(real_dt * 34.0, 0.0, 1.0))

	var eff_base_fov := _active_base_fov + boss_fov_bonus + _speed_fov_current
	var target_fov := clampf(eff_base_fov - _fov_punch + _fov_kick_current, 24.0, 74.0)
	if _fov_punch > 0.01 or absf(_fov_kick_current) > 0.01 or _fov_kick_timer > 0.0:
		camera.fov = lerpf(camera.fov, target_fov, clampf(real_dt * 28.0, 0.0, 1.0))
		_fov_punch = move_toward(_fov_punch, 0.0, real_dt * 28.0)
	else:
		camera.fov = lerpf(camera.fov, eff_base_fov, clampf(real_dt * 12.0, 0.0, 1.0))

	# Critically damped spring for directional punch offset & roll
	if _punch_offset.length_squared() > 0.00001 or _punch_vel.length_squared() > 0.0001:
		var spring_dt := minf(real_dt, 0.033)
		var accel := -_punch_offset * 240.0 - _punch_vel * 22.0
		_punch_vel += accel * spring_dt
		_punch_offset += _punch_vel * spring_dt
	else:
		_punch_offset = Vector3.ZERO
		_punch_vel = Vector3.ZERO

	if absf(_punch_roll) > 0.005 or absf(_punch_roll_vel) > 0.01:
		var roll_dt := minf(real_dt, 0.033)
		var r_acc := -_punch_roll * 260.0 - _punch_roll_vel * 24.0
		_punch_roll_vel += r_acc * roll_dt
		_punch_roll += _punch_roll_vel * roll_dt
	else:
		_punch_roll = 0.0
		_punch_roll_vel = 0.0

	var shake_pos := Vector3.ZERO
	var shake_pitch := 0.0
	var shake_roll := 0.0
	if _trauma > 0.0:
		_shake_time += real_dt * 58.0
		var shake := _trauma * _trauma
		shake_pos = Vector3(
			sin(_shake_time * 1.7) * 0.52 * shake,
			cos(_shake_time * 2.3) * 0.42 * shake,
			0.0
		)
		shake_pitch = sin(_shake_time * 1.9) * 1.6 * shake
		shake_roll = cos(_shake_time * 2.1) * 2.1 * shake
		_trauma = maxf(0.0, _trauma - real_dt * 2.8)

	var desired_cam_pos := _punch_offset + shake_pos
	if _trauma > 0.0 or _punch_offset.length_squared() > 0.00001:
		camera.position = desired_cam_pos
	else:
		camera.position = camera.position.lerp(Vector3.ZERO, clampf(real_dt * 18.0, 0.0, 1.0))

	var final_pitch := pitch_degrees + shake_pitch
	var final_yaw := clampf(_track_yaw_deg, -TRACK_YAW_MAX_DEG, TRACK_YAW_MAX_DEG)
	var final_roll := clampf(_track_roll_deg, -TRACK_ROLL_MAX_DEG, TRACK_ROLL_MAX_DEG) + shake_roll + _punch_roll
	camera.rotation_degrees = Vector3(final_pitch, final_yaw, final_roll)

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _get_node_pos(node: Node3D) -> Vector3:
	var pos: Vector3 = node.get_global_transform_interpolated().origin if (node.is_inside_tree() and node.has_method("get_global_transform_interpolated")) else node.global_position
	return pos if pos.is_finite() else node.global_position

## Resolves the local player fighter to anchor the camera on (never abandoning them for distant bots/peers).
func _resolve_primary_player() -> Node3D:
	var eliminated_primary: Node3D = null
	for t in targets:
		if not is_instance_valid(t):
			continue
		if t is FighterBase:
			var ipc: Variant = t.get("is_player_controlled")
			if ipc is bool and ipc:
				var fb := t as FighterBase
				if not fb.is_dead_or_respawning or fb.stocks > 0:
					return t
				if eliminated_primary == null:
					eliminated_primary = t
	for t in targets:
		if not is_instance_valid(t):
			continue
		if t is PlayerFighter:
			var pf := t as PlayerFighter
			if not pf.is_dead_or_respawning or pf.stocks > 0:
				return t
			if eliminated_primary == null:
				eliminated_primary = t
	if is_instance_valid(target_a):
		if not (target_a is FighterBase and (target_a as FighterBase).is_dead_or_respawning):
			return target_a
	for t in targets:
		if not is_instance_valid(t):
			continue
		if not (t is FighterBase and (t as FighterBase).is_dead_or_respawning):
			return t
	if is_instance_valid(eliminated_primary):
		return eliminated_primary
	if is_instance_valid(target_a):
		return target_a
	for t in targets:
		if is_instance_valid(t):
			return t
	return null

func _resolve_locked_enemy(primary: Node3D) -> Node3D:
	if not is_instance_valid(primary):
		return null
	for prop in ["locked_target", "aim_target", "_aim_locked_target"]:
		var cand: Variant = primary.get(prop)
		if cand is Node3D and is_instance_valid(cand) and cand != primary:
			if cand is FighterBase and (cand as FighterBase).is_dead_or_respawning:
				continue
			if primary is FighterBase and (primary as FighterBase).is_allied_with(cand):
				continue
			return cand as Node3D
	return null

func _find_focus_enemy(primary: Node3D, primary_pos: Vector3) -> Dictionary:
	var locked := _resolve_locked_enemy(primary)
	if is_instance_valid(locked):
		var l_pos := _clamped_focus(_get_node_pos(locked))
		return {"node": locked, "dist": primary_pos.distance_to(l_pos), "locked": true}
	var best_enemy: Node3D = null
	var best_dist := INF
	for t in targets:
		if not is_instance_valid(t) or t == primary:
			continue
		if t is FighterBase and (t as FighterBase).is_dead_or_respawning:
			continue
		if primary is FighterBase and (primary as FighterBase).is_allied_with(t):
			continue
		var d := primary_pos.distance_to(_clamped_focus(_get_node_pos(t)))
		if d < best_dist:
			best_dist = d
			best_enemy = t
	if is_instance_valid(best_enemy):
		return {"node": best_enemy, "dist": best_dist, "locked": false}
	return {"node": null, "dist": 0.0, "locked": false}

func _clamp_safe_engagement_focus(
	focus: Vector3,
	p_raw: Vector3,
	e_raw: Vector3,
	engage_alpha: float,
	zoom_extra: float,
	boss_zoom_extra: float,
	boss_fov_bonus: float
) -> Vector3:
	var est_offset := _active_base_offset + Vector3(
		0.0,
		zoom_extra * 0.78 + boss_zoom_extra * 0.72,
		zoom_extra * 0.88 + boss_zoom_extra * 0.94
	)
	var est_dist := maxf(8.0, est_offset.length())
	var est_fov := clampf(_active_base_fov + boss_fov_bonus, 30.0, 68.0)
	var half_tan := tan(deg_to_rad(est_fov * 0.5))
	var aspect := 16.0 / 9.0
	var vp := get_viewport()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.y > 1.0 and vs.x > 1.0:
			aspect = clampf(vs.x / vs.y, 1.25, 2.2)

	var est_half_w := est_dist * half_tan * aspect
	var sin_pitch := maxf(0.35, sin(deg_to_rad(absf(pitch_degrees))))
	var est_half_z := (est_dist * half_tan / sin_pitch) * 0.80

	var boss_pad := clampf((_boss_hint_smooth - 1.0) * 1.45, 0.0, 2.8)
	var max_from_fighter_x := maxf(3.0, est_half_w - (2.35 + boss_pad))
	var max_from_fighter_z := maxf(2.5, est_half_z - (2.10 + boss_pad * 0.85))

	var mid_x := (p_raw.x + e_raw.x) * 0.5
	var mid_z := (p_raw.z + e_raw.z) * 0.5
	var sep_x := absf(e_raw.x - p_raw.x)
	var sep_z := absf(e_raw.z - p_raw.z)
	var allow_x := maxf(0.0, max_from_fighter_x - sep_x * 0.5)
	var allow_z := maxf(0.0, max_from_fighter_z - sep_z * 0.5)

	var safe_x := clampf(focus.x, mid_x - allow_x, mid_x + allow_x)
	var safe_z := clampf(focus.z, mid_z - allow_z, mid_z + allow_z)
	var clamp_w := clampf((engage_alpha - 0.5) * 2.0, 0.0, 1.0)
	return Vector3(
		lerpf(focus.x, safe_x, clamp_w),
		focus.y,
		lerpf(focus.z, safe_z, clamp_w)
	)

func _clamp_camera_world_pos(pos: Vector3) -> Vector3:
	if not pos.is_finite():
		return pos
	var stage := ArenaBuilder.current_stage
	if stage == ArenaBuilder.StageId.CLOSED_ARENA:
		var ext := ArenaBuilder.get_stage_half_extents(stage)
		# Keep the camera strictly inside East/West visual walls (+/-17.5) and clear above 4.8m side walls
		var cam_lim_x := maxf(6.5, ext.x - 0.85)
		return Vector3(
			clampf(pos.x, -cam_lim_x, cam_lim_x),
			clampf(pos.y, 8.5, 28.0),
			clampf(pos.z, -ext.y + 3.5, ext.y + 22.0)
		)
	return pos

func _clamped_focus(pos: Vector3) -> Vector3:
	var stage := ArenaBuilder.current_stage
	var ext := ArenaBuilder.get_stage_half_extents(stage)
	if stage == ArenaBuilder.StageId.CLOSED_ARENA:
		# Keep camera focus comfortably inside the 4 sealed walls so East/West stone walls NEVER occlude fighters!
		var closed_lim_x: float = maxf(6.0, ext.x - 2.5)
		var closed_lim_z: float = maxf(6.0, ext.y - 2.0)
		return Vector3(
			clampf(pos.x, -closed_lim_x, closed_lim_x),
			clampf(pos.y, 0.0, 14.0),
			clampf(pos.z, -closed_lim_z, closed_lim_z)
		)
	var lim_x: float = maxf(26.0, ext.x + 3.0)
	var lim_z: float = maxf(26.0, ext.y + 3.0)
	return Vector3(
		clampf(pos.x, -lim_x, lim_x),
		clampf(pos.y, -2.0, 12.0),
		clampf(pos.z, -lim_z, lim_z)
	)
