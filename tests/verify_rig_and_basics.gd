extends SceneTree

# Comprehensive headless verification for:
# 1. All 19 sculpted crossover accessories (RigDispatcher.build_accessory)
# 2. All 19 Awakening forms + Kaido 2-stage progression (Base -> drake_dragon -> drake_hybrid -> Base)
# 3. LoL Legendary Skin Awakenings (Storm Dragon Lee Sin, Nightbringer Yasuo, Galaxy Slayer Zed, Cosmic Lux)
# 4. All 19 dedicated basic moves (C/X/D+C/D+X/Air+C/Air+X) & dedicated VFX

const RIG_DISPATCHER := preload("res://scripts/rig/rig_dispatcher.gd")
const ACC_BASIC_MOVES := preload("res://scripts/rig/accessory_basic_moves.gd")

func _init() -> void:
	call_deferred("_run")

func _collect_mesh_nodes(node: Node) -> Array[MeshInstance3D]:
	var res: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		res.append(node as MeshInstance3D)
	for ch in node.get_children():
		res.append_array(_collect_mesh_nodes(ch))
	return res

func _count_meshes(node: Node) -> int:
	var c := 0
	if node is MeshInstance3D:
		c += 1
	for ch in node.get_children():
		c += _count_meshes(ch)
	return c

func _run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var main := scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var p: FighterBase = main.player
	assert(p != null, "Player must exist")
	assert(p.sd_rig != null, "SDCharacterRig must exist")
	p.training_infinite_mp = true

	var all_accs: Array = CharacterStyleData.AccessoryId.values()
	assert(all_accs.size() == 19, "Expected 19 crossover accessories, got %d" % all_accs.size())

	var total_acc_meshes := 0
	var total_awk_meshes := 0
	var total_basic_checks := 0
	var total_motion_slots_checked := 0
	var valid_sockets := ["left_hand", "right_hand", "left_foot", "right_foot", "weapon_tip", "left_weapon_tip", "mouth", "chest"]
	var valid_reacts := ["light", "heavy", "launch", "knockback", "wall_splat", "ground_bounce"]

	for acc_id in all_accs:
		p.equip_accessory(acc_id)
		await process_frame
		var acc_meshes := (
			_count_meshes(p.sd_rig.left_hand_attach)
			+ _count_meshes(p.sd_rig.right_hand_attach)
			+ _count_meshes(p.sd_rig.accessory_head_attach)
			+ _count_meshes(p.sd_rig.accessory_back_attach)
			+ _count_meshes(p.sd_rig.accessory_torso_attach)
		)
		assert(acc_meshes >= 4, "Accessory %d built too few meshes (%d)" % [int(acc_id), acc_meshes])
		total_acc_meshes += acc_meshes

		# Base 13-slot motion diversity + socket + hit reaction check (c1/c2/c3 must all differ!)
		var style_cfg_b: Dictionary = p.style_cfg
		var acc_col_b: Color = p.accessory_cfg.get("color", Color.WHITE)
		var c_chain_b: Array = ACC_BASIC_MOVES.get_c_combo_chain(style_cfg_b["c_combo"], int(acc_id), false, 0, acc_col_b)
		assert(c_chain_b.size() == 5, "Expected 5-hit C chain for acc %d base" % int(acc_id))
		var ms_b1: String = str(c_chain_b[0].get("motion_style", ""))
		var ms_b2: String = str(c_chain_b[1].get("motion_style", ""))
		var ms_b3: String = str(c_chain_b[2].get("motion_style", ""))
		assert(ms_b1 != "" and ms_b2 != "" and ms_b3 != "", "Empty c1..c3 motion_style for acc %d base" % int(acc_id))
		assert(ms_b1 != ms_b2 and ms_b2 != ms_b3 and ms_b1 != ms_b3, "Repeated c1/c2/c3 motion_style for acc %d base (%s/%s/%s)" % [int(acc_id), ms_b1, ms_b2, ms_b3])
		var x_chain_b: Array = ACC_BASIC_MOVES.get_x_combo_chain(style_cfg_b["x_combo"], int(acc_id), false, 0, acc_col_b)
		var cx_mv_b: Dictionary = ACC_BASIC_MOVES.get_cx_branch_move(style_cfg_b["x_combo"][0], int(acc_id), 2, false, 0, acc_col_b)
		var slots_b: Array = []
		slots_b.append_array(c_chain_b)
		slots_b.append_array(x_chain_b)
		slots_b.append(cx_mv_b)
		for sk_b in ["d_c", "d_x", "air_c", "air_x"]:
			slots_b.append(ACC_BASIC_MOVES.customize_move(style_cfg_b[sk_b], int(acc_id), sk_b, 0, false, 0, acc_col_b))
		for mv_b in slots_b:
			assert(str(mv_b.get("motion_style", "")) != "", "Missing motion_style on acc %d base" % int(acc_id))
			assert(str(mv_b.get("emit_socket", "")) in valid_sockets, "Invalid emit_socket '%s' on acc %d base" % [str(mv_b.get("emit_socket", "")), int(acc_id)])
			assert(str(mv_b.get("hit_reaction_kind", "")) in valid_reacts, "Invalid hit_reaction_kind '%s' on acc %d base" % [str(mv_b.get("hit_reaction_kind", "")), int(acc_id)])
			total_motion_slots_checked += 1

		# Verify emit socket moves dynamically from windup -> active in Base form
		var check_sock: String = str(c_chain_b[3].get("emit_socket", "right_hand"))
		var check_style: String = str(c_chain_b[3].get("motion_style", "cross_right"))
		p.sd_rig._choreographer._last_attack_id = ""
		p.sd_rig.update_pose(0.016, FighterBase.State.ATTACK, true, 0.0, "windup", "c4", 0.15, p.get_weapon_archetype(), 0.5, check_style, 3)
		var xf_wu: Transform3D = p.sd_rig.get_attack_emit_transform(check_sock)
		for _f in 4:
			p.sd_rig.update_pose(0.016, FighterBase.State.ATTACK, true, 0.0, "active", "c4", 0.55, p.get_weapon_archetype(), 0.5, check_style, 3)
		var xf_act: Transform3D = p.sd_rig.get_attack_emit_transform(check_sock)
		assert(xf_wu.origin.is_finite() and xf_act.origin.is_finite(), "Emit socket Transform3D must be finite for acc %d" % int(acc_id))
		assert(xf_wu.origin.distance_to(xf_act.origin) >= 0.05, "Emit socket %s did not move between windup and active on acc %d" % [check_sock, int(acc_id)])

		# Activate Stage 1 Awakening
		p.awakening_gauge = 100.0
		var ok1 := p.try_activate_awakening()
		assert(ok1 and p.is_awakened and p.awakening_stage == 1, "Stage 1 Awakening failed for acc %d" % int(acc_id))
		await process_frame
		var awk1_meshes := _count_meshes(p.sd_rig.awakening_rig_root)
		assert(awk1_meshes >= 5, "Awakening Stage 1 meshes too low for acc %d (%d)" % [int(acc_id), awk1_meshes])
		total_awk_meshes += awk1_meshes

		# Step pose updates across Idle / Dash / Attack active
		p.sd_rig.update_pose(0.016, 0, true, 0.0, "", "", 0.0, p.get_weapon_archetype(), 0.0)
		p.sd_rig.update_pose(0.016, 2, true, 1.0, "", "", 0.0, p.get_weapon_archetype(), 0.0)
		p.sd_rig.update_pose(0.016, 4, true, 0.0, "active", "a_s_kaido_bolo" if acc_id == CharacterStyleData.AccessoryId.OP_KAIDO else "c1", 0.5, p.get_weapon_archetype(), 0.5)

		if acc_id == CharacterStyleData.AccessoryId.NARUTO_ITACHI:
			assert(p.sd_rig.scale.x >= 2.35, "Perfect Susanoo must be colossal (scale >= 2.35), got %.2f" % p.sd_rig.scale.x)
			var spirit_cnt := 0
			var skel_cnt := 0
			var has_pilot := p.sd_rig.awakening_rig_root.find_child("ItachiPilotSilhouette", true, false) != null
			var has_yata := p.sd_rig.awakening_rig_root.find_child("YataMirrorShield", true, false) != null
			var has_totsuka := p.sd_rig.awakening_rig_root.find_child("TotsukaBlade", true, false) != null
			for mn in _collect_mesh_nodes(p.sd_rig.awakening_rig_root):
				var sm := mn.material_override as ShaderMaterial
				if sm != null and sm.shader != null:
					var sp := sm.shader.resource_path
					if sp.ends_with("emped_susanoo_spirit.gdshader"):
						var ca := (sm.get_shader_parameter("core_color") as Color).a
						var ra := (sm.get_shader_parameter("rim_color") as Color).a
						assert(ca >= 0.35 and ca <= 0.68, "Susanoo core alpha must be translucent (0.35..0.68), got %.2f" % ca)
						assert(ra <= 0.72, "Susanoo rim alpha must remain translucent (<= 0.72), got %.2f" % ra)
						spirit_cnt += 1
					elif sp.ends_with("emped_chakra_core.gdshader"):
						skel_cnt += 1
			assert(spirit_cnt >= 10, "Susanoo must use translucent spirit shader meshes (%d)" % spirit_cnt)
			assert(skel_cnt >= 12, "Susanoo must include internal glowing spine/ribcage silhouette (%d)" % skel_cnt)
			assert(has_pilot and has_yata and has_totsuka, "Susanoo must include ItachiPilotSilhouette, YataMirrorShield, and TotsukaBlade")
			p.sd_rig.update_pose(0.016, FighterBase.State.ATTACK, true, 0.0, "active", "x3", 0.65, p.get_weapon_archetype(), 0.72, "overhead_slam", 2)
			var sus_totsuka: Node3D = p.sd_rig._awakening_anim_parts.get("totsuka", null) as Node3D
			var sus_emit: Transform3D = p.sd_rig.get_attack_emit_transform("weapon_tip")
			assert(sus_totsuka != null and sus_emit.origin.distance_to(sus_totsuka.global_position) >= 0.8, "Susanoo weapon_tip must track Totsuka blade tip, not hidden hand")

		if acc_id == CharacterStyleData.AccessoryId.RASENGAN_SCROLL:
			# Verify Kurama 4-legged gallop articulates all 4 leg joints strongly & sockets match fl_paw / bijuu_orb
			var fl_up := p.sd_rig._awakening_anim_parts.get("fl_upper", null) as Node3D
			var fr_up := p.sd_rig._awakening_anim_parts.get("fr_upper", null) as Node3D
			var rl_up := p.sd_rig._awakening_anim_parts.get("rl_upper", null) as Node3D
			var rr_up := p.sd_rig._awakening_anim_parts.get("rr_upper", null) as Node3D
			var fl_pw := p.sd_rig._awakening_anim_parts.get("fl_paw", null) as Node3D
			var b_orb := p.sd_rig._awakening_anim_parts.get("bijuu_orb", null) as Node3D
			assert(fl_up != null and fr_up != null and rl_up != null and rr_up != null, "Kurama must expose fl/fr/rl/rr upper leg joints")
			assert(fl_pw != null and b_orb != null, "Kurama must expose fl_paw and bijuu_orb sockets")
			var fl_min := 99.0; var fl_max := -99.0
			var fr_min := 99.0; var fr_max := -99.0
			var rl_min := 99.0; var rl_max := -99.0
			var rr_min := 99.0; var rr_max := -99.0
			p.sd_rig._anim_time = 0.0
			for _g in 15:
				p.sd_rig.update_pose(0.032, FighterBase.State.DASH, true, 1.2, "", "", 0.0, p.get_weapon_archetype(), 0.0)
				fl_min = minf(fl_min, fl_up.rotation.x); fl_max = maxf(fl_max, fl_up.rotation.x)
				fr_min = minf(fr_min, fr_up.rotation.x); fr_max = maxf(fr_max, fr_up.rotation.x)
				rl_min = minf(rl_min, rl_up.rotation.x); rl_max = maxf(rl_max, rl_up.rotation.x)
				rr_min = minf(rr_min, rr_up.rotation.x); rr_max = maxf(rr_max, rr_up.rotation.x)
			assert((fl_max - fl_min) >= 0.45, "Kurama fl_upper gallop swing too small (%.2f)" % (fl_max - fl_min))
			assert((fr_max - fr_min) >= 0.45, "Kurama fr_upper gallop swing too small (%.2f)" % (fr_max - fr_min))
			assert((rl_max - rl_min) >= 0.45, "Kurama rl_upper gallop swing too small (%.2f)" % (rl_max - rl_min))
			assert((rr_max - rr_min) >= 0.45, "Kurama rr_upper gallop swing too small (%.2f)" % (rr_max - rr_min))
			p.sd_rig.update_pose(0.016, FighterBase.State.ATTACK, true, 0.0, "active", "c1", 0.55, p.get_weapon_archetype(), 0.55, "jab_left", 0)
			var exp_fl_tip: Vector3 = (fl_pw.global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.16))).origin
			assert(p.sd_rig.get_attack_emit_transform("left_hand").origin.distance_to(exp_fl_tip) < 0.05, "Kurama left_hand emit must match fl_paw claw tip")
			p.sd_rig.update_pose(0.016, FighterBase.State.ATTACK, true, 0.0, "active", "spiral_beast_beam", 0.55, p.get_weapon_archetype(), 0.55, "beam_cast", 0)
			assert(p.sd_rig.get_attack_emit_transform("mouth").origin.distance_to(b_orb.global_position) < 0.05, "Kurama mouth emit must match bijuu_orb")

		if acc_id == CharacterStyleData.AccessoryId.OP_KAIDO:
			# Stage 1 Kaido MUST hide human body (Colossal Full Azure Dragon)
			assert(p.sd_rig.head_pivot.visible == false, "Kaido Stage 1 Full Dragon must hide human head")
			assert(p.sd_rig.awakening_rig_root.visible == true, "Kaido Stage 1 Dragon rig root must stay visible")
			assert(p.sd_rig.scale.x >= 1.65, "Kaido Stage 1 Full Dragon should be colossal (scale >= 1.65)")
			var kd_bc: Node3D = p.sd_rig._awakening_anim_parts.get("breath_core", null) as Node3D
			assert(kd_bc != null and p.sd_rig.get_attack_emit_transform("mouth").origin.distance_to(kd_bc.global_position) < 0.05, "Kaido Dragon mouth emit must match breath_core")

			# Stage 2 Kaido: Azure Dragon Hybrid via second [Q]
			p._awakening_stage_lock = 0.0
			var ok2 := p.try_activate_awakening()
			assert(ok2 and p.is_awakened and p.awakening_stage == 2, "Kaido Stage 2 Hybrid awakening failed")
			await process_frame
			var awk2_meshes := _count_meshes(p.sd_rig.awakening_rig_root)
			assert(awk2_meshes >= 10, "Kaido Stage 2 Hybrid meshes too low (%d)" % awk2_meshes)
			assert(p.sd_rig.head_pivot.visible == true, "Kaido Stage 2 Hybrid must restore human head/body")
			assert(p.sd_rig.scale.x >= 1.28, "Kaido Stage 2 Hybrid scale should be >= 1.28")
			p.sd_rig.update_pose(0.016, 4, true, 0.0, "active", "x1", 0.5, p.get_weapon_archetype(), 0.5)
			var c_chain_s2: Array = ACC_BASIC_MOVES.get_c_combo_chain(p.style_cfg["c_combo"], int(acc_id), true, 2, acc_col_b)
			assert(str(c_chain_s2[0]["motion_style"]) != str(c_chain_s2[1]["motion_style"]) and str(c_chain_s2[1]["motion_style"]) != str(c_chain_s2[2]["motion_style"]), "Kaido S2 c1/c2/c3 must differ")
			total_awk_meshes += awk2_meshes

		# Awakened 5-hit C combo distinctness (c1/c2/c3 must differ!)
		var c_chain_a: Array = ACC_BASIC_MOVES.get_c_combo_chain(style_cfg_b["c_combo"], int(acc_id), true, 1, acc_col_b)
		var ms_a1: String = str(c_chain_a[0].get("motion_style", ""))
		var ms_a2: String = str(c_chain_a[1].get("motion_style", ""))
		var ms_a3: String = str(c_chain_a[2].get("motion_style", ""))
		assert(ms_a1 != ms_a2 and ms_a2 != ms_a3 and ms_a1 != ms_a3, "Repeated c1/c2/c3 motion_style for acc %d awakened (%s/%s/%s)" % [int(acc_id), ms_a1, ms_a2, ms_a3])

		# Verify GetAmped Epic 3-hit X combo chain (X1 stagger -> X2 launch -> X3 finisher) + C->X branch!
		var x_chain: Array = ACC_BASIC_MOVES.get_x_combo_chain(p.style_cfg["x_combo"], int(acc_id), p.is_awakened, p.awakening_stage, p.accessory_cfg.get("color", Color.WHITE))
		assert(x_chain.size() == 3, "Expected 3-hit X chain for acc %d" % int(acc_id))
		assert(str(x_chain[0]["id"]) == "x1" and str(x_chain[1]["id"]) == "x2" and str(x_chain[2]["id"]) == "x3", "Invalid X chain IDs")
		assert(bool(x_chain[1]["opens_chase"]) and float(x_chain[1]["kb_vert"]) >= 9.0, "X2 must launch & open chase")
		var cx_mv: Dictionary = ACC_BASIC_MOVES.get_cx_branch_move(p.style_cfg["x_combo"][0], int(acc_id), 2, p.is_awakened, p.awakening_stage, p.accessory_cfg.get("color", Color.WHITE))
		assert(str(cx_mv["id"]) == "cx_branch" and bool(cx_mv["opens_chase"]), "C->X branch must open chase")
		for x_id in ["x1", "x2", "x3", "cx_branch"]:
			p.sd_rig.update_pose(0.016, 4, true, 0.0, "windup", x_id, 0.2, p.get_weapon_archetype(), 0.5)
			p.sd_rig.update_pose(0.016, 4, true, 0.0, "active", x_id, 0.6, p.get_weapon_archetype(), 0.5)

		# Verify all 6 basic slots customized + VFX spawn cleanly
		var style_cfg: Dictionary = p.style_cfg
		for slot_kind in ["c", "x", "d_c", "d_x", "air_c", "air_x"]:
			var base_mv: Dictionary
			if slot_kind == "c":
				base_mv = style_cfg["c_combo"][0]
			elif slot_kind == "x":
				base_mv = style_cfg["x_combo"][0]
			else:
				base_mv = style_cfg[slot_kind]
			var cust: Dictionary = ACC_BASIC_MOVES.customize_move(base_mv, int(acc_id), slot_kind, 0, p.is_awakened, p.awakening_stage, p.accessory_cfg.get("color", Color.WHITE))
			assert(str(cust.get("acc_vfx_tag", "")) != "", "Missing acc_vfx_tag for acc %d slot %s" % [int(acc_id), slot_kind])
			var vfx_ok: bool = ACC_BASIC_MOVES.spawn_basic_vfx(p.vfx_parent, p.global_position + Vector3(0, 1, 0), p.global_position, Vector3.FORWARD, cust, 1.0)
			assert(vfx_ok, "Dedicated basic VFX returned false for acc %d slot %s" % [int(acc_id), slot_kind])
			total_basic_checks += 1

		# End awakening and verify full human body restore
		p._end_awakening()
		await process_frame
		assert(not p.is_awakened and p.awakening_stage == 0, "End awakening must reset stage to 0")
		assert(p.sd_rig.head_pivot.visible == true, "End awakening must restore human body visibility")

	# Verify GLB segmentation & anti-mannequin clothing palette separation
	if p.sd_rig.is_using_glb():
		var primary_use_reg := float(p.sd_rig._primary_mat.get_shader_parameter("use_region_palette"))
		assert(primary_use_reg > 0.5, "GLB rig must enable region clothing palette separation")
		var jak_col := p.sd_rig._primary_mat.get_shader_parameter("albedo_color") as Color
		var skin_col := p.sd_rig._primary_mat.get_shader_parameter("region_skin_color") as Color
		var pants_col := p.sd_rig._primary_mat.get_shader_parameter("region_pants_color") as Color
		var jak_diff := absf(jak_col.r - skin_col.r) + absf(jak_col.g - skin_col.g) + absf(jak_col.b - skin_col.b)
		var pants_diff := absf(pants_col.r - skin_col.r) + absf(pants_col.g - skin_col.g) + absf(pants_col.b - skin_col.b)
		assert(jak_diff > 0.25 and pants_diff > 0.25, "GLB regions must have distinct clothing vs skin colors")
		assert(p.sd_rig.style_ornament_root.get_child_count() >= 10, "GLB rig must populate anime eyes/brows/hair on StyleOrnaments")

	# Verify all 6 hit-reaction types produce pairwise distinct poses + zero floor penetration
	p._end_awakening()
	p.equip_accessory(CharacterStyleData.AccessoryId.FLAME_GAUNTLET)
	await process_frame
	var react_sigs: Array = []
	for r_kind in valid_reacts:
		var st_r: int = FighterBase.State.DOWNED if r_kind == "ground_bounce" else FighterBase.State.STUNNED
		p.sd_rig.set_hit_reaction(r_kind, Vector3.BACK, 1.15)
		for _rf in 6:
			p.sd_rig.update_pose(0.016, st_r, r_kind != "launch", 0.0, "", "", 0.0, p.get_weapon_archetype(), 0.0)
		assert(p.sd_rig.body_pivot.position.y >= -0.05, "Hit reaction %s clipped below floor (body_pivot.y=%.3f)" % [r_kind, p.sd_rig.body_pivot.position.y])
		var sp_r := Quaternion.IDENTITY
		var hd_r := Quaternion.IDENTITY
		var ua_r := Quaternion.IDENTITY
		var th_r := Quaternion.IDENTITY
		if p.sd_rig._skeleton != null and p.sd_rig._choreographer != null:
			var ch := p.sd_rig._choreographer
			var mc := SDCharacterRig.MOTION_CHOREOGRAPHER
			var si: int = ch._bone_idx[mc.BoneSlot.SPINE1]
			var hi: int = ch._bone_idx[mc.BoneSlot.HEAD]
			var ui: int = ch._bone_idx[mc.BoneSlot.UARM_R]
			var ti: int = ch._bone_idx[mc.BoneSlot.THIGH_R]
			if si >= 0: sp_r = p.sd_rig._skeleton.get_bone_pose_rotation(si)
			if hi >= 0: hd_r = p.sd_rig._skeleton.get_bone_pose_rotation(hi)
			if ui >= 0: ua_r = p.sd_rig._skeleton.get_bone_pose_rotation(ui)
			if ti >= 0: th_r = p.sd_rig._skeleton.get_bone_pose_rotation(ti)
		react_sigs.append({
			"kind": r_kind,
			"bpos": p.sd_rig.body_pivot.position,
			"brot": p.sd_rig.body_pivot.rotation,
			"sp": sp_r, "hd": hd_r, "ua": ua_r, "th": th_r,
		})
	for i in react_sigs.size():
		for j in range(i + 1, react_sigs.size()):
			var a: Dictionary = react_sigs[i]
			var b: Dictionary = react_sigs[j]
			var diff: float = (
				(a["bpos"] as Vector3).distance_to(b["bpos"] as Vector3)
				+ (a["brot"] as Vector3).distance_to(b["brot"] as Vector3)
				+ ((a["sp"] as Quaternion).angle_to(b["sp"] as Quaternion))
				+ ((a["ua"] as Quaternion).angle_to(b["ua"] as Quaternion))
				+ ((a["th"] as Quaternion).angle_to(b["th"] as Quaternion))
			)
			assert(diff >= 0.15, "Hit reactions %s and %s too similar (diff=%.3f)" % [a["kind"], b["kind"], diff])

	# Verify Wave 17 additions: NO floating head halo, GetAmped 6-state dynamic facial expressions (`> <` / `@ @` / `X X` / shout / guard), grounded kneel/downed hitstun + HeroGimmickRig pools
	p.sd_rig.set_hit_reaction("light", Vector3.BACK, 1.0)
	for _lf in 4:
		p.sd_rig.update_pose(0.02, FighterBase.State.STUNNED, true, 0.0, "", "", 0.0, "fist")
	assert(p.sd_rig._cur_face_expr == "hit", "Light hitstun must display GetAmped > < hit expression")
	p.sd_rig.set_hit_reaction("kneel", Vector3.BACK, 1.0)
	for _kf in 8:
		p.sd_rig.update_pose(0.02, FighterBase.State.STUNNED, true, 0.0, "", "", 0.0, "fist")
	var hg_test := p.sd_rig.get_hero_gimmick_rig()
	assert(hg_test != null and not hg_test._kneel_halo_root.visible, "Wave 17: floating yellow head stun halo must stay hidden")
	assert(p.sd_rig._cur_face_expr == "stun", "Kneel hitstun must display GetAmped @ @ stun expression")
	if p.sd_rig.is_using_glb() and p.sd_rig._skeleton != null:
		var floor_y_k: float = p.global_position.y
		var sk_k: Skeleton3D = p.sd_rig._skeleton
		var sk_xf_k: Transform3D = sk_k.global_transform
		var rk_h: float = p.sd_rig._get_knee_bone_global_transform(true).origin.y - floor_y_k
		assert(rk_h >= 0.02 and rk_h <= 0.15, "GLB kneel must place right knee cleanly on floor (0.02..0.15), got %.3f" % rk_h)
		for fb_name in ["DEF-foot.L", "DEF-foot.R", "DEF-toe.L", "DEF-toe.R"]:
			var fbi: int = sk_k.find_bone(fb_name)
			if fbi >= 0:
				var fb_h: float = (sk_xf_k * sk_k.get_bone_global_pose(fbi).origin).y - floor_y_k
				assert(fb_h >= 0.02, "GLB kneel foot/toe %s penetrated floor (h=%.3f)" % [fb_name, fb_h])
		var sp_idx_k: int = sk_k.find_bone("DEF-spine")
		if sp_idx_k >= 0:
			var hips_h: float = (sk_xf_k * sk_k.get_bone_global_pose(sp_idx_k).origin).y - floor_y_k
			assert(hips_h >= 0.35 and hips_h <= 0.80, "GLB kneel hips height out of crouched range (0.35..0.80), got %.3f" % hips_h)
		# Verify clearing kneel restores body_pivot.position.y smoothly with zero residual offset
		p.sd_rig.set_hit_reaction("")
		for _krec in 12:
			p.sd_rig.update_pose(0.02, FighterBase.State.IDLE, true, 0.0, "", "", 0.0, "fist")
		assert(p.sd_rig.body_pivot.position.y >= -0.02, "Clearing kneel must restore body_pivot.y (>= -0.02), got %.3f" % p.sd_rig.body_pivot.position.y)
	else:
		assert(p.sd_rig.body_pivot.position.y >= -0.05, "Kneel hitstun must not sink body_pivot below floor")
	p.sd_rig.set_hit_reaction("downed", Vector3.BACK, 1.0)
	for _df in 6:
		p.sd_rig.update_pose(0.02, FighterBase.State.DOWNED, true, 0.0, "", "", 0.0, "fist")
	assert(p.sd_rig._cur_face_expr == "downed", "Downed hitstun must display GetAmped X X downed expression")
	assert(p.sd_rig.body_pivot.rotation.x <= -1.0, "Downed hitstun must sprawl character horizontally")
	p.sd_rig.set_hit_reaction("")
	p.sd_rig.update_pose(0.02, FighterBase.State.GUARD, true, 0.0, "", "", 0.0, "fist")
	assert(p.sd_rig._cur_face_expr == "guard", "Guard state must display clenched-teeth guard expression")
	p.sd_rig.update_pose(0.02, FighterBase.State.ATTACK, true, 0.0, "active", "c1", 0.35, "fist")
	assert(p.sd_rig._cur_face_expr == "attack", "Active attack must display battle shout expression")
	p.sd_rig.set_gimmick_preview({
		"active_rubber_stretch_len": 3.8,
		"active_rubber_limb": "right_arm",
		"active_gear3_inflate": true,
		"active_law_room_radius": 5.5,
		"active_law_room_timer": 2.0,
	})
	p.sd_rig.update_pose(0.016, 4, true, 0.0, "active", "x2", 0.5, "fist", 0.5)
	assert(hg_test._luffy_root.visible and hg_test._limb_haki_fists[0].visible and hg_test._law_root.visible, "HeroGimmickRig must activate rubber stretch & Law ROOM pools")
	p.sd_rig.clear_gimmick_preview()

	print("VERIFY_RIG_AND_BASICS_PASS: accs=%d acc_meshes=%d awk_meshes=%d basic_vfx_checks=%d motion_slots=%d hit_react_types=%d" % [
		all_accs.size(), total_acc_meshes, total_awk_meshes, total_basic_checks, total_motion_slots_checked, react_sigs.size()
	])
	quit(0)
