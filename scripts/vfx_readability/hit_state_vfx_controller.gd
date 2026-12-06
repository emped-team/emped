class_name HitStateVfxController
extends Node3D

## EMPED #10 Restrained Fighting-Game Hit-State VFX Controller (PC Forward+ 60fps)
##
## Core Design Contract ("Fighting-Game Restraint & Instant Visual Readability"):
##   1. Character silhouette & pose clarity ALWAYS come first (zero giant opaque clouds,
##      zero blinding neon bloom, zero floating off-socket effects).
##   2. Tactile fighting-game impact comes from crisp 4-5 frame victim Hit-Flash across
##      BOTH legacy (_toon_mats) and Modular v2 (_modular_toon_mats) materials + tight
##      directional hit spark particles (10-16 needles, 0.15-0.22s life).
##   3. Every #09 HitState has an unmistakable, center-clear (>=60-70% hollow), restrained
##      alpha (0.35-0.55) 3D readability cue:
##        - 1 STAGGER           : Victim Hit-Flash + small directional hit sparks (NO floor ring)
##        - 2 AIRBORNE_LAUNCH   : Cyan (#24E6FF) thin dual rising rings + light upward particles
##        - 3 GROUND_BOUNCE     : Amber-Gold (#FFA01E) thin shockwave + crater + low outer dust (Y<=0.24m)
##        - 4 DOWNED_OTG_PICKUP : Mint-Lime (#2EE89C) dashed+chevron floor pulse ring (tracks OTG window)
##        - 5 HARD_KNOCKDOWN    : Clears OTG ring + subtle low slate dust (signals "no OTG")
##        - 6 WAKEUP_INVULN     : Cool Silver rim across all modular/legacy mats + thin silver floor ring
##   4. 100% pre-warmed parked pooling — ZERO runtime add_child(), remove_child(), new(), or queue_free().

enum HitState {
	NONE = 0,
	STAGGER = 1,
	AIRBORNE_LAUNCH = 2,
	GROUND_BOUNCE = 3,
	DOWNED_OTG_PICKUP = 4,
	HARD_KNOCKDOWN = 5,
	WAKEUP_INVULN = 6,
}

# Refined RGBA texture paths (loaded & cached once in prewarm() with ResourceLoader + Image fallback)
const PATH_TEX_SPARK_RADIAL := "res://assets/textures/jungwon_vfx/vfx_impact_spark_radial.png"
const PATH_TEX_SHOCKWAVE_RING := "res://assets/textures/jungwon_vfx/vfx_shockwave_ring_mask.png"
const PATH_TEX_GROUND_CRATER := "res://assets/textures/jungwon_vfx/vfx_ground_crater_decal.png"
const PATH_TEX_OTG_PULSE_RING := "res://assets/textures/jungwon_vfx/vfx_otg_pulse_ring_mask.png"
const PATH_TEX_DUST_FLIPBOOK := "res://assets/textures/jungwon_vfx/vfx_dust_ring_flipbook_4x4.png"
const PATH_TEX_SLASH_TRAIL := "res://assets/textures/jungwon_vfx/vfx_slash_trail_mask.png"

# Preloaded minimal kinetic shaders (emped/shaders/jungwon_vfx/)
const SHADER_KINETIC_RING: Shader = preload("res://shaders/jungwon_vfx/vfx_kinetic_ring.gdshader")
const SHADER_GROUND_CRATER: Shader = preload("res://shaders/jungwon_vfx/vfx_ground_crater.gdshader")
const SHADER_OTG_PULSE: Shader = preload("res://shaders/jungwon_vfx/vfx_otg_pulse_ring.gdshader")
const SHADER_DUST_FLIPBOOK: Shader = preload("res://shaders/jungwon_vfx/vfx_dust_flipbook.gdshader")
const SHADER_AIR_TRAIL: Shader = preload("res://shaders/jungwon_vfx/vfx_air_trail.gdshader")
const SHADER_REACH_PRESSURE: Shader = preload("res://shaders/vfx_reach_pressure.gdshader")
const VfxMaskForge := preload("res://scripts/vfx_readability/vfx_mask_forge.gd")

# Signature readability palette (Color + Silhouette + Motion Axis triple coding)
const COL_STAGGER_DEFAULT := Color(1.0, 0.91, 0.66, 1.0)
const COL_STAGGER_CORE := Color(1.0, 0.97, 0.88, 1.0)
const COL_LAUNCH_CYAN := Color(0.141, 0.902, 1.0, 1.0)       # #24E6FF
const COL_LAUNCH_CORE := Color(0.92, 0.99, 1.0, 1.0)
const COL_BOUNCE_AMBER := Color(1.0, 0.627, 0.118, 1.0)      # #FFA01E
const COL_BOUNCE_MP2 := Color(0.32, 0.72, 1.0, 1.0)          # 2nd MP bounce cobalt-gold distinction
const COL_BOUNCE_CORE := Color(1.0, 0.95, 0.74, 1.0)
const COL_OTG_MINT := Color(0.180, 0.910, 0.612, 1.0)        # #2EE89C
const COL_OTG_CORE := Color(0.84, 1.0, 0.93, 1.0)
const COL_INVULN_SILVER := Color(0.74, 0.87, 1.0, 1.0)       # Cool steel silver
const COL_INVULN_CORE := Color(0.95, 0.98, 1.0, 1.0)
const COL_DUST_BOUNCE := Color(0.92, 0.88, 0.82, 1.0)
const COL_DUST_HARD_KD := Color(0.76, 0.78, 0.82, 1.0)
const COL_SAND_OCHRE := Color(0.86, 0.72, 0.44, 1.0)         # Agile ZC sand kick ochre
const COL_SAND_GRIT_FAN := Color(0.93, 0.84, 0.62, 1.0)      # Agile ZC sand kick grit needles: a step LIGHTER than the sandstone floor (dark grit vanished on it)
const COL_HEAVY_CRIMSON := Color(0.94, 0.31, 0.14, 1.0)      # Heavy signature deep amber-crimson
# Auto reach VFX palette: its OWN hues, never the hit-state cue colours (launch cyan / bounce amber are state
# signals; a reach ring in the same colour next to them reads as a state). Muted ice teal / cream gold / a
# desaturated crimson; the dark keyline is derived (HSV value 0.30, warm hues pushed toward red).
const COL_REACH_AGILE := Color(0.55, 0.84, 0.90, 1.0)
const COL_REACH_BALANCED := Color(0.96, 0.82, 0.58, 1.0)
const COL_REACH_HEAVY := Color(0.86, 0.33, 0.22, 1.0)
const COL_REACH_GRIT := Color(0.24, 0.16, 0.09, 1.0)

# Pool capacities (pre-warmed once, 0 runtime allocations)
const POOL_SIZE_GPU_SPARKS := 10
const POOL_SIZE_SAND_FANS := 4
const POOL_SIZE_HIT_CARDS := 10
const POOL_SIZE_RINGS := 16
const POOL_SIZE_CRATERS := 6
const POOL_SIZE_DUST_RINGS := 6
const POOL_SIZE_AIR_STREAKS := 10
const POOL_SIZE_OTG_RINGS := 4
const POOL_SIZE_INVULN_RINGS := 4
const POOL_SIZE_REACH_RINGS := 24  # auto reach VFX: own pools, so long-reach hits never starve the hit-state rings
const POOL_SIZE_REACH_PUFFS := 10
const POOL_SIZE_REACH_GRITS := 20
const REACH_MAX_RINGS_PER_CAST := 8  # release + 3 mid + arrival + double rim / echo / hip ring
const REACH_RING := 0  # reach mark kinds (pool + shader mode)
const REACH_PUFF := 1
const REACH_GRIT := 2
const REACH_TICK := 1.0 / 30.0  # reach marks animate on twos

const PARK_POS := Vector3(0.0, -500.0, 0.0)
const GPU_SPARK_FIXED_AMOUNT := 16
const GPU_SAND_FIXED_AMOUNT := 16
const SHARED_CTRL_NODE_NAME := "_EmpedHitStateVfxController"

static var _shared_instance: Node3D = null


## Returns (or creates and prewarms) a single shared HitStateVfxController under host.
static func get_or_create(host: Node) -> Node3D:
	if is_instance_valid(_shared_instance) and not _shared_instance.is_queued_for_deletion():
		if _shared_instance.is_inside_tree():
			if not bool(_shared_instance.get("_is_prewarmed")):
				_shared_instance.call("prewarm")
			return _shared_instance
		else:
			_shared_instance = null

	var parent_node: Node = host
	if parent_node == null or not is_instance_valid(parent_node):
		return null

	var existing := parent_node.get_node_or_null(SHARED_CTRL_NODE_NAME)
	if existing is Node3D and is_instance_valid(existing) and existing.has_method("on_hit_state_entered"):
		_shared_instance = existing as Node3D
		if not bool(_shared_instance.get("_is_prewarmed")):
			_shared_instance.call("prewarm")
		return _shared_instance

	var ctrl: Node3D = new()
	ctrl.name = SHARED_CTRL_NODE_NAME
	ctrl.set_meta("_vfx_persistent_controller", true)
	parent_node.add_child(ctrl)
	ctrl.call("prewarm")
	_shared_instance = ctrl
	return ctrl


## Unified static/instance entry point for Phase 5 Archetype Specials (ZC / ZX / DXC / VXC / ZXC).
## Works whether called statically via HitStateVfxController.spawn_archetype_special_vfx(...)
## or on an instance via ctrl.call("spawn_archetype_special_vfx", ...).
static func spawn_archetype_special_vfx(
	special_mode: String,
	world_pos: Vector3,
	facing_dir: Vector3,
	accent_col: Color = Color(-1.0, 0.0, 0.0, 1.0)
) -> void:
	if not is_instance_valid(_shared_instance) or _shared_instance.is_queued_for_deletion():
		return
	_shared_instance.call("play_archetype_special_vfx", special_mode, world_pos, facing_dir, accent_col)

var _is_prewarmed: bool = false
var _is_headless: bool = false
var _pool_root: Node3D = null

# Shared static meshes & cached textures (built once per controller)
var _unit_plane: PlaneMesh = null
var _unit_quad: QuadMesh = null
var _spark_needle_mesh: CylinderMesh = null
var _sand_grain_mesh: CylinderMesh = null
var _tex_spark_radial: Texture2D = null
var _tex_shockwave_ring: Texture2D = null
var _tex_ground_crater: Texture2D = null
var _tex_otg_pulse_ring: Texture2D = null
var _tex_dust_flipbook: Texture2D = null
var _tex_slash_trail: Texture2D = null

# Parked pools & active update lists (zero Tween/Node GC per frame)
var _free_gpu_sparks: Array[Dictionary] = []
var _active_gpu_sparks: Array[Dictionary] = []

var _free_sand_fans: Array[Dictionary] = []
var _active_sand_fans: Array[Dictionary] = []

var _free_hit_cards: Array[Dictionary] = []
var _active_hit_cards: Array[Dictionary] = []

var _free_rings: Array[Dictionary] = []
var _active_rings: Array[Dictionary] = []

var _free_craters: Array[Dictionary] = []
var _active_craters: Array[Dictionary] = []

var _free_dust_rings: Array[Dictionary] = []
var _active_dust_rings: Array[Dictionary] = []

var _free_air_streaks: Array[Dictionary] = []
var _active_air_streaks: Array[Dictionary] = []

var _free_otg_rings: Array[Dictionary] = []
var _active_otg_by_id: Dictionary = {}        # int(victim_instance_id) -> Dictionary

var _free_invuln_rings: Array[Dictionary] = []
var _active_invuln_by_id: Dictionary = {}     # int(victim_instance_id) -> Dictionary

var _free_reach_rings: Array[Dictionary] = []
var _free_reach_puffs: Array[Dictionary] = []
var _free_reach_grits: Array[Dictionary] = []
var _active_reach: Array[Dictionary] = []
var _reach_rng := RandomNumberGenerator.new()
var _reach_last_sig := ""  # repeat guard: the last cast's kind|limb, when, and whether it was mirrored
var _reach_last_seq := -1
var _reach_last_at := -10.0
var _reach_last_flip := false

# Per-rig shader state tracking (restores original rim/flash cleanly, covers _toon_mats + _modular_toon_mats)
var _flash_states: Dictionary = {}            # int(rig_instance_id) -> Dictionary
var _invuln_rim_states: Dictionary = {}       # int(rig_instance_id) -> Dictionary

# 1-frame GPU PSO warmup tracker & special activation dedupe guard
var _pso_warmup_frames_left: int = 0
var _special_dedupe_msec: Dictionary = {}


func _ready() -> void:
	name = "HitStateVfxController" if name == "" else name
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_is_headless = (DisplayServer.get_name() == "headless")
	if not _is_prewarmed:
		prewarm()


func _exit_tree() -> void:
	reset_all()
	if _shared_instance == self:
		_shared_instance = null


## Pre-builds all meshes, ShaderMaterials, and GPUParticles3D nodes once and parks them.
func prewarm() -> void:
	if _is_prewarmed:
		return
	_is_prewarmed = true
	_is_headless = (DisplayServer.get_name() == "headless")
	if not is_instance_valid(_shared_instance):
		_shared_instance = self

	_pool_root = Node3D.new()
	_pool_root.name = "_VfxReadabilityPoolRoot"
	_pool_root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_pool_root)

	_build_shared_meshes()
	_load_all_textures()
	if not _is_headless:
		for i in VfxMaskForge.PUFF_VARIANTS:
			VfxMaskForge.grit_puff(i)

	for i in POOL_SIZE_GPU_SPARKS:
		_free_gpu_sparks.append(_create_gpu_spark_entry(i))
	for i in POOL_SIZE_SAND_FANS:
		_free_sand_fans.append(_create_sand_fan_entry(i))
	for i in POOL_SIZE_HIT_CARDS:
		_free_hit_cards.append(_create_hit_card_entry(i))
	for i in POOL_SIZE_RINGS:
		_free_rings.append(_create_ring_entry(i))
	for i in POOL_SIZE_CRATERS:
		_free_craters.append(_create_crater_entry(i))
	for i in POOL_SIZE_DUST_RINGS:
		_free_dust_rings.append(_create_dust_ring_entry(i))
	for i in POOL_SIZE_AIR_STREAKS:
		_free_air_streaks.append(_create_air_streak_entry(i))
	for i in POOL_SIZE_OTG_RINGS:
		_free_otg_rings.append(_create_otg_ring_entry(i))
	for i in POOL_SIZE_INVULN_RINGS:
		_free_invuln_rings.append(_create_invuln_ring_entry(i))
	for i in POOL_SIZE_REACH_RINGS:
		_free_reach_rings.append(_create_reach_entry(i, REACH_RING))
	for i in POOL_SIZE_REACH_PUFFS:
		_free_reach_puffs.append(_create_reach_entry(i, REACH_PUFF))
	for i in POOL_SIZE_REACH_GRITS:
		_free_reach_grits.append(_create_reach_entry(i, REACH_GRIT))

	# Schedule 1-frame minimal D3D12 PSO warmup on non-headless PC Forward+
	if not _is_headless and not OS.has_feature("web"):
		_begin_pso_warmup()


## Resets and parks every active VFX entry and restores all tracked rig shader states.
func reset_all() -> void:
	for entry in _active_gpu_sparks:
		_park_gpu_spark(entry)
	_active_gpu_sparks.clear()

	for entry in _active_sand_fans:
		_park_sand_fan(entry)
	_active_sand_fans.clear()

	for entry in _active_hit_cards:
		_park_mesh_entry(entry, _free_hit_cards)
	_active_hit_cards.clear()

	for entry in _active_rings:
		_park_mesh_entry(entry, _free_rings)
	_active_rings.clear()

	for entry in _active_craters:
		_park_mesh_entry(entry, _free_craters)
	_active_craters.clear()

	for entry in _active_dust_rings:
		_park_mesh_entry(entry, _free_dust_rings)
	_active_dust_rings.clear()

	for entry in _active_air_streaks:
		_park_mesh_entry(entry, _free_air_streaks)
	_active_air_streaks.clear()

	for vid in _active_otg_by_id.keys():
		var otg_e: Dictionary = _active_otg_by_id[vid]
		_park_mesh_entry(otg_e, _free_otg_rings)
	_active_otg_by_id.clear()

	for vid in _active_invuln_by_id.keys():
		var inv_e: Dictionary = _active_invuln_by_id[vid]
		_park_mesh_entry(inv_e, _free_invuln_rings)
	_active_invuln_by_id.clear()

	for entry in _active_reach:
		_park_mesh_entry(entry, _reach_pool(int(entry["kind"])))
	_active_reach.clear()

	for rid in _flash_states.keys():
		_restore_saved_mats(_flash_states[rid] as Dictionary, true)
	_flash_states.clear()

	for rid in _invuln_rim_states.keys():
		_restore_saved_mats(_invuln_rim_states[rid] as Dictionary, false)
	_invuln_rim_states.clear()
	_special_dedupe_msec.clear()


## Returns pool telemetry for QA & 60fps performance verification.
func get_pool_stats() -> Dictionary:
	return {
		"prewarmed": _is_prewarmed,
		"active_gpu_sparks": _active_gpu_sparks.size(),
		"active_sand_fans": _active_sand_fans.size(),
		"active_hit_cards": _active_hit_cards.size(),
		"active_rings": _active_rings.size(),
		"active_craters": _active_craters.size(),
		"active_dust_rings": _active_dust_rings.size(),
		"active_air_streaks": _active_air_streaks.size(),
		"active_otg_rings": _active_otg_by_id.size(),
		"active_invuln_rings": _active_invuln_by_id.size(),
		"active_reach_marks": _active_reach.size(),
		"active_hit_flashes": _flash_states.size(),
		"active_invuln_rims": _invuln_rim_states.size(),
	}


# ==============================================================================
# PUBLIC COMBAT VFX API (Restrained Fighting-Game Contract)
# ==============================================================================

## Applies a crisp 4-5 frame (0.06-0.09s) fighting-game hit-blink flash across BOTH
## legacy (_toon_mats) and Modular v2 (_modular_toon_mats) materials without blowing out pose/face.
func trigger_victim_hit_flash(
	victim_rig: Node,
	color: Color = COL_STAGGER_DEFAULT,
	duration: float = 0.075
) -> void:
	var rig := _resolve_rig_node(victim_rig)
	if rig == null or not is_instance_valid(rig):
		return

	var mats := _collect_rig_toon_materials(rig)
	if mats.is_empty():
		return

	var rig_id := rig.get_instance_id()
	var dur := clampf(duration, 0.055, 0.095)
	var saved: Array[Dictionary] = []

	if _flash_states.has(rig_id):
		var prev: Dictionary = _flash_states[rig_id]
		saved = prev["saved"] as Array[Dictionary]
	elif _invuln_rim_states.has(rig_id):
		# Reuse pristine baseline saved before invuln rim so original materials never drift
		var inv_prev: Dictionary = _invuln_rim_states[rig_id]
		saved = _duplicate_saved_baseline(inv_prev["saved"] as Array[Dictionary])
	else:
		saved = _capture_material_baseline(mats)

	var rim_tint := color.lerp(Color(1.0, 0.96, 0.90), 0.35)
	_flash_states[rig_id] = {
		"rig": rig,
		"saved": saved,
		"timer": dur,
		"duration": dur,
		"rim_tint": rim_tint,
	}
	_apply_hit_flash_weight(saved, rim_tint, 1.0)


## Spawns tight, razor-sharp outward hit spark particles (10-16 needles, 0.15-0.22s life)
## plus 1 small directional spark card (scale 0.28-0.42m, alpha <= 0.72) at the exact contact point.
func spawn_victim_hit_particles(
	world_pos: Vector3,
	hit_normal: Vector3,
	color: Color = COL_STAGGER_DEFAULT,
	count: int = 12,
	with_card: bool = true
) -> void:
	if not _is_prewarmed:
		prewarm()
	if not world_pos.is_finite():
		return

	var dir := hit_normal.normalized() if (hit_normal.is_finite() and hit_normal.length_squared() > 0.0001) else Vector3.FORWARD
	var clamped_cnt := clampi(count, 8, 16)
	var is_heavy := clamped_cnt >= 14

	# 1) Tight GPUParticles3D needle burst (zero opaque cubes, zero screen clutter)
	if not _is_headless and not _free_gpu_sparks.is_empty():
		var g_entry: Dictionary = _free_gpu_sparks.pop_back()
		var p: GPUParticles3D = g_entry["node"]
		var pm: ParticleProcessMaterial = g_entry["pm"]
		var mat: StandardMaterial3D = g_entry["mat"]

		p.amount_ratio = clampf(float(clamped_cnt) / float(GPU_SPARK_FIXED_AMOUNT), 0.5, 1.0)
		p.lifetime = 0.21 if is_heavy else 0.165
		pm.direction = dir
		pm.spread = 36.0 if is_heavy else 30.0
		pm.initial_velocity_min = 4.2 if is_heavy else 3.4
		pm.initial_velocity_max = 7.4 if is_heavy else 5.8
		pm.gravity = Vector3(0.0, -7.5, 0.0)
		pm.damping_min = 9.5
		pm.damping_max = 13.5
		pm.scale_min = 0.55 if is_heavy else 0.42
		pm.scale_max = 0.92 if is_heavy else 0.74

		var spark_col := color.lerp(COL_STAGGER_CORE, 0.38)
		mat.albedo_color = Color(spark_col.r, spark_col.g, spark_col.b, 0.86)

		_set_node_pos(p, world_pos)
		p.visible = true
		p.restart()
		p.emitting = true

		g_entry["elapsed"] = 0.0
		g_entry["duration"] = p.lifetime + 0.06
		_active_gpu_sparks.append(g_entry)

	# 2) Single crisp directional impact spark billboard (restrained scale 0.28..0.42m, alpha <= 0.72)
	if with_card and not _free_hit_cards.is_empty():
		var c_entry: Dictionary = _free_hit_cards.pop_back()
		var mi: MeshInstance3D = c_entry["node"]
		var smat: ShaderMaterial = c_entry["mat"]

		var spin := atan2(dir.y, dir.x) + randf_range(-0.22, 0.22)
		var start_s := 0.24 if is_heavy else 0.18
		var end_s := 0.52 if is_heavy else 0.40
		var dur := 0.130 if is_heavy else 0.100

		smat.set_shader_parameter("primary_color", color)
		smat.set_shader_parameter("core_color", COL_STAGGER_CORE)
		smat.set_shader_parameter("alpha_max", 0.72 if is_heavy else 0.66)
		smat.set_shader_parameter("progress", 0.0)
		smat.set_shader_parameter("spin_angle", spin)
		smat.set_shader_parameter("hdr_core_boost", 1.24 if is_heavy else 1.15)

		_set_node_pos(mi, world_pos)
		mi.scale = Vector3.ONE * start_s
		mi.visible = true

		c_entry["elapsed"] = 0.0
		c_entry["duration"] = dur
		c_entry["start_s"] = start_s
		c_entry["end_s"] = end_s
		_active_hit_cards.append(c_entry)


## Main #09 Hit-State Signal Entry Point (1:1 mapping for 5 core hit states + wakeup invuln).
func on_hit_state_entered(
	hit_state: int,
	world_pos: Vector3,
	hit_normal: Vector3 = Vector3.UP,
	meta: Dictionary = {},
	victim_node: Node3D = null
) -> void:
	if not _is_prewarmed:
		prewarm()
	if not world_pos.is_finite():
		return

	var rig := _resolve_rig_node(meta.get("victim_rig", victim_node) as Node)
	var floor_y := _resolve_floor_y(world_pos, victim_node, meta)
	var floor_pos := Vector3(world_pos.x, floor_y, world_pos.z)
	var raw_col: Variant = meta.get("color", meta.get("vfx_color", COL_STAGGER_DEFAULT))
	var tint_col: Color = raw_col as Color if raw_col is Color else COL_STAGGER_DEFAULT
	var hit_kind := str(meta.get("hit_kind", ""))

	match hit_state:
		HitState.STAGGER:
			# 1) STAGGER: Restrained victim hit-flash + tight directional hit sparks ONLY (NO floor ring!)
			clear_otg_ring(victim_node)
			var tier := str(meta.get("tier", ""))
			if tier == "":
				if hit_kind in ["body_crumple", "kneel"]:
					tier = "crumple"
				elif hit_kind in ["heavy", "knockback", "wall_splat"]:
					tier = "heavy"
				else:
					tier = "light"
			var spark_cnt := 15 if tier == "crumple" else (13 if tier == "heavy" else 10)
			var flash_dur := 0.085 if tier != "light" else 0.068
			if rig != null:
				trigger_victim_hit_flash(rig, tint_col, flash_dur)
			spawn_victim_hit_particles(world_pos, hit_normal, tint_col, spark_cnt)

		HitState.AIRBORNE_LAUNCH:
			# 2) AIRBORNE_LAUNCH: Thin cyan (#24E6FF) dual vertical rising rings + light upward particles
			clear_otg_ring(victim_node)
			var launch_col := COL_OTG_MINT if hit_kind == "otg_lift" else COL_LAUNCH_CYAN
			if rig != null:
				trigger_victim_hit_flash(rig, launch_col, 0.078)
			if not bool(meta.get("skip_contact_sparks", false)):
				spawn_victim_hit_particles(world_pos, Vector3.UP, launch_col, 11)

			# Dual staggered hollow rising rings (alpha 0.45, center >= 60% clear)
			_spawn_ring_anim(
				floor_pos + Vector3(0.0, 0.14, 0.0),
				Vector3.UP,
				launch_col,
				COL_LAUNCH_CORE,
				0.45,
				0.42,
				1.02,
				0.28,
				1.05,
				0.0
			)
			_spawn_ring_anim(
				floor_pos + Vector3(0.0, 0.42, 0.0),
				Vector3.UP,
				launch_col,
				COL_LAUNCH_CORE,
				0.38,
				0.34,
				0.82,
				0.26,
				1.22,
				0.045
			)
			# #10 Polish: Removed stray vertical cyan air streak behind victim heels (dual hollow rising rings own AIRBORNE_LAUNCH!)

		HitState.GROUND_BOUNCE:
			# 3) GROUND_BOUNCE: Amber-Gold thin shockwave + crater decal + low outer ring dust (Y <= 0.24m)
			clear_otg_ring(victim_node)
			var bounce_idx := int(meta.get("bounce_index", 1))
			var b_col := COL_BOUNCE_MP2 if bounce_idx >= 2 else COL_BOUNCE_AMBER
			if rig != null:
				trigger_victim_hit_flash(rig, b_col, 0.075)

			# Radial hollow shockwave ring (alpha 0.50)
			_spawn_ring_anim(
				floor_pos + Vector3(0.0, 0.055, 0.0),
				Vector3.UP,
				b_col,
				COL_BOUNCE_CORE,
				0.50,
				0.38,
				1.90,
				0.26,
				0.0,
				0.0
			)
			# Restrained floor crater decal (alpha 0.55, 1.1s fade)
			_spawn_crater_decal(floor_pos + Vector3(0.0, 0.035, 0.0), b_col, 1.38, 0.55, 1.10)
			# Low outer ring flipbook dust (strictly Y <= 0.24m, center empty, alpha 0.42)
			_spawn_dust_ring_flipbook(floor_pos + Vector3(0.0, 0.09, 0.0), COL_DUST_BOUNCE, 0.72, 1.72, 0.42, 0.36, 0.13)
			# Small upward rebound sparks
			spawn_victim_hit_particles(floor_pos + Vector3(0.0, 0.18, 0.0), Vector3.UP, b_col, 10)

		HitState.DOWNED_OTG_PICKUP:
			# 4) DOWNED_OTG_PICKUP: Mint-Lime (#2EE89C) dashed+chevron tactical floor pulse ring
			var otg_dur := clampf(float(meta.get("otg_duration", 1.35)), 0.20, 3.0)
			var otg_avail := bool(meta.get("is_otg_open", meta.get("otg_available", true)))
			if otg_avail:
				_activate_otg_ring(victim_node, floor_pos + Vector3(0.0, 0.04, 0.0), otg_dur)
			else:
				clear_otg_ring(victim_node)

		HitState.HARD_KNOCKDOWN:
			# 5) HARD_KNOCKDOWN: Immediately extinguish OTG ring + subtle low slate landing dust
			clear_otg_ring(victim_node)
			if bool(meta.get("from_direct_hit", false)):
				if rig != null:
					trigger_victim_hit_flash(rig, tint_col, 0.080)
				spawn_victim_hit_particles(world_pos, hit_normal, tint_col, 13)
			_spawn_dust_ring_flipbook(floor_pos + Vector3(0.0, 0.07, 0.0), COL_DUST_HARD_KD, 0.58, 1.32, 0.32, 0.30, 0.08)

		HitState.WAKEUP_INVULN:
			# 6) WAKEUP_INVULN: Cool silver rim + subtle silver floor shield ring
			clear_otg_ring(victim_node)
			var inv_dur := clampf(float(meta.get("duration", 0.75)), 0.15, 2.5)
			set_wakeup_invuln_rim(rig if rig != null else victim_node, true, victim_node, inv_dur)


## Cleanly tears down persistent state cues (OTG pulse ring / wakeup silver ring) when state exits.
func on_hit_state_exited(hit_state: int, victim_node: Node3D, victim_rig: Node = null) -> void:
	match hit_state:
		HitState.DOWNED_OTG_PICKUP:
			clear_otg_ring(victim_node)
		HitState.WAKEUP_INVULN:
			var rig := _resolve_rig_node(victim_rig if victim_rig != null else victim_node)
			set_wakeup_invuln_rim(rig, false, victim_node)


## Called when a downed target is picked up by an OTG strike — extinguishes OTG ring + crisp scoop spark.
func on_otg_pickup_landed(victim_node: Node3D, world_pos: Vector3, hit_dir: Vector3 = Vector3.UP) -> void:
	clear_otg_ring(victim_node)
	var up_dir := (hit_dir + Vector3(0.0, 0.85, 0.0)).normalized()
	spawn_victim_hit_particles(world_pos, up_dir, COL_OTG_MINT, 12)
	_spawn_air_streak(world_pos + Vector3(0.0, 0.35, 0.0), COL_OTG_MINT, 0.44, 0.18)


## Immediately clears any active OTG pulse ring for a given fighter.
func clear_otg_ring(victim_node: Node3D) -> void:
	if victim_node == null:
		return
	var vid := victim_node.get_instance_id()
	if _active_otg_by_id.has(vid):
		var entry: Dictionary = _active_otg_by_id[vid]
		_active_otg_by_id.erase(vid)
		_park_mesh_entry(entry, _free_otg_rings)


## Syncs the OTG floor pulse ring directly to FighterBase.get_otg_window_ratio() every physics tick.
func update_otg_ring_ratio(victim_node: Node3D, remain_ratio: float, world_pos: Vector3) -> void:
	if victim_node == null or not is_instance_valid(victim_node):
		return
	var r := clampf(remain_ratio, 0.0, 1.0)
	if r <= 0.001:
		clear_otg_ring(victim_node)
		return
	if not _is_prewarmed:
		prewarm()
	var vid := victim_node.get_instance_id()
	var floor_p := Vector3(world_pos.x, maxf(world_pos.y, 0.0) + 0.04, world_pos.z)
	if not _active_otg_by_id.has(vid):
		_activate_otg_ring(victim_node, floor_p, 1.40)
	if not _active_otg_by_id.has(vid):
		return
	var e: Dictionary = _active_otg_by_id[vid]
	e["external_ratio"] = r
	e["floor_y"] = floor_p.y
	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]
	_set_node_pos(mi, floor_p)
	var cur_r := lerpf(0.86, 1.08, r)
	mi.scale = Vector3(cur_r * 2.0, 1.0, cur_r * 2.0)
	var quick_fade := clampf(r / 0.14, 0.0, 1.0)
	smat.set_shader_parameter("remain_ratio", r)
	smat.set_shader_parameter("fade_alpha", quick_fade)


## Toggles cool-silver wakeup invulnerability rim across BOTH _toon_mats AND _modular_toon_mats,
## plus a subtle silver floor shield ring (alpha 0.38).
func set_wakeup_invuln_rim(
	victim_rig: Node,
	active: bool,
	victim_node: Node3D = null,
	duration: float = 0.75
) -> void:
	if not _is_prewarmed:
		prewarm()

	var rig := _resolve_rig_node(victim_rig)
	var track_node: Node3D = victim_node
	if track_node == null and victim_rig is Node3D:
		track_node = victim_rig as Node3D

	if active and track_node != null:
		clear_otg_ring(track_node)

	# 1) Character material cool-silver rim (covers both legacy & 6 modular bodies — idempotent on per-frame calls!)
	if rig != null and is_instance_valid(rig):
		var rig_id := rig.get_instance_id()
		if active:
			if _invuln_rim_states.has(rig_id):
				var existing_st: Dictionary = _invuln_rim_states[rig_id]
				existing_st["duration"] = maxf(float(existing_st["duration"]), float(existing_st["elapsed"]) + maxf(0.12, duration))
			else:
				var mats := _collect_rig_toon_materials(rig)
				if not mats.is_empty():
					var saved: Array[Dictionary]
					if _flash_states.has(rig_id):
						saved = _duplicate_saved_baseline((_flash_states[rig_id] as Dictionary)["saved"] as Array[Dictionary])
					else:
						saved = _capture_material_baseline(mats)
					_invuln_rim_states[rig_id] = {
						"rig": rig,
						"saved": saved,
						"elapsed": 0.0,
						"duration": maxf(0.15, duration),
					}
					if not _flash_states.has(rig_id):
						_apply_invuln_rim_pulse(saved, 0.46)
		else:
			if _invuln_rim_states.has(rig_id):
				var prev: Dictionary = _invuln_rim_states[rig_id]
				_invuln_rim_states.erase(rig_id)
				if not _flash_states.has(rig_id):
					_restore_saved_mats(prev, false)

	# 2) Subtle cool-silver floor shield ring (alpha 0.38, center >= 70% clear — idempotent on per-frame calls!)
	if track_node != null and is_instance_valid(track_node):
		var tid := track_node.get_instance_id()
		if active:
			_activate_invuln_floor_ring(track_node, maxf(0.15, duration))
		elif _active_invuln_by_id.has(tid):
			var inv_e: Dictionary = _active_invuln_by_id[tid]
			_active_invuln_by_id.erase(tid)
			_park_mesh_entry(inv_e, _free_invuln_rings)


## Restrained guard / guard-crush cue (optional helper for Stage B wiring).
func spawn_guard_impact(
	world_pos: Vector3,
	hit_normal: Vector3,
	guard_ratio: float = 1.0,
	is_crush: bool = false
) -> void:
	if not _is_prewarmed:
		prewarm()
	if not world_pos.is_finite():
		return
	var g_col := Color(0.22, 0.84, 1.0) if guard_ratio >= 0.65 else (Color(1.0, 0.82, 0.22) if guard_ratio >= 0.30 else Color(1.0, 0.28, 0.22))
	if is_crush:
		g_col = Color(1.0, 0.76, 0.18)
	_spawn_ring_anim(
		world_pos,
		hit_normal,
		g_col,
		COL_STAGGER_CORE,
		0.56 if is_crush else 0.44,
		0.24,
		0.95 if is_crush else 0.54,
		0.22 if is_crush else 0.15,
		0.0,
		0.0
	)
	spawn_victim_hit_particles(world_pos, hit_normal, g_col, 14 if is_crush else 8)


## Phase 5 Archetype Specials Restrained VFX Dispatcher (ZC / ZX / DXC / VXC / ZXC).
## Strictly honors Fighting-Game Restraint: crisp hollow rings, thin wind streaks, fine sand grains,
## zero opaque dust walls, zero fullscreen whiteouts, zero runtime add_child/queue_free.
func play_archetype_special_vfx(
	special_mode: String,
	world_pos: Vector3,
	facing_dir: Vector3,
	accent_col: Color = Color(-1.0, 0.0, 0.0, 1.0)
) -> void:
	if not _is_prewarmed:
		prewarm()
	if not world_pos.is_finite():
		return

	# Guard against repeated per-frame calls during windup/active-frame overlap (e.g. Heavy ZXC impact_progress wait)
	var now_ms := Time.get_ticks_msec()
	var dedupe_key := "%s|%d|%d" % [special_mode, int(round(world_pos.x * 0.5)), int(round(world_pos.z * 0.5))]
	var prev_ms := int(_special_dedupe_msec.get(dedupe_key, -10000))
	if now_ms - prev_ms < 160:
		return
	_special_dedupe_msec[dedupe_key] = now_ms
	if _special_dedupe_msec.size() > 32:
		_special_dedupe_msec.clear()
		_special_dedupe_msec[dedupe_key] = now_ms

	var fwd := Vector3(facing_dir.x, 0.0, facing_dir.z)
	fwd = fwd.normalized() if (fwd.is_finite() and fwd.length_squared() > 0.0001) else Vector3.FORWARD
	var right := fwd.cross(Vector3.UP).normalized()
	var floor_y := maxf(world_pos.y, 0.0)
	var floor_p := Vector3(world_pos.x, floor_y, world_pos.z)
	var has_custom_col := accent_col.r >= 0.0

	var is_agile := special_mode.begins_with("morph_agile_") or special_mode.begins_with("jw_agile_")
	var is_heavy := special_mode.begins_with("morph_heavy_") or special_mode.begins_with("jw_heavy_")
	var default_sig := COL_LAUNCH_CYAN if is_agile else (COL_HEAVY_CRIMSON if is_heavy else COL_BOUNCE_AMBER)
	var sig_col := accent_col if has_custom_col else default_sig
	var core_col := COL_LAUNCH_CORE if is_agile else COL_BOUNCE_CORE

	match special_mode:
		"morph_agile_sand_kick":
			# Agile ZC Sand Kick: 16 fine dark-ochre grit NEEDLES (velocity-aligned, 3.5:1) fanning 2.6-2.9m forward at
			# ankle/shin height (Y=0.12..0.42m, alpha<=0.55, 0.24s). Same grit vocabulary as the auto reach skim
			# (play_reach_vfx): one sand language per move, so no round beads and no white sweep line on top of it.
			var sand_origin := floor_p + Vector3(0.0, 0.22, 0.0) + fwd * 0.45
			var sand_col := accent_col.lerp(COL_SAND_GRIT_FAN, 0.65) if has_custom_col else COL_SAND_GRIT_FAN
			_spawn_sand_fan_burst(sand_origin, fwd, sand_col, 16, 0.24)

		"morph_bal_duck_hook":
			# Balanced ZC Ducking Hook: twin thin flanking dash wind streaks (alpha<=0.42) + compact hook spark
			var dash_col := sig_col.lerp(Color(1.0, 0.96, 0.86), 0.35)
			_spawn_directed_streak(
				floor_p + Vector3(0.0, 0.72, 0.0) + right * 0.36 + fwd * 0.15,
				fwd,
				dash_col,
				0.40,
				0.18,
				0.96,
				0.18,
				fwd * 1.35,
				false
			)
			_spawn_directed_streak(
				floor_p + Vector3(0.0, 0.96, 0.0) - right * 0.34 + fwd * 0.25,
				fwd,
				sig_col,
				0.34,
				0.16,
				0.82,
				0.16,
				fwd * 1.15,
				false
			)
			spawn_victim_hit_particles(floor_p + Vector3(0.0, 0.96, 0.0) + fwd * 0.95, fwd, sig_col, 10)

		"morph_heavy_hand_clap":
			# Heavy ZC Short-Range Hand Clap: dual hollow translucent sonic shockwave rings traveling forward ~2.1m
			# (Y=1.15m, alpha<=0.48 — paired forward-pitched + horizontal sonic wave ensures 360-deg quarter-view readability!)
			var clap_origin := floor_p + Vector3(0.0, 1.15, 0.0) + fwd * 0.55
			# tilted toward the camera just enough to stay an ellipse: seen exactly edge-on by a side-on camera
			# this ring collapsed into a dotted line drawn from the sky to the floor
			var clap_cam := get_viewport().get_camera_3d() if is_inside_tree() else null
			var sonic_norm := _ring_normal_for_view((fwd + Vector3(0.0, 0.34, 0.0)).normalized(), clap_origin, clap_cam.global_position if clap_cam != null else Vector3.INF)
			_spawn_ring_anim(
				clap_origin,
				sonic_norm,
				sig_col,
				core_col,
				0.48,
				0.26,
				0.96,
				0.22,
				0.0,
				0.0,
				fwd * 1.48
			)
			_spawn_ring_anim(
				clap_origin + fwd * 0.14,
				Vector3.UP,
				sig_col.lightened(0.18),
				core_col,
				0.44,
				0.20,
				0.92,
				0.22,
				0.0,
				0.025,
				fwd * 1.38
			)
			# a few needles only, no radial spark card: the card is the HIT's starburst, and a second one on the
			# attacker's own hands made the clap look like it landed in two places
			spawn_victim_hit_particles(clap_origin + fwd * 0.10, fwd, sig_col, 8, false)

		"morph_agile_zx_launch":
			# Agile ZX Launcher: thin cyan dual rising rings + flanking air streak + upward sparks
			_spawn_ring_anim(floor_p + Vector3(0.0, 0.14, 0.0) + fwd * 0.35, Vector3.UP, sig_col, core_col, 0.45, 0.38, 1.05, 0.26, 1.05, 0.0)
			_spawn_ring_anim(floor_p + Vector3(0.0, 0.42, 0.0) + fwd * 0.35, Vector3.UP, sig_col, core_col, 0.36, 0.30, 0.84, 0.24, 1.20, 0.04)
			_spawn_air_streak(floor_p + Vector3(0.0, 0.50, 0.0) + right * 0.48, sig_col, 0.38, 0.22)
			spawn_victim_hit_particles(floor_p + Vector3(0.0, 0.85, 0.0) + fwd * 0.65, Vector3.UP, sig_col, 10)

		"morph_bal_zx_bounce", "morph_bal_dxc_extend":
			# Balanced ZX / DXC: thin amber shockwave ring + tight directional spark (+ dash streak on DXC)
			var impact_p := floor_p + fwd * 0.95
			_spawn_ring_anim(impact_p + Vector3(0.0, 0.06, 0.0), Vector3.UP, sig_col, core_col, 0.46, 0.34, 1.55, 0.24, 0.0, 0.0)
			if special_mode == "morph_bal_dxc_extend":
				_spawn_directed_streak(floor_p + Vector3(0.0, 0.85, 0.0) + right * 0.34, fwd, sig_col, 0.40, 0.18, 0.95, 0.18, fwd * 1.30, false)
			spawn_victim_hit_particles(impact_p + Vector3(0.0, 0.72, 0.0), fwd, sig_col, 11)

		"morph_heavy_zx_pound", "morph_heavy_dxc_lockon", "morph_heavy_vxc_slam":
			# Heavy ZX / DXC / VXC: restrained deep amber-crimson floor shockwave + crater + low outer dust (Y<=0.22m)
			var slam_p := floor_p + fwd * 1.05
			_spawn_ring_anim(slam_p + Vector3(0.0, 0.06, 0.0), Vector3.UP, sig_col, core_col, 0.50, 0.38, 1.82, 0.26, 0.0, 0.0)
			_spawn_crater_decal(slam_p + Vector3(0.0, 0.035, 0.0), sig_col, 1.24, 0.48, 0.95)
			_spawn_dust_ring_flipbook(slam_p + Vector3(0.0, 0.08, 0.0), COL_DUST_BOUNCE, 0.66, 1.55, 0.38, 0.32, 0.11)
			if special_mode == "morph_heavy_dxc_lockon":
				_spawn_ring_anim(floor_p + Vector3(0.0, 1.05, 0.0) + fwd * 0.45, fwd, sig_col, core_col, 0.42, 0.24, 0.82, 0.20, 0.0, 0.0, fwd * 1.20)
			spawn_victim_hit_particles(slam_p + Vector3(0.0, 0.28, 0.0), Vector3.UP, sig_col, 12)

		_:
			if special_mode.ends_with("_zxc") or special_mode.contains("zxc"):
				# 3-Archetype Super Special (*_zxc): unmistakable 3-tier thin focus rings + crisp sparks (ZERO whiteout!)
				var focus_p := floor_p + fwd * 0.90
				if is_agile:
					# rises stop at the attacker's head height (<= ~1.7 m), never as a halo floating over it
					_spawn_ring_anim(focus_p + Vector3(0.0, 0.14, 0.0), Vector3.UP, sig_col, core_col, 0.50, 0.40, 1.35, 0.28, 1.05, 0.0)
					_spawn_ring_anim(focus_p + Vector3(0.0, 0.44, 0.0), Vector3.UP, sig_col.lightened(0.18), core_col, 0.42, 0.32, 1.15, 0.26, 1.10, 0.045)
					_spawn_ring_anim(focus_p + Vector3(0.0, 0.72, 0.0), Vector3.UP, sig_col, core_col, 0.34, 0.26, 0.95, 0.24, 0.95, 0.09)
					_spawn_air_streak(focus_p + Vector3(0.0, 0.55, 0.0) + right * 0.52, sig_col, 0.42, 0.24)
					_spawn_air_streak(focus_p + Vector3(0.0, 0.65, 0.0) - right * 0.52, sig_col, 0.38, 0.24)
					spawn_victim_hit_particles(focus_p + Vector3(0.0, 0.95, 0.0), (fwd + Vector3.UP * 0.6).normalized(), sig_col, 14)
				elif is_heavy:
					var h_sonic_norm := (fwd + Vector3(0.0, 0.34, 0.0)).normalized()
					_spawn_ring_anim(focus_p + Vector3(0.0, 0.06, 0.0), Vector3.UP, sig_col, core_col, 0.52, 0.42, 2.15, 0.30, 0.0, 0.0)
					_spawn_ring_anim(focus_p + Vector3(0.0, 0.12, 0.0), Vector3.UP, COL_BOUNCE_AMBER, core_col, 0.42, 0.28, 1.55, 0.26, 0.0, 0.05)
					_spawn_ring_anim(floor_p + Vector3(0.0, 1.05, 0.0) + fwd * 0.55, h_sonic_norm, sig_col, core_col, 0.44, 0.26, 1.08, 0.24, 0.0, 0.07, fwd * 1.45)
					_spawn_crater_decal(focus_p + Vector3(0.0, 0.035, 0.0), sig_col, 1.48, 0.52, 1.15)
					_spawn_dust_ring_flipbook(focus_p + Vector3(0.0, 0.08, 0.0), COL_DUST_BOUNCE, 0.74, 1.80, 0.40, 0.36, 0.12)
					spawn_victim_hit_particles(focus_p + Vector3(0.0, 0.50, 0.0), Vector3.UP, sig_col, 14)
				else:
					var b_sonic_norm := (fwd + Vector3(0.0, 0.34, 0.0)).normalized()
					_spawn_ring_anim(focus_p + Vector3(0.0, 0.06, 0.0), Vector3.UP, sig_col, core_col, 0.50, 0.38, 1.85, 0.28, 0.0, 0.0)
					_spawn_ring_anim(focus_p + Vector3(0.0, 0.10, 0.0), Vector3.UP, sig_col.lightened(0.20), core_col, 0.38, 0.26, 1.38, 0.24, 0.0, 0.05)
					_spawn_ring_anim(floor_p + Vector3(0.0, 0.98, 0.0) + fwd * 0.52, b_sonic_norm, sig_col, core_col, 0.46, 0.24, 0.98, 0.24, 0.0, 0.03, fwd * 1.42)
					_spawn_directed_streak(floor_p + Vector3(0.0, 0.92, 0.0) + right * 0.42, fwd, sig_col, 0.42, 0.22, 1.05, 0.20, fwd * 1.50, false)
					_spawn_directed_streak(floor_p + Vector3(0.0, 0.72, 0.0) - right * 0.38, fwd, sig_col.lightened(0.18), 0.36, 0.20, 0.92, 0.18, fwd * 1.32, false)
					spawn_victim_hit_particles(focus_p + Vector3(0.0, 0.95, 0.0), fwd, sig_col, 14)
			else:
				# Clean fallback for any newly added archetype special ID
				_spawn_ring_anim(floor_p + Vector3(0.0, 0.08, 0.0) + fwd * 0.75, Vector3.UP, sig_col, core_col, 0.44, 0.32, 1.35, 0.22, 0.0, 0.0)
				spawn_victim_hit_particles(floor_p + Vector3(0.0, 0.90, 0.0) + fwd * 0.80, fwd, sig_col, 10)


# ==============================================================================
# FRAME UPDATE (Zero-Allocation Deterministic Tick)
# ==============================================================================

func _process(delta: float) -> void:
	if not _is_prewarmed:
		return

	if _pso_warmup_frames_left > 0:
		_pso_warmup_frames_left -= 1
		if _pso_warmup_frames_left == 0:
			_end_pso_warmup()
		return

	_tick_gpu_sparks(delta)
	_tick_sand_fans(delta)
	_tick_hit_cards(delta)
	_tick_rings(delta)
	_tick_craters(delta)
	_tick_dust_rings(delta)
	_tick_air_streaks(delta)
	_tick_reach_marks(delta)
	_tick_otg_rings(delta)
	_tick_invuln_rings(delta)
	_tick_hit_flashes(delta)
	_tick_invuln_rims(delta)


func _tick_gpu_sparks(delta: float) -> void:
	for i in range(_active_gpu_sparks.size() - 1, -1, -1):
		var e: Dictionary = _active_gpu_sparks[i]
		e["elapsed"] = float(e["elapsed"]) + delta
		if float(e["elapsed"]) >= float(e["duration"]):
			_active_gpu_sparks.remove_at(i)
			_park_gpu_spark(e)


func _tick_sand_fans(delta: float) -> void:
	for i in range(_active_sand_fans.size() - 1, -1, -1):
		var e: Dictionary = _active_sand_fans[i]
		e["elapsed"] = float(e["elapsed"]) + delta
		if float(e["elapsed"]) >= float(e["duration"]):
			_active_sand_fans.remove_at(i)
			_park_sand_fan(e)


func _tick_hit_cards(delta: float) -> void:
	for i in range(_active_hit_cards.size() - 1, -1, -1):
		var e: Dictionary = _active_hit_cards[i]
		var elapsed := float(e["elapsed"]) + delta
		var dur := float(e["duration"])
		if elapsed >= dur:
			_active_hit_cards.remove_at(i)
			_park_mesh_entry(e, _free_hit_cards)
			continue
		e["elapsed"] = elapsed
		var t := clampf(elapsed / dur, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 2.8)
		var mi: MeshInstance3D = e["node"]
		var smat: ShaderMaterial = e["mat"]
		mi.scale = Vector3.ONE * lerpf(float(e["start_s"]), float(e["end_s"]), ease_t)
		smat.set_shader_parameter("progress", t)


func _tick_rings(delta: float) -> void:
	for i in range(_active_rings.size() - 1, -1, -1):
		var e: Dictionary = _active_rings[i]
		var delay := float(e["delay"])
		if delay > 0.0:
			delay -= delta
			e["delay"] = delay
			if delay <= 0.0:
				(e["node"] as MeshInstance3D).visible = true
			continue
		var elapsed := float(e["elapsed"]) + delta
		var dur := float(e["duration"])
		if elapsed >= dur:
			_active_rings.remove_at(i)
			_park_mesh_entry(e, _free_rings)
			continue
		e["elapsed"] = elapsed
		var t := clampf(elapsed / dur, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 2.6)
		var mi: MeshInstance3D = e["node"]
		var smat: ShaderMaterial = e["mat"]
		var cur_r := lerpf(float(e["start_r"]), float(e["end_r"]), ease_t)
		mi.scale = Vector3(cur_r * 2.0, 1.0, cur_r * 2.0)
		var travel: Vector3 = e.get("travel_vec", Vector3.ZERO) as Vector3
		var rise_y := float(e["rise_y"])
		if travel.length_squared() > 0.0001 or rise_y > 0.001:
			var base_p: Vector3 = e["base_pos"]
			_set_node_pos(mi, base_p + (travel + Vector3(0.0, rise_y, 0.0)) * ease_t)
		smat.set_shader_parameter("progress", t)


func _tick_craters(delta: float) -> void:
	for i in range(_active_craters.size() - 1, -1, -1):
		var e: Dictionary = _active_craters[i]
		var elapsed := float(e["elapsed"]) + delta
		var dur := float(e["duration"])
		if elapsed >= dur:
			_active_craters.remove_at(i)
			_park_mesh_entry(e, _free_craters)
			continue
		e["elapsed"] = elapsed
		var t := clampf(elapsed / dur, 0.0, 1.0)
		var mi: MeshInstance3D = e["node"]
		var smat: ShaderMaterial = e["mat"]
		var pop := clampf(elapsed / 0.07, 0.0, 1.0)
		var diam := float(e["diam"]) * lerpf(0.68, 1.0, 1.0 - pow(1.0 - pop, 2.5))
		mi.scale = Vector3(diam, 1.0, diam)
		smat.set_shader_parameter("progress", t)


func _tick_dust_rings(delta: float) -> void:
	for i in range(_active_dust_rings.size() - 1, -1, -1):
		var e: Dictionary = _active_dust_rings[i]
		var elapsed := float(e["elapsed"]) + delta
		var dur := float(e["duration"])
		if elapsed >= dur:
			_active_dust_rings.remove_at(i)
			_park_mesh_entry(e, _free_dust_rings)
			continue
		e["elapsed"] = elapsed
		var t := clampf(elapsed / dur, 0.0, 1.0)
		var ease_t := 1.0 - pow(1.0 - t, 2.2)
		var mi: MeshInstance3D = e["node"]
		var smat: ShaderMaterial = e["mat"]
		var cur_r := lerpf(float(e["start_r"]), float(e["end_r"]), ease_t)
		mi.scale = Vector3(cur_r * 2.0, 1.0, cur_r * 2.0)
		# Strictly clamp dust height <= 0.24m above floor so fighter pose is NEVER occluded
		var base_p: Vector3 = e["base_pos"]
		var lift := minf(float(e["max_lift_y"]), 0.15) * ease_t
		_set_node_pos(mi, base_p + Vector3(0.0, lift, 0.0))
		smat.set_shader_parameter("progress", t)


func _tick_air_streaks(delta: float) -> void:
	for i in range(_active_air_streaks.size() - 1, -1, -1):
		var e: Dictionary = _active_air_streaks[i]
		var elapsed := float(e["elapsed"]) + delta
		var dur := float(e["duration"])
		if elapsed >= dur:
			_active_air_streaks.remove_at(i)
			_park_mesh_entry(e, _free_air_streaks)
			continue
		e["elapsed"] = elapsed
		var t := clampf(elapsed / dur, 0.0, 1.0)
		var mi: MeshInstance3D = e["node"]
		var smat: ShaderMaterial = e["mat"]
		var base_p: Vector3 = e["base_pos"]
		var travel: Vector3 = e.get("travel_vec", Vector3(0.0, 0.85, 0.0)) as Vector3
		_set_node_pos(mi, base_p + travel * (1.0 - pow(1.0 - t, 2.2)))
		smat.set_shader_parameter("progress", t)


func _tick_reach_marks(delta: float) -> void:
	if _active_reach.is_empty():
		return
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var cam_pos := cam.global_position if cam != null else Vector3.INF
	for i in range(_active_reach.size() - 1, -1, -1):
		var e: Dictionary = _active_reach[i]
		var hold := float(e["hold"])
		if hold > 0.0:
			e["hold"] = hold - delta  # the arrival ring stands still while the hit is frozen (hitstop)
		else:
			e["elapsed"] = float(e["elapsed"]) + delta
		if float(e["elapsed"]) >= float(e["duration"]):
			_active_reach.remove_at(i)
			_park_mesh_entry(e, _reach_pool(int(e["kind"])))
			continue
		_pose_reach_mark(e, cam_pos)


## One reach mark at its current age, animated ON TWOS (age snapped to 1/30 s): rings widen and erode in 2-frame
## cel steps like a hand-timed fighting-game effect instead of a smooth mobile tween.
## Negative elapsed = not started yet (hidden); positive start = pre-rolled (already ageing at the hit check).
func _pose_reach_mark(e: Dictionary, cam_pos: Vector3) -> void:
	var mi: MeshInstance3D = e["node"]
	var raw := float(e["elapsed"])
	if raw < 0.0:
		mi.visible = false
		return
	var dur := float(e["duration"])
	var t := clampf(floorf(raw / REACH_TICK + 0.001) * REACH_TICK / dur, 0.0, 1.0)
	var kind := int(e["kind"])
	if kind == REACH_GRIT:
		# a grit needle on its parabola base_pos -> p1, head along its velocity, flat side to the camera
		var p0: Vector3 = e["base_pos"]
		var p1: Vector3 = e["p1"]
		var apex := float(e["apex"])
		var pos := p0.lerp(p1, t) + Vector3.UP * (4.0 * apex * t * (1.0 - t))
		var x := ((p1 - p0) + Vector3.UP * (4.0 * apex * (1.0 - 2.0 * t))).normalized()
		var view := (cam_pos - pos) if cam_pos.is_finite() else Vector3.BACK
		var zf := view - x * view.dot(x)
		zf = zf.normalized() if zf.length_squared() > 0.000001 else x.cross(Vector3.UP).normalized()
		var ln := float(e["len"])
		mi.global_transform = Transform3D(Basis(x * ln, zf.cross(x) * (ln / 4.0), zf), pos)
	else:
		var ease_t := 1.0 - pow(1.0 - t, 2.4)
		var pop := float(e["pop"])
		if pop > 0.0:
			ease_t = 1.0 - pow(1.0 - clampf(t / pop, 0.0, 1.0), 3.0)  # the arrival ring snaps open, then holds
		var s := lerpf(float(e["size0"]), float(e["size1"]), ease_t)
		var p: Vector3 = (e["base_pos"] as Vector3) + (e["drift"] as Vector3) * ease_t
		if kind == REACH_PUFF:
			var hgt := s * float(VfxMaskForge.PUFF_H) / float(VfxMaskForge.PUFF_W)
			mi.scale = Vector3(s, hgt, 1.0)
			p.y += 0.5 * hgt + float(e["rise"]) * ease_t
		else:
			var bs := (e["rot"] as Basis) * Basis.from_scale(Vector3(s, 1.0, s))
			var dent := float(e.get("dent", 1.0))
			if dent < 0.999:
				# squash along world up (a crumpled body dents the arrival ring)
				var dk := 1.0 - dent
				bs = Basis(bs.x - Vector3.UP * (dk * bs.x.y), bs.y - Vector3.UP * (dk * bs.y.y), bs.z - Vector3.UP * (dk * bs.z.y))
			mi.basis = bs
		_set_node_pos(mi, p)
	mi.visible = true
	(e["mat"] as ShaderMaterial).set_shader_parameter("progress", t)


func _tick_otg_rings(delta: float) -> void:
	var to_remove: Array[int] = []
	for vid in _active_otg_by_id.keys():
		var e: Dictionary = _active_otg_by_id[vid]
		var elapsed := float(e["elapsed"]) + delta
		var dur := float(e["duration"])
		var target_v: Variant = e["victim"]
		var has_target := is_instance_valid(target_v) and (target_v is Node3D) and (target_v as Node3D).is_inside_tree()
		var ext_ratio := float(e.get("external_ratio", -1.0))
		if ext_ratio >= 0.0:
			if ext_ratio <= 0.001 or (e["had_victim"] and not has_target):
				to_remove.append(int(vid))
			continue
		if elapsed >= dur or (e["had_victim"] and not has_target):
			to_remove.append(int(vid))
			continue
		e["elapsed"] = elapsed
		var remain := clampf(1.0 - (elapsed / dur), 0.0, 1.0)
		var mi: MeshInstance3D = e["node"]
		var smat: ShaderMaterial = e["mat"]
		if has_target:
			var t_pos := _get_node_pos(target_v as Node3D)
			_set_node_pos(mi, Vector3(t_pos.x, float(e["floor_y"]), t_pos.z))
		# Gently contract ring radius from 1.08m -> 0.88m as OTG window expires
		var cur_r := lerpf(0.88, 1.08, remain)
		mi.scale = Vector3(cur_r * 2.0, 1.0, cur_r * 2.0)
		var quick_fade := clampf(remain / 0.14, 0.0, 1.0)
		smat.set_shader_parameter("remain_ratio", remain)
		smat.set_shader_parameter("fade_alpha", quick_fade)

	for vid in to_remove:
		var e: Dictionary = _active_otg_by_id[vid]
		_active_otg_by_id.erase(vid)
		_park_mesh_entry(e, _free_otg_rings)


func _tick_invuln_rings(delta: float) -> void:
	var to_remove: Array[int] = []
	for tid in _active_invuln_by_id.keys():
		var e: Dictionary = _active_invuln_by_id[tid]
		var elapsed := float(e["elapsed"]) + delta
		var dur := float(e["duration"])
		var target_v: Variant = e["victim"]
		var has_target := is_instance_valid(target_v) and (target_v is Node3D) and (target_v as Node3D).is_inside_tree()
		if elapsed >= dur or not has_target:
			to_remove.append(int(tid))
			continue
		e["elapsed"] = elapsed
		var remain := clampf(1.0 - (elapsed / dur), 0.0, 1.0)
		var mi: MeshInstance3D = e["node"]
		var smat: ShaderMaterial = e["mat"]
		var t_pos := _get_node_pos(target_v as Node3D)
		_set_node_pos(mi, Vector3(t_pos.x, maxf(t_pos.y, 0.0) + 0.045, t_pos.z))
		var end_fade := clampf(remain / 0.18, 0.0, 1.0)
		var cur_r := lerpf(0.58, 0.80, end_fade)
		mi.scale = Vector3(cur_r * 2.0, 1.0, cur_r * 2.0)
		smat.set_shader_parameter("fade_alpha", end_fade)

	for tid in to_remove:
		var e: Dictionary = _active_invuln_by_id[tid]
		_active_invuln_by_id.erase(tid)
		_park_mesh_entry(e, _free_invuln_rings)


func _tick_hit_flashes(delta: float) -> void:
	var done_ids: Array[int] = []
	for rid in _flash_states.keys():
		var st: Dictionary = _flash_states[rid]
		var rig_v: Variant = st["rig"]
		if not is_instance_valid(rig_v) or not (rig_v is Node):
			done_ids.append(int(rid))
			continue
		var rem := float(st["timer"]) - delta
		st["timer"] = rem
		if rem <= 0.0:
			done_ids.append(int(rid))
			continue
		var frac := clampf(rem / maxf(float(st["duration"]), 0.001), 0.0, 1.0)
		# Crisp 2-beat blink envelope: sharp hold on first 60%, fast clean decay on last 40%
		var weight := 1.0 if frac > 0.42 else (frac / 0.42)
		_apply_hit_flash_weight(st["saved"] as Array[Dictionary], st["rim_tint"] as Color, weight)

	for rid in done_ids:
		var st: Dictionary = _flash_states[rid]
		_flash_states.erase(rid)
		if _invuln_rim_states.has(rid):
			# Hand back smoothly to active wakeup silver rim
			var inv_st: Dictionary = _invuln_rim_states[rid]
			_apply_invuln_rim_pulse(inv_st["saved"] as Array[Dictionary], 0.44)
		else:
			_restore_saved_mats(st, true)


func _tick_invuln_rims(delta: float) -> void:
	var done_ids: Array[int] = []
	for rid in _invuln_rim_states.keys():
		var st: Dictionary = _invuln_rim_states[rid]
		var rig_v: Variant = st["rig"]
		if not is_instance_valid(rig_v) or not (rig_v is Node):
			done_ids.append(int(rid))
			continue
		var elapsed := float(st["elapsed"]) + delta
		st["elapsed"] = elapsed
		var dur := float(st["duration"])
		if elapsed >= dur:
			done_ids.append(int(rid))
			continue
		if _flash_states.has(rid):
			continue
		var remain := clampf(1.0 - (elapsed / dur), 0.0, 1.0)
		var fade := clampf(remain / 0.18, 0.0, 1.0)
		var pulse := 0.36 + 0.16 * (0.5 + 0.5 * sin(elapsed * TAU * 3.5))
		_apply_invuln_rim_pulse(st["saved"] as Array[Dictionary], pulse * fade)

	for rid in done_ids:
		var st: Dictionary = _invuln_rim_states[rid]
		_invuln_rim_states.erase(rid)
		if not _flash_states.has(rid):
			_restore_saved_mats(st, false)


# ==============================================================================
# INTERNAL SPAWN HELPERS (Parked Pool Reuse)
# ==============================================================================

func _spawn_ring_anim(
	world_pos: Vector3,
	normal: Vector3,
	primary: Color,
	core: Color,
	alpha_max: float,
	start_r: float,
	end_r: float,
	duration: float,
	rise_y: float,
	delay: float,
	travel_vec: Vector3 = Vector3.ZERO
) -> void:
	if _free_rings.is_empty():
		return
	var e: Dictionary = _free_rings.pop_back()
	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]

	smat.set_shader_parameter("primary_color", primary)
	smat.set_shader_parameter("core_color", core)
	smat.set_shader_parameter("alpha_max", clampf(alpha_max, 0.0, 0.65))
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("spin_angle", randf_range(-PI, PI))
	smat.set_shader_parameter("spin_speed", 1.2 if (rise_y > 0.01 or travel_vec.length_squared() > 0.01) else 0.45)

	_set_node_pos(mi, world_pos)
	var n := normal.normalized() if (normal.is_finite() and normal.length_squared() > 0.0001) else Vector3.UP
	if n.dot(Vector3.UP) > 0.995:
		mi.basis = Basis.IDENTITY
	elif n.dot(Vector3.UP) < -0.995:
		mi.basis = Basis(Vector3.RIGHT, PI)
	else:
		mi.basis = Basis(Quaternion(Vector3.UP, n))
	mi.scale = Vector3(start_r * 2.0, 1.0, start_r * 2.0)
	mi.visible = (delay <= 0.0)

	e["elapsed"] = 0.0
	e["duration"] = maxf(0.08, duration)
	e["start_r"] = start_r
	e["end_r"] = end_r
	e["rise_y"] = rise_y
	e["travel_vec"] = travel_vec
	e["delay"] = delay
	e["base_pos"] = world_pos
	_active_rings.append(e)


func _spawn_crater_decal(world_pos: Vector3, rim_tint: Color, radius: float, alpha_max: float, duration: float) -> void:
	if _free_craters.is_empty():
		return
	var e: Dictionary = _free_craters.pop_back()
	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]

	smat.set_shader_parameter("rim_tint", rim_tint)
	smat.set_shader_parameter("alpha_max", clampf(alpha_max, 0.0, 0.60))
	smat.set_shader_parameter("progress", 0.0)

	var diam := clampf(radius * 2.0, 0.8, 3.4)
	_set_node_pos(mi, world_pos)
	mi.rotation = Vector3(0.0, randf_range(-PI, PI), 0.0)
	mi.scale = Vector3(diam * 0.72, 1.0, diam * 0.72)
	mi.visible = true

	e["elapsed"] = 0.0
	e["duration"] = maxf(0.30, duration)
	e["diam"] = diam
	_active_craters.append(e)


func _spawn_dust_ring_flipbook(
	world_pos: Vector3,
	tint: Color,
	start_r: float,
	end_r: float,
	alpha_max: float,
	duration: float,
	max_lift_y: float
) -> void:
	if _free_dust_rings.is_empty():
		return
	var e: Dictionary = _free_dust_rings.pop_back()
	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]

	smat.set_shader_parameter("tint_color", tint)
	smat.set_shader_parameter("alpha_max", clampf(alpha_max, 0.0, 0.45))
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("spin_angle", randf_range(-PI, PI))

	_set_node_pos(mi, world_pos)
	mi.rotation = Vector3.ZERO
	mi.scale = Vector3(start_r * 2.0, 1.0, start_r * 2.0)
	mi.visible = true

	e["elapsed"] = 0.0
	e["duration"] = maxf(0.16, duration)
	e["start_r"] = start_r
	e["end_r"] = end_r
	e["max_lift_y"] = clampf(max_lift_y, 0.0, 0.15)
	e["base_pos"] = world_pos
	_active_dust_rings.append(e)


func _spawn_air_streak(world_pos: Vector3, primary: Color, alpha_max: float, duration: float) -> void:
	if _free_air_streaks.is_empty():
		return
	var e: Dictionary = _free_air_streaks.pop_back()
	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]

	smat.set_shader_parameter("mask_tex", _tex_slash_trail)  # pooled entry may still hold a forged mask
	smat.set_shader_parameter("primary_color", primary)
	smat.set_shader_parameter("core_color", COL_LAUNCH_CORE)
	smat.set_shader_parameter("alpha_max", clampf(alpha_max, 0.0, 0.52))
	smat.set_shader_parameter("progress", 0.0)

	_set_node_pos(mi, world_pos)
	# Orient horizontal streak texture vertically (+Y upward) as a thin crossed ribbon
	mi.rotation_degrees = Vector3(0.0, randf_range(-25.0, 25.0), 90.0)
	mi.scale = Vector3(0.92, 0.24, 1.0)
	mi.visible = true

	e["elapsed"] = 0.0
	e["duration"] = maxf(0.10, duration)
	e["base_pos"] = world_pos
	e["travel_vec"] = Vector3(0.0, 0.85, 0.0)
	_active_air_streaks.append(e)


func _spawn_directed_streak(
	world_pos: Vector3,
	dir: Vector3,
	primary: Color,
	alpha_max: float,
	duration: float,
	length_m: float,
	width_m: float,
	travel_vec: Vector3,
	flat_horizontal: bool = false,
	pitch_rad: float = 0.0,
	mask: Texture2D = null
) -> void:
	if _free_air_streaks.is_empty():
		return
	var e: Dictionary = _free_air_streaks.pop_back()
	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]

	smat.set_shader_parameter("mask_tex", mask if mask != null else _tex_slash_trail)
	smat.set_shader_parameter("primary_color", primary)
	smat.set_shader_parameter("core_color", primary.lerp(Color(1.0, 0.98, 0.92), 0.55))
	smat.set_shader_parameter("alpha_max", clampf(alpha_max, 0.0, 0.45))
	smat.set_shader_parameter("progress", 0.0)

	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length_squared() > 0.0001 else Vector3.FORWARD
	var yaw := atan2(-d.z, d.x)
	_set_node_pos(mi, world_pos)
	if flat_horizontal:
		# Lie flat parallel to floor (UV.x points along forward dir d)
		mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
	else:
		# Vertical wind-ribbon plane aligned along forward travel direction (pitch tilts the tip up/down inside that plane)
		mi.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, pitch_rad)
	mi.scale = Vector3(maxf(0.25, length_m), maxf(0.08, width_m), 1.0)
	mi.visible = true

	e["elapsed"] = 0.0
	e["duration"] = maxf(0.10, duration)
	e["base_pos"] = world_pos
	e["travel_vec"] = travel_vec
	_active_air_streaks.append(e)


## Auto reach VFX, drawn at the hit check of a LANDED long-reach martial hit (whiffs draw nothing: an air chain
## with nobody at the end would read as a projectile). The air pressure that already crossed the gap from the
## striking limb to the victim's body surface: a small RELEASE ring at the limb, 0-3 hollow broken MID rings on the
## path, and the ARRIVAL ring that pops at the contact (analytic rings, shaders/vfx_reach_pressure.gdshader).
## Every move gets its own picture from its own data, by rule (no per-move art):
##   - opts.kind (fighter_base._reach_classify: from the style the rig REALLY plays, special mode, socket, limb
##     velocity) picks the path and how the ring planes turn: jab/piston straight (jab = arrival-led, piston =
##     even same-size rings on an even beat), hook/round a sideways arc tilted until the camera can read it with the
##     rings twisting out of it, rise a scoop with rings stepping up and tipping skyward, chop over the top with rings
##     tipping down, spin a corkscrew + a hip ring, dive a straight fall, push a pincer of two arrival rings, sweep /
##     pound a floor skim of sand puffs + grit (_play_reach_skim)
##   - data modifiers bend it further: launch / slam open the arrival ring's widest gap up / down (and tip it),
##     crumple dents it, push drifts it forward and grows the rings toward the victim, a guard break doubles its
##     rim, a second MP bounce echoes it 50 ms late, dash bunches the rings at the limb and
##     kicks up floor skips, snap / charged windups take a ring away / add one, the move's element picks the
##     hairline style (zigzag lightning, curling flame, ember-broken magma)
##   - body (REACH_BODY) sets size, stroke weight, life, beat, ring cap, bend; weapon sets the ends (bare = needle
##     tips + long hairline barbs, gloves = blunt round ends, broader contact, few short hairlines)
##   - variation: left / right limbs mirror the bend, multi-hit moves draw only the arrival until the finisher
##     (which draws the whole chain x1.2), alternate hits tilt the other way, the same move mashed within 1 s mirrors
##     its bend; small size / angle jitter is seeded by the cast (same cast = same picture)
##   - only the piston draws a LINE of rings (3 on a long gap); swings (hook / round / chop / spin / dive) keep <= 2
##   - compact (short gap, no mid ring fits): no release, no double rim, the arrival alone + one cue of its kind
##     (chop falls in two steps, rise climbs in two, piston thumps twice, a fist dive stacks a column, a belly dive
##     lays a broad lid, a shoving chop punches through a shell) instead of three rings piled into half a metre
##   - Jungwon's dedicated effects keep their span: rings / floor marks inside opts.cover_x / floor_x are skipped
##     and a contact inside it draws nothing (fighter_base REACH_JW_COVER + the basic-move limb whip, whose real
##     crescent radius is covered; while it is on screen it owns the limb end, so no release ring)
##   - nothing is drawn inside the attacker's own body (opts.body_r; wider at head height)
## Each ring is pre-aged by how long the wave needed to get there (limb-side rings are half eroded at the check),
## the arrival ring stands still through the attacker's hitstop and snaps open when it releases.
func play_reach_vfx(limb: Vector3, tip: Vector3, low_sweep: bool, col: Color, seed: int, opts: Dictionary = {}) -> void:
	if not _is_prewarmed:
		prewarm()
	if _is_headless:
		return
	var span := tip - limb
	if not span.is_finite() or Vector2(span.x, span.z).length() < 0.5:
		return
	var hit_index := int(opts.get("hit_index", 0))
	_reach_rng.seed = hash(Vector3i(seed, hit_index, 7))
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var kind := str(opts.get("kind", "sweep" if low_sweep else "jab"))
	var look := _reach_look(col, opts)
	if kind == "sweep" or kind == "pound":
		_play_reach_skim(limb, tip, look, seed, opts, cam)
		return
	_play_reach_rings(limb, tip, look, seed, opts, cam.global_position if cam != null else Vector3.INF)


## Per-body ring grammar. k_s arrival size, k_r ring radius, life (s), stagger (age step between rings, s), pop_f
## (frames for the arrival ring to snap open), ring_max (mid rings), bow (bend scale), grow (mid ring growth over
## its life), arc_w (stroke width m), s1 (arrival overshoot).
const REACH_BODY := {
	"agile": {"k_s": 0.90, "k_r": 0.85, "life": 0.14, "stagger": 0.030, "pop_f": 1.0, "ring_max": 3, "bow": 1.10, "grow": 1.30, "arc_w": 0.022, "s1": 1.03},
	"balanced": {"k_s": 1.00, "k_r": 1.00, "life": 0.16, "stagger": 0.040, "pop_f": 2.0, "ring_max": 3, "bow": 1.00, "grow": 1.22, "arc_w": 0.028, "s1": 1.03},
	"heavy": {"k_s": 1.15, "k_r": 1.30, "life": 0.20, "stagger": 0.050, "pop_f": 3.0, "ring_max": 2, "bow": 0.80, "grow": 1.14, "arc_w": 0.036, "s1": 1.07},
}
## Per-kind path / ring rules. lat = share of the bend that swings sideways (rest goes over / under), bias = mid
## ring count offset, r0 / dr = mid ring radius and step toward the target, e = spacing exponent (< 1 rings crowd
## the target), turn = how the ring planes turn along the path, arr = arrival size.
const REACH_KIND := {
	"jab": {"lat": 0.0, "bias": -1, "r0": 0.12, "dr": 0.00, "e": 1.00, "turn": "", "arr": 0.85},
	"hook": {"lat": 0.60, "bias": 1, "r0": 0.11, "dr": 0.04, "e": 0.85, "turn": "yaw", "arr": 1.10},
	"round": {"lat": 0.40, "bias": 1, "r0": 0.11, "dr": 0.04, "e": 0.85, "turn": "yaw", "arr": 1.00},
	"piston": {"lat": 0.0, "bias": 1, "r0": 0.13, "dr": 0.00, "e": 1.00, "turn": "", "arr": 1.00},
	"rise": {"lat": 0.0, "bias": 0, "r0": 0.10, "dr": 0.05, "e": 0.85, "turn": "up", "arr": 0.95},
	"spin": {"lat": 0.40, "bias": 0, "r0": 0.12, "dr": 0.03, "e": 0.85, "turn": "cork", "arr": 1.00},
	"chop": {"lat": 0.0, "bias": 0, "r0": 0.14, "dr": -0.02, "e": 0.85, "turn": "down", "arr": 1.05},
	"dive": {"lat": 0.0, "bias": 0, "r0": 0.14, "dr": 0.00, "e": 1.00, "turn": "", "arr": 1.10},
	"push": {"lat": 0.0, "bias": 0, "r0": 0.12, "dr": 0.05, "e": 1.00, "turn": "", "arr": 0.80},
}


## Colours + weapon look for one cast: the body's reach palette with a 22% hue hint of the move's own fx colour (its
## value kept, so the light/dark hierarchy and the distance to the state-cue colours stay).
func _reach_look(col: Color, opts: Dictionary) -> Dictionary:
	var fx: Color = opts.get("fx_color", col)
	var c := col
	if fx.s > 0.05:
		c = col.lerp(Color.from_hsv(fx.h, minf(fx.s, col.s + 0.12), col.v), 0.22)
	var gloves := bool(opts.get("gloves", false))
	var elem := str(opts.get("elem", ""))
	return {
		"col": c, "core": c.lerp(Color(1.0, 0.97, 0.90), 0.75), "rim": _reach_rim(c),
		"tip_sharp": 0.45 if gloves else 1.30,
		"hair_alpha": 0.13 if gloves else 0.34,
		"hair_len": 0.55 if gloves else 1.30,
		"arc_k": 1.30 if gloves else 1.0,
		"style": 1 if elem == "lightning_haki" else (2 if elem == "flame" else (3 if elem == "magma" else 0)),
	}


func _play_reach_rings(limb: Vector3, tip: Vector3, look: Dictionary, seq: int, opts: Dictionary, cam_pos: Vector3) -> void:
	var rng := _reach_rng
	var kind := str(opts.get("kind", "jab"))
	var K: Dictionary = REACH_KIND.get(kind, REACH_KIND["jab"])
	var B: Dictionary = REACH_BODY.get(str(opts.get("body", "balanced")), REACH_BODY["balanced"])
	var gloves := bool(opts.get("gloves", false))
	var side := int(opts.get("side", 1))
	var sh := -1.0 if side < 0 else 1.0
	var hand := bool(opts.get("hand", true))
	var hit_index := int(opts.get("hit_index", 0))
	var hits := maxi(1, int(opts.get("hits", 1)))
	var last := bool(opts.get("last", true))
	var setup_only := hits > 1 and not last  # multi-hit: only the finisher draws the whole chain
	var air := bool(opts.get("air", false))
	var strong := bool(opts.get("strong", false))
	var finisher := bool(opts.get("finisher", false))
	var guard_break := bool(opts.get("guard_break", false))
	var bounce := bool(opts.get("bounce", false))
	var crumple := bool(opts.get("crumple", false))
	var launch := bool(opts.get("launch", false))
	var spike := bool(opts.get("spike", false))
	var push := bool(opts.get("push", false))
	var dash := bool(opts.get("dash", false))
	var charged := bool(opts.get("charged", false))
	var early := bool(opts.get("early", false))
	var rhythm := int(opts.get("rhythm", 0))
	var beat := int(opts.get("beat", 0))
	var tstate := str(opts.get("tstate", "ground"))
	var root: Vector3 = opts.get("root", Vector3.INF)
	var floor_y := float(opts.get("floor_y", NAN))
	var swing: Vector3 = opts.get("swing", Vector3.ZERO)
	var body_vel: Vector3 = opts.get("body_vel", Vector3.ZERO)
	var cover_x := float(opts.get("cover_x", 0.0))
	var cover_jw := float(opts.get("cover_x_jw", cover_x))  # Jungwon's own special only (the limb whip never reaches the hips)
	var body_r := float(opts.get("body_r", 0.40))  # the attacker's capsule radius: nothing is drawn inside its own body
	var k_s := float(B["k_s"])
	var k_r := float(B["k_r"]) * (1.10 if gloves else 1.0)
	if kind == "dive":
		k_r *= 0.85 if hand else 1.25  # a fist-led meteor is a narrow column, a belly press a broad bow-wave
	var arc_w := float(B["arc_w"]) * float(look["arc_k"])
	var life := float(B["life"])
	var stagger := 0.035 if kind == "piston" else float(B["stagger"]) * (0.5 if dash else 1.0)
	var hold := clampf(float(opts.get("hold", 0.0)), 0.0, 0.07)
	var a_air := 0.85 if air else 1.0
	var seed_base := float(posmod(int(opts.get("move_hash", 0)), 61))

	var n := limb.distance_to(tip)
	var d := (tip - limb) / n
	var fwd: Vector3 = opts.get("fwd", Vector3.ZERO)
	var d_flat := Vector3(d.x, 0.0, d.z)
	d_flat = d_flat.normalized() if d_flat.length_squared() > 0.0001 else fwd
	if fwd == Vector3.ZERO:
		fwd = d_flat
	var up_perp := Vector3.UP - d * d.y
	up_perp = up_perp.normalized() if up_perp.length_squared() > 0.0025 else Vector3.BACK
	var lat := d.cross(Vector3.UP)
	lat = lat.normalized() if lat.length_squared() > 0.0001 else Vector3.RIGHT

	# the same kind from the same limb again within 1 s (mashing): mirror the bend / offset, next mask variant
	var variant := posmod(int(opts.get("move_hash", 0)) + 3 * hit_index + seq, 4)
	var flip := false
	var now := Time.get_ticks_msec() * 0.001
	var sig := "%s|%d" % [kind, side]
	if hit_index == 0:
		if seq != _reach_last_seq and sig == _reach_last_sig and now - _reach_last_at < 1.0:
			flip = not _reach_last_flip
			variant = (variant + 1) % 4
		_reach_last_sig = sig
		_reach_last_seq = seq
		_reach_last_at = now
		_reach_last_flip = flip
	seed_base += float(variant) * 17.0

	# ---- path: quadratic bezier limb -> tip, bent by kind ----
	var bow_m := 0.0
	var sv := 1.0
	match kind:
		"jab":
			if hit_index % 2 == 1 or beat == 1:
				bow_m = minf(0.03 * n, 0.10)
				sv = -1.0 if hit_index % 2 == 1 else 1.0
		"hook", "round", "spin":
			bow_m = clampf(0.08 * n, 0.12, 0.28) if kind == "spin" else clampf(0.15 * n, 0.22, 0.42)
			sv = -1.0 if (kind == "round" and air) else 1.0
			var vp := swing.dot(up_perp)
			if absf(vp) > 1.0:
				sv = signf(vp)  # the limb's real motion decides rising vs falling
			elif hit_index % 2 == 1:
				sv = -sv
			if flip:
				sv = -sv
		"rise":
			bow_m = clampf(0.14 * n, 0.18, 0.42)
			sv = -1.0  # scoop: under the chord, then up into the target
		"chop":
			bow_m = clampf(0.12 * n, 0.25, 0.45)
		"dive":
			bow_m = clampf(0.18 * n, 0.20, 0.45)  # over the chord: the fall comes down onto the contact
	var bdir := up_perp * sv
	if kind in ["hook", "round", "spin"]:
		var lw := float(K["lat"])
		bdir = (lat * (sh * lw) + up_perp * (sv * (1.0 - lw))).normalized()
		bdir = _reach_visible_bend(bdir, up_perp * sv, (limb + tip) * 0.5, cam_pos)
	if dash and kind in ["hook", "round"]:
		bow_m *= 0.3  # the rush straightens the swing
	bow_m *= float(B["bow"])
	var ctrl := (limb + tip) * 0.5 + bdir * (2.0 * bow_m)
	if kind == "chop":
		ctrl.y = maxf(ctrl.y, (4.0 * (limb.y + 0.15) - limb.y - tip.y) * 0.5)  # the apex clears the limb: over the top
	elif kind in ["hook", "round"]:
		ctrl.y = minf(ctrl.y, maxf(limb.y, tip.y) + 0.20)  # a high kick's swing bends, it does not climb over the head
	elif kind == "rise":
		# the scoop dips near the limb, then the wave climbs into the target; never under the lower end (a launch
		# skimming the floor reads as a sweep)
		ctrl = limb.lerp(tip, 0.30) + bdir * (2.0 * bow_m)
		ctrl.y = maxf(ctrl.y, minf(limb.y, tip.y) - 0.05)

	# ---- stations along the path (distances from the limb) ----
	var s_end := n - 0.26  # arrival ring centre, short of the victim's surface
	var r_rel := 0.085 * k_r * (0.8 if early else 1.0) * (1.4 if dash else 1.0)
	var s_rel := 0.26
	var rel_clear := true
	if root.is_finite() and not early:
		# the release sits clear of the attacker's own body (its capsule, wider at head height): never over its face
		rel_clear = false
		for _i in 12:
			var q := _bezier2(limb, ctrl, tip, s_rel / n)
			var need := body_r + 0.15 + r_rel
			if q.y > root.y + 1.15:
				need = maxf(need, body_r + 0.35)
			if Vector2(q.x - root.x, q.z - root.z).length() >= need:
				rel_clear = true
				break
			s_rel += 0.08
	var want_rel := (rel_clear and not bool(opts.get("drop_release", false)) and not setup_only and kind != "push"
		and not (kind == "jab" and side <= 0) and not (kind == "spin" and early) and s_end - s_rel > 0.45
		and _reach_fwd(_bezier2(limb, ctrl, tip, s_rel / n), root, fwd) >= cover_x)
	# mid rings only on the span nobody else draws: start past the cover (whip / Jungwon special)
	# (and clear of the attacker's own body / raised arms: a mid ring is wider than the release)
	var s_a := s_rel + (0.30 if want_rel else 0.10)
	if root.is_finite():
		for _i in 40:
			if s_a >= s_end:
				break
			var qa := _bezier2(limb, ctrl, tip, s_a / n)
			var clear_a := body_r + 0.25 + (0.20 if qa.y > root.y + 1.15 else 0.0)
			if _reach_fwd(qa, root, fwd) >= cover_x + 0.06 and Vector2(qa.x - root.x, qa.z - root.z).length() >= clear_a:
				break
			s_a += 0.05
	var n_mid := 0
	if not setup_only and not bool(opts.get("drop_rings", false)) and s_end - s_a > 0.55:
		n_mid = clampi(int(round((s_end - s_a) / 0.85)), 0, 3) + int(K["bias"])
		if strong or finisher:
			n_mid += 1
		n_mid += rhythm
		if kind == "piston" and s_end - s_a >= 1.0:
			n_mid = maxi(n_mid, mini(3, int(B["ring_max"])))  # the piston's even 'thump-thump-thump' needs room for 3
		n_mid = clampi(n_mid, 0, mini(int(B["ring_max"]), int((s_end - s_a) / 0.30) - 1))
		if kind in ["dive", "hook", "round", "chop", "spin"]:
			n_mid = mini(n_mid, 2)  # a line of rings is the piston's picture; swings keep at most two
		elif kind == "push":
			n_mid = mini(n_mid, 1)
		if kind == "spin" and early:
			n_mid = 0
	# compact: a short gap (no mid ring fits): release + arrival + double rim would pile up in half a metre, so the
	# arrival stands alone with ONE cue of its kind (chop falls in two steps, rise climbs, piston thumps twice, dive
	# lids / stacks, a shoving chop punches through)
	var compact := not setup_only and kind != "push" and n_mid == 0 and s_end - s_rel < 0.95
	if compact:
		want_rel = false

	# ---- arrival ring geometry first (mid rings never outgrow it) ----
	var dmg_f := clampf(0.88 + 0.025 * float(opts.get("damage", 4.0)), 0.92, 1.12)
	var ra := 0.215 * k_s * dmg_f * float(K["arr"])
	if strong:
		ra *= 1.12
	if finisher:
		ra *= 1.20
	if early:
		ra *= 1.08
	if gloves:
		ra *= 1.12
	if setup_only:
		ra *= 0.85 + 0.05 * float(hit_index)
	ra = minf(ra * rng.randf_range(0.95, 1.05), 0.30 * k_s)

	var live := 0
	for le in _active_reach:
		if int(le["seq"]) == seq and int(le["kind"]) == REACH_RING:
			live += 1
	var budget := REACH_MAX_RINGS_PER_CAST - live
	if budget <= 0:
		return

	# ---- release: the limb's own pressure, already half gone ----
	if want_rel:
		var u0 := s_rel / n
		var p0 := _bezier2(limb, ctrl, tip, u0)
		var f0 := _bezier2_tan(limb, ctrl, tip, u0)
		var sw := body_vel if kind == "dive" else swing
		if sw.length() > 3.0 and sw.normalized().dot(f0.normalized()) > 0.26:
			f0 = sw
		if kind == "rise" and hand:
			f0 = _tilt_toward(f0, Vector3.UP, deg_to_rad(55.0))  # an uppercut's fist stands the release up
		var pre0 := clampf(float(n_mid + 1) * stagger, 0.30 * life, 0.50 * life) + 0.01 * float(beat) + (0.02 if rhythm < 0 else 0.0)
		if early:
			pre0 += 0.10 * life
		if _reach_ring(look, {
			"pos": p0, "nrm": _clamp_normal_pitch(_ring_normal_for_view(f0, p0, cam_pos), 0.62), "r": r_rel,
			"w": arc_w * (1.35 if kind == "piston" else 0.85), "a": 0.46 * a_air, "life": life * 0.9, "pre": pre0,
			"s0": 1.0 / float(B["grow"]), "drift": f0.normalized() * 0.04, "seed": seed_base + 1.0, "seq": seq,
		}):
			budget -= 1
		if charged and budget > 2:
			# a held charge lets go in two shells: a wider, thinner one already a step out around the release
			if _reach_ring(look, {
				"pos": p0 + f0.normalized() * 0.30, "nrm": _clamp_normal_pitch(_ring_normal_for_view(f0, p0, cam_pos), 0.62),
				"r": r_rel * 1.65, "w": arc_w * 0.65, "a": 0.36 * a_air, "life": life * 0.9, "pre": pre0 * 0.6,
				"s0": 1.0 / float(B["grow"]), "drift": f0.normalized() * 0.07, "seed": seed_base + 5.0, "seq": seq,
			}):
				budget -= 1

	# ---- mid rings ----
	var e_exp := 1.6 if (dash and not charged) else float(K["e"])  # a rush bunches at the limb; a released charge carries evenly
	for i in n_mid:
		if budget <= 1:
			break
		var sf := float(i + 1) / float(n_mid + 1)
		var s := s_a + (s_end - s_a) * pow(sf, e_exp)
		var u := s / n
		var pos := _bezier2(limb, ctrl, tip, u)
		if kind == "rise":
			pos.y += 0.06 * float(i + 1)
		if _reach_fwd(pos, root, fwd) < cover_x:
			continue
		var r := (float(K["r0"]) + float(K["dr"]) * float(i)) * k_r
		if push and kind != "push":
			r = (0.10 + 0.07 * float(i)) * k_r  # a shove: the rings swell toward the victim
		r = minf(r * rng.randf_range(0.94, 1.06), ra * 0.92)
		if is_finite(floor_y):
			pos.y = maxf(pos.y, floor_y + r * 0.9)
		var face := _bezier2_tan(limb, ctrl, tip, u)
		match str(K["turn"]):
			"yaw":
				face = face.rotated(Vector3.UP, deg_to_rad(40.0) * sh * (1.0 - sf))
			"up":
				face = _tilt_toward(face, Vector3.UP, deg_to_rad(60.0 if hand else 45.0) * sf)
			"down":
				face = _tilt_toward(face, Vector3.DOWN, deg_to_rad(50.0) * sf)
			"cork":
				face = face.normalized().rotated(lat, deg_to_rad(25.0) * (1.0 if (i + hit_index) % 2 == 0 else -1.0))
		if kind == "piston" and launch and sf > 0.62:
			face = _tilt_toward(face, Vector3.UP, deg_to_rad(40.0))
		if kind == "dive" and body_vel.length() > 3.0:
			face = body_vel
		face = face.normalized().rotated(lat, rng.randf_range(-0.07, 0.07)).rotated(Vector3.UP, rng.randf_range(-0.07, 0.07))
		var nrm := _clamp_normal_pitch(_ring_normal_for_view(face, pos, cam_pos), 0.62 if str(K["turn"]) in ["up", "down"] else 0.5)
		var open := Vector3.ZERO
		if bool(opts.get("corkscrew", false)):
			open = Vector3.UP.rotated(nrm, deg_to_rad(60.0) * float(i))  # aqua: the gaps spiral round the path
		elif kind == "spin":
			open = Vector3.UP.rotated(nrm, deg_to_rad(120.0) * float(i) * -sh)
		if _reach_ring(look, {
			"pos": pos, "nrm": nrm, "r": r, "w": arc_w * lerpf(0.80, 1.05, sf), "a": lerpf(0.42, 0.52, sf) * a_air,
			"life": life * lerpf(0.85, 1.0, sf), "pre": minf(float(n_mid - i) * stagger, 0.45 * life),
			"s0": 1.0 / float(B["grow"]), "drift": face * 0.05, "seed": seed_base + 3.0 * float(i + 2),
			"open": open, "open_k": 0.04 if open != Vector3.ZERO else 0.0, "seq": seq,
		}):
			budget -= 1

	# ---- arrival ----
	var u_a := clampf(s_end / n, 0.0, 1.0)
	var pa := _bezier2(limb, ctrl, tip, u_a)
	if kind == "jab":
		pa += lat * (sh * 0.08 * (-1.0 if flip else 1.0))  # a jab lands on its own side of the centre line
	elif kind == "piston" and flip:
		pa += lat * 0.06
	if crumple:
		pa.y -= 0.08
	if setup_only and hit_index == 0 and kind != "rise":
		pa.y -= 0.12  # a multi-hit's opener lands low and small, the finisher high and big (an uppercut never drops)
	if kind == "rise" and tstate == "ground":
		pa.y = maxf(pa.y, tip.y - 0.04)  # a launch lands where it lifts, never under it
	elif kind in ["chop", "dive"]:
		pa.y = minf(pa.y, tip.y + 0.06)  # the over-the-top path is still high at the arrival station: it lands ON the contact
	var push_chop := compact and kind == "chop" and push
	if push_chop:
		pa += d_flat * 0.12  # a shoving drop punches into the body
	var t1 := _bezier2_tan(limb, ctrl, tip, u_a).normalized()
	var kb_dir := (d_flat * maxf(float(opts.get("kb_h", 0.0)), 0.5) + Vector3.UP * float(opts.get("kb_v", 0.0))).normalized()
	var a_dir := t1.slerp(kb_dir, 0.5)
	var head := Vector3(a_dir.x, 0.0, a_dir.z)
	head = head.normalized() if head.length_squared() > 0.0001 else d_flat
	var pitch := clampf(asin(clampf(a_dir.y, -1.0, 1.0)), deg_to_rad(-70.0), deg_to_rad(70.0))
	if launch:
		pitch = maxf(pitch, deg_to_rad(45.0))
	if spike:
		pitch = minf(pitch, deg_to_rad(-30.0))
	if kind == "chop" and bool(opts.get("falling", false)):
		pitch -= deg_to_rad(15.0)
	if kind == "dive":
		pitch = deg_to_rad(-70.0)
	if tstate == "downed":
		pitch = deg_to_rad(75.0)  # OTG: the wave scoops up off the floor
	elif tstate == "juggle":
		pitch += deg_to_rad(15.0)
	if hits > 1:
		pitch += deg_to_rad(8.0) * (1.0 if hit_index % 2 == 0 else -1.0)
	var yaw := deg_to_rad(10.0) * sh * float(beat)
	if kind == "hook":
		yaw += deg_to_rad(35.0) * sh  # wraps round the side of the head
	head = head.rotated(Vector3.UP, yaw)
	a_dir = (head * cos(pitch) + Vector3.UP * sin(pitch)).normalized()
	# its widest gap = where the pressure goes: up for launches / OTG scoops, down for slams / chops / dives,
	# forward for shoves; a crumple dents the ring flat
	var open_a := Vector3.ZERO
	var open_ak := 0.0
	if launch or tstate == "downed":
		open_a = Vector3.UP
		open_ak = 0.06  # wider and the tipped-up C reads as a letter J
	elif spike or kind in ["chop", "dive"]:
		open_a = Vector3.DOWN
		open_ak = 0.10
	elif push or kind == "push":
		open_a = d_flat
		open_ak = 0.08
	elif crumple:
		open_a = Vector3.DOWN
		open_ak = 0.05
	elif kind == "spin":
		open_a = Vector3.UP.rotated(a_dir, deg_to_rad(120.0) * float(hit_index) * -sh)  # pinwheel over the hits
		open_ak = 0.10
	var life_a := minf(life * 1.15 + (0.017 if finisher else 0.0), 0.25 - hold)
	var pop_f := float(B["pop_f"])
	if rhythm < 0:
		pop_f = 1.0
	elif rhythm > 0:
		pop_f = 3.0
	var arr := {
		"r": ra, "w": arc_w * (1.25 if strong else 1.12), "a": (0.55 if strong else 0.52) * (0.85 if setup_only else 1.0),
		"life": life_a, "hold": hold, "pop": clampf(pop_f / 60.0 / life_a, 0.08, 0.40), "s0": 0.78, "s1": float(B["s1"]),
		"open": open_a, "open_k": open_ak, "dent": 0.75 if crumple else 1.0, "seq": seq,
	}
	var drift_m := 0.03 + (0.10 if push else 0.0) + (0.05 if (launch or spike) else 0.0)
	if kind == "push":
		# two hands clapping shut: an upper and a lower ring close on the victim like jaws
		for j in 2:
			var up_s := 1.0 if j == 0 else -1.0
			var pj := pa - d_flat * 0.06 + Vector3.UP * (0.13 * k_s * up_s)
			var fj := _tilt_toward(d_flat, Vector3.DOWN if j == 0 else Vector3.UP, deg_to_rad(25.0))
			var aj := arr.duplicate()
			aj["pos"] = pj
			aj["nrm"] = _clamp_normal_pitch(_ring_normal_for_view(fj, pj, cam_pos), 0.62)
			aj["r"] = ra * 0.80
			aj["drift"] = Vector3.UP * (-0.06 * up_s) + d_flat * 0.04
			aj["seed"] = seed_base + 40.0 + 7.0 * float(j)
			# the jaws shut when Jungwon's sonic ring reaches them (~4 frames), not before it leaves the hands
			aj["pre"] = -0.06
			aj["hold"] = 0.0
			_reach_ring(look, aj)
	else:
		var a_pitch_max := 0.72
		if compact and kind == "chop" and not push:
			a_pitch_max = 0.85  # a compact drop lies back, its gap facing the floor
		elif compact and kind == "dive":
			a_pitch_max = 0.90  # a lid pressed down over the shoulders
		if compact and kind == "dive" and not hand:
			pa.y = tip.y + 0.15  # belly press: a broad lid just over the shoulders
			arr["r"] = minf(ra * 1.35, 0.40 * k_s)
			arr["dent"] = 0.70
		elif compact and kind == "dive":
			arr["r"] = ra * 0.70  # fist-led meteor: a narrow stacked column
		arr["pos"] = pa
		arr["nrm"] = _clamp_normal_pitch(_ring_normal_for_view(a_dir, pa, cam_pos), a_pitch_max)
		arr["drift"] = a_dir * drift_m
		arr["seed"] = seed_base + 29.0 + float(hit_index) * 11.0
		_reach_ring(look, arr)
		# guard break: a second, thinner rim just behind (the guard shell giving way); never in a compact cluster
		if guard_break and not compact and _reach_fwd(pa - a_dir * 0.09, root, fwd) >= cover_x:
			var dr2 := arr.duplicate()
			dr2["pos"] = pa - a_dir * 0.09
			dr2["r"] = float(arr["r"]) * 0.86
			dr2["w"] = arc_w * 0.70
			dr2["a"] = 0.30
			dr2["hair"] = 0.0
			dr2["seed"] = seed_base + 53.0
			_reach_ring(look, dr2)
		# a second MP bounce: the same arrival again, fainter and 50 ms late (the second bound's beat)
		if bool(opts.get("echo", false)) and _reach_fwd(pa - a_dir * 0.13, root, fwd) >= cover_x:
			var ec := arr.duplicate()
			ec["pos"] = pa - a_dir * 0.13
			ec["r"] = float(arr["r"]) * 0.90
			ec["a"] = 0.25
			ec["pre"] = -0.05
			ec["seed"] = seed_base + 71.0
			_reach_ring(look, ec)
		if compact:
			# the one cue of the kind, next to the lone arrival (older = it was there first)
			var cue := {}
			match kind:
				"chop":
					if push:
						cue = {"pos": pa + d_flat * 0.20, "r": ra * 1.15, "a": 0.28, "pre": 0.0}  # the shell it punches through
					else:
						cue = {"pos": pa + Vector3.UP * 0.24 - d_flat * 0.04, "r": ra * 0.75, "a": 0.30, "pre": 0.03}  # fell in two steps
				"rise":
					cue = {"pos": pa - Vector3.UP * 0.22 - d_flat * 0.08, "r": ra * 0.70, "a": 0.30, "pre": 0.03}  # climbed in two steps
				"piston":
					cue = {"pos": pa - d * 0.24, "r": ra * 0.78, "a": 0.32, "pre": 0.035}  # thump-thump
				"dive":
					if hand:
						cue = {"pos": pa + Vector3.UP * 0.22, "r": ra * 0.70, "a": 0.34, "pre": 0.02}  # the column above it
			if not cue.is_empty() and _reach_fwd(cue["pos"], root, fwd) >= cover_x:
				var cr := arr.duplicate()
				cr["pos"] = cue["pos"]
				cr["r"] = cue["r"]
				cr["a"] = cue["a"]
				cr["pre"] = cue["pre"]
				cr["w"] = arc_w * 0.85
				cr["hair"] = 0.5
				cr["drift"] = a_dir * (drift_m * 0.6)
				cr["seed"] = seed_base + 61.0
				if kind in ["rise", "piston"]:
					cr["nrm"] = _clamp_normal_pitch(_ring_normal_for_view(t1 if kind == "piston" else _tilt_toward(t1, Vector3.UP, deg_to_rad(35.0)), cr["pos"], cam_pos), 0.62)
					cr["open"] = Vector3.ZERO
					cr["open_k"] = 0.0
				_reach_ring(look, cr)

	# ---- kind / modifier extras ----
	if kind == "spin" and not setup_only and root.is_finite():
		# the spin itself: a ring orbiting the attacker's hips (outside its body), already spreading at the check
		var pp := root + Vector3.UP * 0.95 + fwd * 0.10
		if _reach_fwd(pp, root, fwd) >= cover_jw:
			_reach_ring(look, {
				"pos": pp, "nrm": _ring_normal_for_view(Vector3.UP, pp, cam_pos), "r": maxf(0.50 * k_r, body_r + 0.12),
				"w": arc_w * 0.85, "a": 0.32, "life": 0.18, "pre": 0.06, "s0": 0.85, "seed": seed_base + 83.0, "seq": seq,
			})
	var floor_x := float(opts.get("floor_x", 0.0))
	var floor_ok := not bounce and not air and is_finite(floor_y) and not setup_only
	if dash and floor_ok and not compact and (want_rel or bool(opts.get("whip", false))):
		# the rush skids: two skips of dust under the release
		for j in 2:
			var fp := Vector3(limb.x, floor_y, limb.z) - fwd * (0.32 - 0.24 * float(j))
			if _reach_fwd(fp, root, fwd) >= floor_x:
				_reach_puff(fp, fwd, 0.30 + 0.08 * float(j), 0.30, 0.20, 0.08 - 0.04 * float(j), 0.01, cam_pos, seq)
	var feet: Vector3 = opts.get("feet", Vector3.INF)
	if kind in ["chop", "dive"] and not bounce and tstate == "ground" and feet.is_finite() and not setup_only and _reach_fwd(feet, root, fwd) >= floor_x:
		# dropped on a standing victim: the floor at its feet puffs
		_reach_puff(Vector3(feet.x, feet.y, feet.z) - d_flat * 0.30, d_flat, 0.52 * k_s, 0.32, 0.24, 0.0, 0.06, cam_pos, seq)
	if tstate == "downed":
		for j in 3:  # OTG: grit chips flicked off the floor at the contact
			var c0 := Vector3(pa.x, (floor_y if is_finite(floor_y) else pa.y - 0.2) + 0.04, pa.z) + lat * rng.randf_range(-0.12, 0.12)
			_reach_needle(c0, c0 + Vector3.UP * rng.randf_range(0.22, 0.34) + d_flat * rng.randf_range(0.05, 0.15), 0.04, 0.10, 0.16, 0.0, look["core"], look["rim"], 0.50, seq)
	if push and kind != "push":
		for j in 2:  # the shove: two short barbs ahead of the arrival (longer when a drop shoves through)
			var b0 := pa - a_dir * 0.25 + Vector3.UP * (0.10 if j == 0 else -0.10)
			_reach_needle(b0, b0 + d_flat * 0.22, 0.0, 0.28 if push_chop else 0.17, 0.12, 0.0, look["core"], look["rim"], 0.50, seq)


## One ring of the chain. spec: pos, nrm (plane normal, already view-tilted), r (m), w (stroke m), a (alpha), life,
## pre (pre-roll s; < 0 = appears later), hold, pop, s0 / s1 (size at start / end of the opening), drift (m over
## the opening), seed, open (world direction its widest gap faces; ZERO = free) + open_k, dent (< 1 squashes it
## along world up), hair (hairline alpha scale), seq.
func _reach_ring(look: Dictionary, sp: Dictionary) -> bool:
	var r := float(sp["r"])
	var w := float(sp.get("w", 0.028))
	var half_m := r * 1.30 + w + 0.015  # quad half size: hairlines reach 1.24 r
	var e := _take_reach_entry(REACH_RING, look["col"], look["core"], look["rim"], float(sp.get("a", 0.5)))
	if e.is_empty():
		return false
	var nrm: Vector3 = sp["nrm"]
	var rot := Basis(Quaternion(Vector3.UP, nrm))
	var smat: ShaderMaterial = e["mat"]
	smat.set_shader_parameter("ring_frac", r / half_m)
	smat.set_shader_parameter("arc_w", w / half_m)
	smat.set_shader_parameter("key_w", maxf(0.016, 0.55 * w) / half_m)
	smat.set_shader_parameter("seed", fmod(float(sp.get("seed", 0.0)), 97.0))
	smat.set_shader_parameter("roll", _reach_rng.randf() * TAU)
	smat.set_shader_parameter("hair_alpha", float(look["hair_alpha"]) * float(sp.get("hair", 1.0)))
	smat.set_shader_parameter("tip_sharp", float(look["tip_sharp"]))
	smat.set_shader_parameter("hair_len", float(look["hair_len"]))
	smat.set_shader_parameter("hair_style", int(look["style"]))
	var gap_at := -1.0
	var open: Vector3 = sp.get("open", Vector3.ZERO)
	if open != Vector3.ZERO:
		var gw := open - nrm * nrm.dot(open)
		if gw.length() > 0.15:
			gap_at = fposmod(atan2(gw.dot(rot.z), gw.dot(rot.x)) / TAU, 1.0)
	smat.set_shader_parameter("gap_at", gap_at)
	smat.set_shader_parameter("gap_open", float(sp.get("open_k", 0.0)) if gap_at >= 0.0 else 0.0)
	e["rot"] = rot
	e["dent"] = float(sp.get("dent", 1.0))
	var size := 2.0 * half_m
	var life := float(sp.get("life", 0.16))
	_launch_reach_mark(e, sp["pos"], sp.get("drift", Vector3.ZERO), size * float(sp.get("s0", 0.85)), size * float(sp.get("s1", 1.0)),
		0.0, life, float(sp.get("pre", 0.0)), float(sp.get("hold", 0.0)), float(sp.get("pop", 0.0)), int(sp.get("seq", -1)))
	return true


## A low hollow dust puff sitting on the floor (forged grit_puff mask), w wide, facing along `along`.
func _reach_puff(pos: Vector3, along: Vector3, w: float, alpha: float, life: float, pre: float, rise: float, cam_pos: Vector3, seq: int) -> void:
	var e := _take_reach_entry(REACH_PUFF, Color(0.90, 0.80, 0.62), Color(0.99, 0.94, 0.82), Color(0.42, 0.30, 0.17), alpha)
	if e.is_empty():
		return
	var smat: ShaderMaterial = e["mat"]
	smat.set_shader_parameter("mask_tex", VfxMaskForge.grit_puff(_reach_rng.randi() % VfxMaskForge.PUFF_VARIANTS))
	var right := (pos - cam_pos).cross(Vector3.UP) if cam_pos.is_finite() else Vector3.RIGHT  # the camera's right
	smat.set_shader_parameter("flip_x", 1.0 if along.dot(right) < 0.0 else 0.0)
	_launch_reach_mark(e, Vector3(pos.x, pos.y + 0.005, pos.z), along * 0.10, w * 0.80, w, rise, life, pre, 0.0, 0.0, seq)


## A grit / spark needle flying p0 -> p1 on a parabola (apex m), len m long, light core + dark rim.
func _reach_needle(p0: Vector3, p1: Vector3, apex: float, ln: float, flight: float, pre: float, core: Color, rim: Color, alpha: float, seq: int) -> void:
	var e := _take_reach_entry(REACH_GRIT, core, core, rim, alpha)
	if e.is_empty():
		return
	e["p1"] = p1
	e["apex"] = apex
	e["len"] = ln
	_launch_reach_mark(e, p0, Vector3.ZERO, 1.0, 1.0, 0.0, flight, pre, 0.0, 0.0, seq)


## Bend direction the camera can actually read: a sideways bend seen edge-on is invisible, so it leans toward
## `toward` (over / under) until at least 60% of it is across the view.
func _reach_visible_bend(b: Vector3, toward: Vector3, at: Vector3, cam_pos: Vector3) -> Vector3:
	if not cam_pos.is_finite():
		return b
	var v := (cam_pos - at).normalized()
	for _i in 4:
		if (b - v * v.dot(b)).length() >= 0.6:
			break
		b = (b + toward * 0.6).normalized()
	return b


## Horizontal distance of p ahead of the attacker along its strike (INF without a root: nothing is covered).
func _reach_fwd(p: Vector3, root: Vector3, fwd: Vector3) -> float:
	if not root.is_finite():
		return INF
	return Vector3(p.x - root.x, 0.0, p.z - root.z).dot(fwd)


## v turned toward `to` by ang (radians), never past it.
func _tilt_toward(v: Vector3, to: Vector3, ang: float) -> Vector3:
	var vn := v.normalized()
	var ax := vn.cross(to)
	if ax.length_squared() < 0.000001:
		return vn
	return vn.rotated(ax.normalized(), minf(ang, vn.angle_to(to)))


func _bezier2(a: Vector3, c: Vector3, b: Vector3, u: float) -> Vector3:
	var m := 1.0 - u
	return a * (m * m) + c * (2.0 * m * u) + b * (u * u)


func _bezier2_tan(a: Vector3, c: Vector3, b: Vector3, u: float) -> Vector3:
	return (c - a) * (2.0 * (1.0 - u)) + (b - c) * (2.0 * u)


## Keyline colour from the body colour: HSV value 0.30, more saturated, warm hues pushed toward red (a plain
## multiply turns crimson / gold into muddy brown on sandstone).
func _reach_rim(c: Color) -> Color:
	var h := c.h
	if h < 0.17 or h > 0.92:
		h = fposmod(h - 0.025, 1.0)
	return Color.from_hsv(h, clampf(c.s * 1.2 + 0.25, 0.0, 1.0), 0.30)


## Floor skim for sweeps (and fist-pounds): 2-3 hollow sand puffs skipping along the floor (limb side small ->
## victim side ~1.8x, sometimes the middle one skips) + grit needles flicked onto the shins. A sand kick keeps sand
## grit; a sweep KICK's chips take the body's reach colour (light core, dark rim). Strong sweeps / pounds add a low
## dented arrival ring at the shins. Floor marks inside opts.cover_x / floor_x (Jungwon's sand fan) are skipped.
func _play_reach_skim(limb: Vector3, tip: Vector3, look: Dictionary, seq: int, opts: Dictionary, cam: Camera3D) -> void:
	var rng := _reach_rng
	var follow_up := int(opts.get("hit_index", 0)) > 0
	var floor_y := float(opts.get("floor_y", NAN))
	var root: Vector3 = opts.get("root", Vector3.INF)
	var pound := str(opts.get("kind", "")) == "pound"
	var sand := bool(opts.get("sand", false))
	var cover := maxf(float(opts.get("cover_x", 0.0)), float(opts.get("floor_x", 0.0)))
	var flat := Vector3(tip.x - limb.x, 0.0, tip.z - limb.z)
	var dist := flat.length()
	flat /= dist
	var fwd: Vector3 = opts.get("fwd", Vector3.ZERO)
	if fwd == Vector3.ZERO:
		fwd = flat
	var fy := floor_y if is_finite(floor_y) else minf(limb.y, tip.y) - 0.15
	var start := Vector3(limb.x, fy + 0.005, limb.z)
	var cam_pos := cam.global_position if cam != null else Vector3.INF
	var flip := cam != null and flat.dot(cam.global_transform.basis.x) < 0.0
	# sand dust a clear step LIGHTER than the floor with a darker keyline on its lit ridge only; grit clearly DARKER
	var dust := Color(0.90, 0.80, 0.62)
	var lit := Color(0.99, 0.94, 0.82)
	var key := Color(0.42, 0.30, 0.17)
	var k := clampi(int(round(dist / 1.1)), 2, 3)
	var skip := k == 3 and rng.randf() < 0.35
	var step := (dist - 0.65) / float(k - 1)
	var heavy := str(opts.get("body", "")) == "heavy"
	for i in range(k - 1 if follow_up else 0, k):
		if skip and i == 1:
			continue
		var f := float(i) / float(k - 1)
		var sp := lerpf(0.35, dist - 0.30, f) + (rng.randf_range(-0.30, 0.30) * step if i > 0 and i < k - 1 else 0.0)
		if _reach_fwd(start + flat * sp, root, fwd) < cover:
			continue
		var w := lerpf(0.32, 0.58, f) * rng.randf_range(0.84, 1.16) * (1.25 if heavy else 1.0)
		var life := lerpf(0.16, 0.22, f) * rng.randf_range(0.92, 1.08)
		var e := _take_reach_entry(REACH_PUFF, dust, lit, key, 0.50 * (0.8 if follow_up else 1.0))
		if e.is_empty():
			break
		var smat: ShaderMaterial = e["mat"]
		smat.set_shader_parameter("mask_tex", VfxMaskForge.grit_puff(rng.randi() % VfxMaskForge.PUFF_VARIANTS))
		smat.set_shader_parameter("flip_x", 1.0 if flip else 0.0)
		_launch_reach_mark(e, start + flat * sp, flat * 0.16, w * 0.80, w, 0.012, life, (1.0 - f) * 0.4 * life, 0.0, 0.0, seq)
	# grit needles (4:1) flicked along the sweep, arcing (apex ~0.3 m) onto the victim's shins with the hit
	var side := flat.cross(Vector3.UP)
	var g_core := dust if (sand or pound) else Color(look["core"])
	var g_rim := COL_REACH_GRIT if (sand or pound) else Color(look["rim"])
	var start_fwd := _reach_fwd(start, root, fwd)
	var lo := clampf((cover - start_fwd) / dist, 0.30, 0.85) if is_finite(start_fwd) else 0.30
	for j in (3 if follow_up else rng.randi_range(7, 9) - (2 if lo > 0.6 else 0)):
		var p0 := start + flat * (rng.randf_range(lo, maxf(lo + 0.05, 0.72)) * dist) + side * rng.randf_range(-0.10, 0.10) + Vector3.UP * 0.04
		var p1 := start + flat * (dist + rng.randf_range(-0.12, 0.10)) + side * rng.randf_range(-0.14, 0.14) + Vector3.UP * rng.randf_range(0.10, 0.30)
		var flight := rng.randf_range(0.14, 0.20)
		_reach_needle(p0, p1, rng.randf_range(0.26, 0.34), rng.randf_range(0.11, 0.15), flight, rng.randf_range(0.35, 0.70) * flight, g_core, g_rim, 0.55, seq)
	# a strong sweep / a pound: the shins take a low dented arrival ring (the floor-level hit's own contact)
	if (bool(opts.get("strong", false)) or pound) and not sand and not follow_up:
		var B: Dictionary = REACH_BODY.get(str(opts.get("body", "balanced")), REACH_BODY["balanced"])
		var pa := Vector3(tip.x, fy + 0.27, tip.z) - flat * 0.10
		# a pound's ring lies back toward the floor it came along (a tall upright hoop at the shins reads as a gate)
		var nrm := _clamp_normal_pitch(_ring_normal_for_view(Vector3.UP.lerp(flat, 0.45) if pound else flat, pa, cam_pos), 0.80 if pound else 0.5)
		_reach_ring(look, {
			"pos": pa, "nrm": nrm, "r": (0.13 if pound else 0.16) * float(B["k_s"]), "w": float(B["arc_w"]) * float(look["arc_k"]) * 1.1,
			"a": 0.52, "life": float(B["life"]) * (0.88 if pound else 1.1), "hold": clampf(float(opts.get("hold", 0.0)), 0.0, 0.07),
			"pop": 0.2, "s0": 0.62, "s1": 1.03, "open": Vector3.UP if pound else Vector3.DOWN, "open_k": 0.08,
			"dent": 0.75 if bool(opts.get("crumple", false)) else 1.0, "drift": flat * 0.03,
			"seed": float(posmod(int(opts.get("move_hash", 0)), 61)) + 29.0, "seq": seq,
		})


## A ring faces its travel direction, but seen exactly side-on it would collapse into a line; tilt it toward the
## camera just enough that it always reads as a ring (ellipse aspect >= 0.58), whatever the game camera does.
func _ring_normal_for_view(travel: Vector3, pos: Vector3, cam_pos: Vector3) -> Vector3:
	const MIN_FACING := 0.58
	var n := travel.normalized()
	if cam_pos.is_finite():
		var v := (cam_pos - pos).normalized()
		var c := n.dot(v)
		if c < 0.0:
			n = -n
			c = -c
		if c < MIN_FACING:
			var q := n - v * c
			q = q.normalized() if q.length_squared() > 0.000001 else Vector3.UP
			n = (v * MIN_FACING + q * sqrt(1.0 - MIN_FACING * MIN_FACING)).normalized()
	# double-sided plane: keep the normal in the upper hemisphere (Quaternion(UP, -UP) is undefined)
	return -n if n.y < 0.0 else n


## |n.y| <= max_y: a reach ring always STANDS on its path, never lies flat like the floor hit-state rings.
func _clamp_normal_pitch(n: Vector3, max_y: float) -> Vector3:
	if absf(n.y) <= max_y:
		return n
	var h := Vector3(n.x, 0.0, n.z)
	if h.length_squared() < 0.000001:
		h = Vector3.FORWARD
	return (h.normalized() * sqrt(1.0 - max_y * max_y) + Vector3.UP * (max_y * signf(n.y))).normalized()


func _reach_pool(kind: int) -> Array[Dictionary]:
	if kind == REACH_PUFF:
		return _free_reach_puffs
	if kind == REACH_GRIT:
		return _free_reach_grits
	return _free_reach_rings


func _take_reach_entry(kind: int, primary: Color, core: Color, rim: Color, alpha: float) -> Dictionary:
	var pool := _reach_pool(kind)
	if pool.is_empty():
		return {}
	var e: Dictionary = pool.pop_back()
	var smat: ShaderMaterial = e["mat"]
	smat.set_shader_parameter("primary_color", primary)
	smat.set_shader_parameter("core_color", core)
	smat.set_shader_parameter("rim_color", rim)
	smat.set_shader_parameter("alpha_max", clampf(alpha, 0.0, 0.55))
	smat.set_shader_parameter("progress", 0.0)
	return e


func _launch_reach_mark(e: Dictionary, pos: Vector3, drift: Vector3, size0: float, size1: float, rise: float, life: float, preroll: float, hold: float, pop: float, seq: int) -> void:
	e["base_pos"] = pos
	e["drift"] = drift
	e["size0"] = size0
	e["size1"] = size1
	e["rise"] = rise
	e["pop"] = pop
	e["hold"] = hold
	e["seq"] = seq
	e["duration"] = maxf(0.06, life)
	e["elapsed"] = clampf(preroll, -0.2, life * 0.8)
	_pose_reach_mark(e, Vector3.INF)
	_active_reach.append(e)


func _spawn_sand_fan_burst(
	world_pos: Vector3,
	fwd_dir: Vector3,
	sand_col: Color,
	count: int = 16,
	duration: float = 0.24
) -> void:
	if _is_headless or _free_sand_fans.is_empty():
		return
	var e: Dictionary = _free_sand_fans.pop_back()
	var p: GPUParticles3D = e["node"]
	var pm: ParticleProcessMaterial = e["pm"]
	var mat: StandardMaterial3D = e["mat"]

	var f := Vector3(fwd_dir.x, 0.0, fwd_dir.z)
	f = f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD
	# Slight upward flick (+0.15) so fine grains arc cleanly at ankle/shin height (Y=0.12..0.42m) across 2.6..2.9m
	pm.direction = (f + Vector3(0.0, 0.15, 0.0)).normalized()
	pm.spread = 26.0
	pm.initial_velocity_min = 9.4
	pm.initial_velocity_max = 12.6
	pm.gravity = Vector3(0.0, -6.2, 0.0)
	pm.damping_min = 1.6
	pm.damping_max = 2.6
	pm.scale_min = 0.65
	pm.scale_max = 1.15

	p.amount_ratio = clampf(float(clampi(count, 12, GPU_SAND_FIXED_AMOUNT)) / float(GPU_SAND_FIXED_AMOUNT), 0.5, 1.0)
	p.lifetime = clampf(duration, 0.18, 0.28)
	mat.albedo_color = Color(sand_col.r, sand_col.g, sand_col.b, 0.54)

	_set_node_pos(p, world_pos)
	p.visible = true
	p.restart()
	p.emitting = true

	e["elapsed"] = 0.0
	e["duration"] = p.lifetime + 0.06
	_active_sand_fans.append(e)


func _activate_otg_ring(victim_node: Node3D, floor_pos: Vector3, duration: float) -> void:
	var vid := victim_node.get_instance_id() if (victim_node != null and is_instance_valid(victim_node)) else -1
	var e: Dictionary
	if vid != -1 and _active_otg_by_id.has(vid):
		e = _active_otg_by_id[vid]
	else:
		if _free_otg_rings.is_empty():
			return
		e = _free_otg_rings.pop_back()
		if vid == -1:
			vid = e["node"].get_instance_id()
		_active_otg_by_id[vid] = e

	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]
	smat.set_shader_parameter("primary_color", COL_OTG_MINT)
	smat.set_shader_parameter("core_color", COL_OTG_CORE)
	smat.set_shader_parameter("alpha_max", 0.54)
	smat.set_shader_parameter("remain_ratio", 1.0)
	smat.set_shader_parameter("fade_alpha", 1.0)
	smat.set_shader_parameter("use_arc_gauge", 1.0)

	_set_node_pos(mi, floor_pos)
	mi.scale = Vector3(2.16, 1.0, 2.16)
	mi.visible = true

	e["elapsed"] = 0.0
	e["duration"] = maxf(0.20, duration)
	e["victim"] = victim_node
	e["had_victim"] = (victim_node != null)
	e["floor_y"] = floor_pos.y
	e["external_ratio"] = -1.0


func _activate_invuln_floor_ring(victim_node: Node3D, duration: float) -> void:
	var tid := victim_node.get_instance_id()
	if _active_invuln_by_id.has(tid):
		var existing_e: Dictionary = _active_invuln_by_id[tid]
		existing_e["duration"] = maxf(float(existing_e["duration"]), float(existing_e["elapsed"]) + maxf(0.12, duration))
		return
	if _free_invuln_rings.is_empty():
		return
	var e: Dictionary = _free_invuln_rings.pop_back()
	_active_invuln_by_id[tid] = e

	var mi: MeshInstance3D = e["node"]
	var smat: ShaderMaterial = e["mat"]
	smat.set_shader_parameter("primary_color", COL_INVULN_SILVER)
	smat.set_shader_parameter("core_color", COL_INVULN_CORE)
	smat.set_shader_parameter("alpha_max", 0.38)
	smat.set_shader_parameter("remain_ratio", 1.0)
	smat.set_shader_parameter("fade_alpha", 1.0)
	smat.set_shader_parameter("use_arc_gauge", 0.0)

	var p := _get_node_pos(victim_node)
	_set_node_pos(mi, Vector3(p.x, maxf(p.y, 0.0) + 0.045, p.z))
	mi.scale = Vector3(1.60, 1.0, 1.60)
	mi.visible = true

	e["elapsed"] = 0.0
	e["duration"] = maxf(0.15, duration)
	e["victim"] = victim_node


# ==============================================================================
# MATERIAL / RIG RESOLUTION (Legacy _toon_mats + Modular v2 _modular_toon_mats)
# ==============================================================================

func _resolve_rig_node(candidate: Node) -> Node:
	if candidate == null or not is_instance_valid(candidate):
		return null
	if candidate.get("_toon_mats") != null or candidate.get("_modular_toon_mats") != null:
		return candidate
	var nested: Variant = candidate.get("sd_rig")
	if nested is Node and is_instance_valid(nested):
		return nested as Node
	return candidate


func _collect_rig_toon_materials(rig: Node) -> Array[ShaderMaterial]:
	var result: Array[ShaderMaterial] = []
	var seen: Dictionary = {}

	for prop in ["_toon_mats", "_modular_toon_mats", "_awakening_fx_mats"]:
		var raw: Variant = rig.get(prop)
		if raw is Array:
			for m in (raw as Array):
				if m is ShaderMaterial and is_instance_valid(m):
					var mid := (m as ShaderMaterial).get_instance_id()
					if not seen.has(mid):
						seen[mid] = true
						result.append(m as ShaderMaterial)

	var asm: Variant = rig.get("_modular_assembler")
	if asm != null and is_instance_valid(asm) and asm.has_method("get_active_toon_materials"):
		var amats: Variant = asm.call("get_active_toon_materials")
		if amats is Array:
			for m in (amats as Array):
				if m is ShaderMaterial and is_instance_valid(m):
					var mid := (m as ShaderMaterial).get_instance_id()
					if not seen.has(mid):
						seen[mid] = true
						result.append(m as ShaderMaterial)

	return result


func _capture_material_baseline(mats: Array[ShaderMaterial]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m in mats:
		var rc: Variant = m.get_shader_parameter("rim_color")
		var rs: Variant = m.get_shader_parameter("rim_strength")
		var fa: Variant = m.get_shader_parameter("freeze_amount")
		out.append({
			"mat": m,
			"rim_color": rc if rc is Color else Color(0.85, 0.95, 1.0, 1.0),
			"rim_strength": float(rs) if rs != null else 0.14,
			"freeze_amount": float(fa) if fa != null else 0.0,
		})
	return out


func _duplicate_saved_baseline(src: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in src:
		out.append({
			"mat": item["mat"],
			"rim_color": item["rim_color"],
			"rim_strength": item["rim_strength"],
			"freeze_amount": item.get("freeze_amount", 0.0),
		})
	return out


func _apply_hit_flash_weight(saved: Array[Dictionary], rim_tint: Color, weight: float) -> void:
	var w := clampf(weight, 0.0, 1.0)
	# #10 Fighting-Game Hit-Flash: full 0.92 drive into toon_character.gdshader (36% warm ivory + 0.58 Fresnel rim, zero whiteout!)
	var flash_v := 0.92 * w
	for item in saved:
		var m: Variant = item["mat"]
		if m is ShaderMaterial and is_instance_valid(m):
			var sm := m as ShaderMaterial
			sm.set_shader_parameter("flash_amount", flash_v)
			var base_rc: Color = item["rim_color"] as Color
			var base_rs: float = float(item["rim_strength"])
			sm.set_shader_parameter("rim_color", base_rc.lerp(rim_tint, 0.78 * w))
			sm.set_shader_parameter("rim_strength", lerpf(base_rs, maxf(base_rs, 0.52), w))


func _apply_invuln_rim_pulse(saved: Array[Dictionary], rim_strength_val: float) -> void:
	var pulse_norm := clampf(rim_strength_val / 0.52, 0.0, 1.0)
	var rs := clampf(1.25 * pulse_norm, 0.0, 1.38)
	var silver_fresnel := clampf(0.24 * pulse_norm, 0.0, 0.28)
	for item in saved:
		var m: Variant = item["mat"]
		if m is ShaderMaterial and is_instance_valid(m):
			var sm := m as ShaderMaterial
			sm.set_shader_parameter("flash_amount", 0.0)
			sm.set_shader_parameter("rim_color", COL_INVULN_SILVER)
			sm.set_shader_parameter("rim_strength", maxf(float(item["rim_strength"]), rs))
			var base_fr := float(item.get("freeze_amount", 0.0))
			sm.set_shader_parameter("freeze_amount", maxf(base_fr, silver_fresnel))


func _restore_saved_mats(state_dict: Dictionary, clear_flash: bool) -> void:
	var saved_v: Variant = state_dict.get("saved", null)
	if not (saved_v is Array):
		return
	for item in (saved_v as Array):
		if not (item is Dictionary):
			continue
		var m: Variant = (item as Dictionary).get("mat", null)
		if m is ShaderMaterial and is_instance_valid(m):
			var sm := m as ShaderMaterial
			if clear_flash:
				sm.set_shader_parameter("flash_amount", 0.0)
			sm.set_shader_parameter("rim_color", (item as Dictionary)["rim_color"])
			sm.set_shader_parameter("rim_strength", float((item as Dictionary)["rim_strength"]))
			sm.set_shader_parameter("freeze_amount", float((item as Dictionary).get("freeze_amount", 0.0)))


func _set_node_pos(node: Node3D, world_pos: Vector3) -> void:
	if node.is_inside_tree():
		node.global_position = world_pos
	else:
		node.position = world_pos


func _get_node_pos(node: Node3D) -> Vector3:
	return node.global_position if node.is_inside_tree() else node.position


func _resolve_floor_y(world_pos: Vector3, victim_node: Node3D, meta: Dictionary) -> float:
	if meta.has("floor_y"):
		return float(meta["floor_y"])
	if victim_node != null and is_instance_valid(victim_node):
		return maxf(_get_node_pos(victim_node).y, 0.0)
	return maxf(world_pos.y, 0.0) if world_pos.y < 0.35 else 0.0


# ==============================================================================
# POOL CREATION & PARKING (Called Once in prewarm())
# ==============================================================================

func _load_vfx_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			return res as Texture2D
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			if not img.has_mipmaps():
				img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null


func _load_all_textures() -> void:
	_tex_spark_radial = _load_vfx_tex(PATH_TEX_SPARK_RADIAL)
	_tex_shockwave_ring = _load_vfx_tex(PATH_TEX_SHOCKWAVE_RING)
	_tex_ground_crater = _load_vfx_tex(PATH_TEX_GROUND_CRATER)
	_tex_otg_pulse_ring = _load_vfx_tex(PATH_TEX_OTG_PULSE_RING)
	_tex_dust_flipbook = _load_vfx_tex(PATH_TEX_DUST_FLIPBOOK)
	_tex_slash_trail = _load_vfx_tex(PATH_TEX_SLASH_TRAIL)


func _build_shared_meshes() -> void:
	_unit_plane = PlaneMesh.new()
	_unit_plane.size = Vector2.ONE

	_unit_quad = QuadMesh.new()
	_unit_quad.size = Vector2.ONE

	# Tapered razor needle spark (NOT BoxMesh cubes!)
	_spark_needle_mesh = CylinderMesh.new()
	_spark_needle_mesh.top_radius = 0.003
	_spark_needle_mesh.bottom_radius = 0.020
	_spark_needle_mesh.height = 0.30
	_spark_needle_mesh.radial_segments = 4
	_spark_needle_mesh.rings = 1
	_spark_needle_mesh.cap_top = false
	_spark_needle_mesh.cap_bottom = false

	# Fine grit needle (3.5:1, tapered, flown head-first along its velocity): reads as kicked sand, never as beads
	_sand_grain_mesh = CylinderMesh.new()
	_sand_grain_mesh.top_radius = 0.0
	_sand_grain_mesh.bottom_radius = 0.011
	_sand_grain_mesh.height = 0.078
	_sand_grain_mesh.radial_segments = 4
	_sand_grain_mesh.rings = 1
	_sand_grain_mesh.cap_top = false
	_sand_grain_mesh.cap_bottom = false


func _make_mesh_node(node_name: String, mesh_res: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.top_level = true
	mi.mesh = mesh_res
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.visible = false
	_pool_root.add_child(mi)
	_set_node_pos(mi, PARK_POS)
	return mi


func _create_gpu_spark_entry(idx: int) -> Dictionary:
	var p := GPUParticles3D.new()
	p.name = "HitSparkGPU_%d" % idx
	p.top_level = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.amount = GPU_SPARK_FIXED_AMOUNT
	p.one_shot = true
	p.explosiveness = 0.94
	p.lifetime = 0.18
	p.emitting = false
	p.visible = false

	var pm := ParticleProcessMaterial.new()
	pm.particle_flag_align_y = true
	pm.direction = Vector3.FORWARD
	pm.spread = 32.0
	pm.initial_velocity_min = 3.5
	pm.initial_velocity_max = 6.2
	pm.gravity = Vector3(0.0, -7.5, 0.0)
	pm.damping_min = 10.0
	pm.damping_max = 14.0
	pm.scale_min = 0.45
	pm.scale_max = 0.85

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
	grad.add_point(0.55, Color(1.0, 1.0, 1.0, 0.82))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pm.color_ramp = grad_tex
	p.process_material = pm

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(1.0, 0.95, 0.78, 0.86)
	p.material_override = mat
	p.draw_pass_1 = _spark_needle_mesh

	_pool_root.add_child(p)
	_set_node_pos(p, PARK_POS)
	return {"node": p, "pm": pm, "mat": mat, "elapsed": 0.0, "duration": 0.22}


func _create_sand_fan_entry(idx: int) -> Dictionary:
	var p := GPUParticles3D.new()
	p.name = "SandKickFanGPU_%d" % idx
	p.top_level = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.amount = GPU_SAND_FIXED_AMOUNT
	p.one_shot = true
	p.explosiveness = 0.90
	p.lifetime = 0.24
	p.emitting = false
	p.visible = false

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.15, 1.0).normalized()
	pm.spread = 26.0
	pm.initial_velocity_min = 9.4
	pm.initial_velocity_max = 12.6
	pm.gravity = Vector3(0.0, -6.2, 0.0)
	pm.damping_min = 1.6
	pm.damping_max = 2.6
	pm.scale_min = 0.65
	pm.scale_max = 1.15
	pm.particle_flag_align_y = true

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.92))
	grad.add_point(0.62, Color(1.0, 1.0, 1.0, 0.72))
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var grad_tex := GradientTexture1D.new()
	grad_tex.gradient = grad
	pm.color_ramp = grad_tex
	p.process_material = pm

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(COL_SAND_OCHRE.r, COL_SAND_OCHRE.g, COL_SAND_OCHRE.b, 0.54)
	p.material_override = mat
	p.draw_pass_1 = _sand_grain_mesh

	_pool_root.add_child(p)
	_set_node_pos(p, PARK_POS)
	return {"node": p, "pm": pm, "mat": mat, "elapsed": 0.0, "duration": 0.28}


func _create_hit_card_entry(idx: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_KINETIC_RING
	if _tex_spark_radial != null:
		smat.set_shader_parameter("mask_tex", _tex_spark_radial)
	smat.set_shader_parameter("billboard_mode", 1.0)
	smat.set_shader_parameter("alpha_max", 0.65)
	smat.set_shader_parameter("hdr_core_boost", 1.18)
	var mi := _make_mesh_node("HitSparkCard_%d" % idx, _unit_quad, smat)
	return {"node": mi, "mat": smat, "elapsed": 0.0, "duration": 0.10, "start_s": 0.14, "end_s": 0.34}


func _create_ring_entry(idx: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_KINETIC_RING
	if _tex_shockwave_ring != null:
		smat.set_shader_parameter("mask_tex", _tex_shockwave_ring)
	smat.set_shader_parameter("billboard_mode", 0.0)
	smat.set_shader_parameter("alpha_max", 0.50)
	smat.set_shader_parameter("hdr_core_boost", 1.16)
	var mi := _make_mesh_node("KineticRing_%d" % idx, _unit_plane, smat)
	return {
		"node": mi, "mat": smat, "elapsed": 0.0, "duration": 0.26,
		"start_r": 0.4, "end_r": 1.6, "rise_y": 0.0, "travel_vec": Vector3.ZERO, "delay": 0.0, "base_pos": PARK_POS,
	}


func _create_crater_entry(idx: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_GROUND_CRATER
	if _tex_ground_crater != null:
		smat.set_shader_parameter("mask_tex", _tex_ground_crater)
	smat.set_shader_parameter("alpha_max", 0.55)
	var mi := _make_mesh_node("BounceCrater_%d" % idx, _unit_plane, smat)
	return {"node": mi, "mat": smat, "elapsed": 0.0, "duration": 1.10, "diam": 2.6}


func _create_dust_ring_entry(idx: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_DUST_FLIPBOOK
	if _tex_dust_flipbook != null:
		smat.set_shader_parameter("flipbook_tex", _tex_dust_flipbook)
	smat.set_shader_parameter("alpha_max", 0.42)
	var mi := _make_mesh_node("DustRingFlipbook_%d" % idx, _unit_plane, smat)
	return {
		"node": mi, "mat": smat, "elapsed": 0.0, "duration": 0.36,
		"start_r": 0.7, "end_r": 1.7, "max_lift_y": 0.12, "base_pos": PARK_POS,
	}


func _create_air_streak_entry(idx: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_AIR_TRAIL
	if _tex_slash_trail != null:
		smat.set_shader_parameter("mask_tex", _tex_slash_trail)
	smat.set_shader_parameter("alpha_max", 0.42)
	var mi := _make_mesh_node("AirLaunchStreak_%d" % idx, _unit_quad, smat)
	return {"node": mi, "mat": smat, "elapsed": 0.0, "duration": 0.22, "base_pos": PARK_POS, "travel_vec": Vector3(0.0, 0.85, 0.0)}


func _create_reach_entry(idx: int, kind: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_REACH_PRESSURE
	smat.set_shader_parameter("mode", kind)
	smat.set_shader_parameter("billboard_mode", 1.0 if kind == REACH_PUFF else 0.0)
	smat.set_shader_parameter("erode_from", 0.70 if kind == REACH_GRIT else 0.22)
	var names := ["ReachPressureRing_%d", "ReachGritPuff_%d", "ReachGritNeedle_%d"]
	var mi := _make_mesh_node(str(names[kind]) % idx, _unit_plane if kind == REACH_RING else _unit_quad, smat)
	return {
		"node": mi, "mat": smat, "kind": kind, "elapsed": 0.0, "duration": 0.2, "hold": 0.0, "seq": -1,
		"base_pos": PARK_POS, "drift": Vector3.ZERO, "size0": 0.3, "size1": 0.4, "rise": 0.0, "pop": 0.0,
		"rot": Basis.IDENTITY, "p1": Vector3.ZERO, "apex": 0.0, "len": 0.06, "dent": 1.0,
	}


func _create_otg_ring_entry(idx: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_OTG_PULSE
	if _tex_otg_pulse_ring != null:
		smat.set_shader_parameter("mask_tex", _tex_otg_pulse_ring)
	smat.set_shader_parameter("primary_color", COL_OTG_MINT)
	smat.set_shader_parameter("core_color", COL_OTG_CORE)
	smat.set_shader_parameter("alpha_max", 0.54)
	smat.set_shader_parameter("pulse_hz", 2.2)
	smat.set_shader_parameter("rot_speed", 0.45)
	smat.set_shader_parameter("use_arc_gauge", 1.0)
	var mi := _make_mesh_node("OtgPulseRing_%d" % idx, _unit_plane, smat)
	return {"node": mi, "mat": smat, "elapsed": 0.0, "duration": 1.35, "victim": null, "had_victim": false, "floor_y": 0.04}


func _create_invuln_ring_entry(idx: int) -> Dictionary:
	var smat := ShaderMaterial.new()
	smat.shader = SHADER_OTG_PULSE
	if _tex_otg_pulse_ring != null:
		smat.set_shader_parameter("mask_tex", _tex_otg_pulse_ring)
	smat.set_shader_parameter("primary_color", COL_INVULN_SILVER)
	smat.set_shader_parameter("core_color", COL_INVULN_CORE)
	smat.set_shader_parameter("alpha_max", 0.38)
	smat.set_shader_parameter("pulse_hz", 3.2)
	smat.set_shader_parameter("rot_speed", -0.65)
	smat.set_shader_parameter("use_arc_gauge", 0.0)
	var mi := _make_mesh_node("InvulnShieldRing_%d" % idx, _unit_plane, smat)
	return {"node": mi, "mat": smat, "elapsed": 0.0, "duration": 0.75, "victim": null}


func _park_gpu_spark(entry: Dictionary) -> void:
	var p: Variant = entry.get("node", null)
	if p is GPUParticles3D and is_instance_valid(p):
		var gp := p as GPUParticles3D
		gp.emitting = false
		gp.visible = false
		_set_node_pos(gp, PARK_POS)
		_free_gpu_sparks.append(entry)


func _park_sand_fan(entry: Dictionary) -> void:
	var p: Variant = entry.get("node", null)
	if p is GPUParticles3D and is_instance_valid(p):
		var gp := p as GPUParticles3D
		gp.emitting = false
		gp.visible = false
		_set_node_pos(gp, PARK_POS)
		_free_sand_fans.append(entry)


func _park_mesh_entry(entry: Dictionary, pool: Array[Dictionary]) -> void:
	var mi: Variant = entry.get("node", null)
	if mi is MeshInstance3D and is_instance_valid(mi):
		var m := mi as MeshInstance3D
		m.visible = false
		_set_node_pos(m, PARK_POS)
		pool.append(entry)


# ==============================================================================
# D3D12 FORWARD+ 1-FRAME SHADER / PSO WARMUP (Zero First-Hit Stutter)
# ==============================================================================

func _begin_pso_warmup() -> void:
	_pso_warmup_frames_left = 2
	var warm_p := Vector3(0.0, -40.0, 0.0)
	var warm_s := Vector3.ONE * 0.001
	for arr in [_free_hit_cards, _free_rings, _free_craters, _free_dust_rings, _free_air_streaks, _free_otg_rings, _free_reach_rings, _free_reach_puffs, _free_reach_grits]:
		if not (arr as Array).is_empty():
			var mi: MeshInstance3D = (arr as Array)[0]["node"]
			_set_node_pos(mi, warm_p)
			mi.scale = warm_s
			mi.visible = true
	if not _free_gpu_sparks.is_empty():
		var gp: GPUParticles3D = _free_gpu_sparks[0]["node"]
		_set_node_pos(gp, warm_p)
		gp.visible = true
		gp.emitting = true
	if not _free_sand_fans.is_empty():
		var sp: GPUParticles3D = _free_sand_fans[0]["node"]
		_set_node_pos(sp, warm_p)
		sp.visible = true
		sp.emitting = true


func _end_pso_warmup() -> void:
	for arr in [_free_hit_cards, _free_rings, _free_craters, _free_dust_rings, _free_air_streaks, _free_otg_rings, _free_reach_rings, _free_reach_puffs, _free_reach_grits]:
		if not (arr as Array).is_empty():
			var mi: MeshInstance3D = (arr as Array)[0]["node"]
			mi.visible = false
			mi.scale = Vector3.ONE
			_set_node_pos(mi, PARK_POS)
	if not _free_gpu_sparks.is_empty():
		var gp: GPUParticles3D = _free_gpu_sparks[0]["node"]
		gp.emitting = false
		gp.visible = false
		_set_node_pos(gp, PARK_POS)
	if not _free_sand_fans.is_empty():
		var sp: GPUParticles3D = _free_sand_fans[0]["node"]
		sp.emitting = false
		sp.visible = false
		_set_node_pos(sp, PARK_POS)
