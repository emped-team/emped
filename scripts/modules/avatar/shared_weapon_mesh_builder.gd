class_name SharedWeaponMeshBuilder
extends RefCounted

# Leaf module for SDCharacterRig:
# Shared 3-body weapon mesh builders (boxing gloves, blade sword), prop/aura meshes,
# cached primitive mesh helpers, weapon tip AABB measurement, and rig socket/bone-attachment helpers.

const RIG_BUILDER := preload("res://scripts/rig/rig_mesh_builder.gd")
const BODY_MORPH := preload("res://scripts/body_morph_data.gd")


static func find_bone_name(skel: Skeleton3D, candidates: PackedStringArray) -> String:
	if skel == null:
		return ""
	for cand in candidates:
		if skel.find_bone(cand) >= 0:
			return cand
	var bone_count: int = skel.get_bone_count()
	for cand in candidates:
		var cand_l: String = cand.to_lower()
		for bi in bone_count:
			var bn: String = skel.get_bone_name(bi)
			if bn.to_lower() == cand_l:
				return bn
	for cand in candidates:
		var cand_l: String = cand.to_lower()
		for bi in bone_count:
			var bn: String = skel.get_bone_name(bi)
			if bn.to_lower().find(cand_l) != -1:
				return bn
	return ""


static func create_bone_attachment(skel: Skeleton3D, attach_name: String, candidates: PackedStringArray) -> BoneAttachment3D:
	var bone_name: String = find_bone_name(skel, candidates)
	if bone_name == "":
		return null
	var ba := BoneAttachment3D.new()
	ba.name = attach_name
	ba.bone_name = bone_name
	skel.add_child(ba)
	return ba


static func compute_rest_basis_conversion(target_skel: Skeleton3D, base_skel: Skeleton3D, cands: PackedStringArray) -> Basis:
	if target_skel == null or base_skel == null or target_skel == base_skel:
		return Basis.IDENTITY
	var t_bn := find_bone_name(target_skel, cands)
	var b_bn := find_bone_name(base_skel, cands)
	if t_bn == "" or b_bn == "":
		return Basis.IDENTITY
	var t_idx := target_skel.find_bone(t_bn)
	var b_idx := base_skel.find_bone(b_bn)
	if t_idx < 0 or b_idx < 0:
		return Basis.IDENTITY
	var v_basis := target_skel.get_bone_global_rest(t_idx).basis.orthonormalized()
	var b_basis := base_skel.get_bone_global_rest(b_idx).basis.orthonormalized()
	return v_basis.inverse() * b_basis


static func reparent_single_bone_attach(ba: BoneAttachment3D, target_skel: Skeleton3D, cands: PackedStringArray) -> void:
	if not is_instance_valid(ba) or not is_instance_valid(target_skel):
		return
	var bn := find_bone_name(target_skel, cands)
	if ba.get_parent() != target_skel:
		if ba.get_parent() != null:
			ba.get_parent().remove_child(ba)
		ba.bone_idx = mini(ba.bone_idx, target_skel.get_bone_count() - 1)
		target_skel.add_child(ba)
	if bn != "":
		ba.bone_name = bn
		ba.bone_idx = target_skel.find_bone(bn)


static func rebind_bone_attachments_to_skeleton(
	target_skel: Skeleton3D,
	base_skel: Skeleton3D,
	use_modular_v3_basis: bool,
	bone_attaches: Dictionary,
	socket_nodes: Dictionary,
	base_socket_xforms: Dictionary,
	bone_cands: Dictionary
) -> void:
	if target_skel == null:
		return
	reparent_single_bone_attach(bone_attaches.get("head", null) as BoneAttachment3D, target_skel, bone_cands["head"] as PackedStringArray)
	reparent_single_bone_attach(bone_attaches.get("chest", null) as BoneAttachment3D, target_skel, bone_cands["chest"] as PackedStringArray)
	reparent_single_bone_attach(bone_attaches.get("hips", null) as BoneAttachment3D, target_skel, bone_cands["hips"] as PackedStringArray)
	reparent_single_bone_attach(bone_attaches.get("right_hand", null) as BoneAttachment3D, target_skel, bone_cands["right_hand"] as PackedStringArray)
	reparent_single_bone_attach(bone_attaches.get("left_hand", null) as BoneAttachment3D, target_skel, bone_cands["left_hand"] as PackedStringArray)
	reparent_single_bone_attach(bone_attaches.get("right_foot", null) as BoneAttachment3D, target_skel, bone_cands["right_foot"] as PackedStringArray)
	reparent_single_bone_attach(bone_attaches.get("left_foot", null) as BoneAttachment3D, target_skel, bone_cands["left_foot"] as PackedStringArray)

	var accessory_head_attach := socket_nodes.get("head", null) as Node3D
	var accessory_back_attach := socket_nodes.get("back", null) as Node3D
	var accessory_torso_attach := socket_nodes.get("torso", null) as Node3D
	var right_hand_attach := socket_nodes.get("right_hand", null) as Node3D
	var left_hand_attach := socket_nodes.get("left_hand", null) as Node3D
	var right_foot_attach := socket_nodes.get("right_foot", null) as Node3D
	var left_foot_attach := socket_nodes.get("left_foot", null) as Node3D

	if not use_modular_v3_basis:
		if accessory_head_attach != null and base_socket_xforms.has("head"):
			accessory_head_attach.transform = base_socket_xforms["head"] as Transform3D
		if accessory_back_attach != null and base_socket_xforms.has("back"):
			accessory_back_attach.transform = base_socket_xforms["back"] as Transform3D
		if accessory_torso_attach != null and base_socket_xforms.has("torso"):
			accessory_torso_attach.transform = base_socket_xforms["torso"] as Transform3D
		if right_hand_attach != null and base_socket_xforms.has("right_hand"):
			right_hand_attach.transform = base_socket_xforms["right_hand"] as Transform3D
		if left_hand_attach != null and base_socket_xforms.has("left_hand"):
			left_hand_attach.transform = base_socket_xforms["left_hand"] as Transform3D
		if right_foot_attach != null and base_socket_xforms.has("right_foot"):
			right_foot_attach.transform = base_socket_xforms["right_foot"] as Transform3D
		if left_foot_attach != null and base_socket_xforms.has("left_foot"):
			left_foot_attach.transform = base_socket_xforms["left_foot"] as Transform3D
		return

	var rel_hd := compute_rest_basis_conversion(target_skel, base_skel, bone_cands["head"] as PackedStringArray)
	var rel_ch := compute_rest_basis_conversion(target_skel, base_skel, bone_cands["chest"] as PackedStringArray)
	var rel_rh := compute_rest_basis_conversion(target_skel, base_skel, bone_cands["right_hand"] as PackedStringArray)
	var rel_lh := compute_rest_basis_conversion(target_skel, base_skel, bone_cands["left_hand"] as PackedStringArray)
	var rel_rf := compute_rest_basis_conversion(target_skel, base_skel, bone_cands["right_foot"] as PackedStringArray)
	var rel_lf := compute_rest_basis_conversion(target_skel, base_skel, bone_cands["left_foot"] as PackedStringArray)

	if accessory_head_attach != null and base_socket_xforms.has("head"):
		var b_hd := base_socket_xforms["head"] as Transform3D
		accessory_head_attach.transform = Transform3D(rel_hd * b_hd.basis, rel_hd * b_hd.origin)
	if accessory_back_attach != null and base_socket_xforms.has("back"):
		var b_bk := base_socket_xforms["back"] as Transform3D
		accessory_back_attach.transform = Transform3D(rel_ch * b_bk.basis, rel_ch * b_bk.origin)
	if accessory_torso_attach != null and base_socket_xforms.has("torso"):
		var b_tr := base_socket_xforms["torso"] as Transform3D
		accessory_torso_attach.transform = Transform3D(rel_ch * b_tr.basis, rel_ch * b_tr.origin)
	if right_hand_attach != null:
		right_hand_attach.transform = Transform3D(rel_rh, rel_rh * Vector3(0.0, 0.068, 0.014))
	if left_hand_attach != null:
		left_hand_attach.transform = Transform3D(rel_lh, rel_lh * Vector3(0.0, 0.068, 0.014))
	if right_foot_attach != null and base_socket_xforms.has("right_foot"):
		var b_rf := base_socket_xforms["right_foot"] as Transform3D
		right_foot_attach.transform = Transform3D(rel_rf * b_rf.basis, rel_rf * b_rf.origin)
	if left_foot_attach != null and base_socket_xforms.has("left_foot"):
		var b_lf := base_socket_xforms["left_foot"] as Transform3D
		left_foot_attach.transform = Transform3D(rel_lf * b_lf.basis, rel_lf * b_lf.origin)


static func calibrate_vroid_socket_offsets(
	skeleton: Skeleton3D,
	accessory_head_attach: Node3D,
	right_hand_attach: Node3D,
	left_hand_attach: Node3D
) -> void:
	# VRoid J_Bip_* skeletons use Y-up head origin at neck base and X-aligned hand palms;
	# adjust attachment offsets so EMPED accessories & weapons seat cleanly without touching base_fighter.glb.
	if skeleton == null:
		return
	var has_jbip: bool = (skeleton.find_bone("J_Bip_C_Head") >= 0 or skeleton.find_bone("J_Bip_R_Hand") >= 0)
	if not has_jbip:
		return
	if accessory_head_attach != null:
		accessory_head_attach.position = Vector3(0.0, -0.055, 0.01)
		accessory_head_attach.scale = Vector3.ONE * 0.50
	if right_hand_attach != null:
		right_hand_attach.position = Vector3(-0.075, 0.0, 0.015)
		right_hand_attach.rotation_degrees = Vector3(0.0, 0.0, -90.0)
	if left_hand_attach != null:
		left_hand_attach.position = Vector3(0.075, 0.0, 0.015)
		left_hand_attach.rotation_degrees = Vector3(0.0, 0.0, 90.0)


static func sync_bone_attachments(
	head_ba: BoneAttachment3D,
	chest_ba: BoneAttachment3D,
	hips_ba: BoneAttachment3D,
	r_hand_ba: BoneAttachment3D,
	l_hand_ba: BoneAttachment3D,
	r_foot_ba: BoneAttachment3D,
	l_foot_ba: BoneAttachment3D
) -> void:
	if head_ba != null:
		head_ba.on_skeleton_update()
	if chest_ba != null:
		chest_ba.on_skeleton_update()
	if hips_ba != null:
		hips_ba.on_skeleton_update()
	if r_hand_ba != null:
		r_hand_ba.on_skeleton_update()
	if l_hand_ba != null:
		l_hand_ba.on_skeleton_update()
	if r_foot_ba != null:
		r_foot_ba.on_skeleton_update()
	if l_foot_ba != null:
		l_foot_ba.on_skeleton_update()


static func safe_node_global_transform(rig_root: Node3D, node: Node3D) -> Transform3D:
	if node == null:
		return rig_root.global_transform if rig_root.is_inside_tree() else rig_root.transform
	if node.is_inside_tree():
		return node.global_transform
	var xform := Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur is Node3D:
		var c3 := cur as Node3D
		xform = Transform3D(c3.basis, c3.position) * xform
		if cur == rig_root:
			break
		cur = cur.get_parent()
	return xform


static func get_awakening_emit_transform(
	rig_root: Node3D,
	awakening_form: String,
	awakening_replace_human: bool,
	awakening_anim_parts: Dictionary,
	socket_name: String
) -> Variant:
	var p := awakening_anim_parts
	if awakening_form == "kurama_9tails":
		var k_node: Node3D = null
		var k_off := Vector3.ZERO
		match socket_name:
			"mouth":
				k_node = p.get("bijuu_orb", null) as Node3D
				if k_node == null:
					k_node = p.get("head", null) as Node3D
					k_off = Vector3(0.0, 0.03, 0.40)
			"left_hand", "left_weapon_tip":
				k_node = p.get("fl_paw", null) as Node3D
				k_off = Vector3(0.0, 0.02, 0.16)
			"right_hand", "weapon_tip":
				k_node = p.get("fr_paw", null) as Node3D
				k_off = Vector3(0.0, 0.02, 0.16)
			"left_foot":
				k_node = p.get("rl_paw", null) as Node3D
				k_off = Vector3(0.0, 0.02, 0.14)
			"right_foot":
				k_node = p.get("rr_paw", null) as Node3D
				k_off = Vector3(0.0, 0.02, 0.14)
			"chest":
				k_node = p.get("spine_front", null) as Node3D
				if k_node == null:
					k_node = p.get("spine_center", null) as Node3D
				k_off = Vector3(0.0, 0.0, 0.18)
		if is_instance_valid(k_node):
			return safe_node_global_transform(rig_root, k_node) * Transform3D(Basis.IDENTITY, k_off)
	elif awakening_form == "susanoo" or p.has("totsuka"):
		var s_node: Node3D = null
		var s_off := Vector3.ZERO
		match socket_name:
			"weapon_tip":
				s_node = p.get("totsuka", null) as Node3D
				s_off = Vector3(0.0, 0.12, 1.48)
			"right_hand":
				s_node = p.get("totsuka", null) as Node3D
				if s_node == null:
					s_node = p.get("r_elbow", null) as Node3D
			"left_hand", "left_weapon_tip":
				s_node = p.get("yata", null) as Node3D
				if s_node == null:
					s_node = p.get("l_elbow", null) as Node3D
			"mouth":
				s_node = p.get("head", null) as Node3D
				s_off = Vector3(0.0, 0.10, 0.30)
			"chest":
				s_node = p.get("heart_core", null) as Node3D
				if s_node == null:
					s_node = p.get("upper", null) as Node3D
			"left_foot", "right_foot":
				var legs_v: Variant = p.get("legs", null)
				if legs_v is Array and (legs_v as Array).size() >= 2:
					var l_arr := legs_v as Array
					s_node = (l_arr[0] if socket_name == "left_foot" else l_arr[1]) as Node3D
					s_off = Vector3(0.0, -0.68, 0.14)
		if is_instance_valid(s_node):
			return safe_node_global_transform(rig_root, s_node) * Transform3D(Basis.IDENTITY, s_off)
	elif awakening_form == "kaido_dragon":
		var d_node: Node3D = null
		var d_off := Vector3.ZERO
		match socket_name:
			"mouth":
				d_node = p.get("breath_core", null) as Node3D
			"left_hand", "left_weapon_tip":
				d_node = p.get("front_fore_l", null) as Node3D
				d_off = Vector3(0.0, -0.02, 0.28)
			"right_hand", "weapon_tip":
				d_node = p.get("front_fore_r", null) as Node3D
				d_off = Vector3(0.0, -0.02, 0.30)
			"left_foot":
				d_node = p.get("hind_leg_l", null) as Node3D
				d_off = Vector3(0.0, -0.28, 0.14)
			"right_foot":
				d_node = p.get("hind_leg_r", null) as Node3D
				d_off = Vector3(0.0, -0.28, 0.14)
			"chest":
				d_node = p.get("dragon_root", null) as Node3D
				d_off = Vector3(0.0, 0.0, 0.24)
		if is_instance_valid(d_node):
			return safe_node_global_transform(rig_root, d_node) * Transform3D(Basis.IDENTITY, d_off)
	elif awakening_form == "kaido_hybrid":
		var h_node: Node3D = null
		var h_off := Vector3.ZERO
		match socket_name:
			"weapon_tip":
				h_node = p.get("kanabo", null) as Node3D
				h_off = Vector3(0.0, 1.42, 0.0)
			"right_hand":
				h_node = p.get("r_elbow", null) as Node3D
				h_off = Vector3(0.0, 0.02, 0.38)
			"left_hand", "left_weapon_tip":
				h_node = p.get("l_elbow", null) as Node3D
				h_off = Vector3(0.0, 0.02, 0.38)
			"mouth":
				h_node = p.get("head", null) as Node3D
				h_off = Vector3(0.0, 0.10, 0.24)
			"chest":
				h_node = p.get("upper", null) as Node3D
				h_off = Vector3(0.0, 0.26, 0.22)
			"left_foot", "right_foot":
				var h_legs: Variant = p.get("legs", null)
				if h_legs is Array and (h_legs as Array).size() >= 2:
					var h_arr := h_legs as Array
					h_node = (h_arr[0] if socket_name == "left_foot" else h_arr[1]) as Node3D
					h_off = Vector3(0.0, -0.64, 0.10)
		if is_instance_valid(h_node):
			return safe_node_global_transform(rig_root, h_node) * Transform3D(Basis.IDENTITY, h_off)
	elif awakening_replace_human:
		var r_node: Node3D = null
		var r_off := Vector3.ZERO
		match socket_name:
			"weapon_tip":
				if p.has("sword_pivot"):
					r_node = p.get("sword_pivot", null) as Node3D
					r_off = Vector3(0.0, 0.06, 1.22)
				else:
					r_node = p.get("fore_r", null) as Node3D
					r_off = Vector3(0.0, -0.36, 0.08)
			"right_hand":
				r_node = p.get("fore_r", null) as Node3D
				r_off = Vector3(0.0, -0.34, 0.05)
			"left_hand", "left_weapon_tip":
				r_node = p.get("fore_l", null) as Node3D
				r_off = Vector3(0.0, -0.34, 0.05)
			"right_foot":
				r_node = p.get("knee_r", null) as Node3D
				r_off = Vector3(0.0, -0.46, 0.08)
			"left_foot":
				r_node = p.get("knee_l", null) as Node3D
				r_off = Vector3(0.0, -0.46, 0.08)
			"chest":
				r_node = p.get("body_root", null) as Node3D
				r_off = Vector3(0.0, 0.26, 0.20)
			"mouth":
				r_node = p.get("head", null) as Node3D
				if r_node == null:
					r_node = p.get("dragon_head", null) as Node3D
				r_off = Vector3(0.0, 0.06, 0.26)
		if is_instance_valid(r_node):
			return safe_node_global_transform(rig_root, r_node) * Transform3D(Basis.IDENTITY, r_off)
	return null


static func collect_max_local_z(node: Node, rel_xform: Transform3D) -> float:
	var max_z: float = 0.24
	for ch in node.get_children():
		if not (ch is Node3D) or ch.is_queued_for_deletion():
			continue
		var n3 := ch as Node3D
		var ch_xform := rel_xform * Transform3D(n3.basis, n3.position)
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			if mi.mesh != null:
				var aabb: AABB = mi.mesh.get_aabb()
				var p0 := aabb.position
				var sz := aabb.size
				for ix in 2:
					for iy in 2:
						for iz in 2:
							var corner := Vector3(
								p0.x + (sz.x if ix == 1 else 0.0),
								p0.y + (sz.y if iy == 1 else 0.0),
								p0.z + (sz.z if iz == 1 else 0.0)
							)
							max_z = maxf(max_z, (ch_xform * corner).z)
		max_z = maxf(max_z, collect_max_local_z(n3, ch_xform))
	return max_z


static func capture_awk_xforms(node: Node, out: Array) -> void:
	if node is Node3D:
		var n3 := node as Node3D
		out.append([n3, n3.position, n3.rotation, n3.scale, n3.visible])
	for ch in node.get_children():
		capture_awk_xforms(ch, out)


static func collect_awakening_shader_mats(node: Node, out_mats: Array[ShaderMaterial]) -> void:
	if node == null:
		return
	if node is MeshInstance3D:
		var mat := (node as MeshInstance3D).material_override
		if mat is ShaderMaterial:
			var sm := mat as ShaderMaterial
			if not (sm in out_mats):
				out_mats.append(sm)
	for ch in node.get_children():
		collect_awakening_shader_mats(ch, out_mats)


static func disable_shadows_recursive(root_node: Node) -> void:
	if root_node == null:
		return
	if root_node is GeometryInstance3D:
		(root_node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch in root_node.get_children():
		disable_shadows_recursive(ch)


static func detach_pooled_accessory_nodes(active_acc_key: String, accessory_pool: Dictionary, sockets: Dictionary) -> String:
	if active_acc_key != "" and accessory_pool.has(active_acc_key):
		var prev_entry: Dictionary = accessory_pool[active_acc_key]
		var prev_s: Dictionary = prev_entry.get("sockets", {})
		for sname in prev_s.keys():
			var sock: Node3D = sockets.get(sname, null)
			if sock == null:
				continue
			for pnode in prev_s[sname]:
				if is_instance_valid(pnode) and (pnode as Node).get_parent() == sock:
					sock.remove_child(pnode as Node)
		return ""
	return active_acc_key


static func clear_socket_children_except(sock: Node3D, keep_node: Node = null) -> void:
	if sock == null:
		return
	for ch in sock.get_children():
		if ch != keep_node:
			sock.remove_child(ch)
			ch.queue_free()


static func get_cached_unshaded_mat(
	mat_cache: Dictionary,
	key: String,
	col: Color,
	emit_col: Color = Color(-1.0, 0.0, 0.0),
	emit_energy: float = 0.0
) -> StandardMaterial3D:
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	if emit_col.r >= 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_energy
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_cache[key] = m
	return m


static func get_cached_torus(prim_cache: Dictionary, inner_r: float, outer_r: float) -> TorusMesh:
	var key := "rt:%.4f:%.4f" % [inner_r, outer_r]
	var tm: TorusMesh = prim_cache.get(key, null)
	if tm == null:
		tm = TorusMesh.new()
		tm.inner_radius = inner_r
		tm.outer_radius = outer_r
		prim_cache[key] = tm
	return tm


static func add_box(prim_cache: Dictionary, parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var key := "rb:%.4f:%.4f:%.4f" % [sz.x, sz.y, sz.z]
	var bm: BoxMesh = prim_cache.get(key, null)
	if bm == null:
		bm = BoxMesh.new()
		bm.size = sz
		prim_cache[key] = bm
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func add_sphere(prim_cache: Dictionary, parent: Node3D, rad: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var key := "rs:%.4f" % rad
	var sm: SphereMesh = prim_cache.get(key, null)
	if sm == null:
		sm = SphereMesh.new()
		sm.radius = rad
		sm.height = rad * 2.0
		sm.radial_segments = 12
		sm.rings = 6
		prim_cache[key] = sm
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func add_capsule(prim_cache: Dictionary, parent: Node3D, rad: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var key := "rc:%.4f:%.4f" % [rad, height]
	var cm: CapsuleMesh = prim_cache.get(key, null)
	if cm == null:
		cm = CapsuleMesh.new()
		cm.radius = rad
		cm.height = height
		cm.radial_segments = 10
		cm.rings = 4
		prim_cache[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func add_taper_cyl(prim_cache: Dictionary, parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var key := "ry:%.4f:%.4f:%.4f" % [top_r, bot_r, height]
	var cm: CylinderMesh = prim_cache.get(key, null)
	if cm == null:
		cm = CylinderMesh.new()
		cm.top_radius = top_r
		cm.bottom_radius = bot_r
		cm.height = height
		cm.radial_segments = 10
		prim_cache[key] = cm
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func build_core_aura_awakening(root: Node3D, accent_col: Color) -> Dictionary:
	if root == null:
		return {}
	var aura_root := Node3D.new()
	aura_root.name = "BodyMorphAuraAwakening"
	root.add_child(aura_root)
	var aura_m := RIG_BUILDER.make_aura_mat(accent_col, accent_col.lightened(0.42), 0.44, 1.8, 3.0, 4.6)
	var ring_m := RIG_BUILDER.make_glow_mat(accent_col.lightened(0.18), 2.1, 0.85, 0.0)
	RIG_BUILDER.add_mesh(aura_root, RIG_BUILDER.build_band_ring(0.70, 0.58, 0.035, 0.035, 24), ring_m, Vector3(0.0, -0.82, 0.0))
	RIG_BUILDER.add_mesh(aura_root, RIG_BUILDER.build_band_ring(0.54, 0.46, 0.025, 0.025, 20), aura_m, Vector3(0.0, -0.25, 0.0))
	return {
		"hide_human_body": false,
		"replace_human_visual": false,
		"rig_scale": 1.05,
		"hover_y": 0.0,
		"chains": [],
		"orbiters": [],
		"anim_parts": {},
		"palette": {"rim": accent_col.lightened(0.35)},
		"custom_animate": Callable(),
	}


static func build_body_shared_boxing_gloves(
	body_id: String,
	modular_v3_active: bool,
	left_hand_attach: Node3D,
	right_hand_attach: Node3D
) -> void:
	# Iconic glossy-crimson padded boxing gloves with white lace wrist cuff — SAME shared weapon on all 3 bodies!
	var glove_red := RIG_BUILDER.make_toon_mat(Color(0.88, 0.10, 0.13), Color(1.0, 0.44, 0.36), 0.34, 0.016)
	var cuff_white := RIG_BUILDER.make_toon_mat(Color(0.96, 0.95, 0.92), Color(1.0, 1.0, 0.98), 0.18, 0.012)
	var accent_col := Color(0.24, 0.92, 1.0) if body_id == BODY_MORPH.BODY_AGILE else (Color(1.0, 0.66, 0.14) if body_id == BODY_MORPH.BODY_HEAVY else Color(0.98, 0.80, 0.22))
	var trim_m := RIG_BUILDER.make_metal_mat(accent_col, 0.88, 0.22, Color(-1.0, 0.0, 0.0), 0.0, 0.010)
	var g_scale_vec: Vector3
	if modular_v3_active:
		g_scale_vec = Vector3.ONE * (1.04 if body_id == BODY_MORPH.BODY_AGILE else (0.94 if body_id == BODY_MORPH.BODY_HEAVY else 1.00))
	else:
		g_scale_vec = Vector3(1.18, 0.98, 1.18) if body_id == BODY_MORPH.BODY_AGILE else (Vector3(0.92, 1.20, 0.92) if body_id == BODY_MORPH.BODY_HEAVY else Vector3(1.08, 1.08, 1.08))
	var glove_sphere := SphereMesh.new()
	glove_sphere.radius = 0.118
	glove_sphere.height = 0.236
	glove_sphere.radial_segments = 16
	glove_sphere.rings = 10
	var thumb_sphere := SphereMesh.new()
	thumb_sphere.radius = 0.058
	thumb_sphere.height = 0.116
	thumb_sphere.radial_segments = 12
	thumb_sphere.rings = 8
	var hand_pairs: Array = [[left_hand_attach, 1.0], [right_hand_attach, -1.0]]
	for hp in hand_pairs:
		var hand_sock: Node3D = hp[0] as Node3D
		var inner_side: float = float(hp[1])
		if hand_sock == null:
			continue
		var bg := Node3D.new()
		bg.name = "BodySharedBoxingGlove"
		bg.scale = g_scale_vec
		hand_sock.add_child(bg)
		# Plump iconic rounded boxing mitt dome
		var dome := MeshInstance3D.new()
		dome.mesh = glove_sphere
		dome.material_override = glove_red
		dome.position = Vector3(0.0, 0.028, 0.044)
		dome.scale = Vector3(1.06, 0.96, 1.18)
		bg.add_child(dome)
		# Sculpted padded thumb lobe
		var thumb := MeshInstance3D.new()
		thumb.mesh = thumb_sphere
		thumb.material_override = glove_red
		thumb.position = Vector3(inner_side * 0.088, 0.012, 0.028)
		thumb.scale = Vector3(0.88, 0.88, 1.15)
		bg.add_child(thumb)
		# Crisp white championship wrist cuff + body-accent trim stripe
		RIG_BUILDER.add_cyl(bg, 0.078, 0.070, 0.135, Vector3(0.0, -0.090, -0.004), cuff_white, Vector3.ZERO, 14)
		RIG_BUILDER.add_cyl(bg, 0.084, 0.084, 0.026, Vector3(0.0, -0.056, -0.004), trim_m, Vector3.ZERO, 14)


static func build_body_shared_blade_sword(
	body_id: String,
	modular_v3_active: bool,
	left_hand_attach: Node3D,
	right_hand_attach: Node3D
) -> void:
	# Exact same iconic steel saber/sword GLB wielded across all 3 bodies!
	var wrap_m := RIG_BUILDER.make_toon_mat(Color(0.14, 0.15, 0.20), Color(0.40, 0.45, 0.56), 0.20, 0.011)
	var accent_col := Color(0.24, 0.92, 1.0) if body_id == BODY_MORPH.BODY_AGILE else (Color(1.0, 0.62, 0.14) if body_id == BODY_MORPH.BODY_HEAVY else Color(0.98, 0.34, 0.24))
	var trim_m := RIG_BUILDER.make_metal_mat(accent_col, 0.88, 0.20, Color(-1.0, 0.0, 0.0), 0.0, 0.009)
	if not modular_v3_active:
		for hand_sock: Node3D in [left_hand_attach, right_hand_attach]:
			if hand_sock == null:
				continue
			var sw_tape := Node3D.new()
			sw_tape.name = "BodySharedSwordWristWrap"
			hand_sock.add_child(sw_tape)
			RIG_BUILDER.add_cyl(sw_tape, 0.060, 0.056, 0.11, Vector3(0.0, -0.080, -0.008), wrap_m, Vector3.ZERO, 12)
			RIG_BUILDER.add_cyl(sw_tape, 0.064, 0.064, 0.020, Vector3(0.0, -0.052, -0.008), trim_m, Vector3.ZERO, 12)
	if right_hand_attach != null:
		var sw_root := Node3D.new()
		sw_root.name = "BodySharedBladeSword"
		var sw_scale_vec: Vector3
		if modular_v3_active:
			sw_scale_vec = Vector3.ONE * (1.05 if body_id == BODY_MORPH.BODY_AGILE else (0.94 if body_id == BODY_MORPH.BODY_HEAVY else 1.00))
		else:
			sw_scale_vec = Vector3(1.18, 0.94, 1.12) if body_id == BODY_MORPH.BODY_AGILE else (Vector3(1.06, 1.24, 0.88) if body_id == BODY_MORPH.BODY_HEAVY else Vector3(0.98, 1.00, 0.94))
		sw_root.scale = sw_scale_vec
		right_hand_attach.add_child(sw_root)
		var saber_glb := RIG_BUILDER.instantiate_weapon_glb("res://assets/models/weapons/sword_gryphon_saber.glb", true, Color(0.96, 0.98, 1.0))
		if saber_glb != null:
			saber_glb.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			sw_root.add_child(saber_glb)
		else:
			var steel_m := RIG_BUILDER.make_metal_mat(Color(0.84, 0.88, 0.94), 0.90, 0.18, Color(-1.0, 0.0, 0.0), 0.0, 0.014)
			RIG_BUILDER.add_cyl(sw_root, 0.022, 0.020, 0.34, Vector3(0.0, 0.0, -0.11), wrap_m, Vector3(90.0, 0.0, 0.0), 10)
			RIG_BUILDER.add_cyl(sw_root, 0.062, 0.062, 0.020, Vector3(0.0, 0.0, 0.068), trim_m, Vector3(90.0, 0.0, 0.0), 14)
			RIG_BUILDER.add_mesh(sw_root, RIG_BUILDER.build_blade_mesh(1.32, 0.072, 0.022, 0.055, 10, false), steel_m, Vector3(0.0, 0.0, 0.080))
		# Crisp subtle pommel/guard body-accent collar so the blade pops on both Sky & Neon stages!
		RIG_BUILDER.add_cyl(sw_root, 0.052, 0.052, 0.018, Vector3(0.0, 0.0, 0.062), trim_m, Vector3(90.0, 0.0, 0.0), 14)
