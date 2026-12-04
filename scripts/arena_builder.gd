class_name ArenaBuilder
extends RefCounted

const MB := preload("res://scripts/rig/rig_mesh_builder.gd")
const FLOOR_SHADER := preload("res://shaders/arena_stone_floor.gdshader")
const PILLAR_SHADER := preload("res://shaders/arena_pillar_stone.gdshader")
const CLOUDS_SHADER := preload("res://shaders/arena_sky_clouds.gdshader")
const BANNER_SHADER := preload("res://shaders/arena_banner_wind.gdshader")
const BARRIER_SHADER := preload("res://shaders/arena_barrier_field.gdshader")

enum StageId {
	SKY_ARENA,
	ROOFTOP_RING,
	CLOSED_ARENA,
}

# Expanded GetAmped-scale battle arenas (+40% wider/deeper for giant raid bosses & spacing!)
const ARENA_HALF_X := 23.0
const ARENA_HALF_Z := 17.5
const ROOFTOP_HALF_X := 19.0
const ROOFTOP_HALF_Z := 15.0
const CLOSED_HALF_X := 17.5
const CLOSED_HALF_Z := 13.5
const CLOSED_WALL_THICKNESS := 4.0
const CLOSED_WALL_HEIGHT := 26.0
const RING_OUT_Y := -9.0

static var current_stage: StageId = StageId.SKY_ARENA
static var _tex_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _shape_cache: Dictionary = {}
static var _env_cache: Dictionary = {}
static var _merged_decor_cache: Dictionary = {}

static func get_stage_name(stage: StageId) -> String:
	match stage:
		StageId.ROOFTOP_RING:
			return "네온 타워 옥상 (링아웃)"
		StageId.CLOSED_ARENA:
			return "결계 격투장 (번지 없음 · 벽꽝)"
		_:
			return "천공 콜로세움 (광활)"

static func get_stage_half_extents(stage: StageId) -> Vector2:
	match stage:
		StageId.ROOFTOP_RING:
			return Vector2(ROOFTOP_HALF_X, ROOFTOP_HALF_Z)
		StageId.CLOSED_ARENA:
			return Vector2(CLOSED_HALF_X, CLOSED_HALF_Z)
		_:
			return Vector2(ARENA_HALF_X, ARENA_HALF_Z)

static func build_arena(parent: Node3D, stage: StageId = StageId.SKY_ARENA) -> void:
	current_stage = stage
	for c in parent.get_children():
		parent.remove_child(c)
		c.queue_free()
	if stage == StageId.ROOFTOP_RING:
		_build_environment(parent, true)
		_build_rooftop_stage(parent)
	elif stage == StageId.CLOSED_ARENA:
		_build_closed_environment(parent)
		_build_closed_arena(parent)
	else:
		_build_environment(parent, false)
		_build_sky_colosseum(parent)

static func _is_lightweight_renderer() -> bool:
	return OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility"

static func _build_environment(parent: Node3D, sunset: bool) -> void:
	var is_light := _is_lightweight_renderer()
	# Primary key sun light (keep exact node name "SunLight" & SHADOW_ORTHOGONAL for perf/test contracts)
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-30.0, 42.0, 0.0) if sunset else Vector3(-42.0, 34.0, 0.0)
	sun.light_energy = 0.94 if sunset else 0.96
	sun.light_color = Color(0.98, 0.84, 0.72) if sunset else Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 44.0 if is_light else 64.0
	sun.shadow_bias = 0.03 if is_light else 0.018
	sun.shadow_normal_bias = 1.2 if is_light else 0.85
	sun.shadow_blur = 0.0 if is_light else 0.65
	parent.add_child(sun)

	if not is_light:
		# PC Forward+: subtle theatrical rim backlight (soft cool sky tint, zero neon cyan bleed)
		var rim := DirectionalLight3D.new()
		rim.name = "RimLight"
		rim.rotation_degrees = Vector3(-20.0, -142.0, 0.0) if sunset else Vector3(-24.0, -146.0, 0.0)
		rim.light_energy = 0.22 if sunset else 0.20
		rim.light_color = Color(0.54, 0.70, 0.88) if sunset else Color(0.74, 0.84, 0.94)
		rim.shadow_enabled = false
		parent.add_child(rim)

	var env_key := (1 if sunset else 0) + (2 if is_light else 0)
	var env: Environment = _env_cache.get(env_key, null)
	if env == null:
		var sky_mat := ProceduralSkyMaterial.new()
		if sunset:
			# Theatrical anime dusk skyline gradient (calm twilight slate-indigo -> soft rose-plum horizon)
			sky_mat.sky_top_color = Color(0.08, 0.10, 0.20)
			sky_mat.sky_horizon_color = Color(0.46, 0.30, 0.40)
			sky_mat.sky_curve = 0.20
			sky_mat.ground_bottom_color = Color(0.14, 0.15, 0.24)
			sky_mat.ground_horizon_color = Color(0.28, 0.22, 0.34)
			sky_mat.sun_angle_max = 22.0
			sky_mat.sun_curve = 0.16
		else:
			# Calm anime afternoon sky (cerulean zenith -> soft airy horizon mist)
			sky_mat.sky_top_color = Color(0.16, 0.34, 0.58)
			sky_mat.sky_horizon_color = Color(0.74, 0.83, 0.91)
			sky_mat.sky_curve = 0.18
			sky_mat.ground_bottom_color = Color(0.24, 0.40, 0.60)
			sky_mat.ground_horizon_color = Color(0.72, 0.81, 0.89)
			sky_mat.sun_angle_max = 26.0
			sky_mat.sun_curve = 0.16

		var sky := Sky.new()
		sky.sky_material = sky_mat

		env = Environment.new()
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_color = Color(0.36, 0.40, 0.52) if sunset else Color(0.62, 0.72, 0.84)
		env.ambient_light_sky_contribution = 0.55 if sunset else 0.75
		env.ambient_light_energy = (0.72 if sunset else 0.48) if is_light else (0.58 if sunset else 0.40)
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = 0.90 if is_light else 0.92
		env.fog_enabled = true

		if not is_light:
			# PC Forward+ (D3D12/Vulkan): crisp contact SSAO + horizon-only (>38m) depth fog + restrained selective bloom
			env.fog_mode = Environment.FOG_MODE_DEPTH
			env.fog_light_color = Color(0.24, 0.18, 0.30) if sunset else Color(0.68, 0.80, 0.90)
			env.fog_depth_begin = 40.0 if sunset else 42.0
			env.fog_depth_end = 130.0 if sunset else 175.0
			env.fog_depth_curve = 1.05 if sunset else 1.12
			env.fog_density = 0.68 if sunset else 0.56
			env.fog_aerial_perspective = 0.52 if sunset else 0.58
			env.fog_sun_scatter = 0.10 if sunset else 0.14
			env.fog_sky_affect = 0.26 if sunset else 0.24
			env.ssao_enabled = true
			env.ssao_radius = 0.85
			env.ssao_intensity = 1.15
			env.ssao_light_affect = 0.25
			env.ssao_power = 1.5
			env.ssao_detail = 0.5
			env.glow_enabled = true
			env.glow_hdr_threshold = 1.48
			env.glow_intensity = 0.14
			env.glow_bloom = 0.02
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
			env.adjustment_enabled = true
			env.adjustment_contrast = 1.03
			env.adjustment_saturation = 0.98
			env.adjustment_brightness = 1.0
		else:
			# WebGL2 (gl_compatibility): fast single-pass lighting budget without post-FX overhead
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color(0.16, 0.14, 0.25) if sunset else Color(0.66, 0.78, 0.88)
			env.fog_density = 0.0036 if sunset else 0.0022
			env.fog_aerial_perspective = 0.0
			env.fog_sky_affect = 0.28
			env.ssao_enabled = false
			env.glow_enabled = false
			env.adjustment_enabled = false
		_env_cache[env_key] = env

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

static func _build_closed_environment(parent: Node3D) -> void:
	var is_light := _is_lightweight_renderer()
	# Exact node name "SunLight" & SHADOW_ORTHOGONAL for performance/test contracts
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-40.0, 32.0, 0.0)
	sun.light_energy = 0.96
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 44.0 if is_light else 64.0
	sun.shadow_bias = 0.03 if is_light else 0.018
	sun.shadow_normal_bias = 1.2 if is_light else 0.85
	sun.shadow_blur = 0.0 if is_light else 0.65
	parent.add_child(sun)

	if not is_light:
		var rim := DirectionalLight3D.new()
		rim.name = "RimLight"
		rim.rotation_degrees = Vector3(-22.0, -148.0, 0.0)
		rim.light_energy = 0.22
		rim.light_color = Color(0.68, 0.80, 0.94)
		rim.shadow_enabled = false
		parent.add_child(rim)

	var env_key := 4 + (2 if is_light else 0)
	var env: Environment = _env_cache.get(env_key, null)
	if env == null:
		var sky_mat := ProceduralSkyMaterial.new()
		# Calm late-afternoon martial tournament sky (crisp slate-azure zenith -> warm misty champagne horizon)
		sky_mat.sky_top_color = Color(0.14, 0.28, 0.50)
		sky_mat.sky_horizon_color = Color(0.76, 0.78, 0.80)
		sky_mat.sky_curve = 0.19
		sky_mat.ground_bottom_color = Color(0.20, 0.28, 0.42)
		sky_mat.ground_horizon_color = Color(0.68, 0.72, 0.76)
		sky_mat.sun_angle_max = 24.0
		sky_mat.sun_curve = 0.16

		var sky := Sky.new()
		sky.sky_material = sky_mat

		env = Environment.new()
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_color = Color(0.58, 0.66, 0.78)
		env.ambient_light_sky_contribution = 0.72
		env.ambient_light_energy = 0.50 if is_light else 0.42
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.tonemap_exposure = 0.90 if is_light else 0.92
		env.fog_enabled = true

		if not is_light:
			# PC Forward+ (D3D12/Vulkan): crisp contact SSAO + horizon-only (>38m) depth fog (0% fog inside arena/stands!)
			env.fog_mode = Environment.FOG_MODE_DEPTH
			env.fog_light_color = Color(0.66, 0.74, 0.82)
			env.fog_depth_begin = 44.0
			env.fog_depth_end = 190.0
			env.fog_depth_curve = 1.15
			env.fog_density = 0.48
			env.fog_aerial_perspective = 0.48
			env.fog_sun_scatter = 0.12
			env.fog_sky_affect = 0.22
			env.ssao_enabled = true
			env.ssao_radius = 0.85
			env.ssao_intensity = 1.15
			env.ssao_light_affect = 0.25
			env.ssao_power = 1.5
			env.ssao_detail = 0.5
			env.glow_enabled = true
			env.glow_hdr_threshold = 1.48
			env.glow_intensity = 0.14
			env.glow_bloom = 0.02
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
			env.adjustment_enabled = true
			env.adjustment_contrast = 1.03
			env.adjustment_saturation = 0.98
			env.adjustment_brightness = 1.0
		else:
			env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
			env.fog_light_color = Color(0.64, 0.72, 0.80)
			env.fog_density = 0.0020
			env.fog_aerial_perspective = 0.0
			env.fog_sky_affect = 0.24
			env.ssao_enabled = false
			env.glow_enabled = false
			env.adjustment_enabled = false
		_env_cache[env_key] = env

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	parent.add_child(world_env)

static func _build_sky_colosseum(parent: Node3D) -> void:
	var is_light := _is_lightweight_renderer()
	var stage_key := "sky_gl" if is_light else "sky_fp"
	var build_decor := not _merged_decor_cache.has(stage_key)
	# Calm theatrical travertine & slate materials so fighters & VFX pop effortlessly
	var floor_mat := _get_floor_shader_mat(0.0, ARENA_HALF_X, ARENA_HALF_Z, 0.0)
	var wall_stone_mat := _get_pillar_shader_mat("col_wall", 0.0, 12.0, 0.55, 0.38, Color(0.60, 0.54, 0.46), Color(0.41, 0.37, 0.31))
	var col_fluted_mat := _get_pillar_shader_mat("col_fluted", 0.82, 14.0, 0.65, 0.32, Color(0.63, 0.58, 0.49), Color(0.43, 0.39, 0.33))
	var arch_stone_mat := _get_pillar_shader_mat("col_arch", 0.22, 10.0, 0.68, 0.28, Color(0.61, 0.56, 0.47), Color(0.42, 0.38, 0.32))
	var dais_stone_mat := _get_pillar_shader_mat("col_dais", 0.10, 10.0, 0.68, 0.24, Color(0.58, 0.53, 0.45), Color(0.39, 0.35, 0.30))
	var dais_step_mat := _get_pillar_shader_mat("col_dais_step", 0.0, 10.0, 0.0, 0.22, Color(0.61, 0.56, 0.47), Color(0.42, 0.38, 0.32))
	var ruin_stone_mat := _get_pillar_shader_mat("col_ruin", 0.65, 12.0, 0.42, 0.52, Color(0.56, 0.51, 0.43), Color(0.38, 0.34, 0.29))
	var gold_mat := _get_cached_metal_mat("col_gold", Color(0.74, 0.59, 0.28), 0.58, 0.48, Color(0.70, 0.56, 0.24), 0.02)
	var bronze_mat := _get_cached_metal_mat("col_bronze", Color(0.48, 0.36, 0.22), 0.64, 0.40, Color(-1.0, 0.0, 0.0), 0.0)
	var center_slate_mat := _get_cached_toon_mat("center_slate_inlay", Color(0.30, 0.40, 0.48), Color(0.42, 0.52, 0.58), 0.06)
	var floor_pad_mat := _get_cached_toon_mat("floor_contact_pad", Color(0.24, 0.22, 0.20), Color(0.28, 0.26, 0.24), 0.0)
	var banner_crimson_mat := _get_banner_shader_mat(
		"banner_crimson_wind",
		Color(0.52, 0.14, 0.16),
		Color(0.26, 0.06, 0.09),
		Color(0.78, 0.62, 0.28),
		Color(0.86, 0.78, 0.60),
		0.075, 2.5, 5.4, 0.0
	)
	var crystal_mat := _get_cached_glow_mat("sky_crystal", Color(0.36, 0.60, 0.70), 0.26)
	var crystal_aura_mat := _get_cached_aura_mat("sky_crystal_aura", Color(0.38, 0.58, 0.70), Color(0.68, 0.80, 0.88), 0.24, 0.45, 1.2, 2.0)
	var waterfall_mat := _get_cached_aura_mat("sky_waterfall", Color(0.52, 0.70, 0.80), Color(0.80, 0.88, 0.93), 0.34, 0.42, -2.0, 1.4)
	var grass_mat := _get_cached_toon_mat("island_grass", Color(0.28, 0.44, 0.30), Color(0.44, 0.58, 0.42), 0.08)
	var rock_mat := _get_cached_toon_mat("island_rock", Color(0.46, 0.41, 0.36), Color(0.60, 0.55, 0.49), 0.08)
	var rock_dark_mat := _get_cached_toon_mat("island_rock_dark", Color(0.33, 0.30, 0.28), Color(0.46, 0.44, 0.42), 0.06)
	var cloud_puff_mat := _get_cached_toon_mat("cloud_puff_3d", Color(0.82, 0.85, 0.90), Color(0.92, 0.88, 0.80), 0.10)

	# 1) Massive sculpted travertine stone colosseum deck (46m x 35m, exact collision bounds!)
	var floor_body := _create_static_box_mat(
		parent,
		"MainFloor",
		Vector3(0.0, -0.75, 0.0),
		Vector3(ARENA_HALF_X * 2.0, 1.5, ARENA_HALF_Z * 2.0),
		floor_mat,
		false
	)

	if build_decor and not is_light:
		# Sculpted stepped travertine underside foundation (skipped on WebGL2 for lean geometry)
		var under_tier_1 := _create_visual_box_mat(floor_body, "UnderSlabTier1", Vector3(0.0, -1.05, 0.0), Vector3(ARENA_HALF_X * 1.82, 0.72, ARENA_HALF_Z * 1.80), wall_stone_mat)
		under_tier_1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var under_tier_2 := _create_visual_cylinder_mat(floor_body, "UnderCoreBase", Vector3(0.0, -2.45, 0.0), 15.6, 6.2, 3.0, ruin_stone_mat, 16)
		under_tier_2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var under_ring := _create_visual_torus_mat(floor_body, "UnderEnergyRing", Vector3(0.0, -1.95, 0.0), 11.4, 12.15, crystal_mat)
		under_ring.scale = Vector3(1.0, 0.55, 1.0)
		var under_gold_ring := _create_visual_torus_mat(floor_body, "UnderGoldRing", Vector3(0.0, -1.65, 0.0), 13.4, 13.95, gold_mat)
		under_gold_ring.scale = Vector3(1.0, 0.5, 1.0)
		var core_shard := _get_cached_shard("main_core_shard", 5.6, 2.45, 6, 0.32)
		MB.add_mesh(floor_body, core_shard, crystal_mat, Vector3(0.0, -3.1, 0.0), Vector3(180.0, 0.0, 0.0))

	# Central Circular Battle Medallion (calm travertine-bronze-slate stonework; zero neon ring glare!)
	# CONTRACT: CenterRingInner MUST be CylinderMesh with global top_y < 0.025 (0.006 + 0.003 = 0.009)
	var outer_med_mat := _get_floor_shader_mat(0.0, ARENA_HALF_X, ARENA_HALF_Z, 1.0)
	var inner_med_mat := _get_floor_shader_mat(0.0, ARENA_HALF_X, ARENA_HALF_Z, 2.0)
	var cro := _create_visual_cylinder_mat(floor_body, "CenterRingOuter", Vector3(0.0, 0.753, 0.0), 7.52, 7.52, 0.006, outer_med_mat, 32)
	cro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cri := _create_visual_cylinder_mat(floor_body, "CenterRingInner", Vector3(0.0, 0.756, 0.0), 5.15, 5.15, 0.006, inner_med_mat, 32)
	cri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if build_decor:
		var center_gold_outer := _create_visual_torus_mat(floor_body, "CenterNeonRing", Vector3(0.0, 0.759, 0.0), 7.36, 7.58, gold_mat)
		center_gold_outer.scale = Vector3(1.0, 0.12, 1.0)
		var inner_gold := _create_visual_torus_mat(floor_body, "InnerGoldRing", Vector3(0.0, 0.761, 0.0), 2.38, 2.55, gold_mat)
		inner_gold.scale = Vector3(1.0, 0.12, 1.0)
		var center_crystal_ring := _create_visual_torus_mat(floor_body, "CenterCrystalRing", Vector3(0.0, 0.760, 0.0), 5.05, 5.20, center_slate_mat)
		center_crystal_ring.scale = Vector3(1.0, 0.11, 1.0)

	# 2) North Colosseum Wall + Grand Fluted Colonnade + Curved Stone Arches + Crimson Banners!
	# Exact collision preserved for NorthRailWall
	var north_wall := _create_static_box_mat(parent, "NorthRailWall", Vector3(0.0, 1.0, -ARENA_HALF_Z + 0.35), Vector3(ARENA_HALF_X * 2.0, 2.0, 0.7), wall_stone_mat, true)
	if build_decor:
		var north_cap := _create_visual_box_mat(north_wall, "NorthWallCornice", Vector3(0.0, 1.04, 0.0), Vector3(ARENA_HALF_X * 2.0 + 0.35, 0.18, 0.96), arch_stone_mat)
		north_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var north_trim := _create_visual_box_mat(north_wall, "NorthWallGoldTrim", Vector3(0.0, 0.86, 0.38), Vector3(ARENA_HALF_X * 2.0 - 0.4, 0.09, 0.06), gold_mat)
		north_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var north_z := -ARENA_HALF_Z + 0.35
		var north_xs: Array[float] = [-21.8, -14.6, -7.2, 0.0, 7.2, 14.6, 21.8]
		for idx in north_xs.size():
			var x_pos: float = north_xs[idx]
			var is_center := absf(x_pos) < 0.5
			var is_inner_pair := absf(absf(x_pos) - 7.2) < 0.5
			var col_h := 7.0 if is_inner_pair else (6.0 if not is_center else 3.4)
			# Keep center column as grand carved trophy pedestal / broken hero plinth so central triumphal arch frames the sky gate!
			if is_center:
				_build_fluted_column(parent, "NorthCol_%d" % int(x_pos * 10), Vector3(x_pos, 1.95, north_z - 0.15), 2.4, 0.60, true, false, col_fluted_mat, wall_stone_mat, gold_mat, crystal_mat)
			else:
				_build_fluted_column(parent, "NorthCol_%d" % int(x_pos * 10), Vector3(x_pos, 0.0, north_z), col_h, 0.54, false, true, col_fluted_mat, wall_stone_mat, gold_mat, crystal_mat)

		# Curved stone arches spanning the expanded North Colosseum bays!
		_build_stone_arch(parent, "NorthArchWL", -21.8, -14.6, north_z, 5.8, 2.65, 0.40, arch_stone_mat, gold_mat, 0.0)
		_build_stone_arch(parent, "NorthArchWM", -14.6, -7.2, north_z, 5.8, 2.65, 0.40, arch_stone_mat, gold_mat, 0.0)
		# Grand Triumphal Center Arch spanning (-7.2 .. +7.2) framing the Distant Sky Gate!
		_build_stone_arch(parent, "NorthArchGrand", -7.2, 7.2, north_z, 6.8, 4.60, 0.52, arch_stone_mat, gold_mat, 0.0)
		_build_stone_arch(parent, "NorthArchEM", 7.2, 14.6, north_z, 5.8, 2.65, 0.40, arch_stone_mat, gold_mat, 0.0)
		_build_stone_arch(parent, "NorthArchER", 14.6, 21.8, north_z, 5.8, 2.65, 0.40, arch_stone_mat, gold_mat, 0.0)

		# Fluttering royal crimson-and-gold tournament banners suspended from North colonnade!
		for bx in [-18.2, -10.9, 10.9, 18.2]:
			_build_tournament_banner(parent, "NorthBanner_%d" % int(bx * 10), Vector3(bx, 5.55, north_z + 0.42), 1.32, 2.85, 0.0, banner_crimson_mat, gold_mat)
		for bx_hi in [-7.2, 7.2]:
			_build_tournament_banner(parent, "GrandBanner_%d" % int(bx_hi * 10), Vector3(bx_hi, 6.45, north_z + 0.64), 1.08, 3.15, 0.0, banner_crimson_mat, gold_mat)

		# Outer Flanking Broken Colonnade Ruins (OUTSIDE arena slab beyond x = ±27.5 so Ring-Outs stay 100% open!; skipped on WebGL2)
		if not is_light:
			for side_sign in [-1.0, 1.0]:
				var s_tag := "West" if side_sign < 0.0 else "East"
				var wing_x: float = side_sign * 29.4
				var wing_rot_y: float = 90.0 if side_sign < 0.0 else -90.0
				# Floating ruin ledge beneath flanking colonnade (inner face at x = ±27.8)
				var ledge := _create_visual_box_mat(parent, "%sWingLedge" % s_tag, Vector3(wing_x, -0.85, -7.2), Vector3(3.2, 1.4, 21.6), ruin_stone_mat)
				ledge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var ledge_bot := _create_visual_cylinder_mat(parent, "%sWingCrag" % s_tag, Vector3(wing_x, -3.5, -7.2), 2.6, 0.50, 4.6, rock_dark_mat, 10)
				ledge_bot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

				# 4 columns along the flanking ruin: intact north pair with arch, weathered broken stumps southward!
				_build_fluted_column(parent, "%sWingCol_0" % s_tag, Vector3(wing_x, -0.15, -15.8), 6.0, 0.50, false, true, col_fluted_mat, wall_stone_mat, gold_mat, crystal_mat)
				_build_fluted_column(parent, "%sWingCol_1" % s_tag, Vector3(wing_x, -0.15, -8.8), 6.0, 0.50, false, false, col_fluted_mat, wall_stone_mat, gold_mat, crystal_mat)
				_build_fluted_column(parent, "%sWingCol_2" % s_tag, Vector3(wing_x, -0.15, -1.8), 3.9, 0.50, true, false, ruin_stone_mat, wall_stone_mat, gold_mat, crystal_mat)
				_build_fluted_column(parent, "%sWingCol_3" % s_tag, Vector3(wing_x, -0.15, 2.8), 2.2, 0.50, true, false, ruin_stone_mat, wall_stone_mat, gold_mat, crystal_mat)

				# Curved stone arch connecting the two intact flanking columns
				var arch_root := Node3D.new()
				arch_root.name = "%sWingArchPivot" % s_tag
				arch_root.position = Vector3(wing_x, 0.0, -12.3)
				arch_root.rotation_degrees = Vector3(0.0, wing_rot_y, 0.0)
				parent.add_child(arch_root)
				_build_stone_arch(arch_root, "%sWingArch" % s_tag, -3.5, 3.5, 0.0, 5.75, 2.55, 0.38, arch_stone_mat, gold_mat, 0.0)
				_build_tournament_banner(arch_root, "%sWingBanner" % s_tag, Vector3(0.0, 5.35, 0.44), 1.18, 2.65, 0.0, banner_crimson_mat, gold_mat)

	# South-West & South-East Corner Parapets (center 16m [-8.0..+8.0] open for Ring-Outs, matching shader trim!)
	var sw_rail := _create_static_box_mat(parent, "SouthWestRail", Vector3(-15.5, 0.85, ARENA_HALF_Z - 0.3), Vector3(15.0, 1.7, 0.6), wall_stone_mat, false)
	var se_rail := _create_static_box_mat(parent, "SouthEastRail", Vector3(15.5, 0.85, ARENA_HALF_Z - 0.3), Vector3(15.0, 1.7, 0.6), wall_stone_mat, false)
	if build_decor:
		for rail_body in [sw_rail, se_rail]:
			var rcap := _create_visual_box_mat(rail_body, "RailCap", Vector3(0.0, 0.89, 0.0), Vector3(15.3, 0.16, 0.84), arch_stone_mat)
			rcap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var rtrim := _create_visual_box_mat(rail_body, "RailGold", Vector3(0.0, 0.72, -0.33), Vector3(14.8, 0.08, 0.05), gold_mat)
			rtrim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		for x_pos in [-22.4, -15.2, -8.0, 8.0, 15.2, 22.4]:
			var is_outer := absf(x_pos) > 19.0
			_build_fluted_column(parent, "SouthCol_%d" % int(x_pos * 10), Vector3(x_pos, 0.0, ARENA_HALF_Z - 0.3), 3.3 if is_outer else 2.65, 0.44, false, true, col_fluted_mat, wall_stone_mat, gold_mat, crystal_mat)

	# 3) Solid Stepped Stone Dais Pedestals (grounded at y=0.0, zero blind ceiling overhang!; Platform_1 covers (-8.0, 0.0) & top_y >= 1.38m for b2_item_lands_on_elevated_platform > 1.8)
	var plat_defs: Array[Dictionary] = [
		{"pos": Vector3(-11.4, 0.70, -1.0), "size": Vector3(8.0, 1.40, 6.8)},
		{"pos": Vector3(11.4, 0.70, -1.0), "size": Vector3(8.0, 1.40, 6.8)},
		{"pos": Vector3(0.0, 0.72, -11.0), "size": Vector3(11.0, 1.44, 4.0)},
	]
	for i in plat_defs.size():
		var pd: Dictionary = plat_defs[i]
		var pos: Vector3 = pd["pos"]
		var sz: Vector3 = pd["size"]
		var plat := _create_static_box_mat(parent, "Platform_%d" % (i + 1), pos, sz, dais_stone_mat, true)
		_add_box_collider(plat, Vector3(0.0, -sz.y * 0.5 + 0.18, 0.0), Vector3(sz.x + 0.80, 0.36, sz.z + 0.80))
		_add_box_collider(plat, Vector3(0.0, -sz.y * 0.5 + 0.36, 0.0), Vector3(sz.x + 0.40, 0.72, sz.z + 0.40))
		if build_decor:
			_build_floating_dais_details(plat, pos, sz, gold_mat, bronze_mat, dais_step_mat, col_fluted_mat, floor_pad_mat, dais_step_mat)

	# 4) Multi-Tiered Floating Sky Islands, Ancient Temple Ruins, Wind-Crystals & Waterfalls!
	# CONTRACT: Keep SkyIslandTop_0 .. SkyIslandTop_6 named "SkyIslandTop_%d" with SHADOW_CASTING_SETTING_OFF!
	var bg_islands: Array[Dictionary] = [
		{"pos": Vector3(-46.0, 4.6, -32.0), "rad": 6.4, "temple": true, "waterfall": true},
		{"pos": Vector3(48.0, 6.8, -30.0), "rad": 7.2, "temple": true, "waterfall": true},
		{"pos": Vector3(-41.0, -4.2, 26.5), "rad": 6.4, "temple": false, "waterfall": false},
		{"pos": Vector3(42.5, -3.2, 25.0), "rad": 5.8, "temple": true, "waterfall": false},
		{"pos": Vector3(0.0, 12.6, -54.0), "rad": 9.0, "temple": true, "waterfall": true},
		{"pos": Vector3(-27.5, 15.2, -46.0), "rad": 6.8, "temple": true, "waterfall": true},
		{"pos": Vector3(29.0, 13.8, -44.0), "rad": 6.4, "temple": true, "waterfall": false},
	]
	for i in bg_islands.size():
		var isl: Dictionary = bg_islands[i]
		var ip: Vector3 = isl["pos"]
		var rad: float = float(isl["rad"])
		if build_decor:
			var has_temple: bool = bool(isl["temple"]) and not is_light
			var has_wf: bool = bool(isl["waterfall"]) and not is_light
			_build_sky_island(parent, i, ip, rad, has_temple, has_wf, grass_mat, rock_mat, rock_dark_mat, ruin_stone_mat, gold_mat, crystal_mat, waterfall_mat, cloud_puff_mat, is_light)
		else:
			var top_cap := _create_visual_cylinder_mat(parent, "SkyIslandTop_%d" % i, ip, rad, rad * 0.92, 1.15, grass_mat, 16)
			top_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if build_decor:
		# Grand Ancient Sky Gate behind North Triumphal Arch!
		var gate_root := Node3D.new()
		gate_root.name = "DistantSkyGateRoot"
		gate_root.position = Vector3(0.0, 10.6, -47.0)
		parent.add_child(gate_root)
		var gate_stone_ring := _create_visual_torus_mat(gate_root, "DistantSkyGate", Vector3.ZERO, 13.6, 15.4, arch_stone_mat)
		gate_stone_ring.rotation_degrees = Vector3(84.0, 0.0, 6.0)
		var gate_gold_ring := _create_visual_torus_mat(gate_root, "DistantSkyGateGold", Vector3.ZERO, 12.8, 13.5, gold_mat)
		gate_gold_ring.rotation_degrees = Vector3(84.0, 0.0, 6.0)
		if not is_light:
			var gate_halo := _create_visual_torus_mat(gate_root, "DistantSkyGateHalo", Vector3.ZERO, 11.8, 12.6, crystal_aura_mat)
			gate_halo.rotation_degrees = Vector3(84.0, 0.0, 6.0)
			# Floating crystal crown shards orbiting the Sky Gate
			var gate_shard := _get_cached_shard("gate_shard", 4.0, 0.78, 6, 0.30)
			for si in 5:
				var ang := deg_to_rad(-60.0 + float(si) * 30.0)
				var sp := Vector3(sin(ang) * 17.0, cos(ang) * 17.0, 0.0)
				MB.add_mesh(gate_root, gate_shard, crystal_mat, sp, Vector3(0.0, 0.0, -rad_to_deg(ang)))

			# Southern floating colosseum crags & ruined islands below RING_OUT_Y (z = +23.5..+46.0)
			var south_rocks: Array[Dictionary] = [
				{"pos": Vector3(-31.0, -5.5, 24.5), "r": 4.4, "h": 4.8, "ruin": true, "crystal": true},
				{"pos": Vector3(-16.0, -7.0, 29.5), "r": 3.8, "h": 5.0, "ruin": false, "crystal": true},
				{"pos": Vector3(-2.0, -8.2, 34.5), "r": 5.2, "h": 5.8, "ruin": true, "crystal": false},
				{"pos": Vector3(15.0, -6.8, 28.0), "r": 4.0, "h": 4.9, "ruin": false, "crystal": true},
				{"pos": Vector3(32.5, -5.2, 23.5), "r": 4.6, "h": 5.2, "ruin": true, "crystal": true},
				{"pos": Vector3(-23.5, -8.8, 41.0), "r": 5.4, "h": 6.2, "ruin": false, "crystal": false},
				{"pos": Vector3(7.5, -9.8, 45.5), "r": 6.0, "h": 6.8, "ruin": true, "crystal": true},
				{"pos": Vector3(26.0, -7.8, 39.5), "r": 4.8, "h": 5.6, "ruin": false, "crystal": false},
			]
			var mini_shard := _get_cached_shard("south_crystal_shard", 1.85, 0.36, 6, 0.30)
			for i in south_rocks.size():
				var sr: Dictionary = south_rocks[i]
				var sp: Vector3 = sr["pos"]
				var r: float = float(sr["r"])
				var h: float = float(sr["h"])
				var cap := _create_visual_cylinder_mat(parent, "SouthRockCap_%d" % i, sp, r, r * 0.90, 0.85, grass_mat, 14)
				cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var rim_stone := _create_visual_cylinder_mat(parent, "SouthRockRim_%d" % i, sp + Vector3(0.0, -0.62, 0.0), r * 0.94, r * 0.82, 0.65, rock_mat, 12)
				rim_stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var body := _create_visual_cylinder_mat(parent, "SouthRockBody_%d" % i, sp + Vector3(0.0, -h * 0.5 - 0.85, 0.0), r * 0.80, r * 0.16, h, rock_dark_mat, 10)
				body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if bool(sr["ruin"]):
					_build_distant_ruin_column(parent, "SouthRuinPillar_%d" % i, sp + Vector3(r * 0.22, 0.38, -r * 0.15), 2.35, 0.34, true, ruin_stone_mat, wall_stone_mat)
				if bool(sr["crystal"]):
					MB.add_mesh(parent, mini_shard, crystal_mat, sp + Vector3(-r * 0.32, 0.25, r * 0.18), Vector3(14.0, float(i * 47), -18.0))

	# 5) Calm Theatrical Anime Sky Cloud-Sea (single lightweight pass on WebGL2)
	var cloud_upper_mat := _get_cloud_shader_mat(
		"sky_cloud_upper_" + ("gl" if is_light else "fp"),
		Color(0.92, 0.89, 0.82),
		Color(0.75, 0.83, 0.91),
		Color(0.42, 0.57, 0.76),
		Color(0.62, 0.76, 0.88),
		0.042, 4.4, 0.64 if is_light else 0.56, 0.82, 185.0, Vector2(1.0, 0.32),
		0.0, Color(0.32, 0.54, 0.68), 1.0 if is_light else 0.0
	)
	_create_visual_plane(parent, "CloudSeaUpper", Vector3(0.0, -12.6, 6.0), Vector2(360.0, 360.0), cloud_upper_mat)
	if not is_light:
		var cloud_lower_mat := _get_cloud_shader_mat(
			"sky_cloud_lower",
			Color(0.86, 0.85, 0.82),
			Color(0.62, 0.75, 0.88),
			Color(0.32, 0.47, 0.70),
			Color(0.56, 0.70, 0.84),
			0.024, 3.1, 0.78, 0.90, 230.0, Vector2(-0.65, 0.75)
		)
		_create_visual_plane(parent, "CloudSeaLower", Vector3(0.0, -21.0, 8.0), Vector2(440.0, 440.0), cloud_lower_mat)

	if build_decor:
		if not is_light:
			# Stylized 3D cumulus cloud banks hugging the outer sky abyss for volumetric anime depth
			var cloud_bank_positions: Array[Vector3] = [
				Vector3(-36.0, -10.0, -20.0),
				Vector3(37.0, -9.4, -18.0),
				Vector3(-26.0, -11.0, 22.0),
				Vector3(28.0, -10.6, 21.0),
				Vector3(0.0, -11.6, -34.0),
			]
			for ci in cloud_bank_positions.size():
				var cp: Vector3 = cloud_bank_positions[ci]
				var bank := MB.build_cloud_puff(parent, cloud_puff_mat, cp, 2.6 + float(ci % 2) * 0.8, 4, float(ci) * 1.37)
				bank.name = "CumulusBank_%d" % ci
				bank.scale = Vector3(2.05, 0.78, 1.48)
		_merge_and_cache_decor(parent, stage_key)
	else:
		_attach_merged_decor(parent, stage_key)

static func _build_rooftop_stage(parent: Node3D) -> void:
	var is_light := _is_lightweight_renderer()
	var stage_key := "roof_gl" if is_light else "roof_fp"
	var build_decor := not _merged_decor_cache.has(stage_key)
	# Expanded 38m x 30m Calm Twilight Slate Rooftop — all 4 sides open for epic Ring-Outs!
	var roof_mat := _get_floor_shader_mat(1.0, ROOFTOP_HALF_X, ROOFTOP_HALF_Z, 0.0)
	var floor_body := _create_static_box_mat(
		parent,
		"MainFloor",
		Vector3(0.0, -0.75, 0.0),
		Vector3(ROOFTOP_HALF_X * 2.0, 1.5, ROOFTOP_HALF_Z * 2.0),
		roof_mat,
		false
	)

	var dark_steel_mat := _get_cached_metal_mat("roof_dark_steel", Color(0.22, 0.24, 0.31), 0.58, 0.42, Color(-1.0, 0.0, 0.0), 0.0)
	var slate_trim_mat := _get_cached_metal_mat("roof_slate_trim", Color(0.32, 0.34, 0.42), 0.48, 0.44, Color(-1.0, 0.0, 0.0), 0.0)
	var floor_pad_mat := _get_cached_toon_mat("roof_contact_pad", Color(0.10, 0.11, 0.15), Color(0.14, 0.15, 0.20), 0.0)
	var heli_amber_mat := _get_cached_toon_mat("roof_heli_paint_amber", Color(0.60, 0.49, 0.27), Color(0.68, 0.57, 0.34), 0.04)
	var heli_teal_mat := _get_cached_toon_mat("roof_heli_paint_teal", Color(0.28, 0.48, 0.56), Color(0.36, 0.56, 0.64), 0.04)
	var neon_cyan_mat := _get_cached_glow_mat("roof_neon_cyan", Color(0.28, 0.56, 0.66), 0.38)
	var neon_mag_mat := _get_cached_glow_mat("roof_neon_mag", Color(0.64, 0.30, 0.44), 0.36)
	var neon_amber_mat := _get_cached_glow_mat("roof_neon_amber", Color(0.72, 0.56, 0.28), 0.32)
	var beacon_red_mat := _get_cached_glow_mat("roof_beacon_red", Color(0.70, 0.24, 0.24), 0.40)
	var roof_concrete_mat := _get_rooftop_structure_shader_mat("roof_concrete_struct", Color(0.32, 0.34, 0.42), Color(0.20, 0.22, 0.29), 0.24)

	if build_decor:
		# Deep skyscraper tower body beneath rooftop + subtle perimeter trim rails
		var shaft := _create_visual_box_mat(floor_body, "TowerShaft", Vector3(0.0, -14.0, 0.0), Vector3(ROOFTOP_HALF_X * 1.92, 26.0, ROOFTOP_HALF_Z * 1.92), roof_concrete_mat)
		shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not is_light:
			for sx in [-ROOFTOP_HALF_X * 0.94, ROOFTOP_HALF_X * 0.94]:
				var fin := _create_visual_box_mat(floor_body, "TowerNeonFin_%d" % int(sx), Vector3(sx, -11.0, ROOFTOP_HALF_Z * 0.965), Vector3(0.36, 20.0, 0.18), neon_cyan_mat)
				fin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Flush outer perimeter rim light rails along cliff drop-offs (y = -0.025 world so zero collision interference)
		for sz_sign in [-1.0, 1.0]:
			var bar_ns := _create_visual_box_mat(floor_body, "EdgeRimNS_%d" % int(sz_sign), Vector3(0.0, 0.725, sz_sign * (ROOFTOP_HALF_Z + 0.03)), Vector3(ROOFTOP_HALF_X * 2.0 - 1.2, 0.06, 0.07), neon_cyan_mat)
			bar_ns.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for sx_sign in [-1.0, 1.0]:
			var bar_ew := _create_visual_box_mat(floor_body, "EdgeRimEW_%d" % int(sx_sign), Vector3(sx_sign * (ROOFTOP_HALF_X + 0.03), 0.725, 0.0), Vector3(0.07, 0.06, ROOFTOP_HALF_Z * 2.0 - 1.2), neon_mag_mat)
			bar_ew.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Helipad Center Ring + Matte Painted "H" Emblem (flattened flush so top_y < 0.025, zero glare!)
	var heli_disc_mat := _get_floor_shader_mat(1.0, ROOFTOP_HALF_X, ROOFTOP_HALF_Z, 1.0)
	var heli_disc := _create_visual_cylinder_mat(floor_body, "HelipadDisc", Vector3(0.0, 0.753, 0.0), 6.1, 6.1, 0.006, heli_disc_mat, 32)
	heli_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if build_decor:
		var heli_ring := _create_visual_torus_mat(floor_body, "HelipadRing", Vector3(0.0, 0.759, 0.0), 5.65, 5.98, heli_amber_mat)
		heli_ring.scale = Vector3(1.0, 0.12, 1.0)
		var heli_outer := _create_visual_torus_mat(floor_body, "HelipadOuterCyan", Vector3(0.0, 0.758, 0.0), 6.28, 6.44, heli_teal_mat)
		heli_outer.scale = Vector3(1.0, 0.11, 1.0)
		_create_visual_box_mat(floor_body, "HeliH_L", Vector3(-1.35, 0.756, 0.0), Vector3(0.54, 0.006, 3.6), heli_amber_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(floor_body, "HeliH_R", Vector3(1.35, 0.756, 0.0), Vector3(0.54, 0.006, 3.6), heli_amber_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(floor_body, "HeliH_M", Vector3(0.0, 0.756, 0.0), Vector3(2.8, 0.006, 0.54), heli_amber_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4 Corner Bumper Towers for Wall Bounces (Exact collision preserved!)
	for cx in [-ROOFTOP_HALF_X + 1.2, ROOFTOP_HALF_X - 1.2]:
		for cz in [-ROOFTOP_HALF_Z + 1.2, ROOFTOP_HALF_Z - 1.2]:
			var pil := _create_static_box_mat(parent, "CornerPillar_%d_%d" % [int(cx), int(cz)], Vector3(cx, 1.75, cz), Vector3(1.6, 3.5, 1.6), roof_concrete_mat, true)
			if build_decor:
				var band_mat := neon_mag_mat if (cx * cz > 0.0) else neon_cyan_mat
				_create_visual_box_mat(pil, "BaseCollar", Vector3(0.0, -1.66, 0.0), Vector3(1.82, 0.18, 1.82), dark_steel_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_create_visual_box_mat(pil, "NeonBandTop", Vector3(0.0, 1.32, 0.0), Vector3(1.68, 0.14, 1.68), band_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_create_visual_box_mat(pil, "NeonBandLow", Vector3(0.0, -0.85, 0.0), Vector3(1.66, 0.10, 1.66), neon_cyan_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for ox in [-0.79, 0.79]:
					for oz in [-0.79, 0.79]:
						_create_visual_box_mat(pil, "CornerStrip_%d_%d" % [int(ox * 10), int(oz * 10)], Vector3(ox, 0.15, oz), Vector3(0.06, 2.75, 0.06), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_create_visual_box_mat(pil, "CapFrame", Vector3(0.0, 1.82, 0.0), Vector3(1.80, 0.16, 1.80), dark_steel_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_create_visual_box_mat(pil, "CommsBox", Vector3(0.0, 2.08, 0.0), Vector3(0.95, 0.36, 0.95), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var ant := _create_visual_cylinder_mat(pil, "Antenna", Vector3(0.0, 3.25, 0.0), 0.035, 0.095, 2.4, slate_trim_mat, 8)
				ant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var beacon := _create_visual_sphere_mat(pil, "Beacon", Vector3(0.0, 4.50, 0.0), 0.16, beacon_red_mat)
				beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Two Solid Grounded Steel Helideck Pedestals (grounded at y=0.0 to top_y = 1.32m, zero ceiling overhang!)
	var dk_sz := Vector3(5.6, 1.32, 4.6)
	var deck_l := _create_static_box_mat(parent, "RoofDeckL", Vector3(-11.2, 0.66, -5.4), dk_sz, roof_concrete_mat, true)
	var deck_r := _create_static_box_mat(parent, "RoofDeckR", Vector3(11.2, 0.66, -5.4), dk_sz, roof_concrete_mat, true)
	for dk_col in [deck_l, deck_r]:
		_add_box_collider(dk_col, Vector3(0.0, -dk_sz.y * 0.5 + 0.09, 0.0), Vector3(dk_sz.x + 0.28, 0.18, dk_sz.z + 0.28))
	if build_decor:
		for dk_idx in 2:
			var dk: StaticBody3D = deck_l if dk_idx == 0 else deck_r
			var dk_accent := neon_cyan_mat if dk_idx == 0 else neon_mag_mat
			_build_rooftop_deck_supports(dk, 0.66, dk_sz, dark_steel_mat, slate_trim_mat, floor_pad_mat, dk_accent)

		# Exterior Holo-Banners fluttering on flanking comms pylons (outside 38m battle deck!)
		var holo_cyan_mat := _get_banner_shader_mat(
			"roof_holo_cyan",
			Color(0.28, 0.56, 0.68),
			Color(0.06, 0.08, 0.14),
			Color(0.76, 0.60, 0.28),
			Color(0.56, 0.72, 0.80),
			0.085, 2.9, 6.0, 1.0
		)
		var holo_mag_mat := _get_banner_shader_mat(
			"roof_holo_mag",
			Color(0.66, 0.30, 0.46),
			Color(0.08, 0.06, 0.13),
			Color(0.32, 0.58, 0.70),
			Color(0.76, 0.52, 0.64),
			0.085, 2.9, 6.0, 1.0
		)
		for side_v in [-1.0, 1.0]:
			var side_s: float = float(side_v)
			var px: float = side_s * 22.8
			var pz: float = -11.0
			var p_mat := holo_cyan_mat if side_s < 0.0 else holo_mag_mat
			var p_glow := neon_cyan_mat if side_s < 0.0 else neon_mag_mat
			var pylon := _create_visual_box_mat(parent, "ExtPylon_%d" % int(side_s), Vector3(px, -3.5, pz), Vector3(0.95, 13.5, 0.95), dark_steel_mat)
			pylon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var arm := _create_visual_box_mat(parent, "ExtArm_%d" % int(side_s), Vector3(px - side_s * 0.48, 2.85, pz), Vector3(1.75, 0.14, 0.14), slate_trim_mat)
			arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var cap_g := _create_visual_box_mat(parent, "ExtGlow_%d" % int(side_s), Vector3(px, 3.35, pz), Vector3(1.02, 0.16, 1.02), p_glow)
			cap_g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_build_tournament_banner(parent, "HoloBanner_%d" % int(side_s), Vector3(px - side_s * 0.90, 2.55, pz), 1.45, 3.65, 22.0 if side_s < 0.0 else -22.0, p_mat, p_glow)

		# Multi-Layer Tokyo Night Skyline (pushed outward cleanly for 38m x 30m ring-out visibility!)
		var skyline_mat := _get_skyline_shader_mat()
		var skyline_root := Node3D.new()
		skyline_root.name = "SkylineRoot"
		parent.add_child(skyline_root)
		var skyline: Array[Array] = [
			# Near/Mid dramatic Tokyo downtown towers + billboards
			[-46, -37, 8.6, 45, 8.6, 1], [-29, -42, 9.6, 56, 9.6, 2], [-11, -45, 10.6, 66, 10.6, 1], [9, -47, 9.6, 60, 9.6, 2],
			[29, -41, 10.4, 52, 9.6, 1], [47, -36, 8.6, 44, 8.6, 0], [-49, -8, 8.6, 40, 9.4, 2], [50, -6, 8.6, 42, 9.4, 1],
			[-46, 20, 9.0, 31, 8.6, 0], [46, 21, 9.0, 33, 8.6, 0], [-25, 36, 9.8, 24, 8.8, 0], [25, 36, 9.8, 24, 8.8, 0],
			[-11, 31, 7.8, 19, 7.8, 0], [11, 32, 7.8, 20, 7.8, 0], [0, 42, 9.8, 22, 8.8, 0], [-38, 40, 8.8, 22, 7.8, 0], [38, 40, 8.8, 22, 7.8, 0],
			# Far horizon mega-tower silhouette ring (Forward+ PC depth)
			[-64, -58, 12.5, 70, 11.5, 0], [-40, -65, 13.5, 78, 12.5, 1], [-19, -68, 14.5, 86, 13.0, 2], [3, -72, 15.0, 90, 13.5, 1],
			[24, -66, 13.5, 80, 12.5, 2], [48, -61, 12.5, 72, 11.5, 0], [66, -46, 11.5, 60, 11.0, 0], [-67, -30, 11.5, 58, 11.0, 0],
			[-64, 6, 11.0, 46, 10.5, 0], [65, 8, 11.0, 48, 10.5, 0],
		]
		var sky_limit := 17 if is_light else skyline.size()
		for i in sky_limit:
			var b: Array = skyline[i]
			var bx := float(b[0])
			var bz := float(b[1])
			var bw := float(b[2])
			var bh := float(b[3])
			var bd := float(b[4])
			var sign_type := int(b[5])
			var b_y := bh * 0.5 - 24.0
			var b_top_y := bh - 24.0
			var bldg := _create_visual_box_mat(skyline_root, "Skyscraper_%d" % i, Vector3(bx, b_y, bz), Vector3(bw, bh, bd), skyline_mat)
			bldg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# Stepped upper setback tier on taller towers (merged cleanly into same skyline_mat!)
			if bh >= 42.0:
				var tier_h := bh * 0.22
				var tier := _create_visual_box_mat(skyline_root, "SkySetback_%d" % i, Vector3(bx, b_top_y + tier_h * 0.5, bz), Vector3(bw * 0.66, tier_h, bd * 0.66), skyline_mat)
				tier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				b_top_y += tier_h
			var accent_mat := neon_mag_mat if (i % 3 == 0) else (neon_cyan_mat if (i % 3 == 1) else neon_amber_mat)
			var crown := _create_visual_box_mat(skyline_root, "SkyCrown_%d" % i, Vector3(bx, b_top_y + 1.4, bz), Vector3(bw * 0.48, 2.8, bd * 0.48), dark_steel_mat)
			crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var rg := _create_visual_box_mat(skyline_root, "SkyRoofGlow_%d" % i, Vector3(bx, b_top_y - 0.35, bz), Vector3(bw * 0.68 + 0.18, 0.32, bd * 0.68 + 0.18), accent_mat)
			rg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if bh >= 44.0:
				var spire := _create_visual_cylinder_mat(skyline_root, "SkySpire_%d" % i, Vector3(bx, b_top_y + 6.4, bz), 0.06, 0.22, 7.6, slate_trim_mat, 6)
				spire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var s_beacon := _create_visual_box_mat(skyline_root, "SkyBeacon_%d" % i, Vector3(bx, b_top_y + 10.3, bz), Vector3(0.44, 0.44, 0.44), beacon_red_mat)
				s_beacon.rotation_degrees = Vector3(0.0, 45.0, 0.0)
				s_beacon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if sign_type == 1:
				var board_pos := Vector3(bx + bw * 0.5 + 0.45, b_y + bh * 0.24, bz + bd * 0.25)
				var board := _create_visual_box_mat(skyline_root, "NeonBillboardV_%d" % i, board_pos, Vector3(0.28, 9.2, 2.2), dark_steel_mat)
				board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var glow_face := _create_visual_box_mat(skyline_root, "NeonGlowFace_%d" % i, board_pos, Vector3(0.34, 8.1, 1.70), neon_mag_mat if (i % 2 == 0) else neon_cyan_mat)
				glow_face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif sign_type == 2:
				var hboard_pos := Vector3(bx, b_top_y + 3.4, bz + bd * 0.35)
				var hboard := _create_visual_box_mat(skyline_root, "NeonBillboardH_%d" % i, hboard_pos, Vector3(bw * 0.96, 3.2, 0.35), dark_steel_mat)
				hboard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var hface := _create_visual_box_mat(skyline_root, "NeonHFace_%d" % i, hboard_pos + Vector3(0.0, 0.0, 0.14), Vector3(bw * 0.88, 2.45, 0.14), neon_cyan_mat if (i % 2 == 0) else neon_amber_mat)
				hface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Lower City Grid at y = -24.0 + calm twilight mist (skipped cloud pass on WebGL2 for FPS!)
	_create_visual_plane(parent, "LowerNeonCityGrid", Vector3(0.0, -24.0, 4.0), Vector2(340.0, 340.0), _make_city_grid_material())
	if not is_light:
		var twilight_mist_mat := _get_cloud_shader_mat(
			"rooftop_cloud_mist",
			Color(0.68, 0.42, 0.46),
			Color(0.36, 0.22, 0.38),
			Color(0.14, 0.11, 0.22),
			Color(0.24, 0.16, 0.28),
			0.036, 3.8, 0.48, 0.44, 180.0, Vector2(0.85, -0.45),
			0.22, Color(0.28, 0.50, 0.62)
		)
		_create_visual_plane(parent, "SunsetCloudMist", Vector3(0.0, -14.2, 6.0), Vector2(320.0, 320.0), twilight_mist_mat)
	if build_decor:
		_merge_and_cache_decor(parent, stage_key)
	else:
		_attach_merged_decor(parent, stage_key)

static func _build_closed_arena(parent: Node3D) -> void:
	var is_light := _is_lightweight_renderer()
	var stage_key := "closed_gl" if is_light else "closed_fp"
	var build_decor := not _merged_decor_cache.has(stage_key)

	# Calm mid-value tournament slate-sandstone & martial bronze palette so every fighter & VFX pops!
	var floor_mat := _get_closed_floor_shader_mat(0.0)
	var outer_med_mat := _get_closed_floor_shader_mat(1.0)
	var inner_med_mat := _get_closed_floor_shader_mat(2.0)
	var wall_stone_mat := _get_pillar_shader_mat("closed_wall_stone", 0.0, 12.0, 0.14, 0.10, Color(0.50, 0.49, 0.46), Color(0.30, 0.30, 0.32))
	var curb_stone_mat := _get_pillar_shader_mat("closed_curb_stone", 0.0, 10.0, 0.0, 0.04, Color(0.40, 0.42, 0.46), Color(0.24, 0.26, 0.30))
	var col_fluted_mat := _get_pillar_shader_mat("closed_col_fluted", 0.76, 14.0, 0.24, 0.08, Color(0.57, 0.55, 0.50), Color(0.36, 0.35, 0.35))
	var arch_stone_mat := _get_pillar_shader_mat("closed_arch_stone", 0.12, 10.0, 0.20, 0.06, Color(0.54, 0.52, 0.48), Color(0.34, 0.33, 0.34))
	var dark_stone_mat := _get_cached_toon_mat("closed_dark_stone", Color(0.25, 0.26, 0.30), Color(0.35, 0.37, 0.43), 0.06)
	var crowd_mat := _get_cached_toon_mat("closed_crowd_silhouette", Color(0.16, 0.18, 0.26), Color(0.24, 0.27, 0.36), 0.05)
	var crowd_warm_mat := _get_cached_toon_mat("closed_crowd_warm", Color(0.23, 0.20, 0.23), Color(0.31, 0.28, 0.32), 0.05)
	var gold_mat := _get_cached_metal_mat("col_gold", Color(0.74, 0.59, 0.28), 0.58, 0.48, Color(0.70, 0.56, 0.24), 0.02)
	var bronze_mat := _get_cached_metal_mat("col_bronze", Color(0.48, 0.36, 0.22), 0.64, 0.40, Color(-1.0, 0.0, 0.0), 0.0)
	var barrier_crystal_mat := _get_cached_glow_mat("closed_barrier_crystal", Color(0.30, 0.74, 0.90), 0.42)
	var banner_indigo_mat := _get_banner_shader_mat(
		"closed_banner_indigo",
		Color(0.18, 0.28, 0.52),
		Color(0.09, 0.13, 0.26),
		Color(0.80, 0.65, 0.30),
		Color(0.72, 0.82, 0.94),
		0.070, 2.3, 5.2, 0.0
	)
	var banner_crimson_mat := _get_banner_shader_mat(
		"banner_crimson_wind",
		Color(0.52, 0.14, 0.16),
		Color(0.26, 0.06, 0.09),
		Color(0.78, 0.62, 0.28),
		Color(0.86, 0.78, 0.60),
		0.075, 2.5, 5.4, 0.0
	)
	var barrier_field_mat := _get_barrier_shader_mat(
		"closed_south_barrier",
		Color(0.28, 0.78, 0.94),
		Color(0.92, 0.78, 0.42),
		0.60,
		CLOSED_HALF_X
	)

	# 1) Unobstructed 35m x 27m Tournament Floor (plus wider safety collider under all 4 walls!)
	var floor_body := _create_static_box_mat(
		parent,
		"MainFloor",
		Vector3(0.0, -0.75, 0.0),
		Vector3(CLOSED_HALF_X * 2.0, 1.5, CLOSED_HALF_Z * 2.0),
		floor_mat,
		false
	)
	_add_box_collider(
		floor_body,
		Vector3.ZERO,
		Vector3((CLOSED_HALF_X + CLOSED_WALL_THICKNESS) * 2.0, 1.5, (CLOSED_HALF_Z + CLOSED_WALL_THICKNESS) * 2.0)
	)

	# Central Martial Medallion (flush at top_y = 0.009 < 0.025, zero obstacle glare)
	var cro := _create_visual_cylinder_mat(floor_body, "CenterRingOuter", Vector3(0.0, 0.753, 0.0), 6.60, 6.60, 0.006, outer_med_mat, 32)
	cro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cri := _create_visual_cylinder_mat(floor_body, "CenterRingInner", Vector3(0.0, 0.756, 0.0), 4.45, 4.45, 0.006, inner_med_mat, 32)
	cri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2) Hermetic 4-Wall Invisible Physics Box (Thickness 4.0m >= 2.0m, Clear Height 26.0m above floor!)
	# Overlapping 4m x 4m solid corners guarantee 0% Ring-Out and exact +/-X, +/-Z vertical normals for wall_splat.
	var wall_t := CLOSED_WALL_THICKNESS
	var wall_full_h := CLOSED_WALL_HEIGHT + 1.5 # y = -1.5 .. +26.0
	var wall_cy := -1.5 + wall_full_h * 0.5
	var span_x := (CLOSED_HALF_X + wall_t) * 2.0
	var span_z := (CLOSED_HALF_Z + wall_t) * 2.0
	_create_invisible_static_box(parent, "NorthClosedWall", Vector3(0.0, wall_cy, -CLOSED_HALF_Z - wall_t * 0.5), Vector3(span_x, wall_full_h, wall_t))
	_create_invisible_static_box(parent, "SouthClosedWall", Vector3(0.0, wall_cy, CLOSED_HALF_Z + wall_t * 0.5), Vector3(span_x, wall_full_h, wall_t))
	_create_invisible_static_box(parent, "WestClosedWall", Vector3(-CLOSED_HALF_X - wall_t * 0.5, wall_cy, 0.0), Vector3(wall_t, wall_full_h, span_z))
	_create_invisible_static_box(parent, "EastClosedWall", Vector3(CLOSED_HALF_X + wall_t * 0.5, wall_cy, 0.0), Vector3(wall_t, wall_full_h, span_z))

	# 3) Heavy Stone Arena Walls on North (-Z), West (-X), East (+X) — inner faces flush at +/-17.5 & -13.5!
	# Only these 3 primary walls cast shadows (3 shadow meshes <= 6 budget).
	var vis_wall_h := 4.8
	var vis_wall_t := 1.6
	var north_vis := _create_visual_box_mat(
		parent,
		"NorthWallVisual",
		Vector3(0.0, vis_wall_h * 0.5, -CLOSED_HALF_Z - vis_wall_t * 0.5),
		Vector3(CLOSED_HALF_X * 2.0 + vis_wall_t * 2.0, vis_wall_h, vis_wall_t),
		wall_stone_mat
	)
	north_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var west_vis := _create_visual_box_mat(
		parent,
		"WestWallVisual",
		Vector3(-CLOSED_HALF_X - vis_wall_t * 0.5, vis_wall_h * 0.5, 0.0),
		Vector3(vis_wall_t, vis_wall_h, CLOSED_HALF_Z * 2.0),
		wall_stone_mat
	)
	west_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var east_vis := _create_visual_box_mat(
		parent,
		"EastWallVisual",
		Vector3(CLOSED_HALF_X + vis_wall_t * 0.5, vis_wall_h * 0.5, 0.0),
		Vector3(vis_wall_t, vis_wall_h, CLOSED_HALF_Z * 2.0),
		wall_stone_mat
	)
	east_vis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	# 4) South (+Z, Camera Side) Zero-Occlusion Boundary: Low 0.30m Stone Curb + 0.60m Translucent Barrier Ribbon!
	var south_curb_h := 0.30
	var south_curb := _create_visual_box_mat(
		parent,
		"SouthCurbVisual",
		Vector3(0.0, south_curb_h * 0.5, CLOSED_HALF_Z + 0.45),
		Vector3(CLOSED_HALF_X * 2.0 + 1.6, south_curb_h, 0.90),
		curb_stone_mat
	)
	south_curb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var south_barrier := MeshInstance3D.new()
	south_barrier.name = "SouthBarrierField"
	south_barrier.position = Vector3(0.0, south_curb_h + 0.30, CLOSED_HALF_Z + 0.04)
	south_barrier.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	south_barrier.mesh = _get_quad_mesh(Vector2(CLOSED_HALF_X * 2.0, 0.60))
	south_barrier.material_override = barrier_field_mat
	parent.add_child(south_barrier)

	# 5) Merged Static Tournament Architecture (Pilasters, Grand Gate, Banners, Stepped Grandstands & Crowd!)
	if build_decor:
		# Floor medallion rings + flush wall-bounce boundary frame strips on the ground
		var c_gold_outer := _create_visual_torus_mat(floor_body, "ClosedMedallionOuter", Vector3(0.0, 0.759, 0.0), 6.46, 6.66, gold_mat)
		c_gold_outer.scale = Vector3(1.0, 0.12, 1.0)
		var c_jade_mid := _create_visual_torus_mat(floor_body, "ClosedMedallionMid", Vector3(0.0, 0.760, 0.0), 4.36, 4.50, barrier_crystal_mat)
		c_jade_mid.scale = Vector3(1.0, 0.10, 1.0)
		var c_gold_inner := _create_visual_torus_mat(floor_body, "ClosedMedallionInner", Vector3(0.0, 0.761, 0.0), 2.10, 2.24, gold_mat)
		c_gold_inner.scale = Vector3(1.0, 0.12, 1.0)

		var inset := 0.32
		var strip_w := 0.22
		var strip_y := 0.754
		_create_visual_box_mat(floor_body, "BoundStripN", Vector3(0.0, strip_y, -CLOSED_HALF_Z + inset), Vector3(CLOSED_HALF_X * 2.0 - inset * 2.0, 0.008, strip_w), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(floor_body, "BoundStripS", Vector3(0.0, strip_y, CLOSED_HALF_Z - 0.26), Vector3(CLOSED_HALF_X * 2.0 - inset * 2.0, 0.008, 0.16), barrier_crystal_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(floor_body, "BoundStripW", Vector3(-CLOSED_HALF_X + inset, strip_y, 0.0), Vector3(strip_w, 0.008, CLOSED_HALF_Z * 2.0 - inset * 2.0), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(floor_body, "BoundStripE", Vector3(CLOSED_HALF_X - inset, strip_y, 0.0), Vector3(strip_w, 0.008, CLOSED_HALF_Z * 2.0 - inset * 2.0), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Heavy molded stone cornices, gold trim frieze & cerulean barrier energy conduits on N/W/E walls
		var nw_z := -CLOSED_HALF_Z - vis_wall_t * 0.5
		_create_visual_box_mat(parent, "NorthCornice", Vector3(0.0, vis_wall_h + 0.14, nw_z + 0.06), Vector3(CLOSED_HALF_X * 2.0 + vis_wall_t * 2.0 + 0.35, 0.28, vis_wall_t + 0.36), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "NorthBaseKick", Vector3(0.0, 0.22, -CLOSED_HALF_Z - 0.04), Vector3(CLOSED_HALF_X * 2.0, 0.44, 0.10), dark_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "NorthGoldBand", Vector3(0.0, vis_wall_h - 0.32, -CLOSED_HALF_Z - 0.02), Vector3(CLOSED_HALF_X * 2.0, 0.14, 0.08), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "NorthBarrierRail", Vector3(0.0, vis_wall_h - 0.10, -CLOSED_HALF_Z - 0.02), Vector3(CLOSED_HALF_X * 2.0, 0.09, 0.08), barrier_crystal_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "NorthMidBelt", Vector3(0.0, 2.40, -CLOSED_HALF_Z - 0.04), Vector3(CLOSED_HALF_X * 2.0, 0.20, 0.10), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Flush masonry wall bay reliefs & stone pilasters along North inner wall face
		for nbx in [-14.8, -8.8, 8.8, 14.8]:
			_create_visual_box_mat(parent, "NorthBayFrame_%d" % int(nbx * 10), Vector3(nbx, 2.35, -CLOSED_HALF_Z - 0.03), Vector3(3.8, 2.90, 0.08), dark_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(parent, "NorthBayInner_%d" % int(nbx * 10), Vector3(nbx, 2.35, -CLOSED_HALF_Z - 0.015), Vector3(3.35, 2.45, 0.06), wall_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		for side_sign in [-1.0, 1.0]:
			var s_tag := "West" if side_sign < 0.0 else "East"
			var wx: float = side_sign * (CLOSED_HALF_X + vis_wall_t * 0.5)
			var inner_x: float = side_sign * (CLOSED_HALF_X + 0.02)
			# Stop side cornice cleanly 6cm north of South edge so zero opaque vertex crosses z = +13.5!
			_create_visual_box_mat(parent, "%sCornice" % s_tag, Vector3(wx - side_sign * 0.06, vis_wall_h + 0.14, -0.06), Vector3(vis_wall_t + 0.36, 0.28, CLOSED_HALF_Z * 2.0 - 0.12), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(parent, "%sBaseKick" % s_tag, Vector3(side_sign * (CLOSED_HALF_X + 0.04), 0.22, 0.0), Vector3(0.10, 0.44, CLOSED_HALF_Z * 2.0), dark_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(parent, "%sGoldBand" % s_tag, Vector3(inner_x, vis_wall_h - 0.32, 0.0), Vector3(0.08, 0.14, CLOSED_HALF_Z * 2.0), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(parent, "%sBarrierRail" % s_tag, Vector3(inner_x, vis_wall_h - 0.10, 0.0), Vector3(0.08, 0.09, CLOSED_HALF_Z * 2.0), barrier_crystal_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(parent, "%sMidBelt" % s_tag, Vector3(side_sign * (CLOSED_HALF_X + 0.04), 2.40, 0.0), Vector3(0.10, 0.20, CLOSED_HALF_Z * 2.0), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for sbz in [-10.1, -3.35, 3.35, 10.1]:
				_create_visual_box_mat(parent, "%sBayFrame_%d" % [s_tag, int(sbz * 10)], Vector3(side_sign * (CLOSED_HALF_X + 0.03), 2.35, sbz), Vector3(0.08, 2.90, 4.2), dark_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_create_visual_box_mat(parent, "%sBayInner_%d" % [s_tag, int(sbz * 10)], Vector3(side_sign * (CLOSED_HALF_X + 0.015), 2.35, sbz), Vector3(0.06, 2.45, 3.75), wall_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Sculpted Wall Pilasters & Upper Parapet Colonnade + Barrier Emitter Crystals along N/W/E walls!
		var pillar_shard := _get_cached_shard("closed_pillar_shard", 1.15, 0.28, 6, 0.34)
		var north_pil_xs: Array[float] = [-17.95, -11.8, -5.8, 5.8, 11.8, 17.95]
		for px in north_pil_xs:
			var is_gate_pair := absf(absf(px) - 5.8) < 0.3
			if is_gate_pair:
				_build_fluted_column(parent, "ClosedNorthCol_%d" % int(px * 10), Vector3(px, 0.0, -CLOSED_HALF_Z - 0.55), 6.5, 0.54, false, true, col_fluted_mat, arch_stone_mat, gold_mat, barrier_crystal_mat)
			else:
				# Carved flush vertical buttress pier on lower wall + rising fluted parapet pillar atop cornice!
				_create_visual_box_mat(parent, "ClosedNorthPier_%d" % int(px * 10), Vector3(px, vis_wall_h * 0.5, -CLOSED_HALF_Z - 0.20), Vector3(1.05, vis_wall_h + 0.08, 0.44), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_build_fluted_column(parent, "ClosedNorthTopCol_%d" % int(px * 10), Vector3(px, vis_wall_h + 0.14, -CLOSED_HALF_Z - 0.65), 2.05, 0.40, false, true, col_fluted_mat, arch_stone_mat, gold_mat, barrier_crystal_mat)

		# Grand North Triumphal Tournament Gate Arch + Golden Crest Plaque + Fluttering Banners
		_build_stone_arch(parent, "ClosedNorthGateArch", -5.8, 5.8, -CLOSED_HALF_Z - 0.55, 6.25, 3.15, 0.44, arch_stone_mat, gold_mat, 0.0)
		_create_visual_box_mat(parent, "NorthCrestBack", Vector3(0.0, 2.75, -CLOSED_HALF_Z - 0.06), Vector3(3.10, 1.85, 0.14), dark_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "NorthCrestFrame", Vector3(0.0, 2.75, -CLOSED_HALF_Z - 0.04), Vector3(2.80, 1.55, 0.12), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "NorthCrestInlay", Vector3(0.0, 2.75, -CLOSED_HALF_Z - 0.02), Vector3(2.35, 1.15, 0.10), wall_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var crest_diamond := _create_visual_box_mat(parent, "NorthCrestCore", Vector3(0.0, 2.75, -CLOSED_HALF_Z - 0.01), Vector3(0.72, 0.72, 0.09), barrier_crystal_mat)
		crest_diamond.rotation_degrees = Vector3(0.0, 0.0, 45.0)
		crest_diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		for bx in [-14.8, -8.8, 8.8, 14.8]:
			_build_tournament_banner(parent, "ClosedNorthBanner_%d" % int(bx * 10), Vector3(bx, 4.45, -CLOSED_HALF_Z - 0.02), 1.18, 2.55, 0.0, banner_indigo_mat, gold_mat)
		for bx_g in [-5.8, 5.8]:
			_build_tournament_banner(parent, "ClosedGateBanner_%d" % int(bx_g * 10), Vector3(bx_g, 5.85, -CLOSED_HALF_Z - 0.02), 1.02, 2.75, 0.0, banner_crimson_mat, gold_mat)

		for side_sign in [-1.0, 1.0]:
			var s_tag := "West" if side_sign < 0.0 else "East"
			var col_x: float = side_sign * (CLOSED_HALF_X + 0.65)
			for pz in [-6.75, 0.0, 6.75]:
				_create_visual_box_mat(parent, "Closed%sPier_%d" % [s_tag, int(pz * 10)], Vector3(side_sign * (CLOSED_HALF_X + 0.20), vis_wall_h * 0.5, pz), Vector3(0.44, vis_wall_h + 0.08, 1.05), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_build_fluted_column(parent, "Closed%sCol_%d" % [s_tag, int(pz * 10)], Vector3(col_x, vis_wall_h + 0.14, pz), 1.95, 0.40, false, true, col_fluted_mat, arch_stone_mat, gold_mat, barrier_crystal_mat)
			for bz in [-10.1, -3.35, 3.35, 10.1]:
				var b_yaw: float = 90.0 if side_sign < 0.0 else -90.0
				_build_tournament_banner(parent, "Closed%sBanner_%d" % [s_tag, int(bz * 10)], Vector3(side_sign * (CLOSED_HALF_X + 0.02), 4.45, bz), 1.12, 2.45, b_yaw, banner_indigo_mat, gold_mat)

		# South Low Curb Trim + Compact SW/SE Corner Barrier Emitter Pylons (strictly outside |x| <= 17.5!)
		_create_visual_box_mat(parent, "SouthCurbGoldLip", Vector3(0.0, south_curb_h + 0.008, CLOSED_HALF_Z + 0.16), Vector3(CLOSED_HALF_X * 2.0 + 0.2, 0.016, 0.12), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for sx in [-1.0, 1.0]:
			var tag := "SW" if sx < 0.0 else "SE"
			var px: float = sx * (CLOSED_HALF_X + 0.65)
			var pz: float = CLOSED_HALF_Z + 0.45
			_create_visual_box_mat(parent, "Closed%sPylonBase" % tag, Vector3(px, 0.36, pz), Vector3(1.15, 0.72, 1.15), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(parent, "Closed%sPylonCap" % tag, Vector3(px, 0.78, pz), Vector3(0.88, 0.14, 0.88), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			MB.add_mesh(parent, pillar_shard, barrier_crystal_mat, Vector3(px, 0.88, pz), Vector3(0.0, 20.0, 0.0), Vector3(0.75, 0.70, 0.75))

		# 6) Stepped Amphitheater Grandstands & Organic 2-Tone Spectator Silhouettes behind N/W/E walls (ZERO ceiling/roof!)
		var tier_defs: Array[Dictionary] = [
			{"off": 2.8, "y": 5.25, "h": 1.30, "d": 2.4},
			{"off": 5.2, "y": 6.55, "h": 1.30, "d": 2.4},
			{"off": 7.6, "y": 7.85, "h": 1.40, "d": 2.6},
		]
		var crowd_rng := RandomNumberGenerator.new()
		crowd_rng.seed = 20261203
		for ti in tier_defs.size():
			var td: Dictionary = tier_defs[ti]
			var off: float = float(td["off"])
			var ty: float = float(td["y"])
			var th: float = float(td["h"])
			var td_w: float = float(td["d"])
			var tier_mat: Material = dark_stone_mat if (ti % 2 == 0) else wall_stone_mat
			var north_len: float = (CLOSED_HALF_X + vis_wall_t + off + td_w * 0.5) * 2.0
			var side_len: float = CLOSED_HALF_Z * 2.0 + vis_wall_t + off

			# North Grandstand Tier + Aisle Stair Dividers
			var nz: float = -CLOSED_HALF_Z - vis_wall_t - off + td_w * 0.5
			_create_visual_box_mat(parent, "NorthTier_%d" % ti, Vector3(0.0, ty - th * 0.5, nz), Vector3(north_len, th, td_w), tier_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(parent, "NorthTierLip_%d" % ti, Vector3(0.0, ty + 0.04, nz + td_w * 0.5 - 0.14), Vector3(north_len, 0.12, 0.28), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for aisle_x in [-9.2, 0.0, 9.2]:
				_create_visual_box_mat(parent, "NorthAisle_%d_%d" % [ti, int(aisle_x)], Vector3(aisle_x, ty + 0.06, nz), Vector3(1.55, 0.14, td_w), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			# West & East Grandstand Tiers
			for side_sign in [-1.0, 1.0]:
				var s_tag := "West" if side_sign < 0.0 else "East"
				var sx_pos: float = side_sign * (CLOSED_HALF_X + vis_wall_t + off - td_w * 0.5)
				var side_cz: float = -(vis_wall_t + off) * 0.5
				_create_visual_box_mat(parent, "%sTier_%d" % [s_tag, ti], Vector3(sx_pos, ty - th * 0.5, side_cz), Vector3(td_w, th, side_len), tier_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_create_visual_box_mat(parent, "%sTierLip_%d" % [s_tag, ti], Vector3(sx_pos - side_sign * (td_w * 0.5 - 0.14), ty + 0.04, side_cz), Vector3(0.28, 0.12, side_len), arch_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			# Organic 2-Tone Anime Spectator Silhouettes (varied heights/shoulders/leans, aisle gaps!)
			var crowd_step := 2.15 if is_light else 1.48
			var n_count := int(floor((CLOSED_HALF_X * 2.0 + 4.0) / crowd_step))
			for ci in n_count:
				var cx: float = -(CLOSED_HALF_X + 2.0) + float(ci) * crowd_step + crowd_rng.randf_range(-0.26, 0.26)
				if absf(cx) < 1.15 or absf(absf(cx) - 9.2) < 1.05 or crowd_rng.randf() < 0.20:
					continue
				var ch_h: float = crowd_rng.randf_range(0.70, 1.06)
				var sh_w: float = crowd_rng.randf_range(0.46, 0.64)
				var cmat: Material = crowd_mat if crowd_rng.randf() < 0.60 else crowd_warm_mat
				var lean_z: float = crowd_rng.randf_range(-9.0, 9.0)
				var torso := _create_visual_box_mat(parent, "CrowdNT_%d_%d" % [ti, ci], Vector3(cx, ty + ch_h * 0.42, nz + crowd_rng.randf_range(-0.22, 0.22)), Vector3(sh_w, ch_h * 0.68, 0.34), cmat)
				torso.rotation_degrees = Vector3(0.0, crowd_rng.randf_range(-14.0, 14.0), lean_z)
				torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var head := _create_visual_sphere_mat(parent, "CrowdNH_%d_%d" % [ti, ci], Vector3(cx, ty + ch_h * 0.88, torso.position.z), crowd_rng.randf_range(0.18, 0.22), cmat)
				head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

			var s_count := int(floor((CLOSED_HALF_Z * 2.0 - 2.0) / crowd_step))
			for side_sign in [-1.0, 1.0]:
				var sx_crowd: float = side_sign * (CLOSED_HALF_X + vis_wall_t + off - td_w * 0.5)
				for ci in s_count:
					var cz: float = -(CLOSED_HALF_Z - 1.0) + float(ci) * crowd_step + crowd_rng.randf_range(-0.26, 0.26)
					if absf(cz) < 1.05 or crowd_rng.randf() < 0.24:
						continue
					var ch_h: float = crowd_rng.randf_range(0.70, 1.04)
					var sh_w: float = crowd_rng.randf_range(0.46, 0.62)
					var cmat: Material = crowd_mat if crowd_rng.randf() < 0.60 else crowd_warm_mat
					var torso := _create_visual_box_mat(parent, "CrowdST_%d_%d_%d" % [int(side_sign + 2), ti, ci], Vector3(sx_crowd + crowd_rng.randf_range(-0.22, 0.22), ty + ch_h * 0.42, cz), Vector3(0.34, ch_h * 0.68, sh_w), cmat)
					torso.rotation_degrees = Vector3(crowd_rng.randf_range(-8.0, 8.0), crowd_rng.randf_range(-14.0, 14.0), 0.0)
					torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var head := _create_visual_sphere_mat(parent, "CrowdSH_%d_%d_%d" % [int(side_sign + 2), ti, ci], Vector3(torso.position.x, ty + ch_h * 0.88, cz), crowd_rng.randf_range(0.18, 0.22), cmat)
					head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Outer Stadium Back Parapet Wall + Tall Open-Air Flagpoles (North, West, East)
		var back_off := 9.2
		var back_h := 2.4
		var back_y := 7.85 + back_h * 0.5
		var back_n_len := (CLOSED_HALF_X + vis_wall_t + back_off) * 2.0
		_create_visual_box_mat(parent, "StadiumBackN", Vector3(0.0, back_y, -CLOSED_HALF_Z - vis_wall_t - back_off), Vector3(back_n_len, back_h, 1.2), wall_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for side_sign in [-1.0, 1.0]:
			var s_tag := "West" if side_sign < 0.0 else "East"
			var bx_out: float = side_sign * (CLOSED_HALF_X + vis_wall_t + back_off)
			var back_s_len := CLOSED_HALF_Z * 2.0 + vis_wall_t + back_off
			_create_visual_box_mat(parent, "StadiumBack%s" % s_tag, Vector3(bx_out, back_y, -(vis_wall_t + back_off) * 0.5), Vector3(1.2, back_h, back_s_len), wall_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		# Open-air stadium flagpoles crowning the back rim (sky stays 100% open!)
		var pole_top_y := 7.85 + back_h
		for fx in [-21.0, -10.5, 0.0, 10.5, 21.0]:
			var fz := -CLOSED_HALF_Z - vis_wall_t - back_off
			_create_visual_cylinder_mat(parent, "RimPoleN_%d" % int(fx), Vector3(fx, pole_top_y + 2.4, fz), 0.07, 0.11, 4.8, bronze_mat, 8).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_sphere_mat(parent, "RimFinialN_%d" % int(fx), Vector3(fx, pole_top_y + 4.9, fz), 0.22, gold_mat)
			_build_tournament_banner(parent, "RimFlagN_%d" % int(fx), Vector3(fx, pole_top_y + 4.3, fz + 0.18), 0.95, 2.35, 0.0, banner_crimson_mat if absf(fx) < 1.0 else banner_indigo_mat, gold_mat)

		# Grounded Lower Citadel Terrace Skirt & Stepped Stone South Promenade (all strictly below y = 0.0!)
		_create_visual_box_mat(parent, "ClosedOuterPlinth", Vector3(0.0, -2.6, -2.5), Vector3(CLOSED_HALF_X * 2.0 + 26.0, 3.6, CLOSED_HALF_Z * 2.0 + 28.0), dark_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "SouthPromenadeStep1", Vector3(0.0, -0.22, CLOSED_HALF_Z + 2.35), Vector3(CLOSED_HALF_X * 2.0 + 12.0, 0.44, 3.0), curb_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "SouthPromenadeStep2", Vector3(0.0, -0.62, CLOSED_HALF_Z + 5.8), Vector3(CLOSED_HALF_X * 2.0 + 16.0, 0.56, 4.8), wall_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "SouthPromenadeTrim", Vector3(0.0, -0.01, CLOSED_HALF_Z + 3.72), Vector3(CLOSED_HALF_X * 2.0 + 11.4, 0.04, 0.18), bronze_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(parent, "SouthOuterTerrace", Vector3(0.0, -1.10, CLOSED_HALF_Z + 12.5), Vector3(CLOSED_HALF_X * 2.0 + 22.0, 0.90, 12.0), dark_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Calm Distant Cloud-Sea far below the elevated martial citadel
	var cloud_closed_mat := _get_cloud_shader_mat(
		"closed_cloud_sea_" + ("gl" if is_light else "fp"),
		Color(0.90, 0.87, 0.82),
		Color(0.70, 0.77, 0.85),
		Color(0.38, 0.49, 0.66),
		Color(0.60, 0.69, 0.78),
		0.032, 4.0, 0.62 if is_light else 0.56, 0.78, 190.0, Vector2(0.85, 0.28),
		0.0, Color(0.32, 0.54, 0.68), 1.0 if is_light else 0.0
	)
	_create_visual_plane(parent, "CloudSeaUpper", Vector3(0.0, -14.5, 4.0), Vector2(360.0, 360.0), cloud_closed_mat)

	if build_decor:
		_merge_and_cache_decor(parent, stage_key)
	else:
		_attach_merged_decor(parent, stage_key)

# ==============================================================================
# SCULPTED ANIME ARCHITECTURE BUILDERS (Columns, Curved Arches, Banners, Daises, Islands)
# ==============================================================================

static func _build_fluted_column(
	parent: Node3D,
	name_prefix: String,
	base_pos: Vector3,
	height: float,
	radius: float,
	broken: bool,
	add_brazier: bool,
	col_mat: Material,
	plinth_mat: Material,
	gold_mat: Material,
	crystal_mat: Material
) -> Node3D:
	var root := Node3D.new()
	root.name = name_prefix
	root.position = base_pos
	parent.add_child(root)

	# 1) Tiered square stone plinth base + molded torus collar
	var p1 := _create_visual_box_mat(root, "PlinthBot", Vector3(0.0, 0.18, 0.0), Vector3(radius * 2.85, 0.36, radius * 2.85), plinth_mat)
	p1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var p2 := _create_visual_box_mat(root, "PlinthTop", Vector3(0.0, 0.44, 0.0), Vector3(radius * 2.35, 0.22, radius * 2.35), plinth_mat)
	p2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var base_ring := _create_visual_torus_mat(root, "BaseMolding", Vector3(0.0, 0.60, 0.0), radius * 0.88, radius * 1.18, gold_mat)
	base_ring.scale = Vector3(1.0, 0.55, 1.0)

	# 2) Fluted travertine shaft (slight classical entasis taper from bottom to top!)
	var shaft_h := maxf(0.8, height - 0.95)
	var shaft := _create_visual_cylinder_mat(root, "FlutedShaft", Vector3(0.0, 0.56 + shaft_h * 0.5, 0.0), radius * 0.88, radius * 1.02, shaft_h, col_mat, 20)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var top_y := 0.56 + shaft_h
	if broken:
		# Weathered broken jagged stone fracture cap
		var chip := _create_visual_cylinder_mat(root, "BrokenCrown", Vector3(0.0, top_y + 0.14, 0.0), radius * 0.42, radius * 0.88, 0.44, col_mat, 7)
		chip.rotation_degrees = Vector3(14.0, 28.0, -11.0)
		chip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		# 3) Carved flared temple capital (golden neck ring + echinus + broad square abacus)
		var neck_ring := _create_visual_torus_mat(root, "CapGoldRing", Vector3(0.0, top_y - 0.04, 0.0), radius * 0.84, radius * 1.08, gold_mat)
		neck_ring.scale = Vector3(1.0, 0.52, 1.0)
		var echinus := _create_visual_cylinder_mat(root, "CapEchinus", Vector3(0.0, top_y + 0.16, 0.0), radius * 1.24, radius * 0.88, 0.30, plinth_mat, 16)
		echinus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var abacus := _create_visual_box_mat(root, "CapAbacus", Vector3(0.0, top_y + 0.38, 0.0), Vector3(radius * 2.72, 0.22, radius * 2.72), plinth_mat)
		abacus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		if add_brazier:
			# Sculpted golden sky-lantern chalice + glowing faceted wind-crystal flame!
			var bowl := _create_visual_cylinder_mat(root, "ChaliceBowl", Vector3(0.0, top_y + 0.62, 0.0), radius * 0.92, radius * 0.44, 0.32, gold_mat, 12)
			bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var flame_shard := _get_cached_shard("col_flame_shard", 0.78, 0.24, 6, 0.32)
			MB.add_mesh(root, flame_shard, crystal_mat, Vector3(0.0, top_y + 0.68, 0.0), Vector3(0.0, 22.0, 0.0))

	return root

static func _build_stone_arch(
	parent: Node3D,
	node_name: String,
	start_x: float,
	end_x: float,
	z_pos: float,
	spring_y: float,
	rise_h: float,
	thickness: float,
	stone_mat: Material,
	gold_mat: Material,
	rot_y_deg: float
) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = Vector3((start_x + end_x) * 0.5, spring_y, z_pos)
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	var half_span := absf(end_x - start_x) * 0.5
	var arch_key := "arch_%.2f_%.2f_%.2f" % [half_span, rise_h, thickness]
	var arch_mesh: ArrayMesh = _mesh_cache.get(arch_key, null)
	if arch_mesh == null:
		var pts := PackedVector3Array()
		var rads := PackedFloat32Array()
		var segs := 14
		for i in segs + 1:
			var t := float(i) / float(segs)
			var ang := PI * (1.0 - t)
			pts.append(Vector3(cos(ang) * half_span, sin(ang) * rise_h, 0.0))
			# Slightly thicker at springings and apex for classical stone weight
			var r_mod := 1.08 - 0.14 * sin(t * PI)
			rads.append(thickness * r_mod)
		arch_mesh = MB.build_lofted_tube(pts, rads, 8, true, true, Vector2(0.85, 1.15))
		_mesh_cache[arch_key] = arch_mesh

	MB.add_mesh(root, arch_mesh, stone_mat, Vector3.ZERO)

	# Golden inner arch soffit inlay rib
	var trim_key := "arch_trim_%.2f_%.2f" % [half_span, rise_h]
	var trim_mesh: ArrayMesh = _mesh_cache.get(trim_key, null)
	if trim_mesh == null:
		var tpts := PackedVector3Array()
		var trads := PackedFloat32Array()
		var tsegs := 14
		for i in tsegs + 1:
			var t := float(i) / float(tsegs)
			var ang := PI * (1.0 - t)
			tpts.append(Vector3(cos(ang) * (half_span - thickness * 0.62), sin(ang) * (rise_h - thickness * 0.58), 0.0))
			trads.append(thickness * 0.22)
		trim_mesh = MB.build_lofted_tube(tpts, trads, 6, true, true)
		_mesh_cache[trim_key] = trim_mesh
	MB.add_mesh(root, trim_mesh, gold_mat, Vector3.ZERO)

	# Sculpted protruding keystone & top crown frieze ornament
	var keystone := _create_visual_box_mat(root, "Keystone", Vector3(0.0, rise_h + 0.08, 0.0), Vector3(thickness * 1.45, thickness * 2.15, thickness * 2.35), stone_mat)
	keystone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var key_gold := _create_visual_box_mat(root, "KeystoneCrest", Vector3(0.0, rise_h + 0.08, thickness * 1.12), Vector3(thickness * 0.85, thickness * 1.35, 0.10), gold_mat)
	key_gold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	return root

static func _build_tournament_banner(
	parent: Node3D,
	node_name: String,
	attach_pos: Vector3,
	width: float,
	length: float,
	rot_y_deg: float,
	fabric_mat: Material,
	gold_mat: Material
) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position = attach_pos
	root.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(root)

	# Crossbar rod with pinned finial clasp (cloth UV.y=0 stays fixed at rod while hem waves freely!)
	var rod := _create_visual_cylinder_mat(root, "BannerRod", Vector3(0.0, 0.28, 0.0), 0.045, 0.045, width + 0.34, gold_mat, 10)
	rod.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clasp := _create_visual_box_mat(root, "BannerTopClasp", Vector3(0.0, 0.24, 0.0), Vector3(width * 0.30, 0.11, 0.09), gold_mat)
	clasp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Sculpted billowing pleated cloth using MB.build_curved_cape (8x8 subdivs for smooth vertex waves)
	var cape_key := "banner_8x8_%.2f_%.2f" % [width, length]
	var cloth_mesh: ArrayMesh = _mesh_cache.get(cape_key, null)
	if cloth_mesh == null:
		cloth_mesh = MB.build_curved_cape(width, width * 0.74, length, 0.05, 0.20, 8, 8, 0.028)
		_mesh_cache[cape_key] = cloth_mesh
	MB.add_mesh(root, cloth_mesh, fabric_mat, Vector3.ZERO)

	return root

static func _build_floating_dais_details(
	plat_body: StaticBody3D,
	world_pos: Vector3,
	sz: Vector3,
	gold_mat: Material,
	bronze_mat: Material,
	stone_mat: Material,
	col_mat: Material,
	floor_pad_mat: Material,
	cornice_mat: Material = null
) -> void:
	var cap_stone_mat := cornice_mat if cornice_mat != null else stone_mat
	var floor_local_y := -world_pos.y
	var top_local_y := sz.y * 0.5

	# 1) Grounded 2-tier stepped stone plinth wrapping the solid pedestal perimeter
	_create_visual_box_mat(plat_body, "DaisFloorPad", Vector3(0.0, floor_local_y + 0.006, 0.0), Vector3(sz.x + 0.96, 0.012, sz.z + 0.96), floor_pad_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "PlinthStep1", Vector3(0.0, floor_local_y + 0.18, 0.0), Vector3(sz.x + 0.80, 0.36, sz.z + 0.80), stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "PlinthStep1Lip", Vector3(0.0, floor_local_y + 0.35, 0.0), Vector3(sz.x + 0.84, 0.04, sz.z + 0.84), cap_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "PlinthStep2", Vector3(0.0, floor_local_y + 0.54, 0.0), Vector3(sz.x + 0.40, 0.36, sz.z + 0.40), stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "PlinthBronzeBand", Vector3(0.0, floor_local_y + 0.72, 0.0), Vector3(sz.x + 0.44, 0.05, sz.z + 0.44), bronze_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2) Corner stone buttresses, top cornice coping, and golden frieze molding
	var pil_h := maxf(0.24, sz.y - 0.86)
	var pil_y := floor_local_y + 0.74 + pil_h * 0.5
	for px in [-sz.x * 0.5 + 0.18, sz.x * 0.5 - 0.18]:
		for pz in [-sz.z * 0.5 + 0.18, sz.z * 0.5 - 0.18]:
			_create_visual_box_mat(plat_body, "DaisButtress_%d_%d" % [int(px * 10), int(pz * 10)], Vector3(px, pil_y, pz), Vector3(0.46, pil_h, 0.46), stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_create_visual_box_mat(plat_body, "DaisGoldFrieze", Vector3(0.0, top_local_y - 0.19, 0.0), Vector3(sz.x + 0.08, 0.07, sz.z + 0.08), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "DaisFascia", Vector3(0.0, top_local_y - 0.08, 0.0), Vector3(sz.x + 0.18, 0.16, sz.z + 0.18), cap_stone_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3) Crisp inlaid golden perimeter border strips on top face + low sculpted corner bollards
	var strip_y := top_local_y + 0.012
	var strip_t := 0.14
	var strip_h := 0.024
	_create_visual_box_mat(plat_body, "GoldTrimN", Vector3(0.0, strip_y, -sz.z * 0.5 + strip_t * 0.5), Vector3(sz.x, strip_h, strip_t), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "GoldTrimS", Vector3(0.0, strip_y, sz.z * 0.5 - strip_t * 0.5), Vector3(sz.x, strip_h, strip_t), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "GoldTrimW", Vector3(-sz.x * 0.5 + strip_t * 0.5, strip_y, 0.0), Vector3(strip_t, strip_h, maxf(0.2, sz.z - strip_t * 2.0)), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(plat_body, "GoldTrimE", Vector3(sz.x * 0.5 - strip_t * 0.5, strip_y, 0.0), Vector3(strip_t, strip_h, maxf(0.2, sz.z - strip_t * 2.0)), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	for cx in [-sz.x * 0.5 + 0.24, sz.x * 0.5 - 0.24]:
		for cz in [-sz.z * 0.5 + 0.24, sz.z * 0.5 - 0.24]:
			var b_tag := "%d_%d" % [int(cx * 10), int(cz * 10)]
			_create_visual_box_mat(plat_body, "BollardBase_%s" % b_tag, Vector3(cx, top_local_y + 0.04, cz), Vector3(0.36, 0.08, 0.36), bronze_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_cylinder_mat(plat_body, "BollardShaft_%s" % b_tag, Vector3(cx, top_local_y + 0.18, cz), 0.11, 0.135, 0.20, col_mat, 10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_create_visual_box_mat(plat_body, "BollardCap_%s" % b_tag, Vector3(cx, top_local_y + 0.31, cz), Vector3(0.28, 0.06, 0.28), gold_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _build_rooftop_deck_supports(
	deck_body: StaticBody3D,
	deck_y: float,
	sz: Vector3,
	dark_steel_mat: Material,
	slate_trim_mat: Material,
	floor_pad_mat: Material,
	accent_mat: Material
) -> void:
	var floor_local_y := -deck_y
	var top_local_y := sz.y * 0.5

	# 1) Grounded industrial steel base skirt + floor contact border (exposes hazard chevron stripe above skirt)
	_create_visual_box_mat(deck_body, "DeckFloorPad", Vector3(0.0, floor_local_y + 0.006, 0.0), Vector3(sz.x + 0.44, 0.012, sz.z + 0.44), floor_pad_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "DeckBaseSkirt", Vector3(0.0, floor_local_y + 0.09, 0.0), Vector3(sz.x + 0.28, 0.18, sz.z + 0.28), dark_steel_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "DeckSkirtLip", Vector3(0.0, floor_local_y + 0.195, 0.0), Vector3(sz.x + 0.16, 0.04, sz.z + 0.16), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 2) Exterior steel wall ribs, corner pilasters, and mid-belt girder
	var rib_h := maxf(0.40, sz.y - 0.24)
	var rib_y := floor_local_y + 0.21 + rib_h * 0.5
	_create_visual_box_mat(deck_body, "DeckMidBelt", Vector3(0.0, floor_local_y + sz.y * 0.52, 0.0), Vector3(sz.x + 0.10, 0.09, sz.z + 0.10), dark_steel_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for px in [-sz.x * 0.5 + 0.04, sz.x * 0.5 - 0.04]:
		for pz in [-sz.z * 0.5 + 0.04, sz.z * 0.5 - 0.04]:
			_create_visual_box_mat(deck_body, "CornerRib_%d_%d" % [int(px * 10), int(pz * 10)], Vector3(px, rib_y, pz), Vector3(0.26, rib_h + 0.04, 0.26), dark_steel_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rx in [-1.65, 0.0, 1.65]:
		for rz_sign in [-1.0, 1.0]:
			_create_visual_box_mat(deck_body, "SideRibFB_%d_%d" % [int(rx * 10), int(rz_sign)], Vector3(rx, rib_y, rz_sign * (sz.z * 0.5 + 0.03)), Vector3(0.18, rib_h, 0.10), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for rz in [-1.15, 1.15]:
		for rx_sign in [-1.0, 1.0]:
			_create_visual_box_mat(deck_body, "SideRibLR_%d_%d" % [int(rz * 10), int(rx_sign)], Vector3(rx_sign * (sz.x * 0.5 + 0.03), rib_y, rz), Vector3(0.10, rib_h, 0.18), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 3) Top steel coping frame + crisp perimeter neon trim bars
	_create_visual_box_mat(deck_body, "DeckCapTrim", Vector3(0.0, top_local_y - 0.045, 0.0), Vector3(sz.x + 0.16, 0.09, sz.z + 0.16), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "DeckNeonN", Vector3(0.0, top_local_y - 0.13, -sz.z * 0.5 - 0.03), Vector3(sz.x - 0.24, 0.06, 0.06), accent_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "DeckNeonS", Vector3(0.0, top_local_y - 0.13, sz.z * 0.5 + 0.03), Vector3(sz.x - 0.24, 0.06, 0.06), accent_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "DeckNeonW", Vector3(-sz.x * 0.5 - 0.03, top_local_y - 0.13, 0.0), Vector3(0.06, 0.06, sz.z - 0.24), accent_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "DeckNeonE", Vector3(sz.x * 0.5 + 0.03, top_local_y - 0.13, 0.0), Vector3(0.06, 0.06, sz.z - 0.24), accent_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# 4) Low-profile top HVAC exhaust fans & louver vent housing along north side
	_create_visual_box_mat(deck_body, "VentHousing", Vector3(0.0, top_local_y + 0.03, -1.20), Vector3(1.75, 0.06, 0.44), dark_steel_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "VentCap", Vector3(0.0, top_local_y + 0.068, -1.20), Vector3(1.60, 0.025, 0.32), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_create_visual_box_mat(deck_body, "VentAccent", Vector3(0.0, top_local_y + 0.04, -0.97), Vector3(1.10, 0.035, 0.04), accent_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for fx in [-1.65, 1.65]:
		var ftag := int(fx * 10)
		_create_visual_cylinder_mat(deck_body, "FanShroud_%d" % ftag, Vector3(fx, top_local_y + 0.045, -1.15), 0.62, 0.68, 0.09, slate_trim_mat, 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_cylinder_mat(deck_body, "FanWell_%d" % ftag, Vector3(fx, top_local_y + 0.055, -1.15), 0.50, 0.50, 0.08, dark_steel_mat, 12).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_cylinder_mat(deck_body, "FanHub_%d" % ftag, Vector3(fx, top_local_y + 0.082, -1.15), 0.20, 0.22, 0.05, slate_trim_mat, 10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(deck_body, "FanBladeA_%d" % ftag, Vector3(fx, top_local_y + 0.072, -1.15), Vector3(0.96, 0.02, 0.09), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_create_visual_box_mat(deck_body, "FanBladeB_%d" % ftag, Vector3(fx, top_local_y + 0.072, -1.15), Vector3(0.09, 0.02, 0.96), slate_trim_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _build_sky_island(
	parent: Node3D,
	idx: int,
	pos: Vector3,
	rad: float,
	has_temple: bool,
	has_waterfall: bool,
	grass_mat: Material,
	rock_mat: Material,
	rock_dark_mat: Material,
	ruin_mat: Material,
	gold_mat: Material,
	crystal_mat: Material,
	waterfall_mat: Material,
	cloud_mat: Material,
	is_light: bool = false
) -> void:
	# CONTRACT: Exact node name "SkyIslandTop_%d" with SHADOW_CASTING_SETTING_OFF!
	var top_cap := _create_visual_cylinder_mat(parent, "SkyIslandTop_%d" % idx, pos, rad, rad * 0.92, 1.15, grass_mat, 16)
	top_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Stepped warm travertine cliff ledge beneath the lush grass terrace
	var cliff_rim := _create_visual_cylinder_mat(parent, "SkyIslandRim_%d" % idx, pos + Vector3(0.0, -1.05, 0.0), rad * 0.96, rad * 0.78, 1.35, rock_mat, 14)
	cliff_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Main tapered rock spire + satellite crags (crags/crystals/puffs skipped on WebGL2)
	var spire_h := 4.8 + float(idx % 3) * 1.4
	var bot_core := _create_visual_cylinder_mat(parent, "SkyIslandBot_%d" % idx, pos + Vector3(0.0, -1.6 - spire_h * 0.5, 0.0), rad * 0.76, rad * 0.14, spire_h, rock_dark_mat, 10)
	bot_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	if not is_light:
		for s in 3:
			var ang := float(idx) * 1.1 + (float(s) / 3.0) * TAU
			var sub_r := rad * (0.36 + 0.08 * float(s))
			var sub_h := spire_h * (0.55 + 0.15 * float(s))
			var off := Vector3(cos(ang) * rad * 0.46, -1.5 - sub_h * 0.42, sin(ang) * rad * 0.46)
			var sub_crag := _create_visual_cylinder_mat(parent, "SkyIslandCrag_%d_%d" % [idx, s], pos + off, sub_r, sub_r * 0.16, sub_h, rock_mat if (s % 2 == 0) else rock_dark_mat, 7)
			sub_crag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var isl_shard := _get_cached_shard("island_wind_crystal", 2.6, 0.56, 6, 0.30)
		MB.add_mesh(parent, isl_shard, crystal_mat, pos + Vector3(-rad * 0.55, -2.2, rad * 0.28), Vector3(135.0, float(idx * 37), 22.0))
		MB.add_mesh(parent, isl_shard, crystal_mat, pos + Vector3(rad * 0.48, -1.8, rad * 0.35), Vector3(148.0, float(idx * 53), -18.0), Vector3(0.75, 0.80, 0.75))

	# Miniature ancient ruined temple / broken arch on top of the sky island!
	if has_temple:
		var temple_y := pos.y + 0.52
		var t_span := minf(rad * 0.48, 2.5)
		_build_distant_ruin_column(parent, "IslTempleColL_%d" % idx, Vector3(pos.x - t_span, temple_y, pos.z), 3.4, 0.34, false, ruin_mat, rock_mat)
		_build_distant_ruin_column(parent, "IslTempleColR_%d" % idx, Vector3(pos.x + t_span, temple_y, pos.z), 3.4, 0.34, false, ruin_mat, rock_mat)
		_build_stone_arch(parent, "IslTempleArch_%d" % idx, pos.x - t_span, pos.x + t_span, pos.z, temple_y + 3.25, 1.55, 0.24, ruin_mat, gold_mat, 0.0)
		_build_distant_ruin_column(parent, "IslTempleStump_%d" % idx, Vector3(pos.x, temple_y, pos.z + rad * 0.32), 1.8, 0.30, true, ruin_mat, rock_mat)

	# Cascading waterfall / cloud mist ribbon plunging into the cloud sea below!
	if has_waterfall:
		var wf_key := "waterfall_ribbon"
		var wf_mesh: ArrayMesh = _mesh_cache.get(wf_key, null)
		if wf_mesh == null:
			var wpts := PackedVector3Array([
				Vector3(0.0, 0.2, 0.0),
				Vector3(0.0, -0.4, 1.2),
				Vector3(0.0, -3.2, 2.0),
				Vector3(0.0, -8.5, 2.3),
				Vector3(0.0, -15.0, 2.5),
			])
			var wrads := PackedFloat32Array([0.65, 0.82, 0.92, 1.25, 1.85])
			wf_mesh = MB.build_lofted_tube(wpts, wrads, 8, false, false, Vector2(1.45, 0.38))
			_mesh_cache[wf_key] = wf_mesh
		var dir_to_center := Vector2(-pos.x, -pos.z).normalized()
		var wf_yaw := rad_to_deg(atan2(dir_to_center.x, dir_to_center.y))
		var edge_pos := pos + Vector3(dir_to_center.x * (rad * 0.82), -0.15, dir_to_center.y * (rad * 0.82))
		MB.add_mesh(parent, wf_mesh, waterfall_mat, edge_pos, Vector3(0.0, wf_yaw, 0.0))

	if not is_light:
		var puff_off := Vector3(rad * 0.65 if (idx % 2 == 0) else -rad * 0.65, -2.4, rad * 0.35)
		var puff := MB.build_cloud_puff(parent, cloud_mat, pos + puff_off, 1.35 + float(idx % 2) * 0.35, 3, float(idx) * 2.1)
		puff.name = "IslandCloud_%d" % idx
		puff.scale = Vector3(1.55, 0.72, 1.20)

static func _build_distant_ruin_column(
	parent: Node3D,
	name_prefix: String,
	base_pos: Vector3,
	height: float,
	radius: float,
	broken: bool,
	col_mat: Material,
	cap_mat: Material
) -> Node3D:
	var root := Node3D.new()
	root.name = name_prefix
	root.position = base_pos
	parent.add_child(root)
	var shaft := _create_visual_cylinder_mat(root, "Shaft", Vector3(0.0, height * 0.5, 0.0), radius * 0.88, radius * 1.04, height, col_mat, 12)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not broken:
		var cap := _create_visual_box_mat(root, "Cap", Vector3(0.0, height + 0.10, 0.0), Vector3(radius * 2.45, 0.22, radius * 2.45), cap_mat)
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root

# ==============================================================================
# CACHED SHADER & MESH HELPERS
# ==============================================================================

static func _load_optional_tex(path: String) -> Texture2D:
	var cache_key := "opt_tex:" + path
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			tex = res as Texture2D
	_tex_cache[cache_key] = tex
	return tex

static func _get_floor_shader_mat(stage_mode: float, half_x: float, half_z: float, medallion_tier: float = 0.0) -> ShaderMaterial:
	var key := "floor_sh_%.1f_%.1f_%.1f_%.1f" % [stage_mode, half_x, half_z, medallion_tier]
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = FLOOR_SHADER
	m.set_shader_parameter("stage_mode", stage_mode)
	m.set_shader_parameter("medallion_tier", medallion_tier)
	m.set_shader_parameter("half_x", half_x)
	m.set_shader_parameter("half_z", half_z)
	if stage_mode < 0.5:
		var stone_alb := _load_optional_tex("res://assets/textures/arena/colosseum_stone_albedo.png")
		if stone_alb != null:
			m.set_shader_parameter("stone_albedo_tex", stone_alb)
			m.set_shader_parameter("use_stone_albedo_tex", 1.0)
		var stone_nrm := _load_optional_tex("res://assets/textures/arena/colosseum_stone_normal.png")
		if stone_nrm != null:
			m.set_shader_parameter("stone_normal_tex", stone_nrm)
			m.set_shader_parameter("use_stone_normal_tex", 1.0)
		var stone_rgh := _load_optional_tex("res://assets/textures/arena/colosseum_stone_roughness.png")
		if stone_rgh != null:
			m.set_shader_parameter("stone_roughness_tex", stone_rgh)
			m.set_shader_parameter("use_stone_roughness_tex", 1.0)
	else:
		var roof_alb := _load_optional_tex("res://assets/textures/arena/rooftop_neon_concrete_albedo.png")
		if roof_alb != null:
			m.set_shader_parameter("roof_albedo_tex", roof_alb)
			m.set_shader_parameter("use_roof_albedo_tex", 1.0)
		var roof_nrm := _load_optional_tex("res://assets/textures/arena/rooftop_neon_concrete_normal.png")
		if roof_nrm != null:
			m.set_shader_parameter("roof_normal_tex", roof_nrm)
			m.set_shader_parameter("use_roof_normal_tex", 1.0)
	_mat_cache[key] = m
	return m

static func _get_closed_floor_shader_mat(medallion_tier: float = 0.0) -> ShaderMaterial:
	var key := "closed_floor_sh_%.1f" % medallion_tier
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = FLOOR_SHADER
	m.set_shader_parameter("stage_mode", 0.0)
	m.set_shader_parameter("medallion_tier", medallion_tier)
	# Push cliff-danger trim beyond enclosed wall bounds so 0% ring-out floor shows zero danger chevrons!
	m.set_shader_parameter("half_x", CLOSED_HALF_X + 5.0)
	m.set_shader_parameter("half_z", CLOSED_HALF_Z + 5.0)
	m.set_shader_parameter("stone_light", Color(0.49, 0.51, 0.54))
	m.set_shader_parameter("stone_mid", Color(0.39, 0.41, 0.45))
	m.set_shader_parameter("stone_warm", Color(0.44, 0.45, 0.47))
	m.set_shader_parameter("mortar_color", Color(0.16, 0.18, 0.21))
	m.set_shader_parameter("gold_inlay", Color(0.74, 0.60, 0.28))
	m.set_shader_parameter("bronze_inlay", Color(0.36, 0.52, 0.58))
	var stone_alb := _load_optional_tex("res://assets/textures/arena/colosseum_stone_albedo.png")
	if stone_alb != null:
		m.set_shader_parameter("stone_albedo_tex", stone_alb)
		m.set_shader_parameter("use_stone_albedo_tex", 1.0)
	var stone_nrm := _load_optional_tex("res://assets/textures/arena/colosseum_stone_normal.png")
	if stone_nrm != null:
		m.set_shader_parameter("stone_normal_tex", stone_nrm)
		m.set_shader_parameter("use_stone_normal_tex", 1.0)
	var stone_rgh := _load_optional_tex("res://assets/textures/arena/colosseum_stone_roughness.png")
	if stone_rgh != null:
		m.set_shader_parameter("stone_roughness_tex", stone_rgh)
		m.set_shader_parameter("use_stone_roughness_tex", 1.0)
	_mat_cache[key] = m
	return m

static func _get_barrier_shader_mat(
	key: String,
	barrier_col: Color,
	accent_col: Color,
	band_h: float,
	half_span: float
) -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = BARRIER_SHADER
	m.set_shader_parameter("barrier_color", barrier_col)
	m.set_shader_parameter("accent_color", accent_col)
	m.set_shader_parameter("band_height", band_h)
	m.set_shader_parameter("half_span", half_span)
	_mat_cache[key] = m
	return m

static func _get_rooftop_structure_shader_mat(
	key: String,
	light_col: Color,
	shadow_col: Color,
	neon_str: float
) -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = PILLAR_SHADER
	m.set_shader_parameter("style_mode", 1.0)
	m.set_shader_parameter("marble_light", light_col)
	m.set_shader_parameter("marble_shadow", shadow_col)
	m.set_shader_parameter("rune_band_strength", neon_str)
	m.set_shader_parameter("rim_color", Color(0.46, 0.60, 0.72))
	m.set_shader_parameter("rim_strength", 0.16)
	m.set_shader_parameter("cyber_accent_a", Color(0.28, 0.56, 0.66))
	m.set_shader_parameter("cyber_accent_b", Color(0.64, 0.30, 0.44))
	m.set_shader_parameter("cyber_amber", Color(0.70, 0.56, 0.26))
	m.set_shader_parameter("tex_uv_scale", 0.28)
	var roof_alb := _load_optional_tex("res://assets/textures/arena/rooftop_neon_concrete_albedo.png")
	if roof_alb != null:
		m.set_shader_parameter("pillar_albedo_tex", roof_alb)
		m.set_shader_parameter("use_pillar_albedo_tex", 1.0)
	var roof_nrm := _load_optional_tex("res://assets/textures/arena/rooftop_neon_concrete_normal.png")
	if roof_nrm != null:
		m.set_shader_parameter("stone_normal_tex", roof_nrm)
		m.set_shader_parameter("use_stone_normal_tex", 1.0)
	_mat_cache[key] = m
	return m

static func _get_skyline_shader_mat() -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get("cyber_skyline_facade", null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = PILLAR_SHADER
	m.set_shader_parameter("style_mode", 2.0)
	m.set_shader_parameter("rim_color", Color(0.54, 0.38, 0.46))
	m.set_shader_parameter("rim_strength", 0.16)
	m.set_shader_parameter("cyber_accent_a", Color(0.24, 0.46, 0.56))
	m.set_shader_parameter("cyber_accent_b", Color(0.50, 0.26, 0.38))
	m.set_shader_parameter("cyber_amber", Color(0.62, 0.48, 0.26))
	_mat_cache["cyber_skyline_facade"] = m
	return m

static func _get_banner_shader_mat(
	key: String,
	banner_col: Color,
	shadow_col: Color,
	emblem_col: Color,
	rim_col: Color,
	wind_str: float,
	wind_spd: float,
	wave_freq: float,
	holo_mode: float
) -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = BANNER_SHADER
	m.set_shader_parameter("banner_color", banner_col)
	m.set_shader_parameter("banner_shadow", shadow_col)
	m.set_shader_parameter("emblem_color", emblem_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("wind_strength", wind_str)
	m.set_shader_parameter("wind_speed", wind_spd)
	m.set_shader_parameter("wave_freq", wave_freq)
	m.set_shader_parameter("holo_mode", holo_mode)
	_mat_cache[key] = m
	return m

static func _get_pillar_shader_mat(
	key: String,
	flute_str: float,
	flute_cnt: float,
	rune_str: float,
	moss_amt: float,
	light_col: Color,
	shadow_col: Color
) -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = PILLAR_SHADER
	m.set_shader_parameter("marble_light", light_col)
	m.set_shader_parameter("marble_shadow", shadow_col)
	m.set_shader_parameter("fluting_strength", flute_str)
	m.set_shader_parameter("fluting_count", flute_cnt)
	m.set_shader_parameter("rune_band_strength", rune_str)
	m.set_shader_parameter("moss_amount", moss_amt)
	if flute_str >= 0.40:
		var pil_alb := _load_optional_tex("res://assets/textures/arena/pillar_marble_albedo.png")
		if pil_alb != null:
			m.set_shader_parameter("pillar_albedo_tex", pil_alb)
			m.set_shader_parameter("use_pillar_albedo_tex", 1.0)
		var pil_nrm := _load_optional_tex("res://assets/textures/arena/pillar_marble_normal.png")
		if pil_nrm != null:
			m.set_shader_parameter("stone_normal_tex", pil_nrm)
			m.set_shader_parameter("use_stone_normal_tex", 1.0)
	else:
		var wall_alb := _load_optional_tex("res://assets/textures/arena/colosseum_stone_albedo.png")
		if wall_alb != null:
			m.set_shader_parameter("pillar_albedo_tex", wall_alb)
			m.set_shader_parameter("use_pillar_albedo_tex", 1.0)
		var wall_nrm := _load_optional_tex("res://assets/textures/arena/colosseum_stone_normal.png")
		if wall_nrm != null:
			m.set_shader_parameter("stone_normal_tex", wall_nrm)
			m.set_shader_parameter("use_stone_normal_tex", 1.0)
		var wall_rgh := _load_optional_tex("res://assets/textures/arena/colosseum_stone_roughness.png")
		if wall_rgh != null:
			m.set_shader_parameter("stone_roughness_tex", wall_rgh)
			m.set_shader_parameter("use_stone_roughness_tex", 1.0)
	_mat_cache[key] = m
	return m

static func _get_cloud_shader_mat(
	key: String,
	sun_top: Color,
	mid_col: Color,
	shadow_col: Color,
	horizon_col: Color,
	speed: float,
	scale_val: float,
	cov: float,
	opac: float,
	fade_r: float,
	drift: Vector2,
	neon_underlight: float = 0.0,
	underlight_col: Color = Color(0.32, 0.54, 0.68),
	low_quality: float = 0.0
) -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := ShaderMaterial.new()
	m.shader = CLOUDS_SHADER
	m.set_shader_parameter("cloud_sun_top", sun_top)
	m.set_shader_parameter("cloud_mid", mid_col)
	m.set_shader_parameter("cloud_shadow", shadow_col)
	m.set_shader_parameter("horizon_tint", horizon_col)
	m.set_shader_parameter("scroll_speed", speed)
	m.set_shader_parameter("cloud_scale", scale_val)
	m.set_shader_parameter("coverage", cov)
	m.set_shader_parameter("opacity", opac)
	m.set_shader_parameter("fade_radius", fade_r)
	m.set_shader_parameter("drift_dir", drift)
	m.set_shader_parameter("neon_underlight", neon_underlight)
	m.set_shader_parameter("underlight_color", underlight_col)
	m.set_shader_parameter("low_quality", low_quality)
	_mat_cache[key] = m
	return m

static func _get_cached_toon_mat(key: String, col: Color, rim_col: Color, rim_str: float) -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	# Zero outline on large architectural/landscape surfaces so thin distant shapes stay crisp
	var m := MB.make_toon_mat(col, rim_col, rim_str, 0.0)
	_mat_cache[key] = m
	return m

static func _get_cached_metal_mat(key: String, col: Color, metallic: float, roughness: float, emit_col: Color, emit_energy: float) -> StandardMaterial3D:
	var cached: StandardMaterial3D = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := MB.make_metal_mat(col, metallic, roughness, emit_col, emit_energy, 0.0)
	_mat_cache[key] = m
	return m

static func _get_cached_glow_mat(key: String, col: Color, energy: float) -> StandardMaterial3D:
	var cached: StandardMaterial3D = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := MB.make_glow_mat(col, clampf(energy, 0.15, 1.10), 1.0, 0.0)
	_mat_cache[key] = m
	return m

static func _get_cached_aura_mat(key: String, core_col: Color, rim_col: Color, alpha: float, boost: float, scroll: float, pulse: float) -> ShaderMaterial:
	var cached: ShaderMaterial = _mat_cache.get(key, null)
	if cached != null:
		return cached
	var m := MB.make_aura_mat(core_col, rim_col, alpha, boost, scroll, pulse)
	_mat_cache[key] = m
	return m

static func _get_cached_shard(key: String, length: float, radius: float, sides: int, mid_ratio: float) -> ArrayMesh:
	var cached: ArrayMesh = _mesh_cache.get(key, null)
	if cached != null:
		return cached
	var m := MB.build_faceted_shard(length, radius, sides, mid_ratio)
	_mesh_cache[key] = m
	return m

static func _make_tiled_material(key: String, base_col: Color, line_col: Color, metallic: float, roughness: float, uv_tile: float) -> StandardMaterial3D:
	# Cache tiled ground material & city grid material directly in _mat_cache
	if _mat_cache.has(key):
		return _mat_cache[key]
	var tex: ImageTexture = _tex_cache.get(key, null)
	if tex == null:
		var sz := 64
		var bytes := PackedByteArray()
		bytes.resize(sz * sz * 4)
		var rng := RandomNumberGenerator.new()
		rng.seed = key.hash()
		var idx := 0
		for y in sz:
			for x in sz:
				var border := (x < 2 or y < 2 or (x >= 31 and x <= 32) or (y >= 31 and y <= 32))
				var c := line_col if border else base_col
				var jitter := rng.randf_range(-0.032, 0.032)
				bytes[idx] = int(clampf(c.r + jitter, 0.0, 1.0) * 255.0)
				bytes[idx + 1] = int(clampf(c.g + jitter, 0.0, 1.0) * 255.0)
				bytes[idx + 2] = int(clampf(c.b + jitter, 0.0, 1.0) * 255.0)
				bytes[idx + 3] = 255
				idx += 4
		var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
		tex = ImageTexture.create_from_image(img)
		_tex_cache[key] = tex

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.metallic = metallic
	mat.roughness = roughness
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE * uv_tile
	_mat_cache[key] = mat
	return mat

static func _make_city_grid_material() -> StandardMaterial3D:
	if _mat_cache.has("neon_city_grid_mat"):
		return _mat_cache["neon_city_grid_mat"]
	var tex: ImageTexture = _tex_cache.get("neon_city_grid", null)
	if tex == null:
		var sz := 64
		var bytes := PackedByteArray()
		bytes.resize(sz * sz * 4)
		var rng := RandomNumberGenerator.new()
		rng.seed = 407721
		var idx := 0
		for y in sz:
			for x in sz:
				var major_road := (x < 2 or y < 2 or (x >= 31 and x <= 32) or (y >= 31 and y <= 32))
				var minor_road := ((x % 16) == 0 or (y % 16) == 0)
				var col := Color(0.05, 0.05, 0.09, 1.0)
				if major_road:
					var inter := (x < 2 and y < 2) or (absi(x - 32) <= 1 and absi(y - 32) <= 1)
					col = Color(0.68, 0.48, 0.28, 1.0) if inter else Color(0.30, 0.52, 0.64, 1.0)
				elif minor_road:
					col = Color(0.34, 0.24, 0.42, 1.0)
				elif (x % 4) >= 1 and (x % 4) <= 2 and (y % 4) >= 1 and (y % 4) <= 2:
					var r := rng.randf()
					if r > 0.86:
						col = Color(0.72, 0.52, 0.30, 1.0)
					elif r > 0.74:
						col = Color(0.32, 0.54, 0.66, 1.0)
					elif r > 0.62:
						col = Color(0.28, 0.20, 0.38, 1.0)
				bytes[idx] = int(col.r * 255.0)
				bytes[idx + 1] = int(col.g * 255.0)
				bytes[idx + 2] = int(col.b * 255.0)
				bytes[idx + 3] = 255
				idx += 4
		var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, bytes)
		tex = ImageTexture.create_from_image(img)
		_tex_cache["neon_city_grid"] = tex

	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.34
	mat.roughness = 0.85
	mat.uv1_scale = Vector3(14.0, 14.0, 1.0)
	_mat_cache["neon_city_grid_mat"] = mat
	return mat

static func _get_box_mesh(size: Vector3) -> BoxMesh:
	var key := "box:%.3f:%.3f:%.3f" % [size.x, size.y, size.z]
	var bm: BoxMesh = _mesh_cache.get(key, null)
	if bm == null:
		bm = BoxMesh.new()
		bm.size = size
		_mesh_cache[key] = bm
	return bm

static func _get_box_shape(size: Vector3) -> BoxShape3D:
	var key := "bshape:%.3f:%.3f:%.3f" % [size.x, size.y, size.z]
	var bs: BoxShape3D = _shape_cache.get(key, null)
	if bs == null:
		bs = BoxShape3D.new()
		bs.size = size
		_shape_cache[key] = bs
	return bs

static func _get_plane_mesh(size: Vector2) -> PlaneMesh:
	var key := "plane:%.3f:%.3f" % [size.x, size.y]
	var pm: PlaneMesh = _mesh_cache.get(key, null)
	if pm == null:
		pm = PlaneMesh.new()
		pm.size = size
		_mesh_cache[key] = pm
	return pm

static func _get_quad_mesh(size: Vector2) -> QuadMesh:
	var key := "quad:%.3f:%.3f" % [size.x, size.y]
	var qm: QuadMesh = _mesh_cache.get(key, null)
	if qm == null:
		qm = QuadMesh.new()
		qm.size = size
		_mesh_cache[key] = qm
	return qm

static func _get_cyl_mesh(top_r: float, bot_r: float, height: float, radial_segs: int) -> CylinderMesh:
	var key := "cyl:%.3f:%.3f:%.3f:%d" % [top_r, bot_r, height, radial_segs]
	var cm: CylinderMesh = _mesh_cache.get(key, null)
	if cm == null:
		cm = CylinderMesh.new()
		cm.top_radius = top_r
		cm.bottom_radius = bot_r
		cm.height = height
		cm.radial_segments = radial_segs
		_mesh_cache[key] = cm
	return cm

static func _get_sphere_mesh(radius: float) -> SphereMesh:
	var key := "sph:%.3f" % radius
	var sm: SphereMesh = _mesh_cache.get(key, null)
	if sm == null:
		sm = SphereMesh.new()
		sm.radius = radius
		sm.height = radius * 2.0
		sm.radial_segments = 16
		sm.rings = 10
		_mesh_cache[key] = sm
	return sm

static func _get_torus_mesh(inner_r: float, outer_r: float) -> TorusMesh:
	var key := "tor:%.3f:%.3f" % [inner_r, outer_r]
	var tm: TorusMesh = _mesh_cache.get(key, null)
	if tm == null:
		tm = TorusMesh.new()
		tm.inner_radius = inner_r
		tm.outer_radius = outer_r
		tm.rings = 32
		tm.ring_segments = 14
		_mesh_cache[key] = tm
	return tm

static func _create_visual_plane(parent: Node3D, node_name: String, local_pos: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = _get_plane_mesh(size)
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _add_box_collider(body: StaticBody3D, local_pos: Vector3, size: Vector3) -> void:
	var col := CollisionShape3D.new()
	col.position = local_pos
	col.shape = _get_box_shape(size)
	body.add_child(col)

static func _create_invisible_static_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col := CollisionShape3D.new()
	col.shape = _get_box_shape(size)
	body.add_child(col)
	parent.add_child(body)
	return body

static func _create_static_box_mat(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, mat: Material, cast_shadow_on: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	var col := CollisionShape3D.new()
	col.shape = _get_box_shape(size)
	body.add_child(col)
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = "ColliderVisual"
	mesh_inst.mesh = _get_box_mesh(size)
	mesh_inst.material_override = mat
	if not cast_shadow_on:
		mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mesh_inst)
	parent.add_child(body)
	return body

static func _create_visual_box_mat(parent: Node3D, node_name: String, local_pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh_inst := MeshInstance3D.new()
	mesh_inst.name = node_name
	mesh_inst.position = local_pos
	mesh_inst.mesh = _get_box_mesh(size)
	mesh_inst.material_override = mat
	parent.add_child(mesh_inst)
	return mesh_inst

static func _create_visual_cylinder_mat(parent: Node3D, node_name: String, local_pos: Vector3, top_r: float, bot_r: float, height: float, mat: Material, radial_segs: int = 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	mi.mesh = _get_cyl_mesh(top_r, bot_r, height, radial_segs)
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _create_visual_sphere_mat(parent: Node3D, node_name: String, local_pos: Vector3, radius: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = _get_sphere_mesh(radius)
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _create_visual_torus_mat(parent: Node3D, node_name: String, local_pos: Vector3, inner_r: float, outer_r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.position = local_pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = _get_torus_mesh(inner_r, outer_r)
	mi.material_override = mat
	parent.add_child(mi)
	return mi

static func _is_protected_node_name(n_name: String) -> bool:
	return (
		n_name == "ColliderVisual"
		or n_name == "CenterRingInner"
		or n_name == "CenterRingOuter"
		or n_name == "HelipadDisc"
		or n_name == "CloudSeaUpper"
		or n_name == "CloudSeaLower"
		or n_name == "LowerNeonCityGrid"
		or n_name == "SunsetCloudMist"
		or n_name == "SouthCurbVisual"
		or n_name == "SouthBarrierField"
		or n_name.begins_with("SkyIslandTop_")
	)

static func _collect_mergeable_meshes(root_arena: Node3D, cur: Node, rel_xf: Transform3D, out_buckets: Dictionary) -> void:
	for ch in cur.get_children():
		if ch.is_queued_for_deletion():
			continue
		var ch_xf := rel_xf
		if ch is Node3D:
			ch_xf = rel_xf * (ch as Node3D).transform
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and not _is_protected_node_name(mi.name) and mi.mesh != null:
				var mat := mi.material_override
				if mat != null:
					var mkey := mat.get_instance_id()
					if not out_buckets.has(mkey):
						out_buckets[mkey] = { "mat": mat, "items": [] }
					out_buckets[mkey]["items"].append([mi, ch_xf])
					continue
		_collect_mergeable_meshes(root_arena, ch, ch_xf, out_buckets)

static func _append_mesh_arrays(st: SurfaceTool, mesh: Mesh, xform: Transform3D) -> void:
	var sc := mesh.get_surface_count()
	if sc <= 0:
		return
	var arr: Array = mesh.surface_get_arrays(0)
	if arr.is_empty():
		return
	var v_raw: Variant = arr[Mesh.ARRAY_VERTEX]
	if v_raw == null:
		return
	var verts: PackedVector3Array = v_raw
	if verts.is_empty():
		return
	var n_raw: Variant = arr[Mesh.ARRAY_NORMAL]
	var norms: PackedVector3Array = n_raw if n_raw != null else PackedVector3Array()
	var uv_raw: Variant = arr[Mesh.ARRAY_TEX_UV]
	var uvs: PackedVector2Array = uv_raw if uv_raw != null else PackedVector2Array()
	var idx_raw: Variant = arr[Mesh.ARRAY_INDEX]
	var idxs: PackedInt32Array = idx_raw if idx_raw != null else PackedInt32Array()
	var has_norm := (norms.size() == verts.size())
	var has_uv := (uvs.size() == verts.size())
	var n_basis := xform.basis.inverse().transposed()
	var flip := xform.basis.determinant() < 0.0

	if idxs.size() > 0:
		var tri_count := idxs.size() / 3
		for t in tri_count:
			var b := t * 3
			var i0 := idxs[b]
			var i1 := idxs[b + (2 if flip else 1)]
			var i2 := idxs[b + (1 if flip else 2)]
			for vi in [i0, i1, i2]:
				if has_norm:
					st.set_normal((n_basis * norms[vi]).normalized())
				if has_uv:
					st.set_uv(uvs[vi])
				st.add_vertex(xform * verts[vi])
	else:
		var tri_count := verts.size() / 3
		for t in tri_count:
			var b := t * 3
			var i0 := b
			var i1 := b + (2 if flip else 1)
			var i2 := b + (1 if flip else 2)
			for vi in [i0, i1, i2]:
				if has_norm:
					st.set_normal((n_basis * norms[vi]).normalized())
				if has_uv:
					st.set_uv(uvs[vi])
				st.add_vertex(xform * verts[vi])

static func _merge_and_cache_decor(parent: Node3D, stage_key: String) -> void:
	var buckets: Dictionary = {}
	_collect_mergeable_meshes(parent, parent, Transform3D.IDENTITY, buckets)
	var batch_list: Array = []
	for mkey in buckets.keys():
		var b: Dictionary = buckets[mkey]
		var items: Array = b["items"]
		if items.is_empty():
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for it in items:
			var mi: MeshInstance3D = it[0]
			var xf: Transform3D = it[1]
			_append_mesh_arrays(st, mi.mesh, xf)
			var mp := mi.get_parent()
			if mp != null:
				mp.remove_child(mi)
			mi.free()
		var merged_mesh := st.commit()
		batch_list.append([merged_mesh, b["mat"]])
	_merged_decor_cache[stage_key] = batch_list
	_attach_merged_decor(parent, stage_key)

static func _attach_merged_decor(parent: Node3D, stage_key: String) -> void:
	var batch_list: Array = _merged_decor_cache.get(stage_key, [])
	for idx in batch_list.size():
		var pair: Array = batch_list[idx]
		var mi := MeshInstance3D.new()
		mi.name = "BatchedDecor_%d" % idx
		mi.mesh = pair[0]
		mi.material_override = pair[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)

static func is_position_near_open_edge(pos: Vector3, margin: float = 2.0) -> bool:
	if current_stage == StageId.CLOSED_ARENA:
		return pos.y < -0.5
	if current_stage == StageId.ROOFTOP_RING:
		if absf(pos.x) >= ROOFTOP_HALF_X - margin or absf(pos.z) >= ROOFTOP_HALF_Z - margin:
			return true
		return pos.y < -0.5
	if absf(pos.x) >= ARENA_HALF_X - margin:
		return true
	if pos.z >= ARENA_HALF_Z - margin and absf(pos.x) < 8.0:
		return true
	if pos.y < -0.5:
		return true
	return false
