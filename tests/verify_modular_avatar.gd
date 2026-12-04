extends SceneTree

## Headless QA Gate for HeroCraft Modular 3D Avatar Architecture (1812 P0 Standard)
## 1) Self-contained synthetic mannequin + head/wig/garment/preset/115-deg-bend verification (100% portable CI)
## 2) Real CC0 VRoid Blender-sliced pilot .glb verification when external pilot directory is present

const ASSEMBLER_SCRIPT := preload("res://scripts/rig/modular_avatar_assembler.gd")
const PILOT_PARTS_DIR := "C:/dev/emped_videos/modular_avatar_pilot/parts"
const PILOT_PARTS_V2_DIR := "C:/dev/emped_videos/modular_avatar_pilot/parts_v2"

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred("_run_all")


func _step(frames: int = 3) -> void:
	for _i in range(frames):
		await process_frame


func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		push_error("[FAIL] %s (%s)" % [label, detail])
		print("[FAIL] %s (%s)" % [label, detail])


func _make_skinned_box_mesh(skel: Skeleton3D, mesh_name: String, bone_name: String, box_size: Vector3, local_center: Vector3) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var b_idx := skel.find_bone(bone_name)
	var b_global := skel.get_bone_global_rest(b_idx) if b_idx >= 0 else Transform3D.IDENTITY
	var center := b_global.origin + local_center
	var hx := box_size.x * 0.5
	var hy := box_size.y * 0.5
	var hz := box_size.z * 0.5

	var corners := [
		center + Vector3(-hx, -hy, -hz),
		center + Vector3(hx, -hy, -hz),
		center + Vector3(hx, hy, -hz),
		center + Vector3(-hx, hy, -hz),
		center + Vector3(-hx, -hy, hz),
		center + Vector3(hx, -hy, hz),
		center + Vector3(hx, hy, hz),
		center + Vector3(-hx, hy, hz),
	]
	var tris := [
		[0, 1, 2], [0, 2, 3],
		[5, 4, 7], [5, 7, 6],
		[4, 0, 3], [4, 3, 7],
		[1, 5, 6], [1, 6, 2],
		[3, 2, 6], [3, 6, 7],
		[4, 5, 1], [4, 1, 0],
	]
	var bones := PackedInt32Array([maxi(b_idx, 0), 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])

	for tri in tris:
		var p0: Vector3 = corners[tri[0]]
		var p1: Vector3 = corners[tri[1]]
		var p2: Vector3 = corners[tri[2]]
		var n := (p1 - p0).cross(p2 - p0).normalized()
		for vi in tri:
			st.set_normal(n)
			st.set_uv(Vector2(0.5, 0.5))
			st.set_bones(bones)
			st.set_weights(weights)
			st.add_vertex(corners[vi])

	var arr_mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = arr_mesh

	var skin := Skin.new()
	for i in range(skel.get_bone_count()):
		skin.add_named_bind(skel.get_bone_name(i), skel.get_bone_global_rest(i).affine_inverse())
	mi.skin = skin
	return mi


func _build_synthetic_mannequin() -> Node3D:
	var holder := Node3D.new()
	holder.name = "SyntheticMannequin"

	var skel := Skeleton3D.new()
	skel.name = "Skeleton3D"
	holder.add_child(skel)

	var defs := [
		["J_Bip_C_Hips", "", Vector3(0.0, 0.92, 0.0)],
		["J_Bip_C_Spine", "J_Bip_C_Hips", Vector3(0.0, 0.12, 0.0)],
		["J_Bip_C_UpperChest", "J_Bip_C_Spine", Vector3(0.0, 0.20, 0.0)],
		["J_Bip_C_Neck", "J_Bip_C_UpperChest", Vector3(0.0, 0.10, 0.0)],
		["J_Bip_C_Head", "J_Bip_C_Neck", Vector3(0.0, 0.04, 0.0)],
		["J_Bip_L_UpperArm", "J_Bip_C_UpperChest", Vector3(-0.16, 0.06, 0.0)],
		["J_Bip_L_LowerArm", "J_Bip_L_UpperArm", Vector3(-0.24, 0.0, 0.0)],
		["J_Bip_L_Hand", "J_Bip_L_LowerArm", Vector3(-0.22, 0.0, 0.0)],
		["J_Bip_R_UpperArm", "J_Bip_C_UpperChest", Vector3(0.16, 0.06, 0.0)],
		["J_Bip_R_LowerArm", "J_Bip_R_UpperArm", Vector3(0.24, 0.0, 0.0)],
		["J_Bip_R_Hand", "J_Bip_R_LowerArm", Vector3(0.22, 0.0, 0.0)],
		["J_Bip_L_UpperLeg", "J_Bip_C_Hips", Vector3(-0.09, -0.04, 0.0)],
		["J_Bip_L_LowerLeg", "J_Bip_L_UpperLeg", Vector3(0.0, -0.40, 0.0)],
		["J_Bip_L_Foot", "J_Bip_L_LowerLeg", Vector3(0.0, -0.40, 0.0)],
		["J_Bip_R_UpperLeg", "J_Bip_C_Hips", Vector3(0.09, -0.04, 0.0)],
		["J_Bip_R_LowerLeg", "J_Bip_R_UpperLeg", Vector3(0.0, -0.40, 0.0)],
		["J_Bip_R_Foot", "J_Bip_R_LowerLeg", Vector3(0.0, -0.40, 0.0)],
	]

	for d in defs:
		var b_idx := skel.add_bone(d[0])
		if not String(d[1]).is_empty():
			skel.set_bone_parent(b_idx, skel.find_bone(d[1]))
		skel.set_bone_rest(b_idx, Transform3D(Basis.IDENTITY, d[2]))
	skel.reset_bone_poses()

	var submeshes := [
		["mannequin_neck", "J_Bip_C_Neck", Vector3(0.08, 0.08, 0.08)],
		["mannequin_torso", "J_Bip_C_UpperChest", Vector3(0.26, 0.34, 0.16)],
		["mannequin_upper_arms", "J_Bip_L_UpperArm", Vector3(0.22, 0.08, 0.08)],
		["mannequin_forearms", "J_Bip_L_LowerArm", Vector3(0.22, 0.07, 0.07)],
		["mannequin_hands", "J_Bip_L_Hand", Vector3(0.08, 0.04, 0.08)],
		["mannequin_thighs", "J_Bip_L_UpperLeg", Vector3(0.11, 0.36, 0.11)],
		["mannequin_calves", "J_Bip_L_LowerLeg", Vector3(0.09, 0.36, 0.09)],
		["mannequin_feet", "J_Bip_L_Foot", Vector3(0.09, 0.07, 0.18)],
	]
	for sm in submeshes:
		var mi := _make_skinned_box_mesh(skel, sm[0], sm[1], sm[2], Vector3.ZERO)
		skel.add_child(mi)
		mi.skeleton = NodePath("..")

	return holder


func _build_synthetic_part_pack(ref_skel: Skeleton3D, part_name: String, bone_list: Array) -> Node3D:
	var pack := Node3D.new()
	pack.name = part_name
	var dup_skel := Skeleton3D.new()
	dup_skel.name = "PartSkeleton"
	pack.add_child(dup_skel)
	for i in range(ref_skel.get_bone_count()):
		dup_skel.add_bone(ref_skel.get_bone_name(i))
		dup_skel.set_bone_parent(i, ref_skel.get_bone_parent(i))
		dup_skel.set_bone_rest(i, ref_skel.get_bone_rest(i))
	dup_skel.reset_bone_poses()

	var idx := 0
	for b_name in bone_list:
		var mi := _make_skinned_box_mesh(dup_skel, "%s_sub_%d" % [part_name, idx], String(b_name), Vector3(0.18, 0.18, 0.18), Vector3.ZERO)
		dup_skel.add_child(mi)
		mi.skeleton = NodePath("..")
		idx += 1
	return pack


func _build_rigid_mesh_node(node_name: String, sz: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	return mi


func _build_exact_tri_garment_pack(ref_skel: Skeleton3D, part_name: String, bone_name: String, tri_count: int) -> Node3D:
	var pack := Node3D.new()
	pack.name = part_name
	var dup_skel := Skeleton3D.new()
	dup_skel.name = "PartSkeleton"
	pack.add_child(dup_skel)
	for i in range(ref_skel.get_bone_count()):
		dup_skel.add_bone(ref_skel.get_bone_name(i))
		dup_skel.set_bone_parent(i, ref_skel.get_bone_parent(i))
		dup_skel.set_bone_rest(i, ref_skel.get_bone_rest(i))
	dup_skel.reset_bone_poses()

	var b_idx := maxi(dup_skel.find_bone(bone_name), 0)
	var verts := PackedVector3Array([
		Vector3(0.0, 1.0, 0.0),
		Vector3(0.04, 1.0, 0.0),
		Vector3(0.0, 1.04, 0.0),
	])
	var norms := PackedVector3Array([Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD])
	var uvs := PackedVector2Array([Vector2.ZERO, Vector2(1.0, 0.0), Vector2(0.0, 1.0)])
	var bones := PackedInt32Array([
		b_idx, 0, 0, 0,
		b_idx, 0, 0, 0,
		b_idx, 0, 0, 0,
	])
	var weights := PackedFloat32Array([
		1.0, 0.0, 0.0, 0.0,
		1.0, 0.0, 0.0, 0.0,
		1.0, 0.0, 0.0, 0.0,
	])
	var indices := PackedInt32Array()
	indices.resize(maxi(1, tri_count) * 3)
	for ti in range(maxi(1, tri_count)):
		var base_i := ti * 3
		indices[base_i] = 0
		indices[base_i + 1] = 1
		indices[base_i + 2] = 2

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices

	var arr_mesh := ArrayMesh.new()
	arr_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var mi := MeshInstance3D.new()
	mi.name = "%s_mesh" % part_name
	mi.mesh = arr_mesh
	var skin := Skin.new()
	for i in range(dup_skel.get_bone_count()):
		skin.add_named_bind(dup_skel.get_bone_name(i), dup_skel.get_bone_global_rest(i).affine_inverse())
	mi.skin = skin
	dup_skel.add_child(mi)
	mi.skeleton = NodePath("..")
	return pack


func _run_synthetic_suite() -> void:
	print("=== [1/2] Synthetic Modular Avatar Verification ===")
	var assembler: Node3D = ASSEMBLER_SCRIPT.new()
	root.add_child(assembler)
	await _step(2)

	var mannequin := _build_synthetic_mannequin()
	var ok_load: bool = assembler.setup_mannequin_from_node(mannequin)
	_assert(ok_load, "mannequin_loaded_cleanly")
	_assert(
		int(assembler.get_registered_body_region_count()) == 6,
		"six_body_region_masks_registered",
		"count=%d" % int(assembler.get_registered_body_region_count())
	)
	_assert(
		assembler.get_head_wig_socket() != null and assembler.get_head_wig_socket().name == "Head_Wig_Socket",
		"head_wig_socket_auto_created"
	)

	var skel: Skeleton3D = assembler.get_skeleton()

	# 2. Swap 2 heads (skinned human head vs rigid helmet head)
	var head_human := _build_synthetic_part_pack(skel, "head_human", ["J_Bip_C_Head"])
	_assert(bool(assembler.swap_head(head_human, "skinned")), "swap_head_human_skinned")
	_assert(assembler.get_head_wig_socket() != null, "wig_socket_preserved_after_skinned_head")

	var head_helmet := _build_rigid_mesh_node("head_helmet", Vector3(0.22, 0.24, 0.24))
	_assert(bool(assembler.swap_head(head_helmet, "rigid")), "swap_head_helmet_rigid")
	_assert(assembler.get_head_wig_socket() != null, "wig_socket_preserved_after_rigid_head")

	_assert(bool(assembler.swap_head(_build_synthetic_part_pack(skel, "head_human_v2", ["J_Bip_C_Head"]), "skinned")), "swap_head_back_to_human")

	# 3. Swap 2 wigs on Head_Wig_Socket
	var wig_short := _build_rigid_mesh_node("wig_short", Vector3(0.24, 0.16, 0.24))
	_assert(bool(assembler.swap_wig(wig_short)), "swap_wig_short")
	await _step(2)
	_assert(wig_short.get_parent() == assembler.get_wig_mount_pivot(), "wig_short_mounted_on_crown_socket")

	var wig_bob := _build_rigid_mesh_node("wig_bob", Vector3(0.26, 0.22, 0.25))
	_assert(bool(assembler.swap_wig(wig_bob, Vector3(0.0, 0.005, 0.0))), "swap_wig_bob")
	await _step(2)
	_assert(not is_instance_valid(wig_short), "previous_wig_freed_on_swap")
	_assert(wig_bob.get_parent() == assembler.get_wig_mount_pivot(), "wig_bob_mounted_on_crown_socket")

	# 4. Bone-shared garments + BodyRegionMask occlusion & restoration
	var short_training := _build_synthetic_part_pack(skel, "outfit_short_training", ["J_Bip_C_UpperChest", "J_Bip_C_Hips"])
	var res_short: Dictionary = assembler.equip_garment(
		ASSEMBLER_SCRIPT.GarmentSlot.TOP,
		short_training,
		ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER
	)
	_assert(bool(res_short.get("ok", false)), "equip_short_training_top")
	_assert(not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER)), "torso_hidden_under_short_training")
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "forearms_visible_in_short_training")
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES)), "calves_visible_in_short_training")

	var full_hoodie_mask: int = (
		ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER
		| ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS
		| ASSEMBLER_SCRIPT.BodyRegionMask.CALVES
		| ASSEMBLER_SCRIPT.BodyRegionMask.FEET
	)
	var hoodie_set := _build_synthetic_part_pack(
		skel,
		"outfit_hoodie_full",
		["J_Bip_C_UpperChest", "J_Bip_L_LowerArm", "J_Bip_L_LowerLeg", "J_Bip_L_Foot"]
	)
	var res_hoodie: Dictionary = assembler.equip_garment(
		ASSEMBLER_SCRIPT.GarmentSlot.COAT,
		hoodie_set,
		full_hoodie_mask
	)
	_assert(bool(res_hoodie.get("ok", false)), "equip_full_hoodie_set")
	_assert(not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "forearms_hidden_under_long_hoodie")
	_assert(not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES)), "calves_hidden_under_long_pants")

	var val_hoodie: Dictionary = assembler.validate_assembly()
	_assert(
		bool(val_hoodie.get("all_garments_shared_skeleton", false)),
		"all_garments_bound_to_parent_skeleton_nodepath_dotdot",
		str(val_hoodie)
	)

	# 5. Switch across 3 body presets (AGILE, BALANCED, HEAVY) while preserving shared rig & sockets
	for preset in [
		ASSEMBLER_SCRIPT.BodyPreset.AGILE,
		ASSEMBLER_SCRIPT.BodyPreset.HEAVY,
		ASSEMBLER_SCRIPT.BodyPreset.BALANCED,
	]:
		var p_res: Dictionary = assembler.apply_body_preset(preset)
		_assert(bool(p_res.get("ok", false)), "body_preset_applied_%d" % int(preset))
		var v_preset: Dictionary = assembler.validate_assembly()
		_assert(bool(v_preset.get("ok", false)), "assembly_valid_after_preset_%d" % int(preset), str(v_preset.get("errors", [])))

	# 6. Apply 115-deg elbow / 95-deg knee bend pose -> verify bone rotation + hidden inner forearm/calf (0% clipping)
	var pre_elbow_q: Quaternion = skel.get_bone_pose_rotation(skel.find_bone("J_Bip_L_LowerArm"))
	assembler.apply_test_bend_pose(115.0, 95.0)
	await _step(2)
	var post_elbow_q: Quaternion = skel.get_bone_pose_rotation(skel.find_bone("J_Bip_L_LowerArm"))
	var angle_diff := rad_to_deg(pre_elbow_q.angle_to(post_elbow_q))
	_assert(angle_diff > 60.0, "elbow_115_deg_bend_applied_to_shared_skeleton", "angle_diff=%.2f" % angle_diff)
	_assert(
		not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS))
		and not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES)),
		"occluded_forearms_and_calves_remain_hidden_during_115_deg_bend"
	)

	# Unequip restoration check
	assembler.unequip_garment(ASSEMBLER_SCRIPT.GarmentSlot.COAT)
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "forearms_restored_on_hoodie_unequip")
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES)), "calves_restored_on_hoodie_unequip")
	assembler.unequip_garment(ASSEMBLER_SCRIPT.GarmentSlot.TOP)
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER)), "torso_restored_on_all_unequip")

	# 7. PC Native Forward+ Triangle Budget Gate (15K~45K recommended, 65K hard cap, <1500 lowpoly reject)
	_assert(ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS == 65000, "pc_native_max_assembled_tris_is_65000", "max=%d" % ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS)
	_assert(
		ASSEMBLER_SCRIPT.RECOMMENDED_PC_MIN_TRIS == 15000
		and ASSEMBLER_SCRIPT.RECOMMENDED_PC_MAX_TRIS == 45000
		and ASSEMBLER_SCRIPT.TARGET_MIN_TRIS == 8500,
		"pc_native_recommended_15k_to_45k_and_backward_8500_min_preserved"
	)
	var base_vis_tris: int = assembler.get_visible_triangle_count()
	_assert(base_vis_tris > 0 and base_vis_tris <= ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS, "synthetic_triangle_budget_ok", "tris=%d" % base_vis_tris)

	var lowpoly_val: Dictionary = assembler.validate_assembly(true)
	_assert(
		not bool(lowpoly_val.get("budget_ok", true))
		and str(lowpoly_val.get("errors", [])).contains("LOWPOLY_PRIMITIVE_REJECTED"),
		"lowpoly_under_1500_tris_rejected_when_enforced",
		str(lowpoly_val.get("errors", []))
	)

	var pack_25k := _build_exact_tri_garment_pack(skel, "pc_high_detail_25k", "J_Bip_C_UpperChest", 25000 - base_vis_tris)
	var eq_25k: Dictionary = assembler.equip_garment(ASSEMBLER_SCRIPT.GarmentSlot.TOP, pack_25k, ASSEMBLER_SCRIPT.BodyRegionMask.NONE)
	_assert(bool(eq_25k.get("ok", false)), "equip_25000_tri_pc_native_garment")
	var val_25k: Dictionary = assembler.validate_assembly(true)
	_assert(
		int(val_25k.get("visible_triangles", 0)) == 25000
		and bool(val_25k.get("budget_ok", false)) == true
		and bool(val_25k.get("within_recommended_pc_band", false)) == true
		and bool(val_25k.get("ok", false)) == true,
		"assembled_25000_tri_avatar_passes_pc_budget_ok",
		str(val_25k)
	)

	var pack_70k := _build_exact_tri_garment_pack(skel, "pc_overbudget_70k", "J_Bip_C_UpperChest", 70000 - base_vis_tris)
	var eq_70k: Dictionary = assembler.equip_garment(ASSEMBLER_SCRIPT.GarmentSlot.TOP, pack_70k, ASSEMBLER_SCRIPT.BodyRegionMask.NONE)
	_assert(bool(eq_70k.get("ok", false)), "equip_70000_tri_overbudget_garment")
	var val_70k: Dictionary = assembler.validate_assembly(true)
	_assert(
		int(val_70k.get("visible_triangles", 0)) == 70000
		and bool(val_70k.get("budget_ok", true)) == false
		and not bool(val_70k.get("ok", true))
		and str(val_70k.get("errors", [])).contains("TRIANGLE_BUDGET_EXCEEDED"),
		"assembled_70000_tri_avatar_triggers_triangle_budget_exceeded",
		str(val_70k.get("errors", []))
	)
	assembler.unequip_garment(ASSEMBLER_SCRIPT.GarmentSlot.TOP)

	assembler.queue_free()
	await _step(2)


func _run_real_cc0_pilot_suite_if_present() -> void:
	var mannequin_glb := "%s/mannequin_male_base.glb" % PILOT_PARTS_DIR
	if not FileAccess.file_exists(mannequin_glb):
		print("[INFO] External pilot GLB folder not present on this machine; skipping optional CC0 pilot check.")
		return

	print("=== [2/2] Real CC0 VRoid Blender-Sliced Pilot GLB Verification ===")
	var assembler: Node3D = ASSEMBLER_SCRIPT.new()
	root.add_child(assembler)
	await _step(2)

	_assert(bool(assembler.load_mannequin_from_glb(mannequin_glb)), "pilot_mannequin_glb_loaded")
	_assert(
		int(assembler.get_registered_body_region_count()) == 6,
		"pilot_mannequin_has_all_6_body_regions",
		"count=%d" % int(assembler.get_registered_body_region_count())
	)

	var head_01 := "%s/head_01_anime_human.glb" % PILOT_PARTS_DIR
	var head_02 := "%s/head_02_visor_helmet.glb" % PILOT_PARTS_DIR
	var wig_01 := "%s/wig_01_layered_short.glb" % PILOT_PARTS_DIR
	var wig_02 := "%s/wig_02_twist_bob.glb" % PILOT_PARTS_DIR
	var outfit_01 := "%s/outfit_01_hoodie_set.glb" % PILOT_PARTS_DIR
	var outfit_02 := "%s/outfit_02_short_training_set.glb" % PILOT_PARTS_DIR

	_assert(bool(assembler.swap_head(head_01, "skinned")), "pilot_swap_head_01_anime_human")
	_assert(bool(assembler.swap_wig(wig_01)), "pilot_swap_wig_01_layered_short")

	var hoodie_mask: int = (
		ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER
		| ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS
		| ASSEMBLER_SCRIPT.BodyRegionMask.CALVES
		| ASSEMBLER_SCRIPT.BodyRegionMask.FEET
	)
	var eq1: Dictionary = assembler.equip_garment(ASSEMBLER_SCRIPT.GarmentSlot.COAT, outfit_01, hoodie_mask)
	_assert(bool(eq1.get("ok", false)), "pilot_equip_outfit_01_hoodie_set", str(eq1))

	var val1: Dictionary = assembler.validate_assembly()
	var tris1 := int(val1.get("visible_triangles", 0))
	print("[INFO] Pilot Combo #1 (Mannequin + Head01 + Wig01 + HoodieSet) visible_tris=%d loaded_tris=%d" % [
		tris1,
		int(val1.get("total_loaded_triangles", 0)),
	])
	_assert(bool(val1.get("ok", false)), "pilot_combo1_validate_assembly_ok", str(val1))
	_assert(
		tris1 >= ASSEMBLER_SCRIPT.TARGET_MIN_TRIS and tris1 <= ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS,
		"pilot_combo1_within_8500_to_65000_pc_budget",
		"visible_tris=%d" % tris1
	)

	assembler.apply_test_bend_pose(115.0, 95.0)
	await _step(2)
	_assert(not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "pilot_hoodie_hides_forearms_at_115_deg")

	assembler.unequip_garment(ASSEMBLER_SCRIPT.GarmentSlot.COAT)
	var short_mask: int = (
		ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER
		| ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS
		| ASSEMBLER_SCRIPT.BodyRegionMask.FEET
	)
	var eq2: Dictionary = assembler.equip_garment(ASSEMBLER_SCRIPT.GarmentSlot.TOP, outfit_02, short_mask)
	_assert(bool(eq2.get("ok", false)), "pilot_equip_outfit_02_short_training", str(eq2))
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "pilot_short_training_exposes_forearms")
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES)), "pilot_short_training_exposes_calves")

	_assert(bool(assembler.swap_wig(wig_02)), "pilot_swap_wig_02_twist_bob")
	_assert(bool(assembler.swap_head(head_02, "skinned")), "pilot_swap_head_02_visor_helmet")
	var val2: Dictionary = assembler.validate_assembly()
	_assert(bool(val2.get("ok", false)), "pilot_combo2_validate_assembly_ok", str(val2))

	assembler.queue_free()
	await _step(2)


func _run_real_cc0_pilot_v2_suite_if_present() -> void:
	var male_glb := "%s/mannequin_male_base.glb" % PILOT_PARTS_V2_DIR
	var female_glb := "%s/mannequin_female_base.glb" % PILOT_PARTS_V2_DIR
	if not FileAccess.file_exists(male_glb):
		print("[INFO] External pilot parts_v2 folder not present on this machine; skipping optional v2 pilot check.")
		return

	print("=== [3/3] Phase 2 Dual Mannequin (Male & Female <=4,900 tris) & Parts_v2 Verification ===")
	var assembler: Node3D = ASSEMBLER_SCRIPT.new()
	root.add_child(assembler)
	await _step(2)

	# 1. Male Mannequin <= 4,900 tris + 6 regions
	_assert(bool(assembler.load_mannequin_from_glb(male_glb)), "v2_male_mannequin_loaded")
	_assert(int(assembler.get_registered_body_region_count()) == 6, "v2_male_mannequin_has_6_regions")
	var male_base_tris: int = assembler.get_visible_triangle_count()
	_assert(male_base_tris >= 3000 and male_base_tris <= 4900, "v2_male_mannequin_within_3000_4900_tris", "tris=%d" % male_base_tris)

	var head_01 := "%s/head_01_anime_human.glb" % PILOT_PARTS_V2_DIR
	var head_02 := "%s/head_02_visor_helmet.glb" % PILOT_PARTS_V2_DIR
	var head_f01 := "%s/head_female_01_anime.glb" % PILOT_PARTS_V2_DIR
	var wig_01 := "%s/wig_01_layered_short.glb" % PILOT_PARTS_V2_DIR
	var wig_02 := "%s/wig_02_twist_bob.glb" % PILOT_PARTS_V2_DIR
	var outfit_01 := "%s/outfit_01_hoodie_set.glb" % PILOT_PARTS_V2_DIR
	var outfit_02 := "%s/outfit_02_short_training_set.glb" % PILOT_PARTS_V2_DIR

	_assert(bool(assembler.swap_head(head_01, "skinned")), "v2_swap_head_01")
	_assert(bool(assembler.swap_wig(wig_01)), "v2_swap_wig_01")

	var hoodie_mask: int = (
		ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER
		| ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS
		| ASSEMBLER_SCRIPT.BodyRegionMask.CALVES
		| ASSEMBLER_SCRIPT.BodyRegionMask.FEET
	)
	var eq1: Dictionary = assembler.equip_garment(ASSEMBLER_SCRIPT.GarmentSlot.COAT, outfit_01, hoodie_mask)
	_assert(bool(eq1.get("ok", false)), "v2_equip_outfit_01", str(eq1))
	var val1: Dictionary = assembler.validate_assembly()
	var c1_tris := int(val1.get("visible_triangles", 0))
	_assert(bool(val1.get("ok", false)), "v2_combo1_validate_ok", str(val1))
	_assert(c1_tris >= ASSEMBLER_SCRIPT.TARGET_MIN_TRIS and c1_tris <= ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS, "v2_combo1_budget_ok", "tris=%d" % c1_tris)

	# Forward 115-deg elbow bend + relaxed A-pose smoke check
	assembler.apply_relaxed_apose()
	await _step(1)
	assembler.apply_test_bend_pose(115.0, 95.0)
	await _step(2)
	_assert(not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "v2_hoodie_hides_forearms_at_115_deg")

	# Short training set + Wig 2 bob + Visor helmet swap
	assembler.unequip_garment(ASSEMBLER_SCRIPT.GarmentSlot.COAT)
	var short_mask: int = (
		ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER
		| ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS
		| ASSEMBLER_SCRIPT.BodyRegionMask.FEET
	)
	var eq2: Dictionary = assembler.equip_garment(ASSEMBLER_SCRIPT.GarmentSlot.TOP, outfit_02, short_mask)
	_assert(bool(eq2.get("ok", false)), "v2_equip_outfit_02", str(eq2))
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "v2_short_training_exposes_forearms")
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES)), "v2_short_training_exposes_calves")
	_assert(bool(assembler.swap_wig(wig_02)), "v2_swap_wig_02_bob")
	_assert(bool(assembler.swap_head(head_02, "skinned")), "v2_swap_head_02_visor_helmet")
	_assert(bool(assembler.validate_assembly().get("ok", false)), "v2_visor_combo_validate_ok")

	# 2. Female Mannequin <= 4,900 tris + 6 regions + Female Head & Wig2
	_assert(FileAccess.file_exists(female_glb), "v2_female_mannequin_file_exists")
	_assert(bool(assembler.load_mannequin_from_glb(female_glb)), "v2_female_mannequin_loaded")
	_assert(int(assembler.get_registered_body_region_count()) == 6, "v2_female_mannequin_has_6_regions")
	var fem_base_tris: int = assembler.get_visible_triangle_count()
	_assert(fem_base_tris >= 3000 and fem_base_tris <= 4900, "v2_female_mannequin_within_3000_4900_tris", "tris=%d" % fem_base_tris)
	_assert(bool(assembler.swap_head(head_f01, "skinned")), "v2_swap_head_female_01")
	_assert(bool(assembler.swap_wig(wig_02)), "v2_female_swap_wig_02")
	var val_f: Dictionary = assembler.validate_assembly()
	_assert(bool(val_f.get("ok", false)), "v2_female_assembly_validate_ok", str(val_f))

	assembler.queue_free()
	await _step(2)


func _run_production_female_v3_and_mixamo_suite() -> void:
	print("=== [4/4] Production Female Mannequin v3 (res://assets/models/modular/) & Mixamo Mocap Gate ===")
	var assembler: Node3D = ASSEMBLER_SCRIPT.new()
	root.add_child(assembler)
	await _step(2)

	# 1. Load Female Mannequin v3 and assert density, limb floors, bone counts & silhouette
	_assert(
		FileAccess.file_exists(ASSEMBLER_SCRIPT.MODULAR_FEMALE_MANNEQUIN_GLB),
		"v3_female_mannequin_asset_exists",
		ASSEMBLER_SCRIPT.MODULAR_FEMALE_MANNEQUIN_GLB
	)
	_assert(
		bool(assembler.load_mannequin_from_glb(ASSEMBLER_SCRIPT.MODULAR_FEMALE_MANNEQUIN_GLB)),
		"v3_female_mannequin_loaded"
	)
	_assert(
		int(assembler.get_registered_body_region_count()) == 6,
		"v3_female_mannequin_has_all_6_body_regions",
		"count=%d" % int(assembler.get_registered_body_region_count())
	)

	var fem_tris: int = assembler.get_visible_triangle_count()
	var fem_verts: int = assembler.get_mannequin_vertex_count()
	_assert(
		fem_tris >= ASSEMBLER_SCRIPT.MANNEQUIN_MIN_TRIS and fem_tris <= ASSEMBLER_SCRIPT.MANNEQUIN_MAX_TRIS,
		"v3_female_mannequin_tris_within_4000_to_22000",
		"tris=%d" % fem_tris
	)
	_assert(
		fem_verts >= 3500,
		"v3_female_mannequin_vertices_clear_3500_gate",
		"verts=%d" % fem_verts
	)

	var sub_tris: Dictionary = assembler.get_mannequin_submesh_triangle_counts()
	var upper_arm_tris := int(sub_tris.get("mannequin_upper_arms", 0))
	var forearm_tris := int(sub_tris.get("mannequin_forearms", 0))
	var hand_tris := int(sub_tris.get("mannequin_hands", 0))
	_assert(
		upper_arm_tris >= ASSEMBLER_SCRIPT.UPPER_ARMS_MIN_TRIS,
		"v3_female_upper_arms_above_450_tris_floor",
		"upper_arms_tris=%d" % upper_arm_tris
	)
	_assert(
		forearm_tris >= ASSEMBLER_SCRIPT.FOREARMS_MIN_TRIS,
		"v3_female_forearms_above_350_tris_floor",
		"forearms_tris=%d" % forearm_tris
	)
	_assert(
		hand_tris >= 950,
		"v3_female_5finger_hands_above_950_tris_floor",
		"hands_tris=%d" % hand_tris
	)

	var finger_info: Dictionary = assembler.get_finger_bone_counts()
	_assert(
		int(finger_info.get("total_bones", 0)) >= 52 and int(finger_info.get("total_bones", 0)) <= 64,
		"v3_female_skeleton_clean_humanoid_bone_count",
		str(finger_info)
	)
	_assert(
		int(finger_info.get("left", 0)) >= 15 and int(finger_info.get("right", 0)) >= 15,
		"v3_female_skeleton_has_30_five_finger_joints",
		str(finger_info)
	)

	# 2. Silhouette & alignment checks (+Z forward, grounded feet, zero boxy shoulder overhang)
	var sil_rest: Dictionary = assembler.compute_posed_silhouette_metrics()
	_assert(
		float(sil_rest.get("forward_z_sign", 0.0)) > 0.0,
		"v3_female_mannequin_faces_plus_z_forward",
		str(sil_rest)
	)
	_assert(
		absf(float(sil_rest.get("rest_min_y", 1.0))) <= 0.035,
		"v3_female_feet_grounded_at_y_zero",
		"min_y=%.4f" % float(sil_rest.get("rest_min_y", 1.0))
	)
	_assert(
		float(sil_rest.get("shoulder_overhang_m", 1.0)) <= 0.025,
		"v3_female_fitted_top_zero_boxy_shoulder_overhang",
		"overhang=%.4fm" % float(sil_rest.get("shoulder_overhang_m", 1.0))
	)

	# 3. Assemble Female Head + Tapered Bob Wig -> verify 8,500..65,000 PC budget
	_assert(bool(assembler.swap_head(ASSEMBLER_SCRIPT.MODULAR_FEMALE_HEAD_01_GLB, "skinned")), "v3_female_swap_head_01")
	_assert(bool(assembler.swap_wig(ASSEMBLER_SCRIPT.MODULAR_WIG_02_BOB_GLB)), "v3_female_swap_tapered_bob_wig")
	var val_bare: Dictionary = assembler.validate_assembly()
	var bare_tris := int(val_bare.get("visible_triangles", 0))
	_assert(bool(val_bare.get("ok", false)), "v3_female_bare_validate_ok", str(val_bare))
	_assert(
		bare_tris >= ASSEMBLER_SCRIPT.TARGET_MIN_TRIS and bare_tris <= ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS,
		"v3_female_bare_within_8500_65000_pc_budget",
		"tris=%d" % bare_tris
	)

	# 4. Equip Female Athletic Outfit + BodyRegionMask clipping occlusion + 115-deg bend check
	var athletic_mask: int = (
		ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS
		| ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER
		| ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS
		| ASSEMBLER_SCRIPT.BodyRegionMask.FEET
	)
	var eq_out: Dictionary = assembler.equip_garment(
		ASSEMBLER_SCRIPT.GarmentSlot.TOP,
		ASSEMBLER_SCRIPT.MODULAR_FEMALE_OUTFIT_01_GLB,
		athletic_mask
	)
	_assert(bool(eq_out.get("ok", false)), "v3_female_equip_athletic_outfit", str(eq_out))
	_assert(not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS)), "v3_outfit_occludes_inner_upper_arms")
	_assert(not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER)), "v3_outfit_occludes_inner_torso")
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)), "v3_short_sleeve_exposes_forearms")
	_assert(bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES)), "v3_shorts_expose_calves")

	var val_out: Dictionary = assembler.validate_assembly()
	var out_tris := int(val_out.get("visible_triangles", 0))
	_assert(bool(val_out.get("ok", false)), "v3_female_outfitted_validate_ok", str(val_out))
	_assert(
		out_tris >= ASSEMBLER_SCRIPT.TARGET_MIN_TRIS and out_tris <= ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS,
		"v3_female_outfitted_within_8500_65000_pc_budget",
		"tris=%d" % out_tris
	)

	assembler.apply_test_bend_pose(115.0, 95.0)
	await _step(2)
	_assert(
		not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS))
		and not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS)),
		"v3_occluded_regions_stay_hidden_at_115_elbow_95_knee_bend"
	)

	# 5. Mount Mixamo Core Combat GLB & verify Lead_Jab + Roundhouse_Kick playback on Female Mannequin v3
	if FileAccess.file_exists(ASSEMBLER_SCRIPT.MIXAMO_CORE_COMBAT_GLB):
		var mounted_clips: int = assembler.mount_mixamo_animation_library(ASSEMBLER_SCRIPT.MIXAMO_CORE_COMBAT_GLB, "mixamo")
		_assert(mounted_clips >= 15, "v3_female_mounted_15_mixamo_core_clips", "mounted=%d" % mounted_clips)

		_assert(bool(assembler.play_animation("mixamo/Lead_Jab", 0.50)), "v3_female_play_mixamo_lead_jab")
		var jab_sil: Dictionary = assembler.compute_posed_silhouette_metrics()
		var jab_hand_l: Vector3 = jab_sil.get("left_hand_pose", Vector3.ZERO)
		var jab_hips: Vector3 = jab_sil.get("hips_pose", Vector3.ZERO)
		_assert(
			(jab_hand_l.z - jab_hips.z) >= 0.45,
			"v3_female_lead_jab_extends_left_fist_forward_plus_z",
			"reach_z=%.3fm" % (jab_hand_l.z - jab_hips.z)
		)

		_assert(bool(assembler.play_animation("mixamo/Roundhouse_Kick", 1.07)), "v3_female_play_mixamo_roundhouse_kick")
		var kick_sil: Dictionary = assembler.compute_posed_silhouette_metrics()
		var kick_foot_r: Vector3 = kick_sil.get("right_foot_pose", Vector3.ZERO)
		var kick_hips: Vector3 = kick_sil.get("hips_pose", Vector3.ZERO)
		_assert(
			(kick_foot_r.z - kick_hips.z) >= 0.45 and kick_foot_r.y >= 0.85,
			"v3_female_roundhouse_kick_extends_right_foot_high_plus_z",
			"foot_r=%s hips=%s" % [str(kick_foot_r), str(kick_hips)]
		)

	var toon_applied: int = assembler.apply_toon_lookdev_materials()
	_assert(toon_applied >= 4, "v3_female_toon_lookdev_materials_applied", "applied=%d" % toon_applied)

	assembler.queue_free()
	await _step(2)


func _run_production_male_v32_and_variant_02_pc_gate() -> void:
	print("=== [5/5] Production Male v3.2 & Variant 02 PC High-Detail (15,000..45,000 tris) Gate ===")
	_assert(
		ASSEMBLER_SCRIPT.MANNEQUIN_MIN_TRIS == 4000 and ASSEMBLER_SCRIPT.MANNEQUIN_MAX_TRIS == 22000,
		"v32_mannequin_budget_constants_4000_to_22000",
		"min=%d max=%d" % [ASSEMBLER_SCRIPT.MANNEQUIN_MIN_TRIS, ASSEMBLER_SCRIPT.MANNEQUIN_MAX_TRIS]
	)

	var assembler: Node3D = ASSEMBLER_SCRIPT.new()
	root.add_child(assembler)
	await _step(2)

	# 1. Male Mannequin v3.2 density, limb floors, 30 finger joints, +Z orientation & grounded feet
	_assert(
		FileAccess.file_exists(ASSEMBLER_SCRIPT.MODULAR_MALE_MANNEQUIN_GLB),
		"v32_male_mannequin_asset_exists",
		ASSEMBLER_SCRIPT.MODULAR_MALE_MANNEQUIN_GLB
	)
	_assert(
		bool(assembler.load_mannequin_from_glb(ASSEMBLER_SCRIPT.MODULAR_MALE_MANNEQUIN_GLB)),
		"v32_male_mannequin_loaded"
	)
	_assert(
		int(assembler.get_registered_body_region_count()) == 6,
		"v32_male_mannequin_has_all_6_body_regions",
		"count=%d" % int(assembler.get_registered_body_region_count())
	)

	var male_tris: int = assembler.get_visible_triangle_count()
	var male_verts: int = assembler.get_mannequin_vertex_count()
	_assert(
		male_tris >= ASSEMBLER_SCRIPT.MANNEQUIN_MIN_TRIS and male_tris <= ASSEMBLER_SCRIPT.MANNEQUIN_MAX_TRIS,
		"v32_male_mannequin_tris_within_4000_to_22000",
		"tris=%d" % male_tris
	)
	_assert(male_verts >= 3500, "v32_male_mannequin_vertices_clear_3500_gate", "verts=%d" % male_verts)

	var m_sub: Dictionary = assembler.get_mannequin_submesh_triangle_counts()
	_assert(
		int(m_sub.get("mannequin_upper_arms", 0)) >= ASSEMBLER_SCRIPT.UPPER_ARMS_MIN_TRIS,
		"v32_male_upper_arms_above_450_tris_floor",
		"tris=%d" % int(m_sub.get("mannequin_upper_arms", 0))
	)
	_assert(
		int(m_sub.get("mannequin_forearms", 0)) >= ASSEMBLER_SCRIPT.FOREARMS_MIN_TRIS,
		"v32_male_forearms_above_350_tris_floor",
		"tris=%d" % int(m_sub.get("mannequin_forearms", 0))
	)
	_assert(
		int(m_sub.get("mannequin_hands", 0)) >= 950,
		"v32_male_5finger_hands_above_950_tris_floor",
		"tris=%d" % int(m_sub.get("mannequin_hands", 0))
	)

	var m_fingers: Dictionary = assembler.get_finger_bone_counts()
	_assert(
		int(m_fingers.get("left", 0)) >= 15 and int(m_fingers.get("right", 0)) >= 15,
		"v32_male_skeleton_has_30_five_finger_joints",
		str(m_fingers)
	)
	var m_sil: Dictionary = assembler.compute_posed_silhouette_metrics()
	_assert(float(m_sil.get("forward_z_sign", 0.0)) > 0.0, "v32_male_mannequin_faces_plus_z_forward", str(m_sil))
	_assert(absf(float(m_sil.get("rest_min_y", 1.0))) <= 0.035, "v32_male_feet_grounded_at_y_zero", str(m_sil))

	# 2. Catalog API verification (get_available_wigs / get_available_outfits)
	var m_wigs: Array[Dictionary] = assembler.get_available_wigs("male")
	var m_outfits: Array[Dictionary] = assembler.get_available_outfits("male")
	var f_wigs: Array[Dictionary] = assembler.get_available_wigs("female")
	var f_outfits: Array[Dictionary] = assembler.get_available_outfits("female")
	var v2_on: bool = ASSEMBLER_SCRIPT.VARIANT02_PARTS_ENABLED
	if v2_on:
		_assert(m_wigs.size() >= 2 and bool(m_wigs[0].get("exists", false)) and bool(m_wigs[1].get("exists", false)), "v32_catalog_male_wigs_2plus_exist", str(m_wigs))
		_assert(m_outfits.size() >= 2 and bool(m_outfits[0].get("exists", false)) and bool(m_outfits[1].get("exists", false)), "v32_catalog_male_outfits_2plus_exist", str(m_outfits))
		_assert(f_wigs.size() >= 2 and bool(f_wigs[0].get("exists", false)) and bool(f_wigs[1].get("exists", false)), "v32_catalog_female_wigs_2plus_exist", str(f_wigs))
		_assert(f_outfits.size() >= 2 and bool(f_outfits[0].get("exists", false)) and bool(f_outfits[1].get("exists", false)), "v32_catalog_female_outfits_2plus_exist", str(f_outfits))
	else:
		# Variant 02 is switched off (2026-12-04): the catalog must expose preset 01 only and reject index 1.
		_assert(
			m_wigs.size() == 1 and m_outfits.size() == 1 and f_wigs.size() == 1 and f_outfits.size() == 1
			and bool(m_wigs[0].get("exists", false)) and bool(m_outfits[0].get("exists", false))
			and bool(f_wigs[0].get("exists", false)) and bool(f_outfits[0].get("exists", false)),
			"variant02_disabled_catalog_exposes_preset01_only",
			"m_wigs=%d m_outfits=%d f_wigs=%d f_outfits=%d" % [m_wigs.size(), m_outfits.size(), f_wigs.size(), f_outfits.size()]
		)
		for v2_gender in ["male", "female"]:
			var v2_rej: Dictionary = assembler.equip_preset_variant(v2_gender, 1, 1)
			_assert(
				not bool(v2_rej.get("ok", false)) and String(v2_rej.get("error", "")) == "INVALID_VARIANT_INDEX",
				"variant02_disabled_%s_index_1_rejected" % v2_gender,
				str(v2_rej)
			)

	# 3. Male v3.2 Preset 01 & Variant 02 (wig_male_02_layered_crest + outfit_male_02_brawler_vest) PC High-Detail Gate
	var mv1: Dictionary = assembler.equip_preset_variant("male", 0, 0)
	var mv1_tris := int(mv1.get("visible_triangles", 0))
	_assert(bool(mv1.get("ok", false)) and bool(mv1.get("within_recommended_pc_band", false)), "v32_male_preset01_within_15k_45k_pc_band", str(mv1))
	_assert(mv1_tris >= 16000 and mv1_tris <= 32000, "v32_male_preset01_within_16k_32k_sweetspot", "tris=%d" % mv1_tris)

	if v2_on:
		var mv2: Dictionary = assembler.equip_preset_variant("male", 1, 1)
		var mv2_tris := int(mv2.get("visible_triangles", 0))
		_assert(
			bool(mv2.get("ok", false))
			and String(mv2.get("wig_id", "")) == "wig_male_02_layered_crest"
			and String(mv2.get("outfit_id", "")) == "outfit_male_02_brawler_vest"
			and bool(mv2.get("within_recommended_pc_band", false)),
			"v32_male_variant02_crest_and_brawler_vest_valid",
			str(mv2)
		)
		_assert(mv2_tris >= 16000 and mv2_tris <= 32000, "v32_male_variant02_within_16k_32k_sweetspot", "tris=%d" % mv2_tris)
		_assert(
			not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.TORSO_INNER))
			and not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.THIGHS))
			and bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES))
			and bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.UPPER_ARMS))
			and bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS)),
			"v32_male_variant02_sleeveless_vest_mask_occlusion_exact"
		)

		assembler.apply_body_preset(ASSEMBLER_SCRIPT.BodyPreset.HEAVY)
		assembler.apply_test_bend_pose(115.0, 95.0)
		await _step(2)
		_assert(bool(assembler.validate_assembly().get("ok", false)), "v32_male_variant02_heavy_115_elbow_95_knee_valid")
		assembler.apply_body_preset(ASSEMBLER_SCRIPT.BodyPreset.BALANCED)

	# 4. Female v3.2 Preset 01 & Variant 02 (wig_female_03_high_ponytail + outfit_female_02_track_jacket) PC High-Detail Gate
	var fv1: Dictionary = assembler.equip_preset_variant("female", 0, 0)
	var fv1_tris := int(fv1.get("visible_triangles", 0))
	# Female preset 01 is back on the audited v3.1 set since 2026-12-04 (the v3.2 outfit regressed and the
	# characters are about to be replaced). v3.1 sits below the 15K PC band, so it is gated on the same
	# TARGET_MIN_TRIS..MAX_ASSEMBLED_TRIS band that main uses for it.
	_assert(bool(fv1.get("ok", false)) and bool(fv1.get("within_target_band", false)), "v31_female_preset01_within_target_band", str(fv1))
	_assert(
		fv1_tris >= ASSEMBLER_SCRIPT.TARGET_MIN_TRIS and fv1_tris <= ASSEMBLER_SCRIPT.MAX_ASSEMBLED_TRIS,
		"v31_female_preset01_within_target_min_to_max_tris",
		"tris=%d" % fv1_tris
	)

	if v2_on:
		var fv2: Dictionary = assembler.equip_preset_variant("female", 1, 1)
		var fv2_tris := int(fv2.get("visible_triangles", 0))
		_assert(
			bool(fv2.get("ok", false))
			and String(fv2.get("wig_id", "")) == "wig_female_03_high_ponytail"
			and String(fv2.get("outfit_id", "")) == "outfit_female_02_track_jacket"
			and bool(fv2.get("within_recommended_pc_band", false)),
			"v32_female_variant02_ponytail_and_track_jacket_valid",
			str(fv2)
		)
		_assert(fv2_tris >= 16000 and fv2_tris <= 32000, "v32_female_variant02_within_16k_32k_sweetspot", "tris=%d" % fv2_tris)

		assembler.apply_body_preset(ASSEMBLER_SCRIPT.BodyPreset.AGILE)
		assembler.apply_test_bend_pose(115.0, 95.0)
		await _step(2)
		_assert(
			not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.FOREARMS))
			and not bool(assembler.is_body_region_visible(ASSEMBLER_SCRIPT.BodyRegionMask.CALVES))
			and bool(assembler.validate_assembly().get("ok", false)),
			"v32_female_variant02_track_jacket_hides_all_inner_limbs_at_115_95_bend"
		)

	# 5. Backward compatibility check on assemble_for_fighter_rig(body_id, pal) across all 3 bodies
	for body_id in ["body_balanced", "body_heavy", "body_agile"]:
		var rig_res: Dictionary = assembler.assemble_for_fighter_rig(body_id, {})
		var rig_val: Dictionary = assembler.validate_assembly()
		var r_tris := int(rig_val.get("visible_triangles", 0))
		var r_is_male := bool(rig_res.get("is_male", false))
		var r_lo: int = 16000 if r_is_male else ASSEMBLER_SCRIPT.TARGET_MIN_TRIS  # female = v3.1 set
		# Tripo bodies measure 38K-41K assembled: above the modular 32K sweet spot, inside the 15K-45K PC budget
		var r_hi: int = 45000 if ASSEMBLER_SCRIPT.TRIPO_BODIES_ENABLED else 32000
		_assert(
			bool(rig_res.get("ok", false))
			and bool(rig_val.get("ok", false))
			and r_tris >= r_lo and r_tris <= r_hi,
			"fighter_rig_compat_%s_within_%dk_%dk" % [body_id, int(r_lo / 1000.0), int(r_hi / 1000.0)],
			"tris=%d" % r_tris
		)

	# 5b. Lobby look: only rigs flagged use_player_look wear it
	ASSEMBLER_SCRIPT.player_look = {"male": false, "head": 4, "wig": 9, "skin": Color.GREEN}
	assembler.assemble_for_fighter_rig("body_heavy", {})
	_assert(assembler._tripo_sig.contains("body_male_heavy"), "player_look_ignored_without_flag", assembler._tripo_sig)
	assembler.use_player_look = true
	var look_res: Dictionary = assembler.assemble_for_fighter_rig("body_heavy", {})
	_assert(
		bool(look_res.get("ok", false)) and assembler._tripo_sig.contains("body_female_heavy")
		and assembler._tripo_sig.contains("head_female_05") and assembler._tripo_sig.contains("wig_10_messy_bun"),
		"player_look_applied_with_flag", assembler._tripo_sig
	)
	assembler.use_player_look = false
	ASSEMBLER_SCRIPT.player_look = {}

	assembler.queue_free()
	await _step(2)


func _run_all() -> void:
	await _run_synthetic_suite()
	await _run_real_cc0_pilot_suite_if_present()
	await _run_real_cc0_pilot_v2_suite_if_present()
	await _run_production_female_v3_and_mixamo_suite()
	await _run_production_male_v32_and_variant_02_pc_gate()

	print("--------------------------------------------------")
	print("Modular Avatar QA Summary: passed=%d failed=%d" % [_passed, _failed])
	if _failed == 0:
		print("VERIFY_MODULAR_AVATAR_PASS")
		quit(0)
	else:
		print("VERIFY_MODULAR_AVATAR_FAIL")
		quit(1)
