extends SceneTree

# ==============================================================================
# Suite #32: Wave 3.6 Hit-Reaction Matrix, Mixamo Batch 3 & 1312_P0 Juggle Physics
# Verifies 17 Batch 3 mocap clips, 14+ 1:1 hit-reaction variants on Male & Female
# Modular v3.2 rigs, 0ms consecutive retrigger, State-First overrides (air/bounce/OTG),
# directional causality (back/side), guard recoil + non-neon martial/guard VFX
# (including body_heavy c1/c2), mixamo/Dying kneel, GetAmped Air-Mask hang-time
# (>=0.78s launch / >=0.70s bounce) + air re-pop + attacker air-sync, 55 Hz
# victim-only hitstop micro-vibration, separation guard (>=0.55m), and net sync.
# ==============================================================================

const BODY_MORPH := preload("res://scripts/body_morph_data.gd")
const JUNGWON_PROFILE := preload("res://scripts/jungwon_combo_profile.gd")

const BATCH3_CLIPS: PackedStringArray = [
	"mixamo/Hit_On_Side_Of_Head",
	"mixamo/Hit_On_Side_Of_Body",
	"mixamo/Big_Hit_To_Head",
	"mixamo/Hit_On_Back_Of_Head",
	"mixamo/Standing_React_Small_From_Front",
	"mixamo/Standing_React_Large_From_Back",
	"mixamo/Standing_React_Large_From_Left",
	"mixamo/Standing_React_Large_From_Right",
	"mixamo/Rib_Hit",
	"mixamo/Shoulder_Hit_And_Fall",
	"mixamo/Standing_Block_React_Large",
	"mixamo/Standing_Block_Idle",
	"mixamo/Dizzy_Idle",
	"mixamo/Stunned",
	"mixamo/Dying",
	"mixamo/Fall_Flat",
	"mixamo/Tripping",
]

const LOOP_CLIPS: PackedStringArray = [
	"mixamo/Dizzy_Idle",
	"mixamo/Stunned",
	"mixamo/Standing_Block_Idle",
]

var _passed: int = 0
var _failures: Array[String] = []

func _init() -> void:
	call_deferred("_run")

func _step(frames: int = 1) -> void:
	for _i in frames:
		await physics_frame

func _assert(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		var msg := "%s :: %s" % [label, detail] if detail != "" else label
		_failures.append(msg)
		printerr("[FAIL] %s" % msg)

func _reset_pair(p: PlayerFighter, e: EnemyAIFighter, p_bm: String, e_bm: String, weapon: String, dist: float = 1.38) -> void:
	p.body_weapon_id = weapon
	p.equip_body_morph(p_bm)
	e.body_weapon_id = weapon
	e.equip_body_morph(e_bm)
	e.set_brain_mode(EnemyAIFighter.BrainMode.DUMMY_IDLE)
	p.reset_for_match(Vector3(-dist * 0.5, 0.05, 0.0), Vector3.RIGHT)
	e.reset_for_match(Vector3(dist * 0.5, 0.05, 0.0), Vector3.LEFT)
	p.invincible_timer = 0.0
	e.invincible_timer = 0.0
	p.wakeup_invincible_timer = 0.0
	e.wakeup_invincible_timer = 0.0
	p.max_hp = 200.0
	p.hp = 200.0
	e.max_hp = 200.0
	e.hp = 200.0
	await _step(5)

func _find_bone(skel: Skeleton3D, def_name: String) -> int:
	if skel == null:
		return -1
	var bi := skel.find_bone(def_name)
	if bi >= 0:
		return bi
	var jbip: String = str(ModularAvatarAssembler.DEF_TO_JBIP_MAP.get(def_name, ""))
	return skel.find_bone(jbip) if jbip != "" else -1

func _bone_world_pos(f: FighterBase, def_name: String) -> Vector3:
	if f.sd_rig == null:
		return f.global_position
	var sk := f.sd_rig.get_skeleton()
	if sk == null:
		return f.global_position
	var bi := _find_bone(sk, def_name)
	if bi < 0:
		return f.global_position
	return (sk.global_transform * sk.get_bone_global_pose(bi)).origin

func _snapshot_bone_quats(sk: Skeleton3D) -> Dictionary:
	var out: Dictionary = {}
	if sk == null:
		return out
	for bname: String in ["DEF-hips", "DEF-spine.001", "DEF-spine.002", "DEF-spine.003", "DEF-head", "DEF-upper_arm.L", "DEF-forearm.L", "DEF-upper_arm.R", "DEF-forearm.R"]:
		var bi := _find_bone(sk, bname)
		if bi >= 0:
			out[bname] = sk.get_bone_global_pose(bi).basis.orthonormalized().get_rotation_quaternion()
	return out

func _max_bone_angle_diff(q_a: Dictionary, q_b: Dictionary) -> float:
	var max_ang := 0.0
	for k: String in q_a.keys():
		if not q_b.has(k):
			continue
		var qa: Quaternion = q_a[k] as Quaternion
		var qb: Quaternion = q_b[k] as Quaternion
		var d := clampf(absf(qa.dot(qb)), 0.0, 1.0)
		var ang := 2.0 * acos(d)
		if ang > max_ang:
			max_ang = ang
	return max_ang

func _count_vfx_meta(vfx_root: Node) -> Dictionary:
	var counts := {
		"hit": 0,
		"guard": 0,
		"guard_break": 0,
		"legacy_burst": 0,
		"haki_bolts": 0,
		"sphere_dust": 0,
		"non_neon_ok": true,
		"max_em": 0.0,
		"gb_diam": 0.0,
		"bounce_r": 0.0,
		"confirm_y": -999.0,
	}
	if vfx_root == null:
		return counts
	var stack: Array[Node] = [vfx_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		var nm := String(n.name)
		if nm.begins_with("ElementalHitBurst"):
			counts["legacy_burst"] = int(counts["legacy_burst"]) + 1
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.material_override is ShaderMaterial and (mi.material_override as ShaderMaterial).shader == VfxHelper.HAKI_SHADER:
				counts["haki_bolts"] = int(counts["haki_bolts"]) + 1
			if mi.mesh is SphereMesh and (String(mi.get_parent().name).contains("Dust") or nm.contains("Dust")):
				counts["sphere_dust"] = int(counts["sphere_dust"]) + 1
		if n.has_meta("vfx_confirm_kind"):
			var ck := str(n.get_meta("vfx_confirm_kind"))
			if ck == "hit":
				counts["hit"] = int(counts["hit"]) + 1
				if n is Node3D:
					counts["confirm_y"] = (n as Node3D).global_position.y
			elif ck == "guard":
				counts["guard"] = int(counts["guard"]) + 1
				if n is Node3D:
					counts["confirm_y"] = (n as Node3D).global_position.y
			elif ck == "guard_break":
				counts["guard_break"] = int(counts["guard_break"]) + 1
				counts["gb_diam"] = float(n.get_meta("vfx_hit_confirm_diam_m", 0.0))
				if n is Node3D:
					counts["confirm_y"] = (n as Node3D).global_position.y
			elif ck == "bounce_ring":
				counts["bounce_r"] = float(n.get_meta("vfx_bounce_radius_m", 0.0))
			if n.has_meta("vfx_max_emission"):
				counts["max_em"] = maxf(float(counts["max_em"]), float(n.get_meta("vfx_max_emission")))
			if n.has_meta("vfx_is_non_neon") and not bool(n.get_meta("vfx_is_non_neon")):
				counts["non_neon_ok"] = false
		for ch in n.get_children():
			stack.append(ch)
	return counts

func _clear_children(n: Node) -> void:
	if n == null:
		return
	for ch in n.get_children():
		n.remove_child(ch)
		ch.free()

func _run() -> void:
	var main: MainGame = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _step(8)
	main.hud.close_all_modals()
	if main.tutorial != null and main.tutorial.active:
		main.tutorial.stop_tutorial(false)
	main.selected_stage = ArenaBuilder.StageId.SKY_ARENA
	main.start_mode(MainGame.GameMode.DUEL_1V1)
	await _step(8)

	var p: PlayerFighter = main.player
	var e: EnemyAIFighter = main.enemy_ai
	var vfx_container: Node = p.vfx_parent
	var puppet := RemotePlayerFighter.new()
	puppet.vfx_parent = p.vfx_parent
	puppet.projectiles_parent = p.projectiles_parent
	p.get_parent().add_child(puppet)
	puppet.equip_body_morph(BODY_MORPH.BODY_BALANCED)
	puppet.reset_for_match(Vector3(0.0, 0.05, 5.0), Vector3.LEFT)
	await _step(4)

	# ==========================================================================
	# HR-01: MIXAMO BATCH 3 (17 CLIPS) MANIFEST, MODULAR V3.2 LOAD & LOOP AUDIT
	# ==========================================================================
	var hr01_errs: Array[String] = []
	var mf_text := FileAccess.get_file_as_string("res://assets/models/animations/mixamo/mixamo_manifest.json")
	var mf_parsed: Variant = JSON.parse_string(mf_text)
	var mf_total := int((mf_parsed as Dictionary).get("total_clips", 0)) if mf_parsed is Dictionary else 0
	if mf_total < 309:
		hr01_errs.append("manifest_total=%d" % mf_total)
	for bm_check: String in [BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE, BODY_MORPH.BODY_HEAVY]:
		e.equip_body_morph(bm_check)
		await _step(2)
		var ap: AnimationPlayer = e.sd_rig.get_animation_player()
		if ap == null:
			hr01_errs.append("%s:no_ap" % bm_check)
			continue
		for c_name: String in BATCH3_CLIPS:
			if not ap.has_animation(c_name):
				hr01_errs.append("%s:missing_%s" % [bm_check, c_name])
			else:
				var anim: Animation = ap.get_animation(c_name)
				var exp_loop := LOOP_CLIPS.has(c_name)
				if exp_loop and anim.loop_mode != Animation.LOOP_LINEAR:
					hr01_errs.append("%s:not_loop_%s" % [bm_check, c_name])
				elif not exp_loop and anim.loop_mode != Animation.LOOP_NONE:
					hr01_errs.append("%s:unexpected_loop_%s" % [bm_check, c_name])
	_assert(hr01_errs.is_empty(), "HR-01: Mixamo Batch 3 (17 clips, total>=309) loaded & loop-audited on Male/Female/Heavy v3.2", " | ".join(hr01_errs))

	# ==========================================================================
	# HR-02: 14+ HIT-REACTION VARIANTS 1:1 ROUTING & ZERO Standing_React_Large_From_Front REUSE
	# ==========================================================================
	var hr02_errs: Array[String] = []
	var variant_cases: Array[Dictionary] = [
		{"v": "hit_light_l", "k": "light", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": false},
		{"v": "hit_light_r", "k": "light", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": false},
		{"v": "hit_body_l", "k": "body_crumple", "st": 9, "fl": true, "seq": 1, "dir": Vector3(-0.6, 0.0, -0.8), "hvy": false},
		{"v": "hit_body_r", "k": "body_crumple", "st": 9, "fl": true, "seq": 1, "dir": Vector3(0.6, 0.0, -0.8), "hvy": false},
		{"v": "hit_heavy_head", "k": "heavy", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_back", "k": "heavy", "st": 9, "fl": true, "seq": 1, "dir": Vector3.FORWARD, "hvy": true},
		{"v": "hit_side_heavy", "k": "heavy", "st": 9, "fl": true, "seq": 1, "dir": Vector3(-0.9, 0.0, -0.2), "hvy": true},
		{"v": "hit_guard_block", "k": "", "st": 8, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_guard_break", "k": "knockback", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_crumple", "k": "body_crumple", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_kneel", "k": "kneel", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_low_trip", "k": "low_stagger", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": false},
		{"v": "hit_launch", "k": "launch", "st": 9, "fl": false, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_air_juggle", "k": "air_hit", "st": 9, "fl": false, "seq": 1, "dir": Vector3.BACK, "hvy": false},
		{"v": "hit_knockback", "k": "knockback", "st": 9, "fl": false, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_wall_splat", "k": "wall_splat", "st": 9, "fl": false, "seq": 1, "dir": Vector3.BACK, "hvy": true},
		{"v": "hit_bounce", "k": "ground_bounce", "st": 9, "fl": false, "seq": 1, "dir": Vector3.DOWN, "hvy": true},
		{"v": "hit_downed_otg", "k": "downed", "st": 9, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": false},
		{"v": "getup", "k": "downed", "st": 10, "fl": true, "seq": 1, "dir": Vector3.BACK, "hvy": false},
	]
	for bm_r: String in [BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE]:
		await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, bm_r, BODY_MORPH.WEAPON_BARE)
		var ch := e.sd_rig._choreographer
		for tc: Dictionary in variant_cases:
			var vid := str(tc["v"])
			var hk := str(tc["k"])
			var st := int(tc["st"])
			var fl := bool(tc["fl"])
			ch.body_morph_profile = bm_r
			ch.active_hit_variant = vid
			ch.active_hit_seq = int(tc["seq"])
			ch.active_guard_recoil = 0.25 if vid == "hit_guard_block" else 0.0
			ch.active_vel_y = 6.0 if vid == "hit_launch" else 0.0
			ch.active_hit_dir_local = (tc["dir"] as Vector3).normalized()
			ch.active_is_heavy_hit = bool(tc["hvy"])
			ch.active_hit_prog_hint = 0.20
			var cands: PackedStringArray = ch.pick_base_clip_candidates(st, "", "", "fist", hk, fl)
			var picked := e.sd_rig._pick_anim(cands)
			if picked == "" or not SDCharacterRig.is_mixamo_clip(picked):
				hr02_errs.append("%s/%s->%s" % [bm_r, vid, picked])
			if picked == "mixamo/Standing_React_Large_From_Front" and vid != "hit_wall_splat":
				hr02_errs.append("%s/%s_reused_Standing_React_Large_From_Front" % [bm_r, vid])
			# Direct variant ID passed as hit_kind must route identically!
			ch.active_hit_variant = ""
			var cands_direct: PackedStringArray = ch.pick_base_clip_candidates(st, "", "", "fist", vid, fl)
			var picked_direct := e.sd_rig._pick_anim(cands_direct)
			if picked_direct != picked:
				hr02_errs.append("%s/%s_direct_mismatch(%s!=%s)" % [bm_r, vid, picked_direct, picked])
	_assert(hr02_errs.is_empty(), "HR-02: All 19 hit-reaction variants route 1:1 on Male & Female v3.2 (0 Standing_React_Large_From_Front reuse)", " | ".join(hr02_errs))

	# ==========================================================================
	# HR-03: RAPID CONSECUTIVE LIGHT HITS 0ms RETRIGGER & CLIP ALTERNATION
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.32)
	var seen_seqs: Array[int] = []
	var seen_vars: Array[String] = []
	var seen_clips: Dictionary = {}
	var zero_ms_ok := true
	p._active_move = {"id": "c1", "hit_zone": "head", "emit_socket": "left_hand"}
	for i_jab in 3:
		e.receive_hit(p, 2.2, Vector3.RIGHT, 1.2, 0.0, 0.36, Color.WHITE)
		seen_seqs.append(e.hit_reaction_seq)
		seen_vars.append(e.hit_reaction_variant)
		var cur_clip := str(e.sd_rig._current_anim)
		seen_clips[cur_clip] = true
		if e.sd_rig._choreographer._mixamo_clip_elapsed > 0.001 or e.hit_reaction_kind != "light":
			zero_ms_ok = false
		await _step(4)
		e._hitstop_timer = 0.0
		p._hitstop_timer = 0.0
		await _step(2)
	var hr03_ok := (
		seen_seqs.size() == 3
		and seen_seqs[0] < seen_seqs[1]
		and seen_seqs[1] < seen_seqs[2]
		and seen_vars[0] != seen_vars[1]
		and seen_clips.size() >= 2
		and zero_ms_ok
	)
	_assert(hr03_ok, "HR-03: Consecutive rapid jabs retrigger at 0ms & alternate clips/variants", "seqs=%s vars=%s clips=%s z0=%s" % [str(seen_seqs), str(seen_vars), str(seen_clips.keys()), str(zero_ms_ok)])

	# ==========================================================================
	# HR-04: STATE-FIRST OVERRIDE (AIRBORNE / BOUNCE / DOWNED 1-HIT OTG MINI-POP)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	e.global_position.y = 1.45
	e.velocity = Vector3(0.0, 1.2, 0.0)
	e.state = FighterBase.State.STUNNED
	e._hitstun_timer = 0.75
	await _step(1)
	p._active_move = {"id": "c1", "hit_zone": "head", "ground_reaction": "light"}
	e.receive_hit(p, 2.4, Vector3.RIGHT, 1.2, 0.8, 0.45, Color.WHITE)
	var air_override_ok := (
		e.hit_reaction_variant == "hit_air_juggle"
		and e.sd_rig._current_anim in ["mixamo/Flying_Back_Death", "mixamo_action_adventure/falling_idle"]
	)

	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.25)
	_clear_children(vfx_container)
	e.state = FighterBase.State.DOWNED
	e.hit_reaction_kind = "downed"
	e.hit_reaction_variant = "downed"
	e._hitstun_timer = 1.10
	e._down_otg_used = false
	e._down_hit_recovery = false
	e.wakeup_invincible_timer = 0.0
	var otg_floor_y := e.global_position.y
	p._active_move = {"id": "x1", "hit_zone": "slam", "emit_socket": "right_hand", "hits_downed": true}
	var otg_landed := e.receive_hit(p, 3.0, Vector3.RIGHT, 2.0, 0.5, 0.45, Color.ORANGE)
	var otg_vfx := _count_vfx_meta(vfx_container)
	var otg_hit_y := e.last_hit_confirm_pos.y
	var otg_vfx_y := float(otg_vfx["confirm_y"])
	var otg_vy := e.velocity.y
	var otg_var := e.hit_reaction_variant
	var otg_kind := e.hit_reaction_kind
	var otg_clip := e.sd_rig._current_anim
	var otg_ik := e.sd_rig._choreographer.out_leg_ik_w
	var saved_w_inv := e.wakeup_invincible_timer
	e.wakeup_invincible_timer = 0.0
	var otg_2nd := e.receive_hit(p, 3.0, Vector3.RIGHT, 2.0, 0.5, 0.45, Color.ORANGE)
	e.wakeup_invincible_timer = saved_w_inv
	var otg_override_ok := (
		otg_landed
		and not otg_2nd
		and otg_kind == "downed"
		and otg_var == "hit_downed_otg"
		and otg_clip == "mixamo/Fall_Flat"
		and otg_ik <= 0.001
		and otg_vy >= 3.0 and otg_vy <= 3.601
		and otg_hit_y <= otg_floor_y + 0.55
		and otg_vfx_y <= otg_floor_y + 0.55
	)
	_assert(air_override_ok and otg_override_ok, "HR-04: State-First override (Airborne->hit_air_juggle, Downed OTG->hit_downed_otg Fall_Flat vy=3.0..3.6 & hit_pos.y<=y+0.55)", "air=%s(%s) otg=%s(k=%s v=%s clip=%s vy=%.2f hitY=%.2f vfxY=%.2f ik=%.2f 2nd=%s)" % [
		str(air_override_ok), e.sd_rig._current_anim, str(otg_override_ok), otg_kind, otg_var, otg_clip, otg_vy, otg_hit_y, otg_vfx_y, otg_ik, str(otg_2nd)
	])

	# ==========================================================================
	# HR-05: DIRECTIONAL CAUSALITY (hit_back FORWARD PITCH & hit_side_heavy L/R)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	# Place attacker behind victim: both face RIGHT (+X), attacker at x=-0.7, victim at x=+0.65
	p.global_position = Vector3(-0.70, 0.05, 0.0)
	p.facing_dir = Vector3.RIGHT
	p._update_visual_facing()
	e.global_position = Vector3(0.65, 0.05, 0.0)
	e.facing_dir = Vector3.RIGHT
	e._update_visual_facing()
	p._active_move = {"id": "x1", "hit_zone": "head"}
	e.receive_hit(p, 4.5, Vector3.RIGHT, 2.2, 0.0, 0.50, Color.ORANGE)
	e._hitstop_timer = 0.0
	p._hitstop_timer = 0.0
	await _step(4)
	var back_var := e.hit_reaction_variant
	var back_clip := e.sd_rig._current_anim
	var back_face_dot := e.facing_dir.dot(Vector3.RIGHT)
	var head_w := _bone_world_pos(e, "DEF-head")
	var hips_w := _bone_world_pos(e, "DEF-hips")
	var fwd_pitch_dx := (head_w - hips_w).dot(Vector3.RIGHT)
	var back_ok := (
		back_var == "hit_back"
		and back_clip == "mixamo/Standing_React_Large_From_Back"
		and back_face_dot >= 0.90
		and fwd_pitch_dx >= 0.04
	)

	# Side heavy hits: victim faces +Z (0,0,1 -> anatomical Left = +X, anatomical Right = -X)
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.35)
	_clear_children(vfx_container)
	e.global_position = Vector3(0.0, 0.05, 0.0)
	e.facing_dir = Vector3(0.0, 0.0, 1.0)
	e._update_visual_facing()
	# Strike from victim's LEFT (+X) pushing toward victim's RIGHT (-X) using right_foot -> body zone
	p.global_position = Vector3(1.25, 0.05, 0.0)
	p.facing_dir = Vector3(-1.0, 0.0, 0.0)
	p._update_visual_facing()
	p._active_move = {"id": "x1", "hit_zone": "body", "emit_socket": "right_foot"}
	var side_floor_y := e.global_position.y
	e.receive_hit(p, 4.4, Vector3(-1.0, 0.0, 0.0), 2.5, 0.0, 0.50, Color.ORANGE)
	var side_vfx := _count_vfx_meta(vfx_container)
	var side_hit_y := e.last_hit_confirm_pos.y
	var side_vfx_y := float(side_vfx["confirm_y"])
	var side_l_var := e.hit_reaction_variant
	var side_l_clip := e.sd_rig._current_anim

	# Strike from victim's RIGHT (-X) pushing toward victim's LEFT (+X)
	e.reset_for_match(Vector3(0.0, 0.05, 0.0), Vector3(0.0, 0.0, 1.0))
	e.invincible_timer = 0.0
	e.facing_dir = Vector3(0.0, 0.0, 1.0)
	e._update_visual_facing()
	p.global_position = Vector3(-1.25, 0.05, 0.0)
	p.facing_dir = Vector3(1.0, 0.0, 0.0)
	p._update_visual_facing()
	e.receive_hit(p, 4.4, Vector3(1.0, 0.0, 0.0), 2.5, 0.0, 0.50, Color.ORANGE)
	var side_r_var := e.hit_reaction_variant
	var side_r_clip := e.sd_rig._current_anim
	var side_ok := (
		side_l_var == "hit_side_heavy" and side_l_clip == "mixamo/Standing_React_Large_From_Left"
		and side_r_var == "hit_side_heavy" and side_r_clip == "mixamo/Standing_React_Large_From_Right"
		and side_hit_y >= side_floor_y + 0.70
		and side_vfx_y >= side_floor_y + 0.70
	)
	_assert(back_ok and side_ok, "HR-05: Directional causality (hit_back pitches forward, hit_side_heavy L/R & torso hit_pos.y>=y+0.70)", "back=%s(%s,fd=%.2f,pitch=%.3f) sideL=%s/%s(hitY=%.2f,vfxY=%.2f) sideR=%s/%s" % [
		str(back_ok), back_clip, back_face_dot, fwd_pitch_dx, side_l_var, side_l_clip, side_hit_y, side_vfx_y, side_r_var, side_r_clip
	])

	# ==========================================================================
	# HR-06: GUARD BLOCK RECOIL (>15 deg) + GUARD VFX + BODY_HEAVY MARTIAL DIET VFX
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.32)
	e.state = FighterBase.State.GUARD
	e.sd_rig.update_pose(0.016, int(FighterBase.State.GUARD), true, 0.0, "", "", 0.0, "fist", 0.0)
	var guard_idle_quats := _snapshot_bone_quats(e.sd_rig.get_skeleton())
	_clear_children(vfx_container)
	var heavy_c1: Dictionary = (p._get_c_combo_chain()[0] as Dictionary).duplicate(true)
	p._active_move = heavy_c1
	p._special_mode = ""
	e.receive_hit(p, 4.2, Vector3.RIGHT, 3.0, 0.0, 0.40, Color.ORANGE)
	var guard_vfx := _count_vfx_meta(vfx_container)
	var guard_snap_clip := e.sd_rig._current_anim
	var guard_snap_var := e.hit_reaction_variant
	var guard_recoil_t := e.guard_recoil_timer
	e._hitstop_timer = 0.0
	p._hitstop_timer = 0.0
	e.sd_rig.update_pose(0.08, int(FighterBase.State.GUARD), true, 0.0, "", "", 0.0, "fist", 0.0)
	var guard_hit_quats := _snapshot_bone_quats(e.sd_rig.get_skeleton())
	var guard_disp_deg := rad_to_deg(_max_bone_angle_diff(guard_idle_quats, guard_hit_quats))
	e.guard_recoil_timer = 0.0
	e.hit_reaction_variant = ""
	e.sd_rig.update_pose(0.05, int(FighterBase.State.GUARD), true, 0.0, "", "", 0.0, "fist", 0.0)
	var guard_return_clip := e.sd_rig._current_anim
	var guard_ok := (
		guard_snap_var == "hit_guard_block"
		and guard_recoil_t >= 0.25
		and guard_snap_clip == "mixamo/Standing_Block_React_Large"
		and guard_disp_deg > 15.0
		and guard_return_clip in ["mixamo/Center_Block", "mixamo/Standing_Block_Idle"]
		and int(guard_vfx["guard"]) >= 1
		and int(guard_vfx["legacy_burst"]) == 0
		and bool(guard_vfx["non_neon_ok"])
	)

	# Verify body_heavy (뚱이) c1 & c2 unblocked hits use non-neon MartialContactImpact (ZERO neon pink/yellow ElementalHitBurst!)
	await _reset_pair(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_GLOVES, 1.32)
	_clear_children(vfx_container)
	var hc_chain: Array = p._get_c_combo_chain()
	for c_idx in 2:
		p._active_move = (hc_chain[c_idx] as Dictionary).duplicate(true)
		p._special_mode = ""
		p._spawn_attack_vfx()
		e.receive_hit(p, 3.0, Vector3.RIGHT, 1.6, 0.0, 0.38, Color(1.0, 0.35, 0.85))
	var heavy_vfx := _count_vfx_meta(vfx_container)
	var heavy_diet_ok := (
		int(heavy_vfx["hit"]) == 2
		and int(heavy_vfx["legacy_burst"]) == 0
		and bool(heavy_vfx["non_neon_ok"])
	)
	_assert(guard_ok and heavy_diet_ok, "HR-06: Guard block recoil (>15 deg) + GuardContactImpact + body_heavy c1/c2 MartialContactImpact (0 neon burst)", "guard=%s(clip=%s->%s deg=%.1f vfx=%s) heavy=%s(vfx=%s)" % [
		str(guard_ok), guard_snap_clip, guard_return_clip, guard_disp_deg, str(guard_vfx), str(heavy_diet_ok), str(heavy_vfx)
	])

	# ==========================================================================
	# HR-07: GROUNDED hit_kneel (mixamo/Dying REAL MOCAP) & AIRBORNE KNEEL BAN
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_HEAVY, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	var neutral_hips_y := _bone_world_pos(e, "DEF-hips").y - e.global_position.y
	p._active_move = {"id": "c2", "ground_reaction": "kneel", "kneel_stagger": true, "min_kneel_stun": 0.88}
	e.receive_hit(p, 3.8, Vector3.RIGHT, 0.4, 0.0, 0.85, Color.ORANGE, false, false, false, false, 0.0, false, "kneel")
	e._hitstop_timer = 0.0
	p._hitstop_timer = 0.0
	var kneel_clip := e.sd_rig._current_anim
	var kneel_var := e.hit_reaction_variant
	var min_hips_y := 99.0
	var min_shin_r_y := 99.0
	var min_foot_r_y := 99.0
	var max_ik_w := 0.0
	var kneel_recovered := false
	for _kf in 70:
		await _step(1)
		if e.hit_reaction_kind == "kneel":
			min_hips_y = minf(min_hips_y, _bone_world_pos(e, "DEF-hips").y - e.global_position.y)
			min_shin_r_y = minf(min_shin_r_y, _bone_world_pos(e, "DEF-shin.R").y - e.global_position.y)
			min_foot_r_y = minf(min_foot_r_y, _bone_world_pos(e, "DEF-foot.R").y - e.global_position.y)
			max_ik_w = maxf(max_ik_w, e.sd_rig._choreographer.out_leg_ik_w)
		elif e.state == FighterBase.State.IDLE and e.hit_reaction_kind == "":
			kneel_recovered = true
			break
	# Airborne kneel ban check
	e.global_position.y = 1.40
	e.velocity = Vector3(0.0, -2.0, 0.0)
	await _step(1)
	e.receive_hit(p, 3.8, Vector3.RIGHT, 0.4, 0.0, 0.85, Color.ORANGE, false, false, false, false, 0.0, false, "kneel")
	var air_kneel_banned := (e.hit_reaction_kind != "kneel" and e.hit_reaction_variant == "hit_air_juggle")
	var hr07_ok := (
		kneel_var == "hit_kneel"
		and kneel_clip == "mixamo/Dying"
		and max_ik_w <= 0.001
		and (neutral_hips_y - min_hips_y) >= 0.26
		and min_shin_r_y <= 0.12
		and min_foot_r_y <= 0.16
		and kneel_recovered
		and air_kneel_banned
	)
	_assert(hr07_ok, "HR-07: Grounded hit_kneel uses mixamo/Dying real mocap (0 leg IK, shin<=0.12, foot<=0.16) & airborne kneel banned", "clip=%s drop=%.3f shinR=%.3f footR=%.3f ik=%.2f rec=%s airBan=%s" % [
		kneel_clip, neutral_hips_y - min_hips_y, min_shin_r_y, min_foot_r_y, max_ik_w, str(kneel_recovered), str(air_kneel_banned)
	])

	# ==========================================================================
	# HR-08: 1312_P0 GETAMPED AIR-MASK HANG-TIME, 3-HIT RE-POP, ATTACKER SYNC & BOUNCE
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	var bal_cfg := JUNGWON_PROFILE.apply_jungwon_overrides(BODY_MORPH.get_body_weapon_config(BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE), BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE)
	var bal_dc: Dictionary = bal_cfg["dash_c"] as Dictionary
	p._active_move = bal_dc
	e.receive_hit(p, float(bal_dc.get("damage", 3.4)), Vector3.RIGHT, float(bal_dc.get("kb_horiz", 1.2)), maxf(float(bal_dc.get("kb_vert", 9.6)), 9.6), maxf(float(bal_dc.get("hitstun", 0.98)), 1.05), Color.CYAN, false, false, true)
	e._hitstop_timer = 0.0
	p._hitstop_timer = 0.0
	var launch_air_sec := 0.0
	for _lf in 105:
		await _step(1)
		if not e.is_on_floor():
			launch_air_sec += 1.0 / 60.0
		elif launch_air_sec > 0.20:
			break

	# Air Hit Re-Pop (Hit 1 -> Hit 2 -> Hit 3) + Attacker Air-Sync on descending airborne target
	await _reset_pair(p, e, BODY_MORPH.BODY_AGILE, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_BARE, 1.15)
	p.global_position = Vector3(-0.55, 1.45, 0.0)
	p.velocity = Vector3(0.0, -3.2, 0.0)
	e.global_position = Vector3(0.55, 1.40, 0.0)
	e.velocity = Vector3(0.0, -4.8, 0.0)
	e.state = FighterBase.State.STUNNED
	e._hitstun_timer = 0.85
	e._victim_combo_hits = 1
	await _step(1)
	p._active_move = {"id": "air_c", "hit_zone": "body"}
	e.receive_hit(p, 2.0, Vector3.RIGHT, 0.5, 1.8, 0.55, Color.CYAN)
	var repop_vic_vy := e.velocity.y
	var repop_vic_timer := e._air_hit_float_timer
	var repop_atk_vy := p.velocity.y
	var repop_atk_timer := p._attacker_air_sync_timer
	e._hitstop_timer = 0.0
	p._hitstop_timer = 0.0
	await _step(12)
	e.receive_hit(p, 2.0, Vector3.RIGHT, 0.5, 1.8, 0.55, Color.CYAN)
	var repop_vy2 := e.velocity.y
	e._hitstop_timer = 0.0
	p._hitstop_timer = 0.0
	await _step(12)
	e.receive_hit(p, 2.0, Vector3.RIGHT, 0.5, 1.8, 0.55, Color.CYAN)
	var repop_vy3 := e.velocity.y
	var repop_alt3 := e.global_position.y

	# Ground Bounce solo hang-time >= 0.70s & bound_vy in [6.8, 7.35]
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 1.35)
	p._active_move = {"id": "cx_branch", "causes_bounce": true}
	e.receive_hit(p, 4.0, Vector3.RIGHT, 0.8, 0.0, 1.08, Color.ORANGE, false, false, true, true, 6.8)
	var bnc_vy0 := e.velocity.y
	var bnc_timer0 := e._bounce_hang_timer
	e._hitstop_timer = 0.0
	p._hitstop_timer = 0.0
	var bounce_air_sec := 0.0
	for _bf in 90:
		await _step(1)
		if not e.is_on_floor():
			bounce_air_sec += 1.0 / 60.0
		elif bounce_air_sec > 0.20:
			break

	# Monotonic juggle gravity g0 < g1 < g3
	e.state = FighterBase.State.STUNNED
	e.global_position.y = 1.4
	e._reset_victim_combo_state()
	e._victim_combo_hits = 2
	var g0 := e._get_juggle_gravity_mult()
	e._consume_combo_extension("air_jump_cancel")
	e._victim_post_ext_hits = 1
	var g1 := e._get_juggle_gravity_mult()
	e._victim_post_ext_hits = 3
	var g3 := e._get_juggle_gravity_mult()

	var hr08_ok := (
		launch_air_sec >= 0.78 and launch_air_sec <= 1.55
		and repop_vic_vy >= 5.79 and repop_vic_timer >= 0.20
		and repop_vy2 >= 5.79 and repop_vy3 >= 4.99 and repop_alt3 >= 1.35
		and repop_atk_vy >= 4.59 and repop_atk_timer >= 0.18
		and bnc_vy0 >= 6.79 and bnc_vy0 <= 7.36 and bnc_timer0 >= 0.30
		and bounce_air_sec >= 0.70
		and g0 < g1 and g1 < g3
	)
	_assert(hr08_ok, "HR-08: 1312_P0 Air-Mask launch(>=0.78s), 3-hit air re-pop(5.8/5.8/5.0) + attacker sync(4.6), bounce(>=0.70s) & g0<g1<g3", "launch=%.2fs repop(%.2f->%.2f->%.2f y=%.2fm a=%.2f/%.2f) bnc(vy=%.2f t=%.2fs) g=%.2f/%.2f/%.2f" % [
		launch_air_sec, repop_vic_vy, repop_vy2, repop_vy3, repop_alt3, repop_atk_vy, repop_atk_timer, bnc_vy0, bounce_air_sec, g0, g1, g3
	])
	print("  [METRICS-HR08] launch=%.2fs repop=(%.2f -> %.2f -> %.2f m/s, alt3=%.2fm) atk_sync=%.2f/%.2fs bounce=(vy=%.2f, hang=%.2fs) g=(%.2f < %.2f < %.2f)" % [
		launch_air_sec, repop_vic_vy, repop_vy2, repop_vy3, repop_alt3, repop_atk_vy, repop_atk_timer, bnc_vy0, bounce_air_sec, g0, g1, g3
	])

	# ==========================================================================
	# HR-09: 55Hz VICTIM-ONLY HITSTOP VIBRATION, FLASH<=0.25, SEP>=0.55m & NET SYNC
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_BALANCED, BODY_MORPH.WEAPON_BARE, 0.26)
	# Point-blank 0.26m initial separation -> receive_hit must push horizontal sep >= 0.55m!
	p._active_move = {"id": "x1", "hit_zone": "head"}
	e.receive_hit(p, 4.4, Vector3.RIGHT, 2.0, 0.0, 0.50, Color.ORANGE)
	var sep_after_hit := Vector2(e.global_position.x - p.global_position.x, e.global_position.z - p.global_position.z).length()
	var flash_ok := true
	for tm: ShaderMaterial in e.sd_rig._toon_mats:
		var fv := float(tm.get_shader_parameter("flash_amount"))
		if fv > 0.251:
			flash_ok = false
	var max_vic_jit := 0.0
	var max_vic_ortho := 0.0
	var max_atk_jit := 0.0
	for _hf in 3:
		await _step(1)
		if e._hitstop_timer > 0.0:
			max_vic_jit = maxf(max_vic_jit, e.visual_root.position.length())
			max_vic_ortho = maxf(max_vic_ortho, absf(e.visual_root.position.z))
		if p._hitstop_timer > 0.0:
			max_atk_jit = maxf(max_atk_jit, p.visual_root.position.length())
	for _clr in 12:
		await _step(1)
		if e._hitstop_timer <= 0.0:
			break
	var post_hitstop_zero := (e.visual_root.position.length() <= 0.0001 and p.visual_root.position.length() <= 0.0001)

	# Net snapshot sync ("hk", "hkv", "hseq", "grt")
	var snap: Dictionary = e.to_net_snapshot()
	puppet.apply_net_snapshot(snap)
	var net_ok := (
		str(snap.get("hk", "")) == e.hit_reaction_kind
		and str(snap.get("hkv", "")) == e.hit_reaction_variant
		and int(snap.get("hseq", -1)) == e.hit_reaction_seq
		and puppet.hit_reaction_kind == e.hit_reaction_kind
		and puppet.hit_reaction_variant == e.hit_reaction_variant
		and puppet.hit_reaction_seq == e.hit_reaction_seq
	)

	var hr09_ok := (
		sep_after_hit >= 0.55
		and flash_ok
		and max_atk_jit <= 0.0001
		and max_vic_jit > 0.002 and max_vic_jit <= 0.032
		and max_vic_ortho <= 0.0001
		and post_hitstop_zero
		and net_ok
	)
	_assert(hr09_ok, "HR-09: 55Hz victim-only hitstop shake, flash<=0.25, separation>=0.55m & net snapshot sync (hk/hkv/hseq)", "sep=%.2f flash=%s atkJ=%.4f vicJ=%.4f ortho=%.4f zeroEnd=%s net=%s(%s/%s)" % [
		sep_after_hit, str(flash_ok), max_atk_jit, max_vic_jit, max_vic_ortho, str(post_hitstop_zero), str(net_ok), puppet.hit_reaction_kind, puppet.hit_reaction_variant
	])

	# ==========================================================================
	# HR-10: W36B-FIX1 ART-AUDITOR DEFECT_01~04 CONTRACTS
	#   - DEFECT_01: 3-Body guard break spawns compact GuardBreakImpact (0.36..0.48m, 0 Haki, 0 Starburst)
	#   - DEFECT_03: Compact non-neon GuardShield (r_outer<=0.28m, z<=0.35m, alpha<=0.28 / recoil<=0.18)
	#   - DEFECT_04: Zero-SphereMesh flat radial dust & restrained bounce ring (0.80..1.10m)
	# ==========================================================================
	await _reset_pair(p, e, BODY_MORPH.BODY_BALANCED, BODY_MORPH.BODY_AGILE, BODY_MORPH.WEAPON_GLOVES, 1.32)
	e.state = FighterBase.State.GUARD
	e.guard_recoil_timer = 0.0
	e._update_guard_shield_visual()
	var gs_aabb := e.guard_shield.mesh.get_aabb()
	var gs_r_outer := maxf(gs_aabb.size.x, gs_aabb.size.y) * 0.5
	var gs_z := e.guard_shield.position.z
	var gs_idle_a := e.guard_shield_material.albedo_color.a
	e.guard_recoil_timer = 0.25
	e._update_guard_shield_visual()
	var gs_recoil_a := e.guard_shield_material.albedo_color.a
	e.guard_recoil_timer = 0.0
	e._update_guard_shield_visual()

	_clear_children(vfx_container)
	p._active_move = {"id": "morph_bal_charge_bounce", "hit_zone": "body", "emit_socket": "right_hand"}
	e.receive_hit(p, 5.2, Vector3.RIGHT, 2.0, 0.0, 1.40, Color.GOLD, true, false, false, false, 0.0, false, "hit_guard_break")
	var gb_vfx := _count_vfx_meta(vfx_container)

	_clear_children(vfx_container)
	e.state = FighterBase.State.GUARD
	e._trigger_guard_crush(Vector3.RIGHT, 1.5, p)
	var gc_vfx := _count_vfx_meta(vfx_container)

	_clear_children(vfx_container)
	VfxHelper.spawn_dust(vfx_container, Vector3.ZERO, 5)
	VfxHelper.spawn_bounce_ring(vfx_container, Vector3.ZERO, Color(1.0, 0.62, 0.20), 2.85)
	var dust_bnc_vfx := _count_vfx_meta(vfx_container)

	var hr10_ok := (
		gs_r_outer <= 0.285 and gs_z <= 0.35 and gs_idle_a <= 0.281 and gs_recoil_a <= 0.181
		and int(gb_vfx["guard_break"]) == 1 and int(gb_vfx["legacy_burst"]) == 0 and int(gb_vfx["haki_bolts"]) == 0
		and float(gb_vfx["gb_diam"]) >= 0.36 and float(gb_vfx["gb_diam"]) <= 0.48
		and float(gb_vfx["max_em"]) <= 1.12 and bool(gb_vfx["non_neon_ok"])
		and int(gc_vfx["guard_break"]) == 1 and int(gc_vfx["legacy_burst"]) == 0 and int(gc_vfx["haki_bolts"]) == 0
		and int(dust_bnc_vfx["sphere_dust"]) == 0
		and float(dust_bnc_vfx["bounce_r"]) >= 0.80 and float(dust_bnc_vfx["bounce_r"]) <= 1.101
	)
	_assert(hr10_ok, "HR-10: W36B-FIX1 GuardBreakImpact(0.36..0.48m, 0 Haki/Starburst), GuardShield(r<=0.28,z<=0.35,a<=0.28/0.18), 0-SphereMesh Dust & BounceRing(0.80..1.10m)", "gs=(r=%.3f z=%.2f a=%.2f/%.2f) gb=%s gc=%s db=%s" % [
		gs_r_outer, gs_z, gs_idle_a, gs_recoil_a, str(gb_vfx), str(gc_vfx), str(dust_bnc_vfx)
	])

	puppet.queue_free()
	main.queue_free()
	await _step(2)
	if _failures.is_empty():
		print("VERIFY_HIT_REACTION_MATRIX_PASS: %d/10 checks green" % _passed)
		quit(0)
	else:
		printerr("VERIFY_HIT_REACTION_MATRIX_FAIL: %d passed, %d failed" % [_passed, _failures.size()])
		quit(1)
