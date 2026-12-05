class_name VfxHelper
extends RefCounted

const SLASH_SHADER := preload("res://shaders/vfx_slash.gdshader")
const ELEMENT_SHADER := preload("res://shaders/vfx_element.gdshader")
const HAKI_SHADER := preload("res://shaders/vfx_haki_lightning.gdshader")
const GROUND_DECAL_SHADER := preload("res://shaders/vfx_ground_decal.gdshader")
const PVE_TELEGRAPH_SHADER := preload("res://shaders/vfx_pve_telegraph.gdshader")
const CEL_SMOKE_SHADER := preload("res://shaders/vfx_cel_smoke.gdshader")
const STARBURST_SHADER := preload("res://shaders/vfx_starburst.gdshader")
const IMPACT_FRAME_SHADER := preload("res://shaders/vfx_impact_frame.gdshader")

const MAX_ACTIVE_VFX := 65

# Curated External CC0 (Kenney Particle Pack v1.1) & Bespoke 512x512 Skill Textures
const TEX_FIRE_BURST := "res://assets/textures/vfx/cc0/fire_01.png"
const TEX_FLAME_RIBBON := "res://assets/textures/vfx/cc0/flame_03.png"
const TEX_FLAME_TONGUE := "res://assets/textures/vfx/cc0/flame_05.png"
const TEX_MUZZLE_PLUME := "res://assets/textures/vfx/cc0/muzzle_01.png"
const TEX_MUZZLE_LANCE := "res://assets/textures/vfx/cc0/muzzle_04.png"
const TEX_SMOKE_PUFF := "res://assets/textures/vfx/cc0/smoke_04.png"
const TEX_SMOKE_RING := "res://assets/textures/vfx/cc0/smoke_09.png"
const TEX_DIRT_SHARDS := "res://assets/textures/vfx/cc0/dirt_02.png"
const TEX_SCORCH_RING := "res://assets/textures/vfx/cc0/scorch_02.png"
const TEX_SPARK_RADIAL := "res://assets/textures/vfx/cc0/spark_01.png"
const TEX_SPARK_FORK := "res://assets/textures/vfx/cc0/spark_02.png"
const TEX_LIGHTNING_VERT := "res://assets/textures/vfx/cc0/spark_05.png"
const TEX_LIGHTNING_HORIZ := "res://assets/textures/vfx/cc0/spark_07.png"
const TEX_STAR_FLARE := "res://assets/textures/vfx/cc0/star_08.png"
const TEX_STAR_BURST := "res://assets/textures/vfx/cc0/star_09.png"
const TEX_GLINT_BAR := "res://assets/textures/vfx/cc0/flare_01.png"
const TEX_TWIRL_GALE := "res://assets/textures/vfx/cc0/twirl_02.png"
const TEX_TWIRL_VORTEX := "res://assets/textures/vfx/cc0/twirl_03.png"
const TEX_MAGIC_CIRCLE := "res://assets/textures/vfx/cc0/magic_02.png"
const TEX_MAGIC_CROSS := "res://assets/textures/vfx/cc0/magic_03.png"
const TEX_SHOCK_RING := "res://assets/textures/vfx/cc0/circle_03.png"
const TEX_SLASH_ARC := "res://assets/textures/vfx/cc0/slash_01.png"
const TEX_CLAW_SCRATCH := "res://assets/textures/vfx/cc0/scratch_01.png"
const TEX_BEAM_TRACE := "res://assets/textures/vfx/cc0/trace_06.png"

const TEX_ICE_FACETS := "res://assets/textures/vfx/ice_crystal_facets.png"
const TEX_ICE_CLUSTER := "res://assets/textures/vfx/ice_crystal_cluster_card.png"
const TEX_RASENGAN_VORTEX := "res://assets/textures/vfx/rasengan_spiral_vortex.png"
const TEX_AMATERASU_FLAME := "res://assets/textures/vfx/black_flame_amaterasu.png"
const TEX_GRAVITY_SINGULARITY := "res://assets/textures/vfx/gravity_singularity_ring.png"
const TEX_WIND_BLADES := "res://assets/textures/vfx/wind_cyclone_blades.png"
const TEX_BEAM_PLASMA := "res://assets/textures/vfx/beam_plasma_stream.png"
const TEX_SHOCK_STAR := "res://assets/textures/vfx/shockwave_star_ring.png"

const TEX_FLAME_WISPS := "res://assets/textures/vfx/flame_wisps_noise.png"
const TEX_GROUND_CRACK := "res://assets/textures/vfx/ground_crack_decal.png"
const TEX_LIGHTNING_INK := "res://assets/textures/vfx/lightning_ink_bolt.png"
const TEX_HIT_FLARE_BASE := "res://assets/textures/vfx/hit_spark_flare.png"
const TEX_SLASH_RIBBON := "res://assets/textures/vfx/slash_ribbon_trail.png"

class _VfxPoolJanitor extends Node:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_EXIT_TREE:
			VfxHelper.cleanup_pools(true)
		elif what == NOTIFICATION_PREDELETE:
			VfxHelper.cleanup_pools(false)

static var _slash_ribbon_cache: ArrayMesh = null
static var _helix_ribbon_cache: ArrayMesh = null
static var _flame_plume_cache: ArrayMesh = null
static var _tornado_funnel_cache: ArrayMesh = null
static var _crossed_card_cache: ArrayMesh = null
static var _tri_card_cache: ArrayMesh = null
static var _ice_crystal_caches: Array[ArrayMesh] = []
static var _spark_streak_cache: CylinderMesh = null
static var _headless_cached: int = -1
static var _unit_sphere_cache: SphereMesh = null
static var _unit_cyl_cache: CylinderMesh = null
static var _unit_cyl_open_cache: CylinderMesh = null
static var _unit_cone_cache: CylinderMesh = null
static var _unit_spike_cache: CylinderMesh = null
static var _unit_torus_cache: TorusMesh = null
static var _unit_torus_thin_cache: TorusMesh = null
static var _unit_hex_prism_cache: CylinderMesh = null
static var _unit_shock_cone_cache: CylinderMesh = null
static var _unit_box_cache: BoxMesh = null
static var _unit_quad_cache: QuadMesh = null
static var _unit_plane_cache: PlaneMesh = null
static var _haki_bolt_caches: Array[ArrayMesh] = []
static var _amaterasu_ribbon_caches: Array[ArrayMesh] = []
static var _quake_air_crack_core_cache: ArrayMesh = null
static var _quake_air_crack_ink_cache: ArrayMesh = null
static var _martial_whip_ribbon_cache: ArrayMesh = null
static var _hit_confirm_cross_cache: ArrayMesh = null
static var _guard_hex_ring_cache: TorusMesh = null
static var _guard_break_shard_cache: ArrayMesh = null
static var _prim_mesh_cache: Dictionary = {}
static var _static_mat_cache: Dictionary = {}
static var _template_shader_cache: Dictionary = {}
static var _vfx_tex_cache: Dictionary = {}

# W36A/W36B Non-Neon Fighting Hit-Confirm, Guard-Confirm, Guard-Break & Ground Dust Palette
const HIT_CONFIRM_CORE_IVORY := Color(1.0, 0.9647, 0.8980, 1.0)      # #FFF6E5
const HIT_CONFIRM_AMBER := Color(0.8314, 0.5804, 0.3059, 1.0)        # #D4944E
const HIT_CONFIRM_TERRACOTTA := Color(0.7216, 0.3843, 0.2196, 1.0)   # #B86238
const HIT_CONFIRM_SUMI_INK := Color(0.1490, 0.1255, 0.1098, 0.88)    # #26201C
const GUARD_CONFIRM_CHALK := Color(0.9098, 0.9294, 0.9490, 1.0)      # #E8EDF2
const GUARD_CONFIRM_STEEL := Color(0.4157, 0.5098, 0.6078, 1.0)      # #6A829B
const BOUNCE_RING_TERRACOTTA := Color(0.7843, 0.4784, 0.2431, 1.0)   # #C87A3E
const BOUNCE_RING_IVORY := Color(0.9176, 0.8784, 0.8157, 1.0)        # #EAE0D0

static var _pool_janitor: _VfxPoolJanitor = null
static var _pool_burst: Array[Dictionary] = []
static var _pool_hit_sparks: Array[Dictionary] = []
static var _pool_ring: Array[Dictionary] = []
static var _pool_slash: Array[Dictionary] = []
static var _pool_dust: Array[Dictionary] = []
static var _pool_afterimage: Array[Dictionary] = []
static var _pool_dash_ghost: Array[Dictionary] = []
static var _pool_telegraph: Array[Dictionary] = []
static var _pool_pve_telegraph: Array[Dictionary] = []
static var _pool_enrage_windup: Array[Dictionary] = []
static var _pool_decal: Array[Dictionary] = []
static var _pool_haki: Array[Dictionary] = []
static var _pool_flame_pillar: Array[Dictionary] = []
static var _pool_punch_thrust: Array[Dictionary] = []
static var _pool_elem_atk: Array[Dictionary] = []
static var _pool_elem_hit: Array[Dictionary] = []
static var _pool_gpu: Array[Dictionary] = []
static var _pool_web_sparks: Array[Dictionary] = []
static var _pool_ice_spikes: Array[Dictionary] = []
static var _pool_rasengan: Array[Dictionary] = []
static var _pool_double_orb: Array[Dictionary] = []
static var _pool_tornado: Array[Dictionary] = []
static var _pool_black_flames: Array[Dictionary] = []
static var _pool_beam: Array[Dictionary] = []
static var _pool_shadow_clone: Array[Dictionary] = []
static var _pool_dragon_twister: Array[Dictionary] = []
static var _pool_gatling_fist: Array[Dictionary] = []
static var _pool_lightning_bolt: Array[Dictionary] = []
static var _pool_energy_dome: Array[Dictionary] = []
static var _pool_magma_fist: Array[Dictionary] = []
static var _pool_magma_meteor: Array[Dictionary] = []
static var _pool_ice_prison: Array[Dictionary] = []
static var _pool_light_beam: Array[Dictionary] = []
static var _pool_final_spark: Array[Dictionary] = []
static var _pool_room_dome: Array[Dictionary] = []
static var _pool_quake_crack: Array[Dictionary] = []
static var _pool_martial_contact: Array[Dictionary] = []
static var _pool_guard_contact: Array[Dictionary] = []
static var _pool_guard_break: Array[Dictionary] = []
static var _pool_bounce_ring: Array[Dictionary] = []
static var _pool_martial_whip: Array[Dictionary] = []
static var _pool_dir_contact: Array[Dictionary] = []
static var _pool_ground_slam: Array[Dictionary] = []

static var _impact_overlay_layer: CanvasLayer = null
static var _impact_overlay_rect: ColorRect = null
static var _impact_overlay_mat: ShaderMaterial = null
static var _impact_overlay_tween: Tween = null

static func _ensure_pool_janitor(parent: Node) -> void:
	if is_instance_valid(_pool_janitor):
		return
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var tree := parent.get_tree()
	if tree == null or tree.root == null:
		return
	_pool_janitor = _VfxPoolJanitor.new()
	_pool_janitor.name = "_VfxPoolJanitor"
	tree.root.add_child.call_deferred(_pool_janitor)

static func _free_pool_list(pool: Array[Dictionary], key: String, from_tree_exit: bool = true) -> void:
	for entry in pool:
		var raw: Variant = entry.get(key, null)
		if raw != null and is_instance_valid(raw) and raw is Node:
			var n := raw as Node
			if not n.is_queued_for_deletion():
				var p := n.get_parent()
				if p == null:
					n.free()
				elif not from_tree_exit and is_instance_valid(p) and not p.is_queued_for_deletion():
					p.remove_child(n)
					n.free()
	pool.clear()

static func cleanup_pools(from_tree_exit: bool = false) -> void:
	_free_pool_list(_pool_burst, "outer", from_tree_exit)
	_free_pool_list(_pool_hit_sparks, "root", from_tree_exit)
	_free_pool_list(_pool_ring, "mi", from_tree_exit)
	_free_pool_list(_pool_slash, "root", from_tree_exit)
	_free_pool_list(_pool_dust, "puff", from_tree_exit)
	_free_pool_list(_pool_afterimage, "mi", from_tree_exit)
	_free_pool_list(_pool_dash_ghost, "root", from_tree_exit)
	_free_pool_list(_pool_telegraph, "mi", from_tree_exit)
	_free_pool_list(_pool_pve_telegraph, "root", from_tree_exit)
	_free_pool_list(_pool_enrage_windup, "root", from_tree_exit)
	_free_pool_list(_pool_decal, "mi", from_tree_exit)
	_free_pool_list(_pool_haki, "root", from_tree_exit)
	_free_pool_list(_pool_flame_pillar, "root", from_tree_exit)
	_free_pool_list(_pool_punch_thrust, "root", from_tree_exit)
	_free_pool_list(_pool_elem_atk, "root", from_tree_exit)
	_free_pool_list(_pool_elem_hit, "root", from_tree_exit)
	_free_pool_list(_pool_gpu, "p", from_tree_exit)
	_free_pool_list(_pool_web_sparks, "root", from_tree_exit)
	_free_pool_list(_pool_ice_spikes, "root", from_tree_exit)
	_free_pool_list(_pool_rasengan, "root", from_tree_exit)
	_free_pool_list(_pool_double_orb, "root", from_tree_exit)
	_free_pool_list(_pool_tornado, "root", from_tree_exit)
	_free_pool_list(_pool_black_flames, "root", from_tree_exit)
	_free_pool_list(_pool_beam, "root", from_tree_exit)
	_free_pool_list(_pool_shadow_clone, "root", from_tree_exit)
	_free_pool_list(_pool_dragon_twister, "root", from_tree_exit)
	_free_pool_list(_pool_gatling_fist, "mi", from_tree_exit)
	_free_pool_list(_pool_lightning_bolt, "root", from_tree_exit)
	_free_pool_list(_pool_energy_dome, "root", from_tree_exit)
	_free_pool_list(_pool_magma_fist, "root", from_tree_exit)
	_free_pool_list(_pool_magma_meteor, "root", from_tree_exit)
	_free_pool_list(_pool_ice_prison, "root", from_tree_exit)
	_free_pool_list(_pool_light_beam, "root", from_tree_exit)
	_free_pool_list(_pool_final_spark, "root", from_tree_exit)
	_free_pool_list(_pool_room_dome, "root", from_tree_exit)
	_free_pool_list(_pool_quake_crack, "root", from_tree_exit)
	_free_pool_list(_pool_martial_contact, "root", from_tree_exit)
	_free_pool_list(_pool_guard_contact, "root", from_tree_exit)
	_free_pool_list(_pool_guard_break, "root", from_tree_exit)
	_free_pool_list(_pool_bounce_ring, "root", from_tree_exit)
	_free_pool_list(_pool_martial_whip, "root", from_tree_exit)
	_free_pool_list(_pool_dir_contact, "root", from_tree_exit)
	_free_pool_list(_pool_ground_slam, "root", from_tree_exit)
	_static_mat_cache.clear()
	if _impact_overlay_tween != null and _impact_overlay_tween.is_valid():
		_impact_overlay_tween.kill()
	_impact_overlay_tween = null
	if is_instance_valid(_impact_overlay_layer):
		var op := _impact_overlay_layer.get_parent()
		if op == null:
			_impact_overlay_layer.free()
		elif not from_tree_exit:
			op.remove_child(_impact_overlay_layer)
			_impact_overlay_layer.free()
	_impact_overlay_layer = null
	_impact_overlay_rect = null
	_impact_overlay_mat = null
	_pool_janitor = null

static func recycle_children(parent: Node) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	for ch in parent.get_children():
		if ch.has_meta("_vfx_persistent_controller") and bool(ch.get_meta("_vfx_persistent_controller")):
			if ch.has_method("reset_all"):
				ch.call("reset_all")
			continue
		if ch.has_meta("_vfx_parked") and bool(ch.get_meta("_vfx_parked")):
			if ch is Node3D:
				(ch as Node3D).visible = false
			continue
		parent.remove_child(ch)
		ch.queue_free()

static func _pop_pool_entry(pool: Array[Dictionary], root_key: String, create_fn: Callable) -> Dictionary:
	while not pool.is_empty():
		var entry: Dictionary = pool.pop_back()
		var raw: Variant = entry.get(root_key, null)
		if raw != null and is_instance_valid(raw) and raw is Node and not (raw as Node).is_queued_for_deletion():
			return entry
	return create_fn.call()

static func _attach_or_show_pooled(node: Node3D, parent: Node, entry: Dictionary) -> void:
	if not is_instance_valid(node) or not is_instance_valid(parent):
		return
	var old_tw: Variant = entry.get("_tw", null)
	if old_tw is Tween and (old_tw as Tween).is_valid():
		(old_tw as Tween).kill()
	entry["_tw"] = null
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var cur_p := node.get_parent()
	if cur_p != parent:
		if cur_p != null:
			cur_p.remove_child(node)
		parent.add_child(node)
	node.set_meta("_vfx_parked", false)
	node.visible = true

static func _recycle_parked_entry(node: Node3D, pool: Array[Dictionary], entry: Dictionary, max_pool: int = 24) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	entry["_tw"] = null
	if node is GPUParticles3D:
		(node as GPUParticles3D).emitting = false
	var p := node.get_parent()
	if pool.size() >= max_pool:
		if p != null:
			p.remove_child(node)
		node.queue_free()
		return
	if p != null and is_instance_valid(p) and not p.is_queued_for_deletion() and p.is_inside_tree():
		node.visible = false
		node.global_position = Vector3(0.0, -500.0, 0.0)
		node.set_meta("_vfx_parked", true)
		pool.append(entry)
	else:
		if p != null:
			p.remove_child(node)
		node.visible = false
		node.set_meta("_vfx_parked", false)
		pool.append(entry)

static func _recycle_entry(node: Node, pool: Array[Dictionary], entry: Dictionary, max_pool: int = 24) -> void:
	if not is_instance_valid(node) or node.is_queued_for_deletion():
		return
	entry["_tw"] = null
	var p := node.get_parent()
	if p != null:
		p.remove_child(node)
	if pool.size() < max_pool:
		pool.append(entry)
	else:
		node.queue_free()

static func _try_get_vfx_tex(path: String) -> Texture2D:
	if _vfx_tex_cache.has(path):
		return _vfx_tex_cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is Texture2D:
			tex = res as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null:
			if not img.has_mipmaps():
				img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	_vfx_tex_cache[path] = tex
	return tex

static func _bind_tex_path(mat: ShaderMaterial, path: String) -> void:
	if mat == null:
		return
	var tex := _try_get_vfx_tex(path)
	if tex != null:
		mat.set_shader_parameter("vfx_tex", tex)
		mat.set_shader_parameter("use_vfx_tex", 1.0)
	else:
		mat.set_shader_parameter("use_vfx_tex", 0.0)

static func _bind_optional_vfx_tex(mat: ShaderMaterial, candidates: PackedStringArray) -> void:
	if mat == null:
		return
	for p in candidates:
		var tex := _try_get_vfx_tex(p)
		if tex != null:
			mat.set_shader_parameter("vfx_tex", tex)
			mat.set_shader_parameter("use_vfx_tex", 1.0)
			return
	mat.set_shader_parameter("use_vfx_tex", 0.0)

static func prewarm(parent: Node) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	for tp in [
		TEX_FIRE_BURST, TEX_FLAME_RIBBON, TEX_FLAME_TONGUE, TEX_MUZZLE_PLUME, TEX_MUZZLE_LANCE,
		TEX_SMOKE_PUFF, TEX_SMOKE_RING, TEX_DIRT_SHARDS, TEX_SCORCH_RING,
		TEX_SPARK_RADIAL, TEX_SPARK_FORK, TEX_LIGHTNING_VERT, TEX_LIGHTNING_HORIZ,
		TEX_STAR_FLARE, TEX_STAR_BURST, TEX_GLINT_BAR, TEX_TWIRL_GALE, TEX_TWIRL_VORTEX,
		TEX_MAGIC_CIRCLE, TEX_MAGIC_CROSS, TEX_SHOCK_RING, TEX_SLASH_ARC, TEX_CLAW_SCRATCH,
		TEX_BEAM_TRACE, TEX_ICE_FACETS, TEX_ICE_CLUSTER, TEX_RASENGAN_VORTEX,
		TEX_AMATERASU_FLAME, TEX_GRAVITY_SINGULARITY, TEX_WIND_BLADES, TEX_BEAM_PLASMA, TEX_SHOCK_STAR
	]:
		var _tx := _try_get_vfx_tex(tp)
	var _s := _get_unit_sphere()
	var _c := _get_unit_cyl()
	var _co := _get_unit_cyl_open()
	var _cn := _get_unit_cone()
	var _ss := _get_spark_streak_mesh()
	var _sp := _get_unit_spike()
	var _t := _get_unit_torus()
	var _tt := _get_unit_torus_thin()
	var _hp := _get_unit_hex_prism()
	var _sc := _get_unit_shock_cone()
	var _b := _get_unit_box()
	var _q := _get_unit_quad()
	var _pl := _get_unit_plane()
	var _sr := _get_slash_ribbon_mesh()
	var _mw := _get_martial_whip_ribbon_mesh()
	var _hc := _get_hit_confirm_cross_mesh()
	var _gh := _get_guard_hex_ring_mesh()
	var _gbs := _get_guard_break_hex_shard_mesh()
	var _hr := _get_helix_ribbon_mesh()
	var _fp := _get_flame_plume_mesh()
	var _tf := _get_tornado_funnel_mesh()
	var _cc := _get_crossed_card_mesh()
	var _tc := _get_tri_card_mesh()
	for ci in 3:
		var _ic := _get_ice_crystal_shard_mesh(ci)
	for ai in 4:
		var _ar := _get_amaterasu_ribbon_mesh(ai)
	for bi in 6:
		var _hb := _get_haki_bolt_mesh(bi)
	for _k in 12:
		if _pool_burst.size() < 12:
			_pool_burst.append(_create_burst_entry())
		if _pool_hit_sparks.size() < 12:
			_pool_hit_sparks.append(_create_hit_sparks_entry())
		if _pool_slash.size() < 12:
			_pool_slash.append(_create_slash_entry())
		if _pool_ring.size() < 12:
			_pool_ring.append(_create_ring_entry())
		if _pool_martial_contact.size() < 8:
			_pool_martial_contact.append(_create_martial_contact_entry())
		if _pool_guard_contact.size() < 8:
			_pool_guard_contact.append(_create_guard_contact_entry())
		if _pool_guard_break.size() < 4:
			_pool_guard_break.append(_create_guard_break_entry())
		if _pool_martial_whip.size() < 8:
			_pool_martial_whip.append(_create_martial_whip_entry())
		if _pool_dir_contact.size() < 8:
			_pool_dir_contact.append(_create_dir_contact_entry())
		if _pool_dust.size() < 12:
			_pool_dust.append(_create_dust_entry())
	for _k in 6:
		if _pool_afterimage.size() < 6:
			_pool_afterimage.append(_create_afterimage_entry())
		if _pool_dash_ghost.size() < 6:
			_pool_dash_ghost.append(_create_dash_ghost_entry())
	for _k in 4:
		if _pool_telegraph.size() < 4:
			_pool_telegraph.append(_create_telegraph_entry())
		if _pool_pve_telegraph.size() < 4:
			_pool_pve_telegraph.append(_create_pve_telegraph_entry())
		if _pool_decal.size() < 4:
			_pool_decal.append(_create_decal_entry())
		if _pool_bounce_ring.size() < 4:
			_pool_bounce_ring.append(_create_bounce_ring_entry())
		if _pool_ground_slam.size() < 4:
			_pool_ground_slam.append(_create_ground_slam_entry())
		if _pool_haki.size() < 4:
			_pool_haki.append(_create_haki_entry())
		if _pool_punch_thrust.size() < 4:
			_pool_punch_thrust.append(_create_punch_thrust_entry())
		if _pool_ice_spikes.size() < 4:
			_pool_ice_spikes.append(_create_ice_spikes_entry())
		if _pool_rasengan.size() < 4:
			_pool_rasengan.append(_create_rasengan_entry())
		if _pool_double_orb.size() < 4:
			_pool_double_orb.append(_create_double_orb_entry())
		if _pool_tornado.size() < 4:
			_pool_tornado.append(_create_tornado_entry())
		if _pool_black_flames.size() < 4:
			_pool_black_flames.append(_create_black_flames_entry())
		if _pool_beam.size() < 4:
			_pool_beam.append(_create_beam_entry())
	for _k in 8:
		if _pool_elem_atk.size() < 8:
			_pool_elem_atk.append(_create_elem_atk_entry())
		if _pool_elem_hit.size() < 8:
			_pool_elem_hit.append(_create_elem_hit_entry())
		if _pool_web_sparks.size() < 8:
			_pool_web_sparks.append(_create_web_sparks_entry())
	if not _is_headless() and not OS.has_feature("web"):
		for _k in 6:
			if _pool_gpu.size() < 6:
				_pool_gpu.append(_create_gpu_entry())
	for _k in 3:
		if _pool_flame_pillar.size() < 3:
			_pool_flame_pillar.append(_create_flame_pillar_entry())
	for _k in 2:
		if _pool_enrage_windup.size() < 2:
			_pool_enrage_windup.append(_create_enrage_windup_entry())
	for _k in 4:
		if _pool_shadow_clone.size() < 4:
			_pool_shadow_clone.append(_create_shadow_clone_entry())
		if _pool_dragon_twister.size() < 4:
			_pool_dragon_twister.append(_create_dragon_twister_entry())
		if _pool_lightning_bolt.size() < 4:
			_pool_lightning_bolt.append(_create_lightning_bolt_entry())
		if _pool_energy_dome.size() < 3:
			_pool_energy_dome.append(_create_energy_dome_entry())
		if _pool_magma_fist.size() < 3:
			_pool_magma_fist.append(_create_magma_fist_entry())
		if _pool_magma_meteor.size() < 3:
			_pool_magma_meteor.append(_create_magma_meteor_entry())
		if _pool_ice_prison.size() < 3:
			_pool_ice_prison.append(_create_ice_prison_entry())
		if _pool_light_beam.size() < 3:
			_pool_light_beam.append(_create_light_beam_entry())
		if _pool_final_spark.size() < 2:
			_pool_final_spark.append(_create_final_spark_entry())
		if _pool_room_dome.size() < 2:
			_pool_room_dome.append(_create_room_dome_entry())
	for _k in 8:
		if _pool_gatling_fist.size() < 8:
			_pool_gatling_fist.append(_create_gatling_fist_entry())

static func _get_cached_sphere(rad: float, height: float, radial_segs: int = 12, rings: int = 6) -> SphereMesh:
	var key := "s:%.3f:%.3f:%d:%d" % [rad, height, radial_segs, rings]
	var sm: SphereMesh = _prim_mesh_cache.get(key, null)
	if sm == null:
		sm = SphereMesh.new()
		sm.radius = rad
		sm.height = height
		sm.radial_segments = radial_segs
		sm.rings = rings
		_prim_mesh_cache[key] = sm
	return sm

static func _get_cached_capsule(rad: float, height: float) -> CapsuleMesh:
	var key := "c:%.3f:%.3f" % [rad, height]
	var cm: CapsuleMesh = _prim_mesh_cache.get(key, null)
	if cm == null:
		cm = CapsuleMesh.new()
		cm.radius = rad
		cm.height = height
		cm.radial_segments = 12
		cm.rings = 4
		_prim_mesh_cache[key] = cm
	return cm

static func _get_cached_cyl(top_r: float, bot_r: float, height: float, radial_segs: int = 12, cap_top: bool = true, cap_bot: bool = true) -> CylinderMesh:
	var key := "y:%.3f:%.3f:%.3f:%d:%d:%d" % [top_r, bot_r, height, radial_segs, int(cap_top), int(cap_bot)]
	var cm: CylinderMesh = _prim_mesh_cache.get(key, null)
	if cm == null:
		cm = CylinderMesh.new()
		cm.top_radius = top_r
		cm.bottom_radius = bot_r
		cm.height = height
		cm.radial_segments = radial_segs
		cm.cap_top = cap_top
		cm.cap_bottom = cap_bot
		_prim_mesh_cache[key] = cm
	return cm

static func _get_cached_torus(inner_r: float, outer_r: float, rings: int = 16, ring_segs: int = 8) -> TorusMesh:
	var key := "t:%.3f:%.3f:%d:%d" % [inner_r, outer_r, rings, ring_segs]
	var tm: TorusMesh = _prim_mesh_cache.get(key, null)
	if tm == null:
		tm = TorusMesh.new()
		tm.inner_radius = inner_r
		tm.outer_radius = outer_r
		tm.rings = rings
		tm.ring_segments = ring_segs
		_prim_mesh_cache[key] = tm
	return tm

static func _get_cached_box(sz: Vector3) -> BoxMesh:
	var key := "b:%.3f:%.3f:%.3f" % [sz.x, sz.y, sz.z]
	var bm: BoxMesh = _prim_mesh_cache.get(key, null)
	if bm == null:
		bm = BoxMesh.new()
		bm.size = sz
		_prim_mesh_cache[key] = bm
	return bm

static func _get_unit_cyl_open() -> CylinderMesh:
	if _unit_cyl_open_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 14
		cm.cap_top = false
		cm.cap_bottom = false
		_unit_cyl_open_cache = cm
	return _unit_cyl_open_cache

static func _get_unit_spike() -> CylinderMesh:
	if _unit_spike_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.04
		cm.bottom_radius = 0.50
		cm.height = 1.0
		cm.radial_segments = 6
		_unit_spike_cache = cm
	return _unit_spike_cache

static func _is_headless() -> bool:
	if _headless_cached == -1:
		_headless_cached = 1 if DisplayServer.get_name() == "headless" else 0
	return _headless_cached == 1

static func _count_active_vfx(parent: Node) -> int:
	if parent == null or not is_instance_valid(parent):
		return 0
	var active := 0
	for ch in parent.get_children():
		if ch.is_queued_for_deletion():
			continue
		if ch is Node3D:
			if (ch as Node3D).visible:
				active += 1
		else:
			active += 1
	return active

static func _can_spawn_vfx(parent: Node) -> bool:
	if parent == null or not is_instance_valid(parent):
		return false
	return _count_active_vfx(parent) < MAX_ACTIVE_VFX

static func _make_vfx_mesh(mesh: Mesh = null, mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh != null:
		mi.mesh = mesh
	if mat != null:
		mi.material_override = mat
	return mi

static func _get_unit_sphere() -> SphereMesh:
	if _unit_sphere_cache == null:
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		sp.radial_segments = 12
		sp.rings = 6
		_unit_sphere_cache = sp
	return _unit_sphere_cache

static func _get_unit_cyl() -> CylinderMesh:
	if _unit_cyl_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 12
		_unit_cyl_cache = cm
	return _unit_cyl_cache

static func _get_unit_cone() -> CylinderMesh:
	if _unit_cone_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.004
		cm.bottom_radius = 0.032
		cm.height = 1.0
		cm.radial_segments = 5
		_unit_cone_cache = cm
	return _unit_cone_cache

static func _get_spark_streak_mesh() -> CylinderMesh:
	if _spark_streak_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0025
		cm.bottom_radius = 0.016
		cm.height = 1.0
		cm.radial_segments = 4
		cm.cap_top = false
		cm.cap_bottom = false
		_spark_streak_cache = cm
	return _spark_streak_cache

static func _get_unit_torus() -> TorusMesh:
	if _unit_torus_cache == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.78
		tm.outer_radius = 1.0
		tm.rings = 18
		tm.ring_segments = 8
		_unit_torus_cache = tm
	return _unit_torus_cache

static func _get_unit_torus_thin() -> TorusMesh:
	if _unit_torus_thin_cache == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.92
		tm.outer_radius = 1.0
		tm.rings = 20
		tm.ring_segments = 6
		_unit_torus_thin_cache = tm
	return _unit_torus_thin_cache

static func _get_unit_hex_prism() -> CylinderMesh:
	if _unit_hex_prism_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.06
		cm.bottom_radius = 0.24
		cm.height = 1.0
		cm.radial_segments = 6
		_unit_hex_prism_cache = cm
	return _unit_hex_prism_cache

static func _get_unit_shock_cone() -> CylinderMesh:
	if _unit_shock_cone_cache == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 0.03
		cm.bottom_radius = 0.88
		cm.height = 1.0
		cm.radial_segments = 14
		cm.cap_top = false
		cm.cap_bottom = false
		_unit_shock_cone_cache = cm
	return _unit_shock_cone_cache

static func _get_unit_box() -> BoxMesh:
	if _unit_box_cache == null:
		var bm := BoxMesh.new()
		bm.size = Vector3.ONE
		_unit_box_cache = bm
	return _unit_box_cache

static func _get_unit_quad() -> QuadMesh:
	if _unit_quad_cache == null:
		var qm := QuadMesh.new()
		qm.size = Vector2.ONE
		_unit_quad_cache = qm
	return _unit_quad_cache

static func _get_unit_plane() -> PlaneMesh:
	if _unit_plane_cache == null:
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE
		_unit_plane_cache = pm
	return _unit_plane_cache

static func _get_haki_bolt_mesh(variant_idx: int) -> ArrayMesh:
	if _haki_bolt_caches.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 424242
		for _v in 6:
			var pts: Array[Vector3] = []
			var segs := 12
			for s in segs + 1:
				var t := float(s) / float(segs)
				# Arc outward from perimeter (0.28..1.0) so inner character remains visible!
				var r_x := lerpf(0.24, 1.0, t)
				var arc_y := sin(t * PI) * (0.72 + rng.randf_range(-0.18, 0.28))
				var zig := (1.0 if s % 2 == 0 else -1.0) * rng.randf_range(0.06, 0.16) * sin(t * PI)
				pts.append(Vector3(r_x, arc_y, zig))
			# Ultra-slender half_width so even at 4x scale bolts stay razor-sharp!
			_haki_bolt_caches.append(_build_crossed_ribbon_mesh(pts, rng.randf_range(0.015, 0.022)))
	return _haki_bolt_caches[posmod(variant_idx, _haki_bolt_caches.size())]

static func _get_slash_ribbon_mesh() -> ArrayMesh:
	if _slash_ribbon_cache != null:
		return _slash_ribbon_cache
	# Sleek 28-segment crescent blade ribbon with razor-tapered horns and clean UVs
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var inner_r := 0.56
	var outer_r := 1.34
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(-PI * 0.56, PI * 0.56, t0)
		var a1 := lerpf(-PI * 0.56, PI * 0.56, t1)
		var pinch0 := pow(sin(t0 * PI), 0.78)
		var pinch1 := pow(sin(t1 * PI), 0.78)
		var r_in0 := lerpf(outer_r, inner_r, pinch0)
		var r_in1 := lerpf(outer_r, inner_r, pinch1)

		var p0_in := Vector3(sin(a0) * r_in0, 0.0, -cos(a0) * r_in0)
		var p0_out := Vector3(sin(a0) * outer_r, 0.0, -cos(a0) * outer_r)
		var p1_in := Vector3(sin(a1) * r_in1, 0.0, -cos(a1) * r_in1)
		var p1_out := Vector3(sin(a1) * outer_r, 0.0, -cos(a1) * outer_r)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p0_out)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_out)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_out)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p1_in)
	st.generate_normals()
	_slash_ribbon_cache = st.commit()
	return _slash_ribbon_cache

static func _get_helix_ribbon_mesh() -> ArrayMesh:
	if _helix_ribbon_cache != null:
		return _helix_ribbon_cache
	# Rising open spiral ribbon around unit radius (keeps inner center completely unobstructed!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var turns := 1.45
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var ang0 := t0 * TAU * turns
		var ang1 := t1 * TAU * turns
		var rad0 := lerpf(0.88, 1.24, t0)
		var rad1 := lerpf(0.88, 1.24, t1)
		var half_h0 := sin(t0 * PI) * 0.16 + 0.02
		var half_h1 := sin(t1 * PI) * 0.16 + 0.02

		var c0 := Vector3(cos(ang0) * rad0, t0, sin(ang0) * rad0)
		var c1 := Vector3(cos(ang1) * rad1, t1, sin(ang1) * rad1)
		var p0_lo := c0 + Vector3(0.0, -half_h0, 0.0)
		var p0_hi := c0 + Vector3(0.0, half_h0, 0.0)
		var p1_lo := c1 + Vector3(0.0, -half_h1, 0.0)
		var p1_hi := c1 + Vector3(0.0, half_h1, 0.0)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_lo)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p0_hi)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_hi)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_lo)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_hi)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p1_lo)
	st.generate_normals()
	_helix_ribbon_cache = st.commit()
	return _helix_ribbon_cache

static func _add_faceted_crystal_prism(st: SurfaceTool, offset: Vector3, tilt_deg: Vector3, base_r: float, shoulder_h: float, tip_h: float, sides: int = 5, asym: float = 0.22) -> void:
	var xf := Transform3D(Basis.from_euler(Vector3(deg_to_rad(tilt_deg.x), deg_to_rad(tilt_deg.y), deg_to_rad(tilt_deg.z))), offset)
	var base_ring: Array[Vector3] = []
	var mid_ring: Array[Vector3] = []
	for s in sides:
		var a := TAU * float(s) / float(sides)
		var r_var := base_r * (1.0 + asym * sin(float(s) * 2.3))
		var r_mid := r_var * (0.76 + 0.14 * cos(float(s) * 1.7))
		base_ring.append(xf * Vector3(cos(a) * r_var, 0.0, sin(a) * r_var))
		mid_ring.append(xf * Vector3(cos(a + 0.08) * r_mid, shoulder_h + asym * 0.08 * cos(float(s) * 2.1), sin(a + 0.08) * r_mid))
	var tip := xf * Vector3(asym * base_r * 0.35, tip_h, -asym * base_r * 0.22)
	var bot := xf * Vector3.ZERO
	for s in sides:
		var sn := (s + 1) % sides
		var b0 := base_ring[s]
		var b1 := base_ring[sn]
		var m0 := mid_ring[s]
		var m1 := mid_ring[sn]
		# Lower facet quad
		var n_lo := (b1 - b0).cross(m0 - b0).normalized()
		st.set_normal(n_lo); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(b0)
		st.set_normal(n_lo); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b1)
		st.set_normal(n_lo); st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(m1)
		st.set_normal(n_lo); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(b0)
		st.set_normal(n_lo); st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(m1)
		st.set_normal(n_lo); st.set_uv(Vector2(0.0, 0.45)); st.add_vertex(m0)
		# Sharp beveled upper crystal spire facet
		var n_hi := (m1 - m0).cross(tip - m0).normalized()
		st.set_normal(n_hi); st.set_uv(Vector2(0.0, 0.45)); st.add_vertex(m0)
		st.set_normal(n_hi); st.set_uv(Vector2(1.0, 0.45)); st.add_vertex(m1)
		st.set_normal(n_hi); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(tip)
		# Bottom cap
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(bot)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b1)
		st.set_normal(Vector3.DOWN); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(b0)

static func _get_ice_crystal_shard_mesh(variant: int = 0) -> ArrayMesh:
	if _ice_crystal_caches.is_empty():
		var configs := [
			[Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.0), 0.34, 0.68, 1.0, 5, Vector3(0.14, 0.05, 0.08), Vector3(24.0, 35.0, -18.0), 0.22, 0.38, 0.62, 4],
			[Vector3(0.0, 0.0, 0.0), Vector3(6.0, 18.0, -4.0), 0.30, 0.60, 1.0, 6, Vector3(-0.14, 0.08, 0.12), Vector3(-28.0, -40.0, 22.0), 0.20, 0.35, 0.58, 5],
			[Vector3(0.0, 0.0, 0.0), Vector3(-5.0, -25.0, 7.0), 0.36, 0.72, 1.0, 4, Vector3(0.10, 0.12, -0.14), Vector3(22.0, 120.0, 28.0), 0.24, 0.42, 0.66, 5],
		]
		for cfg in configs:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_add_faceted_crystal_prism(st, cfg[0], cfg[1], float(cfg[2]), float(cfg[3]), float(cfg[4]), int(cfg[5]), 0.26)
			_add_faceted_crystal_prism(st, cfg[6], cfg[7], float(cfg[8]), float(cfg[9]), float(cfg[10]), int(cfg[11]), 0.22)
			_ice_crystal_caches.append(st.commit())
	return _ice_crystal_caches[posmod(variant, _ice_crystal_caches.size())]

static func _get_flame_plume_mesh() -> ArrayMesh:
	if _flame_plume_cache != null:
		return _flame_plume_cache
	# Tapered fluted roaring fire cone (wide roaring base tapering to leaping flame tips)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var segs := 18
	for r in rings:
		var t0 := float(r) / float(rings)
		var t1 := float(r + 1) / float(rings)
		var rad0 := lerpf(1.12, 0.24, pow(t0, 0.85))
		var rad1 := lerpf(1.12, 0.24, pow(t1, 0.85))
		var tw0 := -t0 * 1.15
		var tw1 := -t1 * 1.15
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var flute0 := 1.0 + 0.16 * sin(u0 * TAU * 5.0)
			var flute1 := 1.0 + 0.16 * sin(u1 * TAU * 5.0)
			var a0 := u0 * TAU + tw0
			var a1 := u1 * TAU + tw0
			var b0 := u0 * TAU + tw1
			var b1 := u1 * TAU + tw1
			var p00 := Vector3(cos(a0) * rad0 * flute0, t0, sin(a0) * rad0 * flute0)
			var p10 := Vector3(cos(a1) * rad0 * flute1, t0, sin(a1) * rad0 * flute1)
			var p01 := Vector3(cos(b0) * rad1 * flute0, t1, sin(b0) * rad1 * flute0)
			var p11 := Vector3(cos(b1) * rad1 * flute1, t1, sin(b1) * rad1 * flute1)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t1)); st.add_vertex(p01)
	st.generate_normals()
	_flame_plume_cache = st.commit()
	return _flame_plume_cache

static func _get_tornado_funnel_mesh() -> ArrayMesh:
	if _tornado_funnel_cache != null:
		return _tornado_funnel_cache
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var segs := 18
	for r in rings:
		var t0 := float(r) / float(rings)
		var t1 := float(r + 1) / float(rings)
		var rad0 := lerpf(0.28, 1.48, pow(t0, 1.35))
		var rad1 := lerpf(0.28, 1.48, pow(t1, 1.35))
		var tw0 := t0 * 1.4
		var tw1 := t1 * 1.4
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var a0 := u0 * TAU + tw0
			var a1 := u1 * TAU + tw0
			var b0 := u0 * TAU + tw1
			var b1 := u1 * TAU + tw1
			var p00 := Vector3(cos(a0) * rad0, t0, sin(a0) * rad0)
			var p10 := Vector3(cos(a1) * rad0, t0, sin(a1) * rad0)
			var p01 := Vector3(cos(b0) * rad1, t1, sin(b0) * rad1)
			var p11 := Vector3(cos(b1) * rad1, t1, sin(b1) * rad1)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t1)); st.add_vertex(p01)
	st.generate_normals()
	_tornado_funnel_cache = st.commit()
	return _tornado_funnel_cache

static func _add_card_plane(st: SurfaceTool, yaw_rad: float) -> void:
	var c := cos(yaw_rad) * 0.5
	var s := sin(yaw_rad) * 0.5
	var bl := Vector3(-c, -0.5, -s)
	var br := Vector3(c, -0.5, s)
	var tr := Vector3(c, 0.5, s)
	var tl := Vector3(-c, 0.5, -s)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(br)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(tr)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(bl)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(tr)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(tl)

static func _get_crossed_card_mesh() -> ArrayMesh:
	if _crossed_card_cache != null:
		return _crossed_card_cache
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_card_plane(st, 0.0)
	_add_card_plane(st, PI * 0.5)
	st.generate_normals()
	_crossed_card_cache = st.commit()
	return _crossed_card_cache

static func _get_tri_card_mesh() -> ArrayMesh:
	if _tri_card_cache != null:
		return _tri_card_cache
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_card_plane(st, 0.0)
	_add_card_plane(st, PI / 3.0)
	_add_card_plane(st, (2.0 * PI) / 3.0)
	st.generate_normals()
	_tri_card_cache = st.commit()
	return _tri_card_cache

static func _get_amaterasu_ribbon_mesh(variant: int = 0) -> ArrayMesh:
	if _amaterasu_ribbon_caches.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 777123
		for v in 4:
			var pts: Array[Vector3] = []
			var segs := 6
			var h := rng.randf_range(0.85, 1.15)
			for s in segs + 1:
				var t := float(s) / float(segs)
				var sway := Vector3(sin(t * PI * 2.0 + float(v) * 1.4) * 0.22, h * t, cos(t * PI * 1.6 + float(v) * 1.1) * 0.22)
				pts.append(sway)
			_amaterasu_ribbon_caches.append(_build_crossed_ribbon_mesh(pts, rng.randf_range(0.18, 0.28)))
	return _amaterasu_ribbon_caches[posmod(variant, _amaterasu_ribbon_caches.size())]

static func _make_tex_card_mat(
	tex_path: String,
	primary: Color,
	secondary: Color,
	billboard: bool = true,
	spin_speed: float = 0.0,
	alpha_boost: float = 1.18,
	dark_core: bool = false,
	intensity: float = 1.22
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STARBURST_SHADER
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("ink_color", Color(0.02, 0.01, 0.03, 1.0))
	m.set_shader_parameter("intensity", minf(intensity, 1.28))
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("spin_angle", 0.0)
	m.set_shader_parameter("use_secondary", 1.0)
	m.set_shader_parameter("billboard_mode", 1.0 if billboard else 0.0)
	m.set_shader_parameter("tex_only", 1.0)
	m.set_shader_parameter("spin_speed", spin_speed)
	m.set_shader_parameter("alpha_boost", alpha_boost)
	m.set_shader_parameter("dark_core", 1.0 if dark_core else 0.0)
	_bind_tex_path(m, tex_path)
	return m

static func _make_element_mat(primary: Color, secondary: Color, intensity: float = 1.22, wobble: float = 0.07, speed: float = 3.5, base_alpha: float = 0.86, tex_path: String = "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = ELEMENT_SHADER
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("intensity", minf(intensity, 1.26))
	m.set_shader_parameter("wobble", wobble)
	m.set_shader_parameter("speed", speed)
	m.set_shader_parameter("dissolve", 0.0)
	m.set_shader_parameter("base_alpha", base_alpha)
	m.set_shader_parameter("ribbon_fade", 0.0)
	if tex_path != "":
		_bind_tex_path(m, tex_path)
	elif primary.b > primary.r + 0.25 and primary.g > 0.72:
		m.set_shader_parameter("pattern_mode", 4.0)
		_bind_tex_path(m, TEX_ICE_FACETS)
	else:
		_bind_optional_vfx_tex(m, PackedStringArray([
			TEX_FLAME_WISPS,
			"res://assets/textures/vfx/element_noise.png",
		]))
	return m

static func _make_cel_smoke_mat(
	lit_col: Color = Color(0.86, 0.83, 0.78),
	shadow_col: Color = Color(0.50, 0.49, 0.54),
	rim_col: Color = Color(0.92, 0.90, 0.86),
	wobble: float = 0.065
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = CEL_SMOKE_SHADER
	m.set_shader_parameter("lit_color", lit_col)
	m.set_shader_parameter("shadow_color", shadow_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("dissolve", 0.0)
	m.set_shader_parameter("wobble", wobble)
	m.set_shader_parameter("seed", randf_range(0.0, 99.0))
	_bind_optional_vfx_tex(m, PackedStringArray([
		TEX_SMOKE_PUFF,
		"res://assets/textures/vfx/cel_smoke_puff.png",
	]))
	return m

static func _make_starburst_mat(primary: Color, intensity: float = 1.22, spin_angle: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = STARBURST_SHADER
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("intensity", minf(intensity, 1.28))
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("spin_angle", spin_angle)
	_bind_optional_vfx_tex(m, PackedStringArray([
		TEX_STAR_FLARE,
		TEX_HIT_FLARE_BASE,
	]))
	return m

static func _make_haki_mat(
	core_col: Color = Color(0.02, 0.0, 0.03),
	rim_col: Color = Color(0.86, 0.22, 0.34),
	rim_intensity: float = 1.32,
	crackle_fps: float = 24.0
) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = HAKI_SHADER
	m.set_shader_parameter("core_color", core_col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("rim_intensity", minf(rim_intensity, 1.38))
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("seed", randf_range(0.0, 99.0))
	m.set_shader_parameter("crackle_fps", crackle_fps)
	_bind_optional_vfx_tex(m, PackedStringArray([
		TEX_LIGHTNING_HORIZ,
		TEX_LIGHTNING_INK,
	]))
	return m

static func _make_ground_decal_mat(mode: int, primary: Color, secondary: Color, intensity: float = 1.26) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = GROUND_DECAL_SHADER
	m.set_shader_parameter("decal_mode", mode)
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("intensity", minf(intensity, 1.32))
	_bind_decal_tex_for_mode(m, mode)
	return m

static func _make_slash_mat(intensity: float = 1.20, scroll_speed: float = 7.2, pattern_mode: float = 0.0, use_secondary: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SLASH_SHADER
	m.set_shader_parameter("trail_mode", 0.0)
	m.set_shader_parameter("intensity", intensity)
	m.set_shader_parameter("scroll_speed", scroll_speed)
	m.set_shader_parameter("pattern_mode", pattern_mode)
	m.set_shader_parameter("use_secondary", use_secondary)
	m.set_shader_parameter("progress", 0.0)
	_bind_optional_vfx_tex(m, PackedStringArray([TEX_SLASH_RIBBON]))
	return m

static func _bind_decal_tex_for_mode(mat: ShaderMaterial, mode: int) -> void:
	match mode:
		0:
			mat.set_shader_parameter("use_vfx_tex", 0.0)
		1:
			_bind_tex_path(mat, TEX_GROUND_CRACK)
		2:
			_bind_tex_path(mat, TEX_ICE_FACETS)
		3:
			_bind_tex_path(mat, TEX_AMATERASU_FLAME)
		4:
			_bind_tex_path(mat, TEX_MAGIC_CIRCLE)
		_:
			_bind_tex_path(mat, TEX_SCORCH_RING)

static func _build_crossed_ribbon_mesh(points: Array[Vector3], half_width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := points.size()
	if count < 2:
		return st.commit()

	var side_a: Array[Vector3] = []
	var side_b: Array[Vector3] = []
	for i in count:
		var tangent := Vector3.UP
		if i == 0:
			tangent = (points[1] - points[0])
		elif i == count - 1:
			tangent = (points[count - 1] - points[count - 2])
		else:
			tangent = (points[i + 1] - points[i - 1])
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.FORWARD
		else:
			tangent = tangent.normalized()
		var ref_up := Vector3.UP if absf(tangent.y) < 0.92 else Vector3.RIGHT
		var a := tangent.cross(ref_up).normalized()
		var b := tangent.cross(a).normalized()
		side_a.append(a)
		side_b.append(b)

	for pass_idx in 2:
		var dirs := side_a if pass_idx == 0 else side_b
		for i in count - 1:
			var u0 := float(i) / float(count - 1)
			var u1 := float(i + 1) / float(count - 1)
			var p0 := points[i]
			var p1 := points[i + 1]
			var d0 := dirs[i] * half_width
			var d1 := dirs[i + 1] * half_width

			var v00 := p0 - d0
			var v01 := p0 + d0
			var v10 := p1 - d1
			var v11 := p1 + d1

			st.set_uv(Vector2(u0, 0.0)); st.add_vertex(v00)
			st.set_uv(Vector2(u0, 1.0)); st.add_vertex(v01)
			st.set_uv(Vector2(u1, 1.0)); st.add_vertex(v11)

			st.set_uv(Vector2(u0, 0.0)); st.add_vertex(v00)
			st.set_uv(Vector2(u1, 1.0)); st.add_vertex(v11)
			st.set_uv(Vector2(u1, 0.0)); st.add_vertex(v10)

	st.generate_normals()
	return st.commit()

static func _make_add_mat(color: Color, alpha: float = 0.62, energy: float = 1.22) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, clampf(alpha, 0.0, 0.62))
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = minf(energy, 1.24)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func _make_mix_glow_mat(color: Color, alpha: float = 0.80, energy: float = 1.20) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, clampf(alpha, 0.0, 0.90))
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = clampf(energy, 0.35, 1.26)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

static func _create_burst_entry() -> Dictionary:
	var outer := Node3D.new()
	var cmat := _make_mix_glow_mat(Color.WHITE, 0.78, 1.24)
	var core := _make_vfx_mesh(_get_unit_sphere(), cmat)
	core.scale = Vector3.ONE * 0.24
	outer.add_child(core)

	var fmat := _make_tex_card_mat(TEX_STAR_BURST, Color.WHITE, Color.ORANGE, true, 1.8, 1.22, false, 1.24)
	var flare := _make_vfx_mesh(_get_unit_quad(), fmat)
	flare.scale = Vector3.ONE * 1.95
	outer.add_child(flare)

	var wmat := _make_tex_card_mat(TEX_SHOCK_RING, Color.WHITE, Color.ORANGE, false, 0.0, 1.28, false, 1.22)
	var wave := _make_vfx_mesh(_get_unit_plane(), wmat)
	wave.scale = Vector3.ONE * 2.10
	outer.add_child(wave)

	return { "outer": outer, "core": core, "cmat": cmat, "flare": flare, "fmat": fmat, "wave": wave, "wmat": wmat }

static func spawn_burst(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	start_radius: float = 0.25,
	end_scale: float = 2.4,
	duration: float = 0.24
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_GENERIC_BURST_ORB", VfxQualityFlags.ENABLE_GENERIC_BURST_ORB):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_burst, "outer", Callable(VfxHelper, "_create_burst_entry"))
	var outer: Node3D = entry["outer"]
	var cmat: StandardMaterial3D = entry["cmat"]
	var fmat: ShaderMaterial = entry["fmat"]
	var wmat: ShaderMaterial = entry["wmat"]
	var wave: MeshInstance3D = entry["wave"]

	var cc := color.lightened(0.45)
	cmat.albedo_color = Color(cc.r, cc.g, cc.b, 0.78)
	cmat.emission = cc

	var tex_path := TEX_STAR_BURST
	if color.r > color.b + 0.30 and color.g < 0.72:
		tex_path = TEX_FIRE_BURST
	elif color.b > color.r + 0.18:
		tex_path = TEX_SPARK_FORK
	_bind_tex_path(fmat, tex_path)
	fmat.set_shader_parameter("primary_color", color.lightened(0.22))
	fmat.set_shader_parameter("secondary_color", color.darkened(0.32))
	fmat.set_shader_parameter("progress", 0.0)
	fmat.set_shader_parameter("spin_angle", randf_range(-PI, PI))

	wmat.set_shader_parameter("primary_color", color.lightened(0.18))
	wmat.set_shader_parameter("secondary_color", color.darkened(0.42))
	wmat.set_shader_parameter("progress", 0.0)
	wave.rotation = Vector3(randf_range(-0.22, 0.22), randf_range(-PI, PI), randf_range(-0.22, 0.22))

	_attach_or_show_pooled(outer, parent, entry)
	outer.global_position = world_pos
	outer.scale = Vector3.ONE * start_radius

	var dur := maxf(0.10, duration)
	var tw := outer.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(outer, "scale", Vector3.ONE * (start_radius * end_scale * 0.84), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cmat, "albedo_color:a", 0.0, dur * 0.45)
	tw.tween_method(func(v: float) -> void:
		fmat.set_shader_parameter("progress", v)
		wmat.set_shader_parameter("progress", clampf(v * 1.12, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(outer, _pool_burst, entry, 28))

	if not _is_headless():
		spawn_gpu_particles(parent, world_pos, color, 5 if end_scale >= 2.8 else 3, 5.0, duration + 0.14, 0.075)

static func _create_gpu_entry() -> Dictionary:
	var p := GPUParticles3D.new()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = 8
	p.one_shot = true
	p.explosiveness = 0.92
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.5, 0.0)
	pm.spread = 180.0
	pm.gravity = Vector3(0.0, -9.8, 0.0)
	pm.damping_min = 3.2
	pm.damping_max = 6.0
	p.process_material = pm
	var mat := _make_mix_glow_mat(Color.WHITE, 0.88, 1.65)
	p.material_override = mat
	p.draw_pass_1 = _get_unit_box()
	return { "p": p, "pm": pm, "mat": mat }

static func _create_web_sparks_entry() -> Dictionary:
	var root := Node3D.new()
	root.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mat := _make_mix_glow_mat(Color.WHITE, 0.90, 1.55)
	var shards: Array[MeshInstance3D] = []
	var streak_mesh := _get_spark_streak_mesh()
	for _i in 6:
		var sh := _make_vfx_mesh(streak_mesh, mat)
		root.add_child(sh)
		shards.append(sh)
	return {
		"root": root,
		"mat": mat,
		"shards": shards,
		"vels": [],
		"base_scales": PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.0]),
		"dur": 0.30,
	}

static func _tick_web_sparks(v: float, entry: Dictionary) -> void:
	var dur := float(entry.get("dur", 0.30))
	var t_sec := v * dur
	var drag_factor := (1.0 - exp(-3.8 * t_sec)) / 3.8
	var grav_y := -4.9 * t_sec * t_sec
	var shards: Array = entry["shards"]
	var vels: Array = entry["vels"]
	var base_scales: PackedFloat32Array = entry["base_scales"]
	var mat: StandardMaterial3D = entry["mat"]
	var len_scale := lerpf(0.36, 0.08, v)
	var thick_scale := lerpf(1.85, 0.28, v)
	for i in 6:
		var sh: MeshInstance3D = shards[i]
		var v0: Vector3 = vels[i]
		var p := v0 * drag_factor
		p.y += grav_y
		sh.position = p
		var bs := base_scales[i]
		sh.scale = Vector3(bs * thick_scale, bs * len_scale, bs * thick_scale)
	mat.albedo_color.a = lerpf(0.92, 0.0, clampf((v - 0.30) / 0.70, 0.0, 1.0))

static func spawn_web_sparks(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	_amount: int = 6,
	speed: float = 6.0,
	lifetime: float = 0.30,
	particle_size: float = 0.075
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_WEB_SPARK_STICKS", VfxQualityFlags.ENABLE_WEB_SPARK_STICKS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_web_sparks, "root", Callable(VfxHelper, "_create_web_sparks_entry"))
	var root: Node3D = entry["root"]
	var mat: StandardMaterial3D = entry["mat"]
	var shards: Array = entry["shards"]
	var dur := clampf(lifetime, 0.14, 0.48)
	entry["dur"] = dur

	var mc := color.lightened(0.22)
	mat.albedo_color = Color(mc.r, mc.g, mc.b, 0.92)
	mat.emission = mc

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = world_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var vels: Array = entry["vels"]
	vels.clear()
	var base_scales: PackedFloat32Array = entry["base_scales"]
	var streak_mult := clampf(particle_size / 0.075, 0.55, 2.2)
	for i in 6:
		var ang := (TAU * float(i) / 6.0) + randf_range(-0.32, 0.32)
		var elev := randf_range(0.18, 0.88)
		var dir := Vector3(cos(ang), elev, sin(ang)).normalized()
		var spd := speed * randf_range(0.55, 1.15)
		vels.append(dir * spd)
		var bs := randf_range(0.68, 1.28) * streak_mult
		base_scales[i] = bs
		var sh: MeshInstance3D = shards[i]
		sh.position = Vector3.ZERO
		var up := Vector3.UP if absf(dir.y) < 0.92 else Vector3.RIGHT
		sh.look_at(world_pos + dir, up)
		sh.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
		sh.scale = Vector3(bs * 1.85, bs * 0.36, bs * 1.85)

	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_web_sparks").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_web_sparks, entry, 20))

static func spawn_gpu_particles(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	amount: int = 10,
	speed: float = 6.0,
	lifetime: float = 0.30,
	particle_size: float = 0.075
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_GPU_CUBE_PARTICLES", VfxQualityFlags.ENABLE_GPU_CUBE_PARTICLES):
		return
	if _is_headless() or not _can_spawn_vfx(parent):
		return
	if OS.has_feature("web"):
		spawn_web_sparks(parent, world_pos, color, amount, speed, lifetime, particle_size)
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_gpu, "p", Callable(VfxHelper, "_create_gpu_entry"))
	var p: GPUParticles3D = entry["p"]
	var pm: ParticleProcessMaterial = entry["pm"]
	var mat: StandardMaterial3D = entry["mat"]

	# Keep p.amount constant (8) across reuses to avoid WebGL2/GPU particle buffer reallocations
	p.lifetime = clampf(lifetime, 0.12, 0.45)
	pm.initial_velocity_min = speed * 0.55
	pm.initial_velocity_max = speed * 1.15
	pm.scale_min = particle_size * 0.48
	pm.scale_max = particle_size * 0.95
	pm.color = color
	var mc := color.lightened(0.18)
	mat.albedo_color = Color(mc.r, mc.g, mc.b, 0.88)
	mat.emission = mc

	_attach_or_show_pooled(p, parent, entry)
	p.global_position = world_pos
	p.restart()
	p.emitting = true

	var tw := p.create_tween()
	entry["_tw"] = tw
	tw.tween_interval(p.lifetime + 0.15)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(p, _pool_gpu, entry, 18))

static func _create_hit_sparks_entry() -> Dictionary:
	var root := Node3D.new()
	var smat := _make_starburst_mat(Color.WHITE, 1.24, 0.0)
	smat.set_shader_parameter("alpha_boost", 1.28)
	_bind_tex_path(smat, TEX_STAR_FLARE)
	var star := _make_vfx_mesh(_get_unit_quad(), smat)
	root.add_child(star)
	var smat2 := _make_starburst_mat(Color.WHITE, 1.18, 0.0)
	smat2.set_shader_parameter("alpha_boost", 1.26)
	_bind_tex_path(smat2, TEX_SPARK_FORK)
	var star2 := _make_vfx_mesh(_get_unit_quad(), smat2)
	root.add_child(star2)
	var mat_even := _make_mix_glow_mat(Color.WHITE, 0.88, 1.26)
	var mat_odd := _make_mix_glow_mat(Color.WHITE, 0.86, 1.20)
	var sparks: Array[Node3D] = []
	var spark_meshes: Array[MeshInstance3D] = []
	var streak_mesh := _get_spark_streak_mesh()
	for i in 7:
		var piv := Node3D.new()
		var sp := _make_vfx_mesh(streak_mesh, mat_even if (i % 2 == 0) else mat_odd)
		sp.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		piv.add_child(sp)
		root.add_child(piv)
		sparks.append(piv)
		spark_meshes.append(sp)
	return {
		"root": root,
		"star": star,
		"smat": smat,
		"star2": star2,
		"smat2": smat2,
		"mat_even": mat_even,
		"mat_odd": mat_odd,
		"sparks": sparks,
		"spark_meshes": spark_meshes,
		"dirs": [],
		"dists": PackedFloat32Array(),
		"has_star2": false,
		"star1_start": 0.28,
		"star1_end": 0.96,
		"star2_start": 0.22,
		"star2_end": 0.68,
		"spin0": 0.0,
		"spark_count": 7,
	}

static func _project_dir_to_camera_angle(parent: Node, world_pos: Vector3, world_dir: Vector3) -> float:
	if world_dir.length_squared() < 0.0001:
		return randf_range(-PI, PI)
	var d := world_dir.normalized()
	if parent != null and is_instance_valid(parent) and parent.is_inside_tree() and parent.get_viewport() != null:
		var cam := parent.get_viewport().get_camera_3d()
		if cam != null:
			var cam_r := cam.global_transform.basis.x
			var cam_u := cam.global_transform.basis.y
			var sx := d.dot(cam_r)
			var sy := d.dot(cam_u)
			if sx * sx + sy * sy > 0.0004:
				return atan2(sy, sx)
	return atan2(d.y, d.x)

static func _tick_hit_sparks(v: float, entry: Dictionary) -> void:
	var star: MeshInstance3D = entry["star"]
	var smat: ShaderMaterial = entry["smat"]
	var t_pop1 := clampf(v / 0.28, 0.0, 1.0)
	var ease1 := 1.0 - pow(1.0 - t_pop1, 2.6)
	star.scale = Vector3.ONE * lerpf(float(entry["star1_start"]), float(entry["star1_end"]), ease1)
	smat.set_shader_parameter("progress", v)
	smat.set_shader_parameter("spin_angle", float(entry["spin0"]) + v * 0.14)
	if bool(entry["has_star2"]):
		var star2: MeshInstance3D = entry["star2"]
		var smat2: ShaderMaterial = entry["smat2"]
		var t_pop2 := clampf(v / 0.36, 0.0, 1.0)
		var ease2 := 1.0 - pow(1.0 - t_pop2, 3.0)
		star2.scale = Vector3.ONE * lerpf(float(entry["star2_start"]), float(entry["star2_end"]), ease2)
		smat2.set_shader_parameter("progress", clampf(v / 0.78, 0.0, 1.0))
	var dur := maxf(0.10, float(entry.get("dur", 0.22)))
	var t_sec := v * dur
	var drag_t := (1.0 - exp(-5.2 * t_sec)) / 5.2
	var grav_drop := -5.4 * t_sec * t_sec
	var cross_w := lerpf(0.92, 0.14, v)
	var len_z := lerpf(1.22, 0.22, v)
	var spk_scl := Vector3(cross_w, cross_w, len_z)
	var sparks: Array = entry["sparks"]
	var dirs: Array = entry["dirs"]
	var dists: PackedFloat32Array = entry["dists"]
	var cnt := int(entry["spark_count"])
	for i in cnt:
		var piv: Node3D = sparks[i]
		var spd := dists[i] / maxf(dur * 0.52, 0.08)
		var p := (dirs[i] as Vector3) * (spd * drag_t)
		p.y += grav_drop
		piv.position = p
		piv.scale = spk_scl
	var a_val := lerpf(0.96, 0.0, clampf((v - 0.18) / 0.82, 0.0, 1.0))
	(entry["mat_even"] as StandardMaterial3D).albedo_color.a = a_val
	(entry["mat_odd"] as StandardMaterial3D).albedo_color.a = a_val

static func spawn_hit_sparks(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	count: int = 10,
	spread: float = 2.4,
	duration: float = 0.22,
	hit_dir: Vector3 = Vector3.ZERO
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_HIT_STARBURST", VfxQualityFlags.ENABLE_ANIME_HIT_STARBURST):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_hit_sparks, "root", Callable(VfxHelper, "_create_hit_sparks_entry"))
	var root: Node3D = entry["root"]
	var star: MeshInstance3D = entry["star"]
	var smat: ShaderMaterial = entry["smat"]
	var star2: MeshInstance3D = entry["star2"]
	var smat2: ShaderMaterial = entry["smat2"]
	var mat_even: StandardMaterial3D = entry["mat_even"]
	var mat_odd: StandardMaterial3D = entry["mat_odd"]
	var sparks: Array = entry["sparks"]
	var spark_meshes: Array = entry["spark_meshes"]

	var show_clutter := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)

	# Bold ink-outlined ZZZ/Guilty Gear directional anime impact starburst
	var clamped_spread := clampf(spread, 0.9, 2.8)
	var flare_size := clampf(clamped_spread * (0.34 if show_clutter else 0.42), 0.56, 1.18)
	var has_dir := hit_dir.length_squared() > 0.0001
	var spin0 := _project_dir_to_camera_angle(parent, world_pos, hit_dir) if has_dir else randf_range(-PI, PI)
	entry["spin0"] = spin0
	entry["star1_start"] = 0.34 * flare_size
	entry["star1_end"] = 1.04 * flare_size
	star.scale = Vector3.ONE * float(entry["star1_start"])
	smat.set_shader_parameter("use_vfx_tex", 0.0)
	smat.set_shader_parameter("tex_only", 0.0)
	smat.set_shader_parameter("primary_color", color)
	smat.set_shader_parameter("secondary_color", color.darkened(0.36))
	smat.set_shader_parameter("use_secondary", 1.0)
	smat.set_shader_parameter("ink_color", Color(0.04, 0.02, 0.06, 1.0))
	smat.set_shader_parameter("directional_stretch", 1.62 if has_dir else 1.0)
	smat.set_shader_parameter("forward_bias", 0.30 if has_dir else 0.0)
	smat.set_shader_parameter("impact_flash", 0.85)
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("spin_angle", spin0)

	var use_star2 := show_clutter and (count >= 9)
	entry["has_star2"] = use_star2
	star2.visible = use_star2
	if use_star2:
		entry["star2_start"] = 0.22 * flare_size * 0.72
		entry["star2_end"] = 0.78 * flare_size * 0.72
		star2.scale = Vector3.ONE * float(entry["star2_start"])
		smat2.set_shader_parameter("primary_color", color.lightened(0.28))
		smat2.set_shader_parameter("directional_stretch", 1.25 if has_dir else 1.0)
		smat2.set_shader_parameter("forward_bias", 0.15 if has_dir else 0.0)
		smat2.set_shader_parameter("impact_flash", 0.65)
		smat2.set_shader_parameter("progress", 0.0)
		smat2.set_shader_parameter("spin_angle", spin0 + 0.58)

	var ce := color.lightened(0.45)
	mat_even.albedo_color = Color(ce.r, ce.g, ce.b, 0.94)
	mat_even.emission = ce
	mat_odd.albedo_color = Color(color.r, color.g, color.b, 0.92)
	mat_odd.emission = color

	var spark_count := mini(count, 7)
	if _count_active_vfx(parent) >= MAX_ACTIVE_VFX:
		spark_count = mini(spark_count, 4)
	entry["spark_count"] = spark_count

	var dirs: Array = []
	var dists := PackedFloat32Array()
	var hd := hit_dir.normalized() if has_dir else Vector3.FORWARD
	var basis_up := Vector3.UP if absf(hd.y) < 0.92 else Vector3.RIGHT
	var tangent := hd.cross(basis_up).normalized()
	var bitangent := hd.cross(tangent).normalized()
	_attach_or_show_pooled(root, parent, entry)
	root.global_position = world_pos
	for i in 7:
		var piv: Node3D = sparks[i]
		if i >= spark_count:
			piv.visible = false
			continue
		piv.visible = true
		piv.position = Vector3.ZERO
		piv.scale = Vector3.ONE
		var sm: MeshInstance3D = spark_meshes[i]
		# Elongated cel needle spark streaks along flight path
		sm.scale = Vector3(0.76, randf_range(0.55, 1.08), 0.76)
		var angle := (TAU * float(i) / float(maxi(1, spark_count))) + randf_range(-0.24, 0.24)
		var dir: Vector3
		if has_dir:
			var radial := tangent * cos(angle) + bitangent * sin(angle)
			if i % 3 != 0:
				dir = (hd * randf_range(0.82, 1.45) + radial * randf_range(0.24, 0.62)).normalized()
			else:
				dir = (radial * randf_range(0.72, 1.02) + hd * randf_range(-0.12, 0.28)).normalized()
		else:
			var elev := randf_range(-0.25, 0.65)
			dir = Vector3(cos(angle), elev, sin(angle)).normalized()
		var up := Vector3.UP if absf(dir.y) < 0.92 else Vector3.RIGHT
		piv.look_at(world_pos + dir, up)
		dirs.append(dir)
		dists.append(randf_range(clamped_spread * 0.42, clamped_spread * 0.78))
	entry["dirs"] = dirs
	entry["dists"] = dists

	var tot_dur := maxf(duration, maxf(0.14, duration * 0.84))
	entry["dur"] = tot_dur
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_hit_sparks").bind(entry), 0.0, 1.0, tot_dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_hit_sparks, entry, 28))

static func _create_ring_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_mix_glow_mat(Color.WHITE, 0.34, 1.16)
	var torus := _make_vfx_mesh(_get_unit_torus_thin(), mat)
	torus.scale = Vector3(1.0, 0.24, 1.0)
	root.add_child(torus)

	var wmat := _make_tex_card_mat(TEX_SHOCK_STAR, Color.WHITE, Color.BLACK, false, 0.0, 0.92, false, 1.18)
	var wave := _make_vfx_mesh(_get_unit_plane(), wmat)
	wave.scale = Vector3(2.02, 1.0, 2.02)
	root.add_child(wave)

	return { "mi": root, "torus": torus, "mat": mat, "wave": wave, "wmat": wmat }

static func spawn_shockwave_ring(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	start_radius: float = 0.45,
	end_scale: float = 4.2,
	duration: float = 0.26,
	hit_dir: Vector3 = Vector3.UP
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_SHOCKWAVE_WHEEL_RING", VfxQualityFlags.ENABLE_SHOCKWAVE_WHEEL_RING):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_ring, "mi", Callable(VfxHelper, "_create_ring_entry"))
	var mi: Node3D = entry["mi"]
	var mat: StandardMaterial3D = entry["mat"]
	var wmat: ShaderMaterial = entry["wmat"]

	mat.albedo_color = Color(color.r, color.g, color.b, 0.62)
	mat.emission = color
	wmat.set_shader_parameter("primary_color", color.lightened(0.24))
	wmat.set_shader_parameter("secondary_color", color.darkened(0.35))
	wmat.set_shader_parameter("progress", 0.0)
	wmat.set_shader_parameter("spin_angle", randf_range(-PI, PI))

	_attach_or_show_pooled(mi, parent, entry)
	mi.global_position = world_pos
	var n := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.UP
	if n.dot(Vector3.UP) > 0.995:
		mi.basis = Basis.IDENTITY
	elif n.dot(Vector3.UP) < -0.995:
		mi.basis = Basis(Vector3.RIGHT, PI)
	else:
		mi.basis = Basis(Quaternion(Vector3.UP, n))
	mi.scale = Vector3(start_radius, start_radius * 0.28, start_radius)

	var dur := maxf(0.10, duration)
	var tw := mi.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(start_radius * end_scale, start_radius * 0.09, start_radius * end_scale), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, dur)
	tw.tween_method(func(v: float) -> void: wmat.set_shader_parameter("progress", v), 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(mi, _pool_ring, entry, 24))

static func spawn_shockwave_ring_exact(
	parent: Node,
	world_pos: Vector3,
	color: Color,
	target_radius: float = 2.5,
	duration: float = 0.26,
	hit_dir: Vector3 = Vector3.UP,
	start_ratio: float = 0.22
) -> void:
	var t_r := maxf(0.35, target_radius)
	var sr := clampf(start_ratio, 0.08, 0.75)
	spawn_shockwave_ring(parent, world_pos, color, t_r * sr, 1.0 / sr, duration, hit_dir)

static func spawn_slash_arc_exact(
	parent: Node,
	hit_center: Vector3,
	facing_dir: Vector3,
	color: Color,
	target_radius: float = 2.0,
	duration: float = 0.20,
	tilt_deg: float = 14.0,
	element_id: String = "martial_impact"
) -> void:
	# _get_slash_ribbon_mesh outer_r == 1.34; target_end_scale = target_radius / 1.34
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_SLASH_ARCS", VfxQualityFlags.ENABLE_ANIME_SLASH_ARCS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_slash, "root", Callable(VfxHelper, "_create_slash_entry"))
	var root: Node3D = entry["root"]
	var arc: MeshInstance3D = entry["arc"]
	var smat: ShaderMaterial = entry["smat"]
	var arc2: MeshInstance3D = entry["arc2"]
	var smat2: ShaderMaterial = entry["smat2"]
	var glint_piv: Node3D = entry["glint_piv"]
	var glint: MeshInstance3D = entry["glint"]
	var gmat: ShaderMaterial = entry["gmat"]

	var pal := get_element_palette(element_id, color)
	var pri: Color = pal["primary"]
	var sec: Color = pal["secondary"]
	var core: Color = pal["core"]
	var ink: Color = pal["ink"]
	var pat := float(pal["pattern_mode"])

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = hit_center
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	var flat_dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_dir.length_squared() > 0.001:
		root.look_at(hit_center + flat_dir.normalized(), Vector3.UP)
	root.rotate_object_local(Vector3.FORWARD, deg_to_rad(tilt_deg))

	smat.set_shader_parameter("core_color", core)
	smat.set_shader_parameter("edge_color", Color(pri.r, pri.g, pri.b, 1.0))
	smat.set_shader_parameter("secondary_color", sec)
	smat.set_shader_parameter("use_secondary", 1.0 if pat > 0.5 else 0.0)
	smat.set_shader_parameter("pattern_mode", pat)
	smat.set_shader_parameter("ink_color", ink)
	smat.set_shader_parameter("intensity", 1.20)
	smat.set_shader_parameter("progress", 0.0)

	smat2.set_shader_parameter("core_color", pri.lerp(core, 0.40))
	smat2.set_shader_parameter("edge_color", sec)
	smat2.set_shader_parameter("secondary_color", ink)
	smat2.set_shader_parameter("use_secondary", 1.0)
	smat2.set_shader_parameter("pattern_mode", pat)
	smat2.set_shader_parameter("ink_color", ink)
	smat2.set_shader_parameter("intensity", 1.10)
	smat2.set_shader_parameter("progress", 0.0)

	# #10 Restraint & Anti-Detachment Guard: clamp arc radius tightly so legacy callers NEVER spawn 3m off-screen waves!
	var clamped_r := clampf(target_radius, 0.42, 1.62)
	var end_s := maxf(0.30, clamped_r / 1.34)
	arc.scale = Vector3(end_s * 0.50, 1.0, end_s * 0.50)
	arc.rotation_degrees = Vector3(0.0, -44.0, 0.0)
	arc2.visible = (clamped_r > 1.42)
	arc2.scale = Vector3(end_s * 0.42, 1.0, end_s * 0.42)
	arc2.rotation_degrees = Vector3(0.0, -54.0, 4.0)

	var show_glint := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	glint.visible = show_glint
	gmat.set_shader_parameter("primary_color", core)
	gmat.set_shader_parameter("secondary_color", pri)
	gmat.set_shader_parameter("progress", 0.0)
	glint_piv.rotation_degrees = Vector3(0.0, -42.0, 0.0)
	glint.position = Vector3(0.0, 0.0, -end_s * 0.64)
	glint.scale = Vector3.ONE * clampf(clamped_r * 0.30, 0.34, 0.78)

	var dur := clampf(duration, 0.10, 0.22)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(end_s, 1.0, end_s), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "rotation_degrees:y", 48.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc2, "scale", Vector3(end_s * 0.84, 1.0, end_s * 0.84), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc2, "rotation_degrees:y", 38.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(glint_piv, "rotation_degrees:y", 52.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(glint, "position:z", -end_s * 1.12, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		smat.set_shader_parameter("progress", v)
		smat2.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
		gmat.set_shader_parameter("progress", clampf(v * 1.25, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_slash, entry, 28))

const DIR_CONTACT_MAX_SPARKS := 24
const DIR_CONTACT_MAX_INK := 6

static func _create_dir_contact_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "DirectionalContactImpact"

	# 1) Primary directional anime starburst + razor cross-flare stretched along strike_dir
	var star_mat := _make_starburst_mat(Color.WHITE, 1.32, 0.0)
	star_mat.set_shader_parameter("use_vfx_tex", 0.0)
	star_mat.set_shader_parameter("tex_only", 0.0)
	star_mat.set_shader_parameter("use_secondary", 1.0)
	star_mat.set_shader_parameter("ink_color", Color(0.04, 0.02, 0.07, 1.0))
	var star := _make_vfx_mesh(_get_unit_quad(), star_mat)
	root.add_child(star)

	# 2) Heavy-tier secondary cross-accent flash (snappy 1-2F exposure climax)
	var star2_mat := _make_starburst_mat(Color.WHITE, 1.24, 0.45)
	star2_mat.set_shader_parameter("use_vfx_tex", 0.0)
	star2_mat.set_shader_parameter("tex_only", 0.0)
	star2_mat.set_shader_parameter("use_secondary", 1.0)
	star2_mat.set_shader_parameter("ink_color", Color(0.04, 0.02, 0.07, 1.0))
	var star2 := _make_vfx_mesh(_get_unit_quad(), star2_mat)
	star2.visible = false
	root.add_child(star2)

	# 3) Crisp directional recoil ring (camera/strike plane)
	var ring_mat := _make_mix_glow_mat(Color.WHITE, 0.78, 1.18)
	var ring := _make_vfx_mesh(_get_unit_torus_thin(), ring_mat)
	root.add_child(ring)

	# 4) 24 high-velocity tapered cel spark needles (white-hot core + vibrant archetype primary)
	var core_spk_mat := _make_mix_glow_mat(Color(1.0, 0.99, 0.94), 0.96, 1.32)
	var pri_spk_mat := _make_mix_glow_mat(Color.WHITE, 0.94, 1.24)
	var ink_spk_mat := _make_non_neon_hit_mat(Color(0.06, 0.04, 0.09), 0.90, 1, 0.90)
	var streak_mesh := _get_spark_streak_mesh()

	var spark_pivs: Array[Node3D] = []
	var spark_meshes: Array[MeshInstance3D] = []
	for i in DIR_CONTACT_MAX_SPARKS:
		var piv := Node3D.new()
		var sm := _make_vfx_mesh(streak_mesh, core_spk_mat if (i % 3 == 0) else pri_spk_mat)
		sm.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		piv.add_child(sm)
		root.add_child(piv)
		spark_pivs.append(piv)
		spark_meshes.append(sm)

	# 5) 6 dark sumi-ink impact splinters for razor readability against bright sky/arena
	var ink_pivs: Array[Node3D] = []
	var ink_meshes: Array[MeshInstance3D] = []
	for _j in DIR_CONTACT_MAX_INK:
		var ipiv := Node3D.new()
		var ism := _make_vfx_mesh(streak_mesh, ink_spk_mat)
		ism.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		ipiv.add_child(ism)
		root.add_child(ipiv)
		ink_pivs.append(ipiv)
		ink_meshes.append(ism)

	return {
		"root": root,
		"star": star,
		"star_mat": star_mat,
		"star2": star2,
		"star2_mat": star2_mat,
		"ring": ring,
		"ring_mat": ring_mat,
		"core_spk_mat": core_spk_mat,
		"pri_spk_mat": pri_spk_mat,
		"ink_spk_mat": ink_spk_mat,
		"spark_pivs": spark_pivs,
		"spark_meshes": spark_meshes,
		"ink_pivs": ink_pivs,
		"ink_meshes": ink_meshes,
		"vels": [],
		"spk_lens": PackedFloat32Array(),
		"spk_wids": PackedFloat32Array(),
		"ink_vels": [],
		"ink_lens": PackedFloat32Array(),
		"spark_count": 16,
		"ink_count": 4,
		"has_star2": false,
		"has_ring": true,
		"star_s0": 0.28,
		"star_s1": 0.92,
		"star2_s0": 0.22,
		"star2_s1": 0.72,
		"ring_r0": 0.14,
		"ring_r1": 0.72,
		"spin0": 0.0,
		"dur": 0.22,
		"gravity": -11.5,
		"drag": 4.8,
	}

static func _tick_dir_contact(v: float, entry: Dictionary) -> void:
	var root: Node3D = entry["root"]
	var star: MeshInstance3D = entry["star"]
	var star_mat: ShaderMaterial = entry["star_mat"]
	var t_pop := clampf(v / 0.22, 0.0, 1.0)
	var ease_pop := 1.0 - pow(1.0 - t_pop, 3.0)
	star.scale = Vector3.ONE * lerpf(float(entry["star_s0"]), float(entry["star_s1"]), ease_pop)
	star_mat.set_shader_parameter("progress", v)
	star_mat.set_shader_parameter("spin_angle", float(entry["spin0"]) + v * 0.08)

	if bool(entry["has_star2"]):
		var star2: MeshInstance3D = entry["star2"]
		var star2_mat: ShaderMaterial = entry["star2_mat"]
		var t_p2 := clampf(v / 0.30, 0.0, 1.0)
		star2.scale = Vector3.ONE * lerpf(float(entry["star2_s0"]), float(entry["star2_s1"]), 1.0 - pow(1.0 - t_p2, 2.8))
		star2_mat.set_shader_parameter("progress", clampf(v * 1.22, 0.0, 1.0))

	if bool(entry["has_ring"]):
		var ring: MeshInstance3D = entry["ring"]
		var ring_mat: StandardMaterial3D = entry["ring_mat"]
		var ease_r := 1.0 - pow(1.0 - v, 3.2)
		var cur_r := lerpf(float(entry["ring_r0"]), float(entry["ring_r1"]), ease_r)
		ring.scale = Vector3(cur_r, lerpf(0.065, 0.015, v), cur_r)
		ring_mat.albedo_color.a = 0.78 * (1.0 - smoothstep(0.18, 0.96, v))

	# Parabolic gravity + exponential drag + instantaneous velocity-aligned spark needles!
	var dur := maxf(0.10, float(entry["dur"]))
	var t_sec := v * dur
	var drag := float(entry["drag"])
	var grav := float(entry["gravity"])
	var exp_drag := exp(-drag * t_sec)
	var drag_int := (1.0 - exp_drag) / drag
	var grav_y := 0.5 * grav * t_sec * t_sec
	var root_wp := root.global_position
	var floor_rel_y := -root_wp.y + 0.03

	var width_t := lerpf(1.18, 0.16, v)
	var len_t := lerpf(1.24, 0.24, v)
	var spark_pivs: Array = entry["spark_pivs"]
	var spark_meshes: Array = entry["spark_meshes"]
	var vels: Array = entry["vels"]
	var spk_lens: PackedFloat32Array = entry["spk_lens"]
	var spk_wids: PackedFloat32Array = entry["spk_wids"]
	var scnt := int(entry["spark_count"])
	for i in scnt:
		var piv: Node3D = spark_pivs[i]
		var v0: Vector3 = vels[i]
		var pos := v0 * drag_int
		pos.y += grav_y
		if pos.y < floor_rel_y:
			pos.y = floor_rel_y
		piv.position = pos
		var vel_now := v0 * exp_drag + Vector3(0.0, grav * t_sec, 0.0)
		if vel_now.length_squared() > 0.002:
			var vn := vel_now.normalized()
			var up_v := Vector3.UP if absf(vn.y) < 0.92 else Vector3.RIGHT
			piv.look_at(root_wp + pos + vn, up_v)
		var sm: MeshInstance3D = spark_meshes[i]
		var w_s := spk_wids[i] * width_t
		var l_s := spk_lens[i] * len_t
		sm.scale = Vector3(w_s, l_s, w_s)

	var ink_pivs: Array = entry["ink_pivs"]
	var ink_meshes: Array = entry["ink_meshes"]
	var ink_vels: Array = entry["ink_vels"]
	var ink_lens: PackedFloat32Array = entry["ink_lens"]
	var icnt := int(entry["ink_count"])
	for j in icnt:
		var ipiv: Node3D = ink_pivs[j]
		var iv0: Vector3 = ink_vels[j]
		var ipos := iv0 * drag_int
		ipos.y += grav_y * 0.7
		if ipos.y < floor_rel_y:
			ipos.y = floor_rel_y
		ipiv.position = ipos
		var ism: MeshInstance3D = ink_meshes[j]
		var iw := lerpf(0.95, 0.18, v)
		ism.scale = Vector3(iw, ink_lens[j] * lerpf(1.15, 0.25, v), iw)

	var core_a := 0.96 * (1.0 - smoothstep(0.16, 0.88, v))
	var pri_a := 0.94 * (1.0 - smoothstep(0.22, 1.0, v))
	var ink_a := 0.90 * (1.0 - smoothstep(0.20, 0.95, v))
	(entry["core_spk_mat"] as StandardMaterial3D).albedo_color.a = core_a
	(entry["pri_spk_mat"] as StandardMaterial3D).albedo_color.a = pri_a
	(entry["ink_spk_mat"] as StandardMaterial3D).albedo_color.a = ink_a

## Exact 3D contact-point directional anime hit impact (ZZZ / Guilty Gear Strive style):
## - Stretched directional starburst + razor cross-flare locked to `contact_pos` & `strike_dir`
## - 12~24 high-velocity gravity-curved cel spark needles + dark sumi-ink splinters
## - Directional recoil shock ring (+ floor bounce ring if `is_ground_bounce` is true)
static func spawn_directional_contact_impact(
	parent: Node,
	contact_pos: Vector3,
	strike_dir: Vector3,
	fx_color: Color = Color(1.0, 0.78, 0.26),
	heavy_tier: int = 1,
	is_ground_bounce: bool = false
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_HIT_STARBURST", VfxQualityFlags.ENABLE_ANIME_HIT_STARBURST):
		return
	if parent == null or not is_instance_valid(parent):
		return
	if not contact_pos.is_finite():
		return
	_ensure_pool_janitor(parent)

	var tier := clampi(heavy_tier, 0, 2)
	var hd := strike_dir.normalized() if (strike_dir.is_finite() and strike_dir.length_squared() > 0.0001) else Vector3.FORWARD
	var entry: Dictionary = _pop_pool_entry(_pool_dir_contact, "root", Callable(VfxHelper, "_create_dir_contact_entry"))
	var root: Node3D = entry["root"]
	var star: MeshInstance3D = entry["star"]
	var star_mat: ShaderMaterial = entry["star_mat"]
	var star2: MeshInstance3D = entry["star2"]
	var star2_mat: ShaderMaterial = entry["star2_mat"]
	var ring: MeshInstance3D = entry["ring"]
	var ring_mat: StandardMaterial3D = entry["ring_mat"]
	var core_spk_mat: StandardMaterial3D = entry["core_spk_mat"]
	var pri_spk_mat: StandardMaterial3D = entry["pri_spk_mat"]
	var ink_spk_mat: StandardMaterial3D = entry["ink_spk_mat"]
	var spark_pivs: Array = entry["spark_pivs"]
	var ink_pivs: Array = entry["ink_pivs"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = contact_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var spin0 := _project_dir_to_camera_angle(parent, contact_pos, hd)
	entry["spin0"] = spin0

	var pri_col := fx_color.lightened(0.10)
	var sec_col := fx_color.darkened(0.36)
	var core_col := fx_color.lerp(Color(1.0, 0.99, 0.94), 0.82)

	var flare_sz := 0.58 if tier == 0 else (0.88 if tier == 1 else 1.18)
	var stretch := 1.48 if tier == 0 else (1.76 if tier == 1 else 2.04)
	var f_bias := 0.28 if tier == 0 else (0.38 if tier == 1 else 0.46)
	entry["star_s0"] = flare_sz * 0.34
	entry["star_s1"] = flare_sz
	star.scale = Vector3.ONE * float(entry["star_s0"])
	star_mat.set_shader_parameter("primary_color", pri_col)
	star_mat.set_shader_parameter("secondary_color", sec_col)
	star_mat.set_shader_parameter("ink_color", Color(0.04, 0.02, 0.07, 1.0))
	star_mat.set_shader_parameter("intensity", 1.24 if tier == 0 else (1.32 if tier == 1 else 1.40))
	star_mat.set_shader_parameter("directional_stretch", stretch)
	star_mat.set_shader_parameter("forward_bias", f_bias)
	star_mat.set_shader_parameter("impact_flash", 0.78 if tier == 0 else (0.92 if tier == 1 else 1.0))
	star_mat.set_shader_parameter("spin_angle", spin0)
	star_mat.set_shader_parameter("progress", 0.0)

	var use_star2 := tier >= 2
	entry["has_star2"] = use_star2
	star2.visible = use_star2
	if use_star2:
		entry["star2_s0"] = flare_sz * 0.24
		entry["star2_s1"] = flare_sz * 0.78
		star2.scale = Vector3.ONE * float(entry["star2_s0"])
		star2_mat.set_shader_parameter("primary_color", core_col)
		star2_mat.set_shader_parameter("secondary_color", pri_col)
		star2_mat.set_shader_parameter("directional_stretch", 1.32)
		star2_mat.set_shader_parameter("forward_bias", 0.16)
		star2_mat.set_shader_parameter("impact_flash", 0.95)
		star2_mat.set_shader_parameter("spin_angle", spin0 + 0.62)
		star2_mat.set_shader_parameter("progress", 0.0)

	# Directional recoil ring oriented into camera/strike plane so it NEVER appears edge-on
	var use_ring := tier >= 1
	entry["has_ring"] = use_ring
	ring.visible = use_ring
	if use_ring:
		var r_normal := hd
		if parent.is_inside_tree() and parent.get_viewport() != null:
			var cam := parent.get_viewport().get_camera_3d()
			if cam != null:
				var to_cam := cam.global_position - contact_pos
				if to_cam.length_squared() > 0.001:
					var cdir := to_cam.normalized()
					var a_hd := hd if hd.dot(cdir) >= 0.0 else -hd
					r_normal = a_hd.lerp(cdir, 0.56).normalized()
		ring.basis = _orient_basis_from_up(r_normal)
		entry["ring_r0"] = 0.14 if tier == 1 else 0.20
		entry["ring_r1"] = 0.62 if tier == 1 else 0.92
		ring.scale = Vector3(float(entry["ring_r0"]), 0.06, float(entry["ring_r0"]))
		ring_mat.albedo_color = Color(pri_col.r, pri_col.g, pri_col.b, 0.78)
		ring_mat.emission = pri_col

	core_spk_mat.albedo_color = Color(core_col.r, core_col.g, core_col.b, 0.96)
	core_spk_mat.emission = core_col
	pri_spk_mat.albedo_color = Color(pri_col.r, pri_col.g, pri_col.b, 0.94)
	pri_spk_mat.emission = pri_col
	ink_spk_mat.albedo_color = Color(0.06, 0.04, 0.09, 0.90)

	var spark_cnt := 12 if tier == 0 else (18 if tier == 1 else 24)
	if _count_active_vfx(parent) >= MAX_ACTIVE_VFX:
		spark_cnt = mini(spark_cnt, 12)
	entry["spark_count"] = spark_cnt

	var basis_up := Vector3.UP if absf(hd.y) < 0.92 else Vector3.RIGHT
	var tangent := hd.cross(basis_up).normalized()
	var bitangent := hd.cross(tangent).normalized()

	var vels: Array = []
	var spk_lens := PackedFloat32Array()
	var spk_wids := PackedFloat32Array()
	var spd_base := 7.2 if tier == 0 else (10.4 if tier == 1 else 13.6)
	var cone_split := int(ceil(float(spark_cnt) * 0.72))
	for i in DIR_CONTACT_MAX_SPARKS:
		var piv: Node3D = spark_pivs[i]
		if i >= spark_cnt:
			piv.visible = false
			continue
		piv.visible = true
		piv.position = Vector3.ZERO
		piv.scale = Vector3.ONE
		var ang := (TAU * float(i) / float(maxi(1, spark_cnt))) + randf_range(-0.28, 0.28)
		var radial := tangent * cos(ang) + bitangent * sin(ang)
		var sdir: Vector3
		var spd: float
		if i < cone_split:
			# Tight directional exit cone along strike_dir (14..42 deg half-angle)
			var cone_tan := randf_range(0.24, 0.78)
			sdir = (hd + radial * cone_tan + Vector3(0.0, randf_range(0.06, 0.34), 0.0)).normalized()
			spd = spd_base * randf_range(0.75, 1.32)
		else:
			# Crisp radial recoil spray perpendicular to contact plane
			sdir = (radial * randf_range(0.85, 1.15) + hd * randf_range(-0.18, 0.22) + Vector3(0.0, randf_range(0.10, 0.42), 0.0)).normalized()
			spd = spd_base * randf_range(0.45, 0.85)
		var up_v := Vector3.UP if absf(sdir.y) < 0.92 else Vector3.RIGHT
		piv.look_at(contact_pos + sdir, up_v)
		vels.append(sdir * spd)
		spk_lens.append(randf_range(0.24, 0.56) * (0.80 if tier == 0 else (1.0 if tier == 1 else 1.24)))
		spk_wids.append(randf_range(0.78, 1.32) * (0.85 if tier == 0 else 1.05))
	entry["vels"] = vels
	entry["spk_lens"] = spk_lens
	entry["spk_wids"] = spk_wids

	var ink_cnt := 2 if tier == 0 else (4 if tier == 1 else 6)
	entry["ink_count"] = ink_cnt
	var ink_vels: Array = []
	var ink_lens := PackedFloat32Array()
	for j in DIR_CONTACT_MAX_INK:
		var ipiv: Node3D = ink_pivs[j]
		if j >= ink_cnt:
			ipiv.visible = false
			continue
		ipiv.visible = true
		ipiv.position = Vector3.ZERO
		ipiv.scale = Vector3.ONE
		var iang := (TAU * float(j) / float(maxi(1, ink_cnt))) + 0.37 + randf_range(-0.22, 0.22)
		var irad := tangent * cos(iang) + bitangent * sin(iang)
		var idir := (hd * randf_range(0.45, 1.05) + irad * randf_range(0.55, 0.95)).normalized()
		var iup := Vector3.UP if absf(idir.y) < 0.92 else Vector3.RIGHT
		ipiv.look_at(contact_pos + idir, iup)
		ink_vels.append(idir * (spd_base * randf_range(0.52, 0.92)))
		ink_lens.append(randf_range(0.20, 0.42) * (0.85 if tier == 0 else 1.10))
	entry["ink_vels"] = ink_vels
	entry["ink_lens"] = ink_lens

	var dur := 0.16 if tier == 0 else (0.22 if tier == 1 else 0.27)
	entry["dur"] = dur
	entry["gravity"] = -11.5
	entry["drag"] = 5.2 if tier == 0 else 4.5

	_tick_dir_contact(0.0, entry)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_dir_contact").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_dir_contact, entry, 24))

	if is_ground_bounce:
		spawn_bounce_ring(parent, Vector3(contact_pos.x, 0.04, contact_pos.z), fx_color, 1.05 if tier >= 1 else 0.88)

static func spawn_directional_impact(
	parent: Node,
	hit_pos: Vector3,
	hit_dir: Vector3,
	color: Color,
	is_heavy: bool = false,
	is_guard_broken: bool = false
) -> void:
	if parent == null:
		return
	var hd := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var col := Color(1.0, 0.78, 0.22) if is_guard_broken else (color.lightened(0.16) if is_heavy else color)
	var tier := 2 if is_guard_broken else (1 if is_heavy else 0)
	spawn_directional_contact_impact(parent, hit_pos, hd, col, tier, false)

static func _create_dust_entry() -> Dictionary:
	var mat := _make_cel_smoke_mat(Color(0.78, 0.74, 0.68), Color(0.44, 0.43, 0.48), Color(0.84, 0.81, 0.76), 0.06)
	var puff := _make_vfx_mesh(_get_unit_sphere(), mat)
	return { "puff": puff, "mat": mat }

static func spawn_dust(parent: Node, world_pos: Vector3, count: int = 3) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_CEL_DUST", VfxQualityFlags.ENABLE_ANIME_CEL_DUST):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	# #10 Fighting-Game Restraint: cap to <=3 small low-altitude perimeter puffs (center 0.48m clear, Y<=0.22m)
	# so opaque dust spheres NEVER obscure fighter stances, bounces, or downed silhouettes!
	var eff_cnt := clampi(count, 1, 3)
	for i in eff_cnt:
		var entry: Dictionary = _pop_pool_entry(_pool_dust, "puff", Callable(VfxHelper, "_create_dust_entry"))
		var puff: MeshInstance3D = entry["puff"]
		var mat: ShaderMaterial = entry["mat"]
		mat.set_shader_parameter("lit_color", Color(0.82, 0.79, 0.74))
		mat.set_shader_parameter("shadow_color", Color(0.56, 0.55, 0.60))
		mat.set_shader_parameter("rim_color", Color(0.88, 0.85, 0.80))
		mat.set_shader_parameter("dissolve", 0.36)
		mat.set_shader_parameter("wobble", 0.04)

		var rad := randf_range(0.085, 0.135)
		_attach_or_show_pooled(puff, parent, entry)
		var ang := (TAU * float(i) / float(eff_cnt)) + randf_range(-0.35, 0.35)
		var r_out := randf_range(0.48, 0.72)
		var off := Vector3(cos(ang) * r_out, randf_range(0.04, 0.09), sin(ang) * r_out)
		puff.global_position = world_pos + off
		puff.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		puff.scale = Vector3.ONE * (0.48 * rad)

		var dur := randf_range(0.22, 0.28)
		var tw := puff.create_tween()
		entry["_tw"] = tw
		tw.set_parallel(true)
		tw.tween_property(puff, "global_position", puff.global_position + Vector3(cos(ang) * 0.32, randf_range(0.06, 0.12), sin(ang) * 0.32), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "scale", Vector3.ONE * (randf_range(1.20, 1.45) * rad), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.36, 1.0, dur)
		tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(puff, _pool_dust, entry, 24))

static func spawn_damage_popup(parent: Node, world_pos: Vector3, text: String, color: Color = Color(1.0, 0.92, 0.25)) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_COMBAT_TEXT_POPUPS", VfxQualityFlags.ENABLE_COMBAT_TEXT_POPUPS):
		return
	if parent == null:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 46
	lbl.outline_size = 12
	lbl.modulate = color
	lbl.outline_modulate = Color(0.05, 0.06, 0.1, 0.95)
	parent.add_child(lbl)
	lbl.global_position = world_pos + Vector3(randf_range(-0.3, 0.3), 1.65, 0.0)
	lbl.scale = Vector3.ONE * 0.55

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position:y", lbl.global_position.y + 1.1, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3.ONE * 1.08, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.28)
	tw.chain().tween_callback(lbl.queue_free)

static func _create_slash_entry() -> Dictionary:
	var root := Node3D.new()
	var smat := _make_slash_mat(1.20, 7.2)
	smat.set_shader_parameter("ink_color", Color(0.06, 0.04, 0.08, 1.0))
	var arc := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat)
	root.add_child(arc)

	# Second thin offset brush wake layer for crisp 2-layer anime crescent feel
	var smat2 := _make_slash_mat(1.10, 8.8)
	smat2.set_shader_parameter("ink_color", Color(0.05, 0.03, 0.07, 1.0))
	var arc2 := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat2)
	arc2.position = Vector3(0.0, 0.04, 0.0)
	root.add_child(arc2)

	var glint_piv := Node3D.new()
	root.add_child(glint_piv)
	var gmat := _make_tex_card_mat(TEX_STAR_FLARE, Color.WHITE, Color.CYAN, true, 2.0, 1.25, false, 1.24)
	var glint := _make_vfx_mesh(_get_unit_quad(), gmat)
	glint_piv.add_child(glint)

	return { "root": root, "arc": arc, "smat": smat, "arc2": arc2, "smat2": smat2, "glint_piv": glint_piv, "glint": glint, "gmat": gmat }

static func spawn_slash_arc(
	parent: Node,
	world_pos: Vector3,
	facing_dir: Vector3,
	color: Color,
	size: Vector3 = Vector3(1.8, 0.22, 0.8),
	duration: float = 0.20,
	tilt_deg: float = 14.0
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_SLASH_ARCS", VfxQualityFlags.ENABLE_ANIME_SLASH_ARCS):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_slash, "root", Callable(VfxHelper, "_create_slash_entry"))
	var root: Node3D = entry["root"]
	var arc: MeshInstance3D = entry["arc"]
	var smat: ShaderMaterial = entry["smat"]
	var arc2: MeshInstance3D = entry["arc2"]
	var smat2: ShaderMaterial = entry["smat2"]
	var glint_piv: Node3D = entry["glint_piv"]
	var glint: MeshInstance3D = entry["glint"]
	var gmat: ShaderMaterial = entry["gmat"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = world_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	var flat_dir := Vector3(facing_dir.x, 0.0, facing_dir.z)
	if flat_dir.length_squared() > 0.001:
		root.look_at(world_pos + flat_dir.normalized(), Vector3.UP)
	root.rotate_object_local(Vector3.FORWARD, deg_to_rad(tilt_deg))

	var hot_core := color.lerp(Color(1.0, 0.99, 0.94), 0.68)
	smat.set_shader_parameter("core_color", hot_core)
	smat.set_shader_parameter("edge_color", Color(color.r, color.g, color.b, 1.0))
	smat.set_shader_parameter("ink_color", Color(0.06, 0.04, 0.08, 1.0))
	smat.set_shader_parameter("pattern_mode", 0.0)
	smat.set_shader_parameter("use_secondary", 0.0)
	smat.set_shader_parameter("progress", 0.0)

	smat2.set_shader_parameter("core_color", color.lightened(0.32))
	smat2.set_shader_parameter("edge_color", color.darkened(0.22))
	smat2.set_shader_parameter("ink_color", Color(0.05, 0.03, 0.07, 1.0))
	smat2.set_shader_parameter("pattern_mode", 0.0)
	smat2.set_shader_parameter("use_secondary", 0.0)
	smat2.set_shader_parameter("progress", 0.0)

	var base_rad := clampf(size.x * 0.54, 0.55, 1.28)
	arc.scale = Vector3(base_rad * 0.52, 1.0, base_rad * 0.52)
	arc.rotation_degrees = Vector3(0.0, -44.0, 0.0)
	arc2.visible = false
	arc2.scale = Vector3(base_rad * 0.44, 1.0, base_rad * 0.44)
	arc2.rotation_degrees = Vector3(0.0, -54.0, 4.0)

	glint.visible = VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	gmat.set_shader_parameter("primary_color", hot_core)
	gmat.set_shader_parameter("secondary_color", color)
	gmat.set_shader_parameter("progress", 0.0)
	glint_piv.rotation_degrees = Vector3(0.0, -42.0, 0.0)
	glint.position = Vector3(0.0, 0.0, -base_rad * 0.68)
	glint.scale = Vector3.ONE * clampf(base_rad * 0.36, 0.34, 0.78)

	var dur := clampf(duration, 0.10, 0.22)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(base_rad * 1.06, 1.0, base_rad * 1.06), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc, "rotation_degrees:y", 48.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(glint_piv, "rotation_degrees:y", 52.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(glint, "position:z", -base_rad * 1.22, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		smat.set_shader_parameter("progress", v)
		smat2.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
		gmat.set_shader_parameter("progress", clampf(v * 1.25, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_slash, entry, 28))

static func _create_afterimage_entry() -> Dictionary:
	var mat := _make_add_mat(Color.WHITE, 0.48, 1.8)
	var mi := _make_vfx_mesh(null, mat)
	return { "mi": mi, "mat": mat }

static func spawn_afterimage(parent: Node, world_pos: Vector3, radius: float, height: float, color: Color, yaw: float = 0.0, tilt_x: float = 0.35) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_CAPSULE_AFTERIMAGE", VfxQualityFlags.ENABLE_CAPSULE_AFTERIMAGE):
		return
	if parent == null:
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_afterimage.pop_back() if not _pool_afterimage.is_empty() else _create_afterimage_entry()
	var mesh_inst: MeshInstance3D = entry["mi"]
	var mat: StandardMaterial3D = entry["mat"]
	mesh_inst.mesh = _get_cached_capsule(radius * 0.85, height * 0.92)
	mat.albedo_color = Color(color.r, color.g, color.b, 0.48)
	mat.emission = color

	parent.add_child(mesh_inst)
	mesh_inst.global_position = world_pos
	mesh_inst.rotation = Vector3(tilt_x, yaw, 0.0)

	var tween := mesh_inst.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mesh_inst, _pool_afterimage, entry, 16))

static func _create_dash_ghost_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_element_mat(Color(0.32, 0.74, 0.88), Color(0.08, 0.14, 0.24), 1.18, 0.02, 5.2, 0.56)
	mat.set_shader_parameter("fresnel_power", 1.5)
	mat.set_shader_parameter("ribbon_fade", 0.0)

	var torso := _make_vfx_mesh(_get_cached_capsule(0.28, 1.05), mat)
	torso.position = Vector3(0.0, 0.78, 0.0)
	root.add_child(torso)

	var head := _make_vfx_mesh(_get_cached_sphere(0.24, 0.48, 10, 6), mat)
	head.position = Vector3(0.0, 1.44, 0.04)
	root.add_child(head)

	# Trailing aerodynamic dash scarf/aura wing behind silhouette
	var fin_mesh := _get_cached_box(Vector3(0.42, 0.85, 0.10))
	var fin := _make_vfx_mesh(fin_mesh, mat)
	fin.position = Vector3(0.0, 0.88, -0.22)
	fin.rotation_degrees = Vector3(-22.0, 0.0, 0.0)
	root.add_child(fin)

	return { "root": root, "mat": mat }

## Spawns a pooled translucent anime afterimage silhouette for dashes and flash-steps.
static func spawn_dash_ghost(
	parent: Node,
	world_pos: Vector3,
	yaw: float,
	color: Color,
	scale_vec: Vector3 = Vector3.ONE,
	duration: float = 0.20
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_PRIMITIVE_DASH_GHOST", VfxQualityFlags.ENABLE_PRIMITIVE_DASH_GHOST):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_dash_ghost.pop_back() if not _pool_dash_ghost.is_empty() else _create_dash_ghost_entry()
	var root: Node3D = entry["root"]
	var mat: ShaderMaterial = entry["mat"]

	mat.set_shader_parameter("primary_color", color.lightened(0.24))
	mat.set_shader_parameter("secondary_color", color.darkened(0.68))
	mat.set_shader_parameter("dissolve", 0.0)
	mat.set_shader_parameter("base_alpha", 0.64)

	parent.add_child(root)
	root.global_position = world_pos
	root.rotation = Vector3(0.24, yaw, 0.0)
	root.scale = scale_vec

	var dur := maxf(0.08, duration)
	var back_dir := -Vector3(sin(yaw), 0.0, cos(yaw))
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "global_position", world_pos + back_dir * 0.35, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", scale_vec * Vector3(0.88, 1.06, 0.88), dur)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_dash_ghost, entry, 20))

## Triggers a 1-2 frame high-contrast Wano/JJK manga impact flash & speedline burst (skipped safely in headless).
static func spawn_anime_impact_frame(
	parent: Node,
	accent_color: Color = Color(1.0, 0.92, 0.35),
	duration: float = 0.042
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_IMPACT_FRAME_AND_SPEEDLINES", VfxQualityFlags.ENABLE_IMPACT_FRAME_AND_SPEEDLINES):
		return
	if _is_headless() or parent == null or not is_instance_valid(parent):
		return
	var tree := parent.get_tree()
	if tree == null or tree.root == null:
		return
	_ensure_pool_janitor(parent)

	if not is_instance_valid(_impact_overlay_layer):
		_impact_overlay_layer = CanvasLayer.new()
		_impact_overlay_layer.name = "VfxAnimeImpactLayer"
		_impact_overlay_layer.layer = 92
		tree.root.add_child(_impact_overlay_layer)

		_impact_overlay_rect = ColorRect.new()
		_impact_overlay_rect.name = "VfxAnimeImpactRect"
		_impact_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_impact_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_impact_overlay_rect.color = Color.WHITE
		_impact_overlay_rect.visible = false

		_impact_overlay_mat = ShaderMaterial.new()
		_impact_overlay_mat.shader = IMPACT_FRAME_SHADER
		_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.0)
		_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.0)
		_impact_overlay_mat.set_shader_parameter("impact_mode", 0)
		_impact_overlay_mat.set_shader_parameter("focus_uv", Vector2(0.5, 0.5))
		_bind_optional_vfx_tex(_impact_overlay_mat, PackedStringArray([
			"res://assets/textures/vfx/manga_speedlines.png",
			"res://assets/textures/vfx/impact_speedlines.png",
		]))
		_impact_overlay_rect.material = _impact_overlay_mat
		_impact_overlay_layer.add_child(_impact_overlay_rect)

	if _impact_overlay_tween != null and _impact_overlay_tween.is_valid():
		_impact_overlay_tween.kill()

	# #10 Fighting-Game Restraint: subtle 1-frame color accent ONLY — zero monochrome radial speedlines!
	var dur := clampf(duration, 0.020, 0.036)
	_impact_overlay_mat.set_shader_parameter("accent_color", accent_color)
	_impact_overlay_mat.set_shader_parameter("impact_mode", 0)
	_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.22)
	_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.0)
	_impact_overlay_rect.visible = true

	var tw := _impact_overlay_layer.create_tween()
	tw.set_ignore_time_scale(true)
	_impact_overlay_tween = tw
	tw.tween_method(func(v: float) -> void:
		if not is_instance_valid(_impact_overlay_mat) or not is_instance_valid(_impact_overlay_rect):
			return
		var fade := 1.0 - smoothstep(0.30, 1.0, v)
		_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.22 * fade)
		_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.0)
	, 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		if is_instance_valid(_impact_overlay_mat):
			_impact_overlay_mat.set_shader_parameter("flash_alpha", 0.0)
			_impact_overlay_mat.set_shader_parameter("speedline_alpha", 0.0)
		if is_instance_valid(_impact_overlay_rect):
			_impact_overlay_rect.visible = false
	)

static func spawn_foot_dust(parent: Node, world_pos: Vector3, color: Color = Color(0.84, 0.82, 0.78)) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_CEL_DUST", VfxQualityFlags.ENABLE_ANIME_CEL_DUST):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	# #10 Fighting-Game Restraint: ultra-subtle flat micro foot scuff (<= 0.14m, alpha <= 0.25, zero opaque white eggs!)
	var lit_c := color.lerp(Color(0.86, 0.84, 0.80), 0.55)
	var shad_c := color.darkened(0.34)
	var entry: Dictionary = _pop_pool_entry(_pool_dust, "puff", Callable(VfxHelper, "_create_dust_entry"))
	var mesh_inst: MeshInstance3D = entry["puff"]
	var mat: ShaderMaterial = entry["mat"]
	mat.set_shader_parameter("lit_color", lit_c)
	mat.set_shader_parameter("shadow_color", shad_c)
	mat.set_shader_parameter("rim_color", lit_c.lightened(0.08))
	mat.set_shader_parameter("dissolve", 0.68)
	mat.set_shader_parameter("wobble", 0.025)

	var r := 0.085
	_attach_or_show_pooled(mesh_inst, parent, entry)
	var off := Vector3(randf_range(-0.14, 0.14), 0.03, randf_range(-0.14, 0.14))
	mesh_inst.global_position = world_pos + off
	mesh_inst.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
	mesh_inst.scale = Vector3(0.75 * r, 0.34 * r, 0.75 * r)

	var dur := 0.16
	var tween := mesh_inst.create_tween()
	entry["_tw"] = tween
	tween.set_parallel(true)
	tween.tween_property(mesh_inst, "global_position", mesh_inst.global_position + Vector3(off.x * 0.9, 0.06, off.z * 0.9), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(mesh_inst, "scale", Vector3(1.50 * r, 0.42 * r, 1.50 * r), dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(v: float) -> void: mat.set_shader_parameter("dissolve", v), 0.68, 1.0, dur)
	tween.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(mesh_inst, _pool_dust, entry, 24))

static func spawn_floating_text(parent: Node, world_pos: Vector3, text: String, color: Color = Color(1.0, 0.3, 0.2), duration: float = 1.35) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_COMBAT_TEXT_POPUPS", VfxQualityFlags.ENABLE_COMBAT_TEXT_POPUPS):
		return
	if parent == null:
		return
	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 56
	lbl.outline_size = 10
	lbl.modulate = color
	lbl.outline_modulate = Color(0.08, 0.04, 0.04, 1.0)
	parent.add_child(lbl)
	lbl.global_position = world_pos

	var tween := lbl.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "global_position:y", world_pos.y + 0.9, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tween.chain().tween_callback(lbl.queue_free)

# --- Dedicated One Piece & Naruto 3D Signature VFX ---

static func spawn_rubber_arm(parent: Node, origin: Vector3, dir: Vector3, max_len: float = 8.0, fist_radius: float = 0.42, duration: float = 0.28) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_PRIMITIVE_RUBBER_ARM", VfxQualityFlags.ENABLE_PRIMITIVE_RUBBER_ARM):
		return
	if parent == null:
		return
	var flat_d := Vector3(dir.x, 0.0, dir.z)
	if flat_d.length_squared() < 0.001:
		flat_d = Vector3.FORWARD
	flat_d = flat_d.normalized()

	var root := Node3D.new()
	parent.add_child(root)
	root.global_position = origin
	root.look_at(origin + flat_d, Vector3.UP)

	var arm := _make_vfx_mesh(_get_cached_cyl(0.11, 0.12, 1.0, 12))
	arm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	arm.position = Vector3(0.0, 0.0, -0.5)
	var amat: StandardMaterial3D = _static_mat_cache.get("rubber_arm", null)
	if amat == null:
		amat = StandardMaterial3D.new()
		amat.albedo_color = Color(0.95, 0.72, 0.58)
		amat.roughness = 0.45
		_static_mat_cache["rubber_arm"] = amat
	arm.material_override = amat

	var arm_pivot := Node3D.new()
	arm_pivot.add_child(arm)
	root.add_child(arm_pivot)

	var fist := _make_vfx_mesh(_get_cached_sphere(fist_radius, fist_radius * 2.0, 14, 8))
	var fmat: StandardMaterial3D = _static_mat_cache.get("rubber_fist", null)
	if fmat == null:
		fmat = StandardMaterial3D.new()
		fmat.albedo_color = Color(0.14, 0.05, 0.07)
		fmat.metallic = 0.55
		fmat.roughness = 0.25
		fmat.emission_enabled = true
		fmat.emission = Color(0.86, 0.22, 0.24)
		fmat.emission_energy_multiplier = 1.25
		_static_mat_cache["rubber_fist"] = fmat
	fist.material_override = fmat
	fist.position = Vector3(0.0, 0.0, -0.8)
	root.add_child(fist)

	var arm_reach := maxf(0.35, max_len - fist_radius)
	var out_t := duration * 0.42
	var back_t := duration * 0.58
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arm_pivot, "scale:z", arm_reach, out_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(fist, "position:z", -arm_reach, out_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.chain().set_parallel(true)
	tw.tween_property(arm_pivot, "scale:z", 0.3, back_t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(fist, "position:z", -0.3, back_t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(root.queue_free)

static func _create_gatling_fist_entry() -> Dictionary:
	var mat := _make_mix_glow_mat(Color.WHITE, 0.85, 1.65)
	var mi := _make_vfx_mesh(_get_unit_sphere(), mat)
	return { "mi": mi, "mat": mat }

static func spawn_gatling_fists(parent: Node, origin: Vector3, dir: Vector3, count: int = 8, reach: float = 4.6) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_GATLING_BUBBLE_FISTS", VfxQualityFlags.ENABLE_GATLING_BUBBLE_FISTS):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var flat_d := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat_d.length_squared() < 0.001:
		flat_d = Vector3.FORWARD
	var right_v := flat_d.cross(Vector3.UP).normalized()
	for i in count:
		var side := randf_range(-1.1, 1.1)
		var vert := randf_range(-0.45, 0.65)
		var start_p := origin + right_v * side + Vector3(0.0, vert, 0.0)
		var end_p := start_p + flat_d * randf_range(reach * 0.65, reach)
		var entry: Dictionary = _pop_pool_entry(_pool_gatling_fist, "mi", Callable(VfxHelper, "_create_gatling_fist_entry"))
		var fist: MeshInstance3D = entry["mi"]
		var mat: StandardMaterial3D = entry["mat"]
		var r_f := randf_range(0.22, 0.34)
		var col := Color(1.0, 0.24, 0.26) if i % 2 == 0 else Color(0.95, 0.72, 0.56)
		mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
		mat.emission = col
		parent.add_child(fist)
		fist.global_position = start_p
		fist.scale = Vector3.ONE * r_f
		var tw := fist.create_tween()
		entry["_tw"] = tw
		tw.set_parallel(true)
		tw.tween_property(fist, "global_position", end_p, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(fist, "scale", Vector3(1.25 * r_f, 1.25 * r_f, 2.2 * r_f), 0.14)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.15)
		tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(fist, _pool_gatling_fist, entry, 20))

static func _create_lightning_bolt_entry() -> Dictionary:
	var root := Node3D.new()
	var hmat := _make_haki_mat(Color(0.02, 0.01, 0.04), Color(0.35, 0.88, 1.0), 1.24, 28.0)
	_bind_tex_path(hmat, TEX_LIGHTNING_HORIZ)
	var bolt_mi := _make_vfx_mesh(null, hmat)
	root.add_child(bolt_mi)
	var fork_mi := _make_vfx_mesh(null, hmat)
	root.add_child(fork_mi)
	var end_smat := _make_tex_card_mat(TEX_SPARK_FORK, Color.WHITE, Color.BLACK, true, 4.5, 1.26, false, 1.24)
	var end_spark := _make_vfx_mesh(_get_unit_quad(), end_smat)
	root.add_child(end_spark)
	var start_smat := _make_tex_card_mat(TEX_SPARK_RADIAL, Color.WHITE, Color.BLACK, true, -5.0, 1.24, false, 1.22)
	var start_spark := _make_vfx_mesh(_get_unit_quad(), start_smat)
	root.add_child(start_spark)
	return {
		"root": root,
		"hmat": hmat,
		"bolt_mi": bolt_mi,
		"fork_mi": fork_mi,
		"end_smat": end_smat,
		"end_spark": end_spark,
		"start_smat": start_smat,
		"start_spark": start_spark,
	}

static func spawn_lightning_bolt(parent: Node, start_pos: Vector3, end_pos: Vector3, color: Color = Color(0.35, 0.88, 1.0), segments: int = 7, duration: float = 0.28) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_HAKI_AND_LIGHTNING", VfxQualityFlags.ENABLE_ANIME_HAKI_AND_LIGHTNING):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_lightning_bolt, "root", Callable(VfxHelper, "_create_lightning_bolt_entry"))
	var root: Node3D = entry["root"]
	var hmat: ShaderMaterial = entry["hmat"]
	var bolt_mi: MeshInstance3D = entry["bolt_mi"]
	var fork_mi: MeshInstance3D = entry["fork_mi"]
	var end_smat: ShaderMaterial = entry["end_smat"]
	var end_spark: MeshInstance3D = entry["end_spark"]
	var start_smat: ShaderMaterial = entry["start_smat"]
	var start_spark: MeshInstance3D = entry["start_spark"]
	parent.add_child(root)
	root.position = Vector3.ZERO
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var span := end_pos - start_pos
	var span_len := maxf(0.25, span.length())
	var seg_cnt := clampi(segments, 4, 12)
	var amp := clampf(span_len * 0.085, 0.22, 0.58)
	var pts: Array[Vector3] = [start_pos]
	for i in range(1, seg_cnt):
		var t := float(i) / float(seg_cnt)
		var env := sin(t * PI)
		var jitter := Vector3(randf_range(-amp, amp), randf_range(-amp * 0.6, amp * 0.6), randf_range(-amp, amp)) * env
		pts.append(start_pos + span * t + jitter)
	pts.append(end_pos)

	var core_c := Color(0.02, 0.01, 0.04) if color.get_luminance() < 0.14 else color.lightened(0.68)
	hmat.set_shader_parameter("core_color", core_c)
	hmat.set_shader_parameter("rim_color", color)
	hmat.set_shader_parameter("progress", 0.0)
	hmat.set_shader_parameter("seed", randf_range(0.0, 99.0))
	var bolt_w := clampf(span_len * 0.032, 0.11, 0.22)
	bolt_mi.mesh = _build_crossed_ribbon_mesh(pts, bolt_w)

	var mid_i := maxi(1, pts.size() / 2)
	var fork_pts: Array[Vector3] = [
		pts[mid_i],
		pts[mid_i].lerp(end_pos, 0.35) + Vector3(randf_range(-0.65, 0.65), randf_range(-0.35, 0.55), randf_range(-0.65, 0.65)),
		pts[mid_i].lerp(end_pos, 0.72) + Vector3(randf_range(-0.95, 0.95), randf_range(-0.45, 0.65), randf_range(-0.95, 0.95)),
	]
	fork_mi.mesh = _build_crossed_ribbon_mesh(fork_pts, bolt_w * 0.62)

	var show_sparks := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	end_spark.visible = show_sparks
	start_spark.visible = show_sparks
	end_smat.set_shader_parameter("primary_color", color.lightened(0.28))
	end_smat.set_shader_parameter("secondary_color", color.darkened(0.35))
	end_smat.set_shader_parameter("progress", 0.0)
	end_spark.position = end_pos
	end_spark.scale = Vector3.ONE * clampf(span_len * 0.22, 0.85, 1.85)

	start_smat.set_shader_parameter("primary_color", color.lightened(0.32))
	start_smat.set_shader_parameter("secondary_color", color.darkened(0.30))
	start_smat.set_shader_parameter("progress", 0.0)
	start_spark.position = start_pos
	start_spark.scale = Vector3.ONE * clampf(span_len * 0.16, 0.60, 1.25)
	if not show_sparks:
		spawn_hit_sparks(parent, end_pos, color, 6, 1.8, minf(duration, 0.20), Vector3.UP)

	var dur := maxf(0.12, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_method(func(v: float) -> void:
		hmat.set_shader_parameter("progress", v)
		end_smat.set_shader_parameter("progress", v)
		start_smat.set_shader_parameter("progress", clampf(v * 1.25, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_lightning_bolt, entry, 8))

static func _create_shadow_clone_entry() -> Dictionary:
	var clone := Node3D.new()
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.28, 0.80, 1.0, 0.85)
	bmat.emission_enabled = true
	bmat.emission = Color(0.28, 0.80, 1.0)
	bmat.emission_energy_multiplier = 1.3
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var body := _make_vfx_mesh(_get_cached_capsule(0.34, 1.45), bmat)
	body.position = Vector3(0.0, 0.82, 0.0)
	clone.add_child(body)
	var head := _make_vfx_mesh(_get_cached_sphere(0.28, 0.56, 12, 6), bmat)
	head.position = Vector3(0.0, 1.52, 0.0)
	clone.add_child(head)
	return { "root": clone, "bmat": bmat }

static func spawn_shadow_clone_rush(parent: Node, start_pos: Vector3, target_pos: Vector3, body_color: Color = Color(0.28, 0.80, 1.0)) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_SNOWMAN_SHADOW_CLONE", VfxQualityFlags.ENABLE_SNOWMAN_SHADOW_CLONE):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	spawn_dust(parent, start_pos + Vector3(0.0, 0.6, 0.0), 6)
	var entry: Dictionary = _pop_pool_entry(_pool_shadow_clone, "root", Callable(VfxHelper, "_create_shadow_clone_entry"))
	var clone: Node3D = entry["root"]
	var bmat: StandardMaterial3D = entry["bmat"]
	bmat.albedo_color = Color(body_color.r, body_color.g, body_color.b, 0.85)
	bmat.emission = body_color
	parent.add_child(clone)
	clone.rotation = Vector3.ZERO
	clone.scale = Vector3.ONE
	clone.global_position = start_pos
	var flat_t := Vector3(target_pos.x, start_pos.y, target_pos.z)
	if start_pos.distance_to(flat_t) > 0.05:
		clone.look_at(flat_t, Vector3.UP)

	var tw := clone.create_tween()
	entry["_tw"] = tw
	tw.tween_property(clone, "global_position", target_pos, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		if is_instance_valid(parent):
			spawn_dust(parent, target_pos + Vector3(0.0, 0.7, 0.0), 5)
			spawn_hit_sparks(parent, target_pos + Vector3(0.0, 0.9, 0.0), Color(0.45, 0.88, 1.0), 8, 2.2)
	)
	tw.tween_property(bmat, "albedo_color:a", 0.0, 0.12)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(clone, _pool_shadow_clone, entry, 8))

static func _create_flame_pillar_entry() -> Dictionary:
	var root := Node3D.new()
	var helix_mesh := _get_helix_ribbon_mesh()
	var rmat_a := _make_element_mat(Color(0.92, 0.38, 0.14), Color(0.18, 0.05, 0.03), 1.22, 0.035, 6.2, 0.56, TEX_FLAME_WISPS)
	rmat_a.set_shader_parameter("ribbon_fade", 1.0)
	rmat_a.set_shader_parameter("fresnel_power", 2.0)
	var rmat_b := _make_element_mat(Color(0.94, 0.72, 0.30), Color(0.24, 0.07, 0.03), 1.24, 0.025, 7.6, 0.66, TEX_FLAME_RIBBON)
	rmat_b.set_shader_parameter("ribbon_fade", 1.0)
	rmat_b.set_shader_parameter("fresnel_power", 1.65)

	var cone := _make_vfx_mesh(_get_flame_plume_mesh(), rmat_a)
	cone.scale = Vector3(1.02, 0.96, 1.02)
	root.add_child(cone)

	var ribbons: Array[MeshInstance3D] = []
	for i in 2:
		var rm := _make_vfx_mesh(helix_mesh, rmat_b)
		rm.rotation_degrees = Vector3(0.0, float(i) * 180.0, 0.0)
		rm.scale = Vector3(0.78, 1.0, 0.78)
		root.add_child(rm)
		ribbons.append(rm)

	# 2 volumetric 3D tri-card roaring fire tongue / wind blade towers (zero boxy glass cylinder!)
	var tri_mesh := _get_tri_card_mesh()
	var fmat_a := _make_tex_card_mat(TEX_FIRE_BURST, Color(1.0, 0.42, 0.10), Color(0.55, 0.10, 0.04), false, 0.0, 1.24, false, 1.22)
	var fcard_a := _make_vfx_mesh(tri_mesh, fmat_a)
	fcard_a.position = Vector3(0.0, 0.42, 0.0)
	fcard_a.scale = Vector3(1.85, 0.88, 1.85)
	root.add_child(fcard_a)

	var fmat_b := _make_tex_card_mat(TEX_FLAME_TONGUE, Color(1.0, 0.78, 0.24), Color(0.86, 0.22, 0.06), false, 0.0, 1.22, false, 1.22)
	var fcard_b := _make_vfx_mesh(tri_mesh, fmat_b)
	fcard_b.position = Vector3(0.0, 0.48, 0.0)
	fcard_b.rotation_degrees = Vector3(0.0, 30.0, 0.0)
	fcard_b.scale = Vector3(1.45, 0.98, 1.45)
	root.add_child(fcard_b)

	# Base scorch / vortex ring card + 2 ascending vortex swirl planes (replaces thick donuts!)
	var bmat := _make_tex_card_mat(TEX_SCORCH_RING, Color(1.0, 0.42, 0.10), Color(0.18, 0.04, 0.02), false, 2.2, 1.25, false, 1.22)
	var bcard := _make_vfx_mesh(_get_unit_plane(), bmat)
	bcard.position = Vector3(0.0, 0.04, 0.0)
	bcard.scale = Vector3(2.35, 1.0, 2.35)
	root.add_child(bcard)

	var smat := _make_tex_card_mat(TEX_TWIRL_GALE, Color(1.0, 0.56, 0.16), Color(0.45, 0.12, 0.04), false, 6.5, 1.25, false, 1.20)
	var swirls: Array[MeshInstance3D] = []
	for j in 2:
		var sw := _make_vfx_mesh(_get_unit_plane(), smat)
		sw.position = Vector3(0.0, 0.16 + float(j) * 0.34, 0.0)
		sw.scale = Vector3(1.85 + float(j) * 0.35, 1.0, 1.85 + float(j) * 0.35)
		root.add_child(sw)
		swirls.append(sw)

	return {
		"root": root,
		"rmat_a": rmat_a,
		"rmat_b": rmat_b,
		"fmat_a": fmat_a,
		"fmat_b": fmat_b,
		"fcard_a": fcard_a,
		"fcard_b": fcard_b,
		"bmat": bmat,
		"bcard": bcard,
		"smat": smat,
		"swirls": swirls,
		"ribbons": ribbons,
	}

static func spawn_flame_pillar(parent: Node, base_pos: Vector3, height: float = 5.5, radius: float = 1.6, color: Color = Color(1.0, 0.36, 0.08), duration: float = 0.45) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_BLURRY_FLAME_PILLAR", VfxQualityFlags.ENABLE_BLURRY_FLAME_PILLAR):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_flame_pillar, "root", Callable(VfxHelper, "_create_flame_pillar_entry"))
	var root: Node3D = entry["root"]
	var rmat_a: ShaderMaterial = entry["rmat_a"]
	var rmat_b: ShaderMaterial = entry["rmat_b"]
	var fmat_a: ShaderMaterial = entry["fmat_a"]
	var fmat_b: ShaderMaterial = entry["fmat_b"]
	var fcard_a: MeshInstance3D = entry["fcard_a"]
	var fcard_b: MeshInstance3D = entry["fcard_b"]
	var bmat: ShaderMaterial = entry["bmat"]
	var smat: ShaderMaterial = entry["smat"]
	var swirls: Array = entry["swirls"]

	var is_wind := (color.g > color.r + 0.14 and color.g > 0.50)
	var dark_core := color.darkened(0.68)
	var hot_hi := color.lightened(0.38)
	var pat_mode := 3.0 if is_wind else 1.0

	rmat_a.set_shader_parameter("primary_color", color)
	rmat_a.set_shader_parameter("secondary_color", dark_core)
	rmat_a.set_shader_parameter("pattern_mode", pat_mode)
	rmat_a.set_shader_parameter("dissolve", 0.0)
	_bind_tex_path(rmat_a, TEX_WIND_BLADES if is_wind else TEX_FLAME_WISPS)

	rmat_b.set_shader_parameter("primary_color", hot_hi)
	rmat_b.set_shader_parameter("secondary_color", color.darkened(0.52))
	rmat_b.set_shader_parameter("pattern_mode", pat_mode)
	rmat_b.set_shader_parameter("dissolve", 0.0)
	_bind_tex_path(rmat_b, TEX_WIND_BLADES if is_wind else TEX_FLAME_RIBBON)

	_bind_tex_path(fmat_a, TEX_TWIRL_GALE if is_wind else TEX_FIRE_BURST)
	fmat_a.set_shader_parameter("primary_color", color)
	fmat_a.set_shader_parameter("secondary_color", dark_core)
	fmat_a.set_shader_parameter("progress", 0.0)
	fmat_a.set_shader_parameter("spin_speed", 7.5 if is_wind else 0.0)

	_bind_tex_path(fmat_b, TEX_SLASH_ARC if is_wind else TEX_FLAME_TONGUE)
	fmat_b.set_shader_parameter("primary_color", hot_hi)
	fmat_b.set_shader_parameter("secondary_color", color.darkened(0.32))
	fmat_b.set_shader_parameter("progress", 0.0)
	fmat_b.set_shader_parameter("spin_speed", -9.0 if is_wind else 0.0)

	_bind_tex_path(bmat, TEX_TWIRL_VORTEX if is_wind else TEX_SCORCH_RING)
	bmat.set_shader_parameter("primary_color", color)
	bmat.set_shader_parameter("secondary_color", dark_core)
	bmat.set_shader_parameter("progress", 0.0)

	_bind_tex_path(smat, TEX_TWIRL_VORTEX if is_wind else TEX_TWIRL_GALE)
	smat.set_shader_parameter("primary_color", hot_hi)
	smat.set_shader_parameter("secondary_color", color.darkened(0.38))
	smat.set_shader_parameter("progress", 0.0)

	parent.add_child(root)
	root.global_position = base_pos
	root.rotation = Vector3.ZERO

	var outer_r := maxf(0.55, radius / 1.24)
	var pillar_h := maxf(2.2, height)
	fcard_a.scale = Vector3(1.85, 0.88, 1.85)
	fcard_b.scale = Vector3(1.45, 0.98, 1.45)
	for j in swirls.size():
		var sw: MeshInstance3D = swirls[j]
		sw.position = Vector3(0.0, 0.14 + float(j) * 0.30, 0.0)
		sw.scale = Vector3(1.65 + float(j) * 0.25, 1.0, 1.65 + float(j) * 0.25)

	spawn_shockwave_ring_exact(parent, base_pos + Vector3(0.0, 0.14, 0.0), color, radius, duration * 0.85)

	root.scale = Vector3(outer_r * 0.42, pillar_h * 0.15, outer_r * 0.42)
	var dur := maxf(0.18, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(outer_r, pillar_h, outer_r), dur * 0.32).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "rotation_degrees:y", 520.0 if is_wind else 360.0, dur)
	for j in swirls.size():
		var sw: MeshInstance3D = swirls[j]
		tw.tween_property(sw, "position:y", 0.38 + float(j) * 0.38, dur)
		tw.tween_property(sw, "scale", Vector3(2.25 + float(j) * 0.40, 1.0, 2.25 + float(j) * 0.40), dur)
	tw.tween_method(func(v: float) -> void:
		rmat_a.set_shader_parameter("dissolve", clampf((v - 0.30) / 0.70, 0.0, 1.0))
		rmat_b.set_shader_parameter("dissolve", clampf((v - 0.30) / 0.70, 0.0, 1.0))
		fmat_a.set_shader_parameter("progress", v)
		fmat_b.set_shader_parameter("progress", clampf(v * 1.12, 0.0, 1.0))
		bmat.set_shader_parameter("progress", v)
		smat.set_shader_parameter("progress", v)
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_flame_pillar, entry, 10))

static func _create_energy_dome_entry() -> Dictionary:
	var root := Node3D.new()
	var dmat := _make_element_mat(Color.WHITE, Color.BLACK, 1.20, 0.015, 2.8, 0.44, TEX_GRAVITY_SINGULARITY)
	dmat.set_shader_parameter("fresnel_power", 2.4)
	var outer := _make_vfx_mesh(_get_unit_sphere(), dmat)
	root.add_child(outer)
	var rmat1 := _make_tex_card_mat(TEX_MAGIC_CROSS, Color.WHITE, Color.BLACK, false, 4.5, 1.26, false, 1.24)
	var ring1 := _make_vfx_mesh(_get_unit_plane(), rmat1)
	ring1.scale = Vector3(2.25, 1.0, 2.25)
	root.add_child(ring1)
	var rmat2 := _make_tex_card_mat(TEX_MAGIC_CIRCLE, Color.WHITE, Color.BLACK, false, -3.5, 1.28, false, 1.22)
	var ring2 := _make_vfx_mesh(_get_unit_plane(), rmat2)
	ring2.rotation_degrees = Vector3(68.0, 0.0, 38.0)
	ring2.scale = Vector3(2.15, 1.0, 2.15)
	root.add_child(ring2)
	return { "root": root, "dmat": dmat, "rmat1": rmat1, "rmat2": rmat2 }

static func spawn_energy_dome(parent: Node, center_pos: Vector3, max_radius: float = 3.8, color: Color = Color(0.40, 0.90, 1.0), duration: float = 0.55) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_NOISY_ENERGY_DOME", VfxQualityFlags.ENABLE_NOISY_ENERGY_DOME):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_energy_dome, "root", Callable(VfxHelper, "_create_energy_dome_entry"))
	var root: Node3D = entry["root"]
	var dmat: ShaderMaterial = entry["dmat"]
	var rmat1: ShaderMaterial = entry["rmat1"]
	var rmat2: ShaderMaterial = entry["rmat2"]

	var is_ice := (color.b > color.r + 0.15 and color.g > 0.65)
	_bind_tex_path(dmat, TEX_ICE_FACETS if is_ice else TEX_GRAVITY_SINGULARITY)
	dmat.set_shader_parameter("primary_color", color)
	dmat.set_shader_parameter("secondary_color", color.darkened(0.62))
	dmat.set_shader_parameter("pattern_mode", 4.0 if is_ice else 2.0)
	dmat.set_shader_parameter("dissolve", 0.0)

	_bind_tex_path(rmat1, TEX_SHOCK_STAR if is_ice else TEX_MAGIC_CROSS)
	rmat1.set_shader_parameter("primary_color", color.lightened(0.32))
	rmat1.set_shader_parameter("secondary_color", color.darkened(0.35))
	rmat1.set_shader_parameter("progress", 0.0)

	rmat2.set_shader_parameter("primary_color", color.lightened(0.18))
	rmat2.set_shader_parameter("secondary_color", color.darkened(0.45))
	rmat2.set_shader_parameter("progress", 0.0)

	parent.add_child(root)
	root.global_position = center_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE * 0.25
	var dur := maxf(0.18, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * max_radius, dur * 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "rotation_degrees:y", 420.0, dur)
	tw.tween_method(func(v: float) -> void:
		dmat.set_shader_parameter("dissolve", clampf((v - 0.40) / 0.60, 0.0, 1.0))
		rmat1.set_shader_parameter("progress", v)
		rmat2.set_shader_parameter("progress", v)
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_energy_dome, entry, 6))

# --- One Piece 3 Admirals (Akainu Magma / Aokiji Ice / Kizaru Light) Custom Shader VFX! ---

static func _create_magma_fist_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_element_mat(Color(0.92, 0.30, 0.06), Color(0.08, 0.02, 0.02), 1.24, 0.09, 4.8, 0.88, TEX_FLAME_WISPS)
	mat.set_shader_parameter("pattern_mode", 1.0)
	var fist_piv := Node3D.new()
	root.add_child(fist_piv)
	var palm := _make_vfx_mesh(_get_cached_box(Vector3(1.45, 1.32, 1.40)), mat)
	fist_piv.add_child(palm)
	for k in 4:
		var kx := lerpf(-0.52, 0.52, float(k) / 3.0)
		var kn := _make_vfx_mesh(_get_cached_sphere(0.30, 0.68, 10, 6), mat)
		kn.position = Vector3(kx, 0.16, -0.68)
		fist_piv.add_child(kn)
	var thumb := _make_vfx_mesh(_get_cached_sphere(0.28, 0.62, 10, 6), mat)
	thumb.position = Vector3(-0.72, -0.12, -0.26)
	fist_piv.add_child(thumb)

	var jet_mat := _make_tex_card_mat(TEX_MUZZLE_LANCE, Color(1.0, 0.44, 0.08), Color(0.24, 0.04, 0.02), false, 0.0, 1.28, false, 1.24)
	var jet_card := _make_vfx_mesh(_get_crossed_card_mesh(), jet_mat)
	jet_card.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	jet_card.position = Vector3(0.0, 0.0, 0.55)
	jet_card.scale = Vector3(2.2, 2.8, 2.2)
	fist_piv.add_child(jet_card)

	var trail_piv := Node3D.new()
	var trail := _make_vfx_mesh(_get_unit_shock_cone(), mat)
	trail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	trail.position = Vector3(0.0, 0.0, -0.5)
	trail_piv.add_child(trail)
	root.add_child(trail_piv)
	return { "root": root, "mat": mat, "jet_mat": jet_mat, "fist_piv": fist_piv, "trail_piv": trail_piv, "trail": trail }

static func spawn_magma_fist(parent: Node, origin: Vector3, dir: Vector3, length: float = 7.5, radius: float = 0.72, duration: float = 0.44) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_BLOCKY_MAGMA_FIST", VfxQualityFlags.ENABLE_BLOCKY_MAGMA_FIST):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var flat_d := Vector3(dir.x, 0.0, dir.z).normalized()
	if flat_d.length_squared() < 0.001:
		flat_d = Vector3.FORWARD
	var entry: Dictionary = _pop_pool_entry(_pool_magma_fist, "root", Callable(VfxHelper, "_create_magma_fist_entry"))
	var root: Node3D = entry["root"]
	var mat: ShaderMaterial = entry["mat"]
	var jet_mat: ShaderMaterial = entry["jet_mat"]
	var fist_piv: Node3D = entry["fist_piv"]
	var trail_piv: Node3D = entry["trail_piv"]
	var trail: MeshInstance3D = entry["trail"]

	mat.set_shader_parameter("dissolve", 0.0)
	jet_mat.set_shader_parameter("progress", 0.0)
	parent.add_child(root)
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	root.global_position = origin
	root.look_at(origin + flat_d, Vector3.UP)
	fist_piv.position = Vector3(0.0, 0.0, -0.8)
	fist_piv.scale = Vector3.ONE * radius
	trail_piv.scale = Vector3.ONE
	trail.scale = Vector3(radius * 0.78, 1.0, radius * 0.78)

	spawn_gpu_particles(parent, origin + flat_d * 2.0, Color(0.96, 0.30, 0.04), 8, 8.0, 0.38, 0.09)
	var dur := maxf(0.18, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(fist_piv, "position:z", -length, dur * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(trail_piv, "scale:z", length, dur * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("dissolve", clampf((v - 0.50) / 0.50, 0.0, 1.0))
		jet_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_magma_fist, entry, 6))

static func _create_magma_meteor_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_element_mat(Color(0.92, 0.28, 0.06), Color(0.08, 0.02, 0.02), 1.24, 0.12, 5.5, 0.90, TEX_FLAME_WISPS)
	mat.set_shader_parameter("pattern_mode", 1.0)
	var core := _make_vfx_mesh(_get_ice_crystal_shard_mesh(1), mat)
	core.scale = Vector3(1.6, -1.8, 1.6)
	root.add_child(core)
	var sheath_mat := _make_tex_card_mat(TEX_MUZZLE_PLUME, Color(1.0, 0.45, 0.08), Color(0.32, 0.05, 0.02), false, 0.0, 1.26, false, 1.24)
	var sheath := _make_vfx_mesh(_get_crossed_card_mesh(), sheath_mat)
	sheath.position = Vector3(0.0, 1.15, 0.0)
	sheath.scale = Vector3(2.4, 3.2, 2.4)
	root.add_child(sheath)
	return { "root": root, "mat": mat, "sheath_mat": sheath_mat }

static func spawn_magma_meteor(parent: Node, target_pos: Vector3) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_PRIMITIVE_MAGMA_METEOR", VfxQualityFlags.ENABLE_PRIMITIVE_MAGMA_METEOR):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_magma_meteor, "root", Callable(VfxHelper, "_create_magma_meteor_entry"))
	var root: Node3D = entry["root"]
	var mat: ShaderMaterial = entry["mat"]
	var sheath_mat: ShaderMaterial = entry["sheath_mat"]
	mat.set_shader_parameter("dissolve", 0.0)
	sheath_mat.set_shader_parameter("progress", 0.0)
	parent.add_child(root)
	var start_p := target_pos + Vector3(randf_range(-1.8, 1.8), 11.5, randf_range(-1.8, 1.8))
	root.global_position = start_p
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_property(root, "global_position", target_pos + Vector3(0.0, 0.4, 0.0), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(parent):
			spawn_burst(parent, target_pos + Vector3(0.0, 0.5, 0.0), Color(1.0, 0.25, 0.04), 0.7, 4.2, 0.34)
			spawn_shockwave_ring(parent, target_pos + Vector3(0.0, 0.14, 0.0), Color(1.0, 0.35, 0.06), 0.4, 4.4, 0.28)
			spawn_floor_decal(parent, target_pos, 3.0, "magma", 2.4)
	)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("dissolve", v)
		sheath_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, 0.26)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_magma_meteor, entry, 6))

static func _create_ice_prison_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_element_mat(Color(0.40, 0.80, 0.94), Color(0.10, 0.32, 0.56), 1.20, 0.015, 1.2, 0.72, TEX_ICE_FACETS)
	mat.set_shader_parameter("pattern_mode", 4.0)
	var main_c := _make_vfx_mesh(_get_ice_crystal_shard_mesh(0), mat)
	main_c.scale = Vector3(1.55, 2.35, 1.55)
	root.add_child(main_c)
	var shards: Array[MeshInstance3D] = []
	for i in 5:
		var ang := float(i) * (TAU / 5.0) + 0.3
		var shard := _make_vfx_mesh(_get_ice_crystal_shard_mesh(i % 3), mat)
		shard.position = Vector3(cos(ang) * 0.56, 0.0, sin(ang) * 0.56)
		shard.rotation_degrees = Vector3(sin(ang) * 28.0, rad_to_deg(ang), -cos(ang) * 28.0)
		shard.scale = Vector3(0.95, 1.45, 0.95)
		root.add_child(shard)
		shards.append(shard)
	var glint_mat := _make_tex_card_mat(TEX_STAR_FLARE, Color(0.86, 0.97, 1.0), Color(0.32, 0.78, 0.96), true, 1.6, 1.25, false, 1.24)
	var glint := _make_vfx_mesh(_get_unit_quad(), glint_mat)
	glint.position = Vector3(0.0, 1.85, 0.0)
	glint.scale = Vector3.ONE * 1.15
	root.add_child(glint)
	return { "root": root, "mat": mat, "shards": shards, "glint_mat": glint_mat, "glint": glint }

static func spawn_ice_prison(parent: Node, target_pos: Vector3, duration: float = 1.8) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_ICE_CRYSTALS", VfxQualityFlags.ENABLE_ANIME_ICE_CRYSTALS):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_ice_prison, "root", Callable(VfxHelper, "_create_ice_prison_entry"))
	var root: Node3D = entry["root"]
	var mat: ShaderMaterial = entry["mat"]
	var shards: Array = entry["shards"]
	var glint_mat: ShaderMaterial = entry["glint_mat"]
	var glint: MeshInstance3D = entry["glint"]
	glint.visible = VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)

	mat.set_shader_parameter("dissolve", 0.0)
	glint_mat.set_shader_parameter("progress", 0.0)
	for sh in shards:
		(sh as MeshInstance3D).scale = Vector3(0.95, randf_range(1.25, 1.75), 0.95)
	parent.add_child(root)
	root.global_position = target_pos
	root.rotation = Vector3.ZERO

	spawn_gpu_particles(parent, target_pos + Vector3(0.0, 1.0, 0.0), Color(0.65, 0.96, 1.0), 16, 6.5, 0.5, 0.11)
	root.scale = Vector3(0.2, 0.1, 0.2)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_property(root, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.2, duration - 0.36))
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("dissolve", v)
		glint_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, 0.22)
	tw.tween_callback(func() -> void:
		if is_instance_valid(parent):
			spawn_gpu_particles(parent, target_pos + Vector3(0.0, 1.0, 0.0), Color(0.75, 0.98, 1.0), 14, 8.0, 0.35, 0.10)
		_recycle_entry(root, _pool_ice_prison, entry, 6)
	)

static func _create_ice_spikes_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_element_mat(Color(0.38, 0.78, 0.94), Color(0.10, 0.28, 0.54), 1.22, 0.012, 1.6, 0.80, TEX_ICE_FACETS)
	mat.set_shader_parameter("pattern_mode", 4.0)
	mat.set_shader_parameter("fresnel_power", 1.8)

	var spikes: Array[MeshInstance3D] = []
	for i in 14:
		var sp := _make_vfx_mesh(_get_ice_crystal_shard_mesh(i % 3), mat)
		root.add_child(sp)
		spikes.append(sp)

	var card_mat := _make_tex_card_mat(TEX_ICE_CLUSTER, Color(0.28, 0.72, 0.96), Color(0.08, 0.30, 0.70), false, 0.0, 1.12, false, 1.20)
	var card := _make_vfx_mesh(_get_crossed_card_mesh(), card_mat)
	root.add_child(card)

	var glint_mat := _make_tex_card_mat(TEX_STAR_FLARE, Color(0.90, 0.98, 1.0), Color(0.36, 0.80, 0.98), true, 1.8, 1.28, false, 1.24)
	var glints: Array[MeshInstance3D] = []
	for j in 3:
		var gl := _make_vfx_mesh(_get_unit_quad(), glint_mat)
		root.add_child(gl)
		glints.append(gl)

	var mist_mat := _make_cel_smoke_mat(Color(0.78, 0.92, 0.98), Color(0.32, 0.52, 0.74), Color(0.92, 0.98, 1.0), 0.04)
	var mists: Array[MeshInstance3D] = []
	for m in 2:
		var pm := _make_vfx_mesh(_get_unit_sphere(), mist_mat)
		root.add_child(pm)
		mists.append(pm)

	return {
		"root": root,
		"mat": mat,
		"spikes": spikes,
		"card": card,
		"card_mat": card_mat,
		"glints": glints,
		"glint_mat": glint_mat,
		"mists": mists,
		"mist_mat": mist_mat,
	}

static func spawn_ice_spikes(parent: Node, center: Vector3, count: int = 12, radius: float = 4.2, duration: float = 0.65) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_ICE_CRYSTALS", VfxQualityFlags.ENABLE_ANIME_ICE_CRYSTALS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_ice_spikes, "root", Callable(VfxHelper, "_create_ice_spikes_entry"))
	var root: Node3D = entry["root"]
	var mat: ShaderMaterial = entry["mat"]
	var spikes: Array = entry["spikes"]
	var card: MeshInstance3D = entry["card"]
	var card_mat: ShaderMaterial = entry["card_mat"]
	var glints: Array = entry["glints"]
	var glint_mat: ShaderMaterial = entry["glint_mat"]
	var mists: Array = entry["mists"]
	var mist_mat: ShaderMaterial = entry["mist_mat"]

	mat.set_shader_parameter("dissolve", 0.0)
	card_mat.set_shader_parameter("progress", 0.0)
	glint_mat.set_shader_parameter("progress", 0.0)
	mist_mat.set_shader_parameter("dissolve", 0.15)

	parent.add_child(root)
	root.global_position = center
	root.rotation = Vector3.ZERO

	var sp_cnt := clampi(count, 1, 14)
	for i in 14:
		var sp: MeshInstance3D = spikes[i]
		if i >= sp_cnt:
			sp.visible = false
			continue
		sp.visible = true
		if i < 2:
			# Tall jagged centerpiece crystal spires
			var h_c := randf_range(2.6, 3.6)
			var w_c := randf_range(0.95, 1.30)
			sp.position = Vector3(randf_range(-0.35, 0.35), 0.0, randf_range(-0.35, 0.35))
			sp.rotation_degrees = Vector3(randf_range(-14.0, 14.0), float(i) * 65.0, randf_range(-14.0, 14.0))
			sp.scale = Vector3(w_c, h_c, w_c)
		else:
			var ang := (TAU / float(maxi(1, sp_cnt - 2))) * float(i - 2) + randf_range(-0.18, 0.18)
			var r := randf_range(radius * 0.28, maxf(0.85, radius - 0.36))
			var w := randf_range(0.75, 1.18)
			var h := randf_range(1.75, 3.20)
			var tilt := randf_range(16.0, 42.0)
			sp.position = Vector3(cos(ang) * r, -0.06, sin(ang) * r)
			sp.rotation_degrees = Vector3(sin(ang) * tilt, rad_to_deg(ang) + randf_range(-20, 20), -cos(ang) * tilt)
			sp.scale = Vector3(w, h, w)

	var show_clutter := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	card.visible = show_clutter
	card.position = Vector3(0.0, 0.95, 0.0)
	card.scale = Vector3(radius * 0.84, 1.78, radius * 0.84)

	for j in glints.size():
		var gl: MeshInstance3D = glints[j]
		gl.visible = show_clutter
		var ga := float(j) * (TAU / 3.0) + randf_range(-0.3, 0.3)
		gl.position = Vector3(cos(ga) * radius * 0.48, randf_range(1.4, 2.8), sin(ga) * radius * 0.48)
		gl.scale = Vector3.ONE * randf_range(0.85, 1.35)

	for m in mists.size():
		var pm: MeshInstance3D = mists[m]
		pm.visible = show_clutter
		var side := -1.0 if m == 0 else 1.0
		pm.position = Vector3(side * radius * 0.42, 0.25, randf_range(-0.4, 0.4))
		pm.scale = Vector3(radius * 0.42, 0.32, radius * 0.42)

	spawn_shockwave_ring_exact(parent, center + Vector3(0.0, 0.14, 0.0), Color(0.32, 0.84, 1.0), radius, 0.32)
	spawn_floor_decal(parent, center, radius, "ice", 2.4)
	spawn_gpu_particles(parent, center + Vector3(0.0, 0.6, 0.0), Color(0.42, 0.90, 1.0), 8, 7.5, 0.40, 0.08)

	var dur := maxf(0.24, duration)
	root.scale = Vector3(0.35, 0.05, 0.35)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE, minf(0.15, dur * 0.26)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		card_mat.set_shader_parameter("progress", v)
		glint_mat.set_shader_parameter("progress", v)
		mist_mat.set_shader_parameter("dissolve", lerpf(0.15, 1.0, v))
		mat.set_shader_parameter("dissolve", clampf((v - 0.56) / 0.44, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_ice_spikes, entry, 10))

static func _create_light_beam_entry() -> Dictionary:
	var root := Node3D.new()
	var mat := _make_element_mat(Color(0.95, 0.84, 0.30), Color(0.48, 0.24, 0.72), 1.24, 0.015, 8.5, 0.80, TEX_BEAM_PLASMA)
	mat.set_shader_parameter("pattern_mode", 4.0)
	var core_mat := _make_mix_glow_mat(Color(0.98, 0.96, 0.82), 0.90, 1.26)
	var outer := _make_vfx_mesh(_get_cached_cyl(1.05, 1.05, 1.0, 12, false, false), mat)
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(outer)
	var core := _make_vfx_mesh(_get_cached_cyl(0.38, 0.38, 1.0, 10), core_mat)
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(core)
	var star_mat := _make_tex_card_mat(TEX_STAR_FLARE, Color(1.0, 0.94, 0.48), Color(0.82, 0.46, 0.94), true, 4.0, 1.28, false, 1.24)
	var muz_glint := _make_vfx_mesh(_get_unit_quad(), star_mat)
	root.add_child(muz_glint)
	return { "root": root, "mat": mat, "core_mat": core_mat, "outer": outer, "core": core, "star_mat": star_mat, "muz_glint": muz_glint }

static func spawn_light_beam(parent: Node, start_pos: Vector3, end_pos: Vector3, radius: float = 0.24, duration: float = 0.28) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_CYLINDER_BEAMS", VfxQualityFlags.ENABLE_CYLINDER_BEAMS):
		return
	if parent == null or not is_instance_valid(parent):
		return
	var d := start_pos.distance_to(end_pos)
	if d < 0.05:
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_light_beam, "root", Callable(VfxHelper, "_create_light_beam_entry"))
	var root: Node3D = entry["root"]
	var mat: ShaderMaterial = entry["mat"]
	var core_mat: StandardMaterial3D = entry["core_mat"]
	var outer: MeshInstance3D = entry["outer"]
	var core: MeshInstance3D = entry["core"]
	var star_mat: ShaderMaterial = entry["star_mat"]
	var muz_glint: MeshInstance3D = entry["muz_glint"]

	mat.set_shader_parameter("dissolve", 0.0)
	core_mat.albedo_color = Color(0.98, 0.96, 0.82, 0.90)
	star_mat.set_shader_parameter("progress", 0.0)
	outer.scale = Vector3(radius, d, radius)
	core.scale = Vector3(radius, d, radius)
	muz_glint.position = Vector3(0.0, 0.0, d * 0.5)
	muz_glint.scale = Vector3.ONE * clampf(radius * 4.5, 0.65, 1.65)

	parent.add_child(root)
	root.scale = Vector3.ONE
	root.global_position = (start_pos + end_pos) * 0.5
	var up := Vector3.UP if absf((end_pos - start_pos).normalized().y) < 0.95 else Vector3.RIGHT
	root.look_at(end_pos, up)

	spawn_burst(parent, end_pos, Color(1.0, 0.90, 0.28), maxf(0.38, radius * 1.4), 2.8, duration * 0.85)
	var dur := maxf(0.12, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "scale:x", 0.05, dur)
	tw.tween_property(root, "scale:y", 0.05, dur)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, dur * 0.85)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("dissolve", v)
		star_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_light_beam, entry, 6))

# --- Track B Signature Anime & MOBA Shader VFX (100% WebGL2 gl_compatibility safe) ---

static func _create_haki_entry() -> Dictionary:
	var root := Node3D.new()
	var haki_a := _make_haki_mat(Color(0.02, 0.0, 0.03), Color(0.86, 0.22, 0.34), 1.32, 24.0)
	var haki_b := _make_haki_mat(Color(0.02, 0.0, 0.03), Color(0.72, 0.20, 0.78), 1.28, 24.0)
	var bolt_nodes: Array[MeshInstance3D] = []
	for i in 8:
		var bolt := _make_vfx_mesh(_get_haki_bolt_mesh(i), haki_a if (i % 2 == 0) else haki_b)
		root.add_child(bolt)
		bolt_nodes.append(bolt)

	# 3 radial crossed CC0 spark discharge cards for sharp electric crackle volume!
	var spark_card_mat := _make_haki_mat(Color(0.02, 0.0, 0.03), Color(0.88, 0.20, 0.36), 1.32, 24.0)
	spark_card_mat.set_shader_parameter("tex_only", 1.0)
	_bind_tex_path(spark_card_mat, TEX_SPARK_RADIAL)
	var spark_card := _make_vfx_mesh(_get_crossed_card_mesh(), spark_card_mat)
	root.add_child(spark_card)

	var smat := _make_starburst_mat(Color(0.88, 0.20, 0.36), 1.24, 0.0)
	smat.set_shader_parameter("alpha_boost", 1.28)
	_bind_tex_path(smat, TEX_SPARK_FORK)
	var core_star := _make_vfx_mesh(_get_unit_quad(), smat)
	root.add_child(core_star)

	return {
		"root": root,
		"haki_a": haki_a,
		"haki_b": haki_b,
		"bolts": bolt_nodes,
		"spark_card": spark_card,
		"spark_card_mat": spark_card_mat,
		"smat": smat,
		"core_star": core_star,
	}

static func spawn_haki_lightning(parent: Node, origin: Vector3, radius: float = 3.2, bolts: int = 6, duration: float = 0.34, tint_color: Color = Color(-1.0, 0.0, 0.0)) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_HAKI_AND_LIGHTNING", VfxQualityFlags.ENABLE_ANIME_HAKI_AND_LIGHTNING):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_haki.pop_back() if not _pool_haki.is_empty() else _create_haki_entry()
	var root: Node3D = entry["root"]
	var haki_a: ShaderMaterial = entry["haki_a"]
	var haki_b: ShaderMaterial = entry["haki_b"]
	var spark_card: MeshInstance3D = entry["spark_card"]
	var spark_card_mat: ShaderMaterial = entry["spark_card_mat"]
	var smat: ShaderMaterial = entry["smat"]
	var core_star: MeshInstance3D = entry["core_star"]
	var bolt_nodes: Array = entry["bolts"]

	var has_tint := tint_color.r >= 0.0
	var core_c := Color(0.02, 0.0, 0.03) if not has_tint else tint_color.lightened(0.65)
	var rim_a := Color(0.86, 0.22, 0.34) if not has_tint else tint_color
	var rim_b := Color(0.72, 0.20, 0.78) if not has_tint else tint_color.lightened(0.22)
	var ring_col := Color(1.0, 0.14, 0.34) if not has_tint else tint_color

	var bolt_count := clampi(bolts, 1, 8)
	haki_a.set_shader_parameter("core_color", core_c)
	haki_a.set_shader_parameter("rim_color", rim_a)
	haki_a.set_shader_parameter("progress", 0.0)
	haki_a.set_shader_parameter("seed", randf_range(0.0, 99.0))
	haki_b.set_shader_parameter("core_color", core_c)
	haki_b.set_shader_parameter("rim_color", rim_b)
	haki_b.set_shader_parameter("progress", 0.0)
	haki_b.set_shader_parameter("seed", randf_range(0.0, 99.0))
	spark_card_mat.set_shader_parameter("core_color", core_c)
	spark_card_mat.set_shader_parameter("rim_color", rim_a)
	spark_card_mat.set_shader_parameter("progress", 0.0)
	spark_card_mat.set_shader_parameter("seed", randf_range(0.0, 99.0))
	smat.set_shader_parameter("primary_color", rim_a)
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("spin_angle", randf_range(-PI, PI))

	parent.add_child(root)
	root.global_position = origin
	root.rotation = Vector3.ZERO

	for i in 8:
		var bolt: MeshInstance3D = bolt_nodes[i]
		if i >= bolt_count:
			bolt.visible = false
			continue
		bolt.visible = true
		var ang := (TAU * float(i) / float(bolt_count)) + randf_range(-0.32, 0.32)
		var reach := randf_range(radius * 0.72, radius * 0.94) / 1.08
		var peak_y := randf_range(0.55, maxf(1.15, radius * 0.56))
		bolt.rotation = Vector3(randf_range(-0.28, 0.28), -ang, randf_range(-0.22, 0.22))
		bolt.scale = Vector3(reach, peak_y, reach)

	var show_haki_clutter := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	spark_card.visible = show_haki_clutter
	spark_card.scale = Vector3(radius * 1.45, maxf(1.2, radius * 0.92), radius * 1.45)
	spark_card.rotation_degrees = Vector3(0.0, randf_range(-35.0, 35.0), 0.0)

	var star_sz := clampf(radius * 0.36, 0.65, 1.35)
	core_star.visible = show_haki_clutter
	core_star.scale = Vector3.ONE * star_sz

	spawn_shockwave_ring_exact(parent, origin + Vector3(0.0, 0.15, 0.0), ring_col, radius, duration * 0.85)

	root.scale = Vector3.ONE * 0.42
	var dur := maxf(0.14, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * 1.08, minf(0.08, dur * 0.24)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		haki_a.set_shader_parameter("progress", v)
		haki_b.set_shader_parameter("progress", v)
		spark_card_mat.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
		smat.set_shader_parameter("progress", clampf(v * 1.45, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_haki, entry, 14))

static func _create_telegraph_entry() -> Dictionary:
	var mat := _make_ground_decal_mat(0, Color.RED, Color(0.10, 0.03, 0.03), 1.24)
	mat.render_priority = 3
	var mi := _make_vfx_mesh(_get_unit_plane(), mat)
	return { "mi": mi, "mat": mat }

static func _create_decal_entry() -> Dictionary:
	var mat := _make_ground_decal_mat(1, Color(0.88, 0.30, 0.08), Color(0.06, 0.03, 0.03), 1.26)
	mat.render_priority = 2
	var mi := _make_vfx_mesh(_get_unit_plane(), mat)
	return { "mi": mi, "mat": mat }

static func spawn_ground_telegraph(parent: Node, world_pos: Vector3, radius: float = 3.5, color: Color = Color(0.90, 0.30, 0.20), duration: float = 0.25) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_PVE_TELEGRAPHS", VfxQualityFlags.ENABLE_PVE_TELEGRAPHS):
		return
	if parent == null:
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_telegraph.pop_back() if not _pool_telegraph.is_empty() else _create_telegraph_entry()
	var mesh_inst: MeshInstance3D = entry["mi"]
	var mat: ShaderMaterial = entry["mat"]
	var diam := maxf(0.5, radius * 2.0)

	mat.set_shader_parameter("decal_mode", 0)
	mat.set_shader_parameter("primary_color", color)
	mat.set_shader_parameter("secondary_color", Color(0.10, 0.03, 0.03))
	mat.set_shader_parameter("intensity", 1.24)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("fade", 1.0)

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(world_pos.x, maxf(world_pos.y, 0.0) + 0.075, world_pos.z)
	mesh_inst.scale = Vector3(0.92 * diam, 1.0, 0.92 * diam)

	var fill_dur := maxf(0.06, duration)
	var tw := mesh_inst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mesh_inst, "scale", Vector3(diam, 1.0, diam), minf(0.06, fill_dur * 0.35)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, fill_dur)
	tw.chain().tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.08)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mesh_inst, _pool_telegraph, entry, 14))

static func _make_pve_telegraph_mat(shape_mode: int, primary: Color, secondary: Color, intensity: float = 1.24) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PVE_TELEGRAPH_SHADER
	m.set_shader_parameter("shape_mode", shape_mode)
	m.set_shader_parameter("primary_color", primary)
	m.set_shader_parameter("secondary_color", secondary)
	m.set_shader_parameter("progress", 0.0)
	m.set_shader_parameter("counter_flash", 0.0)
	m.set_shader_parameter("fade", 1.0)
	m.set_shader_parameter("intensity", minf(intensity, 1.32))
	return m

static func _create_pve_telegraph_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "BossTelegraph"
	var mat := _make_pve_telegraph_mat(0, Color(0.90, 0.30, 0.20), Color(0.88, 0.70, 0.26), 1.24)
	mat.render_priority = 4
	var plane := _make_vfx_mesh(_get_unit_plane(), mat)
	root.add_child(plane)
	return { "root": root, "plane": plane, "mat": mat, "shape": "circle", "flash": 0.0 }

## Spawns or recycles a pooled multi-shape 3D Boss Telegraph (circle / ring / cone / line).
static func create_pve_telegraph_visual(parent: Node, tel: Dictionary) -> Dictionary:
	if parent == null or not is_instance_valid(parent):
		return {}
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_pve_telegraph.pop_back() if not _pool_pve_telegraph.is_empty() else _create_pve_telegraph_entry()
	var root: Node3D = entry["root"]
	var plane: MeshInstance3D = entry["plane"]
	var mat: ShaderMaterial = entry["mat"]

	var shape := str(tel.get("shape", "circle"))
	var origin: Vector3 = tel.get("origin", Vector3.ZERO)
	var col: Color = tel.get("color", Color(1.0, 0.25, 0.12))
	var dir: Vector3 = tel.get("dir", Vector3.LEFT)
	dir.y = 0.0
	if dir.length_squared() < 0.0001:
		dir = Vector3.LEFT
	else:
		dir = dir.normalized()

	var pat_name := str(tel.get("pattern", "")).to_upper()
	var tel_id := str(tel.get("id", "")).to_lower()
	var is_quake_fx := bool(tel.get("quake_fx", false)) or tel_id.begins_with("wb_") or pat_name.begins_with("QUAKE_") or pat_name.begins_with("NAGINATA_QUAKE") or pat_name.begins_with("TREMOR_") or pat_name.begins_with("SEAQUAKE_")
	var theme_mode := 0
	if is_quake_fx:
		theme_mode = 1
	elif pat_name == "BOLO_BREATH_VOLLEY" or tel_id.begins_with("kaido_bolo"):
		theme_mode = 2
	elif pat_name == "AMATERASU_TRIO" or tel_id.begins_with("itachi_amaterasu"):
		theme_mode = 3

	var shape_mode := 0
	if shape == "ring":
		shape_mode = 1
	elif shape == "cone":
		shape_mode = 2
	elif shape == "line":
		shape_mode = 3

	var safe_ratio := clampf(float(tel.get("safezone_ratio", 0.32)), 0.18, 0.55)
	var sec_col := Color(0.90, 0.72, 0.28)
	if theme_mode == 1:
		sec_col = Color(0.84, 0.96, 1.0)
	elif theme_mode == 2:
		sec_col = Color(1.0, 0.80, 0.24)
	elif theme_mode == 3:
		sec_col = Color(0.96, 0.18, 0.26)

	mat.set_shader_parameter("shape_mode", shape_mode)
	mat.set_shader_parameter("theme_mode", theme_mode)
	mat.set_shader_parameter("safezone_ratio", safe_ratio)
	mat.set_shader_parameter("primary_color", col)
	mat.set_shader_parameter("secondary_color", sec_col)
	mat.set_shader_parameter("progress", clampf(float(tel.get("progress", 0.0)), 0.0, 1.0))
	mat.set_shader_parameter("counter_flash", 0.0)
	mat.set_shader_parameter("fade", 1.0)
	mat.set_shader_parameter("intensity", 1.28)

	entry["parent"] = parent
	entry["shape"] = shape
	entry["theme_mode"] = theme_mode
	entry["safezone_ratio"] = safe_ratio
	entry["origin"] = origin
	entry["dir"] = dir
	entry["radius"] = maxf(1.0, float(tel.get("radius", 3.5)))
	entry["length"] = maxf(1.0, float(tel.get("length", 10.0)))
	entry["width"] = maxf(0.8, float(tel.get("width", 2.2)))
	entry["color"] = col
	entry["pattern"] = pat_name
	entry["progress"] = clampf(float(tel.get("progress", 0.0)), 0.0, 1.0)
	entry["flash"] = 0.0

	if root.get_parent() != parent:
		if root.get_parent() != null:
			root.get_parent().remove_child(root)
		parent.add_child(root)

	root.global_position = Vector3(origin.x, maxf(origin.y, 0.0) + 0.075, origin.z)
	root.scale = Vector3.ONE

	if shape == "line":
		var len_m := maxf(1.0, float(tel.get("length", 10.0)))
		var wid_m := maxf(0.8, float(tel.get("width", 2.2)))
		root.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
		plane.position = Vector3(0.0, 0.0, len_m * 0.5)
		plane.scale = Vector3(wid_m, 1.0, len_m)
	elif shape == "cone":
		var rad := maxf(1.0, float(tel.get("radius", 6.5)))
		root.rotation = Vector3(0.0, atan2(dir.x, dir.z), 0.0)
		plane.position = Vector3.ZERO
		plane.scale = Vector3(rad * 2.0, 1.0, rad * 2.0)
	else:
		var rad := maxf(1.0, float(tel.get("radius", 3.5)))
		root.rotation = Vector3.ZERO
		plane.position = Vector3.ZERO
		plane.scale = Vector3(rad * 2.0, 1.0, rad * 2.0)

	return entry

static func update_pve_telegraph_visual(entry: Dictionary, progress: float, counter_flash: float = -1.0) -> void:
	if entry.is_empty():
		return
	var mat: ShaderMaterial = entry.get("mat", null)
	if mat == null or not is_instance_valid(mat):
		return
	var prog := clampf(progress, 0.02, 1.0)
	entry["progress"] = prog
	mat.set_shader_parameter("progress", prog)
	if counter_flash >= 0.0:
		entry["flash"] = clampf(counter_flash, 0.0, 1.0)
	var base_pulse := 0.18 + 0.16 * sin(float(Time.get_ticks_msec()) * 0.015)
	var eff_flash := maxf(base_pulse, float(entry.get("flash", 0.0)))
	mat.set_shader_parameter("counter_flash", eff_flash)

static func recycle_pve_telegraph_visual(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var root: Node3D = entry.get("root", null)
	if root == null or not is_instance_valid(root):
		return
	var prog := float(entry.get("progress", 0.0))
	var theme_mode := int(entry.get("theme_mode", 0))
	var parent_n: Node = entry.get("parent", null) as Node
	if parent_n == null or not is_instance_valid(parent_n):
		parent_n = root.get_parent()
	entry["progress"] = 0.0
	if prog >= 0.90 and parent_n != null and is_instance_valid(parent_n) and parent_n.is_inside_tree():
		var origin: Vector3 = entry.get("origin", root.global_position)
		var dir: Vector3 = entry.get("dir", Vector3.LEFT)
		var shape: String = str(entry.get("shape", "circle"))
		var rad: float = float(entry.get("radius", 4.0))
		var safe_r: float = float(entry.get("safezone_ratio", 0.34))
		if theme_mode == 1:
			if shape == "line":
				var len_m := float(entry.get("length", 12.0))
				spawn_whitebeard_quake_crack(parent_n, origin + dir * (len_m * 0.32), dir, 4.2, false, safe_r)
				spawn_whitebeard_quake_crack(parent_n, origin + dir * (len_m * 0.72), dir, 4.8, false, safe_r)
			elif shape == "cone":
				spawn_whitebeard_quake_crack(parent_n, origin + dir * (rad * 0.42), dir, rad * 0.72, false, safe_r)
			elif shape == "ring":
				spawn_whitebeard_quake_crack(parent_n, origin, dir, rad, true, safe_r)
			else:
				spawn_whitebeard_quake_crack(parent_n, origin, dir, rad, false, safe_r)
		elif theme_mode == 2:
			# Kaido Bolo Breath 3-Chain: A-grade anime flame crescent detonation + scorched crater + cel dust!
			var bp := Vector3(origin.x, 0.12, origin.z)
			spawn_slash_arc_exact(parent_n, bp + Vector3(0.0, 0.75, 0.0), dir, Color(1.0, 0.44, 0.10), rad * 0.92, 0.28, 12.0, "flame")
			spawn_slash_arc_exact(parent_n, bp + Vector3(0.0, 1.35, 0.0), dir.rotated(Vector3.UP, 1.2), Color(1.0, 0.76, 0.20), rad * 0.74, 0.24, 78.0, "flame")
			spawn_hit_sparks(parent_n, bp + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.62, 0.16), 9, rad * 0.62, 0.26, Vector3.UP)
			spawn_floor_decal(parent_n, bp, rad * 0.96, "magma", 2.2, Color(1.0, 0.36, 0.08))
			spawn_dust(parent_n, bp + Vector3(0.0, 0.20, 0.0), 5)
		elif theme_mode == 3:
			# Itachi Amaterasu 3-Chain: A-grade pitch-obsidian flames + scarlet ink slash!
			var ap := Vector3(origin.x, 0.08, origin.z)
			spawn_amaterasu_flames(parent_n, ap, rad * 0.88, 1.15)
			spawn_slash_arc_exact(parent_n, ap + Vector3(0.0, 0.70, 0.0), dir, Color(0.92, 0.14, 0.22), rad * 0.84, 0.26, 22.0, "shadow_cyber")
			spawn_hit_sparks(parent_n, ap + Vector3(0.0, 0.90, 0.0), Color(0.96, 0.18, 0.24), 7, rad * 0.55, 0.24, Vector3.UP)
	_recycle_entry(root, _pool_pve_telegraph, entry, 12)


# ==============================================================================
# WHITEBEARD GURA-GURA A-GRADE ANIME AIR-CRACK VFX (INK-OUTLINED SHATTERED AIR)
# ==============================================================================

static func _add_crack_ribbon_seg(st: SurfaceTool, p0: Vector3, p1: Vector3, w0: float, w1: float, z_off: float = 0.0) -> void:
	var seg := Vector2(p1.x - p0.x, p1.y - p0.y)
	var slen := seg.length()
	if slen < 0.0005:
		return
	var perp := Vector3(-seg.y / slen, seg.x / slen, 0.0)
	var a0 := Vector3(p0.x, p0.y, z_off) - perp * w0
	var b0 := Vector3(p0.x, p0.y, z_off) + perp * w0
	var a1 := Vector3(p1.x, p1.y, z_off) - perp * w1
	var b1 := Vector3(p1.x, p1.y, z_off) + perp * w1
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a0)
	st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(b0)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b1)
	st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(a0)
	st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(b1)
	st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(a1)


static func _build_quake_air_crack_mesh(width_scale: float, z_off: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# 9 asymmetric jagged radial crack bolts + branching glass-fracture forks + angular web bridges
	var spoke_angles: Array[float] = [0.06, 0.72, 1.38, 2.02, 2.74, 3.42, 4.18, 4.92, 5.62]
	var spoke_lens: Array[float] = [1.00, 0.86, 0.96, 0.82, 1.04, 0.88, 0.98, 0.84, 0.92]
	var inner_ring: Array[Vector3] = []
	var mid_ring: Array[Vector3] = []

	for si: int in spoke_angles.size():
		var ang: float = spoke_angles[si]
		var slen: float = spoke_lens[si]
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var pa: float = -sa
		var pb: float = ca
		var k1: float = 0.055 if (si % 2 == 0) else -0.052
		var k2: float = -0.068 if (si % 2 == 0) else 0.064
		var p0 := Vector3(ca * 0.03, sa * 0.03, 0.0)
		var p1 := Vector3(ca * (slen * 0.34) + pa * k1, sa * (slen * 0.34) + pb * k1, 0.0)
		var p2 := Vector3(ca * (slen * 0.66) + pa * k2, sa * (slen * 0.66) + pb * k2, 0.0)
		var p3 := Vector3(ca * slen + pa * (k1 * 0.45), sa * slen + pb * (k1 * 0.45), 0.0)
		inner_ring.append(p1)
		mid_ring.append(p2)

		var w_base := 0.036 * width_scale
		_add_crack_ribbon_seg(st, p0, p1, w_base, w_base * 0.78, z_off)
		_add_crack_ribbon_seg(st, p1, p2, w_base * 0.78, w_base * 0.46, z_off)
		_add_crack_ribbon_seg(st, p2, p3, w_base * 0.46, 0.005 * width_scale, z_off)

		# Sharp branching glass-shatter fork off mid-point
		var fork_ang: float = ang + (0.58 if si % 2 == 0 else -0.54)
		var fp1 := p1 + Vector3(cos(fork_ang) * 0.24, sin(fork_ang) * 0.24, 0.0)
		var fp2 := fp1 + Vector3(cos(fork_ang + 0.18) * 0.18, sin(fork_ang + 0.18) * 0.18, 0.0)
		_add_crack_ribbon_seg(st, p1, fp1, w_base * 0.48, w_base * 0.26, z_off)
		_add_crack_ribbon_seg(st, fp1, fp2, w_base * 0.26, 0.004 * width_scale, z_off)

	# Polygonal shattered-air web cross-fractures connecting neighboring spokes
	var n_spokes := inner_ring.size()
	for si: int in n_spokes:
		var ni: int = (si + 1) % n_spokes
		_add_crack_ribbon_seg(st, inner_ring[si], inner_ring[ni], 0.017 * width_scale, 0.014 * width_scale, z_off)
		if si % 2 == 0:
			_add_crack_ribbon_seg(st, mid_ring[si], mid_ring[ni], 0.013 * width_scale, 0.010 * width_scale, z_off)

	st.generate_normals()
	return st.commit()


static func _get_quake_air_crack_core_mesh() -> ArrayMesh:
	if _quake_air_crack_core_cache == null:
		_quake_air_crack_core_cache = _build_quake_air_crack_mesh(1.0, 0.0)
	return _quake_air_crack_core_cache


static func _get_quake_air_crack_ink_mesh() -> ArrayMesh:
	if _quake_air_crack_ink_cache == null:
		_quake_air_crack_ink_cache = _build_quake_air_crack_mesh(2.15, -0.012)
	return _quake_air_crack_ink_cache


static func _create_quake_crack_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "WhitebeardQuakeAirCrack"

	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	core_mat.no_depth_test = false
	core_mat.render_priority = 7
	core_mat.albedo_color = Color(0.90, 0.97, 1.0, 0.98)

	var ink_mat := StandardMaterial3D.new()
	ink_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink_mat.no_depth_test = false
	ink_mat.render_priority = 6
	ink_mat.albedo_color = Color(0.03, 0.05, 0.14, 0.96)

	var core_m := _get_quake_air_crack_core_mesh()
	var ink_m := _get_quake_air_crack_ink_mesh()

	# Plane A: Upright/forward air shatter wall
	var plane_a := Node3D.new()
	plane_a.add_child(_make_vfx_mesh(ink_m, ink_mat))
	plane_a.add_child(_make_vfx_mesh(core_m, core_mat))
	root.add_child(plane_a)

	# Plane B: Crossed diagonal air shatter pane for rich 3D volume from quarter-view & side cams
	var plane_b := Node3D.new()
	plane_b.rotation_degrees = Vector3(24.0, 56.0, 18.0)
	plane_b.add_child(_make_vfx_mesh(ink_m, ink_mat))
	plane_b.add_child(_make_vfx_mesh(core_m, core_mat))
	root.add_child(plane_b)

	# Plane C: Ground-parallel fracture spiderweb (reads unmistakably from quarter-view overhead!)
	var plane_c := Node3D.new()
	plane_c.rotation_degrees = Vector3(90.0, 14.0, 0.0)
	plane_c.add_child(_make_vfx_mesh(ink_m, ink_mat))
	plane_c.add_child(_make_vfx_mesh(core_m, core_mat))
	root.add_child(plane_c)

	return {
		"root": root,
		"plane_a": plane_a,
		"plane_b": plane_b,
		"plane_c": plane_c,
		"core_mat": core_mat,
		"ink_mat": ink_mat,
	}


static func _spawn_quake_crack_web_instance(
	parent: Node,
	world_pos: Vector3,
	dir: Vector3,
	scale_r: float,
	duration: float,
	show_ground_web: bool = true
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_quake_crack, "root", Callable(VfxHelper, "_create_quake_crack_entry"))
	var root: Node3D = entry["root"]
	var plane_a: Node3D = entry["plane_a"]
	var plane_b: Node3D = entry["plane_b"]
	var plane_c: Node3D = entry["plane_c"]
	var core_mat: StandardMaterial3D = entry["core_mat"]
	var ink_mat: StandardMaterial3D = entry["ink_mat"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = world_pos
	var flat_d := Vector3(dir.x, 0.0, dir.z)
	if flat_d.length_squared() < 0.001:
		flat_d = Vector3.LEFT
	root.rotation = Vector3(0.0, atan2(flat_d.x, flat_d.z), 0.0)
	root.scale = Vector3.ONE * maxf(0.25, scale_r * 0.22)

	plane_a.rotation_degrees = Vector3(randf_range(-12.0, 12.0), randf_range(-14.0, 14.0), randf_range(-25.0, 25.0))
	plane_b.rotation_degrees = Vector3(26.0, 58.0, randf_range(-20.0, 20.0))
	plane_c.visible = show_ground_web
	plane_c.position = Vector3(0.0, maxf(-world_pos.y + 0.16, -scale_r * 0.55), 0.0)

	core_mat.albedo_color = Color(0.92, 0.98, 1.0, 1.0)
	ink_mat.albedo_color = Color(0.03, 0.05, 0.15, 0.96)

	var dur := maxf(0.24, duration)
	var snap_t := minf(0.075, dur * 0.22)
	var hold_t := dur * 0.48
	var fade_t := maxf(0.08, dur - snap_t - hold_t)

	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_property(root, "scale", Vector3.ONE * scale_r, snap_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "scale", Vector3.ONE * (scale_r * 1.08), hold_t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(core_mat, "albedo_color", Color(0.56, 0.90, 1.0, 0.96), hold_t)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, fade_t)
	tw.parallel().tween_property(ink_mat, "albedo_color:a", 0.0, fade_t)
	tw.parallel().tween_property(root, "scale", Vector3.ONE * (scale_r * 1.16), fade_t)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_quake_crack, entry, 14))


## Compact ink-outlined air-fracture windup snapping around Whitebeard's clenched fist or Murakumogiri tip.
static func spawn_whitebeard_quake_windup(
	parent: Node,
	world_pos: Vector3,
	dir: Vector3 = Vector3.LEFT,
	scale_r: float = 1.65,
	duration: float = 0.44
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_WHITEBEARD_QUAKE_CRACK", VfxQualityFlags.ENABLE_WHITEBEARD_QUAKE_CRACK):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_spawn_quake_crack_web_instance(parent, world_pos, dir, clampf(scale_r, 0.85, 2.8), duration, false)
	spawn_hit_sparks(parent, world_pos, Color(0.76, 0.94, 1.0), 5, scale_r * 0.72, 0.20, Vector3.UP)


## Full-scale A-grade Whitebeard Gura-Gura shattered-air detonation (ink radial cracks + ice_prism shock arcs + cel dust + impact frame).
static func spawn_whitebeard_quake_crack(
	parent: Node,
	world_pos: Vector3,
	dir: Vector3 = Vector3.LEFT,
	radius: float = 5.5,
	is_ring: bool = false,
	safezone_ratio: float = 0.34
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_WHITEBEARD_QUAKE_CRACK", VfxQualityFlags.ENABLE_WHITEBEARD_QUAKE_CRACK):
		return
	if parent == null or not is_instance_valid(parent):
		return
	var flat_d := Vector3(dir.x, 0.0, dir.z)
	flat_d = flat_d.normalized() if flat_d.length_squared() > 0.001 else Vector3.LEFT
	var eff_r := clampf(radius, 2.6, 14.0)
	var ice_cyan := Color(0.76, 0.94, 1.0)
	var sea_blue := Color(0.28, 0.74, 0.98)

	if is_ring:
		# SEAQUAKE_TSUNAMI_RING: Keep inner cyan safezone (< radius * safezone_ratio) crystal-clean!
		# Burst 6 dramatic air-fracture crack webs + tsunami crescent arcs along the OUTER hazard band!
		var ring_mid_r := eff_r * lerpf(safezone_ratio + 0.14, 0.86, 0.55)
		for i: int in 6:
			var ang: float = (float(i) / 6.0) * TAU + 0.25
			var radial := Vector3(cos(ang), 0.0, sin(ang))
			var pt := Vector3(world_pos.x, 0.0, world_pos.z) + radial * ring_mid_r
			_spawn_quake_crack_web_instance(parent, pt + Vector3(0.0, 2.2, 0.0), radial, clampf(eff_r * 0.28, 2.4, 3.8), 0.52, true)
			if i % 2 == 0:
				spawn_slash_arc_exact(parent, pt + Vector3(0.0, 1.1, 0.0), radial, sea_blue, eff_r * 0.36, 0.32, 10.0, "ice_prism")
				spawn_dust(parent, pt + Vector3(0.0, 0.22, 0.0), 4)
		spawn_hit_sparks(parent, Vector3(world_pos.x, 2.4, world_pos.z), ice_cyan, 10, eff_r * 0.45, 0.30, Vector3.UP)
		spawn_anime_impact_frame(parent, ice_cyan, 0.045)
	else:
		# Focused Gura-Gura air-shatter punch / slam / tremor
		var crack_center := Vector3(world_pos.x, maxf(world_pos.y, 1.85), world_pos.z)
		var crack_scale := clampf(eff_r * 0.58, 2.4, 4.6)
		_spawn_quake_crack_web_instance(parent, crack_center, flat_d, crack_scale, 0.50, true)
		spawn_slash_arc_exact(parent, Vector3(world_pos.x, 1.35, world_pos.z), flat_d, ice_cyan, eff_r * 0.88, 0.30, 8.0, "ice_prism")
		spawn_slash_arc_exact(parent, Vector3(world_pos.x, 1.65, world_pos.z), flat_d, sea_blue, eff_r * 0.72, 0.26, 78.0, "ice_prism")
		spawn_hit_sparks(parent, crack_center, ice_cyan, 10, eff_r * 0.56, 0.28, Vector3.UP)
		spawn_floor_decal(parent, Vector3(world_pos.x, 0.09, world_pos.z), eff_r * 0.92, "ice", 2.2, ice_cyan)
		spawn_dust(parent, Vector3(world_pos.x, 0.18, world_pos.z), 5)
		spawn_anime_impact_frame(parent, ice_cyan, 0.042)

static func _create_enrage_windup_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "BossEnrageTelegraph"

	var floor_mat := _make_pve_telegraph_mat(4, Color(0.88, 0.22, 0.22), Color(0.88, 0.70, 0.26), 1.30)
	floor_mat.render_priority = 5
	var floor_plane := _make_vfx_mesh(_get_unit_plane(), floor_mat)
	floor_plane.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(floor_plane)

	# Vertical ascending warning energy pillar (zero OmniLight3D!)
	var col_mat := _make_element_mat(Color(0.90, 0.28, 0.18), Color(0.24, 0.04, 0.05), 1.24, 0.04, 5.8, 0.50)
	col_mat.set_shader_parameter("ribbon_fade", 0.92)
	col_mat.set_shader_parameter("fresnel_power", 1.7)
	var pillar_cyl := _make_vfx_mesh(_get_unit_cyl_open(), col_mat)
	pillar_cyl.position = Vector3(0.0, 2.5, 0.0)
	root.add_child(pillar_cyl)

	var helix_mesh := _get_helix_ribbon_mesh()
	var hmat := _make_element_mat(Color(0.90, 0.70, 0.26), Color(0.86, 0.22, 0.22), 1.26, 0.03, 7.2, 0.72)
	hmat.set_shader_parameter("ribbon_fade", 1.0)
	hmat.set_shader_parameter("fresnel_power", 1.5)
	var spiral_piv := Node3D.new()
	root.add_child(spiral_piv)
	for i in 3:
		var hr := _make_vfx_mesh(helix_mesh, hmat)
		hr.rotation_degrees = Vector3(0.0, float(i) * 120.0, 0.0)
		spiral_piv.add_child(hr)

	var halo_mat := _make_mix_glow_mat(Color(1.0, 0.76, 0.18), 0.86, 1.85)
	var halo_ring := _make_vfx_mesh(_get_unit_torus_thin(), halo_mat)
	halo_ring.position = Vector3(0.0, 0.22, 0.0)
	root.add_child(halo_ring)

	return {
		"root": root,
		"floor_plane": floor_plane,
		"floor_mat": floor_mat,
		"pillar_cyl": pillar_cyl,
		"col_mat": col_mat,
		"spiral_piv": spiral_piv,
		"hmat": hmat,
		"halo_ring": halo_ring,
		"halo_mat": halo_mat,
		"radius": 5.4,
	}

## Spawns or recycles the Boss Phase 2 Enrage Windup 3D floor ring + ascending warning pillar.
static func spawn_boss_enrage_windup(parent: Node, origin: Vector3, radius: float = 5.4, accent_col: Color = Color(1.0, 0.20, 0.14)) -> Dictionary:
	if parent == null or not is_instance_valid(parent):
		return {}
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_enrage_windup.pop_back() if not _pool_enrage_windup.is_empty() else _create_enrage_windup_entry()
	var root: Node3D = entry["root"]
	var floor_plane: MeshInstance3D = entry["floor_plane"]
	var floor_mat: ShaderMaterial = entry["floor_mat"]
	var col_mat: ShaderMaterial = entry["col_mat"]
	var hmat: ShaderMaterial = entry["hmat"]
	var halo_mat: StandardMaterial3D = entry["halo_mat"]

	var rad := maxf(2.0, radius)
	entry["radius"] = rad
	var gold := Color(1.0, 0.80, 0.18)

	floor_mat.set_shader_parameter("shape_mode", 4)
	floor_mat.set_shader_parameter("primary_color", accent_col)
	floor_mat.set_shader_parameter("secondary_color", gold)
	floor_mat.set_shader_parameter("progress", 0.04)
	floor_mat.set_shader_parameter("counter_flash", 0.35)
	floor_mat.set_shader_parameter("fade", 1.0)
	floor_plane.scale = Vector3(rad * 2.0, 1.0, rad * 2.0)

	col_mat.set_shader_parameter("primary_color", accent_col)
	col_mat.set_shader_parameter("secondary_color", accent_col.darkened(0.65))
	col_mat.set_shader_parameter("dissolve", 0.0)
	hmat.set_shader_parameter("primary_color", gold)
	hmat.set_shader_parameter("secondary_color", accent_col)
	hmat.set_shader_parameter("dissolve", 0.0)
	halo_mat.albedo_color = Color(gold.r, gold.g, gold.b, 0.86)
	halo_mat.emission = gold
	var show_enrage_cyl := VfxQualityFlags.is_enabled("ENABLE_BOSS_ENRAGE_GLASS_CYLINDER", VfxQualityFlags.ENABLE_BOSS_ENRAGE_GLASS_CYLINDER)
	(entry["pillar_cyl"] as MeshInstance3D).visible = show_enrage_cyl
	(entry["spiral_piv"] as Node3D).visible = show_enrage_cyl
	(entry["halo_ring"] as MeshInstance3D).visible = show_enrage_cyl

	if root.get_parent() != parent:
		if root.get_parent() != null:
			root.get_parent().remove_child(root)
		parent.add_child(root)
	root.global_position = Vector3(origin.x, maxf(origin.y, 0.0), origin.z)
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	update_boss_enrage_windup(entry, origin, 0.04, 0.0)
	return entry

static func update_boss_enrage_windup(entry: Dictionary, origin: Vector3, ratio: float, dt: float) -> void:
	if entry.is_empty():
		return
	var root: Node3D = entry.get("root", null)
	if root == null or not is_instance_valid(root):
		return
	var r_clamped := clampf(ratio, 0.02, 1.0)
	root.global_position = Vector3(origin.x, maxf(origin.y, 0.0), origin.z)
	var rad := float(entry.get("radius", 5.4))

	var floor_mat: ShaderMaterial = entry["floor_mat"]
	floor_mat.set_shader_parameter("progress", r_clamped)
	floor_mat.set_shader_parameter("counter_flash", 0.25 + 0.55 * r_clamped)

	var pillar_cyl: MeshInstance3D = entry["pillar_cyl"]
	var p_h := lerpf(2.8, 7.6, r_clamped)
	var p_r := lerpf(1.35, 1.85, r_clamped) * (1.0 + 0.08 * sin(r_clamped * 24.0))
	pillar_cyl.scale = Vector3(p_r, p_h, p_r)
	pillar_cyl.position.y = p_h * 0.5

	var spiral_piv: Node3D = entry["spiral_piv"]
	spiral_piv.scale = Vector3(lerpf(1.1, 1.95, r_clamped), lerpf(2.4, 7.2, r_clamped), lerpf(1.1, 1.95, r_clamped))
	spiral_piv.rotation.y += dt * (4.2 + 5.5 * r_clamped)

	var halo_ring: MeshInstance3D = entry["halo_ring"]
	var ring_cyc := fmod(r_clamped * 3.0, 1.0)
	var hr_s := lerpf(rad * 0.92, rad * 0.26, ring_cyc)
	halo_ring.position.y = 0.16 + ring_cyc * 5.2
	halo_ring.scale = Vector3(hr_s, 0.45, hr_s)
	var halo_mat: StandardMaterial3D = entry["halo_mat"]
	halo_mat.albedo_color.a = (1.0 - ring_cyc * 0.72) * 0.88

static func recycle_boss_enrage_windup(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var root: Node3D = entry.get("root", null)
	if root == null or not is_instance_valid(root):
		return
	_recycle_entry(root, _pool_enrage_windup, entry, 6)

## Spawns golden counter-break explosion & callout when interrupting a boss telegraph.
static func spawn_counter_break_burst(parent: Node, pos: Vector3) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var gold := Color(1.0, 0.88, 0.20)
	spawn_burst(parent, pos + Vector3(0.0, 1.0, 0.0), gold, 0.45, 4.4, 0.32)
	spawn_hit_sparks(parent, pos + Vector3(0.0, 1.1, 0.0), gold, 18, 3.4, 0.26)
	spawn_slash_arc_exact(parent, pos + Vector3(0.0, 1.05, 0.0), Vector3.RIGHT, gold, 2.6, 0.24, 34.0, "lightning_haki")
	spawn_slash_arc_exact(parent, pos + Vector3(0.0, 1.05, 0.0), Vector3.LEFT, gold, 2.6, 0.24, -34.0, "lightning_haki")
	spawn_shockwave_ring(parent, pos + Vector3(0.0, 0.18, 0.0), gold, 0.45, 5.8, 0.34)
	spawn_floating_text(parent, pos + Vector3(0.0, 2.85, 0.0), "COUNTER BREAK!!", Color(1.0, 0.92, 0.24), 1.55)

static func spawn_floor_decal(parent: Node, world_pos: Vector3, radius: float = 3.5, kind: String = "magma", duration: float = 2.4, custom_color: Color = Color(-1.0, 0.0, 0.0)) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_GROUND_DECALS", VfxQualityFlags.ENABLE_ANIME_GROUND_DECALS):
		return
	if parent == null:
		return
	var k := kind.to_lower()
	var mode := 5
	var primary := Color(0.46, 0.54, 0.66)
	var secondary := Color(0.07, 0.07, 0.09)
	var intensity := 1.18
	var rand_rot := true

	if k == "magma" or k == "lava":
		mode = 1
		primary = Color(0.90, 0.32, 0.10)
		secondary = Color(0.08, 0.04, 0.04)
		intensity = 1.26
	elif k == "ice" or k == "frost":
		mode = 2
		primary = Color(0.36, 0.74, 0.88)
		secondary = Color(0.08, 0.28, 0.52)
		intensity = 1.20
	elif k == "amaterasu" or k == "black_flames" or k == "black_flame" or k == "shadow":
		mode = 3
		primary = Color(0.80, 0.16, 0.38)
		secondary = Color(0.02, 0.01, 0.03)
		intensity = 1.26
	elif k == "room":
		mode = 4
		primary = Color(0.28, 0.70, 0.84)
		secondary = Color(0.06, 0.18, 0.28)
		intensity = 1.22
		rand_rot = false
	elif k == "telegraph":
		mode = 0
		primary = Color(0.90, 0.28, 0.20)
		secondary = Color(0.10, 0.03, 0.03)
		intensity = 1.22
		rand_rot = false
	elif k == "light" or k == "prism":
		mode = 5
		primary = Color(0.82, 0.68, 0.92) if custom_color.r < 0.0 else custom_color
		secondary = Color(0.14, 0.09, 0.22)
		intensity = 1.20
	elif custom_color.r >= 0.0:
		mode = 5
		primary = custom_color
		secondary = custom_color.darkened(0.75)
		intensity = 1.18

	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_decal.pop_back() if not _pool_decal.is_empty() else {}
	var mesh_inst: MeshInstance3D
	var mat: ShaderMaterial
	if entry.is_empty():
		entry = _create_decal_entry()
	mesh_inst = entry["mi"]
	mat = entry["mat"]
	mat.set_shader_parameter("decal_mode", mode)
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("secondary_color", secondary)
	mat.set_shader_parameter("intensity", intensity)
	mat.set_shader_parameter("progress", 0.0)
	mat.set_shader_parameter("fade", 1.0)
	_bind_decal_tex_for_mode(mat, mode)
	mesh_inst.name = "FloorDecal"
	var diam := maxf(0.5, radius * 2.0)

	parent.add_child(mesh_inst)
	mesh_inst.global_position = Vector3(world_pos.x, maxf(world_pos.y, 0.0) + 0.065, world_pos.z)
	mesh_inst.rotation = Vector3(0.0, randf() * TAU if rand_rot else 0.0, 0.0)
	mesh_inst.scale = Vector3(0.62 * diam, 1.0, 0.62 * diam)

	var total_dur := maxf(0.25, duration)
	var hold_dur := total_dur * 0.45
	var erode_dur := total_dur * 0.55

	var tw := mesh_inst.create_tween()
	tw.tween_property(mesh_inst, "scale", Vector3(diam, 1.0, diam), minf(0.12, total_dur * 0.18)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_interval(hold_dur)
	tw.tween_method(func(v: float) -> void:
		mat.set_shader_parameter("progress", v)
		mat.set_shader_parameter("fade", 1.0 - smoothstep(0.70, 1.0, v))
	, 0.0, 1.0, erode_dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_entry").bind(mesh_inst, _pool_decal, entry, 14))

static func _create_double_orb_entry() -> Dictionary:
	var root := Node3D.new()
	var cmat := _make_mix_glow_mat(Color.WHITE, 0.86, 1.22)
	var core := _make_vfx_mesh(_get_unit_sphere(), cmat)
	core.scale = Vector3.ONE * 0.44
	root.add_child(core)

	var smat := _make_element_mat(Color.WHITE, Color.BLACK, 1.22, 0.04, 5.5, 0.56, TEX_RASENGAN_VORTEX)
	smat.set_shader_parameter("fresnel_power", 2.2)
	var shell := _make_vfx_mesh(_get_unit_sphere(), smat)
	shell.scale = Vector3.ONE * 0.88
	root.add_child(shell)

	var disk_mat := _make_tex_card_mat(TEX_GRAVITY_SINGULARITY, Color.WHITE, Color.BLACK, false, 7.5, 1.22, false, 1.22)
	var disk := _make_vfx_mesh(_get_unit_plane(), disk_mat)
	disk.scale = Vector3.ONE * 2.15
	root.add_child(disk)

	var card_mat := _make_tex_card_mat(TEX_RASENGAN_VORTEX, Color.WHITE, Color.BLACK, true, 9.5, 1.24, false, 1.24)
	var bill := _make_vfx_mesh(_get_unit_quad(), card_mat)
	bill.scale = Vector3.ONE * 1.95
	root.add_child(bill)

	var rmat := _make_mix_glow_mat(Color.WHITE, 0.78, 1.20)
	var ring1 := _make_vfx_mesh(_get_unit_torus_thin(), rmat)
	ring1.scale = Vector3(1.06, 0.65, 1.06)
	root.add_child(ring1)

	var ring2 := _make_vfx_mesh(_get_unit_torus_thin(), rmat)
	ring2.rotation_degrees = Vector3(68.0, 0.0, 42.0)
	ring2.scale = Vector3(1.02, 0.65, 1.02)
	root.add_child(ring2)

	var blade_piv := Node3D.new()
	root.add_child(blade_piv)
	var bl_mat := _make_slash_mat(1.20, 10.0, 3.0, 1.0)
	var blades: Array[MeshInstance3D] = []
	for i in 4:
		var b := _make_vfx_mesh(_get_slash_ribbon_mesh(), bl_mat)
		b.rotation_degrees = Vector3(0.0, float(i) * 90.0, 8.0)
		b.scale = Vector3(0.86, 1.0, 0.86)
		blade_piv.add_child(b)
		blades.append(b)

	return {
		"root": root,
		"core": core,
		"cmat": cmat,
		"shell": shell,
		"smat": smat,
		"disk": disk,
		"disk_mat": disk_mat,
		"bill": bill,
		"card_mat": card_mat,
		"ring1": ring1,
		"ring2": ring2,
		"rmat": rmat,
		"blade_piv": blade_piv,
		"bl_mat": bl_mat,
		"blades": blades,
	}

static func spawn_double_shell_orb(
	parent: Node,
	center_pos: Vector3,
	max_radius: float = 3.6,
	core_col: Color = Color(0.95, 0.99, 1.0),
	shell_col: Color = Color(0.28, 0.86, 1.0),
	duration: float = 0.55
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_BLURRY_ENERGY_ORBS", VfxQualityFlags.ENABLE_BLURRY_ENERGY_ORBS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var entry: Dictionary = _pop_pool_entry(_pool_double_orb, "root", Callable(VfxHelper, "_create_double_orb_entry"))
	var root: Node3D = entry["root"]
	var core: MeshInstance3D = entry["core"]
	var cmat: StandardMaterial3D = entry["cmat"]
	var shell: MeshInstance3D = entry["shell"]
	var smat: ShaderMaterial = entry["smat"]
	var disk: MeshInstance3D = entry["disk"]
	var disk_mat: ShaderMaterial = entry["disk_mat"]
	var bill: MeshInstance3D = entry["bill"]
	var card_mat: ShaderMaterial = entry["card_mat"]
	var ring1: MeshInstance3D = entry["ring1"]
	var ring2: MeshInstance3D = entry["ring2"]
	var rmat: StandardMaterial3D = entry["rmat"]
	var blade_piv: Node3D = entry["blade_piv"]
	var bl_mat: ShaderMaterial = entry["bl_mat"]

	var is_void := (core_col.r + core_col.g + core_col.b) < 0.72 or (shell_col.b > shell_col.g + 0.12 and shell_col.r > 0.28)
	var is_solar := (not is_void) and (shell_col.r > 0.75 and shell_col.g > 0.55)

	parent.add_child(root)
	root.global_position = center_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE * 0.22

	core.scale = Vector3.ONE * (0.44 if is_void else 0.40)
	if is_void:
		cmat.albedo_color = Color(0.012, 0.005, 0.024, 0.99)
		cmat.emission_enabled = false
	else:
		var c_tint := core_col.lerp(shell_col, 0.38)
		cmat.albedo_color = Color(c_tint.r, c_tint.g, c_tint.b, 0.82)
		cmat.emission_enabled = true
		cmat.emission = c_tint
		cmat.emission_energy_multiplier = 1.24

	smat.set_shader_parameter("primary_color", shell_col)
	smat.set_shader_parameter("secondary_color", Color(0.04, 0.01, 0.08) if is_void else shell_col.darkened(0.45))
	smat.set_shader_parameter("pattern_mode", 5.0 if is_void else (4.0 if is_solar else 3.0))
	smat.set_shader_parameter("base_alpha", 0.22 if is_void else 0.48)
	smat.set_shader_parameter("fresnel_power", 3.2 if is_void else 2.2)
	smat.set_shader_parameter("dark_core", 1.0 if is_void else 0.0)
	smat.set_shader_parameter("dissolve", 0.0)
	_bind_tex_path(smat, TEX_GRAVITY_SINGULARITY if is_void else (TEX_ICE_FACETS if is_solar else TEX_RASENGAN_VORTEX))
	shell.rotation = Vector3.ZERO

	disk.visible = true
	disk.rotation_degrees = Vector3(68.0, 0.0, 18.0) if is_void else Vector3.ZERO
	disk.scale = Vector3.ONE * (2.35 if is_void else 2.0)
	_bind_tex_path(disk_mat, TEX_GRAVITY_SINGULARITY if is_void else (TEX_MAGIC_CIRCLE if is_solar else TEX_TWIRL_VORTEX))
	disk_mat.set_shader_parameter("primary_color", shell_col if is_void else core_col)
	disk_mat.set_shader_parameter("secondary_color", Color(0.88, 0.18, 0.56) if is_void else shell_col)
	disk_mat.set_shader_parameter("dark_core", 0.0)
	disk_mat.set_shader_parameter("spin_speed", -9.0 if is_void else 7.5)
	disk_mat.set_shader_parameter("progress", 0.0)

	bill.visible = true
	bill.scale = Vector3.ONE * (2.25 if is_void else 1.95)
	_bind_tex_path(card_mat, TEX_GRAVITY_SINGULARITY if is_void else (TEX_MAGIC_CROSS if is_solar else TEX_RASENGAN_VORTEX))
	card_mat.set_shader_parameter("primary_color", Color(0.76, 0.34, 1.0) if is_void else core_col)
	card_mat.set_shader_parameter("secondary_color", Color(0.28, 0.05, 0.45) if is_void else shell_col)
	card_mat.set_shader_parameter("dark_core", 0.0)
	card_mat.set_shader_parameter("spin_speed", 7.5 if is_void else 11.5)
	card_mat.set_shader_parameter("progress", 0.0)

	var r_tint := core_col.lerp(shell_col, 0.65)
	rmat.albedo_color = Color(r_tint.r, r_tint.g, r_tint.b, 0.78)
	rmat.emission = r_tint
	ring1.rotation = Vector3.ZERO
	ring2.rotation_degrees = Vector3(68.0, 0.0, 42.0)

	blade_piv.visible = not is_void
	blade_piv.rotation = Vector3.ZERO
	bl_mat.set_shader_parameter("core_color", core_col.lerp(shell_col, 0.45))
	bl_mat.set_shader_parameter("edge_color", shell_col)
	bl_mat.set_shader_parameter("secondary_color", shell_col.darkened(0.35))
	bl_mat.set_shader_parameter("progress", 0.0)

	spawn_gpu_particles(parent, center_pos, shell_col, 8, 7.5, duration * 0.85, 0.08)

	var dur := maxf(0.15, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * max_radius, dur * 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(shell, "rotation_degrees:y", 620.0, dur)
	tw.tween_property(ring1, "rotation_degrees:y", -720.0, dur)
	tw.tween_property(ring2, "rotation_degrees:x", 600.0, dur)
	tw.tween_property(blade_piv, "rotation_degrees:y", -900.0, dur)
	tw.tween_method(func(v: float) -> void:
		smat.set_shader_parameter("dissolve", clampf((v - 0.45) / 0.55, 0.0, 1.0))
		disk_mat.set_shader_parameter("progress", v)
		card_mat.set_shader_parameter("progress", v)
		bl_mat.set_shader_parameter("progress", clampf((v - 0.35) / 0.65, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.tween_property(cmat, "albedo_color:a", 0.0, dur * 0.48).set_delay(dur * 0.45)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur * 0.45).set_delay(dur * 0.42)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_double_orb, entry, 8))

static func _create_final_spark_entry() -> Dictionary:
	var root := Node3D.new()
	var core_mat := _make_mix_glow_mat(Color.WHITE, 0.88, 1.26)
	var core := _make_vfx_mesh(_get_cached_cyl(0.28, 0.28, 1.0, 12), core_mat)
	core.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(core)

	var outer_mat := _make_element_mat(Color.WHITE, Color.BLACK, 1.24, 0.03, 8.5, 0.68, TEX_BEAM_PLASMA)
	outer_mat.set_shader_parameter("pattern_mode", 3.0)
	var outer := _make_vfx_mesh(_get_cached_cyl(0.86, 0.86, 1.0, 16, false, false), outer_mat)
	outer.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(outer)

	var ring_mat := _make_tex_card_mat(TEX_MAGIC_CIRCLE, Color.WHITE, Color.BLACK, false, 8.5, 1.24, false, 1.24)
	var ring_nodes: Array[MeshInstance3D] = []
	for i in 3:
		var ring := _make_vfx_mesh(_get_unit_plane(), ring_mat)
		ring.rotation_degrees = Vector3(90.0, 0.0, float(i) * 35.0)
		root.add_child(ring)
		ring_nodes.append(ring)

	var muz_mat := _make_tex_card_mat(TEX_MUZZLE_LANCE, Color.WHITE, Color.BLACK, false, 0.0, 1.24, false, 1.24)
	var muz_lance := _make_vfx_mesh(_get_crossed_card_mesh(), muz_mat)
	muz_lance.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(muz_lance)

	var mmat := _make_tex_card_mat(TEX_MAGIC_CROSS, Color.WHITE, Color.BLACK, true, 6.0, 1.24, false, 1.24)
	var muzzle := _make_vfx_mesh(_get_unit_quad(), mmat)
	root.add_child(muzzle)

	return {
		"root": root,
		"core": core,
		"core_mat": core_mat,
		"outer": outer,
		"outer_mat": outer_mat,
		"ring_nodes": ring_nodes,
		"ring_mat": ring_mat,
		"muz_lance": muz_lance,
		"muz_mat": muz_mat,
		"muzzle": muzzle,
		"mmat": mmat,
	}

static func spawn_final_spark_beam(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	length: float = 14.0,
	radius: float = 0.55,
	color: Color = Color(1.0, 0.92, 0.35),
	duration: float = 0.42
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_CYLINDER_BEAMS", VfxQualityFlags.ENABLE_CYLINDER_BEAMS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var beam_dir := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var beam_len := maxf(1.0, length)
	var beam_rad := maxf(0.12, radius)

	var entry: Dictionary = _pop_pool_entry(_pool_final_spark, "root", Callable(VfxHelper, "_create_final_spark_entry"))
	var root: Node3D = entry["root"]
	var core: MeshInstance3D = entry["core"]
	var core_mat: StandardMaterial3D = entry["core_mat"]
	var outer: MeshInstance3D = entry["outer"]
	var outer_mat: ShaderMaterial = entry["outer_mat"]
	var ring_nodes: Array = entry["ring_nodes"]
	var ring_mat: ShaderMaterial = entry["ring_mat"]
	var muz_lance: MeshInstance3D = entry["muz_lance"]
	var muz_mat: ShaderMaterial = entry["muz_mat"]
	var muzzle: MeshInstance3D = entry["muzzle"]
	var mmat: ShaderMaterial = entry["mmat"]

	parent.add_child(root)
	root.rotation = Vector3.ZERO
	root.global_position = origin
	var up := Vector3.UP if absf(beam_dir.y) < 0.92 else Vector3.RIGHT
	root.look_at(origin + beam_dir, up)

	var core_tint := color.lerp(Color.WHITE, 0.32)
	core_mat.albedo_color = Color(core_tint.r, core_tint.g, core_tint.b, 0.88)
	core_mat.emission = core_tint
	core.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	core.scale = Vector3(beam_rad, beam_len, beam_rad)

	outer_mat.set_shader_parameter("primary_color", color)
	outer_mat.set_shader_parameter("secondary_color", color.darkened(0.42))
	outer_mat.set_shader_parameter("dissolve", 0.0)
	outer.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	outer.scale = Vector3(beam_rad, beam_len, beam_rad)

	ring_mat.set_shader_parameter("primary_color", color.lightened(0.24))
	ring_mat.set_shader_parameter("secondary_color", color.darkened(0.32))
	ring_mat.set_shader_parameter("progress", 0.0)
	for i in ring_nodes.size():
		var t_pos := lerpf(0.04, 0.72, float(i) / 2.0)
		var ring: MeshInstance3D = ring_nodes[i]
		ring.position = Vector3(0.0, 0.0, -beam_len * t_pos)
		ring.scale = Vector3(beam_rad * (3.2 - float(i) * 0.45), 1.0, beam_rad * (3.2 - float(i) * 0.45))

	muz_mat.set_shader_parameter("primary_color", core_tint)
	muz_mat.set_shader_parameter("secondary_color", color)
	muz_mat.set_shader_parameter("progress", 0.0)
	muz_lance.position = Vector3(0.0, 0.0, -beam_rad * 1.65)
	muz_lance.scale = Vector3(beam_rad * 2.6, beam_rad * 3.4, beam_rad * 2.6)

	mmat.set_shader_parameter("primary_color", core_tint)
	mmat.set_shader_parameter("secondary_color", color)
	mmat.set_shader_parameter("progress", 0.0)
	muzzle.scale = Vector3.ONE * (beam_rad * 3.2)

	spawn_burst(parent, origin + beam_dir * beam_len, color, beam_rad * 0.60, 2.0, duration * 0.72)
	spawn_gpu_particles(parent, origin + beam_dir * (beam_len * 0.5), color, 8, 7.5, duration, 0.075)

	root.scale = Vector3(0.20, 0.20, 1.0)
	var dur := maxf(0.16, duration)
	var pop_t := minf(0.07, dur * 0.22)
	var fade_t := maxf(0.08, dur - pop_t)

	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.22, 1.22, 1.0), pop_t).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for rn in ring_nodes:
		var rmi: MeshInstance3D = rn
		tw.tween_property(rmi, "scale", rmi.scale * Vector3(1.38, 1.0, 1.38), dur * 0.85).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		mmat.set_shader_parameter("progress", v)
		muz_mat.set_shader_parameter("progress", v)
		ring_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, dur * 0.78)
	tw.chain().set_parallel(true)
	tw.tween_property(root, "scale:x", 0.04, fade_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "scale:y", 0.04, fade_t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(func(v: float) -> void: outer_mat.set_shader_parameter("dissolve", v), 0.0, 1.0, fade_t)
	tw.tween_property(core_mat, "albedo_color:a", 0.0, fade_t * 0.9)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_final_spark, entry, 4))

static func _create_room_dome_entry() -> Dictionary:
	var root := Node3D.new()
	var dmat := _make_element_mat(Color(0.28, 0.72, 0.86), Color(0.05, 0.14, 0.24), 1.18, 0.012, 1.8, 0.28, TEX_BEAM_PLASMA)
	dmat.set_shader_parameter("pattern_mode", 4.0)
	dmat.set_shader_parameter("fresnel_power", 3.0)
	var dome := _make_vfx_mesh(_get_cached_sphere(1.0, 2.0, 22, 12), dmat)
	root.add_child(dome)
	var seal_mat := _make_tex_card_mat(TEX_MAGIC_CIRCLE, Color(0.42, 0.86, 0.96), Color(0.10, 0.35, 0.55), false, 3.5, 1.05, false, 1.18)
	var eq_seal := _make_vfx_mesh(_get_unit_plane(), seal_mat)
	eq_seal.scale = Vector3.ONE * 1.98
	root.add_child(eq_seal)
	var ring_mat := _make_mix_glow_mat(Color(0.36, 0.78, 0.90), 0.76, 1.20)
	var eq_ring := _make_vfx_mesh(_get_unit_torus_thin(), ring_mat)
	root.add_child(eq_ring)
	var mer_ring := _make_vfx_mesh(_get_unit_torus_thin(), ring_mat)
	mer_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(mer_ring)
	return { "root": root, "dmat": dmat, "seal_mat": seal_mat, "ring_mat": ring_mat, "eq_seal": eq_seal, "eq_ring": eq_ring, "mer_ring": mer_ring }

static func spawn_room_dome(parent: Node, center_pos: Vector3, max_radius: float = 5.4, duration: float = 0.72) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_ROOM_DOME", VfxQualityFlags.ENABLE_ANIME_ROOM_DOME):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var dur := maxf(0.24, duration)
	spawn_floor_decal(parent, center_pos, max_radius, "room", dur + 0.30)

	var entry: Dictionary = _pop_pool_entry(_pool_room_dome, "root", Callable(VfxHelper, "_create_room_dome_entry"))
	var root: Node3D = entry["root"]
	var dmat: ShaderMaterial = entry["dmat"]
	var seal_mat: ShaderMaterial = entry["seal_mat"]
	var ring_mat: StandardMaterial3D = entry["ring_mat"]
	var eq_seal: MeshInstance3D = entry["eq_seal"]
	var eq_ring: MeshInstance3D = entry["eq_ring"]
	var mer_ring: MeshInstance3D = entry["mer_ring"]
	var show_clutter := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	eq_seal.visible = show_clutter
	eq_ring.visible = show_clutter
	mer_ring.visible = show_clutter

	dmat.set_shader_parameter("dissolve", 0.0)
	seal_mat.set_shader_parameter("progress", 0.0)
	ring_mat.albedo_color = Color(0.36, 0.78, 0.90, 0.76)
	mer_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)

	parent.add_child(root)
	root.global_position = center_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE * 0.14
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * max_radius, dur * 0.42).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mer_ring, "rotation_degrees:y", 180.0, dur)
	tw.tween_method(func(v: float) -> void:
		dmat.set_shader_parameter("dissolve", clampf((v - 0.54) / 0.46, 0.0, 1.0))
		seal_mat.set_shader_parameter("progress", clampf((v - 0.48) / 0.52, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, dur * 0.44).set_delay(dur * 0.52)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_room_dome, entry, 4))

static func _create_black_flames_entry() -> Dictionary:
	var root := Node3D.new()
	var card_mat := _make_tex_card_mat(TEX_AMATERASU_FLAME, Color(0.015, 0.005, 0.025), Color(0.84, 0.16, 0.46), false, 0.0, 1.28, true, 1.22)
	var cards: Array[MeshInstance3D] = []
	for _i in 6:
		var c := _make_vfx_mesh(_get_crossed_card_mesh(), card_mat)
		root.add_child(c)
		cards.append(c)

	var rib_mat := _make_haki_mat(Color(0.015, 0.005, 0.025), Color(0.84, 0.18, 0.50), 1.24, 15.0)
	var spires: Array[MeshInstance3D] = []
	for i in 4:
		var sp := _make_vfx_mesh(_get_amaterasu_ribbon_mesh(i), rib_mat)
		root.add_child(sp)
		spires.append(sp)

	var smat := _make_cel_smoke_mat(Color(0.08, 0.03, 0.12), Color(0.015, 0.006, 0.025), Color(0.84, 0.18, 0.44), 0.09)
	var puffs: Array[MeshInstance3D] = []
	for _j in 2:
		var pf := _make_vfx_mesh(_get_unit_sphere(), smat)
		root.add_child(pf)
		puffs.append(pf)

	return {
		"root": root,
		"cards": cards,
		"card_mat": card_mat,
		"spires": spires,
		"rib_mat": rib_mat,
		"puffs": puffs,
		"smat": smat,
	}

static func spawn_black_flames(parent: Node, center_pos: Vector3, radius: float = 3.0, duration: float = 1.6) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_BLACK_FLAMES", VfxQualityFlags.ENABLE_ANIME_BLACK_FLAMES):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var dur := maxf(0.35, duration)
	spawn_floor_decal(parent, center_pos, radius, "amaterasu", dur)

	var entry: Dictionary = _pool_black_flames.pop_back() if not _pool_black_flames.is_empty() else _create_black_flames_entry()
	var root: Node3D = entry["root"]
	var cards: Array = entry["cards"]
	var card_mat: ShaderMaterial = entry["card_mat"]
	var spires: Array = entry["spires"]
	var rib_mat: ShaderMaterial = entry["rib_mat"]
	var puffs: Array = entry["puffs"]
	var smat: ShaderMaterial = entry["smat"]

	parent.add_child(root)
	root.global_position = center_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3(0.45, 0.14, 0.45)

	card_mat.set_shader_parameter("progress", 0.0)
	rib_mat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("dissolve", 0.12)

	for i in cards.size():
		var c: MeshInstance3D = cards[i]
		var ang := (TAU * float(i) / float(cards.size())) + randf_range(-0.22, 0.22)
		var dist := randf_range(radius * 0.14, radius * 0.68)
		var h := randf_range(1.65, 2.75)
		c.position = Vector3(cos(ang) * dist, h * 0.44, sin(ang) * dist)
		c.rotation_degrees = Vector3(randf_range(-6.0, 6.0), rad_to_deg(ang), randf_range(-6.0, 6.0))
		c.scale = Vector3(h * 0.68, h, h * 0.68)

	for i in spires.size():
		var sp: MeshInstance3D = spires[i]
		var ang := (TAU * float(i) / float(spires.size())) + 0.38
		var dist := randf_range(radius * 0.26, radius * 0.78)
		sp.position = Vector3(cos(ang) * dist, 0.02, sin(ang) * dist)
		sp.rotation_degrees = Vector3(0.0, rad_to_deg(ang), 0.0)
		sp.scale = Vector3(1.1, randf_range(0.85, 1.32), 1.1)

	var puff_starts: Array[Vector3] = []
	var puff_scales: Array[float] = []
	for j in puffs.size():
		var pf: MeshInstance3D = puffs[j]
		var r_p := randf_range(0.36, 0.54)
		var off := Vector3(randf_range(-radius * 0.35, radius * 0.35), 0.38 + float(j) * 0.36, randf_range(-radius * 0.35, radius * 0.35))
		pf.position = off
		pf.scale = Vector3.ONE * r_p
		puff_starts.append(off)
		puff_scales.append(r_p)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE, minf(0.16, dur * 0.20)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for j in puffs.size():
		var pf: MeshInstance3D = puffs[j]
		tw.tween_property(pf, "position:y", puff_starts[j].y + randf_range(1.3, 2.0), dur)
		tw.tween_property(pf, "scale", Vector3.ONE * (puff_scales[j] * 1.65), dur)
	tw.tween_method(func(v: float) -> void:
		card_mat.set_shader_parameter("progress", v)
		rib_mat.set_shader_parameter("progress", v)
		smat.set_shader_parameter("dissolve", lerpf(0.12, 1.0, v))
	, 0.0, 1.0, dur * 0.48).set_delay(dur * 0.52)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_black_flames, entry, 8))

static func _create_tornado_entry() -> Dictionary:
	var root := Node3D.new()
	var spin_pivot := Node3D.new()
	root.add_child(spin_pivot)

	var fmat := _make_element_mat(Color(0.35, 0.94, 1.0), Color(0.10, 0.38, 0.48), 1.24, 0.075, 7.5, 0.54, TEX_WIND_BLADES)
	fmat.set_shader_parameter("pattern_mode", 3.0)
	fmat.set_shader_parameter("ribbon_fade", 0.85)
	var funnel := _make_vfx_mesh(_get_tornado_funnel_mesh(), fmat)
	spin_pivot.add_child(funnel)

	var swirl_mat := _make_tex_card_mat(TEX_TWIRL_GALE, Color(0.84, 1.0, 0.96), Color(0.16, 0.56, 0.44), false, 11.0, 1.22, false, 1.22)
	var swirls: Array[MeshInstance3D] = []
	for i in 3:
		var t := float(i) / 2.0
		var sw := _make_vfx_mesh(_get_unit_plane(), swirl_mat)
		sw.position = Vector3(0.0, 0.55 + t * 2.55, 0.0)
		sw.rotation_degrees = Vector3(6.0 if i == 1 else -5.0, float(i) * 120.0, 0.0)
		var r_s := lerpf(1.35, 3.35, t)
		sw.scale = Vector3(r_s, 1.0, r_s)
		spin_pivot.add_child(sw)
		swirls.append(sw)

	var smat := _make_slash_mat(1.22, 9.0, 3.0, 1.0)
	smat.set_shader_parameter("core_color", Color(0.86, 1.0, 0.96))
	smat.set_shader_parameter("edge_color", Color(0.35, 0.94, 1.0, 1.0))
	smat.set_shader_parameter("secondary_color", Color(0.12, 0.52, 0.42, 1.0))
	var slash_mesh := _get_slash_ribbon_mesh()
	for i in 4:
		var t := float(i) / 3.0
		var ribbon := _make_vfx_mesh(slash_mesh, smat)
		var rad := lerpf(0.65, 1.75, t)
		ribbon.position = Vector3(0.0, 0.45 + t * 2.85, 0.0)
		ribbon.rotation_degrees = Vector3(12.0, float(i) * 95.0, 16.0)
		ribbon.scale = Vector3(rad, 1.0, rad)
		spin_pivot.add_child(ribbon)

	var cmat := _make_cel_smoke_mat(Color(0.80, 0.84, 0.80), Color(0.46, 0.50, 0.52), Color(0.92, 0.92, 0.88), 0.06)
	var puff_mesh := _get_unit_sphere()
	var puffs: Array[MeshInstance3D] = []
	for j in 3:
		var ang := (TAU / 3.0) * float(j)
		var puff := _make_vfx_mesh(puff_mesh, cmat)
		puff.position = Vector3(cos(ang) * 0.88, 0.12, sin(ang) * 0.88)
		puff.scale = Vector3(0.72, 0.24, 0.72)
		spin_pivot.add_child(puff)
		puffs.append(puff)

	return {
		"root": root,
		"spin_pivot": spin_pivot,
		"funnel": funnel,
		"fmat": fmat,
		"swirl_mat": swirl_mat,
		"swirls": swirls,
		"smat": smat,
		"puffs": puffs,
		"cmat": cmat,
	}

static func spawn_tornado_vortex(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	distance: float = 9.0,
	color: Color = Color(0.35, 0.94, 1.0),
	duration: float = 0.55
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_WIND_BLADES", VfxQualityFlags.ENABLE_ANIME_WIND_BLADES):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var flat_d := Vector3(dir.x, 0.0, dir.z)
	if flat_d.length_squared() < 0.0001:
		flat_d = Vector3.FORWARD
	else:
		flat_d = flat_d.normalized()

	var entry: Dictionary = _pop_pool_entry(_pool_tornado, "root", Callable(VfxHelper, "_create_tornado_entry"))
	var root: Node3D = entry["root"]
	var spin_pivot: Node3D = entry["spin_pivot"]
	var funnel: MeshInstance3D = entry["funnel"]
	var fmat: ShaderMaterial = entry["fmat"]
	var swirl_mat: ShaderMaterial = entry["swirl_mat"]
	var swirls: Array = entry["swirls"]
	var smat: ShaderMaterial = entry["smat"]
	var puffs: Array = entry["puffs"]
	var cmat: ShaderMaterial = entry["cmat"]
	var show_clutter := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	funnel.visible = show_clutter
	for sw in swirls:
		(sw as MeshInstance3D).visible = show_clutter
	for pf in puffs:
		(pf as MeshInstance3D).visible = show_clutter

	var is_fire := color.r > color.b + 0.25
	var dur := maxf(0.20, duration)
	parent.add_child(root)
	root.global_position = origin
	root.rotation = Vector3.ZERO
	root.scale = Vector3(0.35, 0.18, 0.35)
	spin_pivot.rotation = Vector3.ZERO

	fmat.set_shader_parameter("primary_color", color)
	fmat.set_shader_parameter("secondary_color", color.darkened(0.46))
	fmat.set_shader_parameter("pattern_mode", 1.0 if is_fire else 3.0)
	fmat.set_shader_parameter("base_alpha", 0.68)
	fmat.set_shader_parameter("dissolve", 0.0)
	_bind_tex_path(fmat, TEX_FIRE_BURST if is_fire else TEX_WIND_BLADES)

	swirl_mat.set_shader_parameter("primary_color", color.lightened(0.32))
	swirl_mat.set_shader_parameter("secondary_color", color.darkened(0.38))
	swirl_mat.set_shader_parameter("progress", 0.0)
	_bind_tex_path(swirl_mat, TEX_FLAME_RIBBON if is_fire else TEX_TWIRL_GALE)

	smat.set_shader_parameter("core_color", color.lightened(0.38))
	smat.set_shader_parameter("edge_color", Color(color.r, color.g, color.b, 1.0))
	smat.set_shader_parameter("secondary_color", color.darkened(0.35))
	smat.set_shader_parameter("pattern_mode", 1.0 if is_fire else 3.0)
	smat.set_shader_parameter("progress", 0.0)

	cmat.set_shader_parameter("lit_color", color.lerp(Color(0.86, 0.84, 0.78), 0.35))
	cmat.set_shader_parameter("shadow_color", color.darkened(0.32))
	cmat.set_shader_parameter("dissolve", 0.0)

	spawn_gpu_particles(parent, origin + Vector3(0.0, 1.1, 0.0), color, 8, 7.5, dur * 0.9, 0.07)

	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE, minf(0.14, dur * 0.28)).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "global_position", origin + flat_d * distance, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(spin_pivot, "rotation_degrees:y", 1080.0, dur)
	tw.tween_method(func(v: float) -> void:
		fmat.set_shader_parameter("dissolve", v)
		swirl_mat.set_shader_parameter("progress", v)
		smat.set_shader_parameter("progress", v)
		cmat.set_shader_parameter("dissolve", v)
	, 0.0, 1.0, dur * 0.45).set_delay(dur * 0.55)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_tornado, entry, 8))

static func _create_punch_thrust_entry() -> Dictionary:
	var root := Node3D.new()
	var cmat := _make_element_mat(Color.WHITE, Color(0.15, 0.08, 0.06), 1.75, 0.02, 7.5, 0.64)
	cmat.set_shader_parameter("ribbon_fade", 0.90)
	cmat.set_shader_parameter("fresnel_power", 1.7)
	var cone := _make_vfx_mesh(_get_cached_cyl(0.04, 0.46, 1.65, 14, false, false), cmat)
	cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(cone)

	var wmat := _make_mix_glow_mat(Color.WHITE, 0.88, 1.85)
	var core := _make_vfx_mesh(_get_cached_cyl(0.025, 0.18, 1.32, 12, false, false), wmat)
	core.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(core)

	var rmat0 := _make_mix_glow_mat(Color.WHITE, 0.84, 1.65)
	var rmat1 := _make_mix_glow_mat(Color.WHITE, 0.86, 1.75)
	var thin_ring := _get_unit_torus_thin()
	var ring0 := _make_vfx_mesh(thin_ring, rmat0)
	ring0.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(ring0)
	var ring1 := _make_vfx_mesh(thin_ring, rmat1)
	ring1.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(ring1)

	return {
		"root": root,
		"cone": cone,
		"core": core,
		"cmat": cmat,
		"wmat": wmat,
		"rings": [ring0, ring1],
		"ring_mats": [rmat0, rmat1],
	}

static func spawn_punch_thrust(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color,
	scale_mult: float = 1.0,
	duration: float = 0.16
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_PUNCH_THRUST_CONE", VfxQualityFlags.ENABLE_PUNCH_THRUST_CONE):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pop_pool_entry(_pool_punch_thrust, "root", Callable(VfxHelper, "_create_punch_thrust_entry"))
	var root: Node3D = entry["root"]
	var cone: MeshInstance3D = entry["cone"]
	var core: MeshInstance3D = entry["core"]
	var cmat: ShaderMaterial = entry["cmat"]
	var wmat: StandardMaterial3D = entry["wmat"]
	var rings: Array = entry["rings"]
	var ring_mats: Array = entry["ring_mats"]

	var d_n := dir.normalized()
	if d_n.length_squared() < 0.001:
		d_n = Vector3.FORWARD
	_attach_or_show_pooled(root, parent, entry)
	root.global_position = origin
	var up := Vector3.UP if absf(d_n.y) < 0.95 else Vector3.RIGHT
	root.look_at(origin + d_n, up)
	root.scale = Vector3.ONE

	cmat.set_shader_parameter("primary_color", color)
	cmat.set_shader_parameter("secondary_color", color.darkened(0.65))
	cmat.set_shader_parameter("dissolve", 0.0)
	cmat.set_shader_parameter("base_alpha", 0.66)

	var core_tint := color.lightened(0.55)
	wmat.albedo_color = Color(core_tint.r, core_tint.g, core_tint.b, 0.88)
	wmat.emission = core_tint

	cone.position = Vector3(0.0, 0.0, -0.50 * scale_mult)
	cone.scale = Vector3(0.85 * scale_mult, 0.40 * scale_mult, 0.85 * scale_mult)
	core.position = Vector3(0.0, 0.0, -0.42 * scale_mult)
	core.scale = Vector3(0.85 * scale_mult, 0.40 * scale_mult, 0.85 * scale_mult)

	for idx in rings.size():
		var rcol := color.darkened(0.20) if idx == 0 else color.lightened(0.48)
		var rm_mat: StandardMaterial3D = ring_mats[idx]
		rm_mat.albedo_color = Color(rcol.r, rcol.g, rcol.b, 0.84)
		rm_mat.emission = color
		var rm: MeshInstance3D = rings[idx]
		var r_rad := (0.34 + float(idx) * 0.16) * scale_mult
		rm.scale = Vector3(r_rad, r_rad, r_rad)
		rm.position = Vector3(0.0, 0.0, (-0.22 - float(idx) * 0.30) * scale_mult)

	var dur := maxf(0.10, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(cone, "scale", Vector3(1.12 * scale_mult, 1.38 * scale_mult, 1.12 * scale_mult), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cone, "position:z", -1.10 * scale_mult, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "scale", Vector3(1.00 * scale_mult, 1.32 * scale_mult, 1.00 * scale_mult), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core, "position:z", -0.96 * scale_mult, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: cmat.set_shader_parameter("dissolve", v), 0.0, 1.0, dur * 0.65).set_delay(dur * 0.35)
	tw.tween_property(wmat, "albedo_color:a", 0.0, dur * 0.55).set_delay(dur * 0.35)
	for j in rings.size():
		var r_end := (0.34 + float(j) * 0.16) * scale_mult
		var rm: MeshInstance3D = rings[j]
		var rm_mat: StandardMaterial3D = ring_mats[j]
		tw.tween_property(rm, "scale", Vector3(r_end * 1.75, r_end, r_end * 1.75), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(rm, "position:z", (-0.72 - float(j) * 0.48) * scale_mult, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(rm_mat, "albedo_color:a", 0.0, dur * 0.60).set_delay(dur * 0.40)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_punch_thrust, entry, 16))

# ==============================================================================
# BESPOKE CROSSOVER SIGNATURE 3D VFX LIBRARY (8 UNIQUE EFFECT SYSTEMS)
# ==============================================================================

static func _create_beam_entry() -> Dictionary:
	var root := Node3D.new()
	var omat := _make_element_mat(Color.WHITE, Color.BLACK, 1.24, 0.03, 9.5, 0.76, TEX_BEAM_PLASMA)
	var outer_beam := _make_vfx_mesh(_get_cached_cyl(1.05, 0.82, 1.0, 16, false, false), omat)
	outer_beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(outer_beam)

	var cmat := _make_mix_glow_mat(Color.WHITE, 0.88, 1.24)
	var core_beam := _make_vfx_mesh(_get_cached_cyl(0.36, 0.32, 1.0, 12), cmat)
	core_beam.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(core_beam)

	var muz_mat := _make_tex_card_mat(TEX_MUZZLE_PLUME, Color.WHITE, Color.BLACK, false, 0.0, 1.26, false, 1.24)
	var muz_plume := _make_vfx_mesh(_get_crossed_card_mesh(), muz_mat)
	muz_plume.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(muz_plume)

	var rmat := _make_tex_card_mat(TEX_SHOCK_RING, Color.WHITE, Color.BLACK, false, 8.0, 1.26, false, 1.22)
	var rings: Array[MeshInstance3D] = []
	for _i in 3:
		var rm := _make_vfx_mesh(_get_unit_plane(), rmat)
		rm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		root.add_child(rm)
		rings.append(rm)

	return {
		"root": root,
		"outer_beam": outer_beam,
		"omat": omat,
		"core_beam": core_beam,
		"cmat": cmat,
		"muz_plume": muz_plume,
		"muz_mat": muz_mat,
		"rings": rings,
		"rmat": rmat,
	}

static func spawn_energy_beam(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	length: float = 12.0,
	radius: float = 0.68,
	core_col: Color = Color(1.0, 0.96, 0.72),
	outer_col: Color = Color(1.0, 0.32, 0.06),
	duration: float = 0.42
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_CYLINDER_BEAMS", VfxQualityFlags.ENABLE_CYLINDER_BEAMS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var beam_len := maxf(1.0, length)
	var beam_rad := maxf(0.14, radius)

	var entry: Dictionary = _pool_beam.pop_back() if not _pool_beam.is_empty() else _create_beam_entry()
	var root: Node3D = entry["root"]
	var outer_beam: MeshInstance3D = entry["outer_beam"]
	var omat: ShaderMaterial = entry["omat"]
	var core_beam: MeshInstance3D = entry["core_beam"]
	var cmat: StandardMaterial3D = entry["cmat"]
	var muz_plume: MeshInstance3D = entry["muz_plume"]
	var muz_mat: ShaderMaterial = entry["muz_mat"]
	var rings: Array = entry["rings"]
	var rmat: ShaderMaterial = entry["rmat"]

	parent.add_child(root)
	root.global_position = origin
	root.look_at(origin + d_n, Vector3.UP)
	root.scale = Vector3(0.45, 0.45, 0.15)

	var is_fire := (outer_col.r > outer_col.b + 0.25)
	var pat := 1.0 if is_fire else (2.0 if outer_col.b > outer_col.g else 3.0)
	omat.set_shader_parameter("primary_color", outer_col)
	omat.set_shader_parameter("secondary_color", outer_col.darkened(0.55))
	omat.set_shader_parameter("pattern_mode", pat)
	omat.set_shader_parameter("dissolve", 0.0)
	_bind_tex_path(omat, TEX_FLAME_RIBBON if is_fire else (TEX_SPARK_FORK if outer_col.b > outer_col.g else TEX_BEAM_PLASMA))

	outer_beam.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	outer_beam.scale = Vector3(beam_rad, beam_len, beam_rad)

	var tinted_core := core_col.lerp(outer_col, 0.28)
	cmat.albedo_color = Color(tinted_core.r, tinted_core.g, tinted_core.b, 0.88)
	cmat.emission = tinted_core
	core_beam.position = Vector3(0.0, 0.0, -beam_len * 0.5)
	core_beam.scale = Vector3(beam_rad, beam_len, beam_rad)

	_bind_tex_path(muz_mat, TEX_MUZZLE_PLUME if is_fire else TEX_MUZZLE_LANCE)
	muz_mat.set_shader_parameter("primary_color", core_col)
	muz_mat.set_shader_parameter("secondary_color", outer_col)
	muz_mat.set_shader_parameter("progress", 0.0)
	muz_plume.position = Vector3(0.0, 0.0, -beam_rad * 1.35)
	muz_plume.scale = Vector3(beam_rad * 2.4, beam_rad * 3.0, beam_rad * 2.4)

	_bind_tex_path(rmat, TEX_SHOCK_STAR if is_fire else TEX_SHOCK_RING)
	rmat.set_shader_parameter("primary_color", outer_col.lightened(0.28))
	rmat.set_shader_parameter("secondary_color", outer_col.darkened(0.40))
	rmat.set_shader_parameter("progress", 0.0)
	for i in rings.size():
		var rm: MeshInstance3D = rings[i]
		rm.position = Vector3(0.0, 0.0, -(minf(beam_len * 0.14, 0.8) + float(i) * (beam_len * 0.32)))
		rm.scale = Vector3(beam_rad * 2.15, 1.0, beam_rad * 2.15)

	for s_step in 3:
		var gp := origin + d_n * (minf(beam_len * 0.22, 1.8) + float(s_step) * (beam_len * 0.28))
		spawn_floor_decal(parent, Vector3(gp.x, 0.05, gp.z), beam_rad * 1.05, "burn", 1.2, outer_col)

	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, origin + d_n * 1.8, outer_col, 8, 7.5, duration, 0.075)

	var dur := maxf(0.14, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3(1.15, 1.15, 1.0), dur * 0.28).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(cmat, "albedo_color:a", 0.0, dur * 0.4).set_delay(dur * 0.55)
	for j in rings.size():
		var rm: MeshInstance3D = rings[j]
		tw.tween_property(rm, "scale", Vector3(beam_rad * 3.1, 1.0, beam_rad * 3.1), dur * 0.8)
	tw.tween_method(func(v: float) -> void:
		omat.set_shader_parameter("dissolve", clampf((v - 0.50) / 0.50, 0.0, 1.0))
		muz_mat.set_shader_parameter("progress", v)
		rmat.set_shader_parameter("progress", v)
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_beam, entry, 8))

static func _create_rasengan_entry() -> Dictionary:
	var root := Node3D.new()
	var c_mat := _make_mix_glow_mat(Color.WHITE, 0.90, 1.24)
	var core := _make_vfx_mesh(_get_cached_sphere(0.24, 0.48, 12, 6), c_mat)
	root.add_child(core)

	# Counter-rotating Rasengan spiral chakra vortex cards + sharp star glint!
	var vmat_a := _make_tex_card_mat(TEX_RASENGAN_VORTEX, Color(0.82, 0.96, 1.0), Color(0.18, 0.68, 0.96), true, 12.0, 1.26, false, 1.24)
	var vortex_a := _make_vfx_mesh(_get_unit_quad(), vmat_a)
	vortex_a.scale = Vector3.ONE * 2.05
	root.add_child(vortex_a)

	var vmat_b := _make_tex_card_mat(TEX_TWIRL_VORTEX, Color(0.32, 0.84, 1.0), Color(0.10, 0.42, 0.78), true, -16.0, 1.28, false, 1.22)
	var vortex_b := _make_vfx_mesh(_get_unit_quad(), vmat_b)
	vortex_b.scale = Vector3.ONE * 1.92
	root.add_child(vortex_b)

	var glint_mat := _make_tex_card_mat(TEX_STAR_FLARE, Color(0.95, 0.99, 1.0), Color(0.32, 0.86, 1.0), true, 5.0, 1.28, false, 1.24)
	var glint := _make_vfx_mesh(_get_unit_quad(), glint_mat)
	glint.scale = Vector3.ONE * 1.65
	root.add_child(glint)

	# 3 crossed 3D helical chakra wind blades wrapping around sphere
	var rib_piv := Node3D.new()
	root.add_child(rib_piv)
	var rmat := _make_element_mat(Color(0.36, 0.88, 1.0), Color(0.08, 0.36, 0.74), 1.22, 0.02, 8.5, 0.72, TEX_WIND_BLADES)
	rmat.set_shader_parameter("ribbon_fade", 1.0)
	rmat.set_shader_parameter("pattern_mode", 3.0)
	var helix := _get_helix_ribbon_mesh()
	for i in 3:
		var rm := _make_vfx_mesh(helix, rmat)
		rm.position = Vector3(0.0, -0.5, 0.0)
		rm.rotation_degrees = Vector3(24.0 if i % 2 == 0 else -24.0, float(i) * 120.0, 16.0)
		rm.scale = Vector3(0.76, 1.0, 0.76)
		rib_piv.add_child(rm)

	var eq_mat := _make_tex_card_mat(TEX_TWIRL_GALE, Color(0.45, 0.92, 1.0), Color(0.12, 0.52, 0.86), false, 10.0, 1.26, false, 1.22)
	var eq_ring := _make_vfx_mesh(_get_unit_plane(), eq_mat)
	eq_ring.scale = Vector3(2.30, 1.0, 2.30)
	root.add_child(eq_ring)

	return {
		"root": root,
		"c_mat": c_mat,
		"vmat_a": vmat_a,
		"vmat_b": vmat_b,
		"glint_mat": glint_mat,
		"rib_piv": rib_piv,
		"rmat": rmat,
		"eq_mat": eq_mat,
		"eq_ring": eq_ring,
	}

static func spawn_rasengan_vortex(
	parent: Node,
	world_pos: Vector3,
	radius: float = 1.6,
	core_col: Color = Color(0.88, 0.98, 1.0),
	outer_col: Color = Color(0.24, 0.80, 1.0),
	duration: float = 0.46
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_BLURRY_ENERGY_ORBS", VfxQualityFlags.ENABLE_BLURRY_ENERGY_ORBS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)
	var entry: Dictionary = _pool_rasengan.pop_back() if not _pool_rasengan.is_empty() else _create_rasengan_entry()
	var root: Node3D = entry["root"]
	var c_mat: StandardMaterial3D = entry["c_mat"]
	var vmat_a: ShaderMaterial = entry["vmat_a"]
	var vmat_b: ShaderMaterial = entry["vmat_b"]
	var glint_mat: ShaderMaterial = entry["glint_mat"]
	var rib_piv: Node3D = entry["rib_piv"]
	var rmat: ShaderMaterial = entry["rmat"]
	var eq_mat: ShaderMaterial = entry["eq_mat"]
	var eq_ring: MeshInstance3D = entry["eq_ring"]

	var c_tint := core_col.lerp(outer_col, 0.28)
	c_mat.albedo_color = Color(c_tint.r, c_tint.g, c_tint.b, 0.88)
	c_mat.emission = c_tint

	vmat_a.set_shader_parameter("primary_color", core_col)
	vmat_a.set_shader_parameter("secondary_color", outer_col)
	vmat_a.set_shader_parameter("progress", 0.0)
	vmat_b.set_shader_parameter("primary_color", outer_col.lightened(0.22))
	vmat_b.set_shader_parameter("secondary_color", outer_col.darkened(0.42))
	vmat_b.set_shader_parameter("progress", 0.0)
	glint_mat.set_shader_parameter("primary_color", core_col)
	glint_mat.set_shader_parameter("secondary_color", outer_col)
	glint_mat.set_shader_parameter("progress", 0.0)

	rmat.set_shader_parameter("primary_color", outer_col)
	rmat.set_shader_parameter("secondary_color", outer_col.darkened(0.48))
	rmat.set_shader_parameter("dissolve", 0.0)
	eq_mat.set_shader_parameter("primary_color", outer_col.lightened(0.25))
	eq_mat.set_shader_parameter("secondary_color", outer_col.darkened(0.45))
	eq_mat.set_shader_parameter("progress", 0.0)
	eq_ring.rotation_degrees = Vector3(randf_range(-16, 16), 0.0, randf_range(-16, 16))

	parent.add_child(root)
	root.global_position = world_pos
	root.rotation = Vector3.ZERO
	rib_piv.rotation = Vector3.ZERO

	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, world_pos, outer_col, 8, 7.5, duration * 0.85, 0.075)

	root.scale = Vector3.ONE * (0.30 * radius)
	var dur := maxf(0.15, duration)
	var tw := root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(root, "scale", Vector3.ONE * (radius * 1.18), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rib_piv, "rotation_degrees:y", 960.0, dur)
	tw.tween_property(c_mat, "albedo_color:a", 0.0, dur * 0.45).set_delay(dur * 0.50)
	tw.tween_method(func(v: float) -> void:
		vmat_a.set_shader_parameter("progress", v)
		vmat_b.set_shader_parameter("progress", v)
		glint_mat.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
		eq_mat.set_shader_parameter("progress", v)
		rmat.set_shader_parameter("dissolve", clampf((v - 0.45) / 0.55, 0.0, 1.0))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_rasengan, entry, 10))

static func spawn_crow_swarm(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	count: int = 12,
	duration: float = 0.55
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_BOX_CROW_SWARM", VfxQualityFlags.ENABLE_BOX_CROW_SWARM):
		return
	if parent == null:
		return
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	spawn_shockwave_ring(parent, origin + Vector3(0.0, 0.9, 0.0), Color(0.95, 0.12, 0.22), 0.3, 3.2, 0.26)
	var cmat: StandardMaterial3D = _static_mat_cache.get("crow_mat", null)
	if cmat == null:
		cmat = StandardMaterial3D.new()
		cmat.albedo_color = Color(0.04, 0.04, 0.08)
		cmat.emission_enabled = true
		cmat.emission = Color(0.65, 0.06, 0.14)
		cmat.emission_energy_multiplier = 0.8
		_static_mat_cache["crow_mat"] = cmat

	var wing_mesh := _get_cached_box(Vector3(0.26, 0.03, 0.11))
	for i in count:
		var crow := Node3D.new()
		parent.add_child(crow)
		var spread := d_n.rotated(Vector3.UP, randf_range(-0.95, 0.95))
		crow.global_position = origin + Vector3(randf_range(-0.6, 0.6), randf_range(0.5, 1.5), randf_range(-0.6, 0.6))
		for side in [-1.0, 1.0]:
			var wing := _make_vfx_mesh(wing_mesh, cmat)
			wing.position = Vector3(side * 0.13, 0.0, 0.0)
			wing.rotation_degrees = Vector3(0.0, side * 14.0, side * 24.0)
			crow.add_child(wing)
		var dest := crow.global_position + spread * randf_range(3.2, 6.2) + Vector3(0.0, randf_range(0.6, 2.2), 0.0)
		var tw := crow.create_tween()
		tw.set_parallel(true)
		tw.tween_property(crow, "global_position", dest, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(crow, "rotation_degrees:y", randf_range(-360.0, 360.0), duration)
		tw.tween_property(crow, "scale", Vector3.ONE * 0.12, duration * 0.35).set_delay(duration * 0.65)
		tw.chain().tween_callback(crow.queue_free)

static func spawn_amaterasu_flames(
	parent: Node,
	center: Vector3,
	radius: float = 2.6,
	duration: float = 0.95
) -> void:
	if parent == null:
		return
	spawn_black_flames(parent, Vector3(center.x, 0.05, center.z), radius, duration)
	if DisplayServer.get_name() != "headless":
		spawn_gpu_particles(parent, center + Vector3(0.0, 0.7, 0.0), Color(0.55, 0.12, 0.92), 10, 4.5, duration)

static func _create_dragon_twister_entry() -> Dictionary:
	var root := Node3D.new()
	var smat := _make_slash_mat(1.22, 9.2, 3.0, 1.0)
	var slash_mesh := _get_slash_ribbon_mesh()
	var tiers: Array[MeshInstance3D] = []
	for _ti in 4:
		var rm := _make_vfx_mesh(slash_mesh, smat)
		root.add_child(rm)
		tiers.append(rm)
	var sw_mat := _make_tex_card_mat(TEX_TWIRL_GALE, Color.WHITE, Color.BLACK, false, 9.5, 1.26, false, 1.22)
	var sw_base := _make_vfx_mesh(_get_unit_plane(), sw_mat)
	sw_base.position = Vector3(0.0, 0.14, 0.0)
	root.add_child(sw_base)
	return { "root": root, "smat": smat, "tiers": tiers, "sw_mat": sw_mat, "sw_base": sw_base }

static func spawn_dragon_twister(
	parent: Node,
	center: Vector3,
	radius: float = 2.8,
	height: float = 4.6,
	color: Color = Color(0.18, 0.88, 0.96),
	duration: float = 0.65
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_WIND_BLADES", VfxQualityFlags.ENABLE_ANIME_WIND_BLADES):
		return
	if parent == null or not is_instance_valid(parent):
		return
	_ensure_pool_janitor(parent)
	var root_pos := Vector3(center.x, 0.1, center.z)
	spawn_tornado_vortex(parent, root_pos, Vector3.RIGHT, radius, color, duration)

	var entry: Dictionary = _pop_pool_entry(_pool_dragon_twister, "root", Callable(VfxHelper, "_create_dragon_twister_entry"))
	var root: Node3D = entry["root"]
	var smat: ShaderMaterial = entry["smat"]
	var tiers: Array = entry["tiers"]
	var sw_mat: ShaderMaterial = entry["sw_mat"]
	var sw_base: MeshInstance3D = entry["sw_base"]

	var is_fire := (color.r > color.g + 0.28)
	var pat := 1.0 if is_fire else 3.0
	smat.set_shader_parameter("core_color", color.lightened(0.42))
	smat.set_shader_parameter("edge_color", color)
	smat.set_shader_parameter("secondary_color", color.darkened(0.45))
	smat.set_shader_parameter("pattern_mode", pat)
	smat.set_shader_parameter("progress", 0.0)
	sw_mat.set_shader_parameter("primary_color", color.lightened(0.24))
	sw_mat.set_shader_parameter("secondary_color", color.darkened(0.42))
	sw_mat.set_shader_parameter("progress", 0.0)

	parent.add_child(root)
	root.global_position = root_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	for ti in tiers.size():
		var frac := float(ti) / 3.0
		var r_here := radius * (0.48 + frac * 0.76)
		var rm: MeshInstance3D = tiers[ti]
		rm.scale = Vector3(r_here, 1.0, r_here)
		rm.position = Vector3(0.0, 0.40 + frac * height * 0.88, 0.0)
		rm.rotation_degrees = Vector3(randf_range(-16.0, 16.0), float(ti) * 90.0, randf_range(-16.0, 16.0))
	sw_base.visible = VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	sw_base.scale = Vector3(radius * 2.2, 1.0, radius * 2.2)

	var dur := maxf(0.24, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(root, "rotation_degrees:y", 820.0, dur)
	for j in tiers.size():
		var rm: MeshInstance3D = tiers[j]
		tw.tween_property(rm, "scale", rm.scale * Vector3(1.32, 1.0, 1.32), dur)
	tw.tween_property(sw_base, "scale", Vector3(radius * 2.8, 1.0, radius * 2.8), dur)
	tw.tween_method(func(v: float) -> void:
		smat.set_shader_parameter("progress", v)
		sw_mat.set_shader_parameter("progress", v)
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_entry").bind(root, _pool_dragon_twister, entry, 6))

static func spawn_shadow_clone_strike(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color = Color(0.28, 0.82, 1.0),
	duration: float = 0.36
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_SNOWMAN_SHADOW_CLONE", VfxQualityFlags.ENABLE_SNOWMAN_SHADOW_CLONE):
		return
	if parent == null:
		return
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	spawn_dust(parent, origin, 5)
	var yaw := atan2(d_n.x, d_n.z)
	for step in 3:
		var pos := origin + Vector3(0.0, 0.9, 0.0) + d_n * (0.7 + float(step) * 1.15)
		spawn_afterimage(parent, pos, 0.34, 1.68, color, yaw, duration * 0.85)
	spawn_punch_thrust(parent, origin + Vector3(0.0, 1.0, 0.0) + d_n * 1.4, d_n, color, 1.35, duration)

static func spawn_glacier_spikes(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	count: int = 5,
	duration: float = 0.72
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_ICE_CRYSTALS", VfxQualityFlags.ENABLE_ANIME_ICE_CRYSTALS):
		return
	if parent == null:
		return
	var d_n := dir.normalized() if dir.length_squared() > 0.001 else Vector3.RIGHT
	var icemat: ShaderMaterial = _static_mat_cache.get("glacier_ice_mat", null)
	if icemat == null:
		icemat = _make_element_mat(Color(0.42, 0.84, 0.96), Color(0.10, 0.32, 0.56), 1.22, 0.012, 1.4, 0.82, TEX_ICE_FACETS)
		icemat.set_shader_parameter("pattern_mode", 4.0)
		_static_mat_cache["glacier_ice_mat"] = icemat

	var perp := d_n.cross(Vector3.UP).normalized()
	for i in count:
		var dist := 1.0 + float(i) * 1.05
		var lat := (float(i % 2) * 2.0 - 1.0) * 0.38
		var pos := Vector3(origin.x, 0.0, origin.z) + d_n * dist + perp * lat
		var h := 1.55 + float(i) * 0.28
		var br := 0.78 + float(i) * 0.08
		var sp := _make_vfx_mesh(_get_ice_crystal_shard_mesh(i % 3), icemat)
		parent.add_child(sp)
		sp.global_position = pos
		sp.look_at(pos + d_n, Vector3.UP)
		sp.rotate_object_local(Vector3.RIGHT, deg_to_rad(-28.0))

		var tgt_scl := Vector3(br, h, br)
		sp.scale = Vector3(br, 0.08 * h, br)
		var delay := float(i) * 0.035
		var tw := sp.create_tween()
		tw.tween_property(sp, "scale", tgt_scl, 0.14).set_delay(delay).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "scale", Vector3(0.4 * br, 0.05 * h, 0.4 * br), duration * 0.35).set_delay(duration * 0.45)
		tw.tween_callback(sp.queue_free)

static func spawn_melee_smear(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color,
	kind: String = "jab",
	scale_mult: float = 1.0
) -> void:
	if parent == null:
		return
	var d_n := Vector3(dir.x, 0.0, dir.z)
	if d_n.length_squared() < 0.0001:
		d_n = Vector3.FORWARD
	else:
		d_n = d_n.normalized()

	var tip_pos := origin + d_n * (0.95 * scale_mult)
	if kind == "launcher":
		var up_d := (d_n * 0.42 + Vector3.UP).normalized()
		spawn_punch_thrust(parent, origin + d_n * 0.3, up_d, color.lightened(0.22), 1.60 * scale_mult, 0.26)
		spawn_slash_arc(parent, origin + Vector3(0.0, 0.25, 0.0) + d_n * 0.4, d_n, color.lightened(0.15), Vector3(2.6 * scale_mult, 0.30, 1.15), 0.26, 86.0)
		spawn_shockwave_ring(parent, Vector3(origin.x, 0.14, origin.z), color, 0.35, 3.2 * scale_mult, 0.24)
	elif kind == "dragon_claw":
		for ang in [-20.0, 0.0, 20.0]:
			var arc_col := color.lightened(0.25) if ang == 0.0 else color
			spawn_slash_arc(parent, tip_pos + Vector3(0.0, 0.08 * ang * 0.05, 0.0), d_n, arc_col, Vector3(3.0 * scale_mult, 0.28, 1.25), 0.26, ang)
		spawn_shockwave_ring(parent, tip_pos, color, 0.30, 3.1 * scale_mult, 0.24)
	elif kind == "hook" or kind == "flurry":
		var tilt := -22.0 if kind == "flurry" else 18.0
		spawn_slash_arc(parent, origin + d_n * 0.45, d_n, color.lightened(0.20), Vector3(2.45 * scale_mult, 0.28, 1.10), 0.24, tilt)
		spawn_punch_thrust(parent, origin + d_n * 0.3, d_n, color, 1.42 * scale_mult, 0.22)
		spawn_shockwave_ring(parent, tip_pos, color.lightened(0.25), 0.22, 2.4 * scale_mult, 0.20)
	else:
		spawn_punch_thrust(parent, origin + d_n * 0.28, d_n, color, 1.35 * scale_mult, 0.20)
		spawn_slash_arc(parent, origin + d_n * 0.48, d_n, color.lightened(0.22), Vector3(2.05 * scale_mult, 0.24, 0.96), 0.20, 12.0)
		spawn_shockwave_ring(parent, tip_pos, color, 0.18, 1.95 * scale_mult, 0.18)

# ==============================================================================
# UNIFIED 6-ELEMENT MULTI-LAYER VFX + 1:1 HITBOX BOUNDARY SYNC ENGINE
# ==============================================================================

const ELEMENT_PALETTES := {
	"flame": {
		"pattern": 1.0,
		"primary": Color(0.92, 0.40, 0.14),
		"secondary": Color(0.68, 0.15, 0.08),
		"core": Color(0.96, 0.82, 0.44),
		"ink": Color(0.14, 0.04, 0.02, 1.0),
		"smoke_lit": Color(0.84, 0.46, 0.24),
		"smoke_shadow": Color(0.22, 0.09, 0.08),
	},
	"lightning_haki": {
		"pattern": 2.0,
		"primary": Color(0.86, 0.22, 0.34),
		"secondary": Color(0.38, 0.10, 0.34),
		"core": Color(0.95, 0.78, 0.42),
		"ink": Color(0.03, 0.01, 0.05, 1.0),
		"smoke_lit": Color(0.46, 0.18, 0.40),
		"smoke_shadow": Color(0.08, 0.04, 0.10),
	},
	"wind_blade": {
		"pattern": 3.0,
		"primary": Color(0.24, 0.76, 0.56),
		"secondary": Color(0.09, 0.40, 0.34),
		"core": Color(0.78, 0.93, 0.86),
		"ink": Color(0.03, 0.10, 0.08, 1.0),
		"smoke_lit": Color(0.74, 0.86, 0.80),
		"smoke_shadow": Color(0.18, 0.34, 0.32),
	},
	"ice_prism": {
		"pattern": 4.0,
		"primary": Color(0.32, 0.74, 0.90),
		"secondary": Color(0.40, 0.34, 0.78),
		"core": Color(0.84, 0.93, 0.96),
		"ink": Color(0.04, 0.09, 0.22, 1.0),
		"smoke_lit": Color(0.78, 0.88, 0.93),
		"smoke_shadow": Color(0.26, 0.40, 0.66),
	},
	"shadow_cyber": {
		"pattern": 5.0,
		"primary": Color(0.28, 0.72, 0.84),
		"secondary": Color(0.74, 0.22, 0.48),
		"core": Color(0.82, 0.91, 0.95),
		"ink": Color(0.03, 0.03, 0.09, 1.0),
		"smoke_lit": Color(0.36, 0.20, 0.42),
		"smoke_shadow": Color(0.07, 0.04, 0.10),
	},
	"martial_impact": {
		"pattern": 0.0,
		"primary": Color(0.92, 0.64, 0.24),
		"secondary": Color(0.66, 0.28, 0.12),
		"core": Color(0.95, 0.88, 0.66),
		"ink": Color(0.08, 0.05, 0.04, 1.0),
		"smoke_lit": Color(0.86, 0.83, 0.78),
		"smoke_shadow": Color(0.48, 0.48, 0.54),
	},
}

static func resolve_accessory_element(
	acc_id: int,
	is_awakened: bool = false,
	awakening_stage: int = 1,
	move_tag: String = ""
) -> String:
	var tag := move_tag.to_lower()
	if tag.find("red_hawk") >= 0 or tag.find("flame") >= 0 or tag.find("fire") >= 0 or tag.find("magma") >= 0 or tag.find("bolo") >= 0 or tag.find("susanoo") >= 0:
		return "flame"
	if tag.find("amaterasu") >= 0 or tag.find("crow") >= 0 or tag.find("zed") >= 0 or tag.find("shadow") >= 0:
		return "shadow_cyber"
	if tag.find("thunder") >= 0 or tag.find("haki") >= 0 or tag.find("kamusari") >= 0 or tag.find("lightning") >= 0 or tag.find("charge_break") >= 0 or tag.find("radio") >= 0:
		return "lightning_haki"
	if tag.find("ice") >= 0 or tag.find("glacier") >= 0 or tag.find("lux") >= 0 or tag.find("light") >= 0 or tag.find("spark") >= 0 or tag.find("gravity") >= 0:
		return "ice_prism"
	if tag.find("wind") >= 0 or tag.find("gust") >= 0 or tag.find("yasuo") >= 0 or tag.find("sanzen") >= 0 or tag.find("room") >= 0 or tag.find("gamma") >= 0:
		return "wind_blade"

	match acc_id:
		CharacterStyleData.AccessoryId.FLAME_GAUNTLET, CharacterStyleData.AccessoryId.ADMIRAL_MAGMA:
			return "flame"
		CharacterStyleData.AccessoryId.LIGHTNING_CLAW, CharacterStyleData.AccessoryId.OP_SHANKS, CharacterStyleData.AccessoryId.OP_KAIDO:
			return "lightning_haki"
		CharacterStyleData.AccessoryId.GRAVITY_HAMMER:
			return "lightning_haki" if is_awakened else "ice_prism"
		CharacterStyleData.AccessoryId.WIND_KATANA, CharacterStyleData.AccessoryId.OP_LAW:
			return "wind_blade"
		CharacterStyleData.AccessoryId.LOL_YASUO:
			return "flame" if is_awakened else "wind_blade"
		CharacterStyleData.AccessoryId.ADMIRAL_ICE, CharacterStyleData.AccessoryId.ADMIRAL_LIGHT, CharacterStyleData.AccessoryId.LOL_LUX:
			return "ice_prism"
		CharacterStyleData.AccessoryId.CYBER_BLADE, CharacterStyleData.AccessoryId.LOL_ZED, CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			return "shadow_cyber"
		CharacterStyleData.AccessoryId.LOL_LEESIN:
			return "lightning_haki" if is_awakened else "martial_impact"
		CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			return "flame" if (is_awakened and awakening_stage >= 1) else "martial_impact"
		CharacterStyleData.AccessoryId.RUBBER_FIST, CharacterStyleData.AccessoryId.NARUTO_PAIN:
			return "flame" if (acc_id == CharacterStyleData.AccessoryId.RUBBER_FIST and is_awakened) else "martial_impact"
	return "martial_impact"

static func get_element_palette(element_id: String, tint_override: Color = Color(-1.0, 0.0, 0.0)) -> Dictionary:
	var key := element_id if ELEMENT_PALETTES.has(element_id) else "martial_impact"
	var base: Dictionary = ELEMENT_PALETTES[key].duplicate()
	base["pattern_mode"] = float(base.get("pattern", 0.0))
	if tint_override.r >= 0.0:
		if key == "lightning_haki":
			# Differentiate electric blue/gold (Lightning Claw, Lee Sin Storm Dragon) vs crimson conqueror haki (Shanks, Kaido)
			if tint_override.b > tint_override.r + 0.12:
				base["primary"] = Color(0.30, 0.70, 0.88)
				base["secondary"] = Color(0.32, 0.26, 0.78)
				base["core"] = Color(0.88, 0.92, 0.96)
			elif tint_override.g > tint_override.b + 0.25 and tint_override.r > 0.70:
				base["primary"] = Color(0.92, 0.72, 0.24)
				base["secondary"] = Color(0.28, 0.52, 0.84)
				base["core"] = Color(0.95, 0.90, 0.68)
			else:
				base["primary"] = base["primary"].lerp(tint_override, 0.24)
		elif key == "ice_prism":
			# Golden rainbow prism variant for Kizaru / Lux vs cool frost crystal for Aokiji
			if tint_override.r > 0.72 and tint_override.g > 0.62 and tint_override.b < 0.62:
				base["primary"] = Color(0.92, 0.76, 0.28)
				base["secondary"] = Color(0.64, 0.34, 0.82)
				base["core"] = Color(0.96, 0.90, 0.72)
				base["ink"] = Color(0.14, 0.06, 0.16, 1.0)
				base["smoke_lit"] = Color(0.90, 0.82, 0.56)
				base["smoke_shadow"] = Color(0.42, 0.28, 0.60)
			elif tint_override.r > 0.45 and tint_override.b > 0.75:
				base["primary"] = base["primary"].lerp(tint_override, 0.55)
		elif key == "shadow_cyber":
			if tint_override.r > tint_override.b + 0.10:
				base["primary"] = Color(0.84, 0.22, 0.44)
				base["secondary"] = Color(0.32, 0.09, 0.32)
				base["core"] = Color(0.94, 0.66, 0.78)
		elif key == "wind_blade":
			if tint_override.b > tint_override.g + 0.08:
				base["primary"] = base["primary"].lerp(tint_override, 0.55)
				base["secondary"] = Color(0.10, 0.36, 0.50)
		elif key == "martial_impact":
			base["primary"] = tint_override.lerp(Color(0.90, 0.70, 0.30), 0.32)
			base["secondary"] = tint_override.darkened(0.55)
			base["core"] = tint_override.lerp(Color(0.95, 0.90, 0.74), 0.58)
	return base

static func spawn_punch_thrust_exact(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	color: Color,
	reach_len: float = 2.4,
	half_width: float = 0.85,
	duration: float = 0.18
) -> void:
	# Unit punch cone tip reaches -2.24 * z_scale in spawn_punch_thrust
	var z_s := clampf(reach_len / 2.24, 0.45, 3.2)
	var w_s := clampf(half_width / 0.52, 0.45, 2.8)
	var eff_scale := clampf((z_s + w_s) * 0.5, 0.50, 2.8)
	spawn_punch_thrust(parent, origin, dir, color, eff_scale, duration)

static func _create_elem_atk_entry() -> Dictionary:
	var root := Node3D.new()
	var arc_piv := Node3D.new()
	root.add_child(arc_piv)

	var smat_a := _make_slash_mat(1.18, 8.2)
	var arc_a := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat_a)
	arc_piv.add_child(arc_a)

	var smat_b := _make_slash_mat(1.08, 9.4)
	var arc_b := _make_vfx_mesh(_get_slash_ribbon_mesh(), smat_b)
	arc_piv.add_child(arc_b)

	var emat_core := _make_element_mat(Color.WHITE, Color.BLACK, 1.18, 0.04, 6.2, 0.52)
	emat_core.set_shader_parameter("ribbon_fade", 0.86)
	emat_core.set_shader_parameter("fresnel_power", 1.65)
	var core_cone := _make_vfx_mesh(_get_unit_shock_cone(), emat_core)
	core_cone.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root.add_child(core_cone)

	var cmat := _make_tex_card_mat(TEX_FIRE_BURST, Color.WHITE, Color.BLACK, false, 0.0, 1.22, false, 1.22)
	var elem_card := _make_vfx_mesh(_get_crossed_card_mesh(), cmat)
	root.add_child(elem_card)

	var p_cmat := _make_tex_card_mat(TEX_TWIRL_GALE, Color.WHITE, Color.BLACK, false, 5.0, 1.12, false, 1.18)
	var circle_plane := _make_vfx_mesh(_get_unit_plane(), p_cmat)
	root.add_child(circle_plane)

	var rmat := _make_mix_glow_mat(Color.WHITE, 0.52, 1.16)
	var ring := _make_vfx_mesh(_get_unit_torus_thin(), rmat)
	root.add_child(ring)

	var dmat := _make_mix_glow_mat(Color.WHITE, 0.82, 1.20)
	var debris: Array[MeshInstance3D] = []
	for _i in 4:
		var dm := _make_vfx_mesh(_get_unit_hex_prism(), dmat)
		root.add_child(dm)
		debris.append(dm)

	var pmat := _make_cel_smoke_mat(Color(0.86, 0.83, 0.78), Color(0.48, 0.48, 0.54), Color(0.92, 0.90, 0.86), 0.06)
	var puffs: Array[MeshInstance3D] = []
	for _j in 2:
		var pm := _make_vfx_mesh(_get_unit_sphere(), pmat)
		root.add_child(pm)
		puffs.append(pm)

	return {
		"root": root,
		"arc_piv": arc_piv,
		"arc_a": arc_a,
		"arc_b": arc_b,
		"smat_a": smat_a,
		"smat_b": smat_b,
		"core_cone": core_cone,
		"emat_core": emat_core,
		"elem_card": elem_card,
		"cmat": cmat,
		"circle_plane": circle_plane,
		"p_cmat": p_cmat,
		"ring": ring,
		"rmat": rmat,
		"debris": debris,
		"dmat": dmat,
		"puffs": puffs,
		"pmat": pmat,
	}

static func _create_elem_hit_entry() -> Dictionary:
	var root := Node3D.new()
	var smat_a := _make_starburst_mat(Color.WHITE, 1.22, 0.0)
	var star_a := _make_vfx_mesh(_get_unit_quad(), smat_a)
	root.add_child(star_a)

	var smat_b := _make_starburst_mat(Color.WHITE, 1.12, 0.55)
	var star_b := _make_vfx_mesh(_get_unit_quad(), smat_b)
	root.add_child(star_b)

	var rmat := _make_mix_glow_mat(Color.WHITE, 0.60, 1.18)
	var ring := _make_vfx_mesh(_get_unit_torus_thin(), rmat)
	root.add_child(ring)

	var shmat := _make_mix_glow_mat(Color.WHITE, 0.82, 1.22)
	var shards: Array[MeshInstance3D] = []
	for _i in 5:
		var sh := _make_vfx_mesh(_get_unit_hex_prism(), shmat)
		root.add_child(sh)
		shards.append(sh)

	var pmat := _make_cel_smoke_mat(Color(0.86, 0.83, 0.78), Color(0.48, 0.48, 0.54), Color(0.92, 0.90, 0.86), 0.06)
	var puff := _make_vfx_mesh(_get_unit_sphere(), pmat)
	root.add_child(puff)

	return {
		"root": root,
		"star_a": star_a,
		"smat_a": smat_a,
		"star_b": star_b,
		"smat_b": smat_b,
		"ring": ring,
		"rmat": rmat,
		"shards": shards,
		"shmat": shmat,
		"puff": puff,
		"pmat": pmat,
	}

static func spawn_elemental_attack_vfx(
	parent: Node,
	origin: Vector3,
	dir: Vector3,
	element_id: String,
	reach: float,
	width: float,
	col: Color,
	is_heavy: bool = false,
	center_offset: float = -1.0,
	tilt_deg: float = 14.0,
	duration: float = 0.22
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_SLASH_ARCS", VfxQualityFlags.ENABLE_ANIME_SLASH_ARCS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var d_n := Vector3(dir.x, 0.0, dir.z)
	if d_n.length_squared() < 0.0001:
		d_n = Vector3.FORWARD
	else:
		d_n = d_n.normalized()

	# #10 Anti-Detachment Guard: keep elemental attack arcs tightly anchored near attacker (never 3m off-screen!)
	var eff_radius := clampf(width, 0.55, 1.55)
	var c_off := clampf(center_offset if center_offset >= 0.0 else maxf(0.0, reach - eff_radius), 0.0, 1.05)
	var hit_center := origin + d_n * c_off
	var floor_y := maxf(0.0, origin.y - 0.85) + 0.14

	var entry: Dictionary = _pop_pool_entry(_pool_elem_atk, "root", Callable(VfxHelper, "_create_elem_atk_entry"))
	var root: Node3D = entry["root"]
	var arc_piv: Node3D = entry["arc_piv"]
	var arc_a: MeshInstance3D = entry["arc_a"]
	var arc_b: MeshInstance3D = entry["arc_b"]
	var smat_a: ShaderMaterial = entry["smat_a"]
	var smat_b: ShaderMaterial = entry["smat_b"]
	var core_cone: MeshInstance3D = entry["core_cone"]
	var emat_core: ShaderMaterial = entry["emat_core"]
	var elem_card: MeshInstance3D = entry["elem_card"]
	var cmat: ShaderMaterial = entry["cmat"]
	var circle_plane: MeshInstance3D = entry["circle_plane"]
	var p_cmat: ShaderMaterial = entry["p_cmat"]
	var ring: MeshInstance3D = entry["ring"]
	var rmat: StandardMaterial3D = entry["rmat"]
	var debris: Array = entry["debris"]
	var dmat: StandardMaterial3D = entry["dmat"]
	var puffs: Array = entry["puffs"]
	var pmat: ShaderMaterial = entry["pmat"]

	var pal := get_element_palette(element_id, col)
	var pri: Color = pal["primary"]
	var sec: Color = pal["secondary"]
	var core_c: Color = pal["core"]
	var ink_c: Color = pal["ink"]
	var pat := float(pal["pattern_mode"])

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = hit_center
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE
	root.look_at(hit_center + d_n, Vector3.UP)

	arc_piv.position = Vector3.ZERO
	arc_piv.rotation_degrees = Vector3(0.0, 0.0, tilt_deg)

	smat_a.set_shader_parameter("core_color", pri.lerp(core_c, 0.54))
	smat_a.set_shader_parameter("edge_color", pri)
	smat_a.set_shader_parameter("secondary_color", sec)
	smat_a.set_shader_parameter("use_secondary", 1.0 if pat > 0.5 else 0.0)
	smat_a.set_shader_parameter("pattern_mode", pat)
	smat_a.set_shader_parameter("ink_color", ink_c)
	smat_a.set_shader_parameter("intensity", 1.18 if is_heavy else 1.12)
	smat_a.set_shader_parameter("progress", 0.0)

	smat_b.set_shader_parameter("core_color", pri.lerp(core_c, 0.36))
	smat_b.set_shader_parameter("edge_color", sec)
	smat_b.set_shader_parameter("secondary_color", pri)
	smat_b.set_shader_parameter("use_secondary", 1.0)
	smat_b.set_shader_parameter("pattern_mode", pat)
	smat_b.set_shader_parameter("ink_color", ink_c)
	smat_b.set_shader_parameter("intensity", 1.08)
	smat_b.set_shader_parameter("progress", 0.0)

	# _get_slash_ribbon_mesh outer_r == 1.34 -> arc edge sits strictly at eff_radius (1:1 hitbox match!)
	var arc_end_s := maxf(0.35, eff_radius / 1.34)
	var arc_b_end_s := arc_end_s * (0.98 if (element_id == "shadow_cyber" or element_id == "wind_blade") else 0.90)
	arc_a.visible = true
	arc_b.visible = true
	arc_a.scale = Vector3(arc_end_s * 0.44, 1.0, arc_end_s * 0.44)
	arc_b.scale = Vector3(arc_b_end_s * 0.40, 1.0, arc_b_end_s * 0.40)
	if element_id == "shadow_cyber":
		arc_a.rotation_degrees = Vector3(0.0, -56.0, 28.0)
		arc_b.rotation_degrees = Vector3(0.0, 56.0, -28.0)
	elif element_id == "wind_blade":
		arc_a.rotation_degrees = Vector3(0.0, -64.0, 8.0)
		arc_b.rotation_degrees = Vector3(0.0, 118.0, -14.0)
	else:
		arc_a.rotation_degrees = Vector3(0.0, -54.0, 0.0)
		arc_b.rotation_degrees = Vector3(0.0, -68.0, 16.0 if is_heavy else 10.0)

	# Directional shock cone bounded strictly between attacker waist (+c_off) and front hit rim (-eff_radius)
	var cone_span := clampf(c_off + eff_radius, 0.95, reach)
	var cone_w := clampf(eff_radius * (0.54 if element_id == "martial_impact" else 0.44), 0.35, eff_radius * 0.80)
	var cone_tex := TEX_BEAM_PLASMA
	var card_tex := TEX_MUZZLE_LANCE
	var plane_tex := TEX_SHOCK_RING
	var card_spin := 0.0
	var plane_spin := 3.5
	var card_dark := 0.0
	match element_id:
		"flame":
			cone_tex = TEX_FLAME_RIBBON
			card_tex = TEX_FIRE_BURST
			plane_tex = TEX_SCORCH_RING
		"ice_prism":
			cone_tex = TEX_ICE_FACETS
			card_tex = TEX_ICE_CLUSTER
			plane_tex = TEX_SHOCK_STAR
		"lightning_haki":
			cone_tex = TEX_LIGHTNING_HORIZ
			card_tex = TEX_SPARK_FORK
			plane_tex = TEX_LIGHTNING_HORIZ
		"wind_blade":
			cone_tex = TEX_WIND_BLADES
			card_tex = TEX_TWIRL_GALE
			plane_tex = TEX_TWIRL_VORTEX
			card_spin = 10.5
			plane_spin = 9.0
		"shadow_cyber":
			cone_tex = TEX_AMATERASU_FLAME
			card_tex = TEX_CLAW_SCRATCH
			plane_tex = TEX_MAGIC_CROSS
			card_dark = 1.0
		_:
			cone_tex = TEX_BEAM_PLASMA
			card_tex = TEX_MUZZLE_LANCE
			plane_tex = TEX_SHOCK_RING

	var show_clutter := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)

	emat_core.set_shader_parameter("primary_color", pri)
	emat_core.set_shader_parameter("secondary_color", sec)
	emat_core.set_shader_parameter("pattern_mode", pat)
	emat_core.set_shader_parameter("dissolve", 0.0)
	emat_core.set_shader_parameter("base_alpha", 0.36 if is_heavy else 0.28)
	_bind_tex_path(emat_core, cone_tex)
	core_cone.visible = show_clutter
	core_cone.position = Vector3(0.0, 0.0, c_off - cone_span * 0.35)
	core_cone.scale = Vector3(cone_w * 0.65, cone_span * 0.35, cone_w * 0.65)

	# 3D bespoke silhouette sprite card inside hit volume (gated behind clutter flag)
	elem_card.visible = show_clutter
	elem_card.position = Vector3(0.0, 0.14 if element_id == "ice_prism" else 0.05, -eff_radius * 0.12)
	elem_card.rotation_degrees = Vector3(0.0, 0.0, tilt_deg * 0.5)
	var card_s := eff_radius * (1.58 if is_heavy else 1.28)
	elem_card.scale = Vector3(card_s, card_s, card_s)
	_bind_tex_path(cmat, card_tex)
	cmat.set_shader_parameter("primary_color", Color(0.28, 0.72, 0.96) if element_id == "ice_prism" else (core_c.lerp(pri, 0.52) if card_dark < 0.5 else Color(0.02, 0.01, 0.03)))
	cmat.set_shader_parameter("secondary_color", Color(0.10, 0.30, 0.72) if element_id == "ice_prism" else sec)
	cmat.set_shader_parameter("dark_core", card_dark)
	cmat.set_shader_parameter("spin_speed", card_spin)
	cmat.set_shader_parameter("progress", 0.0)

	# Ground attribute aura sprite card (gated behind clutter flag)
	circle_plane.visible = show_clutter
	circle_plane.position = Vector3(0.0, floor_y - hit_center.y + 0.02, 0.0)
	circle_plane.rotation = Vector3.ZERO
	circle_plane.scale = Vector3(eff_radius * 1.15, 1.0, eff_radius * 1.15)
	_bind_tex_path(p_cmat, plane_tex)
	p_cmat.set_shader_parameter("primary_color", pri)
	p_cmat.set_shader_parameter("secondary_color", sec)
	p_cmat.set_shader_parameter("spin_speed", plane_spin)
	p_cmat.set_shader_parameter("progress", 0.0)

	# Horizontal perimeter ring torus (gated behind clutter flag)
	ring.visible = show_clutter
	ring.position = Vector3(0.0, floor_y - hit_center.y, 0.0)
	ring.rotation = Vector3.ZERO
	ring.scale = Vector3(eff_radius * 0.28, eff_radius * 0.16, eff_radius * 0.28)
	rmat.albedo_color = Color(pri.r, pri.g, pri.b, 0.56)
	rmat.emission = pri

	# 4 attribute debris pieces (gated behind clutter flag)
	dmat.albedo_color = Color(core_c.r, core_c.g, core_c.b, 0.90)
	dmat.emission = pri
	var shard_mesh: Mesh = _get_ice_crystal_shard_mesh(0) if element_id == "ice_prism" else (_get_cached_cyl(0.01, 0.25, 1.0, 6) if element_id == "flame" else _get_spark_streak_mesh())
	var deb_start_pos: Array[Vector3] = []
	var deb_end_pos: Array[Vector3] = []
	var deb_cnt := (4 if is_heavy else 3) if show_clutter else 0
	for i in 4:
		var dm: MeshInstance3D = debris[i]
		if i >= deb_cnt:
			dm.visible = false
			deb_start_pos.append(Vector3.ZERO)
			deb_end_pos.append(Vector3.ZERO)
			continue
		dm.visible = true
		dm.mesh = shard_mesh
		var ang := lerpf(-1.05, 1.05, float(i) / maxf(1.0, float(deb_cnt - 1)))
		var p_s := Vector3(sin(ang) * eff_radius * 0.26, -0.15 + float(i % 2) * 0.22, -cos(ang) * eff_radius * 0.26)
		var r_end := eff_radius * randf_range(0.68, 0.88)
		var y_rise := randf_range(0.38, 0.92) if element_id == "flame" else randf_range(-0.18, 0.44)
		var p_e := Vector3(sin(ang) * r_end, y_rise, -cos(ang) * r_end)
		dm.position = p_s
		deb_start_pos.append(p_s)
		deb_end_pos.append(p_e)
		if element_id == "ice_prism":
			dm.scale = Vector3(0.44, 0.58, 0.44)
			dm.rotation_degrees = Vector3(randf_range(-32, 32), rad_to_deg(ang), randf_range(-32, 32))
		elif element_id == "flame":
			dm.scale = Vector3(0.24, 0.44, 0.24)
			dm.rotation_degrees = Vector3(25.0, rad_to_deg(ang), 18.0)
		elif element_id == "wind_blade" or element_id == "shadow_cyber":
			dm.scale = Vector3(1.15, eff_radius * 0.36, 0.35)
			dm.rotation_degrees = Vector3(90.0, rad_to_deg(ang) + 25.0, 20.0)
		else:
			dm.scale = Vector3(1.15, eff_radius * 0.44, 1.15)
			dm.rotation_degrees = Vector3(84.0, rad_to_deg(ang), 0.0)

	# 2 compact low-profile cel-smoke ground tufts at outer trailing corners (never blocking fighters!)
	pmat.set_shader_parameter("lit_color", pal["smoke_lit"])
	pmat.set_shader_parameter("shadow_color", pal["smoke_shadow"])
	pmat.set_shader_parameter("rim_color", core_c)
	pmat.set_shader_parameter("dissolve", 0.28)
	var puff_starts: Array[Vector3] = []
	var puff_ends: Array[Vector3] = []
	var puff_base_s := clampf(eff_radius * 0.08, 0.11, 0.18)
	var puff_end_s := clampf(eff_radius * 0.13, 0.18, 0.28)
	for j in 2:
		var pm: MeshInstance3D = puffs[j]
		var side := -1.0 if j == 0 else 1.0
		var ps := Vector3(side * eff_radius * 0.46, floor_y - hit_center.y + 0.06, -eff_radius * 0.26)
		var pe := Vector3(side * eff_radius * 0.78, floor_y - hit_center.y + 0.24, -eff_radius * 0.56)
		pm.visible = true
		pm.position = ps
		pm.scale = Vector3(1.15, 0.46, 1.15) * puff_base_s
		puff_starts.append(ps)
		puff_ends.append(pe)

	var dur := maxf(0.14, duration)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(arc_a, "scale", Vector3(arc_end_s, 1.0, arc_end_s), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(arc_b, "scale", Vector3(arc_b_end_s, 1.0, arc_b_end_s), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if element_id == "shadow_cyber":
		tw.tween_property(arc_a, "rotation_degrees:y", 62.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(arc_b, "rotation_degrees:y", -62.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif element_id == "wind_blade":
		tw.tween_property(arc_a, "rotation_degrees:y", 88.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(arc_b, "rotation_degrees:y", -45.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(arc_a, "rotation_degrees:y", 64.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(arc_b, "rotation_degrees:y", 48.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(core_cone, "scale", Vector3(cone_w, cone_span, cone_w), dur * 0.80).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(core_cone, "position:z", c_off - cone_span * 0.5, dur * 0.80).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(elem_card, "scale", Vector3(card_s * 1.24, card_s * 1.24, card_s * 1.24), dur * 0.85).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(circle_plane, "scale", Vector3(eff_radius * 2.0, 1.0, eff_radius * 2.0), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3(eff_radius, eff_radius * 0.08, eff_radius), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur)
	tw.tween_property(dmat, "albedo_color:a", 0.0, dur * 0.65).set_delay(dur * 0.35)
	for i in deb_cnt:
		var dm: MeshInstance3D = debris[i]
		tw.tween_property(dm, "position", deb_end_pos[i], dur * 0.85).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		if element_id == "ice_prism" or element_id == "flame":
			tw.tween_property(dm, "rotation_degrees:y", dm.rotation_degrees.y + 180.0, dur)
	for j in 2:
		var pm: MeshInstance3D = puffs[j]
		tw.tween_property(pm, "position", puff_ends[j], dur)
		tw.tween_property(pm, "scale", Vector3(1.15, 0.46, 1.15) * puff_end_s, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void:
		smat_a.set_shader_parameter("progress", v)
		smat_b.set_shader_parameter("progress", clampf(v * 1.15, 0.0, 1.0))
		emat_core.set_shader_parameter("dissolve", clampf((v - 0.25) / 0.75, 0.0, 1.0))
		cmat.set_shader_parameter("progress", v)
		p_cmat.set_shader_parameter("progress", v)
		pmat.set_shader_parameter("dissolve", lerpf(0.28, 1.0, v))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_elem_atk, entry, 24))

static func spawn_elemental_hit_burst(
	parent: Node,
	hit_pos: Vector3,
	hit_dir: Vector3,
	element_id: String,
	col: Color,
	is_heavy: bool = false,
	is_guard_broken: bool = false
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_HIT_STARBURST", VfxQualityFlags.ENABLE_ANIME_HIT_STARBURST):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var hd := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var entry: Dictionary = _pop_pool_entry(_pool_elem_hit, "root", Callable(VfxHelper, "_create_elem_hit_entry"))
	var root: Node3D = entry["root"]
	var star_a: MeshInstance3D = entry["star_a"]
	var smat_a: ShaderMaterial = entry["smat_a"]
	var star_b: MeshInstance3D = entry["star_b"]
	var smat_b: ShaderMaterial = entry["smat_b"]
	var ring: MeshInstance3D = entry["ring"]
	var rmat: StandardMaterial3D = entry["rmat"]
	var shards: Array = entry["shards"]
	var shmat: StandardMaterial3D = entry["shmat"]
	var puff: MeshInstance3D = entry["puff"]
	var pmat: ShaderMaterial = entry["pmat"]

	var pal := get_element_palette(element_id, Color(1.0, 0.76, 0.22) if is_guard_broken else col)
	var pri: Color = pal["primary"]
	var sec: Color = pal["secondary"]
	var core_c: Color = pal["core"]
	var ink_c: Color = pal["ink"]
	var pat := float(pal["pattern_mode"])

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = hit_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var hit_tex_a := TEX_SHOCK_STAR
	var hit_tex_b := TEX_GLINT_BAR
	var use_tex_only := 0.0
	var b_dark := 0.0
	if is_guard_broken:
		hit_tex_a = TEX_MAGIC_CROSS
		hit_tex_b = TEX_SHOCK_STAR
		use_tex_only = 1.0
	elif element_id == "flame":
		hit_tex_a = TEX_FIRE_BURST
		hit_tex_b = TEX_FLAME_TONGUE
		use_tex_only = 1.0
	elif element_id == "ice_prism":
		hit_tex_a = TEX_ICE_CLUSTER
		hit_tex_b = TEX_STAR_FLARE
		use_tex_only = 1.0
	elif element_id == "lightning_haki":
		hit_tex_a = TEX_SPARK_FORK
		hit_tex_b = TEX_SPARK_RADIAL
		use_tex_only = 1.0
	elif element_id == "wind_blade":
		hit_tex_a = TEX_TWIRL_GALE
		hit_tex_b = TEX_SLASH_ARC
		use_tex_only = 1.0
	elif element_id == "shadow_cyber":
		hit_tex_a = TEX_CLAW_SCRATCH
		hit_tex_b = TEX_AMATERASU_FLAME
		use_tex_only = 1.0
		b_dark = 1.0

	var show_clutter := VfxQualityFlags.is_enabled("ENABLE_CLUTTER_SUBLAYERS", VfxQualityFlags.ENABLE_CLUTTER_SUBLAYERS)
	var star_s := (1.48 if is_guard_broken else (1.18 if is_heavy else 0.84)) * (1.0 if show_clutter else 1.16)
	var spin0 := atan2(hd.y, hd.x)
	if show_clutter:
		_bind_tex_path(smat_a, hit_tex_a)
	else:
		smat_a.set_shader_parameter("use_vfx_tex", 0.0)
	smat_a.set_shader_parameter("primary_color", Color(0.28, 0.74, 0.98) if element_id == "ice_prism" else pri)
	smat_a.set_shader_parameter("secondary_color", sec)
	smat_a.set_shader_parameter("use_secondary", 1.0)
	smat_a.set_shader_parameter("style_mode", pat)
	smat_a.set_shader_parameter("ink_color", ink_c)
	smat_a.set_shader_parameter("intensity", 1.24 if (is_heavy or is_guard_broken) else 1.16)
	smat_a.set_shader_parameter("billboard_mode", 1.0)
	smat_a.set_shader_parameter("tex_only", use_tex_only if show_clutter else 0.0)
	smat_a.set_shader_parameter("alpha_boost", 1.24)
	smat_a.set_shader_parameter("dark_core", 0.0)
	smat_a.set_shader_parameter("progress", 0.0)
	smat_a.set_shader_parameter("spin_angle", spin0)
	star_a.scale = Vector3.ONE * (star_s * 0.38)

	star_b.visible = show_clutter and (is_heavy or is_guard_broken or use_tex_only > 0.5)
	_bind_tex_path(smat_b, hit_tex_b)
	smat_b.set_shader_parameter("primary_color", Color(0.02, 0.01, 0.03) if b_dark > 0.5 else sec)
	smat_b.set_shader_parameter("secondary_color", sec if b_dark > 0.5 else core_c)
	smat_b.set_shader_parameter("use_secondary", 1.0)
	smat_b.set_shader_parameter("style_mode", pat)
	smat_b.set_shader_parameter("ink_color", ink_c)
	smat_b.set_shader_parameter("billboard_mode", 1.0)
	smat_b.set_shader_parameter("tex_only", 1.0 if use_tex_only > 0.5 or is_heavy else 0.0)
	smat_b.set_shader_parameter("alpha_boost", 1.22)
	smat_b.set_shader_parameter("dark_core", b_dark)
	smat_b.set_shader_parameter("progress", 0.0)
	smat_b.set_shader_parameter("spin_angle", spin0 + 0.78)
	star_b.scale = Vector3.ONE * (star_s * 0.26)

	ring.visible = show_clutter
	var ring_end := 1.55 if is_guard_broken else (1.20 if is_heavy else 0.85)
	if absf(hd.dot(Vector3.UP)) > 0.96:
		ring.basis = Basis.IDENTITY
	else:
		ring.basis = Basis(Quaternion(Vector3.UP, hd))
	ring.scale = Vector3(ring_end * 0.28, ring_end * 0.20, ring_end * 0.28)
	rmat.albedo_color = Color(pri.r, pri.g, pri.b, 0.84)
	rmat.emission = pri

	shmat.albedo_color = Color(core_c.r, core_c.g, core_c.b, 0.90)
	shmat.emission = pri
	var shard_mesh: Mesh = _get_ice_crystal_shard_mesh(2) if element_id == "ice_prism" else (_get_cached_cyl(0.01, 0.25, 1.0, 6) if element_id == "flame" else _get_spark_streak_mesh())
	var basis_up := Vector3.UP if absf(hd.y) < 0.92 else Vector3.RIGHT
	var tangent := hd.cross(basis_up).normalized()
	var bitangent := hd.cross(tangent).normalized()
	var sh_cnt := (5 if (is_heavy or is_guard_broken) else 3) if show_clutter else 0
	var sh_ends: Array[Vector3] = []
	for i in 5:
		var sh: MeshInstance3D = shards[i]
		if i >= sh_cnt:
			sh.visible = false
			sh_ends.append(Vector3.ZERO)
			continue
		sh.visible = true
		sh.mesh = shard_mesh
		sh.position = Vector3.ZERO
		var a := (TAU * float(i) / float(sh_cnt)) + randf_range(-0.22, 0.22)
		var radial := tangent * cos(a) + bitangent * sin(a)
		var sdir := (hd * randf_range(0.55, 1.15) + radial * randf_range(0.45, 0.95)).normalized()
		var dist := randf_range(0.75, 1.38 if is_heavy else 0.95)
		sh_ends.append(sdir * dist)
		sh.look_at(hit_pos + sdir, basis_up)
		sh.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		if element_id == "ice_prism":
			sh.scale = Vector3(0.46, 0.44, 0.46)
		elif element_id == "flame":
			sh.scale = Vector3(0.22, 0.34, 0.22)
		else:
			sh.scale = Vector3(0.85, randf_range(0.28, 0.56), 0.85)

	pmat.set_shader_parameter("lit_color", pal["smoke_lit"])
	pmat.set_shader_parameter("shadow_color", pal["smoke_shadow"])
	pmat.set_shader_parameter("rim_color", core_c)
	pmat.set_shader_parameter("dissolve", 0.26)
	puff.visible = true
	puff.position = -hd * 0.14
	puff.scale = Vector3(1.1, 0.55, 1.1) * (0.14 if is_heavy else 0.10)

	var dur := 0.26 if is_guard_broken else (0.22 if is_heavy else 0.16)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.set_parallel(true)
	tw.tween_property(star_a, "scale", Vector3.ONE * star_s, dur * 0.45).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if star_b.visible:
		tw.tween_property(star_b, "scale", Vector3.ONE * (star_s * 0.84), dur * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector3(ring_end, ring_end * 0.10, ring_end), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur)
	tw.tween_property(shmat, "albedo_color:a", 0.0, dur * 0.60).set_delay(dur * 0.40)
	for i in sh_cnt:
		var sh: MeshInstance3D = shards[i]
		tw.tween_property(sh, "position", sh_ends[i], dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(puff, "position", -hd * 0.28 + Vector3(0.0, 0.24, 0.0), dur)
	tw.tween_property(puff, "scale", Vector3(1.1, 0.55, 1.1) * (0.24 if is_heavy else 0.16), dur)
	tw.tween_method(func(v: float) -> void:
		smat_a.set_shader_parameter("progress", v)
		smat_a.set_shader_parameter("spin_angle", spin0 + v * 0.32)
		if star_b.visible:
			smat_b.set_shader_parameter("progress", clampf(v * 1.18, 0.0, 1.0))
		pmat.set_shader_parameter("dissolve", lerpf(0.26, 1.0, v))
	, 0.0, 1.0, dur)
	tw.chain().tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_elem_hit, entry, 24))


# ==============================================================================
# Wave 20: Unmistakable Core Readability VFX (Air-Launch Vortex, Ground-Slam Crater, Bounce Ring)
# ==============================================================================

static func spawn_rising_launch_vortex(parent: Node, world_pos: Vector3, color: Color = Color(0.24, 0.94, 1.0), scale_mult: float = 1.0) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_RISING_LAUNCH_BEAM", VfxQualityFlags.ENABLE_RISING_LAUNCH_BEAM):
		return
	if not is_instance_valid(parent):
		return
	# #10 Restraint Overhaul: removed vertical opaque 3.2m floor cylinder ("blue ice-spike" artifact);
	# use 2 sleek razor-thin rising wind rings + 4 upward air-shear streaks hugging the launch arc!
	var floor_p := Vector3(world_pos.x, maxf(world_pos.y, 0.05), world_pos.z)
	var sc := clampf(scale_mult, 0.65, 1.35)
	var root := Node3D.new()
	root.name = "RisingLaunchVortex"
	parent.add_child(root)
	root.global_position = floor_p

	var ring_mat := _make_mix_glow_mat(color.lightened(0.18), 0.56, 1.18)
	var torus := _get_unit_torus_thin()
	var rings: Array[MeshInstance3D] = []
	for ri in 2:
		var rmi := _make_vfx_mesh(torus, ring_mat)
		var y0 := (0.14 + float(ri) * 0.36) * sc
		var s0 := (0.46 + float(ri) * 0.14) * sc
		rmi.position = Vector3(0.0, y0, 0.0)
		rmi.rotation_degrees = Vector3(0.0, float(ri) * 55.0, 10.0 if ri == 0 else -10.0)
		rmi.scale = Vector3(s0, 0.08, s0)
		root.add_child(rmi)
		rings.append(rmi)

	# #10 Restraint Polish: sleek 2 hollow rising wind rings strictly inheriting caller `color` (ZERO vertical needle spikes!)
	var dur := 0.22
	var tw := root.create_tween()
	tw.set_parallel(true)
	for ri in rings.size():
		var rmi := rings[ri]
		var y_end := (1.28 + float(ri) * 0.44) * sc
		var s_end := (0.84 + float(ri) * 0.16) * sc
		tw.tween_property(rmi, "position:y", y_end, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(rmi, "rotation_degrees:y", rmi.rotation_degrees.y + 180.0, dur)
		tw.tween_property(rmi, "scale", Vector3(s_end, 0.04, s_end), dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, dur * 0.72).set_delay(dur * 0.28)
	tw.chain().tween_callback(root.queue_free)


const GROUND_SLAM_MAX_SHARDS := 12

static func _create_ground_slam_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "GroundSlamImpactPooled"

	# 1) Crisp cel-shaded radial ground crack decal strictly on the floor
	var crack_mat := ShaderMaterial.new()
	crack_mat.shader = GROUND_DECAL_SHADER
	crack_mat.set_shader_parameter("decal_mode", 5)
	crack_mat.set_shader_parameter("primary_color", Color(1.0, 0.56, 0.18, 1.0))
	crack_mat.set_shader_parameter("secondary_color", Color(0.08, 0.05, 0.07, 1.0))
	crack_mat.set_shader_parameter("progress", 0.0)
	crack_mat.set_shader_parameter("fade", 1.0)
	crack_mat.set_shader_parameter("intensity", 1.45)
	_bind_tex_path(crack_mat, TEX_GROUND_CRACK)
	var crack := _make_vfx_mesh(_get_unit_plane(), crack_mat)
	crack.position = Vector3(0.0, 0.015, 0.0)
	root.add_child(crack)

	# 2) Double expanding floor shockwave rings (outer archetype ring + inner hot ivory ring)
	var outer_ring_mat := _make_mix_glow_mat(Color(1.0, 0.58, 0.20), 0.84, 1.24)
	var ring_outer := _make_vfx_mesh(_get_unit_torus_thin(), outer_ring_mat)
	ring_outer.position = Vector3(0.0, 0.045, 0.0)
	root.add_child(ring_outer)

	var inner_ring_mat := _make_mix_glow_mat(Color(1.0, 0.96, 0.86), 0.88, 1.28)
	var ring_inner := _make_vfx_mesh(_get_cached_torus(0.93, 1.0, 22, 6), inner_ring_mat)
	ring_inner.position = Vector3(0.0, 0.055, 0.0)
	root.add_child(ring_inner)

	# 3) 12 upward-arcing cel stone shards & bright impact sparks (real parabolic fountain!)
	var rock_mat := _make_non_neon_hit_mat(Color(0.24, 0.20, 0.22), 0.94, 1, 0.95)
	var spark_mat := _make_mix_glow_mat(Color(1.0, 0.82, 0.34), 0.94, 1.28)
	var rock_mesh := _get_unit_hex_prism()
	var spark_mesh := _get_spark_streak_mesh()
	var shards: Array[MeshInstance3D] = []
	var shard_is_spark: PackedByteArray = PackedByteArray()
	for i in GROUND_SLAM_MAX_SHARDS:
		var is_spk := (i % 2 == 1)
		var smi := _make_vfx_mesh(spark_mesh if is_spk else rock_mesh, spark_mat if is_spk else rock_mat)
		root.add_child(smi)
		shards.append(smi)
		shard_is_spark.append(1 if is_spk else 0)

	return {
		"root": root,
		"crack": crack,
		"crack_mat": crack_mat,
		"ring_outer": ring_outer,
		"outer_ring_mat": outer_ring_mat,
		"ring_inner": ring_inner,
		"inner_ring_mat": inner_ring_mat,
		"rock_mat": rock_mat,
		"spark_mat": spark_mat,
		"shards": shards,
		"shard_is_spark": shard_is_spark,
		"shard_vels": [],
		"shard_starts": [],
		"shard_scales": PackedFloat32Array(),
		"shard_spins": [],
		"shard_count": GROUND_SLAM_MAX_SHARDS,
		"crack_r": 1.35,
		"ring_end_r": 1.55,
		"dur": 0.42,
	}

static func _tick_ground_slam(v: float, entry: Dictionary) -> void:
	var dur := maxf(0.16, float(entry["dur"]))
	var t_sec := v * dur

	# Radial floor crack pops open fast in first 12% of lifetime, then holds & fades cleanly
	var crack: MeshInstance3D = entry["crack"]
	var crack_mat: ShaderMaterial = entry["crack_mat"]
	var crack_r := float(entry["crack_r"])
	var pop_c := 1.0 - pow(1.0 - clampf(v / 0.14, 0.0, 1.0), 3.0)
	var c_scale := lerpf(crack_r * 0.48, crack_r * 2.0, pop_c)
	crack.scale = Vector3(c_scale, 1.0, c_scale)
	crack_mat.set_shader_parameter("progress", clampf((v - 0.35) / 0.65, 0.0, 1.0))
	crack_mat.set_shader_parameter("fade", 1.0 - smoothstep(0.62, 1.0, v))

	# Expanding floor shockwave rings
	var ring_t := clampf(v / 0.56, 0.0, 1.0)
	var ease_r := 1.0 - pow(1.0 - ring_t, 3.2)
	var end_r := float(entry["ring_end_r"])
	var ring_outer: MeshInstance3D = entry["ring_outer"]
	var ring_inner: MeshInstance3D = entry["ring_inner"]
	var r_out := lerpf(end_r * 0.22, end_r, ease_r)
	var r_in := lerpf(end_r * 0.16, end_r * 0.72, ease_r)
	ring_outer.scale = Vector3(r_out, lerpf(0.09, 0.018, ring_t), r_out)
	ring_inner.scale = Vector3(r_in, lerpf(0.06, 0.012, ring_t), r_in)
	(entry["outer_ring_mat"] as StandardMaterial3D).albedo_color.a = 0.84 * (1.0 - smoothstep(0.18, 1.0, ring_t))
	(entry["inner_ring_mat"] as StandardMaterial3D).albedo_color.a = 0.88 * (1.0 - smoothstep(0.12, 0.86, ring_t))

	# Parabolic fountain of cel rock shards & impact sparks
	var shards: Array = entry["shards"]
	var shard_is_spark: PackedByteArray = entry["shard_is_spark"]
	var shard_vels: Array = entry["shard_vels"]
	var shard_starts: Array = entry["shard_starts"]
	var shard_scales: PackedFloat32Array = entry["shard_scales"]
	var shard_spins: Array = entry["shard_spins"]
	var scnt := int(entry["shard_count"])
	var grav := -16.5
	var drag := 2.4
	var drag_int := (1.0 - exp(-drag * t_sec)) / drag
	for i in scnt:
		var smi: MeshInstance3D = shards[i]
		var v0: Vector3 = shard_vels[i]
		var p0: Vector3 = shard_starts[i]
		var pos := p0 + v0 * drag_int
		pos.y = maxf(0.04, p0.y + v0.y * t_sec + 0.5 * grav * t_sec * t_sec)
		smi.position = pos
		var bs := shard_scales[i]
		if shard_is_spark[i] == 1:
			var vel_now := Vector3(v0.x * exp(-drag * t_sec), v0.y + grav * t_sec, v0.z * exp(-drag * t_sec))
			if vel_now.length_squared() > 0.01:
				var vn := vel_now.normalized()
				var up_v := Vector3.UP if absf(vn.y) < 0.92 else Vector3.RIGHT
				smi.look_at((entry["root"] as Node3D).global_position + pos + vn, up_v)
				smi.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
			var spk_fade := 1.0 - clampf(v / 0.65, 0.0, 1.0)
			smi.scale = Vector3(bs * lerpf(1.15, 0.25, v), bs * lerpf(0.42, 0.10, v), bs * lerpf(1.15, 0.25, v)) * maxf(spk_fade, 0.01)
		else:
			var sp_rot: Vector3 = shard_spins[i]
			smi.rotation_degrees = sp_rot * (1.0 + v * 2.4)
			var rk_scl := bs * (1.0 - smoothstep(0.62, 1.0, v) * 0.72)
			smi.scale = Vector3(rk_scl * 0.44, rk_scl * 0.30, rk_scl * 0.48)

	(entry["rock_mat"] as StandardMaterial3D).albedo_color.a = 0.94 * (1.0 - smoothstep(0.64, 1.0, v))
	(entry["spark_mat"] as StandardMaterial3D).albedo_color.a = 0.94 * (1.0 - smoothstep(0.24, 0.74, v))

## Strictly floor-locked cel-shaded ground slam impact (100% parked pool):
## Supports BOTH new signature:
##   spawn_ground_slam_impact(parent, exact_floor_impact_pos, fx_color, scale_mult)
## AND legacy 6-arg signature:
##   spawn_ground_slam_impact(parent, world_pos, facing_dir, color, radius, is_heavy)
static func spawn_ground_slam_impact(
	parent: Node,
	exact_floor_impact_pos: Vector3,
	facing_dir_or_color: Variant = Vector3.FORWARD,
	color_or_scale: Variant = Color(1.0, 0.52, 0.16),
	radius: float = 1.45,
	is_heavy: bool = true
) -> void:
	if not is_instance_valid(parent) or not exact_floor_impact_pos.is_finite():
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var fx_color := Color(1.0, 0.52, 0.16)
	var scale_mult := 1.0
	var heavy := is_heavy
	if facing_dir_or_color is Color:
		fx_color = facing_dir_or_color as Color
		if color_or_scale is float or color_or_scale is int:
			scale_mult = clampf(float(color_or_scale), 0.55, 1.85)
		heavy = scale_mult >= 0.95
	else:
		if color_or_scale is Color:
			fx_color = color_or_scale as Color
		scale_mult = clampf(radius / 1.45, 0.62, 1.65)

	var floor_p := Vector3(exact_floor_impact_pos.x, clampf(exact_floor_impact_pos.y, 0.02, 0.06), exact_floor_impact_pos.z)
	var entry: Dictionary = _pop_pool_entry(_pool_ground_slam, "root", Callable(VfxHelper, "_create_ground_slam_entry"))
	var root: Node3D = entry["root"]
	var crack: MeshInstance3D = entry["crack"]
	var crack_mat: ShaderMaterial = entry["crack_mat"]
	var outer_ring_mat: StandardMaterial3D = entry["outer_ring_mat"]
	var inner_ring_mat: StandardMaterial3D = entry["inner_ring_mat"]
	var rock_mat: StandardMaterial3D = entry["rock_mat"]
	var spark_mat: StandardMaterial3D = entry["spark_mat"]
	var shards: Array = entry["shards"]
	var shard_is_spark: PackedByteArray = entry["shard_is_spark"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = floor_p
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var crack_r := clampf(1.08 * scale_mult, 0.72, 1.72)
	var ring_end_r := clampf(1.38 * scale_mult, 0.88, 2.05)
	entry["crack_r"] = crack_r
	entry["ring_end_r"] = ring_end_r

	crack.rotation = Vector3(0.0, randf_range(-PI, PI), 0.0)
	crack_mat.set_shader_parameter("primary_color", Color(fx_color.r, fx_color.g, fx_color.b, 1.0))
	crack_mat.set_shader_parameter("secondary_color", Color(0.08, 0.05, 0.07, 1.0))
	crack_mat.set_shader_parameter("progress", 0.0)
	crack_mat.set_shader_parameter("fade", 1.0)

	var ring_col := fx_color.lightened(0.14)
	outer_ring_mat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, 0.84)
	outer_ring_mat.emission = ring_col
	var hot_col := fx_color.lerp(Color(1.0, 0.97, 0.88), 0.76)
	inner_ring_mat.albedo_color = Color(hot_col.r, hot_col.g, hot_col.b, 0.88)
	inner_ring_mat.emission = hot_col
	rock_mat.albedo_color = Color(0.42, 0.35, 0.28, 0.92)
	spark_mat.albedo_color = Color(hot_col.r, hot_col.g, hot_col.b, 0.94)
	spark_mat.emission = ring_col

	var scnt := GROUND_SLAM_MAX_SHARDS if heavy else 8
	entry["shard_count"] = scnt
	var shard_vels: Array = []
	var shard_starts: Array = []
	var shard_scales := PackedFloat32Array()
	var shard_spins: Array = []
	var base_ang := randf() * TAU
	for i in GROUND_SLAM_MAX_SHARDS:
		var smi: MeshInstance3D = shards[i]
		if i >= scnt:
			smi.visible = false
			continue
		smi.visible = true
		var ang := base_ang + (TAU * float(i) / float(scnt)) + randf_range(-0.22, 0.22)
		var out_dir := Vector3(cos(ang), 0.0, sin(ang))
		var p0 := out_dir * (0.14 * scale_mult) + Vector3(0.0, 0.06, 0.0)
		var is_spk := (shard_is_spark[i] == 1)
		var horiz_spd := randf_range(3.2, 5.8) * scale_mult if is_spk else randf_range(1.9, 3.8) * scale_mult
		var vert_spd := randf_range(4.2, 6.8) * scale_mult if is_spk else randf_range(3.4, 5.4) * scale_mult
		shard_starts.append(p0)
		shard_vels.append(out_dir * horiz_spd + Vector3(0.0, vert_spd, 0.0))
		shard_scales.append(randf_range(0.85, 1.35) * scale_mult if is_spk else randf_range(0.32, 0.56) * scale_mult)
		shard_spins.append(Vector3(randf_range(-160.0, 160.0), randf_range(-160.0, 160.0), randf_range(-160.0, 160.0)))
		smi.position = p0
	entry["shard_vels"] = shard_vels
	entry["shard_starts"] = shard_starts
	entry["shard_scales"] = shard_scales
	entry["shard_spins"] = shard_spins

	var dur := 0.44 if heavy else 0.34
	entry["dur"] = dur
	_tick_ground_slam(0.0, entry)
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_ground_slam").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_ground_slam, entry, 16))


static func sanitize_hit_confirm_color(col: Color) -> Color:
	var c := Color(
		clampf(col.r, 0.0, 1.0),
		clampf(col.g, 0.0, 1.0),
		clampf(col.b, 0.0, 1.0),
		clampf(col.a, 0.0, 1.0)
	)
	var h := c.h
	var s := c.s
	var v := c.v
	# Suppress neon hue zones (lime/green, neon cyan, neon magenta/violet) when saturated
	var is_neon_hue := (h >= 0.19 and h <= 0.57) or (h >= 0.72 and h <= 0.96)
	if s > 0.22 and is_neon_hue:
		c = c.lerp(HIT_CONFIRM_AMBER, 0.80)
		h = c.h
		s = c.s
		v = c.v
	# Cap saturation & chromatic luminance so fluorescent orange/red/yellow never blooms neon
	s = minf(s, 0.68)
	if s > 0.35:
		v = minf(v, 0.86)
	if s * v > 0.55:
		s = minf(s, 0.55 / maxf(v, 0.01))
	return Color.from_hsv(h, s, v, c.a)


static func _make_non_neon_hit_mat(
	col: Color,
	alpha: float,
	render_prio: int = 1,
	max_em_cap: float = 1.00
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.emission_enabled = false
	mat.emission_energy_multiplier = minf(max_em_cap, 1.10)
	mat.render_priority = render_prio
	mat.albedo_color = Color(col.r, col.g, col.b, clampf(alpha, 0.0, 1.0))
	return mat


static func _orient_basis_from_up(normal: Vector3) -> Basis:
	var n := normal.normalized() if normal.length_squared() > 0.0001 else Vector3.UP
	if n.dot(Vector3.UP) > 0.995:
		return Basis.IDENTITY
	if n.dot(Vector3.UP) < -0.995:
		return Basis(Vector3.RIGHT, PI)
	return Basis(Quaternion(Vector3.UP, n))


static func _get_hit_confirm_cross_mesh() -> ArrayMesh:
	if _hit_confirm_cross_cache != null:
		return _hit_confirm_cross_cache
	# 3 orthogonal razor-sharp 4-point concave diamond star planes (zero sphere/cloud look!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var waist := 0.145
	var ring_2d: Array[Vector2] = [
		Vector2(1.0, 0.0), Vector2(waist, waist),
		Vector2(0.0, 1.0), Vector2(-waist, waist),
		Vector2(-1.0, 0.0), Vector2(-waist, -waist),
		Vector2(0.0, -1.0), Vector2(waist, -waist),
	]
	var plane_axes: Array = [
		[Vector3.RIGHT, Vector3.UP],
		[Vector3.UP, Vector3.FORWARD],
		[Vector3.RIGHT, Vector3.FORWARD],
	]
	for axes in plane_axes:
		var ax_u: Vector3 = axes[0]
		var ax_v: Vector3 = axes[1]
		for i in 8:
			var p0 := ring_2d[i]
			var p1 := ring_2d[(i + 1) % 8]
			var v0 := ax_u * p0.x + ax_v * p0.y
			var v1 := ax_u * p1.x + ax_v * p1.y
			st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(Vector3.ZERO)
			st.set_uv(Vector2(p0.x * 0.5 + 0.5, p0.y * 0.5 + 0.5)); st.add_vertex(v0)
			st.set_uv(Vector2(p1.x * 0.5 + 0.5, p1.y * 0.5 + 0.5)); st.add_vertex(v1)
	st.generate_normals()
	_hit_confirm_cross_cache = st.commit()
	return _hit_confirm_cross_cache


static func _get_guard_hex_ring_mesh() -> TorusMesh:
	if _guard_hex_ring_cache == null:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.87
		tm.outer_radius = 1.0
		tm.rings = 6
		tm.ring_segments = 6
		_guard_hex_ring_cache = tm
	return _guard_hex_ring_cache


static func _create_bounce_ring_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "BounceLandingShockwave"

	var outer_mat := _make_non_neon_hit_mat(BOUNCE_RING_TERRACOTTA, 0.64, 1, 1.00)
	var ring_outer := _make_vfx_mesh(_get_unit_torus_thin(), outer_mat)
	root.add_child(ring_outer)

	var inner_mat := _make_non_neon_hit_mat(BOUNCE_RING_IVORY, 0.60, 2, 1.00)
	var ring_inner := _make_vfx_mesh(_get_cached_torus(0.94, 1.0, 24, 6), inner_mat)
	ring_inner.position = Vector3(0.0, 0.014, 0.0)
	root.add_child(ring_inner)

	var streak_ivory_mat := _make_non_neon_hit_mat(BOUNCE_RING_IVORY, 0.78, 2, 1.00)
	var streak_ink_mat := _make_non_neon_hit_mat(HIT_CONFIRM_SUMI_INK, 0.72, 1, 0.90)
	var streak_mesh := _get_spark_streak_mesh()
	var pivots: Array[Node3D] = []
	var streaks: Array[MeshInstance3D] = []
	for i in 6:
		var piv := Node3D.new()
		var sm := _make_vfx_mesh(streak_mesh, streak_ivory_mat if (i % 2 == 0) else streak_ink_mat)
		sm.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		piv.add_child(sm)
		root.add_child(piv)
		pivots.append(piv)
		streaks.append(sm)

	return {
		"root": root,
		"ring_outer": ring_outer,
		"ring_inner": ring_inner,
		"outer_mat": outer_mat,
		"inner_mat": inner_mat,
		"streak_ivory_mat": streak_ivory_mat,
		"streak_ink_mat": streak_ink_mat,
		"pivots": pivots,
		"streaks": streaks,
		"dirs": [],
		"dists": PackedFloat32Array(),
		"end_r": 1.25,
	}


static func _tick_bounce_ring(v: float, entry: Dictionary) -> void:
	var ease_r := 1.0 - pow(1.0 - v, 3.0)
	var end_r := float(entry["end_r"])
	var cur_outer := lerpf(end_r * 0.22, end_r, ease_r)
	var cur_inner := lerpf(end_r * 0.16, end_r * 0.66, ease_r)

	var ring_outer: MeshInstance3D = entry["ring_outer"]
	ring_outer.scale = Vector3(cur_outer, lerpf(0.052, 0.014, v), cur_outer)
	var ring_inner: MeshInstance3D = entry["ring_inner"]
	ring_inner.scale = Vector3(cur_inner, lerpf(0.042, 0.012, v), cur_inner)

	var fade := 1.0 - smoothstep(0.18, 1.0, v)
	(entry["outer_mat"] as StandardMaterial3D).albedo_color.a = 0.64 * fade
	(entry["inner_mat"] as StandardMaterial3D).albedo_color.a = 0.60 * (1.0 - smoothstep(0.10, 0.90, v))

	var ease_spk := 1.0 - pow(1.0 - v, 3.2)
	var cur_len := lerpf(end_r * 0.34, end_r * 0.10, v)
	var cross_w := lerpf(0.95, 0.22, v)
	var pivots: Array = entry["pivots"]
	var streaks: Array = entry["streaks"]
	var dirs: Array = entry["dirs"]
	var dists: PackedFloat32Array = entry["dists"]
	for i in pivots.size():
		var piv: Node3D = pivots[i]
		var sm: MeshInstance3D = streaks[i]
		var cur_tip := lerpf(end_r * 0.26, dists[i], ease_spk)
		piv.position = (dirs[i] as Vector3) * maxf(0.06, cur_tip - 0.5 * cur_len) + Vector3(0.0, 0.025, 0.0)
		sm.scale = Vector3(cross_w, cur_len, cross_w)
	var spk_fade := 1.0 - smoothstep(0.14, 0.95, v)
	(entry["streak_ivory_mat"] as StandardMaterial3D).albedo_color.a = 0.76 * spk_fade
	(entry["streak_ink_mat"] as StandardMaterial3D).albedo_color.a = 0.68 * spk_fade


static func spawn_bounce_ring(
	parent: Node,
	world_pos: Vector3,
	color: Color = BOUNCE_RING_TERRACOTTA,
	radius: float = 0.95
) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_ANIME_GROUND_DECALS", VfxQualityFlags.ENABLE_ANIME_GROUND_DECALS):
		return
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var clamped_r := clampf(radius, 0.80, 1.10)
	var entry: Dictionary = _pop_pool_entry(_pool_bounce_ring, "root", Callable(VfxHelper, "_create_bounce_ring_entry"))
	var root: Node3D = entry["root"]
	var ring_outer: MeshInstance3D = entry["ring_outer"]
	var ring_inner: MeshInstance3D = entry["ring_inner"]
	var outer_mat: StandardMaterial3D = entry["outer_mat"]
	var inner_mat: StandardMaterial3D = entry["inner_mat"]
	var pivots: Array = entry["pivots"]

	_attach_or_show_pooled(root, parent, entry)
	var floor_y := maxf(world_pos.y, 0.0)
	root.global_position = Vector3(world_pos.x, floor_y + 0.04, world_pos.z)
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var safe_c := sanitize_hit_confirm_color(color)
	var outer_col := BOUNCE_RING_TERRACOTTA.lerp(safe_c, 0.25)
	outer_mat.albedo_color = Color(outer_col.r, outer_col.g, outer_col.b, 0.64)
	inner_mat.albedo_color = Color(BOUNCE_RING_IVORY.r, BOUNCE_RING_IVORY.g, BOUNCE_RING_IVORY.b, 0.60)

	entry["end_r"] = clamped_r
	ring_outer.scale = Vector3(clamped_r * 0.22, 0.065, clamped_r * 0.22)
	ring_inner.scale = Vector3(clamped_r * 0.16, 0.050, clamped_r * 0.16)

	var dirs: Array = []
	var dists := PackedFloat32Array()
	var base_ang := randf() * TAU
	for i in pivots.size():
		var piv: Node3D = pivots[i]
		var ang := base_ang + (TAU * float(i) / float(pivots.size())) + randf_range(-0.18, 0.18)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		piv.position = Vector3(0.0, 0.025, 0.0)
		piv.scale = Vector3.ONE
		piv.look_at(root.global_position + Vector3(0.0, 0.025, 0.0) + dir, Vector3.UP)
		dirs.append(dir)
		dists.append(clamped_r * randf_range(0.84, 0.98))
	entry["dirs"] = dirs
	entry["dists"] = dists

	root.set_meta("vfx_confirm_kind", "bounce_ring")
	root.set_meta("vfx_bounce_radius_m", clamped_r)
	root.set_meta("vfx_is_non_neon", true)
	root.set_meta("vfx_max_emission", 1.00)

	var dur := 0.24
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_bounce_ring").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_bounce_ring, entry, 16))


# ==============================================================================
# Wave 3.3B + W36A: Precision Non-Neon Fighting Hit-Confirm, Guard-Confirm & Air Whip
# Tight fist-scale martial readability (Light 0.18~0.22m, Heavy 0.26~0.34m, Guard 0.22~0.26m)
# ==============================================================================

static func _get_martial_whip_ribbon_mesh() -> ArrayMesh:
	if _martial_whip_ribbon_cache != null:
		return _martial_whip_ribbon_cache
	# Razor-thin 18-segment crescent air-shear ribbon (outer_r=1.0, inner_r=0.86 -> >80% thinner than elemental slash!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 18
	var inner_r := 0.86
	var outer_r := 1.00
	var half_arc := deg_to_rad(38.0)
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(-half_arc, half_arc, t0)
		var a1 := lerpf(-half_arc, half_arc, t1)
		var pinch0 := sin(t0 * PI)
		var pinch1 := sin(t1 * PI)
		var r_in0 := lerpf(outer_r, inner_r, pinch0)
		var r_in1 := lerpf(outer_r, inner_r, pinch1)

		var p0_in := Vector3(sin(a0) * r_in0, 0.0, -cos(a0) * r_in0)
		var p0_out := Vector3(sin(a0) * outer_r, 0.0, -cos(a0) * outer_r)
		var p1_in := Vector3(sin(a1) * r_in1, 0.0, -cos(a1) * r_in1)
		var p1_out := Vector3(sin(a1) * outer_r, 0.0, -cos(a1) * outer_r)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(t0, 1.0)); st.add_vertex(p0_out)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_out)

		st.set_uv(Vector2(t0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(t1, 1.0)); st.add_vertex(p1_out)
		st.set_uv(Vector2(t1, 0.0)); st.add_vertex(p1_in)
	st.generate_normals()
	_martial_whip_ribbon_cache = st.commit()
	return _martial_whip_ribbon_cache


static func _create_martial_contact_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "MartialContactImpact"

	# 1) Tight sharp 3D crossed diamond spark core (NO round ball/cloud!)
	var core_mat := _make_non_neon_hit_mat(HIT_CONFIRM_CORE_IVORY, 0.96, 3, 1.08)
	var core := _make_vfx_mesh(_get_hit_confirm_cross_mesh(), core_mat)
	root.add_child(core)

	# 2) Crisp primary contact ring (sleek non-neon amber/terracotta)
	var ring_mat := _make_non_neon_hit_mat(HIT_CONFIRM_AMBER, 0.74, 2, 1.06)
	var ring := _make_vfx_mesh(_get_cached_torus(0.89, 1.0, 24, 6), ring_mat)
	root.add_child(ring)

	# 3) Heavy-only thin outer shockwave ring
	var shock_mat := _make_non_neon_hit_mat(HIT_CONFIRM_TERRACOTTA, 0.68, 2, 1.05)
	var ring_shock := _make_vfx_mesh(_get_cached_torus(0.93, 1.0, 24, 6), shock_mat)
	ring_shock.visible = false
	root.add_child(ring_shock)

	# 4) 6 radial sharp spark needles (2 warm ivory core needles + 4 amber/terracotta needles)
	var ivory_line_mat := _make_non_neon_hit_mat(HIT_CONFIRM_CORE_IVORY, 0.94, 3, 1.08)
	var amber_line_mat := _make_non_neon_hit_mat(HIT_CONFIRM_AMBER, 0.90, 2, 1.06)
	var pivots: Array[Node3D] = []
	var streaks: Array[MeshInstance3D] = []
	var streak_mesh := _get_spark_streak_mesh()
	for i in 6:
		var piv := Node3D.new()
		var sm := _make_vfx_mesh(streak_mesh, ivory_line_mat if i < 2 else amber_line_mat)
		sm.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		piv.add_child(sm)
		root.add_child(piv)
		pivots.append(piv)
		streaks.append(sm)

	# 5) 3 crisp sumi-ink dark splinters (#26201C, alpha=0.88) for bright-background readability
	var ink_mat := _make_non_neon_hit_mat(HIT_CONFIRM_SUMI_INK, 0.88, 1, 0.90)
	var ink_pivots: Array[Node3D] = []
	var ink_streaks: Array[MeshInstance3D] = []
	for _j in 3:
		var ipiv := Node3D.new()
		var ism := _make_vfx_mesh(streak_mesh, ink_mat)
		ism.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		ipiv.add_child(ism)
		root.add_child(ipiv)
		ink_pivots.append(ipiv)
		ink_streaks.append(ism)

	return {
		"root": root,
		"core": core,
		"core_mat": core_mat,
		"ring": ring,
		"ring_mat": ring_mat,
		"ring_shock": ring_shock,
		"shock_mat": shock_mat,
		"ivory_line_mat": ivory_line_mat,
		"amber_line_mat": amber_line_mat,
		"ink_mat": ink_mat,
		"pivots": pivots,
		"streaks": streaks,
		"ink_pivots": ink_pivots,
		"ink_streaks": ink_streaks,
		"dirs": [],
		"dists": PackedFloat32Array(),
		"ink_dirs": [],
		"ink_dists": PackedFloat32Array(),
		"line_count": 4,
		"ink_count": 2,
		"has_shock": false,
		"start_r": 0.030,
		"end_r": 0.100,
		"shock_start_r": 0.052,
		"shock_end_r": 0.164,
		"core_start_r": 0.024,
		"core_peak_r": 0.052,
		"ring_a0": 0.84,
		"line_len": 0.056,
		"line_w0": 0.66,
		"ink_len": 0.048,
		"ink_w0": 0.58,
		"tip_start_r": 0.042,
	}


static func _tick_martial_contact(v: float, entry: Dictionary) -> void:
	# Tight diamond core pop -> crisp snap collapse
	var core: MeshInstance3D = entry["core"]
	var core_mat: StandardMaterial3D = entry["core_mat"]
	var core_s: float
	if v < 0.25:
		core_s = lerpf(float(entry["core_start_r"]), float(entry["core_peak_r"]), v / 0.25)
	else:
		core_s = lerpf(float(entry["core_peak_r"]), float(entry["core_start_r"]) * 0.28, (v - 0.25) / 0.75)
	core.scale = Vector3.ONE * core_s
	core_mat.albedo_color.a = 0.96 * (1.0 - smoothstep(0.18, 0.78, v))

	# Primary contact shock ring
	var ease_r := 1.0 - pow(1.0 - v, 3.0)
	var cur_r := lerpf(float(entry["start_r"]), float(entry["end_r"]), ease_r)
	var ring: MeshInstance3D = entry["ring"]
	ring.scale = Vector3(cur_r, lerpf(0.085, 0.026, v), cur_r)
	var ring_mat: StandardMaterial3D = entry["ring_mat"]
	ring_mat.albedo_color.a = float(entry["ring_a0"]) * (1.0 - smoothstep(0.16, 1.0, v))

	# Heavy-only thin secondary shockwave ring
	if bool(entry["has_shock"]):
		var ring_shock: MeshInstance3D = entry["ring_shock"]
		var ease_sh := 1.0 - pow(1.0 - v, 2.4)
		var sh_r := lerpf(float(entry["shock_start_r"]), float(entry["shock_end_r"]), ease_sh)
		ring_shock.scale = Vector3(sh_r, lerpf(0.048, 0.015, v), sh_r)
		(entry["shock_mat"] as StandardMaterial3D).albedo_color.a = 0.68 * (1.0 - smoothstep(0.22, 1.0, v))

	# Radial sharp spark needles (tip strictly capped at dists[i] <= 0.11m light / <= 0.17m heavy!)
	var ease_spk := 1.0 - pow(1.0 - v, 3.2)
	var base_len := float(entry["line_len"])
	var cur_len := lerpf(base_len, base_len * 0.30, v)
	var w0 := float(entry["line_w0"])
	var cross_w := lerpf(w0, w0 * 0.24, v)
	var tip_start := float(entry["tip_start_r"])
	var pivots: Array = entry["pivots"]
	var streaks: Array = entry["streaks"]
	var dirs: Array = entry["dirs"]
	var dists: PackedFloat32Array = entry["dists"]
	var cnt := int(entry["line_count"])
	for i in cnt:
		var piv: Node3D = pivots[i]
		var sm: MeshInstance3D = streaks[i]
		var cur_tip := lerpf(tip_start, dists[i], ease_spk)
		piv.position = (dirs[i] as Vector3) * maxf(0.010, cur_tip - 0.5 * cur_len)
		sm.scale = Vector3(cross_w, cur_len, cross_w)
	var line_fade := 1.0 - smoothstep(0.22, 1.0, v)
	(entry["ivory_line_mat"] as StandardMaterial3D).albedo_color.a = 0.94 * (1.0 - smoothstep(0.16, 0.90, v))
	(entry["amber_line_mat"] as StandardMaterial3D).albedo_color.a = 0.90 * line_fade

	# Sumi-ink micro splinters (#26201C, alpha=0.88)
	var ink_len0 := float(entry["ink_len"])
	var cur_ink_len := lerpf(ink_len0, ink_len0 * 0.32, v)
	var iw0 := float(entry["ink_w0"])
	var cur_ink_w := lerpf(iw0, iw0 * 0.26, v)
	var ink_pivots: Array = entry["ink_pivots"]
	var ink_streaks: Array = entry["ink_streaks"]
	var ink_dirs: Array = entry["ink_dirs"]
	var ink_dists: PackedFloat32Array = entry["ink_dists"]
	var ink_cnt := int(entry["ink_count"])
	for j in ink_cnt:
		var ipiv: Node3D = ink_pivots[j]
		var ism: MeshInstance3D = ink_streaks[j]
		var cur_itip := lerpf(tip_start * 0.92, ink_dists[j], ease_spk)
		ipiv.position = (ink_dirs[j] as Vector3) * maxf(0.008, cur_itip - 0.5 * cur_ink_len)
		ism.scale = Vector3(cur_ink_w, cur_ink_len, cur_ink_w)
	(entry["ink_mat"] as StandardMaterial3D).albedo_color.a = 0.88 * (1.0 - smoothstep(0.24, 1.0, v))


static func spawn_martial_contact_impact(
	parent: Node,
	contact_pos: Vector3,
	hit_dir: Vector3,
	is_heavy: bool = false,
	tint: Color = HIT_CONFIRM_AMBER
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var hd := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var entry: Dictionary = _pop_pool_entry(_pool_martial_contact, "root", Callable(VfxHelper, "_create_martial_contact_entry"))
	var root: Node3D = entry["root"]
	var core: MeshInstance3D = entry["core"]
	var core_mat: StandardMaterial3D = entry["core_mat"]
	var ring: MeshInstance3D = entry["ring"]
	var ring_mat: StandardMaterial3D = entry["ring_mat"]
	var ring_shock: MeshInstance3D = entry["ring_shock"]
	var shock_mat: StandardMaterial3D = entry["shock_mat"]
	var ivory_line_mat: StandardMaterial3D = entry["ivory_line_mat"]
	var amber_line_mat: StandardMaterial3D = entry["amber_line_mat"]
	var ink_mat: StandardMaterial3D = entry["ink_mat"]
	var pivots: Array = entry["pivots"]
	var streaks: Array = entry["streaks"]
	var ink_pivots: Array = entry["ink_pivots"]
	var ink_streaks: Array = entry["ink_streaks"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = contact_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	# Non-neon palette enforcement even when external caller passes saturated/neon tint
	var safe_tint := sanitize_hit_confirm_color(tint)
	var ring_col := safe_tint.lerp(HIT_CONFIRM_AMBER, 0.45)
	var shock_col := HIT_CONFIRM_TERRACOTTA.lerp(HIT_CONFIRM_CORE_IVORY, 0.30)
	var amber_col := safe_tint.lerp(HIT_CONFIRM_TERRACOTTA, 0.35 if is_heavy else 0.18)

	# Camera-aware plane normal so impact ring & needles stay readable from both side & 3/4 views
	var ring_normal := hd
	var shock_normal := hd
	if parent.is_inside_tree() and parent.get_viewport() != null:
		var cam := parent.get_viewport().get_camera_3d()
		if cam != null:
			var to_cam := (cam.global_position - contact_pos)
			if to_cam.length_squared() > 0.001:
				var cam_dir := to_cam.normalized()
				var aligned_hd := hd if hd.dot(cam_dir) >= 0.0 else -hd
				ring_normal = aligned_hd.lerp(cam_dir, 0.62).normalized()
				shock_normal = aligned_hd.lerp(cam_dir, 0.34).normalized()

	# Exact outer diameter bounds:
	# - Light: outer diam 0.18..0.22m (end_r=0.098m, needle tips <= 0.108m -> diam <= 0.216m)
	# - Heavy: outer diam 0.26..0.34m (end_r=0.136m, shock_end_r=0.164m, tips <= 0.166m -> diam <= 0.332m)
	var end_r := 0.136 if is_heavy else 0.098
	var start_r := 0.042 if is_heavy else 0.030
	var shock_end_r := 0.164
	var shock_start_r := 0.062
	var core_start_r := 0.034 if is_heavy else 0.025
	var core_peak_r := 0.082 if is_heavy else 0.058
	var ring_a0 := 0.76 if is_heavy else 0.72

	entry["start_r"] = start_r
	entry["end_r"] = end_r
	entry["shock_start_r"] = shock_start_r
	entry["shock_end_r"] = shock_end_r
	entry["has_shock"] = is_heavy
	entry["core_start_r"] = core_start_r
	entry["core_peak_r"] = core_peak_r
	entry["ring_a0"] = ring_a0

	core_mat.albedo_color = Color(HIT_CONFIRM_CORE_IVORY.r, HIT_CONFIRM_CORE_IVORY.g, HIT_CONFIRM_CORE_IVORY.b, 0.96)
	core.basis = _orient_basis_from_up(ring_normal) * Basis(Vector3.UP, randf_range(-PI, PI))
	core.scale = Vector3.ONE * core_start_r

	ring_mat.albedo_color = Color(ring_col.r, ring_col.g, ring_col.b, ring_a0)
	ring.basis = _orient_basis_from_up(ring_normal)
	ring.scale = Vector3(start_r, 0.080, start_r)

	ring_shock.visible = is_heavy
	if is_heavy:
		shock_mat.albedo_color = Color(shock_col.r, shock_col.g, shock_col.b, 0.68)
		ring_shock.basis = _orient_basis_from_up(shock_normal)
		ring_shock.scale = Vector3(shock_start_r, 0.048, shock_start_r)

	var line_cnt := 6 if is_heavy else 4
	var line_len := 0.098 if is_heavy else 0.068
	var line_w0 := 0.86 if is_heavy else 0.72
	var tip_start_r := 0.064 if is_heavy else 0.048
	entry["line_count"] = line_cnt
	entry["line_len"] = line_len
	entry["line_w0"] = line_w0
	entry["tip_start_r"] = tip_start_r
	ivory_line_mat.albedo_color = Color(HIT_CONFIRM_CORE_IVORY.r, HIT_CONFIRM_CORE_IVORY.g, HIT_CONFIRM_CORE_IVORY.b, 0.94)
	amber_line_mat.albedo_color = Color(amber_col.r, amber_col.g, amber_col.b, 0.90)

	var basis_up := Vector3.UP if absf(ring_normal.y) < 0.92 else Vector3.RIGHT
	var tangent := ring_normal.cross(basis_up).normalized()
	var bitangent := ring_normal.cross(tangent).normalized()

	var dirs: Array = []
	var dists := PackedFloat32Array()
	var base_ang := randf_range(-PI, PI)
	var max_reach_r := maxf(end_r, shock_end_r if is_heavy else 0.0)
	for i in 6:
		var piv: Node3D = pivots[i]
		if i >= line_cnt:
			piv.visible = false
			continue
		piv.visible = true
		piv.position = Vector3.ZERO
		piv.scale = Vector3.ONE
		var sm: MeshInstance3D = streaks[i]
		sm.scale = Vector3(line_w0, line_len, line_w0)
		var ang := base_ang + (TAU * float(i) / float(line_cnt)) + randf_range(-0.24, 0.24)
		var radial := tangent * cos(ang) + bitangent * sin(ang)
		var sdir := (radial * 0.92 + hd * randf_range(-0.18, 0.26)).normalized()
		var up := Vector3.UP if absf(sdir.y) < 0.92 else Vector3.RIGHT
		piv.look_at(contact_pos + sdir, up)
		var tip_r := randf_range(0.140, 0.166) if is_heavy else randf_range(0.094, 0.108)
		dirs.append(sdir)
		dists.append(tip_r)
		max_reach_r = maxf(max_reach_r, tip_r)
	entry["dirs"] = dirs
	entry["dists"] = dists

	# 2-3 dark sumi-ink splinters (#26201C, alpha=0.88) interleaved for contrast against bright skies/sandstone
	var ink_cnt := 3 if is_heavy else 2
	var ink_len := 0.072 if is_heavy else 0.048
	var ink_w0 := 0.72 if is_heavy else 0.58
	entry["ink_count"] = ink_cnt
	entry["ink_len"] = ink_len
	entry["ink_w0"] = ink_w0
	ink_mat.albedo_color = Color(HIT_CONFIRM_SUMI_INK.r, HIT_CONFIRM_SUMI_INK.g, HIT_CONFIRM_SUMI_INK.b, 0.88)
	var ink_dirs: Array = []
	var ink_dists := PackedFloat32Array()
	for j in 3:
		var ipiv: Node3D = ink_pivots[j]
		if j >= ink_cnt:
			ipiv.visible = false
			continue
		ipiv.visible = true
		ipiv.position = Vector3.ZERO
		ipiv.scale = Vector3.ONE
		var ism: MeshInstance3D = ink_streaks[j]
		ism.scale = Vector3(ink_w0, ink_len, ink_w0)
		var iang := base_ang + (PI / float(line_cnt)) + (TAU * float(j) / float(ink_cnt)) + randf_range(-0.22, 0.22)
		var iradial := tangent * cos(iang) + bitangent * sin(iang)
		var idir := (iradial * 0.94 + hd * randf_range(-0.15, 0.22)).normalized()
		var iup := Vector3.UP if absf(idir.y) < 0.92 else Vector3.RIGHT
		ipiv.look_at(contact_pos + idir, iup)
		var itip_r := randf_range(0.132, 0.160) if is_heavy else randf_range(0.088, 0.104)
		ink_dirs.append(idir)
		ink_dists.append(itip_r)
		max_reach_r = maxf(max_reach_r, itip_r)
	entry["ink_dirs"] = ink_dirs
	entry["ink_dists"] = ink_dists

	var outer_diam := clampf(max_reach_r * 2.0, 0.26 if is_heavy else 0.18, 0.34 if is_heavy else 0.22)
	root.set_meta("vfx_confirm_kind", "hit")
	root.set_meta("vfx_hit_confirm_diam_m", outer_diam)
	root.set_meta("vfx_is_non_neon", true)
	root.set_meta("vfx_max_emission", 1.10)
	root.set_meta("vfx_is_heavy", is_heavy)

	var dur := 0.125 if is_heavy else 0.090
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_martial_contact").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_martial_contact, entry, 20))


static func _create_guard_contact_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "GuardContactImpact"

	# 1) Crisp chalk-white center cross glint
	var core_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_CHALK, 0.94, 3, 1.00)
	var core := _make_vfx_mesh(_get_hit_confirm_cross_mesh(), core_mat)
	root.add_child(core)

	# 2) Outer steel-slate-blue hexagonal defense ring (#6A829B) — instant silhouette contrast vs circular hit!
	var outer_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_STEEL, 0.92, 2, 1.00)
	var ring_outer := _make_vfx_mesh(_get_guard_hex_ring_mesh(), outer_mat)
	root.add_child(ring_outer)

	# 3) Inner chalk-white hexagonal defense rim (#E8EDF2)
	var inner_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_CHALK, 0.92, 3, 1.02)
	var ring_inner := _make_vfx_mesh(_get_cached_torus(0.90, 1.0, 6, 6), inner_mat)
	root.add_child(ring_inner)

	# 4) 4 symmetric glancing deflection needles (2 chalk white + 2 steel slate blue)
	var chalk_line_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_CHALK, 0.92, 3, 1.02)
	var steel_line_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_STEEL, 0.88, 2, 1.00)
	var pivots: Array[Node3D] = []
	var streaks: Array[MeshInstance3D] = []
	var streak_mesh := _get_spark_streak_mesh()
	for i in 4:
		var piv := Node3D.new()
		var sm := _make_vfx_mesh(streak_mesh, chalk_line_mat if (i % 2 == 0) else steel_line_mat)
		sm.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		piv.add_child(sm)
		root.add_child(piv)
		pivots.append(piv)
		streaks.append(sm)

	return {
		"root": root,
		"core": core,
		"core_mat": core_mat,
		"ring_outer": ring_outer,
		"outer_mat": outer_mat,
		"ring_inner": ring_inner,
		"inner_mat": inner_mat,
		"chalk_line_mat": chalk_line_mat,
		"steel_line_mat": steel_line_mat,
		"pivots": pivots,
		"streaks": streaks,
		"dirs": [],
		"dists": PackedFloat32Array(),
		"start_r": 0.044,
		"end_r": 0.120,
		"core_peak_r": 0.048,
		"line_len": 0.064,
		"line_w0": 0.68,
		"tip_start_r": 0.052,
	}


static func _tick_guard_contact(v: float, entry: Dictionary) -> void:
	var core: MeshInstance3D = entry["core"]
	var core_peak := float(entry["core_peak_r"])
	var core_s := lerpf(core_peak * 0.55, core_peak, minf(v / 0.22, 1.0)) if v < 0.22 else lerpf(core_peak, core_peak * 0.22, (v - 0.22) / 0.78)
	core.scale = Vector3.ONE * core_s
	(entry["core_mat"] as StandardMaterial3D).albedo_color.a = 0.94 * (1.0 - smoothstep(0.14, 0.68, v))

	var ease_r := 1.0 - pow(1.0 - v, 3.0)
	var start_r := float(entry["start_r"])
	var end_r := float(entry["end_r"])
	var cur_outer := lerpf(start_r, end_r, ease_r)
	var cur_inner := lerpf(start_r * 0.80, end_r * 0.82, ease_r)

	var ring_outer: MeshInstance3D = entry["ring_outer"]
	ring_outer.scale = Vector3(cur_outer, lerpf(0.095, 0.032, v), cur_outer)
	var ring_inner: MeshInstance3D = entry["ring_inner"]
	ring_inner.scale = Vector3(cur_inner, lerpf(0.075, 0.024, v), cur_inner)

	var fade_ring := 1.0 - smoothstep(0.20, 1.0, v)
	(entry["outer_mat"] as StandardMaterial3D).albedo_color.a = 0.92 * fade_ring
	(entry["inner_mat"] as StandardMaterial3D).albedo_color.a = 0.92 * (1.0 - smoothstep(0.14, 0.92, v))

	var ease_spk := 1.0 - pow(1.0 - v, 3.2)
	var base_len := float(entry["line_len"])
	var cur_len := lerpf(base_len, base_len * 0.30, v)
	var w0 := float(entry["line_w0"])
	var cross_w := lerpf(w0, w0 * 0.24, v)
	var tip_start := float(entry["tip_start_r"])
	var pivots: Array = entry["pivots"]
	var streaks: Array = entry["streaks"]
	var dirs: Array = entry["dirs"]
	var dists: PackedFloat32Array = entry["dists"]
	for i in pivots.size():
		var piv: Node3D = pivots[i]
		var sm: MeshInstance3D = streaks[i]
		var cur_tip := lerpf(tip_start, dists[i], ease_spk)
		piv.position = (dirs[i] as Vector3) * maxf(0.012, cur_tip - 0.5 * cur_len)
		sm.scale = Vector3(cross_w, cur_len, cross_w)
	var fade_spk := 1.0 - smoothstep(0.22, 1.0, v)
	(entry["chalk_line_mat"] as StandardMaterial3D).albedo_color.a = 0.92 * fade_spk
	(entry["steel_line_mat"] as StandardMaterial3D).albedo_color.a = 0.88 * fade_spk


static func spawn_guard_contact_impact(
	parent: Node,
	contact_pos: Vector3,
	hit_dir: Vector3,
	is_heavy: bool = false
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var hd := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var entry: Dictionary = _pop_pool_entry(_pool_guard_contact, "root", Callable(VfxHelper, "_create_guard_contact_entry"))
	var root: Node3D = entry["root"]
	var core: MeshInstance3D = entry["core"]
	var core_mat: StandardMaterial3D = entry["core_mat"]
	var ring_outer: MeshInstance3D = entry["ring_outer"]
	var outer_mat: StandardMaterial3D = entry["outer_mat"]
	var ring_inner: MeshInstance3D = entry["ring_inner"]
	var inner_mat: StandardMaterial3D = entry["inner_mat"]
	var chalk_line_mat: StandardMaterial3D = entry["chalk_line_mat"]
	var steel_line_mat: StandardMaterial3D = entry["steel_line_mat"]
	var pivots: Array = entry["pivots"]
	var streaks: Array = entry["streaks"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = contact_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	# Camera-aware shield plane normal (preserves physical defense angle while staying crisp on side & 3/4 cameras)
	var shield_normal := hd
	if parent.is_inside_tree() and parent.get_viewport() != null:
		var cam := parent.get_viewport().get_camera_3d()
		if cam != null:
			var to_cam := (cam.global_position - contact_pos)
			if to_cam.length_squared() > 0.001:
				var cam_dir := to_cam.normalized()
				var aligned_hd := hd if hd.dot(cam_dir) >= 0.0 else -hd
				shield_normal = aligned_hd.lerp(cam_dir, 0.66).normalized()

	# Strict outer diameter 0.22..0.26m (end_r = 0.118..0.126m, deflection tips <= 0.129m)
	var end_r := 0.126 if is_heavy else 0.118
	var start_r := 0.048 if is_heavy else 0.042
	var core_peak_r := 0.056 if is_heavy else 0.050
	var line_len := 0.080 if is_heavy else 0.072
	var line_w0 := 0.74 if is_heavy else 0.68
	var tip_start_r := 0.056 if is_heavy else 0.050

	entry["start_r"] = start_r
	entry["end_r"] = end_r
	entry["core_peak_r"] = core_peak_r
	entry["line_len"] = line_len
	entry["line_w0"] = line_w0
	entry["tip_start_r"] = tip_start_r

	core_mat.albedo_color = Color(GUARD_CONFIRM_CHALK.r, GUARD_CONFIRM_CHALK.g, GUARD_CONFIRM_CHALK.b, 0.94)
	outer_mat.albedo_color = Color(GUARD_CONFIRM_STEEL.r, GUARD_CONFIRM_STEEL.g, GUARD_CONFIRM_STEEL.b, 0.92)
	inner_mat.albedo_color = Color(GUARD_CONFIRM_CHALK.r, GUARD_CONFIRM_CHALK.g, GUARD_CONFIRM_CHALK.b, 0.92)
	chalk_line_mat.albedo_color = Color(GUARD_CONFIRM_CHALK.r, GUARD_CONFIRM_CHALK.g, GUARD_CONFIRM_CHALK.b, 0.92)
	steel_line_mat.albedo_color = Color(GUARD_CONFIRM_STEEL.r, GUARD_CONFIRM_STEEL.g, GUARD_CONFIRM_STEEL.b, 0.88)

	var shield_basis := _orient_basis_from_up(shield_normal)
	core.basis = shield_basis * Basis(Vector3.UP, PI * 0.25)
	core.scale = Vector3.ONE * (core_peak_r * 0.55)
	ring_outer.basis = shield_basis
	ring_outer.scale = Vector3(start_r, 0.095, start_r)
	ring_inner.basis = shield_basis
	ring_inner.scale = Vector3(start_r * 0.80, 0.075, start_r * 0.80)

	# 4 crisp symmetric glancing deflection needles along shield plane (X-pattern bounce-off)
	var basis_up := Vector3.UP if absf(shield_normal.y) < 0.92 else Vector3.RIGHT
	var tangent := shield_normal.cross(basis_up).normalized()
	var bitangent := shield_normal.cross(tangent).normalized()
	var dirs: Array = []
	var dists := PackedFloat32Array()
	var max_reach_r := end_r
	var defl_angles: Array[float] = [PI * 0.25, PI * 0.75, PI * 1.25, PI * 1.75]
	for i in 4:
		var piv: Node3D = pivots[i]
		piv.visible = true
		piv.position = Vector3.ZERO
		piv.scale = Vector3.ONE
		var sm: MeshInstance3D = streaks[i]
		sm.scale = Vector3(line_w0, line_len, line_w0)
		var ang := defl_angles[i] + randf_range(-0.08, 0.08)
		var sdir := (tangent * cos(ang) + bitangent * sin(ang) - hd * 0.14).normalized()
		var up := Vector3.UP if absf(sdir.y) < 0.92 else Vector3.RIGHT
		piv.look_at(contact_pos + sdir, up)
		var tip_r := 0.128 if is_heavy else 0.120
		dirs.append(sdir)
		dists.append(tip_r)
		max_reach_r = maxf(max_reach_r, tip_r)
	entry["dirs"] = dirs
	entry["dists"] = dists

	var outer_diam := clampf(max_reach_r * 2.0, 0.22, 0.26)
	root.set_meta("vfx_confirm_kind", "guard")
	root.set_meta("vfx_hit_confirm_diam_m", outer_diam)
	root.set_meta("vfx_is_non_neon", true)
	root.set_meta("vfx_max_emission", 1.02)
	root.set_meta("vfx_is_heavy", is_heavy)

	var dur := 0.108 if is_heavy else 0.098
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_guard_contact").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_guard_contact, entry, 20))


static func _get_guard_break_hex_shard_mesh() -> ArrayMesh:
	if _guard_break_shard_cache != null:
		return _guard_break_shard_cache
	# Angular trapezoidal hex-rim shatter shard in X-Z plane (normal +Y, zero SphereMesh!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p0 := Vector3(-0.044, 0.0, -0.015)
	var p1 := Vector3(0.044, 0.0, -0.015)
	var p2 := Vector3(0.062, 0.0, 0.016)
	var p3 := Vector3(-0.056, 0.0, 0.014)
	st.set_normal(Vector3.UP); st.add_vertex(p0)
	st.set_normal(Vector3.UP); st.add_vertex(p1)
	st.set_normal(Vector3.UP); st.add_vertex(p2)
	st.set_normal(Vector3.UP); st.add_vertex(p0)
	st.set_normal(Vector3.UP); st.add_vertex(p2)
	st.set_normal(Vector3.UP); st.add_vertex(p3)
	_guard_break_shard_cache = st.commit()
	return _guard_break_shard_cache


static func _create_guard_break_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "GuardBreakImpact"

	# 1) Compact crisp chalk-white fracture star glint (snaps & clears rapidly so face/groggy pose stays 100% unobstructed!)
	var core_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_CHALK, 0.94, 3, 1.08)
	var core := _make_vfx_mesh(_get_hit_confirm_cross_mesh(), core_mat)
	root.add_child(core)

	# 2) Thin fracturing steel-slate-blue hexagonal ring (#6A829B)
	var ring_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_STEEL, 0.88, 2, 1.04)
	var ring_hex := _make_vfx_mesh(_get_guard_hex_ring_mesh(), ring_mat)
	root.add_child(ring_hex)

	# 3) 6 shattering hexagonal rim shards (3 Chalk White #E8EDF2 + 3 Steel Slate Blue #6A829B)
	var shard_chalk_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_CHALK, 0.94, 3, 1.08)
	var shard_steel_mat := _make_non_neon_hit_mat(GUARD_CONFIRM_STEEL, 0.90, 2, 1.04)
	var shard_mesh := _get_guard_break_hex_shard_mesh()
	var shard_pivs: Array[Node3D] = []
	var shard_meshes: Array[MeshInstance3D] = []
	for i in 6:
		var spiv := Node3D.new()
		var smi := _make_vfx_mesh(shard_mesh, shard_chalk_mat if (i % 2 == 0) else shard_steel_mat)
		spiv.add_child(smi)
		root.add_child(spiv)
		shard_pivs.append(spiv)
		shard_meshes.append(smi)

	# 4) 6 radial crack needles: 3 toned-down Amber (#D4944E) + 3 Sumi-Ink (#26201C)
	var amber_mat := _make_non_neon_hit_mat(HIT_CONFIRM_AMBER, 0.92, 2, 1.08)
	var ink_mat := _make_non_neon_hit_mat(HIT_CONFIRM_SUMI_INK, 0.90, 1, 0.92)
	var streak_mesh := _get_spark_streak_mesh()
	var crack_pivs: Array[Node3D] = []
	var crack_streaks: Array[MeshInstance3D] = []
	for j in 6:
		var cpiv := Node3D.new()
		var csm := _make_vfx_mesh(streak_mesh, amber_mat if (j % 2 == 0) else ink_mat)
		csm.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		cpiv.add_child(csm)
		root.add_child(cpiv)
		crack_pivs.append(cpiv)
		crack_streaks.append(csm)

	return {
		"root": root,
		"core": core,
		"core_mat": core_mat,
		"ring_hex": ring_hex,
		"ring_mat": ring_mat,
		"shard_chalk_mat": shard_chalk_mat,
		"shard_steel_mat": shard_steel_mat,
		"shard_pivs": shard_pivs,
		"shard_meshes": shard_meshes,
		"amber_mat": amber_mat,
		"ink_mat": ink_mat,
		"crack_pivs": crack_pivs,
		"crack_streaks": crack_streaks,
		"shard_dirs": [],
		"shard_r0": 0.068,
		"shard_dists": PackedFloat32Array(),
		"shard_spins": PackedFloat32Array(),
		"crack_dirs": [],
		"crack_dists": PackedFloat32Array(),
		"ring_r0": 0.062,
		"ring_r1": 0.184,
		"core_peak_r": 0.064,
		"crack_len": 0.104,
		"crack_w0": 0.80,
		"tip_start_r": 0.068,
	}


static func _tick_guard_break_impact(v: float, entry: Dictionary) -> void:
	var core: MeshInstance3D = entry["core"]
	var core_peak := float(entry["core_peak_r"])
	var core_s := lerpf(core_peak * 0.55, core_peak, minf(v / 0.20, 1.0)) if v < 0.20 else lerpf(core_peak, core_peak * 0.18, (v - 0.20) / 0.80)
	core.scale = Vector3.ONE * core_s
	(entry["core_mat"] as StandardMaterial3D).albedo_color.a = 0.94 * (1.0 - smoothstep(0.12, 0.58, v))

	var ease_r := 1.0 - pow(1.0 - v, 3.0)
	var cur_ring_r := lerpf(float(entry["ring_r0"]), float(entry["ring_r1"]), ease_r)
	var ring_hex: MeshInstance3D = entry["ring_hex"]
	ring_hex.scale = Vector3(cur_ring_r, lerpf(0.085, 0.024, v), cur_ring_r)
	(entry["ring_mat"] as StandardMaterial3D).albedo_color.a = 0.86 * (1.0 - smoothstep(0.10, 0.72, v))

	var ease_sh := 1.0 - pow(1.0 - v, 2.7)
	var r0 := float(entry["shard_r0"])
	var shard_pivs: Array = entry["shard_pivs"]
	var shard_meshes: Array = entry["shard_meshes"]
	var shard_dirs: Array = entry["shard_dirs"]
	var shard_dists: PackedFloat32Array = entry["shard_dists"]
	var shard_spins: PackedFloat32Array = entry["shard_spins"]
	var shard_s := lerpf(1.0, 0.42, smoothstep(0.35, 1.0, v))
	for i in shard_pivs.size():
		var spiv: Node3D = shard_pivs[i]
		var smi: MeshInstance3D = shard_meshes[i]
		var cur_sr := lerpf(r0, shard_dists[i], ease_sh)
		spiv.position = (shard_dirs[i] as Vector3) * cur_sr
		smi.rotation.z = shard_spins[i] * v
		smi.rotation.x = 0.65 * v
		smi.scale = Vector3.ONE * shard_s
	var fade_sh := 1.0 - smoothstep(0.24, 1.0, v)
	(entry["shard_chalk_mat"] as StandardMaterial3D).albedo_color.a = 0.94 * fade_sh
	(entry["shard_steel_mat"] as StandardMaterial3D).albedo_color.a = 0.90 * fade_sh

	var ease_cr := 1.0 - pow(1.0 - v, 3.2)
	var base_len := float(entry["crack_len"])
	var cur_len := lerpf(base_len, base_len * 0.28, v)
	var w0 := float(entry["crack_w0"])
	var cur_w := lerpf(w0, w0 * 0.24, v)
	var tip_start := float(entry["tip_start_r"])
	var crack_pivs: Array = entry["crack_pivs"]
	var crack_streaks: Array = entry["crack_streaks"]
	var crack_dirs: Array = entry["crack_dirs"]
	var crack_dists: PackedFloat32Array = entry["crack_dists"]
	for j in crack_pivs.size():
		var cpiv: Node3D = crack_pivs[j]
		var csm: MeshInstance3D = crack_streaks[j]
		var cur_tip := lerpf(tip_start, crack_dists[j], ease_cr)
		cpiv.position = (crack_dirs[j] as Vector3) * maxf(0.014, cur_tip - 0.5 * cur_len)
		csm.scale = Vector3(cur_w, cur_len, cur_w)
	var fade_cr := 1.0 - smoothstep(0.20, 1.0, v)
	(entry["amber_mat"] as StandardMaterial3D).albedo_color.a = 0.92 * fade_cr
	(entry["ink_mat"] as StandardMaterial3D).albedo_color.a = 0.90 * fade_cr


static func spawn_guard_break_impact(
	parent: Node,
	contact_pos: Vector3,
	hit_dir: Vector3
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var hd := hit_dir.normalized() if hit_dir.length_squared() > 0.0001 else Vector3.FORWARD
	var entry: Dictionary = _pop_pool_entry(_pool_guard_break, "root", Callable(VfxHelper, "_create_guard_break_entry"))
	var root: Node3D = entry["root"]
	var core: MeshInstance3D = entry["core"]
	var core_mat: StandardMaterial3D = entry["core_mat"]
	var ring_hex: MeshInstance3D = entry["ring_hex"]
	var ring_mat: StandardMaterial3D = entry["ring_mat"]
	var shard_chalk_mat: StandardMaterial3D = entry["shard_chalk_mat"]
	var shard_steel_mat: StandardMaterial3D = entry["shard_steel_mat"]
	var shard_pivs: Array = entry["shard_pivs"]
	var shard_meshes: Array = entry["shard_meshes"]
	var amber_mat: StandardMaterial3D = entry["amber_mat"]
	var ink_mat: StandardMaterial3D = entry["ink_mat"]
	var crack_pivs: Array = entry["crack_pivs"]
	var crack_streaks: Array = entry["crack_streaks"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = contact_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var shield_normal := hd
	if parent.is_inside_tree() and parent.get_viewport() != null:
		var cam := parent.get_viewport().get_camera_3d()
		if cam != null:
			var to_cam := cam.global_position - contact_pos
			if to_cam.length_squared() > 0.001:
				var cam_dir := to_cam.normalized()
				var aligned_hd := hd if hd.dot(cam_dir) >= 0.0 else -hd
				shield_normal = aligned_hd.lerp(cam_dir, 0.64).normalized()

	core_mat.albedo_color = Color(GUARD_CONFIRM_CHALK.r, GUARD_CONFIRM_CHALK.g, GUARD_CONFIRM_CHALK.b, 0.94)
	ring_mat.albedo_color = Color(GUARD_CONFIRM_STEEL.r, GUARD_CONFIRM_STEEL.g, GUARD_CONFIRM_STEEL.b, 0.86)
	shard_chalk_mat.albedo_color = Color(GUARD_CONFIRM_CHALK.r, GUARD_CONFIRM_CHALK.g, GUARD_CONFIRM_CHALK.b, 0.94)
	shard_steel_mat.albedo_color = Color(GUARD_CONFIRM_STEEL.r, GUARD_CONFIRM_STEEL.g, GUARD_CONFIRM_STEEL.b, 0.90)
	amber_mat.albedo_color = Color(HIT_CONFIRM_AMBER.r, HIT_CONFIRM_AMBER.g, HIT_CONFIRM_AMBER.b, 0.92)
	ink_mat.albedo_color = Color(HIT_CONFIRM_SUMI_INK.r, HIT_CONFIRM_SUMI_INK.g, HIT_CONFIRM_SUMI_INK.b, 0.90)

	var shield_basis := _orient_basis_from_up(shield_normal)
	core.basis = shield_basis * Basis(Vector3.UP, PI * 0.25)
	core.scale = Vector3.ONE * 0.036
	ring_hex.basis = shield_basis
	ring_hex.scale = Vector3(0.062, 0.085, 0.062)

	var basis_up := Vector3.UP if absf(shield_normal.y) < 0.92 else Vector3.RIGHT
	var tangent := shield_normal.cross(basis_up).normalized()
	var bitangent := shield_normal.cross(tangent).normalized()

	# Strict compact outer diameter 0.36..0.48m (radius 0.18..0.24m) so victim's Stunned/Dizzy face stays 100% clear!
	var shard_dirs: Array = []
	var shard_dists := PackedFloat32Array()
	var shard_spins := PackedFloat32Array()
	var max_reach_r := 0.186
	for i in 6:
		var spiv: Node3D = shard_pivs[i]
		var smi: MeshInstance3D = shard_meshes[i]
		spiv.visible = true
		spiv.position = Vector3.ZERO
		spiv.basis = shield_basis * Basis(Vector3.UP, float(i) * (TAU / 6.0) + PI / 6.0)
		smi.rotation = Vector3.ZERO
		smi.scale = Vector3.ONE
		var sang := float(i) * (TAU / 6.0) + PI / 6.0 + randf_range(-0.10, 0.10)
		var sdir := (tangent * cos(sang) + bitangent * sin(sang) + hd * randf_range(-0.08, 0.14)).normalized()
		var sr_end := randf_range(0.190, 0.214)
		shard_dirs.append(sdir)
		shard_dists.append(sr_end)
		shard_spins.append(randf_range(-1.35, 1.35))
		max_reach_r = maxf(max_reach_r, sr_end + 0.016)
	entry["shard_dirs"] = shard_dirs
	entry["shard_dists"] = shard_dists
	entry["shard_spins"] = shard_spins

	var crack_dirs: Array = []
	var crack_dists := PackedFloat32Array()
	var base_cang := PI / 6.0
	for j in 6:
		var cpiv: Node3D = crack_pivs[j]
		var csm: MeshInstance3D = crack_streaks[j]
		cpiv.visible = true
		cpiv.position = Vector3.ZERO
		cpiv.scale = Vector3.ONE
		csm.scale = Vector3(0.80, 0.104, 0.80)
		var cang := base_cang + float(j) * (TAU / 6.0) + randf_range(-0.12, 0.12)
		var cdir := (tangent * cos(cang) + bitangent * sin(cang) + hd * randf_range(-0.10, 0.16)).normalized()
		var cup := Vector3.UP if absf(cdir.y) < 0.92 else Vector3.RIGHT
		cpiv.look_at(contact_pos + cdir, cup)
		var ctip := randf_range(0.198, 0.228)
		crack_dirs.append(cdir)
		crack_dists.append(ctip)
		max_reach_r = maxf(max_reach_r, ctip)
	entry["crack_dirs"] = crack_dirs
	entry["crack_dists"] = crack_dists

	var outer_diam := clampf(max_reach_r * 2.0, 0.36, 0.48)
	root.set_meta("vfx_confirm_kind", "guard_break")
	root.set_meta("vfx_hit_confirm_diam_m", outer_diam)
	root.set_meta("vfx_is_non_neon", true)
	root.set_meta("vfx_max_emission", 1.10)

	_tick_guard_break_impact(0.0, entry)
	var dur := 0.145
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_guard_break_impact").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_guard_break, entry, 16))


static func _create_martial_whip_entry() -> Dictionary:
	var root := Node3D.new()
	root.name = "MartialLimbWhip"
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.90, 0.98, 1.0, 0.18)
	var arc := _make_vfx_mesh(_get_martial_whip_ribbon_mesh(), mat)
	root.add_child(arc)
	return {
		"root": root,
		"arc": arc,
		"mat": mat,
		"start_r": 0.20,
		"end_r": 0.38,
		"alpha0": 0.18,
	}


static func _tick_martial_whip(v: float, entry: Dictionary) -> void:
	var ease_s := 1.0 - pow(1.0 - v, 2.8)
	var r := lerpf(float(entry["start_r"]), float(entry["end_r"]), ease_s)
	var arc: MeshInstance3D = entry["arc"]
	arc.scale = Vector3(r, 1.0, r)
	arc.rotation_degrees.y = lerpf(-26.0, 30.0, ease_s)
	var mat: StandardMaterial3D = entry["mat"]
	mat.albedo_color.a = minf(0.22, float(entry["alpha0"]) * (1.0 - smoothstep(0.20, 1.0, v)))


static func spawn_martial_limb_whip(
	parent: Node,
	origin_pos: Vector3,
	dir: Vector3,
	reach_len: float,
	tilt_deg: float = 12.0,
	is_heavy: bool = false
) -> void:
	if not _can_spawn_vfx(parent):
		return
	_ensure_pool_janitor(parent)

	var entry: Dictionary = _pop_pool_entry(_pool_martial_whip, "root", Callable(VfxHelper, "_create_martial_whip_entry"))
	var root: Node3D = entry["root"]
	var arc: MeshInstance3D = entry["arc"]
	var mat: StandardMaterial3D = entry["mat"]

	_attach_or_show_pooled(root, parent, entry)
	root.global_position = origin_pos
	root.rotation = Vector3.ZERO
	root.scale = Vector3.ONE

	var d_vec := dir if dir.length_squared() > 0.0001 else Vector3.FORWARD
	var d_norm := d_vec.normalized()
	var up := Vector3.UP if absf(d_norm.y) < 0.94 else Vector3.RIGHT
	root.look_at(origin_pos + d_norm, up)
	root.rotate_object_local(Vector3.FORWARD, deg_to_rad(tilt_deg))

	# >=75% reduced size & thickness vs elemental slash arcs + strict origin anchor + alpha <= 0.22!
	var end_r := clampf(maxf(reach_len, 0.72) * (0.24 if is_heavy else 0.20), 0.22, 0.44 if is_heavy else 0.36)
	var start_r := end_r * 0.62
	var alpha0 := 0.20 if is_heavy else 0.16
	entry["start_r"] = start_r
	entry["end_r"] = end_r
	entry["alpha0"] = alpha0

	var air_col := Color(0.86, 0.97, 1.0, alpha0) if is_heavy else Color(0.92, 0.98, 1.0, alpha0)
	mat.albedo_color = air_col
	arc.scale = Vector3(start_r, 1.0, start_r)
	arc.rotation_degrees = Vector3(0.0, -26.0, 0.0)

	var dur := 0.135 if is_heavy else 0.105
	var tw := root.create_tween()
	entry["_tw"] = tw
	tw.tween_method(Callable(VfxHelper, "_tick_martial_whip").bind(entry), 0.0, 1.0, dur)
	tw.tween_callback(Callable(VfxHelper, "_recycle_parked_entry").bind(root, _pool_martial_whip, entry, 20))
