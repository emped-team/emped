class_name EyeStickerProjector
extends RefCounted

## EMPED 3D Tampo-Print Eye Sticker Projector.
## Projects transparent RGBA eye PNG stickers (1024x384) directly onto the 3D
## curvature of Modular v2 bald heads via a next_pass Spatial ShaderMaterial
## in canonical head-aligned local space (0mm gap, zero back-head bleed,
## proper depth occlusion by hair bangs, animation-invariant).
## Supports real-time distortion-free eye spacing, vertical offset, and scale.

const EYE_TEX_DIR := "res://assets/textures/jungwon_eyes/"
const EYE_PASS_META_KEY := "_emped_eye_tampo_pass"
const EYE_BASE_Y_META_KEY := "_emped_eye_base_y_ratio"
const EYE_MIN_Y_META_KEY := "_emped_eye_min_y"
const EYE_MAX_Y_META_KEY := "_emped_eye_max_y"
const EYE_ASPECT_H_OVER_W := 384.0 / 1024.0

const SPACING_MIN := -0.35
const SPACING_MAX := 0.35
const OFFSET_Y_MIN := -0.20
const OFFSET_Y_MAX := 0.20
const SCALE_MIN := 0.75
const SCALE_MAX := 1.30

const EYE_TEXTURE_PATHS := {
	"eye_male_01_hero": "res://assets/textures/jungwon_eyes/eye_male_01_hero.png",
	"eye_male_02_sharp": "res://assets/textures/jungwon_eyes/eye_male_02_sharp.png",
	"eye_male_03_fierce": "res://assets/textures/jungwon_eyes/eye_male_03_fierce.png",
	"eye_male_04_calm": "res://assets/textures/jungwon_eyes/eye_male_04_calm.png",
	"eye_male_05_bright": "res://assets/textures/jungwon_eyes/eye_male_05_bright.png",
	"eye_female_01_anime": "res://assets/textures/jungwon_eyes/eye_female_01_anime.png",
	"eye_female_02_soft": "res://assets/textures/jungwon_eyes/eye_female_02_soft.png",
	"eye_female_03_cat": "res://assets/textures/jungwon_eyes/eye_female_03_cat.png",
	"eye_female_04_chic": "res://assets/textures/jungwon_eyes/eye_female_04_chic.png",
	"eye_female_05_sparkle": "res://assets/textures/jungwon_eyes/eye_female_05_sparkle.png",
}

static var _tampo_shader: Shader = null
static var _tex_cache: Dictionary = {}


static func _get_tampo_shader() -> Shader:
	if _tampo_shader == null:
		_tampo_shader = Shader.new()
		_tampo_shader.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, unshaded;

uniform sampler2D eye_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 align_row0 = vec3(1.0, 0.0, 0.0);
uniform vec3 align_row1 = vec3(0.0, 1.0, 0.0);
uniform vec3 align_row2 = vec3(0.0, 0.0, 1.0);
uniform float face_center_x = 0.0;
uniform float eye_center_y = 0.14;
uniform float eye_span_x = 0.11;
uniform float eye_span_y = 0.042;
uniform float eye_spacing = 0.0;
uniform float eye_scale = 1.0;
uniform float face_z_threshold = 0.02;
uniform float normal_z_threshold = 0.24;
uniform float local_surface_push = 0.0012;

varying vec3 v_face_pos;
varying vec3 v_face_nrm;

void vertex() {
	float eff_scale_v = clamp(eye_scale, 0.75, 1.30);
	float face_y_v = dot(align_row1, VERTEX);
	float v_est = 0.5 - ((face_y_v - eye_center_y) / max(eye_span_y * eff_scale_v, 0.0001));
	// Generous smooth brow-arch standoff (+4.2mm on upper v < 0.40) so bald-head eyebrows render 100% solid & continuous!
	float brow_lift = (1.0 - smoothstep(0.16, 0.42, v_est)) * 0.0042;
	vec3 pushed = VERTEX + NORMAL * (local_surface_push + brow_lift);
	v_face_pos = vec3(
		dot(align_row0, pushed),
		dot(align_row1, pushed),
		dot(align_row2, pushed)
	);
	v_face_nrm = normalize(vec3(
		dot(align_row0, NORMAL),
		dot(align_row1, NORMAL),
		dot(align_row2, NORMAL)
	));
	VERTEX = pushed;
}

void fragment() {
	vec3 nrm = normalize(v_face_nrm);
	if (nrm.z < normal_z_threshold || v_face_pos.z < face_z_threshold) {
		discard;
	}
	float eff_scale = clamp(eye_scale, 0.75, 1.30);
	float half_shift = eye_spacing * eye_span_x * 0.22;
	float sx = v_face_pos.x - face_center_x;
	if (sx >= 0.0) {
		sx -= half_shift;
		if (sx < 0.0) {
			discard;
		}
	} else {
		sx += half_shift;
		if (sx > 0.0) {
			discard;
		}
	}
	float u = (sx / max(eye_span_x * eff_scale, 0.0001)) + 0.5;
	float v = 0.5 - ((v_face_pos.y - eye_center_y) / max(eye_span_y * eff_scale, 0.0001));
	if (u < 0.0 || u > 1.0 || v < 0.0 || v > 1.0) {
		discard;
	}
	vec4 c = texture(eye_tex, vec2(u, v));
	if (c.a < 0.02) {
		discard;
	}
	// Gentle curvature-aware cel shading so tampo eyes blend cleanly with skin tone
	float lit = mix(0.86, 1.02, clamp(nrm.z * 0.76 + nrm.y * 0.24, 0.0, 1.0));
	ALBEDO = clamp(c.rgb * lit, vec3(0.0), vec3(1.0));
	ALPHA = c.a;
}
"""
	return _tampo_shader


static func clamp_eye_transform(raw: Dictionary = {}) -> Dictionary:
	return {
		"spacing": clampf(float(raw.get("spacing", raw.get("eye_spacing", 0.0))), SPACING_MIN, SPACING_MAX),
		"offset_y": clampf(float(raw.get("offset_y", raw.get("eye_offset_y", 0.0))), OFFSET_Y_MIN, OFFSET_Y_MAX),
		"scale": clampf(float(raw.get("scale", raw.get("eye_scale", 1.0))), SCALE_MIN, SCALE_MAX),
	}


static func get_eye_texture(eye_id: String) -> Texture2D:
	var clean_id := eye_id.strip_edges()
	if clean_id.is_empty() or clean_id == "none" or not EYE_TEXTURE_PATHS.has(clean_id):
		return null
	if _tex_cache.has(clean_id):
		return _tex_cache[clean_id] as Texture2D

	var res_path := String(EYE_TEXTURE_PATHS[clean_id])
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			tex = loaded as Texture2D
	if tex == null:
		var abs_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_path):
			var img := Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				img.generate_mipmaps()
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_tex_cache[clean_id] = tex
	return tex


static func apply_to_assembler(assembler: Node3D, eye_id: String, eye_transform: Dictionary = {}) -> bool:
	if not is_instance_valid(assembler):
		return false
	# Unified Head+Body characters render seamless UV faces via FaceMat (zero floating quad/tampo pass!)
	if assembler.has_method("is_unified_character") and bool(assembler.call("is_unified_character")):
		if assembler.has_method("set_face_uv_transform") and not eye_transform.is_empty():
			assembler.call("set_face_uv_transform", eye_transform)
		return true
	if not assembler.has_method("get_head_wig_socket"):
		return false

	var sock: Node3D = assembler.get_head_wig_socket()
	if not is_instance_valid(sock):
		return false
	var wig_pivot: Node3D = assembler.get_wig_mount_pivot() if assembler.has_method("get_wig_mount_pivot") else null

	var head_meshes := _collect_head_only_meshes(sock, wig_pivot)
	if head_meshes.is_empty():
		return false

	var tex := get_eye_texture(eye_id)
	if tex == null:
		for mi in head_meshes:
			_strip_tampo_pass_from_mesh(mi)
		return true

	var gender := "male"
	if assembler.has_method("get_loaded_gender"):
		var lg := String(assembler.get_loaded_gender()).strip_edges().to_lower()
		if lg == "female" or lg == "male":
			gender = lg
	if eye_id.begins_with("eye_female_"):
		gender = "female"
	elif eye_id.begins_with("eye_male_"):
		gender = "male"

	var head_id := ""
	if assembler.has_method("get_active_modular_v2_config"):
		var active_cfg: Dictionary = assembler.get_active_modular_v2_config()
		head_id = String(active_cfg.get("head_id", ""))

	var rigid_mount: Node3D = sock.get_node_or_null("RigidHeadMount") as Node3D
	var ref_node: Node3D = rigid_mount if is_instance_valid(rigid_mount) else sock

	var xf := clamp_eye_transform(eye_transform)
	var applied_any := false
	for mi in head_meshes:
		if _apply_tampo_to_head_mesh(ref_node, mi, tex, gender, head_id, xf):
			applied_any = true
	return applied_any


static func update_eye_transform_on_assembler(assembler: Node3D, eye_transform: Dictionary) -> bool:
	if not is_instance_valid(assembler):
		return false
	if assembler.has_method("is_unified_character") and bool(assembler.call("is_unified_character")):
		return bool(assembler.call("set_face_uv_transform", eye_transform)) if assembler.has_method("set_face_uv_transform") else true
	if not assembler.has_method("get_head_wig_socket"):
		return false
	var sock: Node3D = assembler.get_head_wig_socket()
	if not is_instance_valid(sock):
		return false
	var wig_pivot: Node3D = assembler.get_wig_mount_pivot() if assembler.has_method("get_wig_mount_pivot") else null
	var head_meshes := _collect_head_only_meshes(sock, wig_pivot)
	var xf := clamp_eye_transform(eye_transform)
	var updated := false
	for mi in head_meshes:
		for s_idx in range(mi.mesh.get_surface_count()):
			var mat := mi.get_surface_override_material(s_idx)
			var tampo := _find_tampo_pass(mat)
			if tampo != null:
				var min_y := float(tampo.get_meta(EYE_MIN_Y_META_KEY, 0.0))
				var max_y := float(tampo.get_meta(EYE_MAX_Y_META_KEY, 0.25))
				var base_y_ratio := float(tampo.get_meta(EYE_BASE_Y_META_KEY, 0.56))
				var eff_y_ratio := clampf(base_y_ratio + float(xf["offset_y"]), 0.25, 0.85)
				tampo.set_shader_parameter("eye_center_y", lerpf(min_y, max_y, eff_y_ratio))
				tampo.set_shader_parameter("eye_spacing", float(xf["spacing"]))
				tampo.set_shader_parameter("eye_scale", float(xf["scale"]))
				updated = true
	return updated


static func apply_to_rig(sd_rig: Node3D, eye_id: String, eye_transform: Dictionary = {}) -> bool:
	if not is_instance_valid(sd_rig):
		return false
	var asm: Node3D = null
	if sd_rig.has_method("get_modular_assembler"):
		asm = sd_rig.get_modular_assembler()
	elif "_modular_assembler" in sd_rig:
		asm = sd_rig.get("_modular_assembler")
	if is_instance_valid(asm):
		return apply_to_assembler(asm, eye_id, eye_transform)
	return false


static func _collect_head_only_meshes(sock: Node3D, wig_pivot: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var stack: Array[Node] = [sock]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n == wig_pivot:
			continue
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null and mi.visible:
				out.append(mi)
		for ch in n.get_children():
			stack.append(ch)
	return out


static func _compute_local_chain_basis(ancestor: Node3D, target: Node3D) -> Basis:
	var xf := Transform3D.IDENTITY
	var cur: Node = target
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf.basis


static func _compute_canonical_face_bounds(mesh: Mesh, align_basis: Basis) -> Dictionary:
	var min_p := Vector3(INF, INF, INF)
	var max_p := Vector3(-INF, -INF, -INF)
	var found := false
	for s_idx in range(mesh.get_surface_count()):
		var arr := mesh.surface_get_arrays(s_idx)
		if arr.is_empty():
			continue
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p := align_basis * v
			min_p = min_p.min(p)
			max_p = max_p.max(p)
			found = true
	return {"found": found, "min": min_p, "max": max_p}


static func _get_head_tuning(gender: String, head_id: String) -> Dictionary:
	# Calibrated for Modular v2 male & v5 sleek cartoon/anime female heads
	var y_ratio := 0.478 if gender == "female" else 0.568
	var x_span_ratio := 0.76 if gender == "female" else 0.65
	var y_scale := 1.22 if gender == "female" else 1.04
	var base_spacing := -0.15 if gender == "female" else 0.0
	var base_scale := 1.12 if gender == "female" else 1.00

	match head_id:
		"head_male_01_standard":
			y_ratio = 0.568
			x_span_ratio = 0.65
			base_spacing = 0.0
			base_scale = 1.00
		"head_male_02_sharp":
			y_ratio = 0.570
			x_span_ratio = 0.64
			base_spacing = 0.0
			base_scale = 1.00
		"head_male_03_broad":
			y_ratio = 0.568
			x_span_ratio = 0.64
			base_spacing = 0.0
			base_scale = 1.00
		"head_male_04_mature":
			y_ratio = 0.568
			x_span_ratio = 0.65
			base_spacing = 0.0
			base_scale = 1.00
		"head_male_05_youth":
			y_ratio = 0.564
			x_span_ratio = 0.66
			base_spacing = 0.0
			base_scale = 1.00
		"head_female_01_standard":
			y_ratio = 0.452
			x_span_ratio = 0.78
			base_spacing = -0.14
			base_scale = 1.12
		"head_female_02_soft":
			y_ratio = 0.462
			x_span_ratio = 0.76
			base_spacing = -0.13
			base_scale = 1.10
		"head_female_03_sharp":
			y_ratio = 0.464
			x_span_ratio = 0.78
			base_spacing = -0.14
			base_scale = 1.10
		"head_female_04_mature":
			y_ratio = 0.464
			x_span_ratio = 0.77
			base_spacing = -0.14
			base_scale = 1.10
		"head_female_05_cute":
			y_ratio = 0.448
			x_span_ratio = 0.76
			base_spacing = -0.13
			base_scale = 1.14

	return {
		"y_ratio": y_ratio,
		"x_span_ratio": x_span_ratio,
		"y_scale": y_scale,
		"base_spacing": base_spacing,
		"base_scale": base_scale,
	}


static func _apply_tampo_to_head_mesh(
	ref_node: Node3D,
	mi: MeshInstance3D,
	tex: Texture2D,
	gender: String,
	head_id: String,
	xf: Dictionary
) -> bool:
	var align_basis := _compute_local_chain_basis(ref_node, mi)
	var bounds := _compute_canonical_face_bounds(mi.mesh, align_basis)
	if not bool(bounds.get("found", false)):
		return false

	var min_p: Vector3 = bounds["min"]
	var max_p: Vector3 = bounds["max"]
	var width_x := maxf(max_p.x - min_p.x, 0.02)

	var tuning := _get_head_tuning(gender, head_id)
	var base_y_ratio := float(tuning["y_ratio"])
	var eff_y_ratio := clampf(base_y_ratio + float(xf["offset_y"]), 0.25, 0.85)
	var face_center_x := (min_p.x + max_p.x) * 0.5
	var eye_center_y := lerpf(min_p.y, max_p.y, eff_y_ratio)
	var eye_span_x := width_x * float(tuning["x_span_ratio"])
	var eye_span_y := eye_span_x * EYE_ASPECT_H_OVER_W * float(tuning["y_scale"])
	var face_z_threshold := lerpf(min_p.z, max_p.z, 0.52)

	# Safe 2.4mm surface push for female (1.1mm for male): zero brow z-fighting while bangs still cleanly occlude eyes!
	var basis_scale := maxf((align_basis.x.length() + align_basis.y.length() + align_basis.z.length()) / 3.0, 0.001)
	var push_m := 0.0026 if gender == "female" else 0.0011
	var local_push := push_m / basis_scale
	var eff_spacing := clampf(float(tuning.get("base_spacing", 0.0)) + float(xf["spacing"]), -0.45, 0.35)
	var eff_eye_scale := clampf(float(tuning.get("base_scale", 1.0)) * float(xf["scale"]), 0.75, 1.35)

	var row0 := Vector3(align_basis.x.x, align_basis.y.x, align_basis.z.x)
	var row1 := Vector3(align_basis.x.y, align_basis.y.y, align_basis.z.y)
	var row2 := Vector3(align_basis.x.z, align_basis.y.z, align_basis.z.z)

	var tampo_mat := ShaderMaterial.new()
	tampo_mat.shader = _get_tampo_shader()
	tampo_mat.render_priority = 3
	tampo_mat.set_meta(EYE_PASS_META_KEY, true)
	tampo_mat.set_meta(EYE_BASE_Y_META_KEY, base_y_ratio)
	tampo_mat.set_meta(EYE_MIN_Y_META_KEY, min_p.y)
	tampo_mat.set_meta(EYE_MAX_Y_META_KEY, max_p.y)
	tampo_mat.set_shader_parameter("eye_tex", tex)
	tampo_mat.set_shader_parameter("align_row0", row0)
	tampo_mat.set_shader_parameter("align_row1", row1)
	tampo_mat.set_shader_parameter("align_row2", row2)
	tampo_mat.set_shader_parameter("face_center_x", face_center_x)
	tampo_mat.set_shader_parameter("eye_center_y", eye_center_y)
	tampo_mat.set_shader_parameter("eye_span_x", eye_span_x)
	tampo_mat.set_shader_parameter("eye_span_y", eye_span_y)
	tampo_mat.set_shader_parameter("eye_spacing", eff_spacing)
	tampo_mat.set_shader_parameter("eye_scale", eff_eye_scale)
	tampo_mat.set_shader_parameter("face_z_threshold", face_z_threshold)
	tampo_mat.set_shader_parameter("normal_z_threshold", 0.14)
	tampo_mat.set_shader_parameter("local_surface_push", local_push)

	for s_idx in range(mi.mesh.get_surface_count()):
		var base_mat: Material = mi.get_surface_override_material(s_idx)
		if base_mat == null:
			base_mat = mi.mesh.surface_get_material(s_idx)
		if base_mat == null:
			continue
		var cloned := base_mat.duplicate() as Material
		if cloned == null:
			continue
		var preserved_tail := _strip_tampo_chain(cloned.next_pass)
		var pass_copy := tampo_mat.duplicate() as ShaderMaterial
		pass_copy.set_meta(EYE_PASS_META_KEY, true)
		pass_copy.set_meta(EYE_BASE_Y_META_KEY, base_y_ratio)
		pass_copy.set_meta(EYE_MIN_Y_META_KEY, min_p.y)
		pass_copy.set_meta(EYE_MAX_Y_META_KEY, max_p.y)
		pass_copy.next_pass = preserved_tail
		cloned.next_pass = pass_copy
		mi.set_surface_override_material(s_idx, cloned)

	return true


static func _find_tampo_pass(mat: Material) -> ShaderMaterial:
	var cur := mat
	while cur != null:
		if cur is ShaderMaterial and cur.has_meta(EYE_PASS_META_KEY):
			return cur as ShaderMaterial
		cur = cur.next_pass
	return null


static func _strip_tampo_pass_from_mesh(mi: MeshInstance3D) -> void:
	if not is_instance_valid(mi) or mi.mesh == null:
		return
	for s_idx in range(mi.mesh.get_surface_count()):
		var mat: Material = mi.get_surface_override_material(s_idx)
		if mat == null:
			continue
		if _contains_tampo_pass(mat.next_pass):
			var cloned := mat.duplicate() as Material
			if cloned != null:
				cloned.next_pass = _strip_tampo_chain(cloned.next_pass)
				mi.set_surface_override_material(s_idx, cloned)


static func _contains_tampo_pass(mat: Material) -> bool:
	var cur := mat
	while cur != null:
		if cur.has_meta(EYE_PASS_META_KEY):
			return true
		cur = cur.next_pass
	return false


static func _strip_tampo_chain(mat: Material) -> Material:
	if mat == null:
		return null
	if mat.has_meta(EYE_PASS_META_KEY):
		return _strip_tampo_chain(mat.next_pass)
	var dup := mat.duplicate() as Material
	if dup != null:
		dup.next_pass = _strip_tampo_chain(mat.next_pass)
		return dup
	return mat
