class_name CombatProjectile
extends Node3D

enum ProjKind {
	ESPER_WAVE,
	SPY_KUNAI,
	CYBER_WAVE,
	BAT_THROWN,
	BOMB_THROWN,
	SONIC_WAVE,
	FIRE_BALL,
	SHURIKEN,
	LIGHT_BOLT,
	ICE_SPEAR,
	TORNADO_MINI,
}

const CORE_SHADER := preload("res://shaders/vfx_projectile_core.gdshader")
const TOON_SHADER := preload("res://shaders/toon_character.gdshader")
const OUTLINE_SHADER := preload("res://shaders/toon_outline.gdshader")

const TEX_FLAME_WISPS := "res://assets/textures/vfx/flame_wisps_noise.png"
const TEX_ICE_FACETS := "res://assets/textures/vfx/ice_crystal_facets.png"
const TEX_RASENGAN_VORTEX := "res://assets/textures/vfx/rasengan_spiral_vortex.png"
const TEX_BLACK_FLAME := "res://assets/textures/vfx/black_flame_amaterasu.png"
const TEX_WIND_BLADES := "res://assets/textures/vfx/wind_cyclone_blades.png"
const TEX_BEAM_PLASMA := "res://assets/textures/vfx/beam_plasma_stream.png"
const TEX_GRAVITY_RING := "res://assets/textures/vfx/gravity_singularity_ring.png"
const TEX_SLASH_ARC := "res://assets/textures/vfx/slash_brush_arc.png"
const TEX_SLASH_RIBBON := "res://assets/textures/vfx/slash_ribbon_trail.png"
const TEX_LIGHTNING_INK := "res://assets/textures/vfx/lightning_ink_bolt.png"
const TEX_SHOCK_STAR := "res://assets/textures/vfx/shockwave_star_ring.png"
const TEX_ENERGY_RIPPLE := "res://assets/textures/vfx/energy_ring_ripple.png"

const TEX_CC0_FLAME := "res://assets/textures/vfx/cc0/flame_03.png"
const TEX_CC0_FLAME_ALT := "res://assets/textures/vfx/cc0/flame_05.png"
const TEX_CC0_TWIRL_A := "res://assets/textures/vfx/cc0/twirl_02.png"
const TEX_CC0_TWIRL_B := "res://assets/textures/vfx/cc0/twirl_03.png"
const TEX_CC0_STAR := "res://assets/textures/vfx/cc0/star_08.png"
const TEX_CC0_SPARK_RAD := "res://assets/textures/vfx/cc0/spark_01.png"
const TEX_CC0_SPARK_BOLT := "res://assets/textures/vfx/cc0/spark_05.png"
const TEX_CC0_FLARE := "res://assets/textures/vfx/cc0/flare_01.png"
const TEX_CC0_MAGIC := "res://assets/textures/vfx/cc0/magic_02.png"
const TEX_CC0_TRACE := "res://assets/textures/vfx/cc0/trace_06.png"

static var _tex_cache: Dictionary = {}
static var _mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}
static var _outline_cache: Dictionary = {}

var kind: ProjKind = ProjKind.ESPER_WAVE
var owner_fighter: Node3D
var locked_target: Node3D = null
var velocity: Vector3 = Vector3.ZERO
var gravity: float = 0.0
var damage: float = 5.0
var kb_horiz: float = 10.5
var kb_vert: float = 3.0
var hitstun: float = 0.48
var hit_radius: float = 0.9
var explode_radius: float = 0.0
var is_strong_mp: bool = false
var gains_mp: bool = false
var breaks_guard: bool = false
var causes_knockdown: bool = false
var opens_chase: bool = false
var sonic_mark_duration: float = 0.0
var hit_reaction_kind: String = ""
var vfx_style: String = ""
var hero_acc_id: int = -1
var move_id: String = ""
var is_awakened: bool = false
var homing_strength: float = 0.0
var fx_color: Color = Color.WHITE
var lifetime: float = 2.5
var spin_speed: float = 0.0
var _spin_axis: String = "x"
var _done: bool = false

var _mesh_inst: MeshInstance3D
var _visual_root: Node3D
var _spin_pivot: Node3D
var _spin_pivot_b: Node3D
var _fuse_spark_node: Node3D
var _spin_speed_b: float = 0.0
var _spin_axis_b: String = "y"
var _elapsed: float = 0.0
var _trail_timer: float = 0.0
var _keep_upright: bool = false
var _base_pitch_rad: float = 0.0
var _target_visual_scale: float = 1.0


static func resolve_hero_vfx_style(acc_id: int, p_kind: ProjKind, p_move_id: String = "", p_awakened: bool = false) -> String:
	if p_kind == ProjKind.BAT_THROWN or p_kind == ProjKind.BOMB_THROWN:
		return ""
	var mid := p_move_id.to_lower()
	if mid.begins_with("a_s_custom_") or mid.begins_with("a_b_custom_") or mid.begins_with("z_custom_"):
		return ""
	match acc_id:
		0: # FLAME_GAUNTLET · 에이스
			return "ace_fire_fist"
		1: # CYBER_BLADE · 사이버 블레이드
			return "cyber_plasma_slash"
		2: # GRAVITY_HAMMER · 사황 중력 해머
			return "gravity_singularity"
		3: # LIGHTNING_CLAW · 사스케
			return "sasuke_chidori"
		4: # WIND_KATANA · 조로
			return "ronin_triple_slash"
		5: # RUBBER_FIST · 루피
			return "elastic_rubber_fist"
		6: # RASENGAN_SCROLL · 나루토
			if mid.find("rasenshuriken") >= 0 or p_kind == ProjKind.SHURIKEN or p_kind == ProjKind.TORNADO_MINI:
				return "spiral_shuriken"
			if p_awakened or mid.find("bijuu") >= 0:
				return "spiral_beast"
			return "spiral_vortex"
		7: # ADMIRAL_MAGMA · 아카이누
			return "akainu_magma_fist"
		8: # ADMIRAL_ICE · 아오키지
			return "aokiji_ice_partisan"
		9: # ADMIRAL_LIGHT · 키자루
			return "kizaru_yasakani"
		10: # OP_LAW · 로우
			return "law_room_slash"
		11: # OP_SHANKS · 샹크스
			return "shanks_haki_slash"
		12: # NARUTO_ITACHI · 이타치
			if mid.find("amaterasu") >= 0 or mid.find("tsukuyomi") >= 0:
				return "raven_obsidian"
			if mid.find("yasaka") >= 0:
				return "raven_magatama"
			return "raven_crow_fire"
		13: # NARUTO_PAIN · 페인
			return "astra_gravity"
		14: # LOL_YASUO · 야스오
			return "yasuo_tornado"
		15: # LOL_LEESIN · 리신
			return "leesin_sonic"
		16: # LOL_ZED · 제드
			return "zed_shuriken"
		17: # LOL_LUX · 럭스
			return "lux_starlight"
		18: # OP_KAIDO · 카이도우
			if mid.find("gust") >= 0 or p_kind == ProjKind.TORNADO_MINI:
				return "drake_gust"
			return "drake_flame_breath"
	return ""


static func _normalize_vfx_style(raw_style: String) -> String:
	var st := raw_style.to_lower().strip_edges()
	match st:
		"magma", "magma_eruption":
			return "akainu_magma_fist"
		"amaterasu", "black_flame":
			return "raven_obsidian"
		"yasaka", "magatama":
			return "raven_magatama"
		"wind_rasen", "rasenshuriken":
			return "spiral_shuriken"
		"rasengan":
			return "spiral_vortex"
		"bijuu", "bijuudama":
			return "spiral_beast"
		"gravity", "blackhole":
			return "gravity_singularity"
		"rinnegan", "chibaku":
			return "astra_gravity"
		"lux_singularity", "prism":
			return "lux_starlight"
		"shadow", "galaxy":
			return "zed_shuriken"
		"dragon_gust":
			return "drake_gust"
		_:
			return st


func setup(params: Dictionary) -> void:
	kind = params.get("kind", ProjKind.ESPER_WAVE)
	owner_fighter = params.get("owner", null)
	locked_target = params.get("locked_target", null)
	velocity = params.get("velocity", Vector3.ZERO)
	if not velocity.is_finite():
		velocity = Vector3.ZERO
	gravity = float(params.get("gravity", 0.0))
	if not is_finite(gravity):
		gravity = 0.0
	damage = float(params.get("damage", 5.0))
	kb_horiz = float(params.get("kb_horiz", 10.5))
	kb_vert = float(params.get("kb_vert", 3.0))
	hitstun = float(params.get("hitstun", 0.48))
	hit_radius = maxf(0.15, float(params.get("hit_radius", 0.9)))
	explode_radius = maxf(0.0, float(params.get("explode_radius", 0.0)))
	is_strong_mp = bool(params.get("is_strong_mp", false))
	gains_mp = bool(params.get("gains_mp", false))
	breaks_guard = bool(params.get("breaks_guard", false))
	causes_knockdown = bool(params.get("causes_knockdown", false))
	opens_chase = bool(params.get("opens_chase", false))
	sonic_mark_duration = maxf(0.0, float(params.get("sonic_mark_duration", 0.0)))
	hit_reaction_kind = str(params.get("hit_reaction_kind", ""))
	hero_acc_id = int(params.get("hero_acc_id", -1))
	move_id = str(params.get("move_id", ""))
	is_awakened = bool(params.get("is_awakened", false))
	vfx_style = str(params.get("vfx_style", ""))
	if vfx_style == "" and hero_acc_id >= 0:
		vfx_style = resolve_hero_vfx_style(hero_acc_id, kind, move_id, is_awakened)
	homing_strength = maxf(0.0, float(params.get("homing", 0.0)))
	fx_color = params.get("color", Color(0.85, 0.35, 1.0))
	lifetime = clampf(float(params.get("lifetime", 2.5)), 0.05, 10.0)
	spin_speed = 0.0
	_spin_axis = "x"
	_spin_speed_b = 0.0
	_spin_axis_b = "y"
	_elapsed = 0.0
	_trail_timer = 0.0
	_keep_upright = false
	_base_pitch_rad = 0.0
	_target_visual_scale = 1.0
	_done = false
	_build_visual()


# ==============================================================================
# STATIC RESOURCE CACHES (Meshes, Textures, Shaders, Materials — Zero Node Leaks)
# ==============================================================================

static func _load_vfx_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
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
	_tex_cache[path] = tex
	return tex


static func _get_outline_mat(width: float = 0.015, col: Color = Color(0.04, 0.03, 0.07, 1.0)) -> ShaderMaterial:
	var key := "ol:%.3f:%s" % [width, col.to_html()]
	if _outline_cache.has(key):
		return _outline_cache[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = OUTLINE_SHADER
	m.set_shader_parameter("outline_color", col)
	m.set_shader_parameter("outline_width", width)
	_outline_cache[key] = m
	return m


static func _make_toon_solid_mat(
	col: Color,
	rim_col: Color,
	rim_strength: float = 0.32,
	spec_strength: float = 0.24,
	outline_w: float = 0.014
) -> ShaderMaterial:
	var key := "toon:%s:%s:%.2f:%.2f:%.3f" % [col.to_html(), rim_col.to_html(), rim_strength, spec_strength, outline_w]
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("rim_color", rim_col)
	m.set_shader_parameter("rim_strength", rim_strength)
	m.set_shader_parameter("specular_strength", spec_strength)
	if outline_w > 0.0005:
		m.next_pass = _get_outline_mat(outline_w)
	_mat_cache[key] = m
	return m


static func _make_fx_mat(cfg: Dictionary) -> ShaderMaterial:
	var m_mode: float = float(cfg.get("mode", 0.0))
	var core_c: Color = cfg.get("core", Color(0.98, 0.96, 0.88))
	var pri_c: Color = cfg.get("primary", Color(0.95, 0.42, 0.14))
	var sec_c: Color = cfg.get("secondary", Color(0.32, 0.08, 0.06))
	var ink_c: Color = cfg.get("ink", Color(0.05, 0.03, 0.07))
	var intens: float = clampf(float(cfg.get("intensity", 1.24)), 0.3, 1.48)
	var f_pow: float = float(cfg.get("fresnel_power", 2.0))
	var f_str: float = float(cfg.get("fresnel_strength", 0.72))
	var alpha: float = clampf(float(cfg.get("base_alpha", 0.88)), 0.05, 0.96)
	var scr_spd: float = float(cfg.get("scroll_speed", 4.2))
	var scr_dir: Vector2 = cfg.get("scroll_dir", Vector2(0.0, -1.0))
	var tile: Vector2 = cfg.get("uv_tile", Vector2.ONE)
	var spn: float = float(cfg.get("spin_speed", 0.0))
	var wob: float = float(cfg.get("wobble", 0.0))
	var dcore: float = float(cfg.get("dark_core", 0.0))
	var fade_e: float = float(cfg.get("fade_ends", 0.0))
	var bb: float = float(cfg.get("billboard", 0.0))
	var tex_path: String = str(cfg.get("tex", ""))
	var is_alpha: float = float(cfg.get("tex_is_alpha", 1.0))
	var prio: int = int(cfg.get("render_priority", 0))

	var key := "fx:%.1f:%s:%s:%s:%s:%.2f:%.1f:%.2f:%.2f:%.1f:%.2f:%.2f:%.1f:%.1f:%.3f:%.1f:%.1f:%.1f:%s:%.1f:%d:%d" % [
		m_mode, core_c.to_html(), pri_c.to_html(), sec_c.to_html(), ink_c.to_html(),
		intens, f_pow, f_str, alpha, scr_spd, scr_dir.x, scr_dir.y, tile.x, tile.y, wob, spn, dcore, fade_e, tex_path, is_alpha, int(bb > 0.5), prio
	]
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial

	var m := ShaderMaterial.new()
	m.shader = CORE_SHADER
	m.render_priority = prio
	m.set_shader_parameter("mode", m_mode)
	m.set_shader_parameter("core_color", core_c)
	m.set_shader_parameter("primary_color", pri_c)
	m.set_shader_parameter("secondary_color", sec_c)
	m.set_shader_parameter("ink_color", ink_c)
	m.set_shader_parameter("intensity", intens)
	m.set_shader_parameter("fresnel_power", f_pow)
	m.set_shader_parameter("fresnel_strength", f_str)
	m.set_shader_parameter("base_alpha", alpha)
	m.set_shader_parameter("scroll_speed", scr_spd)
	m.set_shader_parameter("scroll_dir", scr_dir)
	m.set_shader_parameter("uv_tile", tile)
	m.set_shader_parameter("spin_speed", spn)
	m.set_shader_parameter("wobble", wob)
	m.set_shader_parameter("dark_core", dcore)
	m.set_shader_parameter("fade_ends", fade_e)
	m.set_shader_parameter("life_fade", 1.0)
	m.set_shader_parameter("billboard_mode", bb)
	m.set_shader_parameter("tex_is_alpha", is_alpha)
	if tex_path != "":
		var tex := _load_vfx_tex(tex_path)
		if tex != null:
			m.set_shader_parameter("vfx_tex", tex)
			m.set_shader_parameter("use_vfx_tex", 1.0)
		else:
			m.set_shader_parameter("use_vfx_tex", 0.0)
	else:
		m.set_shader_parameter("use_vfx_tex", 0.0)
	_mat_cache[key] = m
	return m


static func _get_cached_sphere(rad: float, radial_segs: int = 16, rings: int = 10) -> SphereMesh:
	var key := "sph:%.3f:%d:%d" % [rad, radial_segs, rings]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as SphereMesh
	var sm := SphereMesh.new()
	sm.radius = rad
	sm.height = rad * 2.0
	sm.radial_segments = radial_segs
	sm.rings = rings
	_mesh_cache[key] = sm
	return sm


static func _get_cached_cyl(top_r: float, bot_r: float, height: float, radial_segs: int = 12, cap_top: bool = true, cap_bot: bool = true) -> CylinderMesh:
	var key := "cyl:%.3f:%.3f:%.3f:%d:%d:%d" % [top_r, bot_r, height, radial_segs, int(cap_top), int(cap_bot)]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as CylinderMesh
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = radial_segs
	cm.cap_top = cap_top
	cm.cap_bottom = cap_bot
	_mesh_cache[key] = cm
	return cm


static func _get_cached_torus(inner_r: float, outer_r: float, rings: int = 20, ring_segs: int = 8) -> TorusMesh:
	var key := "tor:%.3f:%.3f:%d:%d" % [inner_r, outer_r, rings, ring_segs]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as TorusMesh
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = rings
	tm.ring_segments = ring_segs
	_mesh_cache[key] = tm
	return tm


static func _get_unit_quad() -> QuadMesh:
	if _mesh_cache.has("uquad"):
		return _mesh_cache["uquad"] as QuadMesh
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_mesh_cache["uquad"] = q
	return q


static func _get_unit_plane() -> PlaneMesh:
	if _mesh_cache.has("uplane"):
		return _mesh_cache["uplane"] as PlaneMesh
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	_mesh_cache["uplane"] = p
	return p


# ==============================================================================
# CUSTOM SCULPTED PROCEDURAL 3D PROJECTILE MESHES (SurfaceTool, Cached)
# ==============================================================================

static func _get_radial_fins_mesh(fin_count: int = 3, length: float = 1.55, width: float = 0.78, z_front: float = 0.22) -> ArrayMesh:
	var key := "fins:%d:%.2f:%.2f:%.2f" % [fin_count, length, width, z_front]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var z_back := z_front - length
	for i in fin_count:
		var ang := (PI * float(i)) / float(fin_count)
		var rx := cos(ang) * hw
		var ry := sin(ang) * hw
		var p_fl := Vector3(-rx, -ry, z_front)
		var p_fr := Vector3(rx, ry, z_front)
		var p_bl := Vector3(-rx, -ry, z_back)
		var p_br := Vector3(rx, ry, z_back)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p_fl)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p_fr)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p_br)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p_fl)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p_br)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p_bl)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache[key] = mesh_res
	return mesh_res


static func _get_lightning_bolt_fins_mesh(fin_count: int = 3, length: float = 1.56, width: float = 0.62, z_front: float = 0.72) -> ArrayMesh:
	var key := "bolt_fins:%d:%.2f:%.2f:%.2f" % [fin_count, length, width, z_front]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var z_back := z_front - length
	for i in fin_count:
		var ang := (PI * float(i)) / float(fin_count)
		var rx := cos(ang) * hw
		var ry := sin(ang) * hw
		var p_bl := Vector3(-rx, -ry, z_back)
		var p_br := Vector3(rx, ry, z_back)
		var p_fl := Vector3(-rx, -ry, z_front)
		var p_fr := Vector3(rx, ry, z_front)
		# Map lightning_ink_bolt.png horizontally (UV.x = back -> front, UV.y = 0 -> 1 across fin width)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p_bl)
		st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p_br)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p_fr)
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(p_bl)
		st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p_fr)
		st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(p_fl)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache[key] = mesh_res
	return mesh_res


static func _get_flame_wake_mesh() -> ArrayMesh:
	if _mesh_cache.has("flame_wake"):
		return _mesh_cache["flame_wake"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 12
	var segs := 18
	for r in rings:
		var t0 := float(r) / float(rings)
		var t1 := float(r + 1) / float(rings)
		var z0 := lerpf(0.24, -1.36, t0)
		var z1 := lerpf(0.24, -1.36, t1)
		var rad0 := lerpf(0.42, 0.04, pow(t0, 0.92)) * (1.0 + 0.16 * sin(t0 * PI))
		var rad1 := lerpf(0.42, 0.04, pow(t1, 0.92)) * (1.0 + 0.16 * sin(t1 * PI))
		var tw0 := -t0 * 1.65
		var tw1 := -t1 * 1.65
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var fl0 := 1.0 + 0.22 * sin(u0 * TAU * 5.0 - t0 * 3.6)
			var fl1 := 1.0 + 0.22 * sin(u1 * TAU * 5.0 - t0 * 3.6)
			var fl0b := 1.0 + 0.22 * sin(u0 * TAU * 5.0 - t1 * 3.6)
			var fl1b := 1.0 + 0.22 * sin(u1 * TAU * 5.0 - t1 * 3.6)
			var a0 := u0 * TAU + tw0
			var a1 := u1 * TAU + tw0
			var b0 := u0 * TAU + tw1
			var b1 := u1 * TAU + tw1
			var p00 := Vector3(cos(a0) * rad0 * fl0, sin(a0) * rad0 * fl0, z0)
			var p10 := Vector3(cos(a1) * rad0 * fl1, sin(a1) * rad0 * fl1, z0)
			var p01 := Vector3(cos(b0) * rad1 * fl0b, sin(b0) * rad1 * fl0b, z1)
			var p11 := Vector3(cos(b1) * rad1 * fl1b, sin(b1) * rad1 * fl1b, z1)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t1)); st.add_vertex(p01)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["flame_wake"] = mesh_res
	return mesh_res


static func _get_ice_lance_mesh() -> ArrayMesh:
	if _mesh_cache.has("ice_lance"):
		return _mesh_cache["ice_lance"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	# Stations along Z: [z, radius, twist_rad, asym]
	var stations := [
		[-0.84, 0.014, 0.2, 0.0],
		[-0.36, 0.092, 0.08, 0.14],
		[-0.08, 0.145, 0.0, 0.18],
		[0.06, 0.112, 0.0, 0.10],
		[0.26, 0.215, 0.0, 0.22],
		[0.54, 0.125, 0.0, 0.16],
		[0.96, 0.004, 0.0, 0.0],
	]
	var rings: Array = []
	for st_i in stations.size():
		var z := float(stations[st_i][0])
		var r := float(stations[st_i][1])
		var tw := float(stations[st_i][2])
		var asym := float(stations[st_i][3])
		var ring := PackedVector3Array()
		for s in sides:
			var a := (TAU * float(s) / float(sides)) + tw
			var rv := r * (1.0 + asym * (1.0 if s % 2 == 0 else -0.65))
			ring.append(Vector3(cos(a) * rv, sin(a) * rv, z))
		rings.append(ring)

	for r_i in stations.size() - 1:
		var r0: PackedVector3Array = rings[r_i]
		var r1: PackedVector3Array = rings[r_i + 1]
		var v0 := float(r_i) / float(stations.size() - 1)
		var v1 := float(r_i + 1) / float(stations.size() - 1)
		for s in sides:
			var sn := (s + 1) % sides
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)
			# Unindexed per-quad flat facet normals for crisp crystal bevels
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[sn])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["ice_lance"] = mesh_res
	return mesh_res


static func _get_ice_fin_mesh() -> ArrayMesh:
	if _mesh_cache.has("ice_fin"):
		return _mesh_cache["ice_fin"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p_root_f := Vector3(0.0, 0.08, 0.22)
	var p_root_b := Vector3(0.0, 0.06, -0.18)
	var p_mid_l := Vector3(-0.045, 0.22, -0.08)
	var p_mid_r := Vector3(0.045, 0.22, -0.08)
	var p_tip := Vector3(0.0, 0.34, -0.44)
	var tris := [
		[p_root_f, p_mid_r, p_tip],
		[p_root_f, p_tip, p_mid_l],
		[p_root_f, p_root_b, p_mid_r],
		[p_root_f, p_mid_l, p_root_b],
		[p_root_b, p_tip, p_mid_r],
		[p_root_b, p_mid_l, p_tip],
	]
	for t in tris:
		st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(t[0])
		st.set_uv(Vector2(1.0, 0.5)); st.add_vertex(t[1])
		st.set_uv(Vector2(0.5, 1.0)); st.add_vertex(t[2])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["ice_fin"] = mesh_res
	return mesh_res


static func _get_shuriken_4blade_mesh() -> ArrayMesh:
	if _mesh_cache.has("shuriken_4blade"):
		return _mesh_cache["shuriken_4blade"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 8
	for b_idx in 4:
		var base_a := float(b_idx) * PI * 0.5
		var stations: Array = []
		for i in segs + 1:
			var t := float(i) / float(segs)
			var rad := lerpf(0.145, 0.58, t)
			var sweep := 0.54 * pow(t, 1.25)
			var chord := lerpf(0.145, 0.008, pow(t, 0.92)) * (1.0 + 0.36 * sin(t * PI))
			var th := lerpf(0.036, 0.004, t)
			var a_mid := base_a + sweep
			var dir_r := Vector3(cos(a_mid), 0.0, sin(a_mid))
			var tan_r := Vector3(-sin(a_mid), 0.0, cos(a_mid))
			var center := dir_r * rad
			var p_lead := center + tan_r * (chord * 0.65)
			var p_trail := center - tan_r * (chord * 0.35)
			var p_top := center + Vector3(0.0, th, 0.0)
			var p_bot := center - Vector3(0.0, th, 0.0)
			stations.append([p_lead, p_top, p_trail, p_bot])

		for i in segs:
			var v0 := float(i) / float(segs)
			var v1 := float(i + 1) / float(segs)
			var r0: Array = stations[i]
			var r1: Array = stations[i + 1]
			for s in 4:
				var sn := (s + 1) % 4
				var u0 := float(s) * 0.25
				var u1 := float(s + 1) * 0.25
				st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
				st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[sn])
				st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
				st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
				st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
				st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["shuriken_4blade"] = mesh_res
	return mesh_res


static func _get_yasaka_magatama_mesh() -> ArrayMesh:
	if _mesh_cache.has("yasaka_magatama"):
		return _mesh_cache["yasaka_magatama"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 14
	var rad_segs := 10
	for m_idx in 3:
		var base_a := (TAU * float(m_idx)) / 3.0
		var rings: Array = []
		for i in segs + 1:
			var t := float(i) / float(segs)
			var arc_a := base_a + t * 1.62
			var orbit_r := lerpf(0.38, 0.56, sin(t * PI * 0.68))
			var center := Vector3(cos(arc_a) * orbit_r, sin(t * PI) * 0.04, sin(arc_a) * orbit_r)
			var tube_r := lerpf(0.145, 0.015, pow(t, 0.85)) * (0.45 + 0.55 * sin(minf(t * 4.5, PI * 0.5)))
			var fwd := Vector3(-sin(arc_a), 0.0, cos(arc_a)).normalized()
			var side := fwd.cross(Vector3.UP).normalized()
			var up_v := side.cross(fwd).normalized()
			var ring := PackedVector3Array()
			for j in rad_segs + 1:
				var aj := (TAU * float(j)) / float(rad_segs)
				ring.append(center + (side * cos(aj) + up_v * sin(aj)) * tube_r)
			rings.append(ring)
		for i in segs:
			var r0: PackedVector3Array = rings[i]
			var r1: PackedVector3Array = rings[i + 1]
			var v0 := float(i) / float(segs)
			var v1 := float(i + 1) / float(segs)
			for j in rad_segs:
				var u0 := float(j) / float(rad_segs)
				var u1 := float(j + 1) / float(rad_segs)
				st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[j])
				st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[j + 1])
				st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[j + 1])
				st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[j])
				st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[j + 1])
				st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[j])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["yasaka_magatama"] = mesh_res
	return mesh_res


static func _get_kunai_blade_mesh() -> ArrayMesh:
	if _mesh_cache.has("kunai_blade"):
		return _mesh_cache["kunai_blade"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Diamond-section leaf kunai extending along +Z
	var stations := [
		[-0.03, 0.042, 0.020],
		[0.06, 0.115, 0.036],
		[0.18, 0.145, 0.044],
		[0.36, 0.088, 0.028],
		[0.58, 0.003, 0.003],
	]
	var rings: Array = []
	for s_info in stations:
		var z := float(s_info[0])
		var w := float(s_info[1])
		var th := float(s_info[2])
		rings.append(PackedVector3Array([
			Vector3(w, 0.0, z),
			Vector3(0.0, th, z),
			Vector3(-w, 0.0, z),
			Vector3(0.0, -th, z),
		]))
	for i in stations.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var v0 := float(i) / float(stations.size() - 1)
		var v1 := float(i + 1) / float(stations.size() - 1)
		for s in 4:
			var sn := (s + 1) % 4
			var u0 := float(s) * 0.25
			var u1 := float(s + 1) * 0.25
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[sn])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["kunai_blade"] = mesh_res
	return mesh_res


static func _get_open_taper_cone_mesh(z_front: float, z_back: float, r_front: float, r_back: float, segs: int = 16) -> ArrayMesh:
	var key := "otc:%.2f:%.2f:%.2f:%.2f:%d" % [z_front, z_back, r_front, r_back, segs]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	for r in rings:
		var t0 := float(r) / float(rings)
		var t1 := float(r + 1) / float(rings)
		var z0 := lerpf(z_front, z_back, t0)
		var z1 := lerpf(z_front, z_back, t1)
		var rad0 := lerpf(r_front, r_back, t0)
		var rad1 := lerpf(r_front, r_back, t1)
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var a0 := u0 * TAU
			var a1 := u1 * TAU
			var p00 := Vector3(cos(a0) * rad0, sin(a0) * rad0, z0)
			var p10 := Vector3(cos(a1) * rad0, sin(a1) * rad0, z0)
			var p01 := Vector3(cos(a0) * rad1, sin(a0) * rad1, z1)
			var p11 := Vector3(cos(a1) * rad1, sin(a1) * rad1, z1)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, 1.0 - t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, 1.0 - t1)); st.add_vertex(p01)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache[key] = mesh_res
	return mesh_res


static func _get_crescent_wave_mesh() -> ArrayMesh:
	if _mesh_cache.has("crescent_wave"):
		return _mesh_cache["crescent_wave"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var outer_r := 1.42
	var inner_r := 0.56
	var z_off := -0.96
	var slices: Array = []
	for i in segs + 1:
		var t := float(i) / float(segs)
		var a := lerpf(-1.16, 1.16, t)
		var pinch := pow(sin(t * PI), 0.68)
		var r_out := outer_r
		var r_in := lerpf(outer_r - 0.03, inner_r, pinch)
		var r_crest := lerpf(r_in, r_out, 0.72)
		var h_crest := 0.13 * pinch
		var dir := Vector3(sin(a), 0.0, cos(a))
		var p_in := dir * r_in + Vector3(0.0, 0.0, z_off)
		var p_top := dir * r_crest + Vector3(0.0, h_crest, z_off)
		var p_bot := dir * r_crest + Vector3(0.0, -h_crest, z_off)
		var p_out := dir * r_out + Vector3(0.0, 0.0, z_off)
		slices.append([p_in, p_top, p_out, p_bot])

	# Upper bevel (in -> top -> out) + lower bevel (in -> out -> bot) so UV.y = 0 at tail, 1 at razor edge!
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var s0: Array = slices[i]
		var s1: Array = slices[i + 1]
		# Top trail -> crest (UV.y 0.0 -> 0.72)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(s0[0])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(s1[0])
		st.set_uv(Vector2(u1, 0.72)); st.add_vertex(s1[1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(s0[0])
		st.set_uv(Vector2(u1, 0.72)); st.add_vertex(s1[1])
		st.set_uv(Vector2(u0, 0.72)); st.add_vertex(s0[1])
		# Top crest -> razor edge (UV.y 0.72 -> 1.0)
		st.set_uv(Vector2(u0, 0.72)); st.add_vertex(s0[1])
		st.set_uv(Vector2(u1, 0.72)); st.add_vertex(s1[1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(s1[2])
		st.set_uv(Vector2(u0, 0.72)); st.add_vertex(s0[1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(s1[2])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(s0[2])
		# Bottom trail -> crest -> edge
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(s0[0])
		st.set_uv(Vector2(u1, 0.72)); st.add_vertex(s1[3])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(s1[0])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(s0[0])
		st.set_uv(Vector2(u0, 0.72)); st.add_vertex(s0[3])
		st.set_uv(Vector2(u1, 0.72)); st.add_vertex(s1[3])
		st.set_uv(Vector2(u0, 0.72)); st.add_vertex(s0[3])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(s1[2])
		st.set_uv(Vector2(u1, 0.72)); st.add_vertex(s1[3])
		st.set_uv(Vector2(u0, 0.72)); st.add_vertex(s0[3])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(s0[2])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(s1[2])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["crescent_wave"] = mesh_res
	return mesh_res


static func _get_light_lance_mesh() -> ArrayMesh:
	if _mesh_cache.has("light_lance"):
		return _mesh_cache["light_lance"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stations := [
		[-0.78, 0.005],
		[-0.36, 0.082],
		[0.08, 0.128],
		[0.34, 0.142],
		[0.58, 0.068],
		[0.82, 0.003],
	]
	var sides := 8
	var rings: Array = []
	for st_info in stations:
		var z := float(st_info[0])
		var r := float(st_info[1])
		var ring := PackedVector3Array()
		for s in sides + 1:
			var a := (TAU * float(s)) / float(sides)
			var flare := 1.15 if s % 2 == 0 else 0.85
			ring.append(Vector3(cos(a) * r * flare, sin(a) * r * flare, z))
		rings.append(ring)
	for i in stations.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var v0 := float(i) / float(stations.size() - 1)
		var v1 := float(i + 1) / float(stations.size() - 1)
		for s in sides:
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[s + 1])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[s + 1])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[s + 1])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["light_lance"] = mesh_res
	return mesh_res


static func _get_double_helix_mesh() -> ArrayMesh:
	if _mesh_cache.has("double_helix"):
		return _mesh_cache["double_helix"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 32
	var turns := 2.15
	for strand in 2:
		var phase := float(strand) * PI
		for i in segs:
			var t0 := float(i) / float(segs)
			var t1 := float(i + 1) / float(segs)
			var z0 := lerpf(-0.78, 0.68, t0)
			var z1 := lerpf(-0.78, 0.68, t1)
			var r0 := lerpf(0.07, 0.25, sin(t0 * PI))
			var r1 := lerpf(0.07, 0.25, sin(t1 * PI))
			var a0 := t0 * TAU * turns + phase
			var a1 := t1 * TAU * turns + phase
			var w0 := sin(t0 * PI) * 0.068 + 0.014
			var w1 := sin(t1 * PI) * 0.068 + 0.014
			var p0_in := Vector3(cos(a0) * (r0 - w0), sin(a0) * (r0 - w0), z0)
			var p0_out := Vector3(cos(a0) * (r0 + w0), sin(a0) * (r0 + w0), z0)
			var p1_in := Vector3(cos(a1) * (r1 - w1), sin(a1) * (r1 - w1), z1)
			var p1_out := Vector3(cos(a1) * (r1 + w1), sin(a1) * (r1 + w1), z1)
			st.set_uv(Vector2(0.0, t0)); st.add_vertex(p0_in)
			st.set_uv(Vector2(1.0, t0)); st.add_vertex(p0_out)
			st.set_uv(Vector2(1.0, t1)); st.add_vertex(p1_out)
			st.set_uv(Vector2(0.0, t0)); st.add_vertex(p0_in)
			st.set_uv(Vector2(1.0, t1)); st.add_vertex(p1_out)
			st.set_uv(Vector2(0.0, t1)); st.add_vertex(p1_in)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["double_helix"] = mesh_res
	return mesh_res


static func _get_sonic_bullet_mesh() -> ArrayMesh:
	if _mesh_cache.has("sonic_bullet"):
		return _mesh_cache["sonic_bullet"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings_info := [
		[-0.42, 0.02],
		[-0.18, 0.16],
		[0.08, 0.24],
		[0.28, 0.19],
		[0.46, 0.09],
		[0.58, 0.004],
	]
	var segs := 16
	var rings: Array = []
	for ri in rings_info:
		var z := float(ri[0])
		var r := float(ri[1])
		var ring := PackedVector3Array()
		for s in segs + 1:
			var a := (TAU * float(s)) / float(segs)
			ring.append(Vector3(cos(a) * r, sin(a) * r * 0.88, z))
		rings.append(ring)
	for i in rings_info.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var v0 := float(i) / float(rings_info.size() - 1)
		var v1 := float(i + 1) / float(rings_info.size() - 1)
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[s + 1])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[s + 1])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[s + 1])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["sonic_bullet"] = mesh_res
	return mesh_res


static func _get_tornado_funnel_mesh() -> ArrayMesh:
	if _mesh_cache.has("tornado_funnel"):
		return _mesh_cache["tornado_funnel"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 12
	var segs := 20
	for r in rings:
		var t0 := float(r) / float(rings)
		var t1 := float(r + 1) / float(rings)
		var y0 := lerpf(-0.56, 1.04, t0)
		var y1 := lerpf(-0.56, 1.04, t1)
		var rad0 := lerpf(0.14, 0.66, pow(t0, 1.15))
		var rad1 := lerpf(0.14, 0.66, pow(t1, 1.15))
		var tw0 := t0 * 2.1
		var tw1 := t1 * 2.1
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var lob0 := 1.0 + 0.12 * sin(u0 * TAU * 4.0)
			var lob1 := 1.0 + 0.12 * sin(u1 * TAU * 4.0)
			var a0 := u0 * TAU + tw0
			var a1 := u1 * TAU + tw0
			var b0 := u0 * TAU + tw1
			var b1 := u1 * TAU + tw1
			var p00 := Vector3(cos(a0) * rad0 * lob0, y0, sin(a0) * rad0 * lob0)
			var p10 := Vector3(cos(a1) * rad0 * lob1, y0, sin(a1) * rad0 * lob1)
			var p01 := Vector3(cos(b0) * rad1 * lob0, y1, sin(b0) * rad1 * lob0)
			var p11 := Vector3(cos(b1) * rad1 * lob1, y1, sin(b1) * rad1 * lob1)
			st.set_uv(Vector2(u0, t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, t0)); st.add_vertex(p10)
			st.set_uv(Vector2(u1, t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, t0)); st.add_vertex(p00)
			st.set_uv(Vector2(u1, t1)); st.add_vertex(p11)
			st.set_uv(Vector2(u0, t1)); st.add_vertex(p01)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["tornado_funnel"] = mesh_res
	return mesh_res


static func _get_tornado_helix_mesh() -> ArrayMesh:
	if _mesh_cache.has("tornado_helix"):
		return _mesh_cache["tornado_helix"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 28
	var turns := 1.45
	for strand in 3:
		var phase := float(strand) * (TAU / 3.0)
		for i in segs:
			var t0 := float(i) / float(segs)
			var t1 := float(i + 1) / float(segs)
			var y0 := lerpf(-0.46, 0.98, t0)
			var y1 := lerpf(-0.46, 0.98, t1)
			var rad0 := lerpf(0.20, 0.78, pow(t0, 1.12))
			var rad1 := lerpf(0.20, 0.78, pow(t1, 1.12))
			var a0 := t0 * TAU * turns + phase
			var a1 := t1 * TAU * turns + phase
			var hh0 := sin(t0 * PI) * 0.13 + 0.02
			var hh1 := sin(t1 * PI) * 0.13 + 0.02
			var c0 := Vector3(cos(a0) * rad0, y0, sin(a0) * rad0)
			var c1 := Vector3(cos(a1) * rad1, y1, sin(a1) * rad1)
			st.set_uv(Vector2(t0, 0.0)); st.add_vertex(c0 - Vector3(0.0, hh0, 0.0))
			st.set_uv(Vector2(t0, 1.0)); st.add_vertex(c0 + Vector3(0.0, hh0, 0.0))
			st.set_uv(Vector2(t1, 1.0)); st.add_vertex(c1 + Vector3(0.0, hh1, 0.0))
			st.set_uv(Vector2(t0, 0.0)); st.add_vertex(c0 - Vector3(0.0, hh0, 0.0))
			st.set_uv(Vector2(t1, 1.0)); st.add_vertex(c1 + Vector3(0.0, hh1, 0.0))
			st.set_uv(Vector2(t1, 0.0)); st.add_vertex(c1 - Vector3(0.0, hh1, 0.0))
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["tornado_helix"] = mesh_res
	return mesh_res


static func _get_bat_mesh() -> ArrayMesh:
	if _mesh_cache.has("bat_lathe"):
		return _mesh_cache["bat_lathe"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile := [
		[-0.60, 0.005],
		[-0.58, 0.058],
		[-0.53, 0.056],
		[-0.51, 0.032],
		[-0.18, 0.034],
		[0.05, 0.056],
		[0.26, 0.094],
		[0.48, 0.102],
		[0.57, 0.088],
		[0.61, 0.044],
		[0.62, 0.003],
	]
	var segs := 16
	var rings: Array = []
	for pt in profile:
		var y := float(pt[0])
		var r := float(pt[1])
		var ring := PackedVector3Array()
		for s in segs + 1:
			var a := (TAU * float(s)) / float(segs)
			ring.append(Vector3(cos(a) * r, y, sin(a) * r))
		rings.append(ring)
	for i in profile.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var v0 := float(i) / float(profile.size() - 1)
		var v1 := float(i + 1) / float(profile.size() - 1)
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[s + 1])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[s + 1])
			st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
			st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[s + 1])
			st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["bat_lathe"] = mesh_res
	return mesh_res


static func _get_bomb_fuse_mesh() -> ArrayMesh:
	if _mesh_cache.has("bomb_fuse"):
		return _mesh_cache["bomb_fuse"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := PackedVector3Array([
		Vector3(0.0, 0.34, 0.0),
		Vector3(0.03, 0.41, -0.02),
		Vector3(0.08, 0.47, -0.06),
		Vector3(0.14, 0.50, -0.12),
	])
	var rads := PackedFloat32Array([0.028, 0.026, 0.024, 0.020])
	var segs := 8
	var rings: Array = []
	for i in pts.size():
		var tangent: Vector3 = (pts[1] - pts[0]) if i == 0 else ((pts[i] - pts[i - 1]) if i == pts.size() - 1 else (pts[i + 1] - pts[i - 1]))
		tangent = tangent.normalized()
		var up_r := Vector3.RIGHT if absf(tangent.y) > 0.92 else Vector3.UP
		var s_a: Vector3 = tangent.cross(up_r).normalized()
		var s_b: Vector3 = tangent.cross(s_a).normalized()
		var ring := PackedVector3Array()
		for j in segs + 1:
			var a := (TAU * float(j)) / float(segs)
			ring.append(pts[i] + (s_a * cos(a) + s_b * sin(a)) * rads[i])
		rings.append(ring)
	for i in pts.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for j in segs:
			st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(r0[j])
			st.set_uv(Vector2(1.0, 0.0)); st.add_vertex(r0[j + 1])
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(r1[j + 1])
			st.set_uv(Vector2(0.0, 0.0)); st.add_vertex(r0[j])
			st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(r1[j + 1])
			st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(r1[j])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["bomb_fuse"] = mesh_res
	return mesh_res


static func _st_add_tri_outward(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2,
	outward_hint: Vector3
) -> void:
	var n := (c - a).cross(b - a)
	if n.dot(outward_hint) >= 0.0:
		st.set_uv(uv_a); st.add_vertex(a)
		st.set_uv(uv_b); st.add_vertex(b)
		st.set_uv(uv_c); st.add_vertex(c)
	else:
		st.set_uv(uv_a); st.add_vertex(a)
		st.set_uv(uv_c); st.add_vertex(c)
		st.set_uv(uv_b); st.add_vertex(b)


static func _st_add_quad_outward(
	st: SurfaceTool,
	p00: Vector3,
	p10: Vector3,
	p11: Vector3,
	p01: Vector3,
	u00: Vector2,
	u10: Vector2,
	u11: Vector2,
	u01: Vector2,
	outward_hint: Vector3
) -> void:
	_st_add_tri_outward(st, p00, p10, p11, u00, u10, u11, outward_hint)
	_st_add_tri_outward(st, p00, p11, p01, u00, u11, u01, outward_hint)


static func _st_add_beveled_prism(
	st: SurfaceTool,
	xf: Transform3D,
	half: Vector3,
	bevel_xy: float = 0.28,
	front_taper: float = 0.88,
	back_taper: float = 0.92
) -> void:
	var c_world := xf.origin
	var b := clampf(bevel_xy, 0.08, 0.46)
	var hx := half.x
	var hy := half.y
	var hz := half.z
	var pts2 := [
		Vector2(hx, hy * (1.0 - b)),
		Vector2(hx * (1.0 - b), hy),
		Vector2(-hx * (1.0 - b), hy),
		Vector2(-hx, hy * (1.0 - b)),
		Vector2(-hx, -hy * (1.0 - b)),
		Vector2(-hx * (1.0 - b), -hy),
		Vector2(hx * (1.0 - b), -hy),
		Vector2(hx, -hy * (1.0 - b)),
	]
	var z_slices := [-hz, -hz * 0.42, hz * 0.42, hz]
	var scl_slices := [back_taper, 1.0, 1.0, front_taper]
	var rings: Array = []
	for zi in z_slices.size():
		var ring := PackedVector3Array()
		var zz := float(z_slices[zi])
		var sc := float(scl_slices[zi])
		for pt in pts2:
			ring.append(xf * Vector3(pt.x * sc, pt.y * sc, zz))
		rings.append(ring)

	for zi in z_slices.size() - 1:
		var r0: PackedVector3Array = rings[zi]
		var r1: PackedVector3Array = rings[zi + 1]
		var v0 := float(zi) / float(z_slices.size() - 1)
		var v1 := float(zi + 1) / float(z_slices.size() - 1)
		for s in 8:
			var sn := (s + 1) % 8
			var u0 := float(s) / 8.0
			var u1 := float(s + 1) / 8.0
			var mid := (r0[s] + r0[sn] + r1[sn] + r1[s]) * 0.25
			_st_add_quad_outward(
				st, r0[s], r0[sn], r1[sn], r1[s],
				Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1),
				mid - c_world
			)

	var c_back := xf * Vector3(0.0, 0.0, -hz * 1.02)
	var c_front := xf * Vector3(0.0, 0.0, hz * 1.02)
	var r_back: PackedVector3Array = rings[0]
	var r_front: PackedVector3Array = rings[rings.size() - 1]
	var dir_back := xf.basis * Vector3(0.0, 0.0, -1.0)
	var dir_front := xf.basis * Vector3(0.0, 0.0, 1.0)
	for s in 8:
		var sn := (s + 1) % 8
		_st_add_tri_outward(st, c_back, r_back[sn], r_back[s], Vector2(0.5, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0), dir_back)
		_st_add_tri_outward(st, c_front, r_front[s], r_front[sn], Vector2(0.5, 1.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0), dir_front)


static func _st_add_taper_spike(
	st: SurfaceTool,
	xf: Transform3D,
	base_r: float,
	length: float,
	sides: int = 6,
	mid_bulge: float = 1.15
) -> void:
	var c_base := xf.origin
	var dir_f := (xf.basis * Vector3(0.0, 0.0, 1.0)).normalized()
	var z_vals := [0.0, length * 0.28, length]
	var r_vals := [base_r, base_r * mid_bulge, 0.004]
	var rings: Array = []
	for zi in z_vals.size():
		var ring := PackedVector3Array()
		var zz := float(z_vals[zi])
		var rr := float(r_vals[zi])
		for s in sides:
			var a := (TAU * float(s)) / float(sides)
			ring.append(xf * Vector3(cos(a) * rr, sin(a) * rr, zz))
		rings.append(ring)
	for zi in z_vals.size() - 1:
		var r0: PackedVector3Array = rings[zi]
		var r1: PackedVector3Array = rings[zi + 1]
		var v0 := float(zi) / float(z_vals.size() - 1)
		var v1 := float(zi + 1) / float(z_vals.size() - 1)
		for s in sides:
			var sn := (s + 1) % sides
			var u0 := float(s) / float(sides)
			var u1 := float(s + 1) / float(sides)
			var mid := (r0[s] + r0[sn] + r1[sn] + r1[s]) * 0.25
			_st_add_quad_outward(
				st, r0[s], r0[sn], r1[sn], r1[s],
				Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1),
				mid - (c_base + dir_f * (length * 0.35))
			)
	var r_b: PackedVector3Array = rings[0]
	for s in sides:
		var sn := (s + 1) % sides
		_st_add_tri_outward(st, c_base, r_b[sn], r_b[s], Vector2(0.5, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 0.0), -dir_f)


static func _get_sculpted_fist_mesh() -> ArrayMesh:
	if _mesh_cache.has("sculpted_fist"):
		return _mesh_cache["sculpted_fist"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Palm body
	_st_add_beveled_prism(st, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.04)), Vector3(0.27, 0.21, 0.23), 0.32, 0.94, 0.88)
	# 4 curled finger knuckles across X (staggered naturally along Z and arched in Y)
	var f_xs := [-0.198, -0.066, 0.066, 0.198]
	var f_zs := [0.27, 0.30, 0.28, 0.24]
	var f_ys := [0.06, 0.08, 0.065, 0.04]
	var f_ws := [0.062, 0.066, 0.064, 0.058]
	for i in 4:
		var kx := float(f_xs[i])
		var kz := float(f_zs[i])
		var ky := float(f_ys[i])
		var kw := float(f_ws[i])
		# Upper knuckle ridge
		_st_add_beveled_prism(st, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-16.0)), Vector3(kx, ky, kz)), Vector3(kw, 0.088, 0.105), 0.36, 0.84, 0.96)
		# Folded lower finger pad tucked beneath
		_st_add_beveled_prism(st, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(32.0)), Vector3(kx, ky - 0.145, kz - 0.045)), Vector3(kw * 0.94, 0.072, 0.088), 0.34, 0.86, 0.90)
	# Tucked thumb clamping across index/middle side
	var th_basis := Basis(Vector3.UP, deg_to_rad(28.0)) * Basis(Vector3.FORWARD, deg_to_rad(-24.0))
	_st_add_beveled_prism(st, Transform3D(th_basis, Vector3(-0.255, 0.055, 0.15)), Vector3(0.072, 0.082, 0.155), 0.38, 0.78, 0.95)
	# Sculpted wrist/forearm cuff tapering into wake
	_st_add_beveled_prism(st, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.03, -0.24)), Vector3(0.195, 0.172, 0.14), 0.36, 1.02, 0.80)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["sculpted_fist"] = mesh_res
	return mesh_res


static func _get_magma_crust_fist_mesh() -> ArrayMesh:
	if _mesh_cache.has("magma_crust_fist"):
		return _mesh_cache["magma_crust_fist"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Cracked basalt armor plates sitting slightly outside the molten fist core, leaving glowing lava fissures!
	_st_add_beveled_prism(st, Transform3D(Basis(Vector3.FORWARD, deg_to_rad(6.0)), Vector3(0.04, 0.15, -0.01)), Vector3(0.24, 0.095, 0.21), 0.24, 0.84, 0.88)
	_st_add_beveled_prism(st, Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-8.0)), Vector3(-0.04, -0.18, 0.01)), Vector3(0.23, 0.085, 0.19), 0.22, 0.86, 0.84)
	_st_add_beveled_prism(st, Transform3D(Basis(Vector3.UP, deg_to_rad(-10.0)), Vector3(0.26, -0.02, 0.02)), Vector3(0.085, 0.18, 0.18), 0.24, 0.82, 0.86)
	# 4 separated jagged volcanic knuckle crust caps
	var f_xs := [-0.205, -0.068, 0.068, 0.205]
	var f_zs := [0.29, 0.32, 0.30, 0.26]
	for i in 4:
		var tilt := deg_to_rad(-18.0 + float(i % 2) * 8.0)
		_st_add_beveled_prism(st, Transform3D(Basis(Vector3.RIGHT, tilt), Vector3(float(f_xs[i]), 0.075, float(f_zs[i]))), Vector3(0.056, 0.078, 0.105), 0.22, 0.72, 0.90)
	# Thumb basalt plate + jagged wrist collar
	_st_add_beveled_prism(st, Transform3D(Basis(Vector3.UP, deg_to_rad(28.0)), Vector3(-0.275, 0.065, 0.15)), Vector3(0.065, 0.074, 0.135), 0.24, 0.74, 0.90)
	_st_add_beveled_prism(st, Transform3D(Basis(Vector3.FORWARD, deg_to_rad(14.0)), Vector3(0.0, 0.12, -0.25)), Vector3(0.20, 0.075, 0.12), 0.24, 0.95, 0.76)
	_st_add_beveled_prism(st, Transform3D(Basis(Vector3.FORWARD, deg_to_rad(-14.0)), Vector3(0.0, -0.14, -0.26)), Vector3(0.19, 0.070, 0.12), 0.24, 0.95, 0.74)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["magma_crust_fist"] = mesh_res
	return mesh_res


static func _get_teardrop_droplet_mesh() -> ArrayMesh:
	if _mesh_cache.has("teardrop_droplet"):
		return _mesh_cache["teardrop_droplet"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings_info := [
		[-0.22, 0.003],
		[-0.08, 0.048],
		[0.05, 0.095],
		[0.14, 0.078],
		[0.20, 0.004],
	]
	var segs := 10
	var rings: Array = []
	for ri in rings_info:
		var ring := PackedVector3Array()
		var z := float(ri[0])
		var r := float(ri[1])
		for s in segs + 1:
			var a := (TAU * float(s)) / float(segs)
			ring.append(Vector3(cos(a) * r, sin(a) * r, z))
		rings.append(ring)
	for i in rings_info.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var v0 := float(i) / float(rings_info.size() - 1)
		var v1 := float(i + 1) / float(rings_info.size() - 1)
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var mid := (r0[s] + r0[s + 1] + r1[s + 1] + r1[s]) * 0.25
			_st_add_quad_outward(st, r0[s], r0[s + 1], r1[s + 1], r1[s], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), mid)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["teardrop_droplet"] = mesh_res
	return mesh_res


static func _get_rubber_arm_mesh() -> ArrayMesh:
	if _mesh_cache.has("rubber_arm"):
		return _mesh_cache["rubber_arm"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings_info := [
		[-1.30, 0.068],
		[-0.85, 0.095],
		[-0.38, 0.122],
		[0.04, 0.142],
		[0.20, 0.130],
	]
	var segs := 14
	var rings: Array = []
	for ri in rings_info:
		var ring := PackedVector3Array()
		var z := float(ri[0])
		var r := float(ri[1])
		for s in segs + 1:
			var a := (TAU * float(s)) / float(segs)
			ring.append(Vector3(cos(a) * r, sin(a) * r, z))
		rings.append(ring)
	for i in rings_info.size() - 1:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		var v0 := float(i) / float(rings_info.size() - 1)
		var v1 := float(i + 1) / float(rings_info.size() - 1)
		for s in segs:
			var u0 := float(s) / float(segs)
			var u1 := float(s + 1) / float(segs)
			var mid := (r0[s] + r0[s + 1] + r1[s + 1] + r1[s]) * 0.25
			_st_add_quad_outward(st, r0[s], r0[s + 1], r1[s + 1], r1[s], Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), Vector3(mid.x, mid.y, 0.0))
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["rubber_arm"] = mesh_res
	return mesh_res


static func _get_cyber_chevron_mesh() -> ArrayMesh:
	if _mesh_cache.has("cyber_chevron"):
		return _mesh_cache["cyber_chevron"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, deg_to_rad(side * 28.0))
		_st_add_beveled_prism(st, Transform3D(b, Vector3(side * 0.48, 0.0, -0.14)), Vector3(0.32, 0.032, 0.075), 0.18, 0.72, 0.96)
		var b2 := Basis(Vector3.UP, deg_to_rad(side * 42.0))
		_st_add_beveled_prism(st, Transform3D(b2, Vector3(side * 0.40, 0.02, -0.36)), Vector3(0.24, 0.026, 0.060), 0.18, 0.70, 0.96)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["cyber_chevron"] = mesh_res
	return mesh_res


static func _get_zigzag_lightning_mesh(length: float = 1.60, amp: float = 0.26, ribbon_w: float = 0.068) -> ArrayMesh:
	var key := "zz_bolt:%.2f:%.2f:%.3f" % [length, amp, ribbon_w]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z_start := -length * 0.56
	var z_end := length * 0.44
	var steps := 7
	for arc in 3:
		var ang := float(arc) * (TAU / 3.0) + 0.35
		var radial := Vector3(cos(ang), sin(ang), 0.0)
		var side := Vector3(-sin(ang), cos(ang), 0.0) * ribbon_w
		var pts := PackedVector3Array()
		for i in steps + 1:
			var t := float(i) / float(steps)
			var zz := lerpf(z_start, z_end, t)
			var zig := 0.0 if (i == 0 or i == steps) else (amp * (1.0 if i % 2 == 1 else -0.78) * sin(t * PI))
			var jitter_s := 0.0 if (i == 0 or i == steps) else (amp * 0.38 * (1.0 if i % 3 == 0 else -1.0))
			pts.append(radial * (0.18 + zig) + side * (jitter_s * 3.0) + Vector3(0.0, 0.0, zz))
		for i in steps:
			var t0 := float(i) / float(steps)
			var t1 := float(i + 1) / float(steps)
			var w0 := ribbon_w * (0.65 + 0.55 * sin(t0 * PI))
			var w1 := ribbon_w * (0.65 + 0.55 * sin(t1 * PI))
			var s0 := Vector3(-sin(ang), cos(ang), 0.0) * w0
			var s1 := Vector3(-sin(ang), cos(ang), 0.0) * w1
			st.set_uv(Vector2(t0, 0.0)); st.add_vertex(pts[i] - s0)
			st.set_uv(Vector2(t0, 1.0)); st.add_vertex(pts[i] + s0)
			st.set_uv(Vector2(t1, 1.0)); st.add_vertex(pts[i + 1] + s1)
			st.set_uv(Vector2(t0, 0.0)); st.add_vertex(pts[i] - s0)
			st.set_uv(Vector2(t1, 1.0)); st.add_vertex(pts[i + 1] + s1)
			st.set_uv(Vector2(t1, 0.0)); st.add_vertex(pts[i + 1] - s1)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache[key] = mesh_res
	return mesh_res


static func _get_chidori_senbon_cluster_mesh() -> ArrayMesh:
	if _mesh_cache.has("chidori_senbon"):
		return _mesh_cache["chidori_senbon"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var offsets := [
		Vector3(0.24, 0.14, -0.14),
		Vector3(-0.24, 0.14, -0.14),
		Vector3(0.22, -0.16, -0.18),
		Vector3(-0.22, -0.16, -0.18),
	]
	for off in offsets:
		var dir := Vector3(-off.x * 0.14, -off.y * 0.14, 1.0).normalized()
		var b := Basis.looking_at(-dir, Vector3.UP)
		_st_add_taper_spike(st, Transform3D(b, off), 0.055, 0.96, 4, 1.25)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["chidori_senbon"] = mesh_res
	return mesh_res


static func _get_accretion_disk_mesh() -> ArrayMesh:
	if _mesh_cache.has("accretion_disk"):
		return _mesh_cache["accretion_disk"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 32
	var r_in := 0.36
	var r_out := 0.92
	for s in segs:
		var u0 := float(s) / float(segs)
		var u1 := float(s + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var w0 := 0.065 * sin(a0 * 2.0)
		var w1 := 0.065 * sin(a1 * 2.0)
		var p0_in := Vector3(cos(a0) * r_in, w0 * 0.35, sin(a0) * r_in)
		var p1_in := Vector3(cos(a1) * r_in, w1 * 0.35, sin(a1) * r_in)
		var p0_out := Vector3(cos(a0) * r_out, w0, sin(a0) * r_out)
		var p1_out := Vector3(cos(a1) * r_out, w1, sin(a1) * r_out)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(p1_in)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p1_out)
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(p0_in)
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(p1_out)
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(p0_out)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["accretion_disk"] = mesh_res
	return mesh_res


static func _get_ice_partisan_prongs_mesh() -> ArrayMesh:
	if _mesh_cache.has("ice_partisan_prongs"):
		return _mesh_cache["ice_partisan_prongs"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0, 1.0]:
		var b := Basis(Vector3.UP, deg_to_rad(side * 22.0))
		_st_add_taper_spike(st, Transform3D(b, Vector3(side * 0.16, 0.0, 0.08)), 0.072, 0.72, 6, 1.25)
		var b_bar := Basis(Vector3.UP, deg_to_rad(side * 65.0))
		_st_add_taper_spike(st, Transform3D(b_bar, Vector3(side * 0.06, 0.0, 0.04)), 0.055, 0.28, 6, 1.1)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["ice_partisan_prongs"] = mesh_res
	return mesh_res


static func _get_starburst_cross_mesh() -> ArrayMesh:
	if _mesh_cache.has("starburst_cross"):
		return _mesh_cache["starburst_cross"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# 4-pointed cardinal rays in XY + axial rays along Z
	var dirs := [
		Vector3(1.0, 0.0, 0.0),
		Vector3(-1.0, 0.0, 0.0),
		Vector3(0.0, 1.0, 0.0),
		Vector3(0.0, -1.0, 0.0),
	]
	for d in dirs:
		var b := Basis.looking_at(-d, Vector3.FORWARD)
		_st_add_taper_spike(st, Transform3D(b, d * 0.08), 0.11, 0.56, 4, 1.15)
	_st_add_taper_spike(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.06)), 0.12, 0.54, 4, 1.1)
	_st_add_taper_spike(st, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -0.06)), 0.12, 0.62, 4, 1.1)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["starburst_cross"] = mesh_res
	return mesh_res


static func _get_star_8point_mesh() -> ArrayMesh:
	if _mesh_cache.has("star_8point"):
		return _mesh_cache["star_8point"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var ang := (TAU * float(i)) / 8.0
		var d := Vector3(cos(ang), sin(ang), 0.0)
		var is_major := (i % 2 == 0)
		var len_r := 0.54 if is_major else 0.38
		var rad_r := 0.095 if is_major else 0.068
		var b := Basis.looking_at(-d, Vector3.FORWARD)
		_st_add_taper_spike(st, Transform3D(b, d * 0.06), rad_r, len_r, 4, 1.15)
	_st_add_taper_spike(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.05)), 0.10, 0.42, 4, 1.1)
	_st_add_taper_spike(st, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 0.0, -0.05)), 0.10, 0.42, 4, 1.1)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["star_8point"] = mesh_res
	return mesh_res


static func _get_crow_silhouette_mesh() -> ArrayMesh:
	if _mesh_cache.has("crow_silhouette"):
		return _mesh_cache["crow_silhouette"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Sleek crow torso
	_st_add_beveled_prism(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), Vector3(0.048, 0.046, 0.135), 0.36, 0.72, 0.58)
	# Pointed beak forward
	_st_add_taper_spike(st, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.115)), 0.032, 0.115, 4, 0.88)
	# Splayed tail feathers backward
	_st_add_beveled_prism(st, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8.0)), Vector3(0.0, -0.01, -0.175)), Vector3(0.072, 0.012, 0.085), 0.22, 0.62, 1.24)
	# Swept curved left & right wings (dihedral up + swept back)
	for side in [-1.0, 1.0]:
		var inner_b := Basis(Vector3.UP, deg_to_rad(-side * 22.0)) * Basis(Vector3.FORWARD, deg_to_rad(side * 20.0))
		_st_add_beveled_prism(st, Transform3D(inner_b, Vector3(side * 0.14, 0.042, 0.01)), Vector3(0.115, 0.015, 0.068), 0.24, 0.90, 0.82)
		var outer_b := Basis(Vector3.UP, deg_to_rad(-side * 38.0)) * Basis(Vector3.FORWARD, deg_to_rad(side * 32.0))
		_st_add_beveled_prism(st, Transform3D(outer_b, Vector3(side * 0.30, 0.105, -0.075)), Vector3(0.105, 0.012, 0.050), 0.26, 0.56, 0.72)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["crow_silhouette"] = mesh_res
	return mesh_res


static func _get_rock_chunk_mesh(variant_idx: int = 0) -> ArrayMesh:
	var key := "rock_chunk:%d" % variant_idx
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := Basis(Vector3.UP, float(variant_idx) * 0.85) * Basis(Vector3.RIGHT, float(variant_idx) * 0.55)
	_st_add_beveled_prism(st, Transform3D(b, Vector3.ZERO), Vector3(0.115, 0.095, 0.125), 0.32, 0.68, 0.78)
	var b2 := Basis(Vector3.FORWARD, float(variant_idx + 1) * 0.95)
	_st_add_beveled_prism(st, Transform3D(b2, Vector3(0.04, 0.03, -0.02)), Vector3(0.085, 0.105, 0.078), 0.28, 0.74, 0.72)
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache[key] = mesh_res
	return mesh_res


static func _get_shuriken_3blade_mesh() -> ArrayMesh:
	if _mesh_cache.has("shuriken_3blade"):
		return _mesh_cache["shuriken_3blade"] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 8
	for b_idx in 3:
		var base_a := float(b_idx) * (TAU / 3.0)
		var stations: Array = []
		for i in segs + 1:
			var t := float(i) / float(segs)
			var rad := lerpf(0.13, 0.62, t)
			var sweep := 0.72 * pow(t, 1.32)
			var chord := lerpf(0.155, 0.007, pow(t, 0.88)) * (1.0 + 0.42 * sin(t * PI))
			var th := lerpf(0.038, 0.004, t)
			var a_mid := base_a + sweep
			var dir_r := Vector3(cos(a_mid), 0.0, sin(a_mid))
			var tan_r := Vector3(-sin(a_mid), 0.0, cos(a_mid))
			var center := dir_r * rad
			var p_lead := center + tan_r * (chord * 0.70)
			var p_trail := center - tan_r * (chord * 0.30)
			var p_top := center + Vector3(0.0, th, 0.0)
			var p_bot := center - Vector3(0.0, th, 0.0)
			stations.append([p_lead, p_top, p_trail, p_bot])

		for i in segs:
			var v0 := float(i) / float(segs)
			var v1 := float(i + 1) / float(segs)
			var r0: Array = stations[i]
			var r1: Array = stations[i + 1]
			for s in 4:
				var sn := (s + 1) % 4
				var u0 := float(s) * 0.25
				var u1 := float(s + 1) * 0.25
				st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
				st.set_uv(Vector2(u1, v0)); st.add_vertex(r0[sn])
				st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
				st.set_uv(Vector2(u0, v0)); st.add_vertex(r0[s])
				st.set_uv(Vector2(u1, v1)); st.add_vertex(r1[sn])
				st.set_uv(Vector2(u0, v1)); st.add_vertex(r1[s])
	st.generate_normals()
	var mesh_res := st.commit()
	_mesh_cache["shuriken_3blade"] = mesh_res
	return mesh_res


static func prewarm() -> void:
	for tp in [
		TEX_FLAME_WISPS, TEX_ICE_FACETS, TEX_RASENGAN_VORTEX, TEX_BLACK_FLAME,
		TEX_WIND_BLADES, TEX_BEAM_PLASMA, TEX_GRAVITY_RING, TEX_SLASH_ARC,
		TEX_SLASH_RIBBON, TEX_LIGHTNING_INK, TEX_SHOCK_STAR, TEX_ENERGY_RIPPLE,
		TEX_CC0_FLAME, TEX_CC0_FLAME_ALT, TEX_CC0_TWIRL_A, TEX_CC0_TWIRL_B,
		TEX_CC0_STAR, TEX_CC0_SPARK_RAD, TEX_CC0_SPARK_BOLT, TEX_CC0_FLARE,
		TEX_CC0_MAGIC, TEX_CC0_TRACE,
	]:
		_load_vfx_tex(tp)

	_get_unit_quad()
	_get_unit_plane()
	for r in [0.085, 0.115, 0.22, 0.24, 0.28, 0.30, 0.32, 0.34, 0.41, 0.46, 0.48]:
		_get_cached_sphere(r, 16, 10)
	_get_cached_torus(0.28, 0.34, 20, 8)
	_get_cached_torus(0.54, 0.62, 22, 8)
	_get_cached_torus(0.14, 0.21, 18, 8)

	_get_radial_fins_mesh(3, 1.62, 1.26, 0.28)
	_get_radial_fins_mesh(2, 1.18, 0.42, -0.05)
	_get_radial_fins_mesh(2, 1.05, 0.56, 0.05)
	_get_lightning_bolt_fins_mesh(3, 1.62, 0.64, 0.78)
	_get_flame_wake_mesh()
	_get_ice_lance_mesh()
	_get_ice_fin_mesh()
	_get_shuriken_4blade_mesh()
	_get_shuriken_3blade_mesh()
	_get_yasaka_magatama_mesh()
	_get_kunai_blade_mesh()
	_get_open_taper_cone_mesh(0.28, -0.82, 0.05, 0.28, 14)
	_get_open_taper_cone_mesh(0.20, -1.35, 0.20, 0.02, 16)
	_get_crescent_wave_mesh()
	_get_light_lance_mesh()
	_get_double_helix_mesh()
	_get_sonic_bullet_mesh()
	_get_tornado_funnel_mesh()
	_get_tornado_helix_mesh()
	_get_bat_mesh()
	_get_bomb_fuse_mesh()
	_get_sculpted_fist_mesh()
	_get_magma_crust_fist_mesh()
	_get_teardrop_droplet_mesh()
	_get_rubber_arm_mesh()
	_get_cyber_chevron_mesh()
	_get_zigzag_lightning_mesh()
	_get_chidori_senbon_cluster_mesh()
	_get_accretion_disk_mesh()
	_get_ice_partisan_prongs_mesh()
	_get_starburst_cross_mesh()
	_get_star_8point_mesh()
	_get_crow_silhouette_mesh()
	for r_i in 3:
		_get_rock_chunk_mesh(r_i)
	_get_outline_mat(0.014)
	_get_outline_mat(0.016)
	_get_outline_mat(0.018)


# ==============================================================================
# PALETTE & VISUAL ASSEMBLY (11 ProjKinds + vfx_style Specializations)
# ==============================================================================

func _add_mi(
	parent_node: Node3D,
	mesh: Mesh,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	rot_deg: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent_node.add_child(mi)
	return mi


func _derive_palette() -> Dictionary:
	var st_norm := _normalize_vfx_style(vfx_style)
	var base := fx_color
	var pri := Color(clampf(base.r, 0.04, 0.98), clampf(base.g, 0.04, 0.96), clampf(base.b, 0.04, 0.98))
	if pri.r + pri.g + pri.b < 0.18:
		pri = Color(0.75, 0.38, 0.95)

	match st_norm:
		"ace_fire_fist":
			return {
				"core": Color(1.0, 0.95, 0.68),
				"primary": Color(1.0, 0.46, 0.08),
				"secondary": Color(0.72, 0.12, 0.02),
				"ink": Color(0.16, 0.02, 0.01),
				"dark_core": 0.0,
			}
		"akainu_magma_fist":
			return {
				"core": Color(1.0, 0.84, 0.32),
				"primary": Color(0.96, 0.22, 0.03),
				"secondary": Color(0.22, 0.04, 0.03),
				"ink": Color(0.08, 0.02, 0.02),
				"dark_core": 0.0,
			}
		"elastic_rubber_fist":
			if is_awakened:
				return {
					"core": Color(0.99, 0.98, 1.0),
					"primary": Color(0.84, 0.76, 1.0),
					"secondary": Color(0.46, 0.20, 0.72),
					"ink": Color(0.12, 0.04, 0.22),
					"dark_core": 0.0,
				}
			return {
				"core": Color(1.0, 0.80, 0.76),
				"primary": Color(0.92, 0.14, 0.24),
				"secondary": Color(0.16, 0.04, 0.08),
				"ink": Color(0.04, 0.01, 0.03),
				"dark_core": 0.0,
			}
		"cyber_plasma_slash":
			return {
				"core": Color(0.90, 1.0, 1.0),
				"primary": Color(0.16, 0.92, 1.0),
				"secondary": Color(0.88, 0.18, 0.84),
				"ink": Color(0.04, 0.05, 0.16),
				"dark_core": 0.0,
			}
		"gravity_singularity":
			return {
				"core": Color(0.04, 0.01, 0.08),
				"primary": Color(0.58, 0.26, 0.96),
				"secondary": Color(0.18, 0.04, 0.36),
				"ink": Color(0.02, 0.01, 0.05),
				"dark_core": 1.0,
			}
		"sasuke_chidori":
			return {
				"core": Color(0.95, 0.99, 1.0),
				"primary": Color(0.26, 0.78, 1.0) if not is_awakened else Color(0.48, 0.56, 1.0),
				"secondary": Color(0.06, 0.20, 0.60) if not is_awakened else Color(0.24, 0.08, 0.54),
				"ink": Color(0.02, 0.05, 0.18),
				"dark_core": 0.0,
			}
		"ronin_triple_slash":
			return {
				"core": Color(0.88, 1.0, 0.94),
				"primary": Color(0.18, 0.94, 0.56),
				"secondary": Color(0.60, 0.18, 0.92),
				"ink": Color(0.03, 0.09, 0.07),
				"dark_core": 0.0,
			}
		"spiral_shuriken", "spiral_vortex":
			return {
				"core": Color(0.92, 0.99, 1.0),
				"primary": Color(0.24, 0.84, 0.98),
				"secondary": Color(0.08, 0.36, 0.74),
				"ink": Color(0.03, 0.09, 0.20),
				"dark_core": 0.0,
			}
		"spiral_beast":
			return {
				"core": Color(0.06, 0.01, 0.04),
				"primary": Color(0.96, 0.26, 0.10),
				"secondary": Color(0.56, 0.06, 0.32),
				"ink": Color(0.03, 0.01, 0.03),
				"dark_core": 1.0,
			}
		"aokiji_ice_partisan":
			return {
				"core": Color(0.94, 0.99, 1.0),
				"primary": Color(0.36, 0.88, 1.0),
				"secondary": Color(0.08, 0.30, 0.66),
				"ink": Color(0.03, 0.08, 0.22),
				"dark_core": 0.0,
			}
		"kizaru_yasakani":
			return {
				"core": Color(1.0, 0.98, 0.84),
				"primary": Color(1.0, 0.84, 0.18),
				"secondary": Color(0.82, 0.44, 0.04),
				"ink": Color(0.16, 0.07, 0.02),
				"dark_core": 0.0,
			}
		"law_room_slash":
			return {
				"core": Color(0.90, 1.0, 1.0),
				"primary": Color(0.16, 0.94, 1.0),
				"secondary": Color(0.16, 0.96, 0.64),
				"ink": Color(0.02, 0.14, 0.18),
				"dark_core": 0.0,
			}
		"shanks_haki_slash":
			return {
				"core": Color(1.0, 0.48, 0.54),
				"primary": Color(0.96, 0.08, 0.20),
				"secondary": Color(0.14, 0.02, 0.05),
				"ink": Color(0.03, 0.01, 0.02),
				"dark_core": 0.0,
			}
		"raven_crow_fire":
			return {
				"core": Color(1.0, 0.82, 0.42),
				"primary": Color(0.96, 0.24, 0.06),
				"secondary": Color(0.42, 0.04, 0.06),
				"ink": Color(0.06, 0.01, 0.02),
				"dark_core": 0.0,
			}
		"raven_magatama":
			return {
				"core": Color(1.0, 0.92, 0.56),
				"primary": Color(0.98, 0.44, 0.10),
				"secondary": Color(0.60, 0.14, 0.04),
				"ink": Color(0.10, 0.02, 0.02),
				"dark_core": 0.0,
			}
		"raven_obsidian":
			return {
				"core": Color(0.03, 0.01, 0.04),
				"primary": Color(0.92, 0.14, 0.28),
				"secondary": Color(0.38, 0.04, 0.16),
				"ink": Color(0.02, 0.01, 0.03),
				"dark_core": 1.0,
			}
		"astra_gravity":
			return {
				"core": Color(0.06, 0.02, 0.12),
				"primary": Color(0.68, 0.36, 0.98),
				"secondary": Color(0.28, 0.08, 0.48),
				"ink": Color(0.03, 0.01, 0.06),
				"dark_core": 1.0,
			}
		"yasuo_tornado":
			if is_awakened:
				return {
					"core": Color(1.0, 0.88, 0.62),
					"primary": Color(1.0, 0.34, 0.10),
					"secondary": Color(0.32, 0.06, 0.04),
					"ink": Color(0.08, 0.02, 0.02),
					"dark_core": 0.0,
				}
			return {
				"core": Color(0.90, 0.99, 1.0),
				"primary": Color(0.26, 0.84, 0.96),
				"secondary": Color(0.10, 0.34, 0.56),
				"ink": Color(0.04, 0.10, 0.18),
				"dark_core": 0.0,
			}
		"leesin_sonic":
			return {
				"core": Color(1.0, 0.97, 0.82),
				"primary": Color(0.30, 0.90, 1.0),
				"secondary": Color(0.96, 0.68, 0.14),
				"ink": Color(0.08, 0.10, 0.16),
				"dark_core": 0.0,
			}
		"zed_shuriken":
			return {
				"core": Color(1.0, 0.72, 0.88),
				"primary": Color(0.92, 0.14, 0.46),
				"secondary": Color(0.18, 0.03, 0.16),
				"ink": Color(0.03, 0.01, 0.05),
				"dark_core": 0.0,
			}
		"lux_starlight":
			return {
				"core": Color(1.0, 0.96, 0.72),
				"primary": Color(0.98, 0.76, 0.18),
				"secondary": Color(0.56, 0.24, 0.86),
				"ink": Color(0.08, 0.02, 0.16),
				"dark_core": 0.0,
			}
		"drake_flame_breath":
			return {
				"core": Color(1.0, 0.86, 0.52),
				"primary": Color(0.98, 0.30, 0.08),
				"secondary": Color(0.52, 0.16, 0.84),
				"ink": Color(0.06, 0.02, 0.12),
				"dark_core": 0.0,
			}
		"drake_gust":
			return {
				"core": Color(0.84, 0.96, 1.0),
				"primary": Color(0.24, 0.88, 0.96),
				"secondary": Color(0.56, 0.20, 0.92),
				"ink": Color(0.05, 0.02, 0.14),
				"dark_core": 0.0,
			}

	var sec := pri.darkened(0.56)
	var ink := pri.darkened(0.84)
	var core := pri.lerp(Color(0.98, 0.96, 0.88), 0.62)
	if pri.r > 0.70 and pri.g < 0.35 and pri.b < 0.35:
		sec = Color(0.24, 0.03, 0.07)
		ink = Color(0.04, 0.01, 0.03)
		core = Color(1.0, 0.78, 0.62)
	elif pri.b > 0.68 and pri.r > 0.44 and pri.g < 0.52:
		sec = Color(0.24, 0.06, 0.42)
		ink = Color(0.04, 0.01, 0.07)
		core = Color(0.92, 0.84, 1.0)
	elif pri.g > 0.70 and pri.r < 0.45 and pri.b < 0.75:
		sec = Color(0.06, 0.34, 0.28)
		ink = Color(0.02, 0.09, 0.07)
	return {
		"core": core,
		"primary": pri,
		"secondary": sec,
		"ink": ink,
		"dark_core": 0.0,
	}


func _build_visual() -> void:
	if is_instance_valid(_visual_root):
		_visual_root.queue_free()
	_mesh_inst = null
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	_spin_pivot = Node3D.new()
	_spin_pivot.name = "SpinPivot"
	_visual_root.add_child(_spin_pivot)

	_spin_pivot_b = Node3D.new()
	_spin_pivot_b.name = "SpinPivotB"
	_visual_root.add_child(_spin_pivot_b)
	_fuse_spark_node = null

	var pal := _derive_palette()
	var core_c: Color = pal["core"]
	var pri_c: Color = pal["primary"]
	var sec_c: Color = pal["secondary"]
	var ink_c: Color = pal["ink"]
	var dcore: float = float(pal["dark_core"])
	var st_norm := _normalize_vfx_style(vfx_style)

	if kind == ProjKind.BAT_THROWN:
		_build_bat_thrown(core_c, pri_c, sec_c, ink_c)
	elif kind == ProjKind.BOMB_THROWN:
		_build_bomb_thrown(core_c, pri_c, sec_c, ink_c)
	else:
		match st_norm:
			"ace_fire_fist":
				_build_ace_fire_fist(core_c, pri_c, sec_c, ink_c)
			"cyber_plasma_slash":
				_build_cyber_plasma_slash(core_c, pri_c, sec_c, ink_c)
			"gravity_singularity":
				_build_gravity_singularity(core_c, pri_c, sec_c, ink_c)
			"sasuke_chidori":
				_build_sasuke_chidori(core_c, pri_c, sec_c, ink_c)
			"ronin_triple_slash":
				_build_zoro_triple_slash(core_c, pri_c, sec_c, ink_c)
			"elastic_rubber_fist":
				_build_luffy_rubber_fist(core_c, pri_c, sec_c, ink_c)
			"spiral_shuriken":
				_build_naruto_rasenshuriken(core_c, pri_c, sec_c, ink_c)
			"spiral_vortex":
				_build_naruto_rasengan(core_c, pri_c, sec_c, ink_c)
			"spiral_beast":
				_build_naruto_bijuu(core_c, pri_c, sec_c, ink_c)
			"akainu_magma_fist":
				_build_akainu_magma_fist(core_c, pri_c, sec_c, ink_c)
			"aokiji_ice_partisan":
				_build_aokiji_ice_partisan(core_c, pri_c, sec_c, ink_c)
			"kizaru_yasakani":
				_build_kizaru_yasakani(core_c, pri_c, sec_c, ink_c)
			"law_room_slash":
				_build_law_room_slash(core_c, pri_c, sec_c, ink_c)
			"shanks_haki_slash":
				_build_shanks_haki_slash(core_c, pri_c, sec_c, ink_c)
			"raven_crow_fire":
				_build_itachi_crow_fire(core_c, pri_c, sec_c, ink_c)
			"raven_magatama":
				_build_itachi_yasaka(core_c, pri_c, sec_c, ink_c)
			"raven_obsidian":
				_build_itachi_amaterasu(core_c, pri_c, sec_c, ink_c)
			"astra_gravity":
				_build_pain_gravity(core_c, pri_c, sec_c, ink_c)
			"yasuo_tornado":
				_build_yasuo_tornado(core_c, pri_c, sec_c, ink_c)
			"leesin_sonic":
				_build_leesin_sonic(core_c, pri_c, sec_c, ink_c)
			"zed_shuriken":
				_build_zed_shuriken(core_c, pri_c, sec_c, ink_c)
			"lux_starlight":
				_build_lux_starlight(core_c, pri_c, sec_c, ink_c)
			"drake_flame_breath":
				_build_kaido_boro_breath(core_c, pri_c, sec_c, ink_c)
			"drake_gust":
				_build_kaido_gust(core_c, pri_c, sec_c, ink_c)
			_:
				var st_low := vfx_style.to_lower()
				match kind:
					ProjKind.FIRE_BALL:
						_build_fire_ball(core_c, pri_c, sec_c, ink_c, dcore, st_low)
					ProjKind.ICE_SPEAR:
						_build_ice_spear(core_c, pri_c, sec_c, ink_c)
					ProjKind.SHURIKEN:
						_build_shuriken(core_c, pri_c, sec_c, ink_c, st_low)
					ProjKind.SPY_KUNAI:
						_build_spy_kunai(core_c, pri_c, sec_c, ink_c)
					ProjKind.CYBER_WAVE:
						_build_cyber_wave(core_c, pri_c, sec_c, ink_c)
					ProjKind.ESPER_WAVE:
						_build_esper_wave(core_c, pri_c, sec_c, ink_c, dcore, st_low)
					ProjKind.LIGHT_BOLT:
						_build_light_bolt(core_c, pri_c, sec_c, ink_c)
					ProjKind.SONIC_WAVE:
						_build_sonic_wave(core_c, pri_c, sec_c, ink_c)
					ProjKind.TORNADO_MINI:
						_build_tornado_mini(core_c, pri_c, sec_c, ink_c, st_low)
					ProjKind.BAT_THROWN:
						_build_bat_thrown(core_c, pri_c, sec_c, ink_c)
					ProjKind.BOMB_THROWN:
						_build_bomb_thrown(core_c, pri_c, sec_c, ink_c)

	_visual_root.visible = VfxQualityFlags.is_enabled("ENABLE_ANIME_PROJECTILES", VfxQualityFlags.ENABLE_ANIME_PROJECTILES)
	_visual_root.scale = Vector3.ONE * (_target_visual_scale * 0.65)
	_sync_orientation()


# ==============================================================================
# 19-MERCENARY SIGNATURE 3D PROJECTILE BUILDERS
# ==============================================================================

func _build_ace_fire_fist(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 1. Ace (에이스) — Giant sculpted 3D blazing flame fist + wrist flare + fire wake (NO round ball!)
	_target_visual_scale = clampf(hit_radius / 1.05, 0.92, 1.65)
	if explode_radius >= 4.0:
		_target_visual_scale = maxf(_target_visual_scale, 1.40)

	var fist_core_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": core_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.36, "base_alpha": 0.95, "fresnel_power": 1.5, "scroll_speed": 6.4,
		"tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_visual_root, _get_sculpted_fist_mesh(), fist_core_mat, Vector3(0.0, 0.0, 0.24), Vector3(0.0, 0.0, -20.0), Vector3(1.22, 1.22, 1.28))

	var fist_shell_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.64, "fresnel_power": 1.8, "fresnel_strength": 1.05,
		"scroll_speed": 8.4, "scroll_dir": Vector2(0.15, -1.0), "uv_tile": Vector2(1.8, 1.8),
		"wobble": 0.030, "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_sculpted_fist_mesh(), fist_shell_mat, Vector3(0.0, 0.0, 0.24), Vector3(0.0, 0.0, -20.0), Vector3(1.42, 1.42, 1.44))

	# Roaring orange-gold flame propulsion wake behind the wrist + swirling fire fins
	var wake_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.72, "fade_ends": 1.0, "scroll_speed": 10.5,
		"uv_tile": Vector2(2.2, 1.8), "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_flame_wake_mesh(), wake_mat, Vector3(0.0, 0.0, -0.18), Vector3.ZERO, Vector3(0.95, 0.95, 1.08))

	var fin_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.88,
		"tex": TEX_CC0_FLAME_ALT, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_radial_fins_mesh(3, 1.56, 1.22, 0.14), fin_mat)

	var cuff_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.76, "spin_speed": 16.0,
		"tex": TEX_CC0_TWIRL_A, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), cuff_mat, Vector3(0.0, 0.0, -0.02), Vector3(90.0, 0.0, 0.0), Vector3(1.10, 1.0, 1.10))

	spin_speed = 9.5
	_spin_axis = "z"


func _build_akainu_magma_fist(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 8. Akainu (아카이누) — Cracked dark volcanic basalt fist glowing with red-hot magma fissures + dripping lava!
	_target_visual_scale = clampf(hit_radius / 1.02, 0.96, 1.65) * 1.12
	if explode_radius >= 4.0:
		_target_visual_scale = maxf(_target_visual_scale, 1.44)

	# 1) Incandescent molten magma fist core
	var lava_core_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": Color(0.55, 0.06, 0.02), "ink": ink_c,
		"intensity": 1.38, "base_alpha": 0.95, "fresnel_power": 1.3, "scroll_speed": 4.2,
		"uv_tile": Vector2(2.2, 2.2), "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_visual_root, _get_sculpted_fist_mesh(), lava_core_mat, Vector3(0.0, 0.0, 0.22), Vector3(0.0, 0.0, -16.0), Vector3(1.18, 1.18, 1.24))

	# 2) Heavy dark basalt volcanic rock crust plates cracked open over the molten fist!
	var basalt_mat := _make_toon_solid_mat(Color(0.13, 0.07, 0.07), Color(1.0, 0.34, 0.05), 0.78, 0.28, 0.018)
	_add_mi(_visual_root, _get_magma_crust_fist_mesh(), basalt_mat, Vector3(0.0, 0.0, 0.22), Vector3(0.0, 0.0, -16.0), Vector3(1.24, 1.24, 1.28))

	# 3) Heavy crimson volcanic wake plume
	var wake_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.76, "fade_ends": 1.0, "scroll_speed": 7.5,
		"uv_tile": Vector2(2.0, 1.6), "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_flame_wake_mesh(), wake_mat, Vector3(0.0, 0.0, -0.16), Vector3.ZERO, Vector3(1.02, 1.02, 1.04))

	# 4) 4 molten lava droplets + basalt chunks trailing & orbiting behind the fist!
	var drop_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.92, "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 2,
	})
	for di in 4:
		var ang := float(di) * (TAU / 4.0) + 0.4
		var z_off := -0.18 - float(di % 2) * 0.26
		_add_mi(
			_spin_pivot,
			_get_teardrop_droplet_mesh(),
			drop_mat,
			Vector3(cos(ang) * 0.44, sin(ang) * 0.40, z_off),
			Vector3(0.0, 0.0, rad_to_deg(ang)),
			Vector3(1.15, 1.15, 1.25)
		)

	spin_speed = 7.0
	_spin_axis = "z"


func _build_luffy_rubber_fist(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 6. Luffy (루피) — Armament Haki black-crimson coated giant fist + stretched skin-tone rubber arm + white Gear 2 steam rings!
	_target_visual_scale = clampf(hit_radius / 1.05, 0.92, 1.62)

	var fist_col := Color(0.95, 0.96, 1.0) if is_awakened else Color(0.06, 0.03, 0.05)
	var fist_rim := Color(0.72, 0.38, 1.0) if is_awakened else Color(0.98, 0.14, 0.22)
	var fist_mat := _make_toon_solid_mat(fist_col, fist_rim, 0.72, 0.42, 0.020)
	_mesh_inst = _add_mi(_visual_root, _get_sculpted_fist_mesh(), fist_mat, Vector3(0.0, 0.0, 0.40), Vector3(0.0, 0.0, -18.0), Vector3(1.26, 1.26, 1.30))

	# Busoshoku Haki crimson-black aura tightly wrapping knuckles
	var haki_mat := _make_fx_mat({
		"mode": 4.0, "core": Color(0.18, 0.02, 0.04), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.34, "fresnel_power": 1.7, "fresnel_strength": 1.25,
		"scroll_speed": 10.0, "tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_sculpted_fist_mesh(), haki_mat, Vector3(0.0, 0.0, 0.40), Vector3(0.0, 0.0, -18.0), Vector3(1.36, 1.36, 1.38))

	# Stretched skin-tone rubber forearm trailing behind the Haki fist
	var arm_col := Color(0.96, 0.94, 1.0) if is_awakened else Color(0.94, 0.69, 0.54)
	var arm_rim := Color(0.70, 0.42, 1.0) if is_awakened else Color(0.98, 0.80, 0.66)
	var arm_mat := _make_toon_solid_mat(arm_col, arm_rim, 0.22, 0.10, 0.015)
	_add_mi(_visual_root, _get_rubber_arm_mesh(), arm_mat, Vector3(0.0, -0.02, 0.06), Vector3.ZERO, Vector3(0.98, 0.98, 1.26))

	# 3 white Gear 2 steam & sonic rings along the stretched arm
	var steam_mat := _make_toon_solid_mat(Color(0.95, 0.98, 1.0), pri_c, 0.38, 0.16, 0.010)
	var ring_fx_mat := _make_fx_mat({
		"mode": 7.0, "core": Color(1.0, 1.0, 1.0), "primary": Color(0.92, 0.96, 1.0), "secondary": pri_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.82, "spin_speed": 14.0,
		"tex": TEX_ENERGY_RIPPLE, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	for rz in [0.10, -0.44, -0.92]:
		var rs := 1.0 if rz > 0.0 else (0.86 if rz > -0.5 else 0.72)
		_add_mi(_spin_pivot, _get_cached_torus(0.22 * rs, 0.27 * rs, 18, 7), steam_mat, Vector3(0.0, 0.0, rz), Vector3(90.0, 0.0, 0.0))
		_add_mi(_spin_pivot, _get_unit_plane(), ring_fx_mat, Vector3(0.0, 0.0, rz), Vector3(90.0, 0.0, 0.0), Vector3(0.92 * rs, 1.0, 0.92 * rs))

	spin_speed = 11.0
	_spin_axis = "z"


func _build_cyber_plasma_slash(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 2. Cyber Blade (사이버 블레이드) — Neon cyan + magenta cyber plasma crescent + digital chevron wings!
	_target_visual_scale = clampf(hit_radius / 1.38, 0.78, 1.48)

	var slash_cyan := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": Color(0.08, 0.34, 0.72), "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.92, "scroll_speed": 11.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_visual_root, _get_crescent_wave_mesh(), slash_cyan, Vector3.ZERO, Vector3(0.0, 0.0, 8.0), Vector3(1.02, 1.25, 1.02))

	var slash_mag := _make_fx_mat({
		"mode": 3.0, "core": Color(1.0, 0.84, 0.98), "primary": sec_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.74, "scroll_speed": 13.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_crescent_wave_mesh(), slash_mag, Vector3(0.0, 0.03, -0.14), Vector3(0.0, 0.0, -8.0), Vector3(0.92, 1.12, 0.92))

	# Digital cyan/magenta cyber chevron collar + rotating hologram ring
	var chev_mat := _make_toon_solid_mat(Color(0.10, 0.14, 0.24), pri_c, 0.65, 0.50, 0.014)
	_add_mi(_spin_pivot, _get_cyber_chevron_mesh(), chev_mat, Vector3(0.0, 0.0, -0.06))

	var ring_mat := _make_fx_mat({
		"mode": 7.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.84, "spin_speed": 16.0,
		"tex": TEX_ENERGY_RIPPLE, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_spin_pivot, _get_unit_plane(), ring_mat, Vector3(0.0, 0.0, -0.18), Vector3(90.0, 0.0, 0.0), Vector3(1.18, 1.0, 1.18))

	spin_speed = 6.5
	_spin_axis = "z"


func _build_gravity_singularity(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 3. Gravity Hammer (사황 중력 해머) — Deep black event horizon singularity + warped purple accretion disk!
	_target_visual_scale = clampf(hit_radius / 1.08, 0.86, 1.56)

	var core_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.36, "base_alpha": 0.96, "fresnel_power": 1.4, "fresnel_strength": 1.15,
		"dark_core": 1.0, "spin_speed": 10.0, "tex": TEX_GRAVITY_RING, "tex_is_alpha": 1.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.34, 18, 12), core_mat)

	# Warped relativistic purple accretion disk around the event horizon
	var disk_mat := _make_fx_mat({
		"mode": 2.0, "core": Color(0.92, 0.78, 1.0), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.88, "scroll_speed": 8.0, "spin_speed": 16.0,
		"uv_tile": Vector2(2.4, 1.2), "tex": TEX_GRAVITY_RING, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_accretion_disk_mesh(), disk_mat, Vector3.ZERO, Vector3(22.0, 0.0, 16.0), Vector3(1.06, 1.0, 1.06))

	var outer_torus_mat := _make_toon_solid_mat(Color(0.14, 0.04, 0.26), pri_c, 0.75, 0.42, 0.012)
	_add_mi(_spin_pivot_b, _get_cached_torus(0.56, 0.61, 24, 8), outer_torus_mat, Vector3.ZERO, Vector3(-34.0, 18.0, -20.0))

	var card_mat := _make_fx_mat({
		"mode": 6.0, "core": Color(0.95, 0.85, 1.0), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.76, "spin_speed": -14.0, "billboard": 1.0, "dark_core": 1.0,
		"tex": TEX_GRAVITY_RING, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_quad(), card_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.24, 1.24, 1.24))

	spin_speed = 11.0
	_spin_axis = "y"
	_spin_speed_b = -13.0
	_spin_axis_b = "x"


func _build_sasuke_chidori(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 4. Sasuke (사스케) — White-cyan Chidori Senbon / Lightning Spear bundle + jagged 3D zigzag electric arcs!
	_target_visual_scale = clampf(hit_radius / 0.96, 0.88, 1.50)

	var lance_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.36, "base_alpha": 0.95, "fresnel_power": 1.6, "scroll_speed": 12.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_light_lance_mesh(), lance_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.86, 0.86, 1.15))

	# 4 surrounding Chidori Senbon lightning needles in tight formation
	_add_mi(_spin_pivot, _get_chidori_senbon_cluster_mesh(), lance_mat)

	# 3D jagged zigzag lightning ribbons crackling forward
	var zz_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.94, "scroll_speed": 16.0,
		"tex": TEX_LIGHTNING_INK, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_zigzag_lightning_mesh(1.62, 0.28, 0.072), zz_mat)

	var bolt_fin_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.92,
		"tex": TEX_LIGHTNING_INK, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_lightning_bolt_fins_mesh(3, 1.62, 0.68, 0.78), bolt_fin_mat)

	var spark_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.88, "billboard": 1.0, "spin_speed": 12.0,
		"tex": TEX_CC0_SPARK_RAD, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_quad(), spark_mat, Vector3(0.0, 0.0, 0.66), Vector3.ZERO, Vector3(0.84, 0.84, 0.84))

	spin_speed = 18.0
	_spin_axis = "z"


func _build_zoro_triple_slash(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 5. Zoro (조로) — Santoryu 3 intersecting crescents (1 vertical + 2 diagonal) in emerald & Enma violet rotating together!
	_target_visual_scale = clampf(hit_radius / 1.28, 0.82, 1.50)

	var emerald_mat := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": Color(0.06, 0.36, 0.26), "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.94, "scroll_speed": 10.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	var enma_mat := _make_fx_mat({
		"mode": 3.0, "core": Color(0.95, 0.84, 1.0), "primary": sec_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.88, "scroll_speed": 11.5,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 2,
	})

	# Blade 1: Vertical Santoryu slash (90 deg roll)
	_mesh_inst = _add_mi(_spin_pivot, _get_crescent_wave_mesh(), emerald_mat, Vector3(0.0, 0.0, 0.14), Vector3(0.0, 0.0, 90.0), Vector3(0.96, 1.22, 1.00))
	# Blade 2: Diagonal +36 deg (Enma violet-emerald)
	_add_mi(_spin_pivot, _get_crescent_wave_mesh(), enma_mat, Vector3(0.0, 0.0, 0.0), Vector3(0.0, 0.0, 36.0), Vector3(0.94, 1.15, 0.96))
	# Blade 3: Diagonal -36 deg (Emerald razor)
	_add_mi(_spin_pivot, _get_crescent_wave_mesh(), emerald_mat, Vector3(0.0, 0.0, -0.14), Vector3(0.0, 0.0, -36.0), Vector3(0.94, 1.15, 0.96))

	# Center cyclone glint where the 3 blades cross
	var glint_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.80, "billboard": 1.0, "spin_speed": 10.0,
		"tex": TEX_CC0_STAR, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_quad(), glint_mat, Vector3(0.0, 0.0, 0.36), Vector3.ZERO, Vector3(0.84, 0.84, 0.84))

	spin_speed = 9.0
	_spin_axis = "z"


func _build_naruto_rasenshuriken(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 7A. Naruto Wind Rasenshuriken (나선수리검) — Dazzling cyan 4-blade fast spinning shuriken + bright white-cyan Rasengan core!
	_target_visual_scale = clampf(hit_radius / 0.96, 0.92, 1.58)
	_visual_root.rotation_degrees.z = 12.0

	var wind_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.90, "fresnel_power": 1.4, "scroll_speed": 12.0,
		"tex": TEX_WIND_BLADES, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_shuriken_4blade_mesh(), wind_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.14, 1.35, 1.14))

	var blade_frame_mat := _make_toon_solid_mat(Color(0.76, 0.96, 1.0), core_c, 0.55, 0.45, 0.012)
	_add_mi(_spin_pivot, _get_shuriken_4blade_mesh(), blade_frame_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.92, 0.96, 0.92))

	# Central swirling white-cyan Rasengan orb
	var rasen_core := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": core_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.36, "base_alpha": 0.96, "spin_speed": 18.0,
		"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.22, 16, 10), rasen_core)

	var rasen_shell := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.72, "spin_speed": -14.0, "fresnel_power": 1.8,
		"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.32, 16, 10), rasen_shell)

	var vortex_disc := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.76, "spin_speed": 28.0,
		"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_plane(), vortex_disc, Vector3.ZERO, Vector3.ZERO, Vector3(1.56, 1.0, 1.56))

	spin_speed = 28.0
	_spin_axis = "y"


func _build_naruto_rasengan(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 7B. Naruto Rasengan (나선환) — Swirling white-cyan chakra sphere + tilted chakra flow rings
	_target_visual_scale = clampf(hit_radius / 1.02, 0.88, 1.54)

	var core_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": core_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.36, "base_alpha": 0.96, "spin_speed": 14.0,
		"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.28, 16, 10), core_mat)

	var shell_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.76, "fresnel_power": 1.9, "fresnel_strength": 1.0,
		"scroll_speed": 6.5, "spin_speed": 16.0, "uv_tile": Vector2(1.8, 1.8),
		"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.46, 18, 12), shell_mat)

	var ring_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.84, "spin_speed": 18.0,
		"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_unit_plane(), ring_mat, Vector3.ZERO, Vector3(58.0, 0.0, 26.0), Vector3(1.36, 1.0, 1.36))
	_add_mi(_spin_pivot_b, _get_unit_plane(), ring_mat, Vector3.ZERO, Vector3(-52.0, 42.0, -24.0), Vector3(1.28, 1.0, 1.28))

	var wake_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.62,
		"tex": TEX_CC0_TRACE, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(2, 1.12, 0.56, 0.05), wake_mat)

	spin_speed = 16.0
	_spin_axis = "y"
	_spin_speed_b = -18.0
	_spin_axis_b = "x"


func _build_naruto_bijuu(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 7C. Naruto Kurama Bijuudama (구미 미수옥) — Dense dark red-black Bijuudama orb + purple-red energy rings!
	_target_visual_scale = clampf(hit_radius / 1.02, 0.94, 1.65)
	if explode_radius >= 4.0:
		_target_visual_scale = maxf(_target_visual_scale, 1.44)

	var core_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.96, "fresnel_power": 1.4, "fresnel_strength": 1.15,
		"dark_core": 1.0, "spin_speed": 12.0, "tex": TEX_GRAVITY_RING, "tex_is_alpha": 1.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.32, 18, 12), core_mat)

	var aura_mat := _make_fx_mat({
		"mode": 0.0, "core": Color(1.0, 0.80, 0.30), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.68, "wobble": 0.032, "scroll_speed": 8.0,
		"dark_core": 1.0, "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.46, 16, 10), aura_mat)

	var ring_a_mat := _make_fx_mat({
		"mode": 7.0, "core": Color(0.96, 0.24, 0.20), "primary": Color(0.62, 0.14, 0.94), "secondary": Color(0.96, 0.22, 0.16), "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.90, "spin_speed": 14.0,
		"tex": TEX_ENERGY_RIPPLE, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_unit_plane(), ring_a_mat, Vector3.ZERO, Vector3(62.0, 0.0, 28.0), Vector3(1.56, 1.0, 1.56))
	_add_mi(_spin_pivot_b, _get_unit_plane(), ring_a_mat, Vector3.ZERO, Vector3(-56.0, 42.0, -28.0), Vector3(1.50, 1.0, 1.50))
	var ring_solid := _make_toon_solid_mat(Color(0.58, 0.12, 0.88), Color(1.0, 0.28, 0.18), 0.72, 0.35, 0.012)
	_add_mi(_spin_pivot_b, _get_cached_torus(0.56, 0.62, 20, 6), ring_solid, Vector3.ZERO, Vector3(38.0, 24.0, 18.0))

	var wake_mat := _make_fx_mat({
		"mode": 6.0, "core": Color(1.0, 0.72, 0.28), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.78, "dark_core": 1.0,
		"tex": TEX_CC0_FLAME_ALT, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(3, 1.54, 1.12, 0.16), wake_mat)

	spin_speed = 12.0
	_spin_axis = "y"
	_spin_speed_b = -15.0
	_spin_axis_b = "x"


func _build_aokiji_ice_partisan(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 9. Aokiji (아오키지) — Faceted crystal Ice Partisan spear + trident side prongs + frost ring!
	_target_visual_scale = clampf(hit_radius / 0.98, 0.90, 1.58)

	var spear_mat := _make_fx_mat({
		"mode": 1.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.92, "fresnel_power": 1.5, "fresnel_strength": 1.18,
		"scroll_speed": 1.8, "uv_tile": Vector2(1.8, 2.2),
		"tex": TEX_ICE_FACETS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_ice_lance_mesh(), spear_mat)

	# Side trident / partisan crystal blades flaring from the spear collar
	_add_mi(_spin_pivot, _get_ice_partisan_prongs_mesh(), spear_mat)

	var spine_mat := _make_fx_mat({
		"mode": 1.0, "core": core_c, "primary": core_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.94, "fresnel_power": 2.2,
		"tex": TEX_ICE_FACETS, "tex_is_alpha": 0.0,
	})
	_add_mi(_spin_pivot, _get_ice_lance_mesh(), spine_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.46, 0.46, 0.94))

	for i in 3:
		var ang_deg := float(i) * 120.0
		var fin_piv := Node3D.new()
		fin_piv.rotation_degrees = Vector3(0.0, 0.0, ang_deg)
		_spin_pivot.add_child(fin_piv)
		_add_mi(fin_piv, _get_ice_fin_mesh(), spear_mat)

	var halo_mat := _make_fx_mat({
		"mode": 7.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.80, "spin_speed": -10.0,
		"tex": TEX_SHOCK_STAR, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), halo_mat, Vector3(0.0, 0.0, -0.14), Vector3(90.0, 0.0, 0.0), Vector3(0.96, 1.0, 0.96))

	spin_speed = 8.0
	_spin_axis = "z"


func _build_kizaru_yasakani(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 10. Kizaru (키자루) — Dazzling gold 4-pointed cross starburst photon orb + golden lightspeed laser tail!
	_target_visual_scale = clampf(hit_radius / 0.96, 0.90, 1.54)

	var star_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.38, "base_alpha": 0.96, "fresnel_power": 1.5, "scroll_speed": 12.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_starburst_cross_mesh(), star_mat, Vector3(0.0, 0.0, 0.16), Vector3.ZERO, Vector3(1.05, 1.05, 1.05))
	_add_mi(_spin_pivot, _get_cached_sphere(0.22, 14, 10), star_mat, Vector3(0.0, 0.0, 0.16))

	# Golden lightspeed laser tail cone trailing behind along -Z
	var tail_cone_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.30, "base_alpha": 0.80, "fade_ends": 1.0, "scroll_speed": 16.0,
		"uv_tile": Vector2(1.5, 2.0), "tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_open_taper_cone_mesh(0.20, -1.35, 0.20, 0.02, 16), tail_cone_mat)

	var streak_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.80,
		"tex": TEX_CC0_TRACE, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(2, 1.48, 0.44, 0.25), streak_mat)

	var flare_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.36, "base_alpha": 0.90, "billboard": 1.0, "spin_speed": 8.0,
		"tex": TEX_CC0_STAR, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_quad(), flare_mat, Vector3(0.0, 0.0, 0.26), Vector3.ZERO, Vector3(1.16, 1.16, 1.16))

	spin_speed = 14.0
	_spin_axis = "z"


func _build_law_room_slash(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 11. Law (로우) — Translucent neon cyan ROOM curved scalpel slash + emerald Gamma Knife blade + rotating ROOM ring!
	_target_visual_scale = clampf(hit_radius / 1.18, 0.84, 1.50)

	# Curved surgical scalpel crescent
	var room_slash_mat := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": Color(0.04, 0.34, 0.44), "ink": ink_c,
		"intensity": 1.30, "base_alpha": 0.92, "scroll_speed": 10.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_visual_root, _get_crescent_wave_mesh(), room_slash_mat, Vector3.ZERO, Vector3(0.0, 0.0, 14.0), Vector3(0.96, 1.18, 0.96))

	# Emerald Gamma Knife razor inner arc
	var gamma_mat := _make_fx_mat({
		"mode": 3.0, "core": Color(0.90, 1.0, 0.95), "primary": sec_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.86, "scroll_speed": 12.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_crescent_wave_mesh(), gamma_mat, Vector3(0.0, 0.02, -0.10), Vector3(0.0, 0.0, -10.0), Vector3(0.84, 1.12, 0.84))

	# Translucent ROOM surgery bubble enclosing the slash
	var dome_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.34, "fresnel_power": 2.4, "fresnel_strength": 1.25,
		"spin_speed": 6.0, "tex": TEX_ENERGY_RIPPLE, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.46, 18, 12), dome_mat, Vector3(0.0, 0.0, -0.05))

	# Rotating cyan ROOM perimeter ring
	var ring_mat := _make_toon_solid_mat(pri_c, core_c, 0.65, 0.45, 0.010)
	_add_mi(_spin_pivot, _get_cached_torus(0.56, 0.60, 24, 7), ring_mat, Vector3(0.0, 0.0, -0.05), Vector3(32.0, 0.0, 18.0))

	var op_ring_fx := _make_fx_mat({
		"mode": 7.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.78, "spin_speed": 14.0,
		"tex": TEX_ENERGY_RIPPLE, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_spin_pivot_b, _get_unit_plane(), op_ring_fx, Vector3(0.0, 0.0, -0.05), Vector3(68.0, 0.0, -22.0), Vector3(1.38, 1.0, 1.38))

	spin_speed = 9.0
	_spin_axis = "y"
	_spin_speed_b = -12.0
	_spin_axis_b = "z"


func _build_shanks_haki_slash(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 12. Shanks (샹크스) — Massive Conqueror's Haki crimson+pitch-black crescent + zigzag black-red Haki lightning!
	_target_visual_scale = clampf(hit_radius / 1.32, 0.88, 1.56)

	var haki_slash := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.95, "scroll_speed": 10.5,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_visual_root, _get_crescent_wave_mesh(), haki_slash, Vector3.ZERO, Vector3(0.0, 0.0, 12.0), Vector3(1.16, 1.42, 1.14))

	# Pitch-black Conqueror's Haki inner shadow slash wake
	var black_slash := _make_fx_mat({
		"mode": 3.0, "core": pri_c, "primary": Color(0.18, 0.02, 0.06), "secondary": ink_c, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.88, "scroll_speed": 12.5,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_crescent_wave_mesh(), black_slash, Vector3(0.0, 0.04, -0.14), Vector3(0.0, 0.0, -6.0), Vector3(1.06, 1.32, 1.06))

	# 3D jagged black-red Conqueror's Haki lightning bolts crackling across the slash
	var zz_mat := _make_fx_mat({
		"mode": 4.0, "core": Color(1.0, 0.52, 0.56), "primary": pri_c, "secondary": ink_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.94, "scroll_speed": 15.0,
		"tex": TEX_LIGHTNING_INK, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_spin_pivot, _get_zigzag_lightning_mesh(1.52, 0.34, 0.082), zz_mat, Vector3(0.0, 0.0, 0.08), Vector3(0.0, 90.0, 0.0))

	var spark_card := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.82, "billboard": 1.0, "spin_speed": 6.0,
		"tex": TEX_CC0_SPARK_BOLT, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_quad(), spark_card, Vector3(0.0, 0.0, 0.42), Vector3.ZERO, Vector3(1.02, 1.02, 1.02))

	spin_speed = 8.0
	_spin_axis = "z"


func _build_itachi_crow_fire(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 13A. Itachi (이타치 · 호화구/기본) — Crimson Uchiha fireball orbited by 5 sculpted black crow silhouettes!
	_target_visual_scale = clampf(hit_radius / 1.05, 0.90, 1.56)

	var core_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": core_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.95, "fresnel_power": 1.4, "scroll_speed": 6.0,
		"tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_visual_root, _get_cached_sphere(0.24, 14, 8), core_mat)

	var shell_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.84, "fresnel_power": 1.8, "wobble": 0.036,
		"scroll_speed": 7.5, "uv_tile": Vector2(2.0, 1.8), "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_cached_sphere(0.38, 16, 10), shell_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.14))

	var wake_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.22, "base_alpha": 0.68, "fade_ends": 1.0, "scroll_speed": 9.5,
		"tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_flame_wake_mesh(), wake_mat)

	# 5 black Uchiha crow silhouettes orbiting the fireball!
	var crow_mat := _make_toon_solid_mat(Color(0.04, 0.03, 0.07), Color(0.95, 0.16, 0.26), 0.72, 0.30, 0.016)
	for ci in 3:
		var ang := (TAU * float(ci)) / 3.0
		var orbit_r := 0.68
		_add_mi(
			_spin_pivot,
			_get_crow_silhouette_mesh(),
			crow_mat,
			Vector3(cos(ang) * orbit_r, sin(ang) * 0.20, sin(ang) * orbit_r),
			Vector3(10.0, -rad_to_deg(ang), 18.0),
			Vector3(1.42, 1.42, 1.42)
		)
	for ci2 in 2:
		var ang2 := float(ci2) * PI + 0.75
		var orbit_r2 := 0.72
		_add_mi(
			_spin_pivot_b,
			_get_crow_silhouette_mesh(),
			crow_mat,
			Vector3(cos(ang2) * orbit_r2, cos(ang2) * 0.28, sin(ang2) * orbit_r2),
			Vector3(-14.0, -rad_to_deg(ang2), -20.0),
			Vector3(1.36, 1.36, 1.36)
		)

	spin_speed = 9.0
	_spin_axis = "y"
	_spin_speed_b = -11.5
	_spin_axis_b = "x"


func _build_itachi_yasaka(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 13B. Itachi Susanoo Yasaka Magatama (야사카의 곡옥) — 3 rotating Magatama beads + golden chakra ring!
	_target_visual_scale = clampf(hit_radius / 0.95, 0.88, 1.52)
	_visual_root.rotation_degrees.z = 12.0

	var bead_mat := _make_toon_solid_mat(pri_c, core_c, 0.58, 0.38, 0.016)
	_mesh_inst = _add_mi(_spin_pivot, _get_yasaka_magatama_mesh(), bead_mat)

	var aura_m := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.78, "scroll_speed": 6.5,
		"tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_yasaka_magatama_mesh(), aura_m, Vector3.ZERO, Vector3.ZERO, Vector3(1.14, 1.26, 1.14))

	var ring_mat := _make_toon_solid_mat(Color(0.98, 0.76, 0.22), core_c, 0.48, 0.36, 0.014)
	_add_mi(_spin_pivot, _get_cached_torus(0.28, 0.34, 20, 8), ring_mat)

	var vortex_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.76, "spin_speed": 22.0,
		"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), vortex_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.48, 1.0, 1.48))

	spin_speed = 24.0
	_spin_axis = "y"


func _build_itachi_amaterasu(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 13C. Itachi Amaterasu (아마테라스 흑염) — Pitch-black void core + crimson-magenta black-flame rim!
	_target_visual_scale = clampf(hit_radius / 1.04, 0.92, 1.62) * 1.15
	if explode_radius >= 4.0:
		_target_visual_scale = maxf(_target_visual_scale, 1.42)

	var pitch_core := _make_toon_solid_mat(Color(0.015, 0.010, 0.028), Color(0.95, 0.12, 0.34), 0.75, 0.20, 0.022)
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.31, 16, 10), pitch_core)

	var core_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.78, "fresnel_power": 1.8, "dark_core": 1.0, "scroll_speed": 5.5,
		"tex": TEX_BLACK_FLAME, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.38, 14, 10), core_mat)

	var shell_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.30, "base_alpha": 0.88, "fresnel_power": 1.8, "fresnel_strength": 1.0,
		"scroll_speed": 7.4, "uv_tile": Vector2(2.0, 1.8), "wobble": 0.044, "dark_core": 1.0,
		"tex": TEX_BLACK_FLAME, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.42, 16, 10), shell_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.18))

	var wake_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.78, "fade_ends": 1.0, "scroll_speed": 9.5, "dark_core": 1.0,
		"tex": TEX_BLACK_FLAME, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_flame_wake_mesh(), wake_mat)

	var fin_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.30, "base_alpha": 0.92, "dark_core": 1.0,
		"tex": TEX_BLACK_FLAME, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(3, 1.66, 1.32, 0.30), fin_mat)

	spin_speed = 9.5
	_spin_axis = "z"


func _build_pain_gravity(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 14. Pain (페인) — Rinnegan concentric purple wave + Chibaku Tensei core orbited by 6 floating rock fragments!
	_target_visual_scale = clampf(hit_radius / 1.06, 0.88, 1.56)

	var core_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.95, "fresnel_power": 1.5, "fresnel_strength": 1.1,
		"dark_core": 1.0, "spin_speed": 9.0, "tex": TEX_ENERGY_RIPPLE, "tex_is_alpha": 1.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.32, 16, 10), core_mat)

	# Concentric Rinnegan ripple discs
	var ripple_mat := _make_fx_mat({
		"mode": 7.0, "core": Color(0.92, 0.82, 1.0), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.86, "spin_speed": 10.0,
		"tex": TEX_ENERGY_RIPPLE, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), ripple_mat, Vector3(0.0, 0.0, 0.12), Vector3(90.0, 0.0, 0.0), Vector3(1.26, 1.0, 1.26))
	_add_mi(_visual_root, _get_unit_plane(), ripple_mat, Vector3(0.0, 0.0, -0.18), Vector3(90.0, 0.0, 0.0), Vector3(1.48, 1.0, 1.48))

	# 6 sculpted floating rock fragments orbiting the Chibaku Tensei gravity core!
	var rock_mat := _make_toon_solid_mat(Color(0.32, 0.28, 0.38), Color(0.76, 0.44, 1.0), 0.72, 0.22, 0.015)
	for ri in 3:
		var ang := (TAU * float(ri)) / 3.0
		var r_orb := 0.56
		_add_mi(
			_spin_pivot,
			_get_rock_chunk_mesh(ri),
			rock_mat,
			Vector3(cos(ang) * r_orb, sin(ang) * 0.22, sin(ang) * r_orb),
			Vector3(float(ri) * 40.0, rad_to_deg(ang), 25.0),
			Vector3(1.05, 1.05, 1.05)
		)
	for rj in 3:
		var ang2 := (TAU * float(rj)) / 3.0 + 0.52
		var r_orb2 := 0.60
		_add_mi(
			_spin_pivot_b,
			_get_rock_chunk_mesh((rj + 1) % 3),
			rock_mat,
			Vector3(cos(ang2) * r_orb2, sin(ang2) * r_orb2, cos(ang2) * 0.24),
			Vector3(25.0, float(rj) * 50.0, -35.0),
			Vector3(0.95, 0.95, 0.95)
		)

	spin_speed = 6.8
	_spin_axis = "y"
	_spin_speed_b = -8.6
	_spin_axis_b = "x"


func _build_yasuo_tornado(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 15. Yasuo (야스오) — Steel-cyan whirlwind tornado column + wrapping wind blade ribbons + orbiting gale crescent!
	_keep_upright = true
	_base_pitch_rad = deg_to_rad(7.0)
	_target_visual_scale = clampf(hit_radius / 1.24, 0.84, 1.48)

	var funnel_mat := _make_fx_mat({
		"mode": 5.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.76, "fade_ends": 0.90, "scroll_speed": 10.0,
		"scroll_dir": Vector2(0.35, -1.0), "uv_tile": Vector2(2.4, 1.8),
		"tex": TEX_WIND_BLADES, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_tornado_funnel_mesh(), funnel_mat)

	var ribbon_mat := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.88, "scroll_speed": 13.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_tornado_helix_mesh(), ribbon_mat)

	# Sharp wind crescent encircling the gale column
	_add_mi(_spin_pivot_b, _get_crescent_wave_mesh(), ribbon_mat, Vector3(0.0, 0.25, 0.0), Vector3(0.0, 0.0, 12.0), Vector3(0.72, 0.90, 0.72))

	var swirl_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.72, "spin_speed": 20.0,
		"tex": TEX_CC0_TWIRL_A, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot_b, _get_unit_plane(), swirl_mat, Vector3(0.0, -0.44, 0.0), Vector3.ZERO, Vector3(1.10, 1.0, 1.10))
	_add_mi(_spin_pivot_b, _get_unit_plane(), swirl_mat, Vector3(0.0, 0.88, 0.0), Vector3.ZERO, Vector3(1.44, 1.0, 1.44))

	spin_speed = 24.0
	_spin_axis = "y"
	_spin_speed_b = -16.0
	_spin_axis_b = "y"


func _build_leesin_sonic(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 16. Lee Sin (리 신) — Gold-cyan 3 concentric Dragon Sonic Wave rings + glowing chi palm bullet core!
	_target_visual_scale = clampf(hit_radius / 1.04, 0.88, 1.50)

	var core_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.95, "fresnel_power": 1.7, "scroll_speed": 10.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_sonic_bullet_mesh(), core_mat, Vector3(0.0, 0.0, 0.22), Vector3.ZERO, Vector3(0.80, 0.80, 1.12))

	# 3 crisp concentric gold-cyan Dragon Sonic Wave rings
	var gold_torus := _make_toon_solid_mat(Color(1.0, 0.78, 0.18), core_c, 0.65, 0.42, 0.010)
	var ring_configs := [
		[0.36, 0.98, TEX_SHOCK_STAR, 10.0, 0.94, pri_c, 0.26],
		[0.00, 1.34, TEX_ENERGY_RIPPLE, -14.0, 0.92, sec_c, 0.36],
		[-0.36, 1.66, TEX_SHOCK_STAR, 8.0, 0.84, pri_c, 0.46],
	]
	for rc in ring_configs:
		var rmat := _make_fx_mat({
			"mode": 7.0, "core": core_c, "primary": rc[5], "secondary": sec_c, "ink": ink_c,
			"intensity": 1.30, "base_alpha": float(rc[4]), "spin_speed": float(rc[3]),
			"tex": str(rc[2]), "tex_is_alpha": 1.0, "render_priority": 2,
		})
		var s := float(rc[1])
		_add_mi(_visual_root, _get_unit_plane(), rmat, Vector3(0.0, 0.0, float(rc[0])), Vector3(90.0, 0.0, 0.0), Vector3(s, 1.0, s))
		var tr := float(rc[6])
		_add_mi(_spin_pivot, _get_cached_torus(tr, tr + 0.045, 20, 7), gold_torus, Vector3(0.0, 0.0, float(rc[0])), Vector3(90.0, 0.0, 0.0))

	var helix_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": sec_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.72, "fade_ends": 0.9, "scroll_speed": 14.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_double_helix_mesh(), helix_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.88, 0.88, 0.94))

	spin_speed = 16.0
	_spin_axis = "z"


func _build_zed_shuriken(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 17. Zed (제드) — Black-iron + crimson-edge 3-blade Shadow Shuriken + ink shadow afterimage!
	_target_visual_scale = clampf(hit_radius / 0.95, 0.88, 1.52)
	_visual_root.rotation_degrees.z = 10.0

	var steel_mat := _make_toon_solid_mat(Color(0.11, 0.10, 0.15), pri_c, 0.52, 0.48, 0.014)
	_mesh_inst = _add_mi(_spin_pivot, _get_shuriken_3blade_mesh(), steel_mat)

	var edge_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.86, "fresnel_power": 1.4, "scroll_speed": 9.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_shuriken_3blade_mesh(), edge_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.09, 1.24, 1.09))

	# Trailing dark ink shadow afterimage shuriken slightly offset behind
	var shadow_ghost_mat := _make_fx_mat({
		"mode": 4.0, "core": pri_c, "primary": Color(0.16, 0.02, 0.14), "secondary": ink_c, "ink": ink_c,
		"intensity": 1.14, "base_alpha": 0.62, "dark_core": 1.0,
		"tex": TEX_BLACK_FLAME, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_shuriken_3blade_mesh(), shadow_ghost_mat, Vector3(0.0, -0.05, -0.14), Vector3(0.0, 22.0, 0.0), Vector3(0.96, 1.0, 0.96))

	_add_mi(_spin_pivot, _get_cached_torus(0.09, 0.16, 16, 7), steel_mat)
	var blur_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.74, "spin_speed": 26.0,
		"tex": TEX_CC0_TWIRL_A, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), blur_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.48, 1.0, 1.48))

	spin_speed = 26.0
	_spin_axis = "y"


func _build_lux_starlight(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 18. Lux (럭스) — Prismatic gold-white 8-pointed starlight radiance orb + rotating prism rings!
	_target_visual_scale = clampf(hit_radius / 0.98, 0.90, 1.60) * 1.12

	var star_mat := _make_fx_mat({
		"mode": 4.0, "core": Color(1.0, 1.0, 0.94), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.38, "base_alpha": 0.98, "fresnel_power": 1.4, "scroll_speed": 8.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_star_8point_mesh(), star_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.34, 1.34, 1.34))

	var orb_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": sec_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.86, "fresnel_power": 2.0, "fresnel_strength": 1.2,
		"scroll_speed": 5.5, "spin_speed": 12.0, "wobble": 0.018,
		"tex": TEX_CC0_MAGIC, "tex_is_alpha": 1.0,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.30, 18, 12), orb_mat)

	var ring_a := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.88, "spin_speed": 12.0,
		"tex": TEX_CC0_MAGIC, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_unit_plane(), ring_a, Vector3.ZERO, Vector3(72.0, 0.0, 26.0), Vector3(1.18, 1.0, 1.18))

	var ring_b := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": sec_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.86, "spin_speed": -14.0,
		"tex": TEX_SHOCK_STAR, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot_b, _get_unit_plane(), ring_b, Vector3.ZERO, Vector3(-62.0, 38.0, -24.0), Vector3(1.14, 1.0, 1.14))

	var flare := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.30, "base_alpha": 0.78, "billboard": 1.0, "spin_speed": 14.0,
		"tex": TEX_CC0_STAR, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_quad(), flare, Vector3.ZERO, Vector3.ZERO, Vector3(0.92, 0.92, 0.92))

	spin_speed = 12.0
	_spin_axis = "y"
	_spin_speed_b = -15.0
	_spin_axis_b = "x"


func _build_kaido_boro_breath(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 19A. Kaido Boro Breath (열식 보로 브레스) — Violet-red dragon plasma orb + black thundercloud rings!
	_target_visual_scale = clampf(hit_radius / 1.02, 0.94, 1.65) * 1.15

	var core_mat := _make_fx_mat({
		"mode": 0.0, "core": Color(0.76, 0.24, 1.0), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.38, "base_alpha": 0.96, "fresnel_power": 1.4, "scroll_speed": 7.2,
		"tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.32, 16, 10), core_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.25))

	var plasma_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": Color(1.0, 0.36, 0.08), "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.78, "wobble": 0.044, "scroll_speed": 8.5,
		"uv_tile": Vector2(2.0, 1.8), "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.45, 18, 12), plasma_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.95, 0.95, 1.34))

	# Dark thundercloud rings framing the trailing blast wake (never crossing the orb face like a bar!)
	var cloud_mat := _make_toon_solid_mat(Color(0.11, 0.06, 0.18), Color(0.78, 0.32, 1.0), 0.72, 0.24, 0.014)
	_add_mi(_spin_pivot, _get_cached_torus(0.42, 0.50, 20, 8), cloud_mat, Vector3(0.0, 0.0, -0.34), Vector3(90.0, 8.0, 0.0))
	_add_mi(_spin_pivot_b, _get_cached_torus(0.32, 0.39, 18, 7), cloud_mat, Vector3(0.0, 0.0, -0.66), Vector3(90.0, -10.0, 0.0))

	var wake_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.76, "fade_ends": 1.0, "scroll_speed": 10.5,
		"tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_flame_wake_mesh(), wake_mat)

	var bolt_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": Color(0.72, 0.32, 1.0), "secondary": pri_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.86,
		"tex": TEX_CC0_FLAME_ALT, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(3, 1.64, 1.24, 0.24), bolt_mat)

	spin_speed = 9.5
	_spin_axis = "z"
	_spin_speed_b = -11.0
	_spin_axis_b = "y"


func _build_kaido_gust(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	# 19B. Kaido Demolition Gust (괴풍) — Cyan-violet dragon scythe wind blades + purple Conqueror lightning!
	_keep_upright = true
	_base_pitch_rad = deg_to_rad(8.0)
	_target_visual_scale = clampf(hit_radius / 1.15, 0.88, 1.56) * 1.12

	var wind_scythe := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.94, "scroll_speed": 12.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_crescent_wave_mesh(), wind_scythe, Vector3(0.0, 0.14, 0.0), Vector3(0.0, 0.0, 26.0), Vector3(0.96, 1.18, 0.96))

	var purple_scythe := _make_fx_mat({
		"mode": 3.0, "core": Color(0.92, 0.84, 1.0), "primary": sec_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.88, "scroll_speed": 13.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_crescent_wave_mesh(), purple_scythe, Vector3(0.0, -0.14, -0.06), Vector3(0.0, 0.0, -26.0), Vector3(0.94, 1.14, 0.94))

	# Twisted dragon gale funnel core
	var funnel_mat := _make_fx_mat({
		"mode": 5.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.66, "fade_ends": 0.9, "scroll_speed": 10.0,
		"tex": TEX_WIND_BLADES, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot_b, _get_tornado_funnel_mesh(), funnel_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.84, 0.88, 0.84))

	var twirl_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.78, "spin_speed": 22.0,
		"tex": TEX_CC0_TWIRL_B, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_spin_pivot_b, _get_unit_plane(), twirl_mat, Vector3(0.0, 0.65, 0.0), Vector3.ZERO, Vector3(1.36, 1.0, 1.36))

	spin_speed = 18.0
	_spin_axis = "y"
	_spin_speed_b = -22.0
	_spin_axis_b = "y"


func _build_fire_ball(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color, dcore: float, st_low: String) -> void:
	var is_amat := (st_low.find("amaterasu") >= 0 or dcore > 0.5)
	var is_magma := (st_low.find("magma") >= 0)
	_target_visual_scale = clampf(hit_radius / 1.12, 0.80, 1.65)
	if is_amat or is_magma:
		_target_visual_scale *= 1.18
	if explode_radius >= 4.4:
		_target_visual_scale = maxf(_target_visual_scale, 1.42)

	# 1) Inner incandescent core sphere (or dark abyssal void core for Amaterasu)
	var core_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": core_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.38 if not is_amat else 1.15, "base_alpha": 0.95, "fresnel_power": 1.4,
		"dark_core": 1.0 if is_amat else 0.0, "scroll_speed": 5.5,
		"tex": TEX_BLACK_FLAME if is_amat else TEX_FLAME_WISPS, "tex_is_alpha": 1.0 if is_amat else 0.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.24, 14, 8), core_mat)

	# 2) Outer boiling turbulent flame envelope
	var shell_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.86, "fresnel_power": 1.9, "fresnel_strength": 0.9,
		"scroll_speed": 6.8, "scroll_dir": Vector2(0.2, -1.0), "uv_tile": Vector2(2.0, 1.8),
		"wobble": 0.042, "dark_core": dcore,
		"tex": TEX_BLACK_FLAME if is_amat else TEX_FLAME_WISPS, "tex_is_alpha": 1.0 if is_amat else 0.0,
		"render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.41, 16, 10), shell_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.0, 1.16))

	# 3) Sculpted fluted trailing flame wake cone tapering behind along -Z (soft eroded fade)
	var wake_mat := _make_fx_mat({
		"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.22, "base_alpha": 0.66, "fresnel_power": 1.6, "fade_ends": 1.0,
		"scroll_speed": 9.2, "scroll_dir": Vector2(0.18, -1.0), "uv_tile": Vector2(2.4, 1.8),
		"dark_core": dcore, "tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_flame_wake_mesh(), wake_mat)

	# 4) 3 wide intersected radial flame tongue fins bursting beyond the wake cone!
	var fin_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.88, "dark_core": dcore,
		"tex": TEX_BLACK_FLAME if is_amat else TEX_CC0_FLAME_ALT, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(3, 1.62, 1.26, 0.28), fin_mat)

	# 5) Front air-compression shock twirl ring
	var nose_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.22, "base_alpha": 0.72, "spin_speed": 14.0,
		"tex": TEX_CC0_TWIRL_A, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), nose_mat, Vector3(0.0, 0.0, 0.26), Vector3(90.0, 0.0, 0.0), Vector3(0.95, 1.0, 0.95))

	# 6) Molten volcanic rock fragments orbiting magma_eruption
	if is_magma:
		var crust_mat := _make_toon_solid_mat(Color(0.22, 0.06, 0.04), Color(1.0, 0.48, 0.12), 0.72, 0.22, 0.014)
		for ci in 3:
			var ang := float(ci) * (TAU / 3.0)
			_add_mi(
				_spin_pivot,
				_get_cached_sphere(0.115, 7, 5),
				crust_mat,
				Vector3(cos(ang) * 0.36, sin(ang) * 0.36, -0.02),
				Vector3(35.0, rad_to_deg(ang), 25.0),
				Vector3(1.25, 0.85, 1.15)
			)
	spin_speed = 9.0
	_spin_axis = "z"


func _build_ice_spear(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	_target_visual_scale = clampf(hit_radius / 1.00, 0.88, 1.55)
	var ice_pri := pri_c.lerp(Color(0.36, 0.86, 0.98), 0.45)
	var ice_sec := sec_c.lerp(Color(0.10, 0.30, 0.64), 0.55)
	var ice_core := Color(0.92, 0.98, 1.0)

	# 1) Sculpted faceted hexagonal ice crystal spearhead & shaft
	var spear_mat := _make_fx_mat({
		"mode": 1.0, "core": ice_core, "primary": ice_pri, "secondary": ice_sec, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.90, "fresnel_power": 1.6, "fresnel_strength": 1.15,
		"scroll_speed": 1.6, "uv_tile": Vector2(1.8, 2.2),
		"tex": TEX_ICE_FACETS, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_ice_lance_mesh(), spear_mat)

	# 2) Inner bright crystalline spine core
	var spine_mat := _make_fx_mat({
		"mode": 1.0, "core": ice_core, "primary": ice_core, "secondary": ice_pri, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.94, "fresnel_power": 2.2,
		"tex": TEX_ICE_FACETS, "tex_is_alpha": 0.0,
	})
	_add_mi(_spin_pivot, _get_ice_lance_mesh(), spine_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.45, 0.45, 0.92))

	# 3) 3 rotating radial crystal wing fins at the guard collar
	for i in 3:
		var ang_deg := float(i) * 120.0
		var fin_piv := Node3D.new()
		fin_piv.rotation_degrees = Vector3(0.0, 0.0, ang_deg)
		_spin_pivot.add_child(fin_piv)
		_add_mi(fin_piv, _get_ice_fin_mesh(), spear_mat)

	# 4) Rear frost star halo ring + slipstream streaks
	var halo_mat := _make_fx_mat({
		"mode": 7.0, "core": ice_core, "primary": ice_pri, "secondary": ice_sec, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.78, "spin_speed": -10.0,
		"tex": TEX_SHOCK_STAR, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), halo_mat, Vector3(0.0, 0.0, -0.18), Vector3(90.0, 0.0, 0.0), Vector3(0.86, 1.0, 0.86))

	var streak_mat := _make_fx_mat({
		"mode": 6.0, "core": ice_core, "primary": ice_pri, "secondary": ice_sec, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.65,
		"tex": TEX_CC0_TRACE, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(2, 1.18, 0.42, -0.05), streak_mat)

	spin_speed = 7.5
	_spin_axis = "z"


func _build_shuriken(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color, st_low: String) -> void:
	_target_visual_scale = clampf(hit_radius / 0.95, 0.86, 1.50)
	var is_yasaka := (st_low.find("yasaka") >= 0 or st_low.find("magatama") >= 0)
	var is_wind := (st_low.find("wind") >= 0 or st_low.find("rasen") >= 0)

	# Tilt slightly so quarter-view camera always sees full 3D depth & bevel
	_visual_root.rotation_degrees.z = 8.0

	if is_yasaka:
		# 3 fiery curved Yasaka Magatama beads linked by golden chakra ring
		var bead_mat := _make_toon_solid_mat(pri_c, core_c, 0.55, 0.36, 0.016)
		_mesh_inst = _add_mi(_spin_pivot, _get_yasaka_magatama_mesh(), bead_mat)
		var aura_m := _make_fx_mat({
			"mode": 0.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
			"intensity": 1.32, "base_alpha": 0.78, "scroll_speed": 6.5,
			"tex": TEX_FLAME_WISPS, "tex_is_alpha": 0.0, "render_priority": 1,
		})
		_add_mi(_spin_pivot, _get_yasaka_magatama_mesh(), aura_m, Vector3.ZERO, Vector3.ZERO, Vector3(1.12, 1.25, 1.12))
		var ring_mat := _make_toon_solid_mat(Color(0.96, 0.72, 0.22), core_c, 0.45, 0.35, 0.014)
		_add_mi(_spin_pivot, _get_cached_torus(0.28, 0.34, 20, 8), ring_mat)
		var vortex_mat := _make_fx_mat({
			"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
			"intensity": 1.24, "base_alpha": 0.74, "spin_speed": 22.0,
			"tex": TEX_RASENGAN_VORTEX, "tex_is_alpha": 1.0, "render_priority": 2,
		})
		_add_mi(_visual_root, _get_unit_plane(), vortex_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.48, 1.0, 1.48))
	else:
		# Authentic 4-blade swept Fuma Shuriken (Gunmetal steel body + glowing edge aura + hub ring)
		var steel_col := Color(0.14, 0.14, 0.19) if not is_wind else Color(0.68, 0.92, 0.98)
		var steel_mat := _make_toon_solid_mat(steel_col, pri_c.lightened(0.35), 0.38, 0.42, 0.012)
		_mesh_inst = _add_mi(_spin_pivot, _get_shuriken_4blade_mesh(), steel_mat)

		# Glowing razor cutting-edge energy shell
		var edge_mat := _make_fx_mat({
			"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
			"intensity": 1.30, "base_alpha": 0.84, "fresnel_power": 1.4, "scroll_speed": 8.0,
			"tex": TEX_WIND_BLADES if is_wind else TEX_BEAM_PLASMA, "tex_is_alpha": 0.0, "render_priority": 1,
		})
		_add_mi(_spin_pivot, _get_shuriken_4blade_mesh(), edge_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.07, 1.25, 1.07))

		# Machined metallic hub collar + glowing inner ring
		_add_mi(_spin_pivot, _get_cached_torus(0.10, 0.165, 18, 8), steel_mat)
		var hub_glow_mat := _make_fx_mat({
			"mode": 2.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
			"intensity": 1.32, "base_alpha": 0.90, "spin_speed": 14.0,
			"tex": TEX_RASENGAN_VORTEX if is_wind else TEX_BEAM_PLASMA, "tex_is_alpha": 1.0 if is_wind else 0.0, "render_priority": 2,
		})
		_add_mi(_spin_pivot, _get_cached_sphere(0.115 if is_wind else 0.085, 12, 8), hub_glow_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.65 if not is_wind else 1.0, 1.0))

		# High-speed spin motion blur twirl disc
		var blur_mat := _make_fx_mat({
			"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
			"intensity": 1.24, "base_alpha": 0.72, "spin_speed": 26.0,
			"tex": TEX_RASENGAN_VORTEX if is_wind else TEX_CC0_TWIRL_A, "tex_is_alpha": 1.0, "render_priority": 2,
		})
		_add_mi(_visual_root, _get_unit_plane(), blur_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.48, 1.0, 1.48))

	spin_speed = 26.0
	_spin_axis = "y"


func _build_spy_kunai(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	_target_visual_scale = clampf(hit_radius / 0.95, 0.92, 1.45)

	# 1) Bold sculpted diamond throwing blade (cel-shaded gunmetal steel + crisp ink outline)
	var steel_mat := _make_toon_solid_mat(Color(0.28, 0.31, 0.40), pri_c.lightened(0.42), 0.44, 0.48, 0.016)
	var grip_mat := _make_toon_solid_mat(Color(0.11, 0.09, 0.13), Color(0.36, 0.32, 0.42), 0.26, 0.16, 0.014)
	var accent_mat := _make_toon_solid_mat(pri_c, core_c, 0.48, 0.38, 0.014)

	_mesh_inst = _add_mi(_spin_pivot, _get_kunai_blade_mesh(), steel_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.28, 1.28, 1.22))
	# Wrapped grip handle + accent collar + genuine open pommel finger ring
	_add_mi(_spin_pivot, _get_cached_cyl(0.040, 0.044, 0.36, 10), grip_mat, Vector3(0.0, 0.0, -0.20), Vector3(90.0, 0.0, 0.0))
	_add_mi(_spin_pivot, _get_cached_cyl(0.056, 0.056, 0.055, 10), accent_mat, Vector3(0.0, 0.0, -0.04), Vector3(90.0, 0.0, 0.0))
	_add_mi(_spin_pivot, _get_cached_torus(0.054, 0.092, 16, 8), accent_mat, Vector3(0.0, 0.0, -0.44))

	# 2) Subtle glowing cutting-edge aura sheath (leaves metal center visible)
	var aura_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.44, "scroll_speed": 9.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_kunai_blade_mesh(), aura_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.42, 1.48, 1.25))

	# 3) Pulled-back supersonic air-cone & trailing streak fins so blade nose pops out cleanly
	var cone_mat := _make_fx_mat({
		"mode": 4.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.36, "fade_ends": 1.0, "scroll_speed": 12.0,
		"uv_tile": Vector2(2.0, 1.2), "tex": TEX_WIND_BLADES, "tex_is_alpha": 0.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_open_taper_cone_mesh(0.28, -0.82, 0.05, 0.28, 14), cone_mat)

	var trace_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.56, "tex": TEX_CC0_TRACE, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(2, 1.05, 0.34, -0.10), trace_mat)

	spin_speed = 12.0
	_spin_axis = "z"


func _build_cyber_wave(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	_target_visual_scale = clampf(hit_radius / 1.42, 0.78, 1.45)

	# 1) Sculpted 3D Curved Crescent Blade Arc (Sumi-e edge + brushed trail wake)
	var slash_mat := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.92, "scroll_speed": 9.5,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_visual_root, _get_crescent_wave_mesh(), slash_mat, Vector3.ZERO, Vector3(0.0, 0.0, 10.0), Vector3(1.0, 1.25, 1.0))

	# 2) Tightly nested wake crescent (no split X horns — adds volumetric slash depth)
	var slash_b_mat := _make_fx_mat({
		"mode": 3.0, "core": pri_c.lightened(0.35), "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.66, "scroll_speed": 11.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_crescent_wave_mesh(), slash_b_mat, Vector3(0.0, 0.02, -0.14), Vector3(0.0, 0.0, 4.0), Vector3(0.96, 1.05, 0.96))

	# 3) Painterly brush crescent overlay plane (`slash_brush_arc.png`)
	var arc_card_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.80,
		"tex": TEX_SLASH_ARC, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_visual_root, _get_unit_plane(), arc_card_mat, Vector3(0.0, 0.03, -0.22), Vector3(0.0, 180.0, 10.0), Vector3(2.42, 1.0, 1.92))

	# 4) Center leading-edge lens-flare glint
	var glint_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.30, "base_alpha": 0.78, "billboard": 1.0, "spin_speed": 4.0,
		"tex": TEX_CC0_STAR, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_quad(), glint_mat, Vector3(0.0, 0.0, 0.44), Vector3.ZERO, Vector3(0.75, 0.75, 0.75))


func _build_esper_wave(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color, dcore: float, st_low: String) -> void:
	var is_lux := (st_low.find("lux") >= 0)
	var is_amat := (st_low.find("amaterasu") >= 0 or st_low.find("black_flame") >= 0)
	var is_grav := (st_low.find("gravity") >= 0 or st_low.find("blackhole") >= 0 or st_low.find("rinnegan") >= 0 or (pri_c.b > 0.68 and pri_c.r > 0.44 and pri_c.g < 0.52))
	_target_visual_scale = clampf(hit_radius / 1.05, 0.85, 1.55)
	if is_lux or is_amat:
		_target_visual_scale *= 1.18

	var shell_tex := TEX_BLACK_FLAME if is_amat else (TEX_GRAVITY_RING if is_grav else TEX_BEAM_PLASMA)
	var shell_alpha_tex := 1.0 if (is_amat or is_grav) else 0.0
	var disk_tex := TEX_BLACK_FLAME if is_amat else (TEX_GRAVITY_RING if is_grav else (TEX_CC0_MAGIC if is_lux else TEX_RASENGAN_VORTEX))

	# 1) Inner core sphere (luminous energy core or dark singularity/amaterasu void core)
	var core_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": core_c if dcore < 0.5 else pri_c, "secondary": pri_c, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.94, "fresnel_power": 1.6, "dark_core": dcore, "spin_speed": 10.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.28, 16, 10), core_mat)

	# 2) Outer swirling energy shell
	var shell_mat := _make_fx_mat({
		"mode": 2.0, "core": core_c, "primary": sec_c if is_lux else pri_c, "secondary": pri_c if is_lux else sec_c, "ink": ink_c,
		"intensity": 1.24 if is_lux else 1.26, "base_alpha": 0.78 if is_lux else 0.72, "fresnel_power": 1.9 if is_lux else 2.2, "fresnel_strength": 1.05 if is_lux else 0.95,
		"scroll_speed": 5.5, "spin_speed": 12.0, "uv_tile": Vector2(1.8, 1.8), "wobble": 0.025,
		"dark_core": dcore, "tex": shell_tex, "tex_is_alpha": shell_alpha_tex, "render_priority": 1,
	})
	_add_mi(_spin_pivot, _get_cached_sphere(0.48, 18, 12), shell_mat)

	# 3) Two counter-rotating tilted orbital chakra / gravity / light rings
	var ring_a_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.88 if is_lux else 0.84, "spin_speed": 11.0, "dark_core": dcore,
		"tex": disk_tex, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_unit_plane(), ring_a_mat, Vector3.ZERO, Vector3(64.0, 0.0, 26.0), Vector3(1.38, 1.0, 1.38))

	var ring_b_mat := _make_fx_mat({
		"mode": 6.0, "core": sec_c if is_lux else core_c, "primary": sec_c if is_lux else pri_c, "secondary": pri_c if is_lux else sec_c, "ink": ink_c,
		"intensity": 1.24, "base_alpha": 0.86 if is_lux else 0.78, "spin_speed": -14.0,
		"tex": TEX_SHOCK_STAR if is_lux else TEX_CC0_TWIRL_B, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot_b, _get_unit_plane(), ring_b_mat, Vector3.ZERO, Vector3(-56.0, 38.0, -24.0), Vector3(1.36 if is_lux else 1.30, 1.0, 1.36 if is_lux else 1.30))

	# 4) Billboard spinning vortex card facing camera cleanly
	var card_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.26, "base_alpha": 0.76, "spin_speed": 14.0, "billboard": 1.0, "dark_core": dcore,
		"tex": TEX_CC0_STAR if is_lux else disk_tex, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_visual_root, _get_unit_quad(), card_mat, Vector3.ZERO, Vector3.ZERO, Vector3(1.18, 1.18, 1.18))

	# 5) Trailing wake fins
	var wake_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.56, "dark_core": dcore,
		"tex": TEX_BLACK_FLAME if is_amat else TEX_CC0_TRACE, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(2, 1.05, 0.56, 0.05), wake_mat)

	spin_speed = 12.0
	_spin_axis = "y"
	_spin_speed_b = -15.0
	_spin_axis_b = "x"


func _build_light_bolt(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	_target_visual_scale = clampf(hit_radius / 0.95, 0.88, 1.50)
	var is_electric := (pri_c.b > pri_c.r + 0.14)
	var lance_core := Color(1.0, 0.98, 0.88) if not is_electric else Color(0.92, 0.98, 1.0)
	var bolt_pri := pri_c if not is_electric else Color(0.20, 0.68, 1.0)
	var bolt_sec := sec_c if not is_electric else Color(0.04, 0.16, 0.56)

	# 1) Razor tapered light/lightning spear core
	var lance_mat := _make_fx_mat({
		"mode": 4.0, "core": lance_core, "primary": bolt_pri, "secondary": bolt_sec, "ink": ink_c,
		"intensity": 1.34, "base_alpha": 0.95, "fresnel_power": 1.7, "scroll_speed": 11.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0,
	})
	var lance_scl := Vector3(0.84, 0.84, 1.12) if is_electric else Vector3(1.12, 1.12, 1.04)
	_mesh_inst = _add_mi(_spin_pivot, _get_light_lance_mesh(), lance_mat, Vector3.ZERO, Vector3.ZERO, lance_scl)

	# 2) Double-helix twin spiralling plasma ribbons around the lance (sleeker for electric Chidori)
	var helix_mat := _make_fx_mat({
		"mode": 4.0, "core": lance_core, "primary": bolt_pri, "secondary": bolt_sec, "ink": ink_c,
		"intensity": 1.28, "base_alpha": 0.78 if is_electric else 0.86, "fade_ends": 0.85, "scroll_speed": 14.0,
		"uv_tile": Vector2(1.5, 2.5),
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0,
		"render_priority": 1,
	})
	var helix_scl := Vector3(0.80, 0.80, 1.04) if is_electric else Vector3.ONE
	_add_mi(_spin_pivot, _get_double_helix_mesh(), helix_mat, Vector3.ZERO, Vector3.ZERO, helix_scl)

	# 2b) For electric Chidori lightning, map crisp horizontal anime lightning_ink_bolt.png arcs cleanly along Z
	if is_electric:
		var bolt_fin_mat := _make_fx_mat({
			"mode": 6.0, "core": lance_core, "primary": bolt_pri, "secondary": bolt_sec, "ink": ink_c,
			"intensity": 1.32, "base_alpha": 0.94,
			"tex": TEX_LIGHTNING_INK, "tex_is_alpha": 1.0, "render_priority": 2,
		})
		_add_mi(_visual_root, _get_lightning_bolt_fins_mesh(3, 1.62, 0.64, 0.78), bolt_fin_mat)

	# 3) Front photon star flare / electric discharge spark
	var nose_mat := _make_fx_mat({
		"mode": 6.0, "core": lance_core, "primary": bolt_pri, "secondary": bolt_sec, "ink": ink_c,
		"intensity": 1.32, "base_alpha": 0.88, "billboard": 1.0, "spin_speed": 9.0,
		"tex": TEX_CC0_STAR if not is_electric else TEX_CC0_SPARK_RAD, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	var nose_sz := 0.78 if is_electric else 1.00
	_add_mi(_visual_root, _get_unit_quad(), nose_mat, Vector3(0.0, 0.0, 0.68), Vector3.ZERO, Vector3(nose_sz, nose_sz, nose_sz))

	# 4) Rear plasma streak tail
	var tail_mat := _make_fx_mat({
		"mode": 6.0, "core": lance_core, "primary": bolt_pri, "secondary": bolt_sec, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.68, "tex": TEX_CC0_TRACE, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_radial_fins_mesh(2, 1.35, 0.36, 0.15), tail_mat)

	spin_speed = 20.0
	_spin_axis = "z"


func _build_sonic_wave(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color) -> void:
	_target_visual_scale = clampf(hit_radius / 1.05, 0.88, 1.48)
	var sonic_core := Color(0.90, 0.99, 1.0)
	var sonic_sec := sec_c.lerp(Color(0.05, 0.24, 0.44), 0.62)

	# 1) Sleek elongated Mach teardrop bullet core protruding cleanly ahead of shock rings
	var core_mat := _make_fx_mat({
		"mode": 4.0, "core": sonic_core, "primary": pri_c, "secondary": sonic_sec, "ink": ink_c,
		"intensity": 1.30, "base_alpha": 0.94, "fresnel_power": 1.8, "scroll_speed": 10.0,
		"tex": TEX_BEAM_PLASMA, "tex_is_alpha": 0.0,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_sonic_bullet_mesh(), core_mat, Vector3(0.0, 0.0, 0.22), Vector3.ZERO, Vector3(0.76, 0.76, 1.10))

	# 2) 3 crisp concentric expanding sonic shockwave rings along Z
	var ring_configs := [
		[0.34, 0.94, TEX_SHOCK_STAR, 10.0, 0.94],
		[0.00, 1.30, TEX_ENERGY_RIPPLE, -14.0, 0.90],
		[-0.36, 1.62, TEX_SHOCK_STAR, 8.0, 0.80],
	]
	for rc in ring_configs:
		var rmat := _make_fx_mat({
			"mode": 7.0, "core": sonic_core, "primary": pri_c, "secondary": sonic_sec, "ink": ink_c,
			"intensity": 1.28, "base_alpha": float(rc[4]), "spin_speed": float(rc[3]),
			"tex": str(rc[2]), "tex_is_alpha": 1.0, "render_priority": 2,
		})
		var s := float(rc[1])
		_add_mi(_visual_root, _get_unit_plane(), rmat, Vector3(0.0, 0.0, float(rc[0])), Vector3(90.0, 0.0, 0.0), Vector3(s, 1.0, s))

	# 3) Subtle tight inner Mach slipstream cone (doesn't hide the shock rings!)
	var cone_mat := _make_fx_mat({
		"mode": 5.0, "core": sonic_core, "primary": pri_c, "secondary": sonic_sec, "ink": ink_c,
		"intensity": 1.14, "base_alpha": 0.30, "fade_ends": 1.0, "scroll_speed": 14.0,
		"uv_tile": Vector2(2.4, 1.4), "tex": TEX_WIND_BLADES, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_open_taper_cone_mesh(0.56, -0.62, 0.04, 0.30, 16), cone_mat)

	spin_speed = 16.0
	_spin_axis = "z"


func _build_tornado_mini(core_c: Color, pri_c: Color, sec_c: Color, ink_c: Color, st_low: String) -> void:
	_keep_upright = true
	_base_pitch_rad = deg_to_rad(7.0)
	_target_visual_scale = clampf(hit_radius / 1.28, 0.82, 1.45)
	if st_low.find("drake") >= 0:
		_target_visual_scale *= 1.18

	# 1) Sculpted 3-tier twisted conical cyclone funnel
	var funnel_mat := _make_fx_mat({
		"mode": 5.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.72, "fade_ends": 0.90, "scroll_speed": 9.0,
		"scroll_dir": Vector2(0.35, -1.0), "uv_tile": Vector2(2.4, 1.8),
		"tex": TEX_WIND_BLADES, "tex_is_alpha": 0.0, "render_priority": 1,
	})
	_mesh_inst = _add_mi(_spin_pivot, _get_tornado_funnel_mesh(), funnel_mat)

	# 2) 3 helical outer wind-blade ribbons wrapping the cyclone
	var ribbon_mat := _make_fx_mat({
		"mode": 3.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.84, "scroll_speed": 12.0,
		"tex": TEX_SLASH_RIBBON, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot, _get_tornado_helix_mesh(), ribbon_mat)

	# 3) Base & Crown swirling gale discs
	var base_swirl_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.18, "base_alpha": 0.68, "spin_speed": 18.0,
		"tex": TEX_CC0_TWIRL_A, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot_b, _get_unit_plane(), base_swirl_mat, Vector3(0.0, -0.44, 0.0), Vector3.ZERO, Vector3(1.05, 1.0, 1.05))

	var top_swirl_mat := _make_fx_mat({
		"mode": 6.0, "core": core_c, "primary": pri_c, "secondary": sec_c, "ink": ink_c,
		"intensity": 1.20, "base_alpha": 0.70, "spin_speed": -22.0,
		"tex": TEX_CC0_TWIRL_B, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_spin_pivot_b, _get_unit_plane(), top_swirl_mat, Vector3(0.0, 0.88, 0.0), Vector3.ZERO, Vector3(1.42, 1.0, 1.42))

	spin_speed = 24.0
	_spin_axis = "y"
	_spin_speed_b = -14.0
	_spin_axis_b = "y"


func _build_bat_thrown(_core_c: Color, _pri_c: Color, _sec_c: Color, _ink_c: Color) -> void:
	_target_visual_scale = 1.0
	var wood_mat := _make_toon_solid_mat(Color(0.62, 0.36, 0.16), Color(0.95, 0.74, 0.42), 0.34, 0.32, 0.014)
	var tape_mat := _make_toon_solid_mat(Color(0.14, 0.12, 0.16), Color(0.38, 0.34, 0.44), 0.24, 0.18, 0.012)
	var brass_mat := _make_toon_solid_mat(Color(0.86, 0.68, 0.24), Color(1.0, 0.92, 0.56), 0.44, 0.45, 0.010)

	# 1) Sculpted lathe wooden slugger bat + leather grip + brass collar
	_mesh_inst = _add_mi(_spin_pivot, _get_bat_mesh(), wood_mat, Vector3.ZERO, Vector3(0.0, 0.0, 18.0))
	_add_mi(_spin_pivot, _get_cached_cyl(0.036, 0.035, 0.34, 12), tape_mat, Vector3(0.0, -0.34, 0.0).rotated(Vector3.FORWARD, deg_to_rad(18.0)), Vector3(0.0, 0.0, 18.0))
	_add_mi(_spin_pivot, _get_cached_cyl(0.046, 0.042, 0.04, 12), brass_mat, Vector3(0.0, -0.15, 0.0).rotated(Vector3.FORWARD, deg_to_rad(18.0)), Vector3(0.0, 0.0, 18.0))

	# 2) Centered symmetrical tumble motion-blur twirl ring hugging the bat spin plane
	var whoosh_mat := _make_fx_mat({
		"mode": 6.0, "core": Color(1.0, 0.94, 0.74), "primary": Color(0.96, 0.64, 0.22), "secondary": Color(0.46, 0.22, 0.06),
		"ink": Color(0.10, 0.04, 0.02), "intensity": 1.18, "base_alpha": 0.68, "spin_speed": 18.0,
		"tex": TEX_CC0_TWIRL_A, "tex_is_alpha": 1.0, "render_priority": 1,
	})
	_add_mi(_visual_root, _get_unit_plane(), whoosh_mat, Vector3.ZERO, Vector3(0.0, 0.0, 72.0), Vector3(1.28, 1.0, 1.28))

	spin_speed = 18.0
	_spin_axis = "x"


func _build_bomb_thrown(_core_c: Color, _pri_c: Color, _sec_c: Color, _ink_c: Color) -> void:
	_keep_upright = true
	_base_pitch_rad = deg_to_rad(12.0)
	_target_visual_scale = 1.0
	var iron_mat := _make_toon_solid_mat(Color(0.12, 0.13, 0.17), Color(0.48, 0.54, 0.68), 0.42, 0.46, 0.015)
	var danger_mat := _make_toon_solid_mat(Color(0.84, 0.16, 0.14), Color(1.0, 0.56, 0.34), 0.38, 0.28, 0.010)
	var brass_mat := _make_toon_solid_mat(Color(0.84, 0.64, 0.24), Color(1.0, 0.88, 0.52), 0.40, 0.42, 0.010)
	var rope_mat := _make_toon_solid_mat(Color(0.68, 0.54, 0.34), Color(0.90, 0.78, 0.55), 0.25, 0.12, 0.008)

	# 1) Glossy iron bomb sphere + danger band + brass fuse nozzle + braided fuse cord
	_mesh_inst = _add_mi(_spin_pivot, _get_cached_sphere(0.34, 18, 12), iron_mat)
	_add_mi(_spin_pivot, _get_cached_torus(0.305, 0.348, 22, 8), danger_mat)
	_add_mi(_spin_pivot, _get_cached_cyl(0.075, 0.095, 0.09, 12), brass_mat, Vector3(0.0, 0.33, 0.0))
	_add_mi(_spin_pivot, _get_bomb_fuse_mesh(), rope_mat)

	# 2) Animated sizzling fuse spark starburst at fuse tip
	_fuse_spark_node = Node3D.new()
	_fuse_spark_node.name = "FuseSpark"
	_fuse_spark_node.position = Vector3(0.14, 0.50, -0.12)
	_spin_pivot.add_child(_fuse_spark_node)

	var spark_mat := _make_fx_mat({
		"mode": 6.0, "core": Color(1.0, 0.98, 0.80), "primary": Color(1.0, 0.56, 0.14), "secondary": Color(0.92, 0.18, 0.06),
		"ink": Color(0.14, 0.04, 0.02), "intensity": 1.36, "base_alpha": 0.94, "billboard": 1.0, "spin_speed": 18.0,
		"tex": TEX_CC0_SPARK_RAD, "tex_is_alpha": 1.0, "render_priority": 2,
	})
	_add_mi(_fuse_spark_node, _get_unit_quad(), spark_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.46, 0.46, 0.46))

	var flare_mat := _make_fx_mat({
		"mode": 6.0, "core": Color(1.0, 0.95, 0.68), "primary": Color(1.0, 0.48, 0.10), "secondary": Color(0.86, 0.16, 0.04),
		"ink": Color(0.12, 0.03, 0.02), "intensity": 1.32, "base_alpha": 0.86, "billboard": 1.0, "spin_speed": -12.0,
		"tex": TEX_CC0_FLARE, "tex_is_alpha": 1.0, "render_priority": 3,
	})
	_add_mi(_fuse_spark_node, _get_unit_quad(), flare_mat, Vector3.ZERO, Vector3.ZERO, Vector3(0.62, 0.62, 0.62))

	spin_speed = 6.5
	_spin_axis = "y"


func _sync_orientation() -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length_squared() > 0.001:
		rotation.y = atan2(flat.x, flat.z)
	if is_instance_valid(_visual_root):
		if _keep_upright:
			_visual_root.rotation.x = _base_pitch_rad
		else:
			var flat_len := Vector2(velocity.x, velocity.z).length()
			if flat_len > 0.001 or absf(velocity.y) > 0.001:
				_visual_root.rotation.x = -atan2(velocity.y, maxf(flat_len, 0.001))


func _get_fx_parent() -> Node:
	if is_instance_valid(owner_fighter):
		var vp: Variant = owner_fighter.get("vfx_parent")
		if vp is Node and is_instance_valid(vp):
			return vp as Node
	var p := get_parent()
	if p != null and p.name == "Projectiles":
		return null
	return p


func _emit_flight_trail(delta: float) -> void:
	if not VfxQualityFlags.is_enabled("ENABLE_PROJECTILE_SPARKLE_TRAIL", VfxQualityFlags.ENABLE_PROJECTILE_SPARKLE_TRAIL):
		return
	_trail_timer += delta
	var interval := 0.085
	if _trail_timer < interval:
		return
	_trail_timer = 0.0
	if DisplayServer.get_name() == "headless":
		return
	var fx_parent := _get_fx_parent()
	if fx_parent == null or not is_instance_valid(fx_parent):
		return
	if fx_parent.get_child_count() >= 36:
		return
	var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
	var back_dir := -velocity.normalized() if velocity.length_squared() > 0.01 else Vector3.BACK
	if kind == ProjKind.BAT_THROWN:
		return
	if kind == ProjKind.BOMB_THROWN:
		VfxHelper.spawn_hit_sparks(fx_parent, global_position + Vector3(0.0, 0.36, 0.0), Color(1.0, 0.62, 0.16), 3, 0.48, 0.12, Vector3.UP)
		return
	var s := _normalize_vfx_style(vfx_style)
	if s != "":
		match s:
			"ace_fire_fist", "raven_crow_fire", "raven_magatama":
				VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.36, fx_color, 4, 0.78, 0.16, back_dir)
			"akainu_magma_fist":
				VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.38, Color(1.0, 0.28, 0.06), 4, 0.82, 0.18, back_dir)
			"elastic_rubber_fist":
				VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.32, Color(0.98, 0.94, 0.92), 3, 0.56, 0.12, back_dir)
			"raven_obsidian":
				VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.35, Color(0.88, 0.14, 0.30), 4, 0.74, 0.16, back_dir)
			"aokiji_ice_partisan":
				VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.35, Color(0.55, 0.94, 1.0), 3, 0.68, 0.15, back_dir)
			"yasuo_tornado", "ronin_triple_slash", "drake_gust", "spiral_shuriken":
				if flat_vel.length_squared() > 0.01:
					VfxHelper.spawn_dust(fx_parent, Vector3(global_position.x, maxf(0.05, global_position.y - 0.55), global_position.z), 1)
				VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.28, fx_color, 3, 0.60, 0.14, back_dir)
			_:
				VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.28, fx_color, 3, 0.64, 0.14, back_dir)
		return
	match kind:
		ProjKind.FIRE_BALL:
			var f_col := Color(0.88, 0.14, 0.30) if vfx_style == "amaterasu" else fx_color
			VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.35, f_col, 3, 0.72, 0.15, back_dir)
		ProjKind.ICE_SPEAR:
			VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.35, Color(0.45, 0.92, 1.0), 3, 0.65, 0.15, back_dir)
		ProjKind.SHURIKEN, ProjKind.CYBER_WAVE, ProjKind.LIGHT_BOLT, ProjKind.SONIC_WAVE:
			VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.25, fx_color, 3, 0.58, 0.13, back_dir)
		ProjKind.ESPER_WAVE:
			VfxHelper.spawn_hit_sparks(fx_parent, global_position + back_dir * 0.25, fx_color, 3, 0.62, 0.14, back_dir)
		ProjKind.TORNADO_MINI:
			if flat_vel.length_squared() > 0.01:
				VfxHelper.spawn_dust(fx_parent, Vector3(global_position.x, maxf(0.05, global_position.y - 0.55), global_position.z), 1)
		ProjKind.BOMB_THROWN:
			VfxHelper.spawn_hit_sparks(fx_parent, global_position + Vector3(0.0, 0.36, 0.0), Color(1.0, 0.62, 0.16), 3, 0.48, 0.12, Vector3.UP)


func _spawn_direct_impact_vfx(hit_pos: Vector3, is_wall: bool = false) -> void:
	var fx_parent := _get_fx_parent()
	if fx_parent == null:
		fx_parent = get_parent()
	if fx_parent == null or not is_instance_valid(fx_parent):
		return
	var hit_dir := velocity.normalized() if velocity.length_squared() > 0.01 else Vector3.FORWARD
	var burst_scale := 1.8 if is_wall else 2.2
	var start_r := 0.20 if is_wall else 0.28
	VfxHelper.spawn_burst(fx_parent, hit_pos, fx_color, start_r, burst_scale, 0.20)
	if is_wall:
		return
	var elem_id := "martial_impact"
	var s := _normalize_vfx_style(vfx_style)
	if kind != ProjKind.BAT_THROWN and kind != ProjKind.BOMB_THROWN and s != "":
		match s:
			"ace_fire_fist", "akainu_magma_fist", "drake_flame_breath", "raven_crow_fire", "raven_magatama":
				elem_id = "flame"
			"aokiji_ice_partisan", "lux_starlight", "kizaru_yasakani", "law_room_slash":
				elem_id = "ice_prism"
			"ronin_triple_slash", "yasuo_tornado", "drake_gust", "spiral_shuriken":
				elem_id = "wind_blade"
			"cyber_plasma_slash", "raven_obsidian", "zed_shuriken":
				elem_id = "shadow_cyber"
			"elastic_rubber_fist":
				elem_id = "martial_impact"
			_:
				elem_id = "lightning_haki"
	else:
		match kind:
			ProjKind.FIRE_BALL:
				elem_id = "shadow_cyber" if vfx_style == "amaterasu" else "flame"
			ProjKind.ICE_SPEAR:
				elem_id = "ice_prism"
			ProjKind.TORNADO_MINI:
				elem_id = "wind_blade"
			ProjKind.LIGHT_BOLT:
				elem_id = "lightning_haki"
			ProjKind.CYBER_WAVE, ProjKind.SHURIKEN:
				elem_id = "wind_blade" if (fx_color.g > 0.68 and fx_color.r < 0.45) else "shadow_cyber"
			ProjKind.SONIC_WAVE:
				elem_id = "lightning_haki"
			ProjKind.ESPER_WAVE:
				elem_id = "shadow_cyber" if vfx_style == "amaterasu" else ("ice_prism" if vfx_style == "lux_singularity" else "lightning_haki")
	VfxHelper.spawn_elemental_hit_burst(fx_parent, hit_pos, hit_dir, elem_id, fx_color, is_strong_mp or breaks_guard, breaks_guard)


# ==============================================================================
# SIMULATION, HOMING, COLLISION & EXPLOSION
# ==============================================================================

func _segment_point_distance(a: Vector3, b: Vector3, p: Vector3) -> float:
	var ab := b - a
	var ab_len_sq := ab.length_squared()
	if ab_len_sq <= 0.00001:
		return a.distance_to(p)
	var t := clampf((p - a).dot(ab) / ab_len_sq, 0.0, 1.0)
	return (a + ab * t).distance_to(p)


func _physics_process(delta: float) -> void:
	if _done or not is_inside_tree():
		return
	if not is_finite(delta) or delta <= 0.0:
		return
	_elapsed += delta
	lifetime -= delta
	if lifetime <= 0.0:
		if explode_radius > 0.0:
			_trigger_explosion(global_position)
		else:
			_done = true
			queue_free()
		return

	if is_instance_valid(_visual_root):
		var pop_t := clampf(_elapsed / 0.065, 0.0, 1.0)
		var cur_s := lerpf(0.62, 1.0, 1.0 - pow(1.0 - pop_t, 2.0)) * _target_visual_scale
		_visual_root.scale = Vector3.ONE * cur_s

	if spin_speed != 0.0 and is_instance_valid(_spin_pivot):
		if _spin_axis == "y":
			_spin_pivot.rotate_y(spin_speed * delta)
		elif _spin_axis == "z":
			_spin_pivot.rotate_z(spin_speed * delta)
		else:
			_spin_pivot.rotate_x(spin_speed * delta)

	if _spin_speed_b != 0.0 and is_instance_valid(_spin_pivot_b):
		if _spin_axis_b == "y":
			_spin_pivot_b.rotate_y(_spin_speed_b * delta)
		elif _spin_axis_b == "z":
			_spin_pivot_b.rotate_z(_spin_speed_b * delta)
		else:
			_spin_pivot_b.rotate_x(_spin_speed_b * delta)

	if is_instance_valid(_fuse_spark_node):
		var pulse := 0.90 + 0.28 * sin(_elapsed * 44.0)
		_fuse_spark_node.scale = Vector3.ONE * pulse

	if not velocity.is_finite() or not global_position.is_finite():
		_done = true
		queue_free()
		return

	var prev_pos := global_position
	# Only home toward an explicitly Z-locked target (never auto-seek nearest enemy!)
	if homing_strength > 0.0 and is_instance_valid(locked_target) and not locked_target.get("is_dead_or_respawning"):
		var delta_vec := (locked_target.global_position + Vector3(0.0, 0.9, 0.0)) - global_position
		if delta_vec.length_squared() > 0.0025:
			var desired_dir := delta_vec.normalized()
			var spd := velocity.length()
			if spd > 0.1:
				velocity = velocity.normalized().lerp(desired_dir, clampf(homing_strength * delta, 0.0, 1.0)).normalized() * spd
	velocity.y -= gravity * delta
	var next_pos := prev_pos + velocity * delta
	if not next_pos.is_finite():
		_done = true
		queue_free()
		return

	# Check world environment collision (floor, platforms, railings)
	var world_ref := get_world_3d()
	var space_state := world_ref.direct_space_state if world_ref != null else null
	if space_state != null and prev_pos.distance_squared_to(next_pos) > 0.00001:
		var query := PhysicsRayQueryParameters3D.create(prev_pos, next_pos)
		query.collision_mask = 1
		if is_instance_valid(owner_fighter):
			query.exclude = [owner_fighter.get_rid()]
		var result := space_state.intersect_ray(query)
		if not result.is_empty():
			var hit_col = result.get("collider")
			if hit_col is StaticBody3D:
				if explode_radius > 0.0:
					_trigger_explosion(result.get("position", next_pos))
				else:
					_done = true
					_spawn_direct_impact_vfx(result.get("position", next_pos), true)
					queue_free()
				return

	global_position = next_pos
	_sync_orientation()
	_emit_flight_trail(delta)

	if global_position.y < -12.0:
		_done = true
		queue_free()
		return

	# Check direct fighter impact (swept segment prev_pos -> next_pos prevents high-speed tunneling)
	var tree := get_tree()
	if tree == null:
		return
	var fighter_nodes := tree.get_nodes_in_group("fighters").duplicate()
	for node in fighter_nodes:
		if node == owner_fighter or not is_instance_valid(node):
			continue
		if is_instance_valid(owner_fighter) and owner_fighter.has_method("is_allied_with") and owner_fighter.is_allied_with(node):
			continue
		if not node.has_method("receive_hit") or node.get("is_dead_or_respawning"):
			continue
		var target_center: Vector3 = node.global_position + Vector3(0.0, 0.9, 0.0)
		var dist := _segment_point_distance(prev_pos, next_pos, target_center)
		if dist <= hit_radius:
			if explode_radius > 0.0:
				_trigger_explosion(global_position)
			else:
				_done = true
				var target_node := node as Node3D
				var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
				var dir: Vector3 = flat_vel.normalized() if flat_vel.length_squared() > 0.001 else ((target_node.global_position - prev_pos) if target_node != null else Vector3.FORWARD)
				dir.y = 0.0
				dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3.FORWARD
				var landed: bool = node.receive_hit(owner_fighter, damage, dir, kb_horiz, kb_vert, hitstun, fx_color, breaks_guard, causes_knockdown, opens_chase, false, 8.0, true, hit_reaction_kind)
				if landed and is_instance_valid(owner_fighter):
					var was_blocked := (node is FighterBase and (node as FighterBase).state == FighterBase.State.GUARD)
					if sonic_mark_duration > 0.0 and not was_blocked and owner_fighter.has_method("apply_sonic_mark"):
						owner_fighter.apply_sonic_mark(node, sonic_mark_duration)
					if owner_fighter.has_method("on_attack_landed"):
						owner_fighter.on_attack_landed(is_strong_mp, node, opens_chase, gains_mp, true, was_blocked)
				_spawn_direct_impact_vfx(global_position, false)
				queue_free()
			return


func _trigger_explosion(center: Vector3) -> void:
	if _done:
		return
	_done = true
	var fx_parent := _get_fx_parent()
	if fx_parent == null:
		fx_parent = get_parent()
	var ground_p := Vector3(center.x, maxf(0.0, center.y - 0.90), center.z)
	if is_instance_valid(owner_fighter) and absf(center.y - owner_fighter.global_position.y) <= 1.8:
		ground_p.y = owner_fighter.global_position.y
	if fx_parent != null and is_instance_valid(fx_parent):
		var s_exp := _normalize_vfx_style(vfx_style)
		match s_exp:
			"raven_obsidian":
				VfxHelper.spawn_black_flames(fx_parent, ground_p, explode_radius, 1.05)
				VfxHelper.spawn_amaterasu_flames(fx_parent, ground_p, explode_radius * 0.92, 1.0)
				VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.28)
			"lux_starlight":
				VfxHelper.spawn_double_shell_orb(fx_parent, center, explode_radius, Color(1.0, 1.0, 0.92), fx_color, 0.48)
				VfxHelper.spawn_floor_decal(fx_parent, ground_p, explode_radius, "light", 2.4)
				VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.32)
			"drake_gust":
				VfxHelper.spawn_dragon_twister(fx_parent, ground_p, explode_radius * 0.62, 5.2, Color(0.52, 0.30, 1.0), 0.56)
				VfxHelper.spawn_haki_lightning(fx_parent, ground_p + Vector3(0.0, 1.0, 0.0), explode_radius, 8, 0.38)
				VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), Color(0.68, 0.24, 1.0), explode_radius, 0.32)
			"akainu_magma_fist":
				VfxHelper.spawn_flame_pillar(fx_parent, ground_p, 5.4, explode_radius, fx_color, 0.46)
				VfxHelper.spawn_floor_decal(fx_parent, ground_p, explode_radius, "magma", 2.4)
				VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.30)
			"ace_fire_fist", "drake_flame_breath", "raven_crow_fire":
				VfxHelper.spawn_flame_pillar(fx_parent, ground_p, 4.8, explode_radius * 0.92, fx_color, 0.40)
				VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.28)
			"astra_gravity", "gravity_singularity", "spiral_beast":
				VfxHelper.spawn_double_shell_orb(fx_parent, center, explode_radius * 0.95, Color(0.10, 0.04, 0.16), fx_color, 0.44)
				VfxHelper.spawn_shockwave_ring_exact(fx_parent, ground_p + Vector3(0.0, 0.16, 0.0), fx_color, explode_radius, 0.30)
			_:
				VfxHelper.spawn_burst(fx_parent, center, Color(1.0, 0.45, 0.1), 0.55, explode_radius * 1.9, 0.32)
				VfxHelper.spawn_burst(fx_parent, center, Color(1.0, 0.85, 0.25), 0.35, explode_radius * 1.3, 0.22)
	var granted_mp := false
	var tree := get_tree()
	if tree == null:
		queue_free()
		return
	var hit_col := fx_color if vfx_style != "" else Color(1.0, 0.45, 0.1)
	var kd_flag := causes_knockdown if vfx_style != "" else true
	var fighter_nodes := tree.get_nodes_in_group("fighters").duplicate()
	for node in fighter_nodes:
		if not is_instance_valid(node) or not node.has_method("receive_hit"):
			continue
		if node == owner_fighter:
			continue
		if is_instance_valid(owner_fighter) and owner_fighter.has_method("is_allied_with") and owner_fighter.is_allied_with(node):
			continue
		var target := node as Node3D
		if target == null:
			continue
		var target_center: Vector3 = target.global_position + Vector3(0.0, 0.85, 0.0)
		if center.distance_to(target_center) <= explode_radius:
			var dir: Vector3 = target.global_position - center
			dir.y = 0.0
			if dir.length_squared() < 0.01:
				dir = Vector3.FORWARD
			dir = dir.normalized()
			var landed: bool = target.receive_hit(owner_fighter, damage, dir, kb_horiz, kb_vert, hitstun, hit_col, breaks_guard, kd_flag, opens_chase, false, 8.0, true, hit_reaction_kind)
			if landed and is_instance_valid(owner_fighter) and owner_fighter.has_method("on_attack_landed"):
				var was_blocked := (target is FighterBase and (target as FighterBase).state == FighterBase.State.GUARD)
				var allow_mp := gains_mp and not granted_mp
				owner_fighter.on_attack_landed(is_strong_mp, node, opens_chase, allow_mp, true, was_blocked)
				if allow_mp:
					granted_mp = true

	queue_free()
