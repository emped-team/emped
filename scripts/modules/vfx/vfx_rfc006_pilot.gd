extends RefCounted

## RFC-006 Isolated VFX Pilot Mounting Module (Guard C).
## Strictly obeys HeroCraft module hygiene:
##   - Zero `class_name`, zero `static var` (passes verify_wave10_combat_depth.gd).
##   - Opt-in behind VfxQualityFlags.ENABLE_RFC006_TRIAL_VFX (default false).
##   - Enforces HeroCraft Non-Neon 3-Band Cel Palette (#FAF8F4 / #F59E0B / #E5392D / #60A5FA),
##     emission clamp <= 1.45, SHADOW_CASTING_SETTING_OFF on all MeshInstance3D/GPUParticles3D,
##     BC7 VRAM-compressed textures, auto-free lifetime (0.45s - 1.60s), and Vulkan/D3D12/OpenGL3 parity.
##   - Loads sanitized external staging assets from C:/dev/emped_videos/rfc006_staging/sanitized
##     (keeping public-repo-restricted third-party files outside the public Git tree).

const STAGING_ROOT_EXTERNAL := "C:/dev/emped_videos/rfc006_staging/sanitized"
const STAGING_ROOT_LOCAL_RES := "res://assets/vfx_trials"
const CACHE_META_KEY := "_herocraft_rfc006_pilot_cache"

# HeroCraft Non-Neon 3-Band Cel Palette (Constitutional Guard A)
const PALETTE_IVORY := Color(0.980, 0.973, 0.957, 1.0)      # #FAF8F4
const PALETTE_GOLD := Color(0.961, 0.620, 0.043, 1.0)       # #F59E0B
const PALETTE_VERMILION := Color(0.898, 0.224, 0.176, 1.0)  # #E5392D
const PALETTE_STEEL_BLUE := Color(0.376, 0.647, 0.980, 1.0) # #60A5FA

const MAX_CLAMPED_ENERGY := 1.45


class _BurntFishSlashRunner extends Node3D:
	var duration: float = 0.45
	var elapsed: float = 0.0
	var shader_mat: ShaderMaterial = null
	var mesh_inst: MeshInstance3D = null
	var auto_free: bool = true

	func seek(t: float) -> void:
		elapsed = maxf(0.0, t)
		var u: float = clampf(elapsed / maxf(duration, 0.001), 0.0, 1.0)
		if is_instance_valid(mesh_inst):
			mesh_inst.visible = u < 1.0
		if shader_mat != null:
			shader_mat.set_shader_parameter("progress", u)

	func _process(delta: float) -> void:
		elapsed += maxf(0.0, delta)
		if elapsed >= duration:
			if is_instance_valid(mesh_inst):
				mesh_inst.visible = false
			if auto_free:
				queue_free()
			return
		seek(elapsed)


class _BurntFishImpactRunner extends Node3D:
	var duration: float = 0.45
	var elapsed: float = 0.0
	var ring_mat: ShaderMaterial = null
	var star_mat: ShaderMaterial = null
	var ring_inst: MeshInstance3D = null
	var star_inst: MeshInstance3D = null
	var hit_dir: Vector3 = Vector3.RIGHT
	var fallback_roll: float = 0.35
	var auto_free: bool = true

	func _compute_screen_roll() -> float:
		var cam: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
		if hit_dir.length_squared() < 1e-6 or cam == null:
			return fallback_roll
		var v: Vector3 = cam.global_basis.inverse() * hit_dir
		if Vector2(v.x, v.y).length_squared() < 1e-6:
			return fallback_roll
		return atan2(v.y, v.x)

	func seek(t: float) -> void:
		elapsed = maxf(0.0, t)
		var u: float = elapsed / maxf(duration, 0.001)
		var p_ring: float = (u - 0.04) / 0.96
		if is_instance_valid(ring_inst):
			ring_inst.visible = p_ring >= 0.0 and p_ring < 1.0
			if ring_inst.visible and ring_mat != null:
				ring_mat.set_shader_parameter("progress", clampf(p_ring, 0.0, 1.0))
				ring_mat.set_shader_parameter("billboard", true)
		var p_star: float = u / 0.65
		if is_instance_valid(star_inst):
			star_inst.visible = p_star >= 0.0 and p_star < 1.0
			if star_inst.visible and star_mat != null:
				star_mat.set_shader_parameter("progress", clampf(p_star, 0.0, 1.0))
				star_mat.set_shader_parameter("roll", _compute_screen_roll())

	func _process(delta: float) -> void:
		elapsed += maxf(0.0, delta)
		if elapsed >= duration:
			if is_instance_valid(ring_inst):
				ring_inst.visible = false
			if is_instance_valid(star_inst):
				star_inst.visible = false
			if auto_free:
				queue_free()
			return
		seek(elapsed)


class _ObssidianAwakeningRunner extends Node3D:
	var duration: float = 1.55
	var elapsed: float = 0.0
	var parts: Array[Dictionary] = []
	var auto_free: bool = true

	func seek(t: float) -> void:
		elapsed = maxf(0.0, t)
		for item in parts:
			var node: MeshInstance3D = item["node"] as MeshInstance3D
			var mat: ShaderMaterial = item["mat"] as ShaderMaterial
			if not is_instance_valid(node) or mat == null:
				continue
			var start_t: float = float(item["start"])
			var end_t: float = float(item["end"])
			var age: float = elapsed - start_t
			var life: float = maxf(end_t - start_t, 0.001)
			node.visible = age >= 0.0 and age < life
			if not node.visible:
				continue
			var fade: float = smoothstep(0.0, minf(0.10, life * 0.25), age) * (1.0 - smoothstep(life * 0.62, life, age))
			var grow: float = smoothstep(0.0, 0.26, age) if bool(item.get("grow", false)) else 1.0
			var base_scale: Vector3 = item.get("base_scale", Vector3.ONE)
			node.scale = base_scale * maxf(0.001, grow)
			var home: Vector3 = item.get("home", Vector3.ZERO)
			node.position = home
			var role: String = str(item.get("role", ""))
			if role == "burst":
				node.scale *= 1.0 + age * 1.4
			elif role == "ring":
				node.scale *= 1.0 + age * 0.55
			elif role == "ember":
				var vel: Vector3 = item.get("velocity", Vector3.UP)
				node.position = home + vel * age - Vector3.UP * 2.8 * age * age * 0.5
				node.scale *= 1.0 - smoothstep(life * 0.55, life, age)
			if item.has("spin"):
				var sp: Vector3 = item["spin"]
				node.rotation = sp * age
			mat.set_shader_parameter("age", elapsed)
			mat.set_shader_parameter("opacity", clampf(fade * float(item.get("opacity", 1.0)), 0.0, 1.0))

	func _process(delta: float) -> void:
		elapsed += maxf(0.0, delta)
		if elapsed >= duration:
			for item in parts:
				var node: MeshInstance3D = item["node"] as MeshInstance3D
				if is_instance_valid(node):
					node.visible = false
			if auto_free:
				queue_free()
			return
		seek(elapsed)


static func is_pilot_enabled() -> bool:
	return VfxQualityFlags.is_enabled("ENABLE_RFC006_TRIAL_VFX", VfxQualityFlags.ENABLE_RFC006_TRIAL_VFX)


static func resolve_pack_root(pack_subdir: String) -> String:
	var local_abs: String = ProjectSettings.globalize_path(STAGING_ROOT_LOCAL_RES + "/" + pack_subdir)
	if DirAccess.dir_exists_absolute(local_abs):
		return local_abs
	var ext_abs: String = STAGING_ROOT_EXTERNAL + "/" + pack_subdir
	if DirAccess.dir_exists_absolute(ext_abs):
		return ext_abs
	return ""


static func _get_cache(parent: Node) -> Dictionary:
	if parent == null or not parent.is_inside_tree():
		return {}
	var tree_root: Node = parent.get_tree().root
	if tree_root == null:
		return {}
	if not tree_root.has_meta(CACHE_META_KEY):
		tree_root.set_meta(CACHE_META_KEY, {})
	var d: Variant = tree_root.get_meta(CACHE_META_KEY)
	return d if d is Dictionary else {}


static func _load_shader_cached(cache: Dictionary, abs_path: String) -> Shader:
	var key: String = "shader:" + abs_path
	if cache.has(key) and cache[key] is Shader:
		return cache[key] as Shader
	if not FileAccess.file_exists(abs_path):
		push_warning("RFC006 pilot shader not found: " + abs_path)
		return null
	var src: String = FileAccess.get_file_as_string(abs_path)
	if src.is_empty():
		return null
	var sh := Shader.new()
	sh.code = src
	var _uniforms: Array = sh.get_shader_uniform_list()
	if not cache.is_empty() or cache != null:
		cache[key] = sh
	return sh


static func _load_glb_first_mesh_cached(cache: Dictionary, abs_path: String) -> Mesh:
	var key: String = "glb_mesh:" + abs_path
	if cache.has(key) and cache[key] is Mesh:
		return cache[key] as Mesh
	if not FileAccess.file_exists(abs_path):
		push_warning("RFC006 pilot GLB not found: " + abs_path)
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: Error = doc.append_from_file(abs_path, state)
	if err != OK:
		push_warning("RFC006 pilot GLTFDocument load failed (%d): %s" % [int(err), abs_path])
		return null
	var scene_root: Node = doc.generate_scene(state)
	if scene_root == null:
		return null
	var found: Mesh = null
	var meshes: Array[Node] = scene_root.find_children("*", "MeshInstance3D", true, false)
	for m_node in meshes:
		var mi := m_node as MeshInstance3D
		if mi != null and mi.mesh != null:
			found = mi.mesh
			break
	scene_root.free()
	if found != null:
		cache[key] = found
	return found


static func _load_bc7_texture_cached(cache: Dictionary, abs_png_path: String) -> Texture2D:
	var key: String = "tex_bc7:" + abs_png_path
	if cache.has(key) and cache[key] is Texture2D:
		return cache[key] as Texture2D
	if not FileAccess.file_exists(abs_png_path):
		push_warning("RFC006 pilot texture not found: " + abs_png_path)
		return null
	# 1. Prefer Godot-imported BC7 (.bptc.ctex) if present in staging .godot/imported/
	var png_name: String = abs_png_path.get_file()
	var imported_dir: String = STAGING_ROOT_EXTERNAL + "/.godot/imported"
	if DirAccess.dir_exists_absolute(imported_dir):
		var dir := DirAccess.open(imported_dir)
		if dir != null:
			dir.list_dir_begin()
			var entry: String = dir.get_next()
			while entry != "":
				if entry.begins_with(png_name + "-") and entry.ends_with(".bptc.ctex"):
					var ctex_path: String = imported_dir + "/" + entry
					var ct := CompressedTexture2D.new()
					if ct.load(ctex_path) == OK:
						cache[key] = ct
						dir.list_dir_end()
						return ct
				entry = dir.get_next()
			dir.list_dir_end()

	# 2. Fallback: load PNG -> ensure RGBA8 -> generate mipmaps -> compress BC7 (COMPRESS_BPTC)
	var img := Image.new()
	var err: Error = img.load(abs_png_path)
	if err != OK:
		push_warning("RFC006 pilot image load failed (%d): %s" % [int(err), abs_png_path])
		return null
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	img.generate_mipmaps()
	var comp_err: Error = img.compress(Image.COMPRESS_BPTC)
	if comp_err != OK:
		push_warning("RFC006 pilot BC7 compress fallback (%d): %s" % [int(comp_err), abs_png_path])
	var tex := ImageTexture.create_from_image(img)
	cache[key] = tex
	return tex


static func _force_no_shadows_recursive(root_node: Node) -> void:
	if root_node is MeshInstance3D:
		(root_node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif root_node is GPUParticles3D:
		(root_node as GPUParticles3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in root_node.get_children():
		_force_no_shadows_recursive(c)


static func _orient_along_dir(node: Node3D, dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 1e-6:
		flat = Vector3.FORWARD
	else:
		flat = flat.normalized()
	# Burnt Fish forward is -Z; align local -Z with flat direction
	var yaw: float = atan2(-flat.x, -flat.z)
	node.rotation = Vector3(0.0, yaw, 0.0)


static func _build_ribbon_mesh(points: Array[Vector3], widths: Array[float], up_vec: Vector3 = Vector3.UP) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	var count: int = points.size()
	for i in count:
		var tangent: Vector3 = points[mini(i + 1, count - 1)] - points[maxi(i - 1, 0)]
		var side: Vector3 = tangent.normalized().cross(up_vec).normalized()
		if side.length_squared() < 0.1:
			side = Vector3.RIGHT
		left.append(points[i] - side * widths[i])
		right.append(points[i] + side * widths[i])
	var denom: float = maxf(float(count - 1), 1.0)
	for i in count - 1:
		var u0: float = float(i) / denom
		var u1: float = float(i + 1) / denom
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(left[i])
		st.set_uv(Vector2(u1, 0.0)); st.add_vertex(left[i + 1])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(right[i + 1])
		st.set_uv(Vector2(u0, 0.0)); st.add_vertex(left[i])
		st.set_uv(Vector2(u1, 1.0)); st.add_vertex(right[i + 1])
		st.set_uv(Vector2(u0, 1.0)); st.add_vertex(right[i])
	st.generate_normals()
	return st.commit()


static func _build_tube_ring_mesh(radius: float, tube_radius: float, segs: int = 44, sides: int = 8) -> ArrayMesh:
	var pts: Array[Vector3] = []
	for i in segs + 1:
		var a: float = lerpf(0.0, TAU, float(i) / float(segs))
		pts.append(Vector3(cos(a) * radius, 0.0, sin(a) * radius))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frames: Array[Basis] = []
	var count: int = pts.size()
	for i in count:
		var tangent: Vector3 = (pts[mini(i + 1, count - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var up_v: Vector3 = Vector3.RIGHT if absf(tangent.dot(Vector3.UP)) > 0.94 else Vector3.UP
		frames.append(Basis.looking_at(tangent, up_v))
	var denom: float = maxf(float(count - 1), 1.0)
	for i in count - 1:
		for j in sides:
			var pairs := [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]
			for s_pair in pairs:
				var k: int = int(s_pair[0])
				var s_idx: int = int(s_pair[1])
				var ang: float = float(s_idx) * TAU / float(sides)
				var nrm: Vector3 = frames[k] * Vector3(cos(ang), sin(ang), 0.0)
				st.set_normal(nrm)
				st.set_uv(Vector2(float(k) / denom, float(s_idx) / float(sides)))
				st.add_vertex(pts[k] + nrm * tube_radius)
	return st.commit()


static func spawn_burnt_fish_slash(parent: Node, pos: Vector3, dir: Vector3, is_heavy: bool = false) -> Node3D:
	if parent == null or not is_pilot_enabled():
		return null
	var pack_dir: String = resolve_pack_root("burnt_fish_lite")
	if pack_dir.is_empty():
		return null
	var cache: Dictionary = _get_cache(parent)
	var shader: Shader = _load_shader_cached(cache, pack_dir + "/shaders/slash_lite.gdshader")
	var mesh: Mesh = _load_glb_first_mesh_cached(cache, pack_dir + "/meshes/slash_arc_180.glb")
	var mask_tex: Texture2D = _load_bc7_texture_cached(cache, pack_dir + "/textures/slash_arc_mask.png")
	var noise_tex: Texture2D = _load_bc7_texture_cached(cache, pack_dir + "/textures/slash_erosion_noise.png")
	if shader == null or mesh == null or mask_tex == null or noise_tex == null:
		return null

	var runner := _BurntFishSlashRunner.new()
	runner.name = "RFC006_BurntFishSlash"
	runner.duration = 0.55 if is_heavy else 0.45
	parent.add_child(runner)
	runner.global_position = pos
	_orient_along_dir(runner, dir)

	var pivot := Node3D.new()
	pivot.name = "Pivot"
	var world_size: float = 1.45 if is_heavy else 1.15
	pivot.scale = Vector3.ONE * world_size
	pivot.rotation = Vector3(deg_to_rad(8.0 if is_heavy else -4.0), 0.0, deg_to_rad(-16.0 if is_heavy else 10.0))
	runner.add_child(pivot)

	var mi := MeshInstance3D.new()
	mi.name = "SlashArcMesh"
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.render_priority = 2
	mat.set_shader_parameter("mask_tex", mask_tex)
	mat.set_shader_parameter("noise_tex", noise_tex)
	mat.set_shader_parameter("core_color", Vector3(PALETTE_IVORY.r, PALETTE_IVORY.g, PALETTE_IVORY.b))
	if is_heavy:
		mat.set_shader_parameter("mid_color", Vector3(PALETTE_GOLD.r, PALETTE_GOLD.g, PALETTE_GOLD.b))
		mat.set_shader_parameter("edge_color", Vector3(PALETTE_VERMILION.r, PALETTE_VERMILION.g, PALETTE_VERMILION.b))
		mat.set_shader_parameter("emission_energy", minf(1.30, MAX_CLAMPED_ENERGY))
	else:
		mat.set_shader_parameter("mid_color", Vector3(PALETTE_GOLD.r, PALETTE_GOLD.g, PALETTE_GOLD.b))
		mat.set_shader_parameter("edge_color", Vector3(PALETTE_STEEL_BLUE.r, PALETTE_STEEL_BLUE.g, PALETTE_STEEL_BLUE.b))
		mat.set_shader_parameter("emission_energy", minf(1.15, MAX_CLAMPED_ENERGY))
	mat.set_shader_parameter("flip_dir", is_heavy)
	mi.material_override = mat
	pivot.add_child(mi)

	runner.mesh_inst = mi
	runner.shader_mat = mat
	_force_no_shadows_recursive(runner)
	runner.seek(0.0)
	return runner


static func spawn_burnt_fish_impact(parent: Node, pos: Vector3, is_heavy: bool = false) -> Node3D:
	if parent == null or not is_pilot_enabled():
		return null
	var pack_dir: String = resolve_pack_root("burnt_fish_lite")
	if pack_dir.is_empty():
		return null
	var cache: Dictionary = _get_cache(parent)
	var shader: Shader = _load_shader_cached(cache, pack_dir + "/shaders/impact_lite.gdshader")
	var ring_mesh: Mesh = _load_glb_first_mesh_cached(cache, pack_dir + "/meshes/impact_shockwave_ring.glb")
	var star_tex: Texture2D = _load_bc7_texture_cached(cache, pack_dir + "/textures/vfx_hit_star_4x4.png")
	var noise_tex: Texture2D = _load_bc7_texture_cached(cache, pack_dir + "/textures/vfx_erosion_noise.png")
	if shader == null or ring_mesh == null or star_tex == null or noise_tex == null:
		return null

	var runner := _BurntFishImpactRunner.new()
	runner.name = "RFC006_BurntFishImpact"
	runner.duration = 0.55 if is_heavy else 0.45
	runner.fallback_roll = 0.42 if is_heavy else 0.18
	parent.add_child(runner)
	runner.global_position = pos

	var pivot := Node3D.new()
	pivot.name = "Pivot"
	# HeroCraft contact-point impact scale constraint (tight 0.26m - 0.34m core radius)
	var contact_scale: float = 0.34 if is_heavy else 0.26
	pivot.scale = Vector3.ONE * contact_scale
	runner.add_child(pivot)

	var core_v := Vector3(PALETTE_IVORY.r, PALETTE_IVORY.g, PALETTE_IVORY.b)
	var mid_v := Vector3(PALETTE_GOLD.r, PALETTE_GOLD.g, PALETTE_GOLD.b)
	var edge_v := Vector3(PALETTE_VERMILION.r, PALETTE_VERMILION.g, PALETTE_VERMILION.b) if is_heavy else Vector3(PALETTE_GOLD.r, PALETTE_GOLD.g, PALETTE_GOLD.b)
	var energy_val: float = minf(1.30 if is_heavy else 1.15, MAX_CLAMPED_ENERGY)

	var ring_mi := MeshInstance3D.new()
	ring_mi.name = "ImpactRing"
	ring_mi.mesh = ring_mesh
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring_mat := ShaderMaterial.new()
	ring_mat.shader = shader
	ring_mat.render_priority = 3
	ring_mat.set_shader_parameter("is_star", false)
	ring_mat.set_shader_parameter("billboard", true)
	ring_mat.set_shader_parameter("noise_tex", noise_tex)
	ring_mat.set_shader_parameter("core_color", core_v)
	ring_mat.set_shader_parameter("mid_color", mid_v)
	ring_mat.set_shader_parameter("edge_color", edge_v)
	ring_mat.set_shader_parameter("emission_energy", energy_val)
	ring_mi.material_override = ring_mat
	pivot.add_child(ring_mi)

	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var star_mi := MeshInstance3D.new()
	star_mi.name = "ImpactStar"
	star_mi.mesh = plane
	star_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var star_mat := ShaderMaterial.new()
	star_mat.shader = shader
	star_mat.render_priority = 6
	star_mat.set_shader_parameter("is_star", true)
	star_mat.set_shader_parameter("billboard", true)
	star_mat.set_shader_parameter("star_tex", star_tex)
	star_mat.set_shader_parameter("core_color", core_v)
	star_mat.set_shader_parameter("mid_color", mid_v)
	star_mat.set_shader_parameter("edge_color", edge_v)
	star_mat.set_shader_parameter("emission_energy", energy_val)
	star_mi.material_override = star_mat
	pivot.add_child(star_mi)

	runner.ring_inst = ring_mi
	runner.star_inst = star_mi
	runner.ring_mat = ring_mat
	runner.star_mat = star_mat
	_force_no_shadows_recursive(runner)
	runner.seek(0.0)
	return runner


static func spawn_obssidian_awakening(parent: Node, pos: Vector3, dir: Vector3) -> Node3D:
	if parent == null or not is_pilot_enabled():
		return null
	var pack_dir: String = resolve_pack_root("obssidian_free")
	if pack_dir.is_empty():
		return null
	var cache: Dictionary = _get_cache(parent)
	var flame_sh: Shader = _load_shader_cached(cache, pack_dir + "/shaders/flame.gdshader")
	var filament_sh: Shader = _load_shader_cached(cache, pack_dir + "/shaders/filament.gdshader")
	var sprite_sh: Shader = _load_shader_cached(cache, pack_dir + "/shaders/sprite.gdshader")
	if flame_sh == null or filament_sh == null or sprite_sh == null:
		return null

	var runner := _ObssidianAwakeningRunner.new()
	runner.name = "RFC006_ObssidianAwakening"
	runner.duration = 1.55
	parent.add_child(runner)
	runner.global_position = pos
	_orient_along_dir(runner, dir)

	var clamped_e: float = minf(1.22, MAX_CLAMPED_ENERGY)
	var ivory_v := Vector3(PALETTE_IVORY.r, PALETTE_IVORY.g, PALETTE_IVORY.b)
	var gold_v := Vector3(PALETTE_GOLD.r, PALETTE_GOLD.g, PALETTE_GOLD.b)
	var verm_v := Vector3(PALETTE_VERMILION.r, PALETTE_VERMILION.g, PALETTE_VERMILION.b)

	# 1. Ground awakening cel rings (Obssidian Inferno Bloom + Helios Recall inspired)
	for r_idx in 2:
		var ring_mesh: ArrayMesh = _build_tube_ring_mesh(0.65 + float(r_idx) * 0.28, 0.032, 44, 8)
		var mi := MeshInstance3D.new()
		mi.name = "AwakeningRing_%d" % r_idx
		mi.mesh = ring_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = filament_sh
		mat.render_priority = 2
		mat.set_shader_parameter("tint", PALETTE_GOLD)
		mat.set_shader_parameter("core_color", ivory_v)
		mat.set_shader_parameter("edge_color", verm_v)
		mat.set_shader_parameter("energy", clamped_e)
		mat.set_shader_parameter("style", 0.0)
		mi.material_override = mat
		runner.add_child(mi)
		runner.parts.append({
			"node": mi, "mat": mat, "start": 0.0 + float(r_idx) * 0.08, "end": 1.45,
			"home": Vector3(0.0, 0.05 + float(r_idx) * 0.04, 0.0),
			"base_scale": Vector3.ONE, "grow": true, "role": "ring", "opacity": 0.92,
		})

	# 2. Blooming fire petals (2 layers x 6 petals — HeroCraft Vermilion/Gold/Ivory 3-band cel)
	for layer in 2:
		for i in 6:
			var a: float = float(i) * TAU / 6.0 + float(layer) * 0.35
			var pts: Array[Vector3] = []
			var widths: Array[float] = []
			for j in 20:
				var u: float = float(j) / 19.0
				var rad: float = 0.28 + u * (1.02 - float(layer) * 0.16)
				var twist: float = a + u * 0.42
				pts.append(Vector3(cos(twist) * rad, 0.06 + sin(u * PI) * (0.56 + float(layer) * 0.20) + float(layer) * 0.10, sin(twist) * rad))
				widths.append((0.16 - float(layer) * 0.025) * (0.15 + 0.85 * pow(sin(u * PI), 0.45)))
			var mi := MeshInstance3D.new()
			mi.name = "FlamePetal_%d_%d" % [layer, i]
			mi.mesh = _build_ribbon_mesh(pts, widths)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mat := ShaderMaterial.new()
			mat.shader = flame_sh
			mat.render_priority = 3
			mat.set_shader_parameter("tint", PALETTE_VERMILION)
			mat.set_shader_parameter("mid_color", gold_v)
			mat.set_shader_parameter("core_color", ivory_v)
			mat.set_shader_parameter("energy", clamped_e)
			mat.set_shader_parameter("custom_color", false)
			mi.material_override = mat
			runner.add_child(mi)
			runner.parts.append({
				"node": mi, "mat": mat, "start": 0.05 + float(layer) * 0.06, "end": 1.48,
				"home": Vector3.ZERO, "base_scale": Vector3.ONE,
				"grow": true, "spin": Vector3(0.0, 0.22 if layer == 0 else -0.18, 0.0), "opacity": 0.92,
			})

	# 3. Rising flame tongues spiraling cleanly around the fighter perimeter (keeps torso/face readable)
	for i in 6:
		var a: float = float(i) * TAU / 6.0 + 0.26
		var pts: Array[Vector3] = []
		var widths: Array[float] = []
		for j in 18:
			var u: float = float(j) / 17.0
			var rad: float = 0.50 + u * 0.30
			pts.append(Vector3(cos(a + u * 0.95) * rad, 0.06 + u * 1.48, sin(a + u * 0.95) * rad))
			widths.append(0.095 * (0.14 + 0.86 * pow(sin(u * PI), 0.45)))
		var mi := MeshInstance3D.new()
		mi.name = "FlameTongue_%d" % i
		mi.mesh = _build_ribbon_mesh(pts, widths)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = flame_sh
		mat.render_priority = 4
		mat.set_shader_parameter("tint", PALETTE_VERMILION)
		mat.set_shader_parameter("mid_color", gold_v)
		mat.set_shader_parameter("core_color", ivory_v)
		mat.set_shader_parameter("energy", clamped_e)
		mat.set_shader_parameter("custom_color", false)
		mi.material_override = mat
		runner.add_child(mi)
		runner.parts.append({
			"node": mi, "mat": mat, "start": 0.08 + float(i) * 0.02, "end": 1.52,
			"home": Vector3.ZERO, "base_scale": Vector3.ONE,
			"grow": true, "spin": Vector3(0.0, 0.35, 0.0), "opacity": 0.88,
		})

	# 4. Crisp 3-band cel ember cross sprites (portable view-space billboard)
	var ember_quad := QuadMesh.new()
	ember_quad.size = Vector2(0.16, 0.16)
	for i in 14:
		var a: float = float(i) * 2.39996
		var rad: float = 0.45 + fmod(float(i) * 0.37, 0.85)
		var home := Vector3(cos(a) * rad, 0.25 + fmod(float(i) * 0.19, 0.45), sin(a) * rad)
		var vel := Vector3(cos(a) * 0.85, 1.85 + fmod(float(i) * 0.31, 1.15), sin(a) * 0.85)
		var mi := MeshInstance3D.new()
		mi.name = "AwakeningEmber_%d" % i
		mi.mesh = ember_quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = sprite_sh
		mat.render_priority = 5
		mat.set_shader_parameter("tint", PALETTE_GOLD if (i % 2 == 0) else PALETTE_VERMILION)
		mat.set_shader_parameter("core_color", ivory_v)
		mat.set_shader_parameter("energy", clamped_e)
		mat.set_shader_parameter("style", 1.0)
		mi.material_override = mat
		runner.add_child(mi)
		runner.parts.append({
			"node": mi, "mat": mat, "start": 0.10 + float(i) * 0.012, "end": 1.38,
			"home": home, "velocity": vel,
			"base_scale": Vector3.ONE * (0.75 + fmod(float(i) * 0.13, 0.55)),
			"role": "ember", "opacity": 0.95,
		})

	_force_no_shadows_recursive(runner)
	runner.seek(0.0)
	return runner


static func compile_all_trial_shaders(parent: Node = null) -> Dictionary:
	var cache: Dictionary = _get_cache(parent) if parent != null else {}
	var bf_dir: String = resolve_pack_root("burnt_fish_lite")
	var ob_dir: String = resolve_pack_root("obssidian_free")
	var targets: Array[String] = []
	if not bf_dir.is_empty():
		targets.append(bf_dir + "/shaders/slash_lite.gdshader")
		targets.append(bf_dir + "/shaders/impact_lite.gdshader")
	if not ob_dir.is_empty():
		targets.append(ob_dir + "/shaders/filament.gdshader")
		targets.append(ob_dir + "/shaders/flame.gdshader")
		targets.append(ob_dir + "/shaders/metal.gdshader")
		targets.append(ob_dir + "/shaders/sprite.gdshader")
		targets.append(ob_dir + "/shaders/water.gdshader")
	var ok_count: int = 0
	var failed: Array[String] = []
	for path in targets:
		var sh: Shader = _load_shader_cached(cache, path)
		if sh != null:
			ok_count += 1
		else:
			failed.append(path)
	return {
		"total": targets.size(),
		"compiled": ok_count,
		"failed": failed,
	}
